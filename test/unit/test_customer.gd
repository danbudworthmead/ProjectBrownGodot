extends GutTest
## The seated customers (customer.gd): their rigs and food, the round of a meal, who serves
## them, and the hands that reach for things. step() is called directly, so no waiting.

const CustomerScene := preload("res://scenes/characters/customer/customer.tscn")
const WorldBuilder := preload("res://test/helpers/world_builder.gd")
const DT := 1.0 / 30.0
const PARTS := ["Legs", "ShinL", "ShinR", "Body", "Body/Head", "Body/ArmL/ForeL", "Body/ArmR/ForeR"]


## Stands in for a guard: just what customers ask of one.
class FakeGuard extends Node3D:
	var outfit := GuardModel.Outfit.WAITER
	var alertness := GuardModel.State.PATROL

	func get_alertness() -> GuardModel.State:
		return alertness


var customer: Customer


func before_each() -> void:
	customer = _make_customer(Customer.State.CALLING)


func _make_customer(state: Customer.State, look := Customer.Look.TRUCKER, dish := Customer.Dish.STEAK) -> Customer:
	var c: Customer = CustomerScene.instantiate()
	c.look = look
	c.dish = dish
	c.first_state = state
	add_child_autofree(c)
	c.set_process(false)
	return c


func _make_guard(at: Vector3, outfit := GuardModel.Outfit.WAITER, alertness := GuardModel.State.PATROL) -> FakeGuard:
	var guard := FakeGuard.new()
	guard.outfit = outfit
	guard.alertness = alertness
	guard.position = at
	guard.add_to_group("guards")
	var model := GuardModel.new()
	model.name = "Model"
	guard.add_child(model)
	add_child_autofree(guard)
	return guard


func _run(c: Customer, seconds: float) -> void:
	for i in int(seconds / DT):
		c.step(DT)


## Runs them until they reach a state, and returns whether they did.
func _run_until(c: Customer, state: Customer.State, seconds: float) -> bool:
	for i in int(seconds / DT):
		if c.state == state:
			return true
		c.step(DT)
	return c.state == state


func _dish(c: Customer) -> Node3D:
	return c.get_node("Dish")


func test_every_look_has_jointed_parts() -> void:
	for look in Customer.Look.values():
		var c := _make_customer(Customer.State.READING, look)
		for path in PARTS:
			assert_true(c.get_node_or_null("Rig/" + path) is MeshInstance3D,
					"%s has %s" % [Customer.Look.keys()[look], path])


func test_every_dish_has_food_on_a_plate() -> void:
	for dish in Customer.Dish.values():
		var c := _make_customer(Customer.State.EATING, Customer.Look.TEEN, dish)
		for part in ["Plate", "Food"]:
			assert_true(_dish(c).get_node_or_null(part) is MeshInstance3D,
					"%s has a %s" % [Customer.Dish.keys()[dish], part])


func test_rig_is_never_saved_with_the_level() -> void:
	assert_eq(customer.get_children().size(), 0, "the rig and props are internal children")


func test_reads_calls_and_gives_up_when_nobody_comes() -> void:
	var c := _make_customer(Customer.State.READING)
	assert_true(_run_until(c, Customer.State.CALLING, 11.0), "calls after reading the menu")
	assert_true(_run_until(c, Customer.State.WAITING, 15.0), "lowers the hand after a while")
	assert_true(_run_until(c, Customer.State.CALLING, 7.0), "and tries again")


func test_waiter_on_his_round_serves_them() -> void:
	_make_guard(Vector3(2, 0, -2))
	assert_true(_run_until(customer, Customer.State.SERVED, 3.0))
	assert_true(_dish(customer).visible)
	_run(customer, Customer.FLIGHT_TIME + DT * 2)
	assert_almost_eq(_dish(customer).position, Vector3(0, customer.table_height, -customer.plate_distance),
			Vector3.ONE * 0.001, "the dish lands in front of them")
	assert_true(_run_until(customer, Customer.State.EATING, 2.0))


func test_dish_starts_at_the_waiters_tray() -> void:
	var guard := _make_guard(Vector3(2, 0, -2))
	var tray: Vector3 = guard.get_node("Model").tray_position()
	assert_true(_run_until(customer, Customer.State.SERVED, 3.0))
	assert_almost_eq(_dish(customer).global_position, tray, Vector3.ONE * 0.25)


func test_not_served_by_the_wrong_person() -> void:
	_make_guard(Vector3(2, 0, -2), GuardModel.Outfit.COOK)
	_make_guard(Vector3(-2, 0, -2), GuardModel.Outfit.WAITER, GuardModel.State.SEARCH)
	_make_guard(Vector3(0, 0, -customer.serve_distance - 0.5))
	_run(customer, 6.0)
	assert_eq(customer.state, Customer.State.CALLING, "not by a cook, a searching waiter or one too far away")


func test_not_served_through_a_wall() -> void:
	add_child_autofree(WorldBuilder.make_box(Vector3(0, 1.5, -1.5), Vector3(4, 3, 0.2)))
	_make_guard(Vector3(0, 0, -2.5))
	await wait_physics_frames(2)
	_run(customer, 6.0)
	assert_eq(customer.state, Customer.State.CALLING)


func test_one_waiter_serves_one_customer_at_a_time() -> void:
	var other := _make_customer(Customer.State.CALLING)
	_make_guard(Vector3(2, 0, -2))
	for i in int(3.0 / DT):
		customer.step(DT)
		other.step(DT)
	var states := [customer.state, other.state]
	# The fake guard's model isn't animated, so his arm never comes back for a second dish.
	assert_eq(states.count(Customer.State.CALLING), 1, "the other one is still waiting")


func test_eats_the_food_up() -> void:
	var c := _make_customer(Customer.State.EATING)
	var food: Node3D = _dish(c).get_node("Food")
	_run(c, 6.0)
	assert_between(c.food_left, 0.01, 0.99, "some of it's gone")
	assert_lt(food.scale.x, 1.0, "and what's left is smaller")
	assert_true(_run_until(c, Customer.State.FULL, 120.0))
	c.step(DT)
	assert_false(food.visible, "none left")
	assert_true(_dish(c).visible, "just the empty plate")


func test_waiter_clears_the_empty_plate() -> void:
	var c := _make_customer(Customer.State.FULL)
	_run(c, 12.0)
	assert_eq(c.state, Customer.State.FULL, "the plate stays until a waiter comes by")
	_make_guard(Vector3(1.5, 0, -2))
	assert_true(_run_until(c, Customer.State.READING, 2.0), "back to the menu")
	assert_false(_dish(c).visible)


func test_stops_and_stares_at_a_chase() -> void:
	var c := _make_customer(Customer.State.EATING)
	_make_guard(Vector3(-4, 0, 0), GuardModel.Outfit.COOK, GuardModel.State.CHASE)
	var food := c.food_left
	_run(c, 8.0)
	assert_eq(c.food_left, food, "the meal is on hold")
	var head: Node3D = c.get_node("Rig/Body/Head")
	assert_lt((-head.global_basis.z).x, -0.7, "and they look at the guard, on their left")


func test_hands_reach_the_table_and_the_mouth() -> void:
	for look in [Customer.Look.TRUCKER, Customer.Look.KID]:
		var c := _make_customer(Customer.State.EATING, look)
		for i in 240:
			c.step(DT)
			for side in 2:
				var fore: Node3D = c.get_node("Rig/Body/Arm%s/Fore%s" % (["L", "L"] if side == 0 else ["R", "R"]))
				var hand := c.to_local(fore.to_global(Vector3(0, -0.27, 0)))
				if hand.distance_to(c._hands[side]) > 0.12:
					fail_test("%s's hand %d misses its target by %.2f m" % [look, side, hand.distance_to(c._hands[side])])
					return
	pass_test("hands stay on target through bites, sips and chat")


func test_waiter_reaches_out_without_turning_his_head() -> void:
	var model := GuardModel.new()
	add_child_autofree(model)
	var head: Node3D = model.get_node("Rig/Body/Head")
	var arm: Node3D = model.get_node("Rig/Body/ArmR")
	model.animate(Vector3.ZERO, 0.0, GuardModel.State.PATROL, DT)
	var yaw := head.global_rotation.y
	assert_true(model.serve())
	assert_false(model.serve(), "busy with that one")
	for i in int(GuardModel.SERVE_TIME / DT / 2.0):
		model.animate(Vector3.ZERO, 0.0, GuardModel.State.PATROL, DT)
	assert_gt(arm.rotation.x, 0.8, "his free arm is out")
	assert_almost_eq(head.global_rotation.y, yaw, 0.15, "his head still shows where he's looking")
	for i in 60:
		model.animate(Vector3.ZERO, 0.0, GuardModel.State.PATROL, DT)
	assert_true(model.serve(), "ready for the next")


func test_waiter_drops_everything_for_the_player() -> void:
	var model := GuardModel.new()
	add_child_autofree(model)
	model.serve()
	model.animate(Vector3.ZERO, 0.0, GuardModel.State.CHASE, DT)
	assert_false(model.serve(), "no serving during a chase")
	model.animate(Vector3.ZERO, 0.0, GuardModel.State.PATROL, DT)
	assert_true(model.serve())

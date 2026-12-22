extends GutTest
## The customers in levels 1 to 5: they're scenery that can't get in the way of the game,
## they're on real seats, and every one of them is on some waiter's round.

const LEVELS := [
	"1_diner_world",
	"2_truck_stop_world",
	"3_night_shift_world",
	"4_banquet_hall_world",
	"5_grand_hotel_world",
]
const SEATS := {
	"res://scenes/props/diner/booth_seat.tscn": 0.5,
	"res://scenes/props/diner/counter_stool.tscn": 0.76,
	"res://scenes/furniture/table_01.tscn": 0.42,
}

var level: Node3D


func _load(level_name: String) -> Array[Node]:
	level = load("res://scenes/worlds/levels/%s.tscn" % level_name).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	level.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(level)
	return level.get_node("Customers").get_children()


func _flat(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func test_customers_are_only_scenery(level_name = use_parameters(LEVELS)) -> void:
	var customers := _load(level_name)
	assert_gt(customers.size(), 2, "%s has customers" % level_name)
	assert_false(level.get_node("Environment").is_ancestor_of(level.get_node("Customers")),
			"they'd be baked into the navmesh")
	for customer in customers:
		var parts: Array[Node] = [customer]
		while parts:
			var node: Node = parts.pop_back()
			assert_false(node is CollisionObject3D, "%s: %s collides" % [level_name, customer.name])
			parts.append_array(node.get_children(true))


func test_customers_are_on_seats_of_their_own(level_name = use_parameters(LEVELS)) -> void:
	var customers := _load(level_name)
	var seats := level.find_children("*", "", true, false).filter(func(n): return n.scene_file_path in SEATS)
	for customer in customers:
		# A dining table's chairs are 1 m either side of it; other seats are where they are.
		var on_one := seats.any(func(seat):
			var reach := 1.05 if seat.scene_file_path.ends_with("table_01.tscn") else 0.45
			return (_flat(customer).distance_to(_flat(seat)) < reach
					and is_equal_approx(customer.seat_height, SEATS[seat.scene_file_path])))
		assert_true(on_one, "%s: %s is sitting on nothing" % [level_name, customer.name])
		for other in customers:
			if other != customer:
				assert_gt(_flat(customer).distance_to(_flat(other)), 0.6,
						"%s: %s is on %s's lap" % [level_name, customer.name, other.name])


func test_a_waiter_passes_every_customer(level_name = use_parameters(LEVELS)) -> void:
	var customers := _load(level_name)
	var waiters := level.find_children("*", "CharacterBody3D", true, false).filter(func(n):
		return "outfit" in n and n.outfit == GuardModel.Outfit.WAITER)
	for customer in customers:
		var nearest := INF
		for waiter in waiters:
			var stops: Array[Node] = waiter.patrol_path.get_children()
			for i in stops.size():
				var on_path := Geometry2D.get_closest_point_to_segment(_flat(customer), _flat(stops[i]),
						_flat(stops[(i + 1) % stops.size()]))
				nearest = minf(nearest, on_path.distance_to(_flat(customer)))
		assert_lt(nearest, customer.serve_distance, "%s: nobody comes near %s" % [level_name, customer.name])

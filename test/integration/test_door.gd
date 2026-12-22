extends GutTest
## door.gd: a swing door that opens as bodies push through it, stays open while the
## doorway is occupied, eases shut once it's clear, and hides what's behind it.
##
## door_base.tscn sits at the origin: the hinge is at x = 0.1 and the shut panel runs
## along +X to about x = 0.95, so the doorway is centred on x = 0.5.

const DoorScene := preload("res://scenes/interactables/door_base.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")
const DOORWAY_X := 0.5

var door: Node3D


func before_each() -> void:
	door = DoorScene.instantiate()
	add_child_autofree(door)
	await wait_physics_frames(2)


## A capsule the size of the player or a guard, standing at `at`.
func _make_body(layer: int, at: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(layer, true)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	body.add_child(shape)
	# Set before adding, so it never spends a frame at the origin.
	body.position = at
	add_child_autofree(body)
	return body


## Walks `body` in a straight line to `to` at `speed` m/s. One awaited frame can span
## more than one physics tick, so it moves by the ticks that really passed. Returns the
## door's open angle after every step.
func _walk(body: Node3D, to: Vector3, speed := 2.5) -> Array[float]:
	var angles: Array[float] = []
	var step := speed / Engine.physics_ticks_per_second
	var tick := Engine.get_physics_frames()
	while not body.position.is_equal_approx(to):
		await wait_physics_frames(1)
		var now := Engine.get_physics_frames()
		body.position = body.position.move_toward(to, step * maxi(1, now - tick))
		tick = now
		angles.append(door.get_open_angle())
	await wait_physics_frames(1)
	angles.append(door.get_open_angle())
	return angles


func _max_abs(angles: Array[float]) -> float:
	var most := 0.0
	for a in angles:
		most = maxf(most, absf(a))
	return most


func test_stays_shut_when_undisturbed() -> void:
	await wait_seconds(0.5)
	assert_true(door.is_shut())
	assert_almost_eq(door.physics_door.rotation_degrees.y, 0.0, 0.01)


func test_opens_away_from_a_player_walking_through_from_plus_z() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER, Vector3(DOORWAY_X, 0, 2))
	await _walk(body, Vector3(DOORWAY_X, 0, 0))
	assert_gt(door.get_open_angle(), 60.0, "panel swung towards -Z, away from the player")
	assert_almost_eq(door.physics_door.rotation_degrees.y, door.get_open_angle(), 0.01,
		"the panel shows the open angle")


func test_opens_away_from_a_guard_walking_through_from_minus_z() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_ENEMY, Vector3(DOORWAY_X, 0, -2))
	await _walk(body, Vector3(DOORWAY_X, 0, 0))
	assert_lt(door.get_open_angle(), -60.0, "panel swung towards +Z, away from the guard")


func test_panel_keeps_ahead_of_the_body_pushing_it() -> void:
	# The panel is a segment from the hinge; the body's centre must stay at least its
	# radius from it the whole way through.
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER, Vector3(DOORWAY_X, 0, 2))
	var hinge := Vector2(door.physics_door.position.x, door.physics_door.position.z)
	var closest := INF
	var from := body.position
	var to := Vector3(DOORWAY_X, 0, -2)
	var frames := 96
	for i in frames:
		body.position = from.lerp(to, float(i + 1) / frames)
		await wait_physics_frames(1)
		var a := deg_to_rad(door.get_open_angle())
		var tip: Vector2 = hinge + Vector2(cos(a), -sin(a)) * door.panel_length
		var p := Vector2(body.position.x, body.position.z)
		closest = minf(closest, Geometry2D.get_closest_point_to_segment(p, hinge, tip).distance_to(p))
	assert_gt(closest, 0.25, "panel never cuts into the body (closest %.2f m)" % closest)


func test_never_swings_past_its_limit() -> void:
	# Walk through and then along the wall on the far side, where the old physics door
	# was shoved past its hinge limit into the wall.
	var body := _make_body(TestWorldBuilder.LAYER_ENEMY, Vector3(DOORWAY_X, 0, 2))
	var angles := await _walk(body, Vector3(DOORWAY_X, 0, -0.6))
	angles.append_array(await _walk(body, Vector3(-1.5, 0, -0.4)))
	assert_lt(_max_abs(angles), door.max_open_degrees + 0.01)


func test_stays_open_while_the_doorway_is_occupied() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER, Vector3(DOORWAY_X, 0, 2))
	await _walk(body, Vector3(DOORWAY_X, 0, -1.0))
	var opened: float = door.get_open_angle()
	await wait_seconds(1.5)
	assert_almost_eq(door.get_open_angle(), opened, 1.0, "door holds while someone is in the doorway")


func test_eases_shut_after_the_doorway_clears_without_overshooting() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER, Vector3(DOORWAY_X, 0, 2))
	await _walk(body, Vector3(DOORWAY_X, 0, -1.0))
	var opened: float = door.get_open_angle()
	assert_gt(opened, 60.0)
	body.position = Vector3(DOORWAY_X, 0, -5)  # Out of the doorway.
	await wait_physics_frames(1)

	# Waits for close_delay before it starts to close.
	await wait_seconds(door.close_delay * 0.5)
	assert_almost_eq(door.get_open_angle(), opened, 1.0, "holds briefly after the doorway clears")

	# One awaited frame can span more than one physics tick, so measure in ticks.
	var start_tick := Engine.get_physics_frames()
	var last_tick := start_tick
	var last_angle: float = door.get_open_angle()
	var overshoot := 0.0
	var fastest := 0.0
	var shut_after := -1.0
	while Engine.get_physics_frames() - start_tick < 3 * Engine.physics_ticks_per_second:
		await wait_physics_frames(1)
		var tick := Engine.get_physics_frames()
		var angle: float = door.get_open_angle()
		overshoot = minf(overshoot, angle)
		fastest = maxf(fastest, absf(angle - last_angle) / maxi(1, tick - last_tick))
		if shut_after < 0.0 and door.is_shut():
			shut_after = float(tick - start_tick) / Engine.physics_ticks_per_second
		last_tick = tick
		last_angle = angle
	assert_true(door.is_shut(), "shut again")
	assert_almost_eq(overshoot, 0.0, 0.01, "never swings past shut")
	assert_lt(fastest * Engine.physics_ticks_per_second, 400.0, "closes at a sensible speed (deg/s)")
	assert_between(shut_after, 0.6, 2.0, "takes about a second to close (%.2f s)" % shut_after)


func test_walking_past_the_doorway_does_not_open_it() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_ENEMY, Vector3(-1.5, 0, 1.0))
	var angles := await _walk(body, Vector3(2.5, 0, 1.0))
	assert_almost_eq(_max_abs(angles), 0.0, 0.01)


func test_walking_along_the_wall_beside_the_hinge_does_not_open_it() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_ENEMY, Vector3(-1.5, 0, -0.5))
	var angles := await _walk(body, Vector3(0.0, 0, -0.5))
	assert_almost_eq(_max_abs(angles), 0.0, 0.01)


func test_environment_bodies_do_not_push_it() -> void:
	_make_body(TestWorldBuilder.LAYER_ENVIRONMENT, Vector3(DOORWAY_X, 0, 0))
	await wait_physics_frames(5)
	assert_true(door.is_shut())


func test_shut_door_blocks_guard_sight() -> void:
	var guard := GuardScene.instantiate()
	var mask: int = guard.get_node("RayToPlayer").collision_mask
	guard.free()
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(DOORWAY_X, 1.5, 3), Vector3(DOORWAY_X, 0.8, -3), mask)
	var hit := door.get_world_3d().direct_space_state.intersect_ray(query)
	assert_eq(hit.get("collider"), door.physics_door, "the shut panel is in the way")


func test_glass_front_door_is_see_through_and_kitchen_door_is_not() -> void:
	var glass: Node3D = load("res://scenes/interactables/door_01.tscn").instantiate()
	var solid: Node3D = load("res://scenes/interactables/door_02.tscn").instantiate()
	# Both still reference a pre-4.8 texture UID and load it by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	add_child_autofree(glass)
	add_child_autofree(solid)
	assert_true(glass.see_through)
	assert_false(glass.physics_door.get_collision_layer_value(TestWorldBuilder.LAYER_DOOR),
		"guards see through the glass door")
	assert_false(solid.see_through)
	assert_true(solid.physics_door.get_collision_layer_value(TestWorldBuilder.LAYER_DOOR),
		"guards can't see through the solid door")


func test_open_door_does_not_block_sight_through_the_doorway() -> void:
	var guard := GuardScene.instantiate()
	var mask: int = guard.get_node("RayToPlayer").collision_mask
	guard.free()
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER, Vector3(DOORWAY_X, 0, 2))
	await _walk(body, Vector3(DOORWAY_X, 0, -1.0))
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(0.7, 1.5, 3), Vector3(0.7, 0.8, -3), mask)
	var hit := door.get_world_3d().direct_space_state.intersect_ray(query)
	assert_true(hit.is_empty(), "nothing in the way once the door is open")

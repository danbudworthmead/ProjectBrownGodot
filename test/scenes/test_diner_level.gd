extends GutTest
## The diner level (built by tools/levels/build_diner_level.gd): the goal is reachable
## once the kitchen key unlocks the restroom,
## the Goal sits in the restroom safe zone, and the guards' routes are on the navmesh.

const LEVEL := "res://scenes/worlds/levels/1_diner_world.tscn"

## The restroom's floor area (x 4..8, z -10..-15).
const RESTROOM := Rect2(Vector2(4, -15), Vector2(4, 5))

var level: Node


func before_each() -> void:
	level = load(LEVEL).instantiate()
	# Old texture UIDs in the shared wall scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	# A paused tree would stop GUT as well, so the end screens mustn't pause it.
	for screen_name in ["GameOverScreen", "WinScreen"]:
		level.get_node(screen_name).pause_game = false
	add_child_autofree(level)


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func test_goal_is_in_the_restroom_safe_zone() -> void:
	var goal: Area3D = level.get_node("Goal")
	assert_true(RESTROOM.has_point(_xz(goal)), "Goal is inside the restroom")
	var zone: StaticBody3D = level.get_node("ToiiletSafeZone")
	var shape: CollisionShape3D = zone.get_node("CollisionShape3D")
	var box := (shape.shape as BoxShape3D).size
	var center := shape.global_position
	var zone_rect := Rect2(Vector2(center.x - box.x / 2, center.z - box.z / 2), Vector2(box.x, box.z))
	assert_true(zone_rect.has_point(_xz(goal)), "Goal is inside the toilet safe zone")
	# Guards stop at the restroom door, so the zone must not reach into the dining room.
	assert_almost_eq(zone_rect.end.y, -10.0, 0.05, "safe zone ends at the restroom doorway")


func test_player_starts_outside_the_building() -> void:
	assert_gt(level.get_node("Player").global_position.z, -3.0, "player starts in front of the diner")


func test_guards_are_a_waiter_and_a_cook() -> void:
	assert_eq(level.get_node("Waiter").outfit, GuardModel.Outfit.WAITER)
	assert_eq(level.get_node("Cook").outfit, GuardModel.Outfit.COOK)


func test_guard_routes_are_on_the_navmesh() -> void:
	var map: RID = level.get_node("Environment").get_world_3d().navigation_map
	# The region joins the map on a later physics frame; until then queries return (0, 0, 0).
	for i in 60:
		if NavigationServer3D.map_get_iteration_id(map) > 0 \
				and NavigationServer3D.map_get_closest_point(map, Vector3(0, 0, -6)) != Vector3.ZERO:
			break
		await wait_physics_frames(1)
	for guard_name in ["Waiter", "Cook"]:
		var guard: Node = level.get_node(guard_name)
		for waypoint: Node3D in guard.patrol_path.get_children():
			var on_mesh := NavigationServer3D.map_get_closest_point(map, waypoint.global_position)
			var gap := Vector2(on_mesh.x, on_mesh.z).distance_to(_xz(waypoint))
			assert_lt(gap, 0.6, "%s/%s is on the navmesh" % [guard_name, waypoint.name])


func test_restroom_door_starts_locked_and_the_key_opens_it() -> void:
	var door: Node = level.get_node("Environment/InnerWalls/RestroomDoor")
	assert_true(door.locked, "restroom door starts locked")
	var key: Node = level.get_node("Environment/Kitchen/RestroomKey")
	assert_eq(key.door, door, "the kitchen key unlocks the restroom door")


## Timed-input walks with the guards parked out of the way, so these check the layout
## (doors, gaps, the lock, Goal and Start), not stealth timing.
func _park_guards() -> void:
	for guard_name in ["Waiter", "Cook"]:
		var guard: Node3D = level.get_node(guard_name)
		guard.process_mode = Node.PROCESS_MODE_DISABLED
		guard.global_position = Vector3(-7, 0, -12.5)


func _walk(route: Array) -> void:
	await wait_seconds(0.3)
	for step in route:
		Input.action_press(step[0])
		await wait_seconds(step[1])
		Input.action_release(step[0])
		await wait_seconds(0.1)


func test_restroom_is_locked_without_the_key() -> void:
	_park_guards()
	# Straight in, along the aisle and up the corridor into the restroom door.
	await _walk([["walk_up", 1.3], ["walk_right", 1.4], ["walk_up", 1.25]])
	assert_false(level.has_reached_goal, "the locked door kept the player out")
	assert_lt(level.get_node("Player").global_position.z, -9.0, "player got as far as the door")


func test_level_can_be_completed_with_the_key() -> void:
	_park_guards()
	await _walk([
		# In, round the west end of the counter, through the kitchen door to the island.
		["walk_up", 1.3], ["walk_left", 0.32], ["walk_up", 0.54], ["walk_right", 0.52],
		["walk_up", 0.46], ["walk_left", 1.0],
		# Back out of the kitchen, along behind the counter, into the restroom.
		["walk_right", 1.0], ["walk_down", 0.46], ["walk_right", 1.2], ["walk_up", 0.66],
		# Out through the dining room to Start.
		["walk_down", 1.2], ["walk_left", 1.4], ["walk_down", 1.4],
	])
	assert_null(level.get_node_or_null("Environment/Kitchen/RestroomKey"), "player picked up the key")
	assert_true(level.has_reached_goal, "player reached the Goal")
	var player: Node3D = level.get_node("Player")
	var start: Area3D = level.get_node("Start")
	assert_true(start.overlaps_body(player), "player made it back to Start")
	assert_true(level.has_won, "getting back to Start wins")
	assert_true(level.get_node("WinScreen").visible, "win screen is showing")

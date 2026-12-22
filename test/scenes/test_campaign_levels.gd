extends GutTest
## Levels 2 to 5 (built by tools/levels/build_*_level.gd): they chain from the diner to
## the last level, their Goal sits in a restroom safe zone, every locked door has a key
## that opens it and blocks the way until then, the guards' routes are on the navmesh
## and joined up, and a scripted route through each level collects the keys in order,
## reaches the Goal and gets back to Start.
##
## The route check teleports the player from point to point instead of walking, so it
## runs in a moment. Before each hop it sweeps the player's capsule along the hop, so a
## wall, a prop or a door that is still locked in the way fails the test.

const DINER := "res://scenes/worlds/levels/1_diner_world.tscn"
const TRUCK_STOP := "res://scenes/worlds/levels/2_truck_stop_world.tscn"
const NIGHT_SHIFT := "res://scenes/worlds/levels/3_night_shift_world.tscn"
const BANQUET_HALL := "res://scenes/worlds/levels/4_banquet_hall_world.tscn"
const GRAND_HOTEL := "res://scenes/worlds/levels/5_grand_hotel_world.tscn"

## The order the win screen walks through the levels. The last one replays itself.
const CHAIN := [DINER, TRUCK_STOP, NIGHT_SHIFT, BANQUET_HALL, GRAND_HOTEL]

## Per level: the restroom's floor (x0, z0, x1, z1), the guards, each locked door with
## the key that opens it (paths from the level root), and a route on the ground (x, z)
## from the spawn point that picks up the keys, reaches the Goal and ends on Start.
const LEVELS := {
	TRUCK_STOP: {
		"restroom": [4, -10, 10, -17],
		"guards": ["WaiterA", "WaiterB", "Cook"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Office/RestroomKey"},
		"route": [
			[0, -4.5], [1, -6], [1, -11], [2.75, -11.4], [2.75, -15.5],  # the key
			[2.75, -11.4], [1, -11], [1, -6], [7, -6], [7, -9], [7, -14.5],  # the Goal
			[7, -6], [0, -6], [0, -4.5], [0, 1],
		],
	},
	NIGHT_SHIFT: {
		"restroom": [2, -14, 10, -19],
		"guards": ["Waiter", "Manager", "Cook", "BreakCook"],
		"locks": {
			"Environment/InnerWalls/StoreroomDoor": "Environment/StaffRoom/StoreroomKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Storeroom/RestroomKey",
		},
		"route": [
			[0, -6.5], [0, -15], [-3, -15], [-3, -17.8],  # storeroom key
			[-3, -15], [0, -15], [0, -11], [4.4, -11], [4.4, -13.2], [8.9, -13.2], [8.9, -11.5],  # restroom key
			[8.9, -13.2], [4.4, -13.2], [4.4, -11], [0, -11], [0, -15], [4, -15], [7, -17.2],  # the Goal
			[4, -15], [0, -15], [0, -6.5], [0, 1],
		],
	},
	BANQUET_HALL: {
		"restroom": [6, -14, 12, -21],
		"guards": ["Waiter1", "Waiter2", "Waiter3", "Cook1", "Cook2"],
		"locks": {"Environment/InnerWalls/RestroomDoor": "Environment/Kitchen/RestroomKey"},
		"route": [
			[0, -4.5], [-3, -4.5], [-3, -15.6], [4.85, -15.6], [4.85, -19.5],  # the key
			[4.85, -15.6], [-3, -15.6], [-3, -13], [9, -13], [9, -19.2],  # the Goal
			[9, -13], [2.6, -13], [2.6, -4.5], [0, -4.5], [0, 1],
		],
	},
	GRAND_HOTEL: {
		"restroom": [10, -14, 14, -25],
		"guards": ["Receptionist", "Bellhop", "Porter", "RestaurantWaiter", "Cook1", "Cook2", "Manager"],
		"locks": {
			"Environment/InnerWalls/OfficeDoor": "Environment/Lobby/OfficeKey",
			"Environment/InnerWalls/PantryDoor": "Environment/Office/PantryKey",
			"Environment/InnerWalls/RestroomDoor": "Environment/Pantry/RestroomKey",
		},
		"route": [
			[0, -5.5], [9.9, -6.6],  # office key, from the customer side of reception
			[0, -6.6], [0, -12], [7, -12], [7, -15], [7.75, -16], [7.75, -19.5],  # pantry key
			[7.75, -16], [7, -15], [7, -12], [-7, -12], [-7, -15.4], [-11, -15.4], [-11, -19.3],
			[-11, -21], [-12.85, -23.5],  # restroom key
			[-11, -21], [-11, -19.3], [-11, -15.4], [-7, -15.4], [-7, -12], [11, -12], [11, -15],
			[12, -23],  # the Goal
			[11, -15], [11, -12], [0, -12], [0, -5.5], [0, 1],
		],
	},
}

var level: World


func _load(path: String) -> World:
	var lvl: World = load(path).instantiate()
	# Old texture UIDs in the shared wall scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	# A paused tree would stop GUT as well, so the end screens mustn't pause it.
	for screen_name in ["GameOverScreen", "WinScreen"]:
		lvl.get_node(screen_name).pause_game = false
	return lvl


func _enter(path: String) -> void:
	level = _load(path)
	add_child_autofree(level)


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _rect(r: Array) -> Rect2:
	return Rect2(Vector2(r[0], r[3]), Vector2(r[2] - r[0], r[1] - r[3]))


func _wait_for_navmesh() -> RID:
	var region: NavigationRegion3D = level.get_node("Environment")
	var map: RID = region.get_world_3d().navigation_map
	# Every level shares the root viewport's map. Wait until its polygons come from this
	# level: a region joins a sync or two before its polygons do, and the last test's level
	# may still be there. The map can't be queried before its first sync.
	for i in 120:
		if NavigationServer3D.map_get_iteration_id(map) > 0 \
				and NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO) == region.get_rid():
			return map
		await wait_physics_frames(1)
	fail_test("the navmesh of %s never reached the navigation map" % level.scene_file_path)
	return map


## Guards out of the way, so the route check tests the layout and not stealth timing.
func _park_guards() -> void:
	for guard_name in LEVELS[level.scene_file_path].guards:
		var guard: Node3D = level.get_node(guard_name)
		guard.process_mode = Node.PROCESS_MODE_DISABLED
		guard.global_position = Vector3(60, 0, 60)


## Sweeps the player's capsule from a to b (on the ground) and returns how far it gets,
## from 0 to 1. Anything the player collides with stops it, apart from guards.
func _sweep(a: Vector2, b: Vector2) -> float:
	var player: CharacterBody3D = level.get_node("Player")
	var shape_node: CollisionShape3D = player.get_node("CollisionShape3D")
	var params := PhysicsShapeQueryParameters3D.new()
	# 5 cm shorter at each end, so it doesn't start out touching the floor, and doesn't
	# catch on door lintels the 1.6 m player only just clears.
	var capsule := (shape_node.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	capsule.height -= 0.1
	params.shape = capsule
	params.transform = Transform3D(Basis(), Vector3(a.x, shape_node.position.y, a.y))
	params.motion = Vector3(b.x - a.x, 0, b.y - a.y)
	params.collision_mask = player.collision_mask & ~(1 << 2)  # not the Enemy layer
	params.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.cast_motion(params)[0]


func _doorway(door: Node3D) -> Array:
	# Door scenes hinge at their origin with the 1 m panel along local +X.
	var center: Vector3 = door.global_transform * Vector3(0.5, 0, 0)
	var across: Vector3 = door.global_transform.basis.z.normalized()
	var c := Vector2(center.x, center.z)
	var d := Vector2(across.x, across.z)
	return [c + d, c - d]


func test_levels_chain_from_the_diner_to_the_last() -> void:
	for i in CHAIN.size():
		var lvl: World = autofree(_load(CHAIN[i]))
		var expected: String = CHAIN[i + 1] if i + 1 < CHAIN.size() else ""
		assert_eq(lvl.next_level, expected, "%s moves on to the next level" % CHAIN[i])
		if expected != "":
			assert_true(ResourceLoader.exists(expected), "%s exists" % expected)


func test_win_screen_offers_the_next_level() -> void:
	_enter(TRUCK_STOP)
	level._on_goal_body_entered(level.get_node("Player"))
	level._on_start_body_entered(level.get_node("Player"))
	var screen: EndScreen = level.get_node("WinScreen")
	assert_eq(screen.next_scene, NIGHT_SHIFT, "the win screen moves on to level 3")
	assert_eq(screen.get_node("Root/Text/Hint").text, screen.next_scene_hint)


func test_goal_is_in_the_restroom_safe_zone(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	var room := _rect(LEVELS[path].restroom)
	var goal: Area3D = level.get_node("Goal")
	assert_true(room.has_point(_xz(goal)), "Goal is in the restroom")
	var zone: CollisionShape3D = level.get_node("ToiiletSafeZone/CollisionShape3D")
	var size := (zone.shape as BoxShape3D).size
	var zone_rect := Rect2(_xz(zone) - Vector2(size.x, size.z) / 2, Vector2(size.x, size.z))
	assert_almost_eq(zone_rect.position, room.position, Vector2.ONE * 0.01, "safe zone fills the restroom")
	assert_almost_eq(zone_rect.size, room.size, Vector2.ONE * 0.01, "safe zone fills the restroom")
	assert_gt(level.get_node("Player").global_position.z, -3.0, "player starts in front of the building")


func test_locked_doors_have_keys_and_block_the_way(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	await wait_physics_frames(2)
	var locks: Dictionary = LEVELS[path].locks
	for door_path in locks:
		var door: Node3D = level.get_node(door_path)
		var key: Node = level.get_node_or_null(locks[door_path])
		assert_true(door.locked, "%s starts locked" % door_path)
		assert_not_null(key, "%s exists" % locks[door_path])
		if key:
			assert_eq(key.door, door, "%s opens %s" % [locks[door_path], door_path])
		var ends := _doorway(door)
		assert_lt(_sweep(ends[0], ends[1]), 1.0, "%s blocks the doorway while locked" % door_path)
		door.unlock()
		await wait_physics_frames(2)
		assert_eq(_sweep(ends[0], ends[1]), 1.0, "%s lets the player through once unlocked" % door_path)


func test_locks_have_their_own_marks_and_keys_match(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	var seen := {}
	var locks: Dictionary = LEVELS[path].locks
	for door_path in locks:
		var door: Node3D = level.get_node(door_path)
		var key: KeyPickup = level.get_node(locks[door_path])
		assert_ne(door.mark_shape, LockMark.Shape.NONE, "%s has a lock mark" % door_path)
		assert_false(seen.has(door.mark_shape), "%s's shape isn't used by another lock" % door_path)
		seen[door.mark_shape] = true
		assert_eq(key.get_mark(), [door.mark_shape, door.mark_colour], "%s hangs %s's mark" % [key.name, door_path])


func test_diner_restroom_door_is_marked() -> void:
	_enter(DINER)
	var door: Node3D = level.get_node("Environment/InnerWalls/RestroomDoor")
	assert_eq([door.mark_shape, door.mark_colour], LockMark.PRESETS[0], "the red circle")


func test_guard_routes_are_on_the_navmesh(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	var map := await _wait_for_navmesh()
	for guard_name in LEVELS[path].guards:
		var guard: Node = level.get_node(guard_name)
		var points: Array = guard.patrol_path.get_children()
		for i in points.size():
			var waypoint: Node3D = points[i]
			var on_mesh := NavigationServer3D.map_get_closest_point(map, waypoint.global_position)
			var gap := Vector2(on_mesh.x, on_mesh.z).distance_to(_xz(waypoint))
			assert_lt(gap, 0.6, "%s/%s is on the navmesh" % [guard_name, waypoint.name])
			# And the guard can walk on from it to the next one.
			var next: Node3D = points[(i + 1) % points.size()]
			var route := NavigationServer3D.map_get_path(map, waypoint.global_position, next.global_position, true)
			var reached := Vector2(route[-1].x, route[-1].z) if route.size() > 0 else Vector2.INF
			assert_lt(reached.distance_to(_xz(next)), 0.6,
					"%s can walk from %s to %s" % [guard_name, waypoint.name, next.name])


func test_level_can_be_completed(path = use_parameters(LEVELS.keys())) -> void:
	_enter(path)
	_park_guards()
	await wait_physics_frames(2)
	var player: CharacterBody3D = level.get_node("Player")
	var at := _xz(player)
	for point in LEVELS[path].route:
		var to := Vector2(point[0], point[1])
		var reach := _sweep(at, to)
		assert_eq(reach, 1.0, "%s: the way from %s to %s is clear" % [path.get_file(), at, to])
		if reach < 1.0:
			return
		player.global_position = Vector3(to.x, 0, to.y)
		player.velocity = Vector3.ZERO
		at = to
		await wait_physics_frames(3)
	for door_path in LEVELS[path].locks:
		assert_null(level.get_node_or_null(LEVELS[path].locks[door_path]), "picked up the key for %s" % door_path)
	assert_true(level.has_reached_goal, "reached the Goal")
	assert_true(level.has_won, "got back to Start and won")
	assert_true(level.get_node("WinScreen").visible, "win screen is showing")

extends GutTest
## There is nowhere in a level the player can stand, in plain sight, that no guard can
## get to: beside a booth, between a table and a wall, against the front wall. The only
## places guards can't follow are the restroom and the locked rooms listed as safe below.
##
## The sweep walks a grid outwards from the front door with the player's capsule, and asks
## for every spot whether some guard's path to it ends close enough to catch him, with
## nothing in the way of the guard's sight. The chases then run the real guard.

const DINER := "res://scenes/worlds/levels/1_diner_world.tscn"

## Per level: the building's floor (x0, z0, x1, z1), and the rooms that are safe on
## purpose, because no guard goes in (see docs/levels).
const LEVELS := {
	DINER: {"building": [-8, -3, 8, -15], "safe_rooms": []},
	"res://scenes/worlds/levels/2_truck_stop_world.tscn": {"building": [-10, -3, 10, -17], "safe_rooms": []},
	"res://scenes/worlds/levels/3_night_shift_world.tscn": {
		"building": [-10, -3, 10, -19], "safe_rooms": [[2, -8, 10, -14]],  # the storeroom
	},
	"res://scenes/worlds/levels/4_banquet_hall_world.tscn": {"building": [-12, -3, 12, -21], "safe_rooms": []},
	"res://scenes/worlds/levels/5_grand_hotel_world.tscn": {
		"building": [-14, -3, 14, -25], "safe_rooms": [[-14, -20, -10, -25]],  # the pantry
	},
	"res://scenes/worlds/levels/6_startup_office_world.tscn": {"building": [-8, -3, 8, -15], "safe_rooms": []},
	"res://scenes/worlds/levels/7_call_centre_world.tscn": {"building": [-12, -3, 12, -19], "safe_rooms": []},
	"res://scenes/worlds/levels/8_law_firm_world.tscn": {"building": [-12, -3, 12, -21], "safe_rooms": []},
	"res://scenes/worlds/levels/9_headquarters_world.tscn": {"building": [-14, -3, 14, -23], "safe_rooms": []},
	"res://scenes/worlds/levels/10_executive_tower_world.tscn": {"building": [-14, -3, 14, -27], "safe_rooms": []},
	"res://scenes/worlds/levels/11_building_plot_world.tscn": {"building": [-10, -3, 10, -19], "safe_rooms": []},
	"res://scenes/worlds/levels/12_roadworks_world.tscn": {
		"building": [-12, -3, 12, -23], "safe_rooms": [[-12, -8, -9.9, -14]],  # the end of the west trench
	},
	"res://scenes/worlds/levels/13_scaffold_yard_world.tscn": {"building": [-12, -3, 12, -21], "safe_rooms": []},
	"res://scenes/worlds/levels/14_crane_yard_world.tscn": {
		"building": [-14, -3, 14, -25], "safe_rooms": [[-1.5, -11.5, 1.5, -14.5]],  # the island
	},
	"res://scenes/worlds/levels/15_high_rise_world.tscn": {
		# The lift shaft, and the far side of the store's pit.
		"building": [-14, -3, 14, -29], "safe_rooms": [[-14, -20, -4, -29], [11.8, -10, 14, -16]],
	},
	"res://scenes/worlds/levels/16_toy_museum_world.tscn": {"building": [-8, -3, 8, -19], "safe_rooms": []},
	"res://scenes/worlds/levels/17_art_gallery_world.tscn": {"building": [-12, -3, 12, -17], "safe_rooms": []},
	"res://scenes/worlds/levels/18_maritime_museum_world.tscn": {"building": [-12, -3, 12, -21], "safe_rooms": []},
	"res://scenes/worlds/levels/19_dinosaur_hall_world.tscn": {"building": [-16, -3, 16, -23], "safe_rooms": []},
	"res://scenes/worlds/levels/20_national_museum_world.tscn": {"building": [-16, -3, 16, -25], "safe_rooms": []},
	"res://scenes/worlds/levels/21_health_centre_world.tscn": {"building": [-8, -3, 8, -19], "safe_rooms": []},
	"res://scenes/worlds/levels/22_dental_practice_world.tscn": {"building": [-12, -3, 12, -17], "safe_rooms": []},
	"res://scenes/worlds/levels/23_childrens_ward_world.tscn": {"building": [-12, -3, 12, -21], "safe_rooms": []},
	"res://scenes/worlds/levels/24_accident_emergency_world.tscn": {"building": [-16, -3, 16, -21], "safe_rooms": []},
	"res://scenes/worlds/levels/25_general_hospital_world.tscn": {"building": [-16, -3, 16, -25], "safe_rooms": []},
}

## Fine enough to get through the 1 m doorways. Every other spot is checked.
const STEP := 0.1
const DOORWAY_DEPTH := 0.6
const LAYER_ENVIRONMENT := 1
const LAYER_INTERACTABLE := 1 << 4
const LAYER_SAFEZONE := 1 << 5
const LAYER_DOOR := 1 << 6

var level: World
var map: RID
var space: PhysicsDirectSpaceState3D
var body := PhysicsShapeQueryParameters3D.new()


func _enter(path: String) -> void:
	level = load(path).instantiate()
	# Old texture UIDs in the shared wall scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	# A paused tree would stop GUT as well, so the end screens mustn't pause it.
	for screen_name in ["GameOverScreen", "WinScreen"]:
		level.get_node(screen_name).pause_game = false
	add_child_autofree(level)
	for door in _doors():
		door.unlock()
	# Moving cover: it's never in one place for long, so nothing is hidden behind it for good.
	for panel in level.find_children("Panel*", "AnimatableBody3D", true, false):
		panel.free()
	var region: NavigationRegion3D = level.get_node("Environment")
	map = region.get_world_3d().navigation_map
	space = region.get_world_3d().direct_space_state
	# Every level shares the root viewport's map, so wait until its polygons are this level's.
	for i in 120:
		if NavigationServer3D.map_get_iteration_id(map) > 0 \
				and NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO) == region.get_rid():
			return
		await wait_physics_frames(1)
	fail_test("the navmesh of %s never reached the navigation map" % path)


func _doors() -> Array:
	return level.find_children("*", "", true, false).filter(func(n): return n.has_method("unlock"))


func _guards() -> Array:
	return get_tree().get_nodes_in_group("guards").filter(func(g): return level.is_ancestor_of(g))


func _rect(r: Array) -> Rect2:
	return Rect2(Vector2(r[0], r[3]), Vector2(r[2] - r[0], r[1] - r[3]))


## True if the player's capsule fits at p, a hair smaller so that touching a wall is fine.
func _fits(p: Vector3) -> bool:
	if body.shape == null:
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.29
		capsule.height = 1.5
		body.shape = capsule
		body.collision_mask = LAYER_ENVIRONMENT | LAYER_INTERACTABLE
	body.transform.origin = p + Vector3(0, 0.82, 0)
	return space.intersect_shape(body, 1).is_empty()


## Not over a pit, or on something that moves about over one.
func _on_the_ground(p: Vector3) -> bool:
	var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.1, 0),
			p + Vector3(0, -0.3, 0), LAYER_ENVIRONMENT))
	return not under.is_empty() and not under.collider is AnimatableBody3D


func _in_safe_zone(p: Vector3) -> bool:
	var params := PhysicsPointQueryParameters3D.new()
	params.position = p + Vector3(0, 0.8, 0)
	params.collision_mask = LAYER_SAFEZONE
	return not space.intersect_point(params, 1).is_empty()


## The same line as the guard's RayToPlayer: from his head to the player's feet.
func _in_sight(from: Vector3, p: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3(0, 1.5, 0),
			p + Vector3(0, 0.02, 0), LAYER_ENVIRONMENT | LAYER_SAFEZONE | LAYER_DOOR)).is_empty()


## A shut door hides whoever stands in its doorway, so those spots don't count.
func _in_doorway(p: Vector3, doors: Array) -> bool:
	return doors.any(func(door):
		var local: Vector3 = door.to_local(p)
		return local.x > -0.2 and local.x < 1.2 and absf(local.z) < DOORWAY_DEPTH)


## Every spot in the building the player can walk to from the front door, on the grid.
func _spots(building: Rect2) -> Array[Vector3]:
	var start := Vector2i(0, -45)
	var tried := {start: true}
	var todo: Array[Vector2i] = [start]
	var spots: Array[Vector3] = []
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		var p := Vector3(cell.x * STEP, 0, cell.y * STEP)
		if not building.has_point(Vector2(p.x, p.z)) or not _fits(p):
			continue
		if (cell.x + cell.y) % 2 == 0:
			spots.append(p)
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not tried.has(cell + side):
				tried[cell + side] = true
				todo.append(cell + side)
	return spots


func _describe(spots: Array) -> String:
	return ", ".join(spots.slice(0, 6).map(func(p): return "(%.1f, %.1f)" % [p.x, p.z]))


func test_guards_can_reach_everywhere_the_player_can_be_seen(path = use_parameters(LEVELS.keys())) -> void:
	await _enter(path)
	var doors := _doors()
	var safe_rooms: Array = LEVELS[path].safe_rooms.map(_rect)
	var homes := _guards().map(func(g): return g.patrol_path.get_child(0).global_position)
	var spots := _spots(_rect(LEVELS[path].building))
	assert_gt(spots.size(), 2000, "the sweep got past the front door")

	var out_of_reach := []
	for p in spots:
		if not _on_the_ground(p) or _in_safe_zone(p) or _in_doorway(p, doors) \
				or safe_rooms.any(func(room): return room.has_point(Vector2(p.x, p.z))):
			continue
		var reached := homes.any(func(home):
			var route := NavigationServer3D.map_get_path(map, home, p, true)
			if route.is_empty():
				return false
			var end := Vector3(route[-1].x, 0, route[-1].z)
			return end.distance_to(p) <= 1.0 and _in_sight(end, p))
		if not reached:
			out_of_reach.append(p)
	assert_eq(out_of_reach.size(), 0, "spots no guard can catch the player in, such as " + _describe(out_of_reach))


func test_safe_zones_stay_out_of_the_other_rooms(path = use_parameters(LEVELS.keys())) -> void:
	await _enter(path)
	var shape: CollisionShape3D = level.get_node("ToiiletSafeZone/CollisionShape3D")
	var goal: Vector3 = level.get_node("Goal").global_position
	# The restroom, measured from the walls round the Goal rather than from the zone itself.
	var walls := []
	for way in [Vector3.LEFT, Vector3.RIGHT]:
		var ray := PhysicsRayQueryParameters3D.create(goal + Vector3(0, 1.8, 0),
				goal + Vector3(0, 1.8, 0) + way * 20, LAYER_ENVIRONMENT)
		walls.append(space.intersect_ray(ray).position.x)
	var half: float = (shape.shape as BoxShape3D).size.x / 2
	assert_between(shape.global_position.x - half, walls[0] - 0.4, walls[0] + 0.4, "west side of the restroom safe zone")
	assert_between(shape.global_position.x + half, walls[1] - 0.4, walls[1] + 0.4, "east side of the restroom safe zone")

	# A player hugging the inside of the front wall stands at about z -3.47.
	var building := _rect(LEVELS[path].building)
	var hidden := []
	for i in int(building.size.x / 0.25):
		var p := Vector3(building.position.x + i * 0.25, 0, -3.47)
		if _in_safe_zone(p):
			hidden.append(p)
	assert_eq(hidden.size(), 0, "the pavement's safe zone reaches indoors at " + _describe(hidden))


func test_guard_catches_the_player_beside_the_end_booth() -> void:
	await _enter(DINER)
	var player: CharacterBody3D = level.get_node("Player")
	player.global_position = Vector3(7.3, 0, -4.3)
	var waiter: Node3D = level.get_node("Waiter")
	waiter.global_position = Vector3(7.0, 0, -7.5)
	waiter.rotation.y = PI  # facing the front windows, and the player
	await wait_until(func(): return level.is_game_over, 5.0)
	assert_true(level.is_game_over, "the waiter squeezes in beside the booth, but is at %s" % waiter.global_position)


## The path is worked out again every time the player moves. That must not send a guard who
## is already in the doorway back to where the door's navigation link starts.
func test_guard_chases_a_moving_target_through_a_door(side = use_parameters([1, -1])) -> void:
	await _enter(DINER)
	var link: Node3D = level.get_node("Environment/InnerWalls/KitchenDoorLink")
	var cook: CharacterBody3D = level.get_node("Cook")
	cook.get_node("BeehaveTree").free()
	# He comes at the doorway from an angle, as he did when he used to get stuck in it.
	var start := NavigationServer3D.map_get_closest_point(map, link.global_position + Vector3(1, 0, 2.0 * side))
	cook.global_position = Vector3(start.x, 0, start.z)
	var target := link.global_position + Vector3(-1, 0, -2.0 * side)
	var crossed := func(): return (cook.global_position.z - link.global_position.z) * side < -0.8
	for frame in 300:
		if crossed.call():
			break
		cook.set_target_position(target + Vector3(0.05 * sin(frame * 0.3), 0, 0.05 * cos(frame * 0.3)))
		await get_tree().physics_frame  # every single frame, as a real chase does
	assert_true(crossed.call(), "the cook gets through the door, but is at %s" % cook.global_position)

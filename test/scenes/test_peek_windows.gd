extends GutTest
## The windows the player can look through in levels 1 to 25: each shows the room behind it,
## he can get to it, and most of the others are covered.

const LEVELS := [
	"1_diner_world",
	"2_truck_stop_world",
	"3_night_shift_world",
	"4_banquet_hall_world",
	"5_grand_hotel_world",
	"6_startup_office_world",
	"7_call_centre_world",
	"8_law_firm_world",
	"9_headquarters_world",
	"10_executive_tower_world",
	"11_building_plot_world",
	"12_roadworks_world",
	"13_scaffold_yard_world",
	"14_crane_yard_world",
	"15_high_rise_world",
	"16_toy_museum_world",
	"17_art_gallery_world",
	"18_maritime_museum_world",
	"19_dinosaur_hall_world",
	"20_national_museum_world",
	"21_health_centre_world",
	"22_dental_practice_world",
	"23_childrens_ward_world",
	"24_accident_emergency_world",
	"25_general_hospital_world",
]
## By file name, since each set of levels has its own copies of the wall pieces.
const WALL_WINDOW := "wall_window.tscn"
const COVERED_WINDOWS := ["wall_window_curtains.tscn", "wall_window_blinds.tscn"]
const STEP := 0.25

var level: World
var windows: Array[Node]


func _load(level_name: String) -> void:
	level = load("res://scenes/worlds/levels/%s.tscn" % level_name).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	level.process_mode = Node.PROCESS_MODE_DISABLED
	# Disabled bodies would leave the physics space, and these tests query it.
	for body: CollisionObject3D in level.find_children("*", "CollisionObject3D", true, false):
		body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	add_child_autofree(level)
	windows = level.get_node("PeekWindows").get_children()


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func test_every_open_window_shows_its_room(level_name = use_parameters(LEVELS)) -> void:
	_load(level_name)
	var walls := level.get_node("Environment/OuterWalls").get_children().filter(func(n):
		return n.scene_file_path.get_file() == WALL_WINDOW)
	assert_gt(walls.size(), 0)
	assert_eq(windows.size(), walls.size(), "one each")
	for wall: Node3D in walls:
		var here := windows.filter(func(w): return w.global_transform.is_equal_approx(wall.global_transform))
		assert_eq(here.size(), 1, "%s can be looked through" % wall.name)
		if here:
			assert_true(here[0].room.has_point(_flat(wall.global_position - wall.global_basis.z)), "into the room behind it")
			assert_false(here[0].room.has_point(_flat(wall.global_position + wall.global_basis.z)), "from outside")


## Only a few windows per level are open, and at least one of them is worth finding: it
## shows a key. The rest have curtains or blinds and can't be looked through.
func test_only_a_few_windows_are_open(level_name = use_parameters(LEVELS)) -> void:
	_load(level_name)
	assert_between(windows.size(), 2, 3, "%s's open windows" % level_name)
	var covered := level.get_node("Environment/OuterWalls").get_children().filter(func(n):
		return n.scene_file_path.get_file() in COVERED_WINDOWS)
	assert_gt(covered.size(), windows.size(), "most are covered")
	for wall: Node3D in covered:
		assert_false(windows.any(func(w): return w.global_position.distance_to(wall.global_position) < 0.1),
				"%s can't be looked through" % wall.name)
	var keys := level.find_children("*", "KeyPickup", true, false)
	assert_true(keys.any(func(k): return windows.any(func(w): return w.room.has_point(_flat(k.global_position)))),
			"%s: a window shows a key" % level_name)


## Floods out over the ground from where the player starts, keeping outside, and checks that
## he sets off every window.
func test_player_can_get_to_every_window(level_name = use_parameters(LEVELS)) -> void:
	_load(level_name)
	await wait_physics_frames(2)
	var player: CharacterBody3D = level.get_node("Player")
	var shape: CollisionShape3D = player.get_node("CollisionShape3D")
	var space := level.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = shape.shape
	body.collision_mask = 1
	var spot := PhysicsShapeQueryParameters3D.new()
	spot.shape = shape.shape
	spot.collision_mask = 8
	spot.collide_with_areas = true
	spot.collide_with_bodies = false
	var reached := {}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	while queue:
		var cell: Vector2i = queue.pop_back()
		# Lifted a little, so standing on the ground doesn't count.
		body.transform.origin = Vector3(cell.x * STEP, shape.position.y + 0.05, cell.y * STEP)
		if space.intersect_shape(body, 1):
			continue
		spot.transform = body.transform
		for hit in space.intersect_shape(spot):
			if hit.collider is PeekWindow:
				reached[hit.collider] = true
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			# Not in through the front door.
			var indoors := next.y * STEP < -3.0 and windows.any(func(w): return w.room.has_point(Vector2(next) * STEP))
			if not seen.has(next) and not indoors:
				seen[next] = true
				queue.append(next)
	for window in windows:
		assert_true(reached.has(window), "%s: he can't get to the window at %s" % [level_name, window.global_position])


## An open window has a clear view: no sign or tall prop is in front of the glass.
func test_nothing_hangs_in_an_open_window(level_name = use_parameters(LEVELS)) -> void:
	_load(level_name)
	var props: Array[Node] = level.get_node("Environment/Outside").find_children("*", "MeshInstance3D", true, false)
	props.append_array(level.get_node("Exterior").find_children("*", "MeshInstance3D", true, false))
	for window: Node3D in windows:
		# The middle of the glass and half a metre out from it, above the window boxes.
		var view := window.global_transform * AABB(Vector3(-0.45, 1.05, 0), Vector3(0.9, 0.6, 0.6))
		for mesh: MeshInstance3D in props:
			var bounds := mesh.global_transform * mesh.get_aabb()
			assert_false(view.intersects(bounds), "%s: %s is in front of the window at %s" % [
					level_name, level.get_path_to(mesh), window.global_position])

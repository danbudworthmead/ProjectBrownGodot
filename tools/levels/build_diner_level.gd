extends SceneTree
## Builds res://scenes/worlds/levels/1_diner_world.tscn, the diner level, from code.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_diner_level.gd
##
## The level inherits base_world.tscn. This script places the walls, doors, floors and
## props, moves the Goal and the toilet safe zone into the restroom, locks the restroom
## door and puts its key in the kitchen, adds the guards and their patrol routes, bakes
## the navmesh and saves the scene.
##
## Rerunning it OVERWRITES the scene, including any edits made in the editor. Make layout
## changes here, or stop using the script once the level is being hand-tuned.
##
## Layout (Godot coordinates; the camera looks towards -Z, so the street is at +Z):
##
##   z = -15  +---------------------------------+------------+
##            |  KITCHEN          (cook patrol) |  RESTROOM  |
##            |  counters, fridge, island with  |  toilet =  |
##            |  the restroom KEY on it         |  Goal +    |
##   z = -10  +------ window -- door -----------+-- LOCKED --+   safe zone
##            |  jukebox     staff side behind counter   |   |
##            |  booth       [ counter + stools x 6 ]    |   |   <- restroom corridor
##            |              (waiter patrols the aisle)  |   |
##            |  booth   booth     entrance     booth   booth|
##   z =  -3  +------------------- door ---------------------+
##                 sidewalk, then the parking lot; the player starts here (Start, safe zone)
##           x = -8                 x = 0               x = 4   x = 8

const OUT := "res://scenes/worlds/levels/1_diner_world.tscn"
const BASE := "res://scenes/worlds/base_world.tscn"
const PROPS := "res://scenes/props/diner/%s.tscn"
const STRUCT := "res://scenes/structures/%s.tscn"
const FURN := "res://scenes/furniture/%s.tscn"
const GUARD := "res://scenes/characters/guard/guard.tscn"
const Dresser := preload("res://tools/levels/exterior_dresser.gd")
const Seater := preload("res://tools/levels/customer_seater.gd")
const WindowPlacer := preload("res://tools/levels/window_placer.gd")
# Short names for seating customers.
const Look = Customer.Look
const Dish = Customer.Dish
const Drink = Customer.Drink
const Meal = Customer.State

# Palette colours (Resurrect 64) for the plain floor materials.
const ASPHALT := Color("#3e3546")
const SIDEWALK := Color("#9babb2")
const GRASS := Color("#547e64")
const LINE := Color("#c7dcd0")
const KITCHEN_TILE := Color("#966c6c")
const CHECKER_DARK := Color("#2e222f")
const CHECKER_LIGHT := Color("#c7dcd0")

var level: Node3D
var env: NavigationRegion3D
var restroom_door: Node3D


func _initialize() -> void:
	# Start from an empty scene that inherits base_world, opened the way the editor opens
	# it, so the saved scene keeps inheriting base_world instead of copying its nodes.
	var stub := FileAccess.open(OUT, FileAccess.WRITE)
	stub.store_string('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="%s" id="1_base"]\n\n'
			% BASE + '[node name="DinerWorld" instance=ExtResource("1_base")]\n')
	stub.close()
	var scene: PackedScene = ResourceLoader.load(OUT, "", ResourceLoader.CACHE_MODE_IGNORE)
	level = scene.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	# Keep the player and guards from moving (and saving moved positions) while we build.
	level.process_mode = Node.PROCESS_MODE_DISABLED
	get_root().add_child.call_deferred(level)
	await process_frame
	env = level.get_node("Environment")
	# Winning moves on to level 2 (built by build_truck_stop_level.gd).
	level.next_level = "res://scenes/worlds/levels/2_truck_stop_world.tscn"

	build_ground()
	build_outer_walls()
	build_inner_walls()
	build_dining_room()
	build_kitchen()
	build_restroom()
	build_outside()
	place_goal_and_safe_zones()
	build_guards()
	build_customers()
	build_exterior()
	# The dining room and the kitchen. The restroom has no windows.
	WindowPlacer.add_to(self, [Rect2(-8, -10, 16, 7), Rect2(-8, -15, 12, 5)])
	bake_navmesh()
	save()
	quit()


# -- helpers -----------------------------------------------------------------

func own(node: Node) -> void:
	node.owner = level
	if node.scene_file_path.is_empty():
		for child in node.get_children():
			own(child)


func group(parent: Node, name: String) -> Node3D:
	var n := Node3D.new()
	n.name = name
	parent.add_child(n)
	own(n)
	return n


func place(path: String, parent: Node, pos: Vector3, rot_y := 0.0, name := "") -> Node3D:
	# Instance edit state lets the saved scene store only what differs from the placed scene.
	var n: Node3D = load(path).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	if name != "":
		n.name = name
	parent.add_child(n, true)
	n.position = pos
	n.rotation_degrees = Vector3(0, rot_y, 0)
	own(n)
	return n


func prop(prop_name: String, parent: Node, pos: Vector3, rot_y := 0.0) -> Node3D:
	return place(PROPS % prop_name, parent, pos, rot_y)


func colour_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


func floor_plane(parent: Node, name: String, center: Vector3, size: Vector2, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	var mesh := PlaneMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = center
	parent.add_child(mi)
	own(mi)


func checker_material() -> StandardMaterial3D:
	# 0.5 m black-and-white diner tiles, in world space so any floor shape lines up.
	var img := Image.create_empty(2, 2, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, CHECKER_LIGHT)
	img.set_pixel(1, 1, CHECKER_LIGHT)
	img.set_pixel(1, 0, CHECKER_DARK)
	img.set_pixel(0, 1, CHECKER_DARK)
	var m := StandardMaterial3D.new()
	m.resource_name = "DinerChecker"
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE
	m.roughness = 0.6
	return m


# -- structure -----------------------------------------------------------------

func build_ground() -> void:
	var ground := group(env, "Ground")
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position = Vector3(0, -0.5, -6)
	body.add_child(shape)
	ground.add_child(body)
	own(body)

	floor_plane(ground, "Grass", Vector3(0, -0.01, -6), Vector2(60, 60), colour_material(GRASS))
	floor_plane(ground, "ParkingLot", Vector3(0, 0, 5.5), Vector2(26, 13), colour_material(ASPHALT))
	floor_plane(ground, "Sidewalk", Vector3(0, 0.005, -1.4), Vector2(20, 3.2), colour_material(SIDEWALK))
	floor_plane(ground, "DiningFloor", Vector3(0, 0.01, -6.5), Vector2(16, 7), checker_material())
	floor_plane(ground, "KitchenFloor", Vector3(-2, 0.01, -12.5), Vector2(12, 5), colour_material(KITCHEN_TILE))
	floor_plane(ground, "RestroomFloor", Vector3(6, 0.01, -12.5), Vector2(4, 5),
			load("res://materials/bathroom_floor/bathroom_floor.tres"))


func build_outer_walls() -> void:
	# Same 16 x 12 shell as the tutorial: straight pieces centred on the 2 m grid,
	# corners on the building's corners. Rotation turns each piece's outside outwards.
	var walls := group(env, "OuterWalls")
	# The player can look in through "wall_window". The other windows are covered.
	var front := {-6: "wall_window_curtains", -4: "wall_straight", -2: "wall_window_curtains", 0: "wall_door",
			2: "wall_window", 4: "wall_straight", 6: "wall_window_curtains"}
	for x in front:
		place(STRUCT % front[x], walls, Vector3(x, 0, -3), 0)
	var back := {-6: "wall_window_blinds", -4: "wall_straight", -2: "wall_straight", 0: "wall_window",
			2: "wall_straight", 4: "wall_straight", 6: "wall_straight"}
	for x in back:
		place(STRUCT % back[x], walls, Vector3(x, 0, -15), 180)
	var east := {-5: "wall_straight", -7: "wall_window_curtains", -9: "wall_straight", -11: "wall_straight",
			-13: "wall_straight"}
	for z in east:
		place(STRUCT % east[z], walls, Vector3(8, 0, z), 90)
	var west := {-5: "wall_straight", -7: "wall_window_curtains", -9: "wall_straight", -11: "wall_window_blinds",
			-13: "wall_straight"}
	for z in west:
		place(STRUCT % west[z], walls, Vector3(-8, 0, z), -90)
	place(STRUCT % "wall_corner", walls, Vector3(8, 0, -3), 0)
	place(STRUCT % "wall_corner", walls, Vector3(8, 0, -15), 90)
	place(STRUCT % "wall_corner", walls, Vector3(-8, 0, -15), 180)
	place(STRUCT % "wall_corner", walls, Vector3(-8, 0, -3), -90)

	# Front door: hinge on the left edge of the doorway.
	place("res://scenes/interactables/door_01.tscn", walls, Vector3(-0.52, 0, -3.02), 0, "FrontDoor")


func build_inner_walls() -> void:
	var walls := group(env, "InnerWalls")
	# The wall between the dining room and the back rooms, at z = -10.
	var row := {-7: "wall_straight_inner", -5: "wall_straight_inner", -3: "wall_straight_inner",
			-1: "wall_straight_inner_window", 1: "wall_door_inner", 3: "wall_straight_inner",
			5: "wall_straight_inner", 7: "wall_door_inner"}
	for x in row:
		place(STRUCT % row[x], walls, Vector3(x, 0, -10), 180)
	# Partition between the kitchen and the restroom, at x = 4. Sunk 3 mm, so its top does
	# not z-fight with the wall it runs into.
	place(STRUCT % "wall_straight_inner", walls, Vector3(4, -0.003, -11), 90)
	place(STRUCT % "wall_straight_inner", walls, Vector3(4, -0.003, -13), 90)
	place(STRUCT % "wall_straight_inner_half_01", walls, Vector3(4, -0.003, -15), 90)

	place("res://scenes/interactables/door_02.tscn", walls, Vector3(0.5, 0, -10), 0, "KitchenDoor")
	# Locked until the player picks up the key in the kitchen (see build_kitchen).
	restroom_door = place("res://scenes/interactables/door_02.tscn", walls, Vector3(6.5, 0, -10), 0, "RestroomDoor")
	restroom_door.locked = true
	# The red circle, like the first lock in every level (see LockMark.PRESETS). The key
	# in the kitchen hangs the same mark.
	restroom_door.mark_shape = LockMark.PRESETS[0][0]
	restroom_door.mark_colour = LockMark.PRESETS[0][1]

	# The closed kitchen door cuts the navmesh, so guards need a link through it. The
	# restroom gets none: it is a safe zone guards can't enter.
	# Its ends stay close to the door: see nav_link() in level_builder.gd.
	var link := NavigationLink3D.new()
	link.name = "KitchenDoorLink"
	link.position = Vector3(1, 0, -10)
	link.start_position = Vector3(0, 0, 0.6)
	link.end_position = Vector3(0, 0, -0.6)
	walls.add_child(link)
	own(link)


# -- rooms ---------------------------------------------------------------------

func booth_set(parent: Node, center: Vector3, rot_y := 0.0) -> void:
	# Seat, table, seat along the set's local Z, 2.0 deep in total.
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
	prop("booth_seat", parent, center + basis * Vector3(0, 0, 0.7), rot_y)
	prop("booth_table", parent, center, rot_y)
	prop("booth_seat", parent, center + basis * Vector3(0, 0, -0.7), rot_y + 180)


func build_dining_room() -> void:
	var dining := group(env, "DiningRoom")
	# Booths along the front windows, either side of the entrance. Tall cover.
	for x in [-6.0, -3.0, 3.0, 6.0]:
		booth_set(dining, Vector3(x, 0, -4.15))
	# A booth against the west wall, and the jukebox beside it.
	booth_set(dining, Vector3(-6.85, 0, -9.0), 90)
	prop("jukebox", dining, Vector3(-7.55, 0, -6.6), -90)
	prop("potted_plant", dining, Vector3(-7.45, 0, -5.6))

	# The counter: six modules, customers on the south side, staff behind it.
	for i in 6:
		var x := -0.5 + i
		prop("diner_counter", dining, Vector3(x, 0, -8.0), 180)
		prop("counter_stool", dining, Vector3(x, 0, -7.15))
	var top := 0.97
	prop("coffee_machine", dining, Vector3(-0.5, top, -8.15))
	prop("plate_stack", dining, Vector3(0.5, top, -8.1))
	prop("milkshake_mixer", dining, Vector3(1.45, top, -8.0), 180)
	prop("pie_stand", dining, Vector3(2.5, top, -7.95), 180)
	prop("cash_register", dining, Vector3(4.45, top, -8.05))

	# By the entrance, and on the wall behind the counter.
	prop("coat_stand", dining, Vector3(-1.6, 0, -3.6))
	prop("potted_plant", dining, Vector3(1.6, 0, -3.6))
	prop("menu_board", dining, Vector3(3.0, 1.15, -9.84), 180)
	prop("trash_can", dining, Vector3(7.5, 0, -3.5))
	# Against the east wall, on the way to the restroom.
	prop("wet_floor_sign", dining, Vector3(7.45, 0, -5.9), 90)


func build_kitchen() -> void:
	var kitchen := group(env, "Kitchen")
	# Units along the west wall, doors facing east (the furniture pieces face -X by default).
	var tops := ["counter_top_01", "counter_top_hobs_01", "counter_top_hobs_01", "counter_top_sink_01"]
	for i in tops.size():
		var pos := Vector3(-7.73, 0, -10.6 - i)
		place(FURN % "counter_bottom_01", kitchen, pos, 180)
		place(FURN % "counter_front_01", kitchen, pos, 180)
		place(FURN % tops[i], kitchen, pos, 180)
	# Fridge in the back-west corner. The fridge scene has no collider, so give it one.
	var fridge := place(FURN % "fridge_01", kitchen, Vector3(-7.71, 0, -14.45), 180, "Fridge")
	var body := StaticBody3D.new()
	body.name = "FridgeBody"
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(0.75, 1.76, 0.85)
	shape.shape = box
	shape.position = Vector3(-0.23, 0.88, 0)
	body.add_child(shape)
	fridge.add_child(body)
	body.owner = level
	shape.owner = level

	# Prep island (x -4..-2, z -12.1..-13.3): two rows of units back to back, running
	# east-west. The 2 m walkway north of it is the guards' way between the kitchen's two
	# halves; the narrower gap behind it (south) is where the player hides from the cook.
	# Narrow walkways disappear from the navmesh (see bake_navmesh).
	for x in [-3.5, -2.5]:
		for row in [[-12.6, 90.0], [-12.862, -90.0]]:
			var pos := Vector3(x, 0, row[0])
			place(FURN % "counter_bottom_01", kitchen, pos, row[1])
			place(FURN % "counter_front_01", kitchen, pos, row[1])
			place(FURN % "counter_top_01", kitchen, pos, row[1])
	prop("plate_stack", kitchen, Vector3(-3.65, 0.73, -12.75))
	prop("plate_stack", kitchen, Vector3(-2.35, 0.73, -12.7), 90)
	# The restroom key, on the prep island. Reach it from either side of the island.
	var key := place("res://scenes/interactables/key_pickup.tscn", kitchen, Vector3(-3.0, 0.73, -12.73), 0,
			"RestroomKey")
	key.door = restroom_door
	# Cook line along the back wall, facing into the kitchen (+Z). It starts at x = -1 so
	# the walkway past the island stays wide enough for the navmesh (agent radius 0.5).
	var line_tops := ["counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01", "counter_top_sink_01"]
	for i in line_tops.size():
		var pos := Vector3(-0.5 + i, 0, -14.72)
		place(FURN % "counter_bottom_01", kitchen, pos, 90)
		place(FURN % "counter_front_01", kitchen, pos, 90)
		place(FURN % line_tops[i], kitchen, pos, 90)
	prop("coffee_machine", kitchen, Vector3(1.5, 0.73, -14.55), 180)
	prop("trash_can", kitchen, Vector3(3.4, 0, -14.4))


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	prop("toilet", restroom, Vector3(6.5, 0, -14.5), 180)
	prop("restroom_sink", restroom, Vector3(4.37, 0, -12.6), -90)


func build_outside() -> void:
	var outside := group(env, "Outside")
	# Neon sign hung outside the curtained window west of the door, facing the street.
	prop("neon_open_sign", outside, Vector3(-2.0, 1.1, -2.84), 180)
	# Parking bay lines.
	var line_mat := colour_material(LINE)
	for i in 9:
		var mi := MeshInstance3D.new()
		mi.name = "BayLine%d" % i
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.02, 3.0)
		mi.mesh = mesh
		mi.material_override = line_mat
		mi.position = Vector3(-10 + i * 2.5, 0.01, 4.6)
		outside.add_child(mi)
		own(mi)
	prop("potted_plant", outside, Vector3(-3.0, 0, -2.4))
	prop("potted_plant", outside, Vector3(3.0, 0, -2.4))
	prop("trash_can", outside, Vector3(5.0, 0, -2.4))


# -- gameplay ------------------------------------------------------------------

func place_goal_and_safe_zones() -> void:
	# The Goal and the toilet safe zone both move into the restroom (x 4..8, z -10..-15).
	# It gets a box of its own, because base_world's is 6 m wide and would stick out through
	# the partition, leaving a strip of the kitchen where guards can't see or reach the player.
	level.get_node("Goal").position = Vector3(6.3, 0, -13.2)
	var zone: StaticBody3D = level.get_node("ToiiletSafeZone")
	zone.position = Vector3(6, 1, -12.5)
	var shape: CollisionShape3D = zone.get_node("CollisionShape3D")
	var box := BoxShape3D.new()
	box.size = Vector3(4, 3, 5)
	shape.shape = box
	shape.position = Vector3.ZERO
	# Start (0, 0, 1), the player at the origin and the outside safe zone in front of the
	# entrance all keep their base_world positions.


func add_guard(name: String, outfit: GuardModel.Outfit, pos: Vector3, speed: float, waypoints: Array) -> void:
	var paths: Node3D = level.get_node_or_null("PatrolPaths")
	if paths == null:
		paths = group(level, "PatrolPaths")
	var path := group(paths, name + "Path")
	for i in waypoints.size():
		var m := Marker3D.new()
		m.name = "Waypoint%d" % (i + 1)
		m.position = waypoints[i]
		path.add_child(m)
		own(m)
	var guard := place(GUARD, level, pos, 0, name)
	guard.outfit = outfit
	guard.speed = speed
	guard.patrol_path = path


func build_guards() -> void:
	# Waiter: walks the aisle between the booths and the stools, then checks the
	# restroom corridor. Slip past while his back is turned on the walk west.
	add_guard("Waiter", GuardModel.Outfit.WAITER, Vector3(-4.5, 0, -6.2), 2.5, [
		Vector3(-4.5, 0, -6.2),
		Vector3(6.2, 0, -6.2),
		Vector3(6.4, 0, -8.8),
		Vector3(6.2, 0, -6.0),
	])
	# Cook: guards the key. He walks the kitchen east along the cook line, steps out
	# behind the counter towards the register (back to the kitchen door: the moment to
	# slip in), comes back, and walks the kitchen west past the prep island (hide on
	# the island's far side). Watch him through the pass-through window.
	add_guard("Cook", GuardModel.Outfit.COOK, Vector3(-6.0, 0, -11.2), 3.0, [
		Vector3(-6.0, 0, -11.2),
		Vector3(2.5, 0, -12.8),
		Vector3(1.0, 0, -9.2),
		Vector3(4.4, 0, -9.2),
		Vector3(1.0, 0, -9.2),
		Vector3(1.0, 0, -11.2),
	])


func bake_navmesh() -> void:
	var nav := NavigationMesh.new()
	# As wide as the guards' bodies, so they can follow the player into any gap he fits in.
	# The cells have to be this small to measure that. Keep them the same size as
	# navigation/3d/default_cell_size in project.godot, or Godot warns on every load.
	nav.cell_size = 0.1
	nav.agent_radius = 0.3
	nav.agent_height = 1.5
	nav.agent_max_climb = 0.25
	env.navigation_mesh = nav
	env.bake_navigation_mesh(false)
	print("navmesh: %d polygons" % nav.get_polygon_count())


func save() -> void:
	level.process_mode = Node.PROCESS_MODE_INHERIT
	var packed := PackedScene.new()
	var err := packed.pack(level)
	if err != OK:
		push_error("pack failed: %s" % error_string(err))
		return
	err = ResourceSaver.save(packed, OUT)
	print("saved %s: %s" % [OUT, error_string(err)])


# -- outside -------------------------------------------------------------------

## The lunch crowd. They're scenery and don't change how the level plays. The east booth and
## the west wall's stay empty, out of the waiter's way.
func build_customers() -> void:
	var seats := Seater.new(self)
	var booth := Vector3(-6.0, 0, -4.15)
	seats.booth(booth, 0, Seater.NORTH, Seater.WEST, Look.GRANNY, Dish.PIE, Drink.COFFEE, Meal.EATING)
	seats.booth(booth, 0, Seater.SOUTH, Seater.WEST, Look.KID, Dish.SUNDAE, Drink.MILKSHAKE, Meal.CALLING)
	seats.booth(Vector3(-3.0, 0, -4.15), 0, Seater.NORTH, Seater.MIDDLE, Look.TRUCKER, Dish.STEAK, Drink.COFFEE,
			Meal.CALLING)
	booth = Vector3(3.0, 0, -4.15)
	seats.booth(booth, 0, Seater.NORTH, Seater.WEST, Look.TEEN, Dish.BURGER, Drink.MILKSHAKE, Meal.EATING)
	seats.booth(booth, 0, Seater.SOUTH, Seater.WEST, Look.NIGHTHAWK, Dish.PANCAKES, Drink.SODA, Meal.READING)
	# At the counter, clear of the coffee machine, the milkshake mixer and the till.
	seats.stool(Vector3(0.5, 0, -7.15), Look.SALESMAN, Dish.BURGER, Drink.COFFEE, Meal.EATING)
	seats.stool(Vector3(3.5, 0, -7.15), Look.GENT, Dish.PIE, Drink.COFFEE, Meal.READING)


## A roadside diner on a sunny morning: picket fence, chrome-and-fins cars, a patio.
func build_exterior() -> void:
	var out := Dresser.new(self, 8, -15, 101)
	out.bay_lines = 9
	out.ground()
	out.perimeter("fence_picket", "fence_picket", "fence_picket")
	# The front of the building.
	out.on_front("facade_diner", -4, 1.2)
	for x in [-6, -2, 2, 6]:
		out.on_front("window_box", x, 0.66)
	out.put("bench", -4.6, -2.45, 180)
	out.put("newspaper_box", -6.4, -2.5, 180)
	out.put("mailbox", 6.6, -2.4, 180)
	out.put("bike_rack", 8.7, -1.6, 0)
	out.put("fire_hydrant", -9.3, -0.4, 180)
	out.put("pylon_diner", -8.3, -1.3, 180)
	# The lot.
	out.park("car_red", -2)
	out.park("car_mint", 2)
	out.park("car_blue", 3, true)
	out.park("pickup", -4)
	out.park("car_cream", 4)
	out.wheel_stops([-4, -3, -2, -1, 1, 2, 3, 4])
	out.oil_stains([-3, 1])
	for x in [-5.0, 5.0]:
		out.put("street_lamp", x, 11.4, 0)
	for side in [-1, 1]:
		out.put("street_lamp", side * 12.6, 2.5, 90 * side)
	# A patio on the east side, under the dining room's window.
	out.paving("Patio", 9.4, -4.0, 13.5, -11.5)
	out.put("picnic_table", 11.6, -5.6, 8)
	out.put("picnic_table", 11.4, -9.4, -6)
	out.put("flower_bed", 13.2, -7.6, 90)
	# The west side, and the yard behind the kitchen.
	for z in [-5.0, -9.0]:
		out.put("flower_bed", -9.75, z, 90)
	out.put("tree_round", -12.0, -7.2)
	out.put("tree_round", -12.2, -17.4)
	out.put("tree_blossom", 12.0, -14.4)
	out.put("tree_round", 11.6, -20.6)
	out.put("dumpster", -5.4, -17.0, 0)
	out.put("bin_bags", -3.6, -16.9, 0)
	out.put("crate_stack", -7.6, -17.0, 12)
	out.put("gas_tank", 0.2, -17.0, 0)
	out.put("ac_unit", 3.2, -15.15, 0)
	out.put("bench", 7.0, -21.6, 180)
	out.outer_trees(["tree_round", "tree_round", "tree_blossom", "bush"])
	out.scatter(60)

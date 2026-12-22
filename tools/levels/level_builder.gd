extends SceneTree
## Shared helpers for the scripts that build levels 2 to 15 from code. Each level script
## extends this file, or office_builder.gd or site_builder.gd, which add those sets' own
## pieces. It sets `out_path`, `root_name`, `next_level` and `song` in _init(), and fills in
## build(). Run one with:
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_<level>.gd
##
## The saved scene inherits base_world.tscn. Rerunning a script OVERWRITES its scene,
## including edits made in the editor, so make layout changes in the script.
##
## Every level keeps base_world's front: the building's south wall is at z = -3 with the
## front door at x = 0, the player spawns at the origin, Start is at (0, 0, 1) and the
## outside safe zone covers the sidewalk in front of the door. The building grows north
## (-Z), away from the camera.
##
## The wall kit is on a 2 m grid. Outer walls run along odd lines (z = -3, the back wall
## and x = +-W/2 for a building W wide, with W/2 even), with pieces centred on even
## coordinates and the corners filling the last metre. Inner walls run along even lines,
## with pieces centred on odd coordinates. A doorway piece leaves a 1 m gap, and
## its shut door cuts the guards' navmesh, so every doorway a guard walks through needs a
## NavigationLink3D (see nav_link()).

const BASE := "res://scenes/worlds/base_world.tscn"
const PROPS := "res://scenes/props/diner/%s.tscn"
const STRUCT := "res://scenes/structures/%s.tscn"
const FURN := "res://scenes/furniture/%s.tscn"
const GUARD := "res://scenes/characters/guard/guard.tscn"
const DOOR_GLASS := "res://scenes/interactables/door_01.tscn"
const DOOR_SOLID := "res://scenes/interactables/door_02.tscn"
const KEY := "res://scenes/interactables/key_pickup.tscn"
const CAMERA := "res://scenes/interactables/security_camera.tscn"
const Dresser := preload("res://tools/levels/exterior_dresser.gd")
const Seater := preload("res://tools/levels/customer_seater.gd")
const WindowPlacer := preload("res://tools/levels/window_placer.gd")
# Short names for seating customers.
const Look = Customer.Look
const Dish = Customer.Dish
const Drink = Customer.Drink
const Meal = Customer.State
const WAITER := GuardModel.Outfit.WAITER
const COOK := GuardModel.Outfit.COOK
const SECURITY := GuardModel.Outfit.SECURITY
const BOSS := GuardModel.Outfit.BOSS
const FOREMAN := GuardModel.Outfit.FOREMAN
const BUILDER := GuardModel.Outfit.BUILDER

# Palette colours (Resurrect 64) for the plain floor materials.
const ASPHALT := Color("#3e3546")
const SIDEWALK := Color("#9babb2")
const GRASS := Color("#547e64")
const LINE := Color("#c7dcd0")
const KITCHEN_TILE := Color("#966c6c")
const CHECKER_DARK := Color("#2e222f")
const CHECKER_LIGHT := Color("#c7dcd0")
const CARPET_RED := Color("#6e2727")
const CARPET_BLUE := Color("#323353")
const WOOD := Color("#a77b5b")
const CONCRETE := Color("#7f708a")
const LINO := Color("#4d65b4")

## How far walls along Z are sunk into the ground, in metres. Where they meet a wall along
## X the two overlap, and with their tops level they would z-fight.
const WALL_Z_SINK := 0.003

## The scene this script writes, and the name of its root node.
var out_path: String
var root_name: String
## The level the win screen moves on to (World.next_level). Empty replays this one.
var next_level := ""
## The level's music (World.song).
var song := &"diner"
## Which set of walls to build with: a folder in scenes/structures (tools/levels/build_wall_kits.py),
## or empty for the diner's.
var wall_kit := ""
var front_door := DOOR_GLASS
## Whether the front door has the diner's plants and trash can beside it.
var street_props := true
## Holes in the ground, in x and z. Every floor and the ground itself are cut round them.
## Set these before calling ground_and_street().
var pits: Array[Rect2] = []

var level: Node3D
var env: NavigationRegion3D
## Each room's floor (x and z), by the name given to room_floor(). The windows show these.
var rooms := {}


func _initialize() -> void:
	# Start from an empty scene that inherits base_world, opened the way the editor opens
	# it, so the saved scene keeps inheriting base_world instead of copying its nodes.
	var stub := FileAccess.open(out_path, FileAccess.WRITE)
	stub.store_string('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="%s" id="1_base"]\n\n'
			% BASE + '[node name="%s" instance=ExtResource("1_base")]\n' % root_name)
	stub.close()
	var scene: PackedScene = ResourceLoader.load(out_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	level = scene.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	# Keep the player and guards from moving (and saving moved positions) while we build.
	level.process_mode = Node.PROCESS_MODE_DISABLED
	get_root().add_child.call_deferred(level)
	await process_frame
	env = level.get_node("Environment")
	level.next_level = next_level
	level.song = song

	build()
	WindowPlacer.add_to(self, rooms.values())
	bake_navmesh()
	save()
	quit()


## Overridden by each level script.
func build() -> void:
	pass


# -- nodes ---------------------------------------------------------------------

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


## A group beside Environment, for things that mustn't be baked into the navmesh.
func apart(name: String) -> Node3D:
	var node := level.get_node_or_null(name)
	return node if node else group(level, name)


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


func box_body(parent: Node, name: String, pos: Vector3, size: Vector3) -> void:
	## An invisible Environment-layer box, for props whose scenes have no collider.
	var body := StaticBody3D.new()
	body.name = name
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	body.add_child(shape)
	parent.add_child(body)
	body.owner = level
	shape.owner = level


# -- materials and floors -------------------------------------------------------

func colour_material(c: Color, roughness := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = roughness
	return m


func checker_material(light := CHECKER_LIGHT, dark := CHECKER_DARK, tile := 0.5) -> StandardMaterial3D:
	# Square tiles `tile` metres across, in world space so any floor shape lines up.
	var img := Image.create_empty(2, 2, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, light)
	img.set_pixel(1, 1, light)
	img.set_pixel(1, 0, dark)
	img.set_pixel(0, 1, dark)
	var m := StandardMaterial3D.new()
	m.resource_name = "Checker"
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (0.5 / tile)
	m.roughness = 0.6
	return m


func bathroom_material() -> Material:
	return load("res://materials/bathroom_floor/bathroom_floor.tres")


func floor_plane(parent: Node, name: String, center: Vector3, size: Vector2, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	var rect := Rect2(center.x - size.x / 2, center.z - size.y / 2, size.x, size.y)
	var parts := without_pits(rect)
	if parts.size() == 1 and parts[0] == rect:
		var mesh := PlaneMesh.new()
		mesh.size = size
		mi.mesh = mesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in parts:
			var a := Vector3(part.position.x - center.x, 0, part.position.y - center.z)
			var b := a + Vector3(part.size.x, 0, 0)
			var c := b + Vector3(0, 0, part.size.y)
			var d := a + Vector3(0, 0, part.size.y)
			for v: Vector3 in [a, b, c, a, c, d]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		mi.mesh = st.commit()
	mi.material_override = material
	mi.position = center
	parent.add_child(mi)
	own(mi)


## A room's floor from its corners on the ground plane (x, z), drawn just above the grass.
func room_floor(parent: Node, name: String, x0: float, z0: float, x1: float, z1: float, material: Material) -> void:
	rooms[name] = Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0))
	floor_plane(parent, name, Vector3((x0 + x1) / 2, 0.01, (z0 + z1) / 2),
			Vector2(absf(x1 - x0), absf(z1 - z0)), material)


## A rectangle with the pits taken out of it, as the rectangles that are left.
func without_pits(rect: Rect2) -> Array[Rect2]:
	var left: Array[Rect2] = [rect]
	for pit in pits:
		var next: Array[Rect2] = []
		for r in left:
			var hole := r.intersection(pit)
			if not hole.has_area():
				next.append(r)
				continue
			for part in [
				Rect2(r.position, Vector2(r.size.x, hole.position.y - r.position.y)),
				Rect2(Vector2(r.position.x, hole.end.y), Vector2(r.size.x, r.end.y - hole.end.y)),
				Rect2(Vector2(r.position.x, hole.position.y), Vector2(hole.position.x - r.position.x, hole.size.y)),
				Rect2(Vector2(hole.end.x, hole.position.y), Vector2(r.end.x - hole.end.x, hole.size.y)),
			]:
				if part.size.x > 0.001 and part.size.y > 0.001:
					next.append(part)
		left = next
	return left


## The ground collider, the grass, and the street in front of the building: parking lot,
## sidewalk, bay lines and a few props. `half_width` is half the building's width.
func ground_and_street(half_width: float, depth: float) -> Node3D:
	var ground := group(env, "Ground")
	var size := maxf(half_width * 2, depth) + 30
	box_body(ground, "GroundBody", Vector3(0, -0.5, -depth / 2), Vector3(size, 1, size))
	if pits:
		_cut_ground(ground.get_node("GroundBody"), Rect2(-size / 2, -depth / 2 - size / 2, size, size))
	floor_plane(ground, "Grass", Vector3(0, -0.01, -depth / 2), Vector2(size, size), colour_material(GRASS))
	floor_plane(ground, "ParkingLot", Vector3(0, 0, 5.5), Vector2(half_width * 2 + 10, 13), colour_material(ASPHALT))
	floor_plane(ground, "Sidewalk", Vector3(0, 0.005, -1.4), Vector2(half_width * 2 + 4, 3.2), colour_material(SIDEWALK))

	var outside := group(env, "Outside")
	var line_mat := colour_material(LINE)
	var bays := int((half_width * 2 + 6) / 2.5)
	for i in bays:
		var mi := MeshInstance3D.new()
		mi.name = "BayLine%d" % i
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.02, 3.0)
		mi.mesh = mesh
		mi.material_override = line_mat
		mi.position = Vector3(-(bays - 1) * 1.25 + i * 2.5, 0.01, 4.6)
		outside.add_child(mi)
		own(mi)
	if street_props:
		prop("potted_plant", outside, Vector3(-3.0, 0, -2.4))
		prop("potted_plant", outside, Vector3(3.0, 0, -2.4))
		prop("trash_can", outside, Vector3(5.0, 0, -2.4))
	return ground


## Swaps the ground's one collision box for as many as it takes to leave the pits open.
func _cut_ground(body: StaticBody3D, rect: Rect2) -> void:
	body.get_child(0).free()
	for part in without_pits(rect):
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(part.size.x, 1, part.size.y)
		shape.shape = box
		shape.position = Vector3(part.get_center().x, -0.5, part.get_center().y)
		body.add_child(shape, true)
		shape.owner = level


# -- walls and doors -------------------------------------------------------------

## The scene of a wall piece in this level's kit. The glass ones ("glass_wall",
## "glass_wall_door") are only in the offices' kit.
func wall_piece(kind: String) -> String:
	return STRUCT % (kind if wall_kit.is_empty() else wall_kit.path_join(kind))


## The outer walls of a building from x0 to x1 (even, with x0 / 2 and x1 / 2 even) and
## from the street (z = -3) back to z_back (odd). The dictionaries swap the plain wall
## for another piece, keyed by the piece's centre: `front` and `back` by x, `east` and
## `west` by z. The front door at x = 0 is always there (glass, like the diner's).
func shell(x0: int, x1: int, z_back: int, front := {}, back := {}, east := {}, west := {}) -> Node3D:
	var walls := group(env, "OuterWalls")
	for x in range(x0 + 2, x1 - 1, 2):
		var kind: String = "wall_door" if x == 0 else front.get(x, "wall_straight")
		place(wall_piece(kind), walls, Vector3(x, 0, -3), 0)
		place(wall_piece(back.get(x, "wall_straight")), walls, Vector3(x, 0, z_back), 180)
	for z in range(-5, z_back + 1, -2):
		place(wall_piece(east.get(z, "wall_straight")), walls, Vector3(x1, 0, z), 90)
		place(wall_piece(west.get(z, "wall_straight")), walls, Vector3(x0, 0, z), -90)
	place(wall_piece("wall_corner"), walls, Vector3(x1, 0, -3), 0)
	place(wall_piece("wall_corner"), walls, Vector3(x1, 0, z_back), 90)
	place(wall_piece("wall_corner"), walls, Vector3(x0, 0, z_back), 180)
	place(wall_piece("wall_corner"), walls, Vector3(x0, 0, -3), -90)
	# Front door: hinge on the left edge of the doorway.
	place(front_door, walls, Vector3(-0.52, 0, -3.02), 0, "FrontDoor")
	return walls


## An inner wall along X on the line z (even), from x0 to x1 (both even). `pieces` maps
## a segment's centre x (odd) to another piece, or to "" to leave a 2 m gap.
func wall_x(parent: Node, z: int, x0: int, x1: int, pieces := {}) -> void:
	for x in range(x0 + 1, x1, 2):
		var kind: String = pieces.get(x, "wall_straight_inner")
		if kind != "":
			place(wall_piece(kind), parent, Vector3(x, 0, z), 180)


## An inner wall along Z on the line x (even), from z0 (the south end) north to z1. An end
## on an odd line (an outer wall) gets a 1 m half piece. `pieces` maps a full segment's
## centre z (odd) to another piece, or to "" to leave a 2 m gap.
func wall_z(parent: Node, x: int, z0: int, z1: int, pieces := {}) -> void:
	var z := z0
	if absi(z0) % 2 == 1:
		place(wall_piece("wall_straight_inner_half_01"), parent, Vector3(x, -WALL_Z_SINK, z0 - 1), 90)
		z -= 1
	while z - 2 >= z1:
		var kind: String = pieces.get(z - 1, "wall_straight_inner")
		if kind != "":
			place(wall_piece(kind), parent, Vector3(x, -WALL_Z_SINK, z - 1), 90)
		z -= 2
	if z - 1 == z1:
		place(wall_piece("wall_straight_inner_half_01"), parent, Vector3(x, -WALL_Z_SINK, z1), 90)


## A door in a "wall_door_inner" piece centred at x on a wall along X at z.
func door_x(parent: Node, x: float, z: float, name: String, path := DOOR_SOLID) -> Node3D:
	return place(path, parent, Vector3(x - 0.5, 0, z), 0, name)


## A door in a "wall_door_inner" piece centred at z on a wall along Z at x.
func door_z(parent: Node, x: float, z: float, name: String, path := DOOR_SOLID) -> Node3D:
	# Turned 90 degrees the panel runs from its hinge towards -Z.
	return place(path, parent, Vector3(x, 0, z + 0.5), 90, name)


## A door guards walk through, centred at x on a wall along X at z: the door and its link.
func doorway_x(parent: Node, x: float, z: float, name: String, path := DOOR_SOLID) -> Node3D:
	nav_link(parent, name + "Link", Vector3(x, 0, z), true)
	return door_x(parent, x, z, name, path)


## The same, centred at z on a wall along Z at x.
func doorway_z(parent: Node, x: float, z: float, name: String, path := DOOR_SOLID) -> Node3D:
	nav_link(parent, name + "Link", Vector3(x, 0, z), false)
	return door_z(parent, x, z, name, path)


## A NavigationLink3D through a doorway at pos, so guards can path through it. `across_z`
## is true for a doorway in a wall along X (the link crosses it along Z).
## Its ends stay close to the doorway. A guard whose path is worked out again on his way
## through is sent back to the start of the link if it is more than about 0.85 m behind
## him, and a chase works it out again every time the player moves.
func nav_link(parent: Node, name: String, pos: Vector3, across_z: bool) -> void:
	var link := NavigationLink3D.new()
	link.name = name
	link.position = pos
	var half := Vector3(0, 0, 0.6) if across_z else Vector3(0.6, 0, 0)
	link.start_position = half
	link.end_position = -half
	parent.add_child(link)
	own(link)


## A key that unlocks `door` when the player walks into it. The door gets lock mark
## number `mark` (LockMark.PRESETS: 0 the red circle, 1 the blue triangle, 2 the green
## star...), and the key hangs the same mark. Number a level's locks in the order the
## player opens them.
func key(parent: Node, name: String, pos: Vector3, door: Node3D, mark := 0) -> Node3D:
	door.mark_shape = LockMark.PRESETS[mark][0]
	door.mark_colour = LockMark.PRESETS[mark][1]
	var k := place(KEY, parent, pos, 0, name)
	k.door = door
	return k


# -- furniture ---------------------------------------------------------------------

## A kitchen unit: cabinet, door front and worktop. The units' doors face -X unturned,
## +Z at rot_y 90, +X at 180 and -Z at -90. Set against a wall, the unit's centre sits
## 0.27 m from the wall line. The worktop is 0.73 m up.
func unit(parent: Node, pos: Vector3, rot_y: float, top := "counter_top_01") -> void:
	place(FURN % "counter_bottom_01", parent, pos, rot_y)
	place(FURN % "counter_front_01", parent, pos, rot_y)
	place(FURN % top, parent, pos, rot_y)


## A row of units from `start`, one per metre along `step`.
func unit_row(parent: Node, start: Vector3, step: Vector3, rot_y: float, tops: Array) -> void:
	for i in tops.size():
		unit(parent, start + step * i, rot_y, tops[i])


## An island of units back to back, `length` metres long along X, centred at `center`.
func island_x(parent: Node, center: Vector3, length: int, tops := "counter_top_01") -> void:
	for i in length:
		var x := center.x - (length - 1) / 2.0 + i
		unit(parent, Vector3(x, 0, center.z + 0.131), 90, tops)
		unit(parent, Vector3(x, 0, center.z - 0.131), -90, tops)


## An island of units back to back, `length` metres long along Z, centred at `center`.
func island_z(parent: Node, center: Vector3, length: int, tops := "counter_top_01") -> void:
	for i in length:
		var z := center.z - (length - 1) / 2.0 + i
		unit(parent, Vector3(center.x + 0.131, 0, z), 180, tops)
		unit(parent, Vector3(center.x - 0.131, 0, z), 0, tops)


## A fridge with its back to a wall. The fridge scene has no collider, so it gets one.
func fridge(parent: Node, name: String, pos: Vector3, rot_y: float) -> void:
	var f := place(FURN % "fridge_01", parent, pos, rot_y, name)
	box_body(f, "FridgeBody", Vector3(-0.23, 0.88, 0), Vector3(0.75, 1.76, 0.85))


## Seat, table, seat along the set's local Z, 2.0 deep in total. Tall cover.
func booth_set(parent: Node, center: Vector3, rot_y := 0.0) -> void:
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
	prop("booth_seat", parent, center + basis * Vector3(0, 0, 0.7), rot_y)
	prop("booth_table", parent, center, rot_y)
	prop("booth_seat", parent, center + basis * Vector3(0, 0, -0.7), rot_y + 180)


## A table (2.8 m long along its local Z) with `chairs` chairs down each side.
func dining_table(parent: Node, center: Vector3, rot_y := 0.0, chairs := 2) -> void:
	place(FURN % "table_01", parent, center, rot_y)
	var basis := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
	for i in chairs:
		var along := -0.9 + 1.8 * i / maxf(chairs - 1, 1) if chairs > 1 else 0.0
		place(FURN % "chair_01", parent, center + basis * Vector3(0.85, 0, along), rot_y + 90)
		place(FURN % "chair_01", parent, center + basis * Vector3(-0.85, 0, along), rot_y - 90)


## A run of diner counter modules along X with stools on the south side.
func diner_counter_x(parent: Node, x0: float, z: float, count: int, stools := true) -> void:
	for i in count:
		var x := x0 + i
		prop("diner_counter", parent, Vector3(x, 0, z), 180)
		if stools:
			prop("counter_stool", parent, Vector3(x, 0, z + 0.85))


# -- gameplay ------------------------------------------------------------------

## Moves the Goal and the toilet safe zone into the restroom, whose floor runs from
## (x0, z0) to (x1, z1). The safe zone fills the room exactly, so guards stop at its door.
func restroom_zone(x0: float, z0: float, x1: float, z1: float, goal: Vector3) -> void:
	level.get_node("Goal").position = goal
	var zone: StaticBody3D = level.get_node("ToiiletSafeZone")
	zone.position = Vector3((x0 + x1) / 2, 1, (z0 + z1) / 2)
	var shape: CollisionShape3D = zone.get_node("CollisionShape3D")
	var box := BoxShape3D.new()
	box.size = Vector3(absf(x1 - x0), 3, absf(z1 - z0))
	shape.shape = box
	shape.position = Vector3.ZERO


## A guard that starts on its first waypoint and patrols the rest in order, looping.
func add_guard(name: String, outfit: GuardModel.Outfit, speed: float, waypoints: Array) -> Node3D:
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
	var guard := place(GUARD, level, waypoints[0], 0, name)
	guard.outfit = outfit
	guard.speed = speed
	guard.patrol_path = path
	return guard


## A guard who stands at one spot and watches, facing rot_y: 0 is north, 180 south, 90 west and
## -90 east. He only leaves it to chase someone or to see to something, and then comes back.
func add_sentry(name: String, outfit: GuardModel.Outfit, speed: float, x: float, z: float, rot_y: float) -> Node3D:
	var guard := add_guard(name, outfit, speed, [Vector3(x, 0, z)])
	guard.rotation_degrees.y = rot_y
	guard.patrol_path.get_child(0).rotation_degrees.y = rot_y
	return guard


## A security camera on a wall. (x, z) is on the wall's centre line, and rot_y the way it faces: 0 is
## north, 180 south, 90 west and -90 east. `sweep` is how far it turns each way.
func camera(name: String, x: float, z: float, rot_y: float, sweep := 45.0, reach := 6.0, start := 0.0,
		time := 4.0) -> Node3D:
	var cam := place(CAMERA, apart("SecurityCameras"), Vector3(x, 0, z), rot_y, name)
	cam.sweep_degrees = sweep
	cam.view_range = reach
	cam.sweep_start = start
	cam.sweep_time = time
	return cam


## An orthographic camera over the whole building, tilted a little towards the street,
## for checking the layout: screenshot.ps1 -Camera OverviewCamera. Not current in play.
func overview_camera(half_width: float, z_back: float) -> void:
	var cam := Camera3D.new()
	cam.name = "OverviewCamera"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(half_width * 2 * 9.0 / 16.0, absf(z_back) + 4) + 2
	cam.rotation_degrees = Vector3(-75, 0, 0)
	var center := Vector3(0, 0, (z_back + 1) / 2)
	cam.position = center + Vector3(0, 40, 0).rotated(Vector3.RIGHT, deg_to_rad(15))
	cam.far = 100
	level.add_child(cam)
	own(cam)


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
	err = ResourceSaver.save(packed, out_path)
	print("saved %s: %s" % [out_path, error_string(err)])

extends RefCounted
## Dresses the outside of a level: street, fences, parked cars, signs and planting. The
## level builders (build_*_level.gd) make one in their build_exterior(), call the shared
## steps and place their own props with put(). See docs/art/exterior_props.md.
##
## Everything goes under an "Exterior" node beside "Environment", not inside it, so it is
## not baked into the navmesh: guards never leave the building, and dressing the outside
## can't change how they move. Props still collide with the player (Environment layer).
##
## The plot, for a building half_width wide with its back wall at z_back:
##   z = 12.4         front fence, with a driveway gap near each end, then the road
##   z = 12 to -1     parking lot (ground_and_street)
##   z = 0.2 to -3    sidewalk
##   x = +-(half_width + 6)   side fences, 4 m pieces running back to z_fence
## An invisible wall follows the fence line all the way round, so the player can't walk
## out through the driveways and off the edge of the ground.

const PROPS := "res://scenes/props/%s.tscn"

const ASPHALT := Color("#3e3546")
const ROAD := Color("#313638")
const PAVING := Color("#9babb2")
const PAVING_JOINT := Color("#8696a0")
## Hard standing in the yards, darker than the sidewalk.
const YARD := Color("#80868f")
const LINE := Color("#c7dcd0")
const ROAD_LINE := Color("#f9c22b")
const GRASS := Color("#547e64")
const GRASS_LIGHT := Color("#5f8a6a")
const CARPET := Color("#ae2334")
const CARPET_EDGE := Color("#fbb954")
const OIL := Color("#2e222f")

const Z_FRONT := 12.4
const FENCE_PIECE := 4.0

var builder: SceneTree
var half_width: float
var z_back: float
## Where the side fences end and the back fence runs.
var z_fence: float
var x_fence: float
var root: Node3D
var rng := RandomNumberGenerator.new()
## How many bay lines the lot has (see ground_and_street in level_builder.gd).
var bay_lines: int

var _groups := {}
## Ground already used, as Rect2 on (x, z). Scattered planting keeps off it.
var _taken: Array[Rect2] = []


## `level_builder` is the running level script; it needs group(), place(), own(),
## floor_plane() and colour_material().
func _init(level_builder: SceneTree, building_half_width: float, back_wall_z: float, random_seed: int) -> void:
	builder = level_builder
	half_width = building_half_width
	z_back = back_wall_z
	x_fence = half_width + 6
	bay_lines = int((half_width * 2 + 6) / 2.5)
	z_fence = Z_FRONT - FENCE_PIECE * ceilf((Z_FRONT - z_back + 5.5) / FENCE_PIECE)
	rng.seed = random_seed
	root = builder.group(builder.level, "Exterior")
	# The building with its path, the sidewalk and the lot.
	_taken.append(_rect(-half_width - 1.3, z_back - 1.3, half_width + 1.3, 0))
	_taken.append(_rect(-half_width - 5.2, -1.2, half_width + 5.2, Z_FRONT))


# -- placing -----------------------------------------------------------------------

func _group(name: String) -> Node3D:
	if not _groups.has(name):
		_groups[name] = builder.group(root, name)
	return _groups[name]


func _rect(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	return Rect2(Vector2(minf(x0, x1), minf(z0, z1)), Vector2(absf(x1 - x0), absf(z1 - z0)))


## The scene of a prop: one of the exterior ones, or "office/..." or "site/..." for theirs.
static func scene_of(prop_name: String) -> String:
	return PROPS % (prop_name if "/" in prop_name else "exterior/" + prop_name)


## Places an exterior prop on the ground. Unturned, fronts and noses point north, at the
## building; 180 turns them to the street, -90 east and 90 west.
func put(prop_name: String, x: float, z: float, rot_y := 0.0, group_name := "Props") -> Node3D:
	var prop: Node3D = builder.place(scene_of(prop_name), _group(group_name), Vector3(x, 0, z), rot_y)
	_taken.append(_footprint(prop))
	return prop


## The ground a placed prop covers, from its meshes.
func _footprint(prop: Node3D) -> Rect2:
	var rect := Rect2(prop.position.x, prop.position.z, 0, 0)
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		rect = rect.merge(_rect(box.position.x, box.position.z, box.end.x, box.end.z))
	return rect


## Hangs a wall prop on the outside of the front wall, facing the street.
func on_front(prop_name: String, x: float, y: float) -> void:
	builder.place(scene_of(prop_name), _group("Facade"), Vector3(x, y, -2.86), 180)


## Hangs a wall prop on the outside of a side wall: side is 1 for east, -1 for west.
func on_side(prop_name: String, side: int, z: float, y: float) -> void:
	builder.place(scene_of(prop_name), _group("Facade"), Vector3(side * (half_width + 0.14), y, z), -90.0 * side)


## A vehicle in parking bay `bay`, counted outwards from the middle: 1 and -1 are either
## side of the centre line, or either side of the middle bay (0) if there's a bay there.
func park(prop_name: String, bay: int, reversed := false) -> void:
	put(prop_name, bay_x(bay), 4.75 + rng.randf_range(-0.2, 0.2),
			(180.0 if reversed else 0.0) + rng.randf_range(-2.5, 2.5), "Vehicles")


func bay_x(bay: int) -> float:
	return bay * 2.5 if bay_lines % 2 == 0 else (bay - 0.5 * signi(bay)) * 2.5


## Wheel stops across the head of the given bays.
func wheel_stops(bays: Array) -> void:
	for bay in bays:
		put("parking_block", bay_x(bay), 2.3, 0, "Street")


# -- ground ------------------------------------------------------------------------

## Flat rectangles in one mesh. Each is [x0, z0, x1, z1].
func _patches(name: String, y: float, rects: Array, colour: Color, group_name := "Ground") -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces := []
	for r in rects:
		var rect := _rect(r[0], r[1], r[2], r[3])
		# The diner's script is older than pits and has none.
		pieces.append_array(builder.without_pits(rect) if builder.has_method("without_pits") else [rect])
	for q: Rect2 in pieces:
		var a := Vector3(q.position.x, 0, q.position.y)
		var b := Vector3(q.end.x, 0, q.position.y)
		var c := Vector3(q.end.x, 0, q.end.y)
		var d := Vector3(q.position.x, 0, q.end.y)
		for v in [a, b, c, a, c, d]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = st.commit()
	mi.material_override = builder.colour_material(colour)
	mi.position.y = y
	_group(group_name).add_child(mi)
	builder.own(mi)


## Grass out to the horizon, the road, a paved path round the building, the kerb and the
## painted walkway from the lot to the front door.
func ground() -> void:
	# Under the level's own grass and lot, whose edges would otherwise show.
	_patches("FarGrass", -0.03, [[-75, -75, 75, 60]], GRASS)
	_patches("Road", 0.0, [[-75, 14.2, 75, 20.2]], ROAD)
	_patches("RoadKerbs", 0.006, [[-75, 14.0, 75, 14.2], [-75, 20.2, 75, 20.4]], LINE)
	_patches("FarSidewalk", 0.0, [[-75, 20.4, 75, 22.0]], PAVING)
	var dashes := []
	for i in range(-18, 18):
		dashes.append([i * 4.0, 17.13, i * 4.0 + 2.0, 17.27])
	_patches("RoadDashes", 0.006, dashes, ROAD_LINE)
	# The driveways, from the lot (which ends at z = 12) to the road.
	var gate := x_fence - FENCE_PIECE * 1.5
	_patches("Driveways", 0.008, [[-gate - 2, 12.0, -gate + 2, 14.2], [gate - 2, 12.0, gate + 2, 14.2]], ASPHALT)

	# A path round the other three sides, up against the walls.
	var w := half_width
	_patches("SidePath", 0.002, [[-w - 1.1, z_back - 1.1, -w, -3], [w, z_back - 1.1, w + 1.1, -3],
			[-w, z_back - 1.1, w, z_back]], PAVING)
	# The sidewalk's slab joints and its kerb along the lot.
	var joints := []
	for i in range(-int(w / 2) - 1, int(w / 2) + 2):
		joints.append([i * 2.0 - 0.02, -2.87, i * 2.0 + 0.02, 0.12])
	joints.append([-w - 2, -1.42, w + 2, -1.38])
	_patches("SidewalkJoints", 0.0085, joints, PAVING_JOINT)
	_patches("SidewalkKerb", 0.012, [[-w - 2, 0.12, w + 2, 0.26]], LINE)
	var stripes := []
	for i in 3:
		stripes.append([-0.9, 0.5 + i * 0.52, 0.9, 0.78 + i * 0.52])
	_patches("Crosswalk", 0.006, stripes, LINE)

	# Lighter mown patches break up the lawn.
	var mown := []
	var z := -5.0
	while z > z_fence + 2:
		mown.append([-x_fence, z, -w - 1.1, z - 1.6])
		mown.append([w + 1.1, z, x_fence, z - 1.6])
		z -= 3.2
	_patches("MownStripes", -0.005, mown, GRASS_LIGHT)


## Oil stains in the given bays: a big round one and a drip.
func oil_stains(bays: Array) -> void:
	for bay in bays:
		var x := bay_x(bay) + rng.randf_range(-0.2, 0.2)
		var z := rng.randf_range(4.3, 4.9)
		_stain(Vector3(x, 0.0, z), rng.randf_range(0.3, 0.42))
		_stain(Vector3(x + 0.55, 0.0, z + 0.25), 0.1)


## A thin disc whose top is 4 mm off the ground.
func _stain(at: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "OilStain"
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.008
	disc.radial_segments = 10
	disc.rings = 0
	disc.cap_bottom = false
	mi.mesh = disc
	mi.material_override = builder.colour_material(OIL)
	mi.position = at
	_group("Ground").add_child(mi, true)
	builder.own(mi)


## A red carpet with gold edges from the front door across the sidewalk.
func red_carpet(z_end := 0.05) -> void:
	_patches("CarpetEdge", 0.0145, [[-0.85, -2.8, 0.85, z_end]], CARPET_EDGE, "Facade")
	_patches("Carpet", 0.019, [[-0.75, -2.8, 0.75, z_end - 0.1]], CARPET, "Facade")
	for z in [-0.9]:
		for side in [-1, 1]:
			put("rope_barrier", side * 1.25, z, 90, "Facade")


## A paved patch, for a patio or a yard.
func paving(name: String, x0: float, z0: float, x1: float, z1: float, colour := PAVING) -> void:
	_patches(name, 0.004, [[x0, z0, x1, z1]], colour)
	_taken.append(_rect(x0, z0, x1, z1))


# -- boundary ----------------------------------------------------------------------

## Fences the plot. `front`, `sides` and `back` name 4 m fence pieces ("hedge",
## "fence_picket"...). The front leaves out the second piece from each end for the
## driveways.
func perimeter(front: String, sides: String, back: String) -> void:
	var across := int(x_fence * 2 / FENCE_PIECE)
	for i in across:
		var x := -x_fence + FENCE_PIECE * (i + 0.5)
		if i != 1 and i != across - 2:
			put(front, x, Z_FRONT, 180, "Fences")
		put(back, x, z_fence, 180, "Fences")
	for i in int((Z_FRONT - z_fence) / FENCE_PIECE):
		var z := Z_FRONT - FENCE_PIECE * (i + 0.5)
		put(sides, -x_fence, z, -90, "Fences")
		put(sides, x_fence, z, 90, "Fences")
	_bounds()


## The invisible wall along the fence line.
func _bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	root.add_child(body)
	body.owner = builder.level
	var depth := Z_FRONT - z_fence
	var z_mid := (Z_FRONT + z_fence) / 2
	for wall in [
		["South", Vector3(0, 1.5, Z_FRONT + 0.25), Vector3(x_fence * 2 + 1, 3, 0.5)],
		["North", Vector3(0, 1.5, z_fence - 0.25), Vector3(x_fence * 2 + 1, 3, 0.5)],
		["East", Vector3(x_fence + 0.25, 1.5, z_mid), Vector3(0.5, 3, depth)],
		["West", Vector3(-x_fence - 0.25, 1.5, z_mid), Vector3(0.5, 3, depth)],
	]:
		var shape := CollisionShape3D.new()
		shape.name = wall[0]
		var box := BoxShape3D.new()
		box.size = wall[2]
		shape.shape = box
		shape.position = wall[1]
		body.add_child(shape)
		shape.owner = builder.level


# -- planting ----------------------------------------------------------------------

## A ring of trees beyond the fences and across the road.
func outer_trees(kinds: Array, spacing := 4.2) -> void:
	var x := -x_fence - 8.0
	while x <= x_fence + 8.0:
		_tree(kinds, x, z_fence - rng.randf_range(1.8, 3.0))
		_tree(kinds, x + spacing / 2, z_fence - rng.randf_range(5.0, 7.0))
		_tree(kinds, x + spacing / 3, rng.randf_range(24.0, 26.0))
		x += spacing
	var z := 10.0
	while z > z_fence:
		for side in [-1, 1]:
			_tree(kinds, side * (x_fence + rng.randf_range(1.8, 3.0)), z)
			_tree(kinds, side * (x_fence + rng.randf_range(5.0, 7.5)), z - spacing / 2)
		z -= spacing


func _tree(kinds: Array, x: float, z: float) -> void:
	put(kinds[rng.randi() % kinds.size()], x + rng.randf_range(-0.6, 0.6), z + rng.randf_range(-0.6, 0.6),
			rng.randf_range(0, 360), "OuterTrees")


## Scatters small planting over the free grass inside the fences. Call it last, so it
## keeps off everything else.
func scatter(count: int, kinds := ["grass_tuft", "grass_tuft", "grass_tuft", "flowers_white", "flowers_pink", "rock", "bush"]) -> void:
	var placed := 0
	for attempt in count * 30:
		if placed == count:
			return
		var at := Vector2(rng.randf_range(-x_fence + 0.7, x_fence - 0.7), rng.randf_range(z_fence + 0.7, Z_FRONT - 0.7))
		var kind: String = kinds[rng.randi() % kinds.size()]
		var room := Vector2.ONE * (0.85 if kind == "bush" else 0.5)
		if _taken.any(func(r: Rect2) -> bool: return r.intersects(Rect2(at - room, room * 2))):
			continue
		put(kind, at.x, at.y, rng.randf_range(0, 360), "Planting")
		placed += 1

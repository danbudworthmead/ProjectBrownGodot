@tool
class_name LockMark extends Node3D
## A flat shape in a colour that ties a locked door to the key that opens it. The door
## shows it as its window and the key hangs it as its fob, so the player can match them
## at a glance (door.gd, key_pickup.gd).
##
## The shape stands upright in the node's XY plane, facing +Z and -Z: a rim in `colour`
## with a lighter, softly lit inset of the same shape on both faces. It's built from
## code, so it shows in the editor too, but its meshes aren't saved with the scene.

enum Shape { NONE, CIRCLE, TRIANGLE, STAR, DIAMOND, SQUARE }

## Shape and colour pairs for the locks in a level, in order: the first lock gets the
## first. Every pair differs in both shape and colour, so neither alone has to be
## told apart. Colours are from the Resurrect 64 palette.
const PRESETS := [
	[Shape.CIRCLE, Color("#e83b3b")],
	[Shape.TRIANGLE, Color("#4d9be6")],
	[Shape.STAR, Color("#1ebc73")],
	[Shape.DIAMOND, Color("#a884f3")],
	[Shape.SQUARE, Color("#fb6b1d")],
]

@export var shape := Shape.CIRCLE:
	set(value):
		shape = value
		_rebuild()
@export var colour := Color("#e83b3b"):
	set(value):
		colour = value
		_rebuild()
## Height of the shape, in metres.
@export var size := 0.5:
	set(value):
		size = value
		_rebuild()
## Depth of the rim, in metres. The inset stands a little proud of it on both faces.
@export var thickness := 0.05:
	set(value):
		thickness = value
		_rebuild()
## The inset's size as a fraction of the rim's.
@export_range(0.0, 1.0) var inset := 0.68:
	set(value):
		inset = value
		_rebuild()

var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_rebuild()


## The lighter colour of a mark's inset (and of the glow around a locked door).
static func light_colour(c: Color) -> Color:
	return c.lerp(Color.WHITE, 0.55)


## The outline of a shape, one unit tall and centred on the origin.
static func outline(s: Shape) -> PackedVector2Array:
	var points := PackedVector2Array()
	match s:
		Shape.CIRCLE:
			for i in 24:
				points.append(Vector2.from_angle(TAU * i / 24.0) * 0.5)
		Shape.TRIANGLE:
			var half_width := 1.0 / sqrt(3.0)
			points = PackedVector2Array([Vector2(0, 0.5), Vector2(-half_width, -0.5), Vector2(half_width, -0.5)])
		Shape.STAR:
			# Outer points at 0.55, so the star's top-to-bottom height is about one unit.
			for i in 10:
				var r := 0.55 if i % 2 == 0 else 0.23
				points.append(Vector2.from_angle(PI / 2 + TAU * i / 10.0) * r + Vector2(0, -0.05))
		Shape.DIAMOND:
			points = PackedVector2Array([Vector2(0, 0.5), Vector2(-0.38, 0), Vector2(0, -0.5), Vector2(0.38, 0)])
		Shape.SQUARE:
			points = PackedVector2Array([Vector2(-0.42, 0.42), Vector2(-0.42, -0.42), Vector2(0.42, -0.42), Vector2(0.42, 0.42)])
	return points


## The outline extruded `depth` along Z, centred on the XY plane, `height` units tall.
static func extrude(points: PackedVector2Array, height: float, depth: float) -> ArrayMesh:
	var scaled := PackedVector2Array()
	for p in points:
		scaled.append(p * height)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := depth / 2
	var tris := Geometry2D.triangulate_polygon(scaled)
	for i in range(0, tris.size(), 3):
		var a := scaled[tris[i]]
		var b := scaled[tris[i + 1]]
		var c := scaled[tris[i + 2]]
		_tri(st, Vector3(a.x, a.y, front), Vector3(b.x, b.y, front), Vector3(c.x, c.y, front), Vector3.BACK)
		_tri(st, Vector3(a.x, a.y, -front), Vector3(b.x, b.y, -front), Vector3(c.x, c.y, -front), Vector3.FORWARD)
	# Which side of each edge is outside depends on which way the outline winds.
	var area := 0.0
	for i in scaled.size():
		area += scaled[i].cross(scaled[(i + 1) % scaled.size()])
	var outward := 1.0 if area > 0 else -1.0
	for i in scaled.size():
		var p0 := scaled[i]
		var p1 := scaled[(i + 1) % scaled.size()]
		var edge := (p1 - p0).normalized()
		var out := Vector3(edge.y, -edge.x, 0) * outward
		var q0 := Vector3(p0.x, p0.y, front)
		var q1 := Vector3(p1.x, p1.y, front)
		var q2 := Vector3(p1.x, p1.y, -front)
		var q3 := Vector3(p0.x, p0.y, -front)
		_tri(st, q0, q1, q2, out)
		_tri(st, q0, q2, q3, out)
	return st.commit()


## Adds a triangle facing `normal`, wound the way Godot draws as a front face.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if (b - a).cross(c - a).dot(normal) > 0:
		var swap := b
		b = c
		c = swap
	for v in [a, b, c]:
		st.set_normal(normal)
		st.add_vertex(v)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for mesh in _meshes:
		mesh.free()
	_meshes.clear()
	if shape == Shape.NONE:
		return
	var points := outline(shape)
	var rim := StandardMaterial3D.new()
	rim.albedo_color = colour
	rim.roughness = 0.7
	var lit := StandardMaterial3D.new()
	lit.albedo_color = light_colour(colour)
	lit.emission_enabled = true
	lit.emission = light_colour(colour)
	lit.emission_energy_multiplier = 0.6
	lit.roughness = 0.4
	_add_mesh("Rim", extrude(points, size, thickness), rim)
	_add_mesh("Inset", extrude(points, size * inset, thickness + 0.012), lit)


func _add_mesh(mesh_name: String, mesh: Mesh, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = mesh
	mi.material_override = material
	add_child(mi, false, Node.INTERNAL_MODE_FRONT)
	_meshes.append(mi)

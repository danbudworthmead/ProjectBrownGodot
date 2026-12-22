@tool
class_name Pit
extends Node3D
## A hole full of wet cement. If the player falls in he sinks, and climbs out where he last
## stood on solid ground (player.gd's fall_in()). It costs him time, and whoever was after him
## may have caught up.
##
## The node goes at the middle of the hole, level with the ground. The level's ground has to
## have a hole in it too: site_builder.gd's pits do both. It builds its sides, its cement, the
## striped edge and the area that catches the player from `size`. It also fills the hole with an
## invisible wall on the GuardBarrier layer, which only guards bump into, because they
## overshoot their corners. It doesn't block their sight, so a player on a platform can be seen.
##
## Everything it builds is an internal child, never saved with the level.

const DEPTH := 1.5
## How far below the ground the cement's surface is.
const CEMENT := 0.85
## The player is in it when his feet are this far below the ground.
const FALLEN := 0.45
const GUARD_BARRIER := 9
const SIDE := Color("#694f62")
const SIDE_DARK := Color("#4c3e24")
const CEMENT_COLOUR := Color("#7f708a")
const RIM_WIDTH := 0.16
const STRIPE := 0.4
const RIM_HEIGHT := 0.017

## In x and z.
@export var size := Vector2(4, 4):
	set(value):
		size = value
		if is_node_ready():
			_build()

## Other pits that join on to this one, measured from its middle. There's no edge between them,
## so several can go round an island.
@export var joined: Array[Rect2] = []:
	set(value):
		joined = value
		if is_node_ready():
			_build()

var _built: Array[Node] = []


func _ready() -> void:
	_build()


func _build() -> void:
	for node in _built:
		node.free()
	_built.clear()
	_build_sides()
	_build_rim()
	if Engine.is_editor_hint():
		return
	var area := Area3D.new()
	area.name = "Cement"
	area.collision_layer = 8
	area.collision_mask = 2
	area.monitorable = false
	area.add_child(_box(Vector3(size.x, DEPTH, size.y), Vector3(0, -FALLEN - DEPTH / 2.0, 0)))
	area.body_entered.connect(_on_body_entered)
	_add(area)
	var bottom := StaticBody3D.new()
	bottom.name = "Bottom"
	bottom.add_child(_box(Vector3(size.x, 0.5, size.y), Vector3(0, -DEPTH - 0.25, 0)))
	_add(bottom)
	var barrier := StaticBody3D.new()
	barrier.name = "GuardBarrier"
	barrier.collision_layer = 0
	barrier.set_collision_layer_value(GUARD_BARRIER, true)
	barrier.collision_mask = 0
	barrier.add_child(_box(Vector3(size.x, 3, size.y), Vector3(0, 0, 0)))
	_add(barrier)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("fall_in"):
		body.fall_in()


func _add(node: Node) -> void:
	add_child(node, false, INTERNAL_MODE_BACK)
	_built.append(node)


static func _box(box_size: Vector3, at: Vector3) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	node.shape = shape
	node.position = at
	return node


## The four sides, in two bands of earth, and the cement.
func _build_sides() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := size.x / 2.0
	var z := size.y / 2.0
	var corners := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]
	var edges := []
	for i in 4:
		var from: Vector3 = corners[i]
		var to: Vector3 = corners[(i + 1) % 4]
		var count := maxi(roundi(from.distance_to(to) / STRIPE), 1)
		for step in count:
			var ends := [from.lerp(to, step / float(count)), from.lerp(to, (step + 1) / float(count))]
			var out := ((from + to) / 2.0).normalized() * 0.05
			if not _is_joined((ends[0] + ends[1]) / 2.0 + out):
				edges.append(ends)
	for ends in edges:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		var inwards := (b - a).cross(Vector3.UP).normalized() * -1.0
		if inwards.dot(a + b) > 0.0:
			inwards = -inwards
		for band in [[0.0, -0.3, SIDE], [-0.3, -DEPTH, SIDE_DARK]]:
			var top := Vector3(0, band[0], 0)
			var low := Vector3(0, band[1], 0)
			_quad(st, [a + top, b + top, b + low, a + low], inwards, band[2])
	var level := Vector3(0, -CEMENT, 0)
	_quad(st, [corners[0] + level, corners[1] + level, corners[2] + level, corners[3] + level],
			Vector3.UP, CEMENT_COLOUR)
	_add(_mesh_node("Sides", st))


## Black and yellow stripes round the edge, on the ground outside the hole.
func _build_rim() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := size.x / 2.0
	var z := size.y / 2.0
	for side in [-1.0, 1.0]:
		_stripes(st, size.x, func(along, out): return Vector3(-x + along, RIM_HEIGHT, side * (z + out)))
		_stripes(st, size.y, func(along, out): return Vector3(side * (x + out), RIM_HEIGHT, -z + along))
	_add(_mesh_node("Rim", st))


func _stripes(st: SurfaceTool, length: float, at: Callable) -> void:
	var count := maxi(roundi(length / STRIPE), 1)
	var step := length / count
	for i in count:
		if _is_joined(at.call((i + 0.5) * step, 0.05)):
			continue
		_quad(st, [at.call(i * step, 0.0), at.call((i + 1) * step, 0.0), at.call((i + 1) * step, RIM_WIDTH),
				at.call(i * step, RIM_WIDTH)], Vector3.UP, Color("#f9c22b") if i % 2 else Color("#2e222f"))


func _is_joined(at: Vector3) -> bool:
	return joined.any(func(other: Rect2): return other.has_point(Vector2(at.x, at.z)))


## Four corners in order round the edge, seen from the side `normal` points to.
static func _quad(st: SurfaceTool, corners: Array, normal: Vector3, colour: Color) -> void:
	# Godot's front faces wind clockwise.
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		corners.reverse()
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(colour.srgb_to_linear())
		st.set_normal(normal)
		st.add_vertex(corners[i])


func _mesh_node(node_name: String, st: SurfaceTool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	node.material_override = material
	return node

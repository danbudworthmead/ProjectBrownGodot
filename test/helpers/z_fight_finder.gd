class_name ZFightFinder
## Finds places in a scene where two surfaces would z-fight: triangles that lie in the
## same plane, overlap, are drawn facing the same way and look different, somewhere the
## game camera can see. It reads the meshes on the CPU, so it works headless.
##
## Overlaps nobody can see are left out, or every pair of touching walls would count:
## - faces that back-face culling hides, or that point straight down (the camera is above)
## - overlaps where both surfaces come out the same colour
## - overlaps closed in by other geometry, such as the ends of two wall pieces that touch
##
## It judges the scene as it stands, so freeze it first (PROCESS_MODE_DISABLED) if it has
## anything that moves. Only MeshInstance3D nodes are checked.

## Surfaces closer together than this, in metres, count as being in the same plane. The
## levels' thinnest deliberate gap (the floor layers) is 5 mm.
const PLANE_GAP := 0.001
## Two surfaces have to overlap by at least this much, in square metres (1 cm²).
const MIN_AREA := 0.0001
## Overlaps narrower than this, in metres, are ignored: they're under a pixel on screen.
const MIN_WIDTH := 0.002
## Colours differing by no more than this in every channel look the same.
const COLOUR_TOLERANCE := 0.02
## How far two normals may differ, per component, and still count as parallel.
const NORMAL_TOLERANCE := 0.0002
## Faces whose normal points down more steeply than this are never seen.
const DOWN := -0.99
## Where the camera may be, seen from a surface: this high above the ground (camera_rig.tscn)
## and up to this far away along the ground, in rings of directions.
const CAMERA_HEIGHT := 6.0
const CAMERA_RINGS := [0.0, 1.5, 3.0, 5.0, 8.0]
const CAMERA_DIRECTIONS := 8


## One place where two surfaces fight.
class Fight:
	var mesh_a: MeshInstance3D
	var mesh_b: MeshInstance3D
	## The middle of one of the overlapping pieces, in world space.
	var position: Vector3
	## The side the surfaces are seen from.
	var normal: Vector3
	## The visible overlap, in square metres.
	var area := 0.0


## A world-space triangle.
class Tri:
	var mesh: MeshInstance3D
	var points: PackedVector3Array
	var uvs: PackedVector2Array
	## Points to the side the front face is seen from.
	var normal: Vector3
	var material: Material
	## Drawn from the front, and from the back.
	var front := true
	var back := false
	## The triangle in its bucket's plane, wound anticlockwise, and its bounds there.
	var flat: PackedVector2Array
	var bounds: Rect2


var _images := {}  # Texture2D -> Image, or null if it can't be read
var _occluders: TriangleMesh


## Every z-fight under `root`, largest first, one per pair of meshes and plane.
func find(root: Node) -> Array[Fight]:
	var tris: Array[Tri] = []
	var solid_faces := PackedVector3Array()
	_collect(root, tris, solid_faces)
	_occluders = TriangleMesh.new()
	if not solid_faces.is_empty():
		_occluders.create_from_faces(solid_faces)

	var fights: Array[Fight] = []
	for bucket: Array in _coplanar_groups(tris):
		fights.append_array(_fights_in_plane(bucket))
	fights.sort_custom(func(a: Fight, b: Fight) -> bool: return a.area > b.area)
	return fights


## The fights as lines of text, one per kind: the same prop fighting with itself, or the
## same two pieces meeting, is one problem however often a level repeats it.
static func summarise(fights: Array[Fight], root: Node) -> String:
	var kinds := {}
	for fight in fights:
		var names := [_label(fight.mesh_a, root), _label(fight.mesh_b, root)]
		names.sort()
		if not kinds.has(names):
			kinds[names] = []
		kinds[names].append(fight)
	var lines := PackedStringArray()
	for names: Array in kinds:
		var largest: Fight = kinds[names][0]
		var what: String = "%s with itself" % names[0] if names[0] == names[1] \
				else "%s with %s" % names
		lines.append("%s: %d place(s), up to %.0f cm², e.g. %s at (%.2f, %.3f, %.2f) facing (%.1f, %.1f, %.1f)" % [
			what, kinds[names].size(), largest.area * 10000.0, root.get_path_to(largest.mesh_a),
			largest.position.x, largest.position.y, largest.position.z,
			largest.normal.x, largest.normal.y, largest.normal.z])
	return "\n".join(lines)


## The scene or model file a mesh comes from, and its path in there.
static func _label(mesh: Node, root: Node) -> String:
	var node := mesh
	while node != root and node.scene_file_path.is_empty():
		node = node.get_parent()
	if node == mesh:
		return node.scene_file_path.get_file()
	if node == root:
		return str(root.get_path_to(mesh))
	return "%s:%s" % [node.scene_file_path.get_file(), node.get_path_to(mesh)]


# -- reading the scene ------------------------------------------------------------

func _collect(node: Node, tris: Array[Tri], solid_faces: PackedVector3Array) -> void:
	if node is MeshInstance3D and node.mesh and node.is_visible_in_tree():
		_collect_mesh(node, tris, solid_faces)
	# Include internal children: LockMark and the doors build their marks as those.
	for child in node.get_children(true):
		_collect(child, tris, solid_faces)


func _collect_mesh(mi: MeshInstance3D, tris: Array[Tri], solid_faces: PackedVector3Array) -> void:
	var xform := mi.global_transform
	# Keeps normals on the front side of mirrored meshes too, as the renderer does.
	var normal_basis := xform.basis.inverse().transposed()
	for surface in mi.mesh.get_surface_count():
		if mi.mesh is ArrayMesh and mi.mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := mi.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		var index := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			index = arrays[Mesh.ARRAY_INDEX]
		if index.is_empty():
			index = PackedInt32Array(range(verts.size()))

		var material := mi.get_active_material(surface)
		var cull := BaseMaterial3D.CULL_BACK
		if material is BaseMaterial3D:
			cull = material.cull_mode
		elif material is ShaderMaterial and material.shader:
			if material.shader.code.contains("cull_disabled"):
				cull = BaseMaterial3D.CULL_DISABLED
			elif material.shader.code.contains("cull_front"):
				cull = BaseMaterial3D.CULL_FRONT
		var opaque := _is_opaque(material)
		for i in range(0, index.size() - 2, 3):
			var a := verts[index[i]]
			var b := verts[index[i + 1]]
			var c := verts[index[i + 2]]
			# Godot's front faces are wound clockwise. The normal comes from the mesh's own
			# coordinates, which are more precise than world ones for small triangles.
			var cross := normal_basis * (c - a).cross(b - a)
			if cross.length_squared() < 1e-16:
				continue
			var tri := Tri.new()
			tri.mesh = mi
			tri.points = PackedVector3Array([xform * a, xform * b, xform * c])
			if not uvs.is_empty():
				tri.uvs = PackedVector2Array([uvs[index[i]], uvs[index[i + 1]], uvs[index[i + 2]]])
			tri.normal = cross.normalized()
			tri.material = material
			tri.front = cull != BaseMaterial3D.CULL_FRONT
			tri.back = cull != BaseMaterial3D.CULL_BACK
			tris.append(tri)
			if opaque:
				solid_faces.append_array(tri.points)


static func _is_opaque(material: Material) -> bool:
	if material is BaseMaterial3D:
		return material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	if material is ShaderMaterial and material.shader:
		return not material.shader.code.contains("ALPHA")
	return true


# -- matching up triangles -----------------------------------------------------------

## Groups the triangles by the plane they lie in. A triangle near the edge of a group's
## range goes in the next one too, so the groups may share pairs.
func _coplanar_groups(tris: Array[Tri]) -> Array:
	var groups := {}
	for tri in tris:
		var n := _plane_direction(tri.normal)
		var d := n.dot((tri.points[0] + tri.points[1] + tri.points[2]) / 3.0)
		for x: int in _cells(n.x, 0.01, NORMAL_TOLERANCE):
			for y: int in _cells(n.y, 0.01, NORMAL_TOLERANCE):
				for z: int in _cells(n.z, 0.01, NORMAL_TOLERANCE):
					for w: int in _cells(d, 0.01, PLANE_GAP):
						var key := Vector4i(x, y, z, w)
						if not groups.has(key):
							groups[key] = []
						groups[key].append(tri)
	return groups.values().filter(func(group: Array) -> bool: return group.size() > 1)


## The same direction for a normal and its opposite.
static func _plane_direction(n: Vector3) -> Vector3:
	for v: float in [n.y, n.x, n.z]:
		if absf(v) > 0.001:
			return n if v > 0 else -n
	return n


static func _cells(value: float, size: float, tolerance: float) -> Array:
	var low := roundi((value - tolerance) / size)
	var high := roundi((value + tolerance) / size)
	return [low] if low == high else [low, high]


func _fights_in_plane(group: Array) -> Array[Fight]:
	# Flatten the triangles onto the plane, then sweep across it to find the overlaps.
	var n := _plane_direction(group[0].normal)
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.7 else Vector3.UP).normalized()
	var v := n.cross(u)
	for tri: Tri in group:
		var flat := PackedVector2Array()
		for p in tri.points:
			flat.append(Vector2(p.dot(u), p.dot(v)))
		if (flat[1] - flat[0]).cross(flat[2] - flat[0]) < 0:
			# Turn the winding round. The normal is stored, so nothing else needs the order.
			flat = PackedVector2Array([flat[0], flat[2], flat[1]])
			tri.points = PackedVector3Array([tri.points[0], tri.points[2], tri.points[1]])
			if not tri.uvs.is_empty():
				tri.uvs = PackedVector2Array([tri.uvs[0], tri.uvs[2], tri.uvs[1]])
		tri.flat = flat
		tri.bounds = Rect2(flat[0], Vector2.ZERO).expand(flat[1]).expand(flat[2])
	group.sort_custom(func(a: Tri, b: Tri) -> bool: return a.bounds.position.x < b.bounds.position.x)

	var found := {}
	for i in group.size():
		var a: Tri = group[i]
		var a_end := a.bounds.end
		for j in range(i + 1, group.size()):
			var b: Tri = group[j]
			if b.bounds.position.x >= a_end.x:
				break
			if b.bounds.position.y >= a_end.y or b.bounds.end.y <= a.bounds.position.y:
				continue
			_check_pair(a, b, n, u, v, found)
	var fights: Array[Fight] = []
	for fight: Fight in found.values():
		if fight.area >= MIN_AREA:
			fights.append(fight)
	return fights


## Adds the overlap of two triangles in the same group to `found`, if they'd fight.
func _check_pair(a: Tri, b: Tri, n: Vector3, u: Vector3, v: Vector3, found: Dictionary) -> void:
	if absf(a.normal.dot(b.normal)) < 1.0 - NORMAL_TOLERANCE:
		return
	var sides: Array[Vector3] = []
	for side: Vector3 in [n, -n]:
		if side.y > DOWN and _drawn_from(a, side) and _drawn_from(b, side):
			sides.append(side)
	if sides.is_empty():
		return
	var overlap := _clip(a.flat, b.flat)
	if overlap.size() < 3:
		return
	var area := 0.0
	var perimeter := 0.0
	var middle := Vector2.ZERO
	for i in overlap.size():
		var p := overlap[i]
		var q := overlap[(i + 1) % overlap.size()]
		area += p.cross(q) / 2.0
		perimeter += p.distance_to(q)
		middle += p / overlap.size()
	# A long strip's width is twice its area over its perimeter.
	if perimeter <= 0.0 or 2.0 * area / perimeter < MIN_WIDTH:
		return

	# Look at the middle and part of the way out to each corner.
	var samples := PackedVector2Array([middle])
	for p in overlap:
		samples.append(middle.lerp(p, 0.8))
	var seen_from := Vector3.ZERO
	var seen_at := Vector3.ZERO
	for s in samples:
		var on_a := _point_on(a, s, n, u, v)
		var on_b := _point_on(b, s, n, u, v)
		if on_a.distance_to(on_b) > PLANE_GAP:
			return
		if seen_from != Vector3.ZERO or _look_the_same(a, b, s):
			continue
		for side in sides:
			if _can_be_seen(on_a, side):
				seen_from = side
				seen_at = on_a
				break
	if seen_from == Vector3.ZERO:
		return

	var ids := [a.mesh.get_instance_id(), b.mesh.get_instance_id()]
	ids.sort()
	var key := [ids, seen_from]
	if not found.has(key):
		var fight := Fight.new()
		fight.mesh_a = a.mesh
		fight.mesh_b = b.mesh
		fight.normal = seen_from
		fight.position = seen_at
		found[key] = fight
	found[key].area += area


static func _drawn_from(tri: Tri, side: Vector3) -> bool:
	return tri.front if tri.normal.dot(side) > 0 else tri.back


## The part of one anticlockwise triangle that's inside another.
static func _clip(subject: PackedVector2Array, clip: PackedVector2Array) -> PackedVector2Array:
	var result := subject
	for i in 3:
		var from := clip[i]
		var edge := clip[(i + 1) % 3] - from
		var input := result
		result = PackedVector2Array()
		for j in input.size():
			var p := input[j]
			var q := input[(j + 1) % input.size()]
			var p_side := edge.cross(p - from)
			var q_side := edge.cross(q - from)
			if p_side >= 0:
				result.append(p)
			if (p_side > 0 and q_side < 0) or (p_side < 0 and q_side > 0):
				result.append(p.lerp(q, p_side / (p_side - q_side)))
		if result.is_empty():
			break
	return result


## The point of a triangle's plane at `at` on the group's plane.
static func _point_on(tri: Tri, at: Vector2, n: Vector3, u: Vector3, v: Vector3) -> Vector3:
	var p := u * at.x + v * at.y
	return p + n * ((tri.points[0] - p).dot(tri.normal) / n.dot(tri.normal))


# -- what the player sees --------------------------------------------------------------

## Whether the camera could see `point` from the side `normal` points to, with the opaque
## geometry in the way.
func _can_be_seen(point: Vector3, normal: Vector3) -> bool:
	var from := point + normal * (PLANE_GAP * 2.0)
	for ring: float in CAMERA_RINGS:
		for i in (CAMERA_DIRECTIONS if ring > 0 else 1):
			var angle := TAU * i / CAMERA_DIRECTIONS
			var camera := Vector3(point.x + cos(angle) * ring, CAMERA_HEIGHT, point.z + sin(angle) * ring)
			if (camera - from).dot(normal) <= 0:
				continue
			if _occluders.intersect_segment(from, camera).is_empty():
				return true
	return false


## Whether both triangles come out the same at `at`, so it doesn't matter which one wins.
func _look_the_same(a: Tri, b: Tri, at: Vector2) -> bool:
	# World-space textures, and plain colours, are the same all over a material.
	if a.material == b.material:
		if a.material is not BaseMaterial3D:
			return true
		if a.material.uv1_triplanar and a.material.uv1_world_triplanar:
			return true
	if a.material is not BaseMaterial3D or b.material is not BaseMaterial3D:
		return false
	if a.material.emission_enabled != b.material.emission_enabled:
		return false
	var colour_a = _colour_at(a, at)
	var colour_b = _colour_at(b, at)
	if colour_a == null or colour_b == null:
		return false
	return absf(colour_a.r - colour_b.r) <= COLOUR_TOLERANCE \
			and absf(colour_a.g - colour_b.g) <= COLOUR_TOLERANCE \
			and absf(colour_a.b - colour_b.b) <= COLOUR_TOLERANCE


## The albedo of a triangle at a point on its plane, or null if it can't be worked out.
func _colour_at(tri: Tri, at: Vector2) -> Variant:
	var material: BaseMaterial3D = tri.material
	if material.albedo_texture == null:
		return material.albedo_color
	var image := _image_of(material.albedo_texture)
	if image == null or tri.uvs.is_empty() or material.uv1_triplanar:
		return null
	var weights := _weights(tri, at)
	var uv := tri.uvs[0] * weights.x + tri.uvs[1] * weights.y + tri.uvs[2] * weights.z
	uv = uv * Vector2(material.uv1_scale.x, material.uv1_scale.y) \
			+ Vector2(material.uv1_offset.x, material.uv1_offset.y)
	var x := posmod(floori(uv.x * image.get_width()), image.get_width())
	var y := posmod(floori(uv.y * image.get_height()), image.get_height())
	return image.get_pixel(x, y) * material.albedo_color


## How much each of the triangle's points counts towards the point `at` on its plane.
static func _weights(tri: Tri, at: Vector2) -> Vector3:
	var f := tri.flat
	var whole := (f[1] - f[0]).cross(f[2] - f[0])
	var second := (at - f[0]).cross(f[2] - f[0]) / whole
	var third := (f[1] - f[0]).cross(at - f[0]) / whole
	return Vector3(1.0 - second - third, second, third)


func _image_of(texture: Texture2D) -> Image:
	if not _images.has(texture):
		var image := texture.get_image()
		if image and image.is_compressed():
			image = image.duplicate()
			if image.decompress() != OK:
				image = null
		_images[texture] = image
	return _images[texture]

extends GutTest
## ZFightFinder, the helper behind test_z_fighting.gd, on small made-up scenes.

var root: Node3D


func before_each() -> void:
	root = add_child_autofree(Node3D.new())


func _material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	return material


func _add(mesh: Mesh, position: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material(colour)
	mi.position = position
	root.add_child(mi)
	return mi


func _floor(position: Vector3, colour: Color, size := Vector2(2, 2)) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	return _add(mesh, position, colour)


func _box(position: Vector3, colour: Color, size := Vector3.ONE) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(mesh, position, colour)


func _find() -> Array[ZFightFinder.Fight]:
	return ZFightFinder.new().find(root)


func test_finds_overlapping_floors() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3(1, 0, 1), Color.BLUE)
	var fights := _find()
	assert_eq(fights.size(), 1)
	assert_almost_eq(fights[0].area, 1.0, 0.001, "they share one square metre")
	assert_almost_eq(fights[0].normal, Vector3.UP, Vector3.ONE * 0.001)
	assert_between(fights[0].position.x, 0.0, 1.0)
	assert_between(fights[0].position.z, 0.0, 1.0)


func test_finds_floors_a_hair_apart() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3(0, 0.0005, 0), Color.BLUE)
	assert_eq(_find().size(), 1)


func test_finds_flush_box_sides_at_any_angle() -> void:
	# A small box let into a big one, with their fronts level.
	_box(Vector3(0, 1, 0), Color.RED)
	_box(Vector3(0, 1, 0.4), Color.BLUE, Vector3(0.2, 0.2, 0.2))
	for degrees in [0.0, 37.0, 90.0, 200.0]:
		root.rotation_degrees.y = degrees
		root.position = Vector3(-13, 0, 21)
		var fights := _find()
		assert_eq(fights.size(), 1, "turned %d degrees" % degrees)
		if fights.size() == 1:
			assert_almost_eq(fights[0].area, 0.04, 0.0001)
			assert_almost_eq(fights[0].normal, root.basis.z, Vector3.ONE * 0.001)


func test_finds_overlaps_in_mirrored_meshes() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3.ZERO, Color.BLUE).scale.x = -1
	assert_eq(_find().size(), 1)


func test_finds_overlaps_between_different_texels_of_one_material() -> void:
	# The palette materials: one texture, with the colour picked by the UVs.
	var image := Image.create_empty(2, 1, false, Image.FORMAT_RGB8)
	image.set_pixel(0, 0, Color.RED)
	image.set_pixel(1, 0, Color.BLUE)
	var palette := _material(Color.WHITE)
	palette.albedo_texture = ImageTexture.create_from_image(image)
	var quads: Array[MeshInstance3D] = []
	for u in [0.25, 0.75]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1)]:
			st.set_uv(Vector2(u, 0.5))
			st.add_vertex(p)
		var mi := _add(st.commit(), Vector3.ZERO, Color.WHITE)
		mi.material_override = palette
		quads.append(mi)
	assert_eq(_find().size(), 1, "red over blue")
	quads[1].mesh = quads[0].mesh
	assert_eq(_find().size(), 0, "red over red")


func test_ignores_floors_layered_5_mm_apart() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3(0, 0.005, 0), Color.BLUE)
	assert_eq(_find().size(), 0)


func test_ignores_floors_that_only_touch() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3(2, 0, 0), Color.BLUE)
	assert_eq(_find().size(), 0)


func test_ignores_overlaps_of_the_same_colour() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3(1, 0, 1), Color.RED)
	assert_eq(_find().size(), 0)


func test_ignores_boxes_standing_on_a_floor() -> void:
	# The boxes' undersides are in the floor's plane, but face down.
	_floor(Vector3.ZERO, Color.GREEN, Vector2(10, 10))
	_box(Vector3(0, 0.5, 0), Color.RED)
	assert_eq(_find().size(), 0)


func test_ignores_faces_shut_between_touching_boxes() -> void:
	_box(Vector3(0, 0.5, 0), Color.RED)
	_box(Vector3(1, 0.5, 0), Color.BLUE)
	for mi: MeshInstance3D in root.get_children():
		mi.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	assert_eq(_find().size(), 0)


func test_ignores_overlaps_covered_by_other_geometry() -> void:
	_floor(Vector3(0, 0.5, 0), Color.RED, Vector2(0.5, 0.5))
	_floor(Vector3(0, 0.5, 0), Color.BLUE, Vector2(0.5, 0.5))
	assert_eq(_find().size(), 1, "in the open")
	_box(Vector3(0, 0.5, 0), Color.GREEN)
	assert_eq(_find().size(), 0, "inside a box")


func test_ignores_hidden_meshes() -> void:
	_floor(Vector3.ZERO, Color.RED)
	_floor(Vector3.ZERO, Color.BLUE).hide()
	assert_eq(_find().size(), 0)

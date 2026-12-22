extends SceneTree
## Takes the pictures of the levels that stand in the menus' town: one of each level in
## MainMenu.LEVELS, cut out along its fences. Run it through take_level_pictures.ps1, which
## keeps the window out of sight, whenever a level's look or layout changes. It takes all of
## them, or only the ones named after `--`, like `3_night_shift`.
##
## PlotPicture says how they're framed. Run a headless import afterwards.

const QUALITY := 0.92
## Long enough for the guards to be out on their rounds and the platforms over their pits.
const SETTLE := 3.0
## What the town has its own of.
const TOWN_HAS := ["Player", "Exterior/OuterTrees", "Exterior/Ground/Road", "Exterior/Ground/RoadKerbs",
		"Exterior/Ground/FarSidewalk", "Exterior/Ground/RoadDashes", "Exterior/Ground/FarGrass"]


func _initialize() -> void:
	# Nothing is in the tree until the first frame.
	await process_frame
	var only := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(PlotPicture.PICTURES.get_base_dir())
	for level in MainMenu.LEVELS:
		if only.is_empty() or PlotPicture.name_of(level) in only:
			await _take(level)
	quit()


func _take(entry: Dictionary) -> void:
	var level: Node3D = load(entry.scene).instantiate()
	# The town does the tonemapping, once, for the pictures and everything round them.
	var world: WorldEnvironment = level.get_node("WorldEnvironment")
	world.environment = world.environment.duplicate()
	world.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# The light in the shadows comes from the background's colour, and a cut-out has none.
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	root.add_child(level)
	for path in TOWN_HAS:
		level.get_node(path).hide()
	_trim_lawn(level)

	var rect := PlotPicture.view()
	var viewport := SubViewport.new()
	viewport.size = Vector2i((rect.size * PlotPicture.PIXELS_PER_METRE).round())
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	level.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rect.size.y
	camera.far = 200
	var middle := rect.get_center()
	camera.transform = Transform3D(PlotPicture.basis(), PlotPicture.basis() * Vector3(middle.x, middle.y, 70))
	viewport.add_child(camera)
	camera.make_current()
	await create_timer(SETTLE).timeout
	await RenderingServer.frame_post_draw
	var path := PlotPicture.PICTURES % PlotPicture.name_of(entry)
	var err := viewport.get_texture().get_image().save_webp(path, true, QUALITY)
	print("%s: %s" % [path, error_string(err)])
	level.free()
	await process_frame


## Pulls the lawn's edges in to the fences. It's made of upright rectangles, round any pits, so
## moving their corners keeps their shape.
func _trim_lawn(level: Node3D) -> void:
	var side: float = level.get_node("Exterior/Bounds/East").position.x
	var back: float = level.get_node("Exterior/Bounds/North").position.z
	var lawn: MeshInstance3D = level.get_node("Environment/Ground/Grass")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for corner in lawn.mesh.get_faces():
		var at := corner + lawn.position
		at.x = clampf(at.x, -side, side)
		at.z = clampf(at.z, back, PlotPicture.GROUND.end.y)
		st.add_vertex(at - lawn.position)
	lawn.mesh = st.commit()

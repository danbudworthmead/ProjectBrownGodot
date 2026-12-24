extends SceneTree
## Films one shot of the trailer. Run through tools/trailer/trailer.ps1, which records it with
## Godot's movie writer. The shots are in shots.gd: this is the film crew.
##
##   godot --path . --fixed-fps 60 --write-movie x.avi -s res://tools/trailer/trailer.gd -- --shot NAME
##
## Options (after the bare `--`):
##   --shot <name>       the function in shots.gd to run
##   --sheet <seconds>   save a contact sheet with a picture this often, instead of a film
##   --out <dir>         where the contact sheet goes
##
## It prints which frames of the recording are the shot, because loading the level is on the
## front of it. edit.py cuts the shots together.

const SHEET_COLUMNS := 4
const SHEET_SIZE := Vector2i(480, 270)

var shot := ""
var out := "res://screenshots/trailer"
var sheet_every := 0.0

var world: Node
var camera: Camera3D
var _shots: Object
var _walkers := {}
var _camera_from := {}
var _camera_to := {}
var _camera_time := 0.0
var _camera_length := 0.0
var _camera_ease := 1
var _shake := 0.0
var _shake_fade := 0.0
var _clock := 0.0
var _rolling := false
var _pictures: Array[Image] = []
var _next_picture := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		match args[i]:
			"--shot":
				shot = args[i + 1]
			"--sheet":
				sheet_every = args[i + 1].to_float()
			"--out":
				out = args[i + 1]
	_run.call_deferred()


func _run() -> void:
	Progress.path = ""
	seed(7)
	root.msaa_3d = Viewport.MSAA_4X
	_shots = load("res://tools/trailer/shots.gd").new(self)
	if not _shots.has_method(shot):
		printerr("trailer: no shot called '%s'" % shot)
		quit(1)
		return
	await _shots.call(shot)
	print("trailer: end ", Engine.get_frames_drawn())
	if sheet_every > 0.0:
		_save_sheet()
	quit()


# -- the set -------------------------------------------------------------------

## Opens a level by the start of its file's name, such as "1_diner". Nobody can see the player
## unless the shot says so.
func open_level(level: String) -> Node:
	for file in DirAccess.get_files_at("res://scenes/worlds/levels"):
		if file.trim_suffix(".remap").begins_with(level + "_"):
			return await open_scene("res://scenes/worlds/levels/" + file.trim_suffix(".remap"))
	printerr("trailer: no level called '%s'" % level)
	return null


func open_scene(path: String) -> Node:
	change_scene_to_file(path)
	await process_frame
	while current_scene == null:
		await process_frame
	world = current_scene
	if not Cheats.is_on(Cheats.UNSEEN):
		Cheats.switch(Cheats.UNSEEN)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	for screen in world.find_children("*", "CanvasLayer", true, false):
		screen.visible = false
	# A little more light and colour than in the game, which is graded to be looked down on.
	var holder: WorldEnvironment = world.get_node_or_null("WorldEnvironment")
	if holder:
		holder.environment = grade(holder.environment.duplicate())
	_make_camera()
	await settle(4)
	return world


func grade(env: Environment) -> Environment:
	env.tonemap_exposure = 1.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14
	return env


## An empty stage with a sky, for the title cards.
func open_stage() -> Node3D:
	world = Node3D.new()
	root.add_child(world)
	current_scene = world
	_make_camera()
	return world


func _make_camera() -> void:
	camera = Camera3D.new()
	camera.name = "TrailerCamera"
	camera.far = 400.0
	world.add_child(camera)
	camera.make_current()


func settle(frames: int) -> void:
	for i in frames:
		await physics_frame


## Camera, action. Everything before this is cut.
func begin() -> void:
	await process_frame
	camera.make_current()
	print("trailer: begin ", Engine.get_frames_drawn())
	_rolling = true
	_clock = 0.0
	_next_picture = 0.0


func wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout


func node(path: String) -> Node:
	var found := world.get_node_or_null(path)
	return found if found else world.find_child(path, true, false)


func player() -> CharacterBody3D:
	return world.get_node("Player")


# -- the camera ----------------------------------------------------------------

func view(from: Vector3, at: Vector3, fov := 40.0) -> void:
	_camera_to = {from = from, at = at, fov = fov}
	_camera_from = _camera_to
	_camera_length = 0.0
	_place_camera(1.0)


## Moves to a new view. `easing` 0 is a steady move, 1 starts and stops gently, 2 only stops gently.
func move_view(from: Vector3, at: Vector3, fov: float, seconds: float, easing := 0) -> void:
	_camera_from = _camera_to
	_camera_to = {from = from, at = at, fov = fov}
	_camera_time = 0.0
	_camera_length = seconds
	_camera_ease = easing


## The game's own view of a spot: 65 degrees down, from 6 m up, or further back.
func game_view(at: Vector3, back := 1.0, fov := 50.0) -> void:
	view(at + Vector3(0, 6.0, 3.0) * back, at + Vector3(0, 0.0, 0.2), fov)


func shake(amount: float, seconds: float) -> void:
	_shake = amount
	_shake_fade = amount / seconds


func _place_camera(t: float) -> void:
	match _camera_ease:
		1:
			t = smoothstep(0.0, 1.0, t)
		2:
			t = 1.0 - pow(1.0 - t, 3.0)
	var from: Vector3 = _camera_from.from.lerp(_camera_to.from, t)
	var at: Vector3 = _camera_from.at.lerp(_camera_to.at, t)
	camera.fov = lerpf(_camera_from.fov, _camera_to.fov, t)
	var up := Vector3.UP if absf((at - from).normalized().y) < 0.99 else Vector3.FORWARD
	camera.look_at_from_position(from, at, up)
	if _shake > 0.0:
		camera.position += camera.basis * Vector3(sin(_clock * 71.0), sin(_clock * 89.0 + 1.0), 0) * _shake


# -- the cast ------------------------------------------------------------------

## Takes a guard off his round, or the player off the keyboard, to do as he's told.
func direct(actor: CharacterBody3D, at := Vector3.INF, facing := INF) -> CharacterBody3D:
	actor.set_physics_process(false)
	var tree := actor.get_node_or_null("BeehaveTree")
	if tree:
		tree.process_mode = Node.PROCESS_MODE_DISABLED
	actor.velocity = Vector3.ZERO
	if at != Vector3.INF:
		actor.global_position = at
	if facing != INF:
		face(actor, facing)
	return actor


## Turns someone at once. 0 is away from the game's camera (-Z), 180 is towards it, 90 is left.
func face(actor: Node3D, degrees: float) -> void:
	var model: Node3D = actor.get_node_or_null("Model")
	if model:
		actor.global_rotation.y = deg_to_rad(degrees)
	else:
		model = actor.get_node("PlayerModel")
	model.global_rotation.y = deg_to_rad(degrees)


## Walks someone along points. Waits for nothing: use walked() for that.
func walk(actor: CharacterBody3D, points: Array, speed := 3.0) -> void:
	_walkers[actor] = {points = points.duplicate(), speed = speed}


func walked(actor: CharacterBody3D) -> void:
	while _walkers.has(actor):
		await physics_frame


func stop(actor: CharacterBody3D) -> void:
	_walkers.erase(actor)
	actor.velocity = Vector3.ZERO


## Anyone of the staff, wherever he's wanted.
func hire(outfit: GuardModel.Outfit, at: Vector3, facing := 180.0) -> CharacterBody3D:
	var guard: CharacterBody3D = load("res://scenes/characters/guard/guard.tscn").instantiate()
	guard.outfit = outfit
	guard.speed = 3.0
	guard.turn_speed = 10.0
	guard.position = at
	guard.patrol_path = Node3D.new()
	guard.add_child(guard.patrol_path)
	world.add_child(guard)
	return direct(guard, at, facing)


## Puts everyone else out of the picture.
func send_home(keep: Array = []) -> void:
	for guard in get_nodes_in_group(&"guards"):
		if guard not in keep:
			direct(guard, Vector3(0, -50, 0))
			guard.visible = false


# -- rolling -------------------------------------------------------------------

func _physics_process(delta: float) -> bool:
	for actor: CharacterBody3D in _walkers.keys():
		var walk: Dictionary = _walkers[actor]
		var to: Vector3 = walk.points[0] - actor.global_position
		var step: float = walk.speed * delta
		if to.length() <= step:
			actor.global_position = walk.points.pop_front()
			if walk.points.is_empty():
				_walkers.erase(actor)
				actor.velocity = Vector3.ZERO
			continue
		actor.velocity = to.normalized() * walk.speed
		actor.global_position += to.normalized() * step
		if actor.has_node("Model"):
			actor.global_rotation.y = atan2(-to.x, -to.z)
	return false


func _process(delta: float) -> bool:
	_clock += delta
	if _shake > 0.0:
		_shake = maxf(_shake - _shake_fade * delta, 0.0)
	if camera and is_instance_valid(camera) and not _camera_to.is_empty():
		_camera_time += delta
		_place_camera(clampf(_camera_time / _camera_length, 0.0, 1.0) if _camera_length > 0.0 else 1.0)
	if _shots and _shots.has_method("tick"):
		_shots.tick(delta)
	# A chase in the trailer has its own music, so not the game's sting.
	var sound := world.get_node_or_null("LevelSound") if world and is_instance_valid(world) else null
	if sound:
		sound._since_chase = 0.0
	if _rolling and sheet_every > 0.0 and _clock >= _next_picture:
		_next_picture += sheet_every
		_take_picture()
	return false


func _take_picture() -> void:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(SHEET_SIZE.x, SHEET_SIZE.y, Image.INTERPOLATE_LANCZOS)
	_pictures.append(picture)


func _save_sheet() -> void:
	var rows := ceili(_pictures.size() / float(SHEET_COLUMNS))
	var sheet := Image.create_empty(SHEET_SIZE.x * SHEET_COLUMNS, SHEET_SIZE.y * rows, false, Image.FORMAT_RGB8)
	for i in _pictures.size():
		sheet.blit_rect(_pictures[i], Rect2i(Vector2i.ZERO, SHEET_SIZE),
				Vector2i(i % SHEET_COLUMNS, i / SHEET_COLUMNS) * SHEET_SIZE)
	var dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(dir)
	sheet.save_png(dir.path_join("sheet_%s.png" % shot))
	print("trailer: saved ", dir.path_join("sheet_%s.png" % shot))

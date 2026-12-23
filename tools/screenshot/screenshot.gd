extends SceneTree
## Loads a scene, optionally holds input actions, saves screenshots of the
## game viewport and quits. Run through tools/screenshot/screenshot.ps1, or:
##   godot --path . --windowed -s res://tools/screenshot/screenshot.gd -- [options]
##
## Options (after the bare `--`):
##   --scene <res://path.tscn>   scene to load (default: the project's main scene)
##   --delay <seconds>           wait before the first shot (default 2)
##   --shots <n>                 number of shots (default 1)
##   --interval <seconds>        time between shots (default 1)
##   --hold <action>=<seconds>   hold an input action from scene start; repeatable
##   --out <dir>                 output folder (default res://screenshots)
##   --name <prefix>             file name prefix (default "shot")
##   --max-width <px>            downscale wider shots to this width; 0 = off (default 1280)
##   --player-at <x,y,z>         move the scene's Player node here before the first shot
##   --camera <node path>        shoot through this Camera3D (path from the scene root)
##   --cheat <name>              switch on a cheat from Cheats, such as AUTOPILOT; repeatable


var _opts := {
	"scene": "",
	"delay": 2.0,
	"shots": 1,
	"interval": 1.0,
	"out": "res://screenshots",
	"name": "shot",
	"max_width": 1280,
	"player_at": null,
	"camera": "",
}
var _holds: Array[Array] = []


func _initialize() -> void:
	if not _parse_args(OS.get_cmdline_user_args()):
		quit(1)
		return

	var scene: String = _opts.scene
	if scene.is_empty():
		scene = ProjectSettings.get_setting("application/run/main_scene", "")
	if scene.is_empty() or not ResourceLoader.exists(scene):
		printerr("screenshot: scene not found: '%s'" % scene)
		quit(1)
		return

	var err := change_scene_to_file(scene)
	if err != OK:
		printerr("screenshot: failed to load '%s' (error %d)" % [scene, err])
		quit(1)
		return

	print("screenshot: loaded ", scene)
	_run.call_deferred()


func _run() -> void:
	# change_scene_to_file swaps the scene in on a later frame.
	while current_scene == null:
		await process_frame
	if not _opts.camera.is_empty():
		var camera := current_scene.get_node_or_null(NodePath(_opts.camera)) as Camera3D
		if camera:
			camera.make_current()
		else:
			printerr("screenshot: --camera '%s' is not a Camera3D in the scene" % _opts.camera)
	if _opts.player_at != null:
		var player := current_scene.get_node_or_null("Player") as Node3D
		if player:
			player.global_position = _opts.player_at
		else:
			printerr("screenshot: --player-at given but the scene has no Player node")

	for hold in _holds:
		_hold_action(hold[0], hold[1])

	var out_dir := _resolve_dir(_opts.out)
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Keep Godot from importing the PNGs when the folder is inside the project.
	var gdignore := out_dir.path_join(".gdignore")
	if out_dir.begins_with(ProjectSettings.globalize_path("res://")) and not FileAccess.file_exists(gdignore):
		FileAccess.open(gdignore, FileAccess.WRITE)

	await create_timer(_opts.delay).timeout
	for i in _opts.shots:
		if i > 0:
			await create_timer(_opts.interval).timeout
		await RenderingServer.frame_post_draw
		var path := out_dir.path_join("%s_%d.png" % [_opts.name, i + 1])
		var image := root.get_texture().get_image()
		if _opts.max_width > 0 and image.get_width() > _opts.max_width:
			var height := roundi(image.get_height() * float(_opts.max_width) / image.get_width())
			image.resize(_opts.max_width, height, Image.INTERPOLATE_LANCZOS)
		var err := image.save_png(path)
		if err == OK:
			print("screenshot: saved ", path)
		else:
			printerr("screenshot: could not save %s (error %d)" % [path, err])

	quit()


func _hold_action(action: String, seconds: float) -> void:
	Input.action_press(action)
	await create_timer(seconds).timeout
	Input.action_release(action)


func _resolve_dir(dir: String) -> String:
	if dir.begins_with("res://") or dir.begins_with("user://"):
		return ProjectSettings.globalize_path(dir)
	if dir.is_absolute_path():
		return dir
	return ProjectSettings.globalize_path("res://").path_join(dir)


func _parse_args(args: PackedStringArray) -> bool:
	var i := 0
	while i < args.size():
		var key := args[i]
		if not key.begins_with("--") or i + 1 >= args.size():
			printerr("screenshot: bad or incomplete argument '%s'" % key)
			return false
		var value := args[i + 1]
		match key.trim_prefix("--"):
			"scene":
				_opts.scene = value
			"delay":
				_opts.delay = value.to_float()
			"shots":
				_opts.shots = maxi(1, value.to_int())
			"interval":
				_opts.interval = value.to_float()
			"out":
				_opts.out = value
			"name":
				_opts.name = value
			"player-at":
				var xyz := value.split_floats(",")
				if xyz.size() != 3:
					printerr("screenshot: bad --player-at '%s' (use x,y,z)" % value)
					return false
				_opts.player_at = Vector3(xyz[0], xyz[1], xyz[2])
			"camera":
				_opts.camera = value
			"cheat":
				var cheats: Dictionary = (Cheats as Script).get_script_constant_map()
				if not cheats.has(value):
					printerr("screenshot: no cheat called '%s'" % value)
					return false
				if not Cheats.is_on(cheats[value]):
					Cheats.switch(cheats[value])
			"max-width":
				_opts.max_width = value.to_int()
			"hold":
				var parts := value.split("=")
				if parts.size() != 2 or not InputMap.has_action(parts[0]):
					printerr("screenshot: bad --hold '%s' (use <action>=<seconds> with an action from the Input Map)" % value)
					return false
				_holds.append([parts[0], parts[1].to_float()])
			_:
				printerr("screenshot: unknown option '%s'" % key)
				return false
		i += 2
	return true

extends SceneTree
## Writes down what training/teacher.py needs to know of the levels: where the player can walk, how
## far everywhere is from each thing to do, and where the guards go on their rounds and what they
## can see from there. Also where the platforms and moving walls go, and what the cameras see on
## their sweeps. Nobody sees the player meanwhile, and the moving walls hide nothing: the teacher
## works out for itself what they hide.
##   godot --headless --fixed-fps 60 --path . -s tools/ai/record_rounds.gd -- <folder> [level ...]

const SETTLE := 5
## Ticks between the poses, and how many of them.
const EVERY := 12
const POSES := 600
## A guard sees no further than this, in blocks of two by two cells.
const REACH := 14
## Seconds between the places of a platform (teacher.py's TICK) and between a camera's views (its POSE).
const PLACE_EVERY := 0.04
const VIEW_EVERY := 0.2

var _folder := ""
var _levels: Array[int] = []
var _world: World
var _map: PilotMap
var _senses: PilotSenses
var _guards: Array[Node3D]
var _tick := 0
var _rounds: Array[PackedFloat32Array] = []
var _views: Array[PackedInt32Array] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	for i in range(1, args.size()):
		_levels.append(int(args[i]) - 1)
	if _levels.is_empty():
		_levels.assign(range(MainMenu.LEVELS.size()))
	DirAccess.make_dir_recursive_absolute(_folder)
	Progress.path = ""
	Progress.forget()
	Cheats.switch(Cheats.UNSEEN)
	SecurityCamera.draws_beams = false
	_enter()
	physics_frame.connect(_on_tick)


func _enter() -> void:
	_world = load(MainMenu.LEVELS[_levels[0]].scene).instantiate()
	for screen in ["GameOverScreen", "WinScreen", "PauseMenu", "CheatMenu"]:
		_world.get_node(screen).pause_game = false
	root.add_child(_world)
	_tick = 0


func _on_tick() -> void:
	_tick += 1
	if _tick < SETTLE:
		return
	if _tick == SETTLE:
		_map = PilotMap.new()
		_map.build(_world)
		_senses = PilotSenses.new(_world, _map)
		# In the order that training_ground.gd tells of them.
		_guards = _senses._guards
		for wall in _senses._walls:
			wall.collision_layer = 0
		_rounds.clear()
		_views.clear()
		for guard in _guards:
			_rounds.append(PackedFloat32Array())
			_views.append(PackedInt32Array())
	if (_tick - SETTLE) % EVERY == 0:
		for i in _guards.size():
			_note(i)
	if _tick == SETTLE + EVERY * (POSES - 1):
		_save()
		_world.free()
		_levels.pop_front()
		if _levels.is_empty():
			quit()
		else:
			_enter()


func _note(i: int) -> void:
	var guard: Node3D = _guards[i]
	var place := guard.global_position
	var stops: int = guard.patrol_path.get_child_count() if guard.patrol_path else 1
	_rounds[i].append_array([place.x, place.z, guard.global_rotation.y, guard.patrol_path_index % stops])
	var view := PackedInt32Array()
	var x := int((place.x - PilotMap.AREA.position.x) / PilotMap.STEP) / 2
	var z := int((place.z - PilotMap.AREA.position.y) / PilotMap.STEP) / 2
	for dz in range(-REACH, REACH + 1):
		for dx in range(-REACH, REACH + 1):
			var cell := _map._cell((x + dx) * 2, (z + dz) * 2, 0)
			if cell < 0:
				continue
			var middle := _map.place_of(cell) + Vector3(PilotMap.STEP, 0, PilotMap.STEP) / 2.0
			if _senses._would_see(guard, middle):
				view.append((z + dz) * (_map._wide / 2) + x + dx)
	_views[i].append(view.size())
	_views[i].append_array(view)


func _save() -> void:
	var level := MainMenu.LEVELS.find_custom(func(entry): return entry.scene == _world.scene_file_path)
	var file := FileAccess.open("%s/%d.rounds" % [_folder, level], FileAccess.WRITE)
	var numbers := PackedInt32Array([_map._wide, _map._deep, _map._layers, _map.objectives.size(), _guards.size(), POSES])
	for guard in _guards:
		numbers.append(roundi(guard.speed * 1000.0))
	for objective in _map.objectives:
		numbers.append(objective.rest)
	for objective in _map.objectives:
		numbers.append_array(objective.field)
	for view in _views:
		numbers.append(view.size())
		numbers.append_array(view)
	file.store_32(numbers.size())
	file.store_buffer(numbers.to_byte_array())
	file.store_buffer(_map._cells)
	for poses in _rounds:
		file.store_buffer(poses.to_byte_array())
	var movers := _senses._platforms + _senses._walls
	file.store_32(movers.size())
	for mover: MovingPlatform in movers:
		var half := (mover.global_basis * mover._get_box().size).abs() / 2.0
		var is_lift := Array(mover.stops).any(func(stop): return absf(stop.y) > 1.0)
		var count := maxi(roundi(mover.get_trip_time() / PLACE_EVERY), 1)
		file.store_32(2 if mover in _senses._walls else 1 if is_lift else 0)
		file.store_32(count)
		var places := PackedFloat32Array([half.x, half.z])
		for i in count:
			var place := mover._start * mover.offset_at(i * PLACE_EVERY)
			places.append_array([place.x, place.y, place.z])
		file.store_buffer(places.to_byte_array())
	file.store_32(_senses._cameras.size())
	for camera in _senses._cameras:
		var seen := _sweep(camera)
		file.store_buffer(PackedFloat32Array([camera.global_position.x, camera.global_position.z]).to_byte_array())
		file.store_32(seen.size())
		file.store_buffer(seen.to_byte_array())
	file.close()
	print("ROUNDS %s: %d guards, %d things to do" % [MainMenu.LEVELS[level].scene.get_file(), _guards.size(), _map.objectives.size()])


## What a camera sees at each moment of its sweep: for each, how many blocks and then which.
func _sweep(camera: SecurityCamera) -> PackedInt32Array:
	var views := PackedInt32Array()
	for i in roundi(camera.sweep_time * 2.0 / VIEW_EVERY):
		camera._time = i * VIEW_EVERY
		camera.angle = camera._sweep_angle()
		var view := PackedInt32Array()
		for z in _map._deep / 2:
			for x in _map._wide / 2:
				var place := _map.place_of(_map._cell(x * 2, z * 2, 0)) + Vector3(PilotMap.STEP, 0, PilotMap.STEP) / 2.0
				var to := place - camera.global_position
				to.y = 0.0
				if (to.length() < camera.view_range and absf(angle_difference(deg_to_rad(camera.angle), camera._bearing(to))) < deg_to_rad(camera.half_view)
						and camera._cast(camera._eye(), Vector3(place.x, camera._eye().y, place.z)).is_empty()):
					view.append(z * (_map._wide / 2) + x)
		views.append(view.size())
		views.append_array(view)
	return views

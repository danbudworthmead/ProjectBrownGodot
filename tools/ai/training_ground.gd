extends SceneTree
## Plays levels for training/train.py, as fast as they'll go and without drawing anything. The
## trainer starts several of these:
##   godot --headless --fixed-fps 60 --path . -s tools/ai/training_ground.gd -- <port> <seed> [unseen] [tell]
## With `unseen` nobody can see the player, to check that the levels can be walked through. With
## `tell` it also sends TOLD numbers that only the teacher (training/teacher.py) may know.
##
## They talk over a local socket. Each time it's the pilot's turn this sends HEADER numbers and
## two rows of PilotSenses (the run's last, if it has just ended, and the current one), and gets
## back four whole numbers: the choice (-1 gives up on this run), and the level and Start for
## whichever run comes next.

enum Start {
	## Just as the player finds it.
	USUAL,
	## With the guards, platforms and cameras somewhere else on their rounds.
	VARIED,
	## Varied, and some of the way through the level already.
	PART_WAY,
}

const HEADER := 10
## Where the player is and which thing he's to do, 7 numbers for each guard, how far each platform
## and moving wall is through its journey, and whether each camera's on and how far through its sweep.
const MOST_GUARDS := 9
const MOST_MOVERS := 8
const MOST_CAMERAS := 6
const TOLD := 4 + 7 * MOST_GUARDS + MOST_MOVERS + 2 * MOST_CAMERAS
## Seconds without getting any nearer before a run is given up.
const PATIENCE := 25.0
## How many times the par a run can take.
const PARS := 3.0
## The physics server needs a moment to take in a level.
const SETTLE := 3

const PER_METRE := 0.03
const PER_DECISION := -0.002
const KEY := 0.5
const GOAL := 0.5
const WON := 3.0
const QUICK := 1.0
const CAUGHT := -1.0
## Worse than being caught, or it learns to stand at the start of a hard level where it's safe.
const GAVE_UP := -1.5

## Nothing in the game needs these, and it takes a while to set them up.
const EXTRAS := ["Customers", "Workers", "PeekWindows"]
const COSMETIC: Array[StringName] = [&"Model", &"PlayerModel", &"LevelSound", &"PlayerSounds", &"GuardSounds", &"StarClock", &"CameraRig", &"CheatMenu", &"PauseMenu"]

var _socket := StreamPeerTCP.new()
var _is_telling := false
var _scenes := {}
var _maps := {}
var _world: World
var _senses: PilotSenses
var _level := 0
var _start := Start.USUAL
var _next_level := 0
var _next_start := Start.USUAL
var _tick := 0
var _left := 0
var _first_left := 0
var _best_left := 0
var _best_time := 0.0
var _objective := 0
var _clock := 0.0
var _last := PackedFloat32Array()
## Sent with the first look at the next run.
var _ending := PackedFloat32Array()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[1]))
	if "unseen" in args:
		Cheats.switch(Cheats.UNSEEN)
	_is_telling = "tell" in args
	Progress.path = ""
	Progress.forget()
	Engine.print_to_stdout = false
	SecurityCamera.draws_beams = false
	_last.resize(PilotSenses.SIZE)
	_ending.resize(HEADER)
	_socket.connect_to_host("127.0.0.1", int(args[0]))
	while _socket.get_status() == StreamPeerTCP.STATUS_CONNECTING:
		_socket.poll()
		OS.delay_msec(5)
	_socket.set_no_delay(true)
	if not _hear():
		quit(1)
		return
	physics_frame.connect(_on_tick)


func _on_tick() -> void:
	if _world == null:
		_enter()
		return
	_tick += 1
	if _tick < SETTLE:
		return
	if _tick == SETTLE:
		if not _begin():
			printerr("No way through level %d" % _level)
			quit(1)
			return
		_turn(_ending)
		return
	var is_over := _world.has_won or _world.is_game_over
	if is_over or (_tick - SETTLE) % PilotSenses.TICKS == 0:
		_judge()


## Loads the next level, once, and keeps it.
func _enter() -> void:
	_level = _next_level
	_start = _next_start
	var path: String = MainMenu.LEVELS[_level].scene
	if not _scenes.has(path):
		_scenes[path] = load(path)
	_world = _scenes[path].instantiate()
	for screen in ["GameOverScreen", "WinScreen", "PauseMenu", "CheatMenu"]:
		_world.get_node(screen).pause_game = false
	for part in EXTRAS:
		var node := _world.get_node_or_null(part)
		if node:
			node.free()
	root.add_child(_world)
	for node in _world.find_children("*", "", true, false):
		if node.name in COSMETIC:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_tick = 0
	if _start != Start.USUAL:
		_vary()


## Puts everyone somewhere else on their rounds.
func _vary() -> void:
	var clock := randf() * 60.0
	for node in _world.find_children("*", "Node3D", true, false):
		if node is MovingPlatform:
			# All by the same amount, because some of them meet.
			node._time += clock
		elif node is SecurityCamera:
			node._time += randf() * node.sweep_time * 2.0
		elif node.is_in_group(World.GUARD_GROUP) and node.patrol_path and node.patrol_path.get_child_count() > 1:
			var stops: int = node.patrol_path.get_child_count()
			var stop := randi() % stops
			var place: Vector3 = node.patrol_path.get_child(stop).global_position
			node.global_position = Vector3(place.x, node.global_position.y, place.z)
			node.patrol_path_index = (stop + 1) % stops


func _begin() -> bool:
	var path := _world.scene_file_path
	if not _maps.has(path):
		var map := PilotMap.new()
		if not map.build(_world):
			return false
		_maps[path] = map
	var level_map: PilotMap = _maps[path]
	_senses = PilotSenses.new(_world, level_map)
	if _start == Start.PART_WAY:
		_skip_ahead(level_map)
	_clock = 0.0
	_best_time = 0.0
	_objective = _senses.get_objective()
	_left = maxi(_senses.get_left_to_go(), 0)
	_first_left = _left
	_best_left = _left
	return true


## Puts the player down somewhere on the way, with everything before that done.
func _skip_ahead(level_map: PilotMap) -> void:
	for attempt in 12:
		var stage := randi() % level_map.objectives.size()
		var path: PackedInt32Array = level_map.objectives[stage].path
		var cell := path[randi() % path.size()]
		if level_map.is_ride(cell):
			continue
		var place := level_map.place_of(cell)
		if _senses._guards.any(func(guard): return guard.global_position.distance_to(place) < 5.0):
			continue
		for i in stage:
			var done := level_map.objectives[i]
			match done.kind:
				PilotMap.Kind.KEY:
					_world.get_node(done.door).unlock()
					_world.get_node(done.node).queue_free()
				PilotMap.Kind.GOAL:
					_world.has_reached_goal = true
		_world.player.global_position = place + Vector3(0, 0.03, 0)
		_world.player._safe_spot = place
		if _senses._rails and randf() < 0.5:
			_world.player.wear(_senses._rails.pick_random().kind)
		return


## Marks the last decision, and asks for the next one.
func _judge() -> void:
	_clock += PilotSenses.TICKS / 60.0
	var reward := PER_DECISION
	var objective := _senses.get_objective()
	var left := _senses.get_left_to_go()
	if objective != _objective:
		for i in range(_objective, objective):
			reward += KEY if _senses.map.objectives[i].kind == PilotMap.Kind.KEY else GOAL
		_objective = objective
	elif left >= 0:
		reward += clampf((_left - left) / PilotMap.COST_PER_METRE, -1.5, 1.5) * PER_METRE
	if left >= 0:
		_left = left
	if _left < _best_left - PilotMap.COST_PER_METRE * 0.5:
		_best_left = _left
		_best_time = _clock
	var par: float = MainMenu.LEVELS[_level].par
	if _world.has_won:
		reward += WON
		if _start != Start.PART_WAY:
			reward += QUICK * clampf(1.5 - _world.time / par, 0.0, 1.0)
	elif _world.is_game_over:
		reward += CAUGHT
	var is_over := _world.has_won or _world.is_game_over
	var is_given_up := not is_over and (_clock > par * PARS or _clock - _best_time > PATIENCE)
	if is_given_up:
		reward += GAVE_UP
	var header := _header(reward, is_over, is_given_up)
	if is_over or is_given_up:
		_last = _senses.look().duplicate()
		_leave(header)
		return
	_turn(header)


func _header(reward: float, is_over: bool, is_given_up: bool) -> PackedFloat32Array:
	var done := 1.0 if _world.has_won else 1.0 - _left / maxf(_first_left, 1.0)
	return PackedFloat32Array([reward, is_over, is_given_up, _level, _start, _world.has_won, _world.is_game_over,
			_world.time, done, _clock])


func _turn(header: PackedFloat32Array) -> void:
	var message := header.duplicate()
	message.append_array(_last)
	message.append_array(_senses.look())
	if _is_telling:
		message.append_array(_tell())
	_ending = PackedFloat32Array()
	_ending.resize(HEADER)
	if _socket.put_data(message.to_byte_array()) != OK or not _hear():
		quit()


func _tell() -> PackedFloat32Array:
	var here := _world.player.global_position
	var told := PackedFloat32Array([here.x, here.y, here.z, _senses.get_objective()])
	for guard in _senses._guards:
		var stops: int = guard.patrol_path.get_child_count() if guard.patrol_path else 1
		told.append_array([1.0, guard.global_position.x, guard.global_position.z, guard.patrol_path_index % stops,
				guard.get_alertness(), Disguise.fools(_world.player.disguise, guard.outfit), guard.global_rotation.y])
	told.resize(4 + 7 * MOST_GUARDS)
	for mover: MovingPlatform in _senses._platforms + _senses._walls:
		told.append(fposmod(mover._time, mover.get_trip_time()))
	told.resize(4 + 7 * MOST_GUARDS + MOST_MOVERS)
	for camera in _senses._cameras:
		told.append_array([camera.is_on(), fposmod(camera._time, camera.sweep_time * 2.0)])
	told.resize(TOLD)
	return told


func _leave(header: PackedFloat32Array) -> void:
	_ending = header
	PilotHands.let_go()
	_world.free()
	_world = null
	_senses = null


## Waits for the trainer's answer, and does what it says.
func _hear() -> bool:
	var answer := _socket.get_data(16)
	if answer[0] != OK:
		return false
	var numbers: PackedInt32Array = answer[1].to_int32_array()
	_next_level = numbers[1]
	_next_start = numbers[2] as Start
	if numbers[0] == -2:
		return false
	if numbers[0] == -1:
		if _world:
			_leave(_header(0.0, false, true))
		return true
	PilotHands.walk(numbers[0])
	return true

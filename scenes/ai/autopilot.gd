class_name Autopilot
extends Node
## Plays the level for the player while the Autopilot cheat (Cheats.AUTOPILOT) is on, with the
## network trained by training/train.py. It works the walk keys, so everything else goes on as
## usual, and the run counts as cheated. It's in base_world, and does nothing until it's
## switched on.
##
## When a run ends it waits a moment, then has another go, or carries on to the next level if
## that's open.

## Seconds it leaves the end screen up.
const REST := 2.5

## The network to use. Tests give it their own.
var brain: PilotBrain
var is_driving := false

var _world: World
var _senses: PilotSenses
var _ticks := 0
var _has_tried := false
var _rested := 0.0


func _ready() -> void:
	# The end screens pause the game, and it has to get past them.
	process_mode = PROCESS_MODE_ALWAYS
	_world = get_parent() as World


func _exit_tree() -> void:
	_stop()


func _process(delta: float) -> void:
	if not Cheats.is_on(Cheats.AUTOPILOT) or _world == null or not is_driving:
		return
	var screen := _world.win_screen if _world.has_won else _world.game_over_screen
	if not (_world.has_won or _world.is_game_over) or screen == null or not screen.visible:
		_rested = 0.0
		return
	_rested += delta
	if _rested >= REST:
		_rested = -INF
		screen.restart()


func _physics_process(_delta: float) -> void:
	if not Cheats.is_on(Cheats.AUTOPILOT):
		if is_driving:
			_stop()
		_has_tried = false
		return
	if get_tree().paused or _world == null:
		return
	if _world.has_won or _world.is_game_over:
		PilotHands.let_go()
		return
	if not is_driving and not _start():
		return
	if _ticks % PilotSenses.TICKS == 0:
		PilotHands.walk(brain.choose(_senses.look()))
	_ticks += 1


## Works out the level from where the player is now. False if it can't play it.
func _start() -> bool:
	if _has_tried or Engine.get_physics_frames() < 3 or _world.player == null:
		return false
	# Give the physics server time to take the level in.
	_ticks += 1
	if _ticks < 4:
		return false
	_ticks = 0
	_has_tried = true
	if brain == null:
		brain = PilotBrain.new()
	if not brain.is_loaded:
		push_warning("The autopilot hasn't been trained: there's no %s (see training/README.md)." % PilotBrain.FILE)
		return false
	var map := PilotMap.new()
	if not map.build(_world):
		push_warning("The autopilot can't find a way to finish this level from here.")
		return false
	_senses = PilotSenses.new(_world, map)
	is_driving = true
	return true


func _stop() -> void:
	if is_driving:
		PilotHands.let_go()
	is_driving = false
	_senses = null
	_ticks = 0

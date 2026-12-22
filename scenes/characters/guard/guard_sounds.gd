class_name GuardSounds
extends Node
## A guard's footsteps and what he has to say: "hey!" when he sees the player, "hm?" when he
## loses him, "hmph" when he gives up. The waiter is light and haughty, the cook heavy and
## gruff, so the player can tell who's round the corner. The other outfits have voices of their own too.

const VOICES := {
	GuardModel.Outfit.WAITER: "waiter", GuardModel.Outfit.COOK: "cook",
	GuardModel.Outfit.SECURITY: "security", GuardModel.Outfit.BOSS: "boss",
	GuardModel.Outfit.FOREMAN: "foreman", GuardModel.Outfit.BUILDER: "builder",
	GuardModel.Outfit.WATCHMAN: "watchman", GuardModel.Outfit.CURATOR: "curator",
	GuardModel.Outfit.DOCTOR: "doctor", GuardModel.Outfit.NURSE: "nurse",
	GuardModel.Outfit.PORTER: "porter",
}
## Each outfit's footsteps: louder or quieter in dB, and higher or lower.
const STEPS := {
	GuardModel.Outfit.WAITER: {gain = 0.0, pitch = 1.08},
	GuardModel.Outfit.COOK: {gain = 2.5, pitch = 0.78},
	GuardModel.Outfit.SECURITY: {gain = 1.5, pitch = 0.92},
	GuardModel.Outfit.BOSS: {gain = 0.5, pitch = 1.0},
	GuardModel.Outfit.FOREMAN: {gain = 1.0, pitch = 0.95},
	GuardModel.Outfit.BUILDER: {gain = 3.0, pitch = 0.72},
	GuardModel.Outfit.WATCHMAN: {gain = 0.5, pitch = 0.85},
	GuardModel.Outfit.CURATOR: {gain = -1.0, pitch = 1.12},
	GuardModel.Outfit.DOCTOR: {gain = 0.5, pitch = 1.02},
	GuardModel.Outfit.NURSE: {gain = -1.0, pitch = 1.15},
	GuardModel.Outfit.PORTER: {gain = 2.0, pitch = 0.8},
}
## How much harder he runs than he walks, in dB.
const RUNNING := 4.0
const MOUTH_HEIGHT := 1.5
## He doesn't say the same thing again within this many seconds, however often a table gets
## in the way of his view.
const REPEAT_TIME := 3.0

var _state := GuardModel.State.PATROL
var _time := 0.0
var _said := {}

@onready var _guard: CharacterBody3D = get_parent()


func _ready() -> void:
	_guard.get_node("Model").stepped.connect(_on_stepped)
	# Not left to _physics_process: the game over screen pauses the game at once.
	_guard.caught_player.connect(_on_caught_player)
	_guard.greeted.connect(_on_greeted)


func _physics_process(delta: float) -> void:
	_time += delta
	var state: GuardModel.State = _guard.get_alertness()
	if state == _state:
		return
	var before := _state
	_state = state
	match state:
		GuardModel.State.CHASE:
			_say("hey")
		GuardModel.State.SEARCH:
			_say("huh")
		GuardModel.State.PATROL when before == GuardModel.State.SEARCH:
			_say("hmph")


func _say(words: String, through_pause := false) -> void:
	if _time < _said.get(words, -INF) + REPEAT_TIME:
		return
	_said[words] = _time
	Sounds.play_at(StringName("%s_%s" % [VOICES[_guard.outfit], words]), _guard, MOUTH_HEIGHT, 0.0, 1.0, through_pause)


func _on_caught_player(_body: Node3D) -> void:
	_say("caught", true)


## He's seen the player in a uniform like his own.
func _on_greeted() -> void:
	_guard.get_node("Model").nod()
	_say("hello")


func _on_stepped(_left: bool) -> void:
	var step: Dictionary = STEPS[_guard.outfit]
	var running := RUNNING if _state == GuardModel.State.CHASE else 0.0
	Sounds.play_at(LevelSound.step_under(_guard), _guard, 0.05, step.gain + running, step.pitch)

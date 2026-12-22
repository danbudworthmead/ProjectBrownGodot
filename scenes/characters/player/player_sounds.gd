class_name PlayerSounds
extends Node3D
## The player's footsteps, his ears, and the rattle when he tries a locked door. His ears are
## the game's listener, rather than the camera, so near and far, left and right are from where
## he stands. While he looks in at a window they're in the room behind it.

## His own footsteps are quieter than the guards', which are the ones he needs to hear.
const SOFTLY := -4.0
## His second foot lands softer than his first. He takes seven steps a second, and evenly
## loud they sound like a machine.
const LIGHT_FOOT := -6.0
## How far inside a window he listens from, in metres. Well clear of the wall.
const LISTEN_INSIDE := 1.2

## The invisible walls that fill locked doorways are in this group (see door.gd).
const LOCK_BLOCKERS := &"lock_blockers"

var _ears: AudioListener3D
var _peeking := false

@onready var _player: CharacterBody3D = get_parent()


func _ready() -> void:
	_ears = AudioListener3D.new()
	_ears.add_to_group(Sounds.EARS)
	_ears.position.y = Sounds.EAR_HEIGHT
	add_child(_ears)
	_ears.make_current()
	_player.get_node("PlayerModel").stepped.connect(_on_stepped)


func _physics_process(_delta: float) -> void:
	_move_ears()
	for i in _player.get_slide_collision_count():
		var hit := _player.get_slide_collision(i).get_collider() as Node
		if hit and hit.is_in_group(LOCK_BLOCKERS):
			hit.get_parent().rattle()


func _move_ears() -> void:
	var rig: FollowCamera = get_tree().get_first_node_in_group(FollowCamera.GROUP)
	var window := rig.get_window_peeked() if rig else null
	if window:
		_ears.global_position = window.to_global(Vector3(0, Sounds.EAR_HEIGHT, -LISTEN_INSIDE))
	else:
		_ears.position = Vector3(0, Sounds.EAR_HEIGHT, 0)
	if _peeking != (window != null):
		_peeking = window != null
		Sounds.play(&"peek_in" if _peeking else &"peek_out")


func _on_stepped(left: bool) -> void:
	Sounds.play_at(LevelSound.step_under(_player), _player, 0.05, SOFTLY + (0.0 if left else LIGHT_FOOT))

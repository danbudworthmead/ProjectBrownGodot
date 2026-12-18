class_name EndScreen extends CanvasLayer
## A full-screen message that ends a run: game_over_screen.tscn when a guard catches
## the player, and win_screen.tscn (which inherits it) when the player escapes.
## Pauses the game, and restarts the level when the player presses ui_accept
## (Enter or Space).


## Seconds the screen takes to fade in.
@export var fade_time: float = 0.4
## Pause the scene tree while the screen is up. Tests turn this off, because GUT
## stops too when the tree is paused.
@export var pause_game: bool = true


@onready var root: Control = $Root


func _ready() -> void:
	hide()


func open() -> void:
	show()
	if pause_game:
		get_tree().paused = true
	root.modulate.a = 0.0
	# The screen keeps processing while paused, and so does a tween bound to it.
	create_tween().tween_property(root, "modulate:a", 1.0, fade_time)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		restart()


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

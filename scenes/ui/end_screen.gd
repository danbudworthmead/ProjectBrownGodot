class_name EndScreen extends CanvasLayer
## A full-screen message that ends a run: game_over_screen.tscn when a guard catches
## the player, and win_screen.tscn (which inherits it) when the player escapes.
## Pauses the game, and restarts the level when the player presses ui_accept
## (Enter or Space), or moves on to `next_scene` if one is set. ui_cancel (Esc)
## goes back to the main menu.


## Seconds the screen takes to fade in.
@export var fade_time: float = 0.4
## Pause the scene tree while the screen is up. Tests turn this off, because GUT
## stops too when the tree is paused.
@export var pause_game: bool = true
## Hint shown in place of the scene's own when there's a next_scene to move on to.
@export var next_scene_hint := "Press Enter for the next level"


## Scene file that ui_accept loads instead of reloading the current one. World sets
## this on the win screen from its next_level.
var next_scene := ""


@onready var root: Control = $Root


func _ready() -> void:
	hide()


func open() -> void:
	if not next_scene.is_empty():
		$Root/Text/Hint.text = next_scene_hint
	show()
	if pause_game:
		get_tree().paused = true
	root.modulate.a = 0.0
	# The screen keeps processing while paused, and so does a tween bound to it.
	create_tween().tween_property(root, "modulate:a", 1.0, fade_time)


## The stars a run earned. Only the win screen has them.
func show_stars(count: int) -> void:
	$Root/Text/Stars.award(count)


## Says what it takes to open the next level, when it's still locked.
func show_locked(next: int) -> void:
	var missing := Progress.missing(next)
	$Root/Text/Locked.text = "%d more %s to open %s" % [missing, "star" if missing == 1 else "stars", MainMenu.LEVELS[next].name]
	$Root/Text/Locked.show()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_select")
		restart()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_back")
		go_to_main_menu()


func restart() -> void:
	get_tree().paused = false
	if next_scene.is_empty():
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(next_scene)


func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MainMenu.SCENE)

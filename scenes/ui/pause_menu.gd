class_name PauseMenu extends CanvasLayer
## Opens over a level on ui_cancel (Esc) and pauses it: resume, restart the level,
## or go back to the main menu.


## Pause the scene tree while the menu is up. Tests turn this off, because GUT
## stops too when the tree is paused.
@export var pause_game: bool = true


@onready var list: MenuList = %List


func _ready() -> void:
	hide()
	list.add_button("Resume", close)
	list.add_button("Restart level", restart)
	list.add_button("Main menu", go_to_main_menu)


func open() -> void:
	show()
	if pause_game:
		get_tree().paused = true
	list.open()


func close() -> void:
	hide()
	get_tree().paused = false


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MainMenu.SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		get_viewport().set_input_as_handled()
		close()
	elif not get_tree().paused:  # Already paused means an end screen is up.
		get_viewport().set_input_as_handled()
		open()

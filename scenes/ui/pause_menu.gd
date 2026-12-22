class_name PauseMenu extends CanvasLayer
## Opens over a level on ui_cancel (Esc) and pauses it: resume, restart the level,
## change the volume, or go back to the main menu.


## Pause the scene tree while the menu is up. Tests turn this off, because GUT
## stops too when the tree is paused.
@export var pause_game: bool = true


@onready var list: MenuList = %List
@onready var sound_list: SoundMenu = %SoundList


func _ready() -> void:
	hide()
	list.add_button("Resume", close, &"ui_back")
	list.add_button("Restart level", restart)
	list.add_button("Sound", show_sound)
	list.add_button("Main menu", go_to_main_menu)
	sound_list.closed.connect(show_main)


func _exit_tree() -> void:
	Soundtrack.set_muffled(&"pause", false)


func open() -> void:
	show()
	if pause_game:
		get_tree().paused = true
	Soundtrack.set_muffled(&"pause", true)
	show_main()


func close() -> void:
	hide()
	Soundtrack.set_muffled(&"pause", false)
	get_tree().paused = false


func show_main() -> void:
	sound_list.hide()
	list.open()


func show_sound() -> void:
	list.hide()
	sound_list.open()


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
		Sounds.play(&"ui_back")
		if sound_list.visible:
			show_main()
		else:
			close()
	elif not get_tree().paused:  # Already paused means an end screen is up.
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_select")
		open()

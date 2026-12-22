class_name MainMenu extends Control
## The title screen, and the game's main scene: play from the first level, pick a
## level, or quit.


const SCENE := "res://scenes/ui/main_menu.tscn"

## The campaign, in order. Play starts the first one.
const LEVELS: Array[Dictionary] = [
	{"name": "Diner", "scene": "res://scenes/worlds/levels/1_diner_world.tscn"},
	{"name": "Truck Stop", "scene": "res://scenes/worlds/levels/2_truck_stop_world.tscn"},
	{"name": "Night Shift", "scene": "res://scenes/worlds/levels/3_night_shift_world.tscn"},
	{"name": "Banquet Hall", "scene": "res://scenes/worlds/levels/4_banquet_hall_world.tscn"},
	{"name": "Grand Hotel", "scene": "res://scenes/worlds/levels/5_grand_hotel_world.tscn"},
]


@onready var main_list: MenuList = %MainList
@onready var level_list: MenuList = %LevelList
@onready var sound_list: SoundMenu = %SoundList


func _ready() -> void:
	Soundtrack.play(&"menu")
	main_list.add_button("Play", play_level.bind(LEVELS[0].scene))
	main_list.add_button("Levels", show_levels)
	main_list.add_button("Sound", show_sound)
	main_list.add_button("Quit", get_tree().quit)
	for i in LEVELS.size():
		level_list.add_button("%d. %s" % [i + 1, LEVELS[i].name], play_level.bind(LEVELS[i].scene))
	level_list.add_button("Back", show_main, &"ui_back")
	sound_list.closed.connect(show_main)
	show_main()


func show_main() -> void:
	level_list.hide()
	sound_list.hide()
	main_list.open()


func show_levels() -> void:
	main_list.hide()
	level_list.open()


func show_sound() -> void:
	main_list.hide()
	sound_list.open()


func play_level(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	if not main_list.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_back")
		show_main()

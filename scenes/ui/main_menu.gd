class_name MainMenu extends Control
## The title screen, and the game's main scene: play from the first level, pick a
## level, or quit.


const SCENE := "res://scenes/ui/main_menu.tscn"

const RESTAURANTS := "Restaurants"
const OFFICES := "Offices"
const SITES := "Construction Sites"
## The level list has a button for each of these, which opens the levels in that set.
const SETS: Array[String] = [RESTAURANTS, OFFICES, SITES]

## The campaign, in order. Play starts the first one.
const LEVELS: Array[Dictionary] = [
	{"name": "Diner", "set": RESTAURANTS, "scene": "res://scenes/worlds/levels/1_diner_world.tscn"},
	{"name": "Truck Stop", "set": RESTAURANTS, "scene": "res://scenes/worlds/levels/2_truck_stop_world.tscn"},
	{"name": "Night Shift", "set": RESTAURANTS, "scene": "res://scenes/worlds/levels/3_night_shift_world.tscn"},
	{"name": "Banquet Hall", "set": RESTAURANTS, "scene": "res://scenes/worlds/levels/4_banquet_hall_world.tscn"},
	{"name": "Grand Hotel", "set": RESTAURANTS, "scene": "res://scenes/worlds/levels/5_grand_hotel_world.tscn"},
	{"name": "Startup Office", "set": OFFICES, "scene": "res://scenes/worlds/levels/6_startup_office_world.tscn"},
	{"name": "Call Centre", "set": OFFICES, "scene": "res://scenes/worlds/levels/7_call_centre_world.tscn"},
	{"name": "Law Firm", "set": OFFICES, "scene": "res://scenes/worlds/levels/8_law_firm_world.tscn"},
	{"name": "Headquarters", "set": OFFICES, "scene": "res://scenes/worlds/levels/9_headquarters_world.tscn"},
	{"name": "Executive Tower", "set": OFFICES, "scene": "res://scenes/worlds/levels/10_executive_tower_world.tscn"},
	{"name": "Building Plot", "set": SITES, "scene": "res://scenes/worlds/levels/11_building_plot_world.tscn"},
	{"name": "Roadworks", "set": SITES, "scene": "res://scenes/worlds/levels/12_roadworks_world.tscn"},
	{"name": "Scaffold Yard", "set": SITES, "scene": "res://scenes/worlds/levels/13_scaffold_yard_world.tscn"},
	{"name": "Crane Yard", "set": SITES, "scene": "res://scenes/worlds/levels/14_crane_yard_world.tscn"},
	{"name": "High Rise", "set": SITES, "scene": "res://scenes/worlds/levels/15_high_rise_world.tscn"},
]


@onready var main_list: MenuList = %MainList
@onready var level_list: MenuList = %LevelList
@onready var set_list: MenuList = %SetList
@onready var sound_list: SoundMenu = %SoundList


func _ready() -> void:
	Soundtrack.play(&"menu")
	main_list.add_button("Play", play_level.bind(LEVELS[0].scene))
	main_list.add_button("Levels", show_levels.bind(0))
	main_list.add_button("Sound", show_sound)
	main_list.add_button("Quit", get_tree().quit)
	for set_name in SETS:
		level_list.add_button(set_name, show_set.bind(set_name))
	level_list.add_button("Back", show_main, &"ui_back")
	sound_list.closed.connect(show_main)
	show_main()


func show_main() -> void:
	level_list.hide()
	set_list.hide()
	sound_list.hide()
	main_list.open()


## The sets, with the one he has just been looking at focused.
func show_levels(focused := 0) -> void:
	main_list.hide()
	set_list.hide()
	level_list.open(focused)


func show_set(set_name: String) -> void:
	for button in set_list.get_children():
		set_list.remove_child(button)
		button.queue_free()
	for i in LEVELS.size():
		if LEVELS[i].set == set_name:
			set_list.add_button("%d. %s" % [i + 1, LEVELS[i].name], play_level.bind(LEVELS[i].scene))
	set_list.add_button("Back", show_levels.bind(SETS.find(set_name)), &"ui_back")
	level_list.hide()
	set_list.open()


func show_sound() -> void:
	main_list.hide()
	sound_list.open()


func play_level(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	if not main_list.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if set_list.visible:
			# One step back, to the sets.
			set_list.get_child(-1).pressed.emit()
		else:
			Sounds.play(&"ui_back")
			show_main()

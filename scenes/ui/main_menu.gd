class_name MainMenu extends Control
## The title screen, and the game's main scene: play from the first level, pick a
## level, or quit.
##
## It all happens in a Town. The menu's buttons are really here, for the keyboard and mouse,
## but can't be seen: they lie exactly over the car park's bays, where the town paints what
## they say.


const SCENE := "res://scenes/ui/main_menu.tscn"

const RESTAURANTS := "Restaurants"
const OFFICES := "Offices"
const SITES := "Construction Sites"
## The town has a street for each of these.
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


## How many of the buttons' pixels lie on a metre of the car park.
const PIXELS_PER_METRE := 20.0
## Seconds he has to get in through a level's door before it starts.
const LEAVE_TIME := 0.55

var town := Town.new()

var _painted := []
var _leaving := false

@onready var bays: CanvasLayer = $Bays
@onready var main_list: MenuList = %MainList
@onready var sound_list: SoundMenu = %SoundList
@onready var level_select: LevelSelect = %LevelSelect
@onready var fade: ColorRect = %Fade


func _ready() -> void:
	Soundtrack.play(&"menu")
	add_child(town)
	level_select.town = town
	main_list.add_button("Play", play_level.bind(LEVELS[0].scene))
	main_list.add_button("Levels", show_levels)
	main_list.add_button("Sound", show_sound)
	main_list.add_button("Quit", get_tree().quit)
	for list: MenuList in [main_list, sound_list]:
		for button: Button in list.get_children():
			button.custom_minimum_size = Town.BAY * PIXELS_PER_METRE
	level_select.chosen.connect(play_level)
	level_select.closed.connect(show_main.bind(1))
	sound_list.closed.connect(show_main.bind(2))
	show_main()
	_follow_town()
	town.jump()


func show_main(focused := 0) -> void:
	level_select.hide()
	sound_list.hide()
	main_list.open(focused)


func show_levels() -> void:
	main_list.hide()
	level_select.open()


func show_sound() -> void:
	main_list.hide()
	sound_list.open()


## He runs in through the level's door, and it starts.
func play_level(scene: String) -> void:
	if _leaving:
		return
	_leaving = true
	for i in LEVELS.size():
		if LEVELS[i].scene == scene:
			LevelSelect.last_level = i
			town.show_level(i)
			town.go_in(i)
	create_tween().tween_property(fade, "modulate:a", 1.0, LEAVE_TIME * 0.6).set_delay(LEAVE_TIME * 0.4)
	await get_tree().create_timer(LEAVE_TIME).timeout
	get_tree().change_scene_to_file(scene)


func _process(_delta: float) -> void:
	_follow_town()


## Keeps the buttons over the bays as the camera moves, and the paint and him up to date with
## the buttons.
func _follow_town() -> void:
	bays.transform = town.ground_to_screen(Vector3(Town.BAYS.x, 0, Town.BAYS.y), PIXELS_PER_METRE)
	if _leaving or level_select.visible:
		_painted = []
		return
	var list: MenuList = sound_list if sound_list.visible else main_list
	var words := list.get_children().map(func(button: Button) -> String: return button.text)
	var picked := 0
	for button: Button in list.get_children():
		if button.has_focus():
			picked = button.get_index()
	if _painted != [words, picked]:
		_painted = [words, picked]
		town.paint_bays(words)
		town.show_bay(picked)
	for button in sound_list.get_children():
		if button is VolumeButton:
			button.middle = town.word_middle(button.text, "<", ">") / Town.BAY.x


func _unhandled_input(event: InputEvent) -> void:
	if not main_list.visible and not _leaving and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_back")
		show_main(1 if level_select.visible else 2)

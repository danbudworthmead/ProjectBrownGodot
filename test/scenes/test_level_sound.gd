extends GutTest
## The sound of levels 1 to 25: their songs, what their floors are made of, and what hums.

const LEVELS := {
	"1_diner_world": &"diner",
	"2_truck_stop_world": &"truck_stop",
	"3_night_shift_world": &"night_shift",
	"4_banquet_hall_world": &"banquet_hall",
	"5_grand_hotel_world": &"grand_hotel",
	"6_startup_office_world": &"office",
	"7_call_centre_world": &"office",
	"8_law_firm_world": &"head_office",
	"9_headquarters_world": &"head_office",
	"10_executive_tower_world": &"head_office",
	"11_building_plot_world": &"building_site",
	"12_roadworks_world": &"building_site",
	"13_scaffold_yard_world": &"building_site",
	"14_crane_yard_world": &"high_rise",
	"15_high_rise_world": &"high_rise",
	"16_toy_museum_world": &"museum",
	"17_art_gallery_world": &"museum",
	"18_maritime_museum_world": &"museum",
	"19_dinosaur_hall_world": &"night_museum",
	"20_national_museum_world": &"night_museum",
	"21_health_centre_world": &"clinic",
	"22_dental_practice_world": &"clinic",
	"23_childrens_ward_world": &"clinic",
	"24_accident_emergency_world": &"hospital",
	"25_general_hospital_world": &"hospital",
}
## What has to be humming in every level of a set. The restaurants are the first five.
const HUMS := [[&"fridge", &"sizzle", &"ac_unit"], [&"ac_unit"], [&"motor"], [], [&"ac_unit"]]
## Rooms that really do have bare concrete floors, which is what an unknown floor sounds like.
const CONCRETE := [&"StoreroomFloor", &"PantryFloor"]
## Only the restaurants and offices have people sitting about.
const LAST_WITH_PEOPLE := 10

var level: World
var sound: LevelSound


func _load(level_name: String) -> void:
	level = load("res://scenes/worlds/levels/%s.tscn" % level_name).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	level.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(level)
	sound = level.get_node("LevelSound")


func test_each_level_has_a_song(level_name = use_parameters(LEVELS.keys())) -> void:
	_load(level_name)
	assert_eq(level.song, LEVELS[level_name])
	for stem in Soundtrack.STEMS:
		assert_true(ResourceLoader.exists(Soundtrack.SONG % [level.song, stem]), "%s %s" % [level.song, stem])
	assert_eq(Soundtrack.instance.song, level.song)


func test_every_room_has_a_floor_that_sounds_right(level_name = use_parameters(LEVELS.keys())) -> void:
	_load(level_name)
	var rooms := 0
	for floor_here in sound._floors:
		if floor_here.inside:
			rooms += 1
			assert_true(Sounds.FLOORS.has(floor_here.name) or CONCRETE.has(floor_here.name),
					"%s: %s isn't in Sounds.FLOORS" % [level_name, floor_here.name])
	assert_gt(rooms, 2)
	assert_false(sound.is_inside(level.get_node("Player").global_position), "he starts outside")
	assert_true(sound.is_inside(Vector3(0.2, 0, -5)), "the front door leads inside")
	assert_eq(sound.floor_name(level.get_node("Goal").global_position), LevelSound.RESTROOM)


func test_every_waypoint_is_on_a_floor(level_name = use_parameters(LEVELS.keys())) -> void:
	_load(level_name)
	for guard in sound._guards:
		for point in guard.patrol_path.get_children():
			assert_true(sound.is_inside(point.global_position), "%s: %s" % [level_name, level.get_path_to(point)])


func test_the_right_things_hum(level_name = use_parameters(LEVELS.keys())) -> void:
	_load(level_name)
	var loops := {}
	for node: SoundLoop in level.find_children("*", "SoundLoop", true, false):
		loops[node.sound] = true
		assert_true(Sounds.LOOPS.has(node.sound), node.sound)
		assert_true(Sounds.LOOPS[node.sound].has("reach"), node.sound)
	for expected in HUMS[(level_name.to_int() - 1) / 5]:
		assert_true(loops.has(expected), "%s has a %s" % [level_name, expected])


func test_diners_are_counted_in_their_rooms(level_name = use_parameters(LEVELS.keys())) -> void:
	_load(level_name)
	var total := 0
	for room in sound._customers:
		total += sound._customers[room]
		assert_ne(room, &"", "every customer is on a floor")
	if level_name.to_int() <= LAST_WITH_PEOPLE:
		assert_gt(total, 2)

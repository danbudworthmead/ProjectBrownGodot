extends GutTest
## Smoke tests for every playable level: it loads, runs, and is set up correctly.

const LEVELS := [
	"res://scenes/worlds/levels/0_tutorial_world.tscn",
	"res://scenes/worlds/gardens/garden_guard_ai.tscn",
	"res://scenes/worlds/gardens/garden_doors.tscn",
	"res://scenes/worlds/gardens/garden_doors_with_guards.tscn",
	"res://scenes/worlds/gardens/garden_diner_props.tscn",
	"res://scenes/worlds/levels/1_diner_world.tscn",
	"res://scenes/worlds/gardens/garden_player_concepts.tscn",
	"res://scenes/worlds/gardens/garden_commuter_styles.tscn",
	"res://scenes/worlds/levels/2_truck_stop_world.tscn",
	"res://scenes/worlds/levels/3_night_shift_world.tscn",
	"res://scenes/worlds/levels/4_banquet_hall_world.tscn",
	"res://scenes/worlds/levels/5_grand_hotel_world.tscn",
	"res://scenes/worlds/gardens/garden_exterior_props.tscn",
	"res://scenes/worlds/gardens/garden_customers.tscn",
	"res://scenes/worlds/levels/6_startup_office_world.tscn",
	"res://scenes/worlds/levels/7_call_centre_world.tscn",
	"res://scenes/worlds/levels/8_law_firm_world.tscn",
	"res://scenes/worlds/levels/9_headquarters_world.tscn",
	"res://scenes/worlds/levels/10_executive_tower_world.tscn",
	"res://scenes/worlds/levels/11_building_plot_world.tscn",
	"res://scenes/worlds/levels/12_roadworks_world.tscn",
	"res://scenes/worlds/levels/13_scaffold_yard_world.tscn",
	"res://scenes/worlds/levels/14_crane_yard_world.tscn",
	"res://scenes/worlds/levels/15_high_rise_world.tscn",
	"res://scenes/worlds/levels/16_toy_museum_world.tscn",
	"res://scenes/worlds/levels/17_art_gallery_world.tscn",
	"res://scenes/worlds/levels/18_maritime_museum_world.tscn",
	"res://scenes/worlds/levels/19_dinosaur_hall_world.tscn",
	"res://scenes/worlds/levels/20_national_museum_world.tscn",
	"res://scenes/worlds/levels/21_health_centre_world.tscn",
	"res://scenes/worlds/levels/22_dental_practice_world.tscn",
	"res://scenes/worlds/levels/23_childrens_ward_world.tscn",
	"res://scenes/worlds/levels/24_accident_emergency_world.tscn",
	"res://scenes/worlds/levels/25_general_hospital_world.tscn",
]


## Loading a level logs "invalid UID ... using text path instead" for assets whose
## UIDs changed in the 4.8 re-import (see CLAUDE.md). They load fine by path, so
## don't let those warnings fail the test.
func _load_level(level_path: String) -> Node:
	var level: Node = load(level_path).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	# A guard catching the player, or a win, would pause the tree and stop GUT as well.
	for screen_name in ["GameOverScreen", "WinScreen"]:
		var screen = level.get_node_or_null(screen_name)
		if screen:
			screen.pause_game = false
	return level


func _guards_in(level: Node) -> Array[Node]:
	var guards: Array[Node] = []
	for node in level.find_children("*", "CharacterBody3D", true, false):
		if node.scene_file_path == "res://scenes/characters/guard/guard.tscn":
			guards.append(node)
	return guards


func test_main_scene_is_the_main_menu() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), MainMenu.SCENE)


func test_levels_load_and_run(level_path = use_parameters(LEVELS)) -> void:
	var level: Node = _load_level(level_path)
	add_child_autofree(level)
	await wait_seconds(1.0)
	assert_true(is_instance_valid(level), level_path)
	assert_not_null(level.get_node_or_null("Player"), "%s has a Player" % level_path)


func test_guarded_levels_contain_guards() -> void:
	for level_path in [LEVELS[0], LEVELS[1], LEVELS[3], LEVELS[5], LEVELS[8], LEVELS[9], LEVELS[10], LEVELS[11]] + LEVELS.slice(14):
		var level: Node = autofree(_load_level(level_path))
		assert_gt(_guards_in(level).size(), 0, "%s should have at least one guard" % level_path)


func test_every_guard_has_a_patrol_path(level_path = use_parameters(LEVELS)) -> void:
	var level: Node = autofree(_load_level(level_path))
	for guard in _guards_in(level):
		assert_not_null(guard.patrol_path, "%s: %s has no patrol_path" % [level_path, guard.name])
		if guard.patrol_path:
			assert_gt(guard.patrol_path.get_child_count(), 0,
				"%s: %s patrol path has no waypoints" % [level_path, guard.name])


func test_player_does_not_spawn_in_goal(level_path = use_parameters(LEVELS)) -> void:
	var level: Node = _load_level(level_path)
	add_child_autofree(level)
	await wait_physics_frames(3)
	assert_false(level.has_reached_goal,
		"%s: the player starts inside the Goal area, so the goal counts as reached immediately" % level_path)

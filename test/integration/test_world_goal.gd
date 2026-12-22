extends GutTest
## The Goal/Start areas in base_world.tscn are wired to world.gd and detect the player.

const BaseWorld := preload("res://scenes/worlds/base_world.tscn")

var world: Node3D
var player: CharacterBody3D
var win_screen: EndScreen


func before_each() -> void:
	world = BaseWorld.instantiate()
	# base_world puts Goal, Start and the player on top of each other, so
	# spread them out; real levels place them themselves.
	world.get_node("Goal").position = Vector3(20, 0, 0)
	world.get_node("Start").position = Vector3(-20, 0, 0)
	win_screen = world.get_node("WinScreen")
	win_screen.pause_game = false  # a paused tree would stop GUT as well
	player = world.get_node("Player")
	player.position = Vector3(0, 0, 0)
	add_child_autofree(world)
	player.set_physics_process(false)  # no floor here; keep the player still
	await wait_physics_frames(3)


func _move_player_to(node_name: String) -> void:
	player.global_position = world.get_node(node_name).global_position
	await wait_physics_frames(3)


func test_starts_with_goal_not_reached() -> void:
	assert_false(world.has_reached_goal)


func test_visiting_start_alone_does_not_reach_goal() -> void:
	await _move_player_to("Start")
	assert_false(world.has_reached_goal)


func test_entering_goal_area_reaches_goal() -> void:
	await _move_player_to("Goal")
	assert_true(world.has_reached_goal)


func test_goal_then_start_completes_the_run() -> void:
	await _move_player_to("Goal")
	await _move_player_to("Start")
	assert_true(world.has_reached_goal)


func test_win_screen_starts_hidden() -> void:
	assert_false(win_screen.visible)


func test_goal_then_start_shows_win_screen() -> void:
	await _move_player_to("Goal")
	await _move_player_to("Start")
	assert_true(world.has_won)
	assert_true(win_screen.visible, "win screen should be showing")
	assert_false(world.get_node("GameOverScreen").visible)


func test_start_alone_does_not_show_win_screen() -> void:
	await _move_player_to("Start")
	assert_false(win_screen.visible)


func test_the_clock_starts_when_he_does_and_stops_when_he_wins() -> void:
	await wait_physics_frames(10)
	assert_eq(world.time, 0.0, "he hasn't moved yet")
	player.velocity = Vector3(5, 0, 0)
	await wait_physics_frames(10)
	assert_gt(world.time, 0.05)
	await _move_player_to("Goal")
	await _move_player_to("Start")
	var time: float = world.time
	await wait_physics_frames(10)
	assert_eq(world.time, time)


func test_a_level_outside_the_campaign_has_no_stars() -> void:
	assert_eq(world.level, -1)
	assert_false(world.get_node("StarClock").visible)
	await _move_player_to("Goal")
	await _move_player_to("Start")
	assert_false(win_screen.get_node("Root/Text/Stars").visible)

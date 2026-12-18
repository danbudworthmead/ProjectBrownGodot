extends GutTest
## world.gd win-condition state.

const WorldScript := preload("res://scenes/worlds/world.gd")

var world: Node3D
var body: Node3D


func before_each() -> void:
	world = add_child_autofree(WorldScript.new())
	body = add_child_autofree(Node3D.new())


func test_goal_not_reached_at_start() -> void:
	assert_false(world.has_reached_goal)


func test_entering_start_first_does_not_count_as_goal() -> void:
	world._on_start_body_entered(body)
	assert_false(world.has_reached_goal)


func test_entering_goal_marks_goal_reached() -> void:
	world._on_goal_body_entered(body)
	assert_true(world.has_reached_goal)


func test_returning_to_start_keeps_goal_reached() -> void:
	world._on_goal_body_entered(body)
	world._on_start_body_entered(body)
	assert_true(world.has_reached_goal)


func test_not_game_over_at_start() -> void:
	assert_false(world.is_game_over)


func test_guard_catching_player_ends_the_game() -> void:
	watch_signals(world)
	world._on_guard_caught_player(body)
	assert_true(world.is_game_over)
	assert_signal_emitted(world, "game_over")


func test_game_over_happens_once() -> void:
	watch_signals(world)
	world._on_guard_caught_player(body)
	world._on_guard_caught_player(body)
	assert_signal_emit_count(world, "game_over", 1)


func test_cannot_be_caught_after_winning() -> void:
	watch_signals(world)
	world._on_goal_body_entered(body)
	world._on_start_body_entered(body)
	world._on_guard_caught_player(body)
	assert_true(world.has_won)
	assert_false(world.is_game_over)
	assert_signal_not_emitted(world, "game_over")


func test_goal_then_start_wins() -> void:
	watch_signals(world)
	world._on_goal_body_entered(body)
	world._on_start_body_entered(body)
	assert_true(world.has_won)
	assert_signal_emitted(world, "won")


func test_start_without_goal_does_not_win() -> void:
	watch_signals(world)
	world._on_start_body_entered(body)
	assert_false(world.has_won)
	assert_signal_not_emitted(world, "won")


func test_winning_happens_once() -> void:
	watch_signals(world)
	world._on_goal_body_entered(body)
	world._on_start_body_entered(body)
	world._on_start_body_entered(body)
	assert_signal_emit_count(world, "won", 1)


func test_cannot_win_after_being_caught() -> void:
	watch_signals(world)
	world._on_goal_body_entered(body)
	world._on_guard_caught_player(body)
	world._on_start_body_entered(body)
	assert_false(world.has_won)
	assert_signal_not_emitted(world, "won")

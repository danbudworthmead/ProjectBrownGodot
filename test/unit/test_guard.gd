extends GutTest
## guard.gd methods, with the behaviour tree removed and physics processing
## off so each test drives the guard directly.

const GuardScene := preload("res://scenes/characters/guard/guard.tscn")

var guard: CharacterBody3D


func before_each() -> void:
	guard = GuardScene.instantiate()
	guard.get_node("BeehaveTree").free()
	add_child_autofree(guard)
	guard.set_physics_process(false)


func test_set_target_position_keeps_target_at_guard_height() -> void:
	guard.global_position = Vector3(0, 2, 0)
	guard.set_target_position(Vector3(3, 7, 4))
	assert_eq(guard.agent.target_position, Vector3(3, 2, 4))


func test_set_target_position_returns_straight_line_distance() -> void:
	var distance: float = guard.set_target_position(Vector3(3, 7, 4))
	assert_almost_eq(distance, 5.0, 0.001)


func test_chase_player_targets_player_and_returns_their_position() -> void:
	var player := Node3D.new()
	add_child_autofree(player)
	player.global_position = Vector3(2, 1, -3)
	guard.player = player

	assert_eq(guard.chase_player(), Vector3(2, 1, -3))
	assert_eq(guard.agent.target_position, Vector3(2, 0, -3))


func test_follow_path_targets_current_waypoint() -> void:
	guard.patrol_path = add_child_autofree(TestWorldBuilder.make_patrol_path(
		[Vector3(10, 0, 0), Vector3(0, 0, 10)]))
	guard.follow_path()
	assert_eq(guard.agent.target_position, Vector3(10, 0, 0))
	assert_eq(guard.patrol_path_index, 0)


func test_follow_path_advances_when_within_one_metre() -> void:
	guard.patrol_path = add_child_autofree(TestWorldBuilder.make_patrol_path(
		[Vector3(10, 0, 0), Vector3(0, 0, 10)]))
	guard.global_position = Vector3(9.5, 0, 0)
	guard.follow_path()
	assert_eq(guard.patrol_path_index, 1)


func test_follow_path_wraps_back_to_first_waypoint() -> void:
	guard.patrol_path = add_child_autofree(TestWorldBuilder.make_patrol_path(
		[Vector3(10, 0, 0), Vector3(0, 0, 10)]))
	guard.patrol_path_index = 2
	guard.follow_path()
	assert_eq(guard.agent.target_position, Vector3(10, 0, 0))


func test_vision_area_enter_and_exit_track_player() -> void:
	var player: Node3D = add_child_autofree(Node3D.new())
	guard._on_vision_area_body_entered(player)
	assert_true(guard.player_in_area)
	assert_eq(guard.player, player)

	guard._on_vision_area_body_exited(player)
	assert_false(guard.player_in_area)
	assert_null(guard.player)


func test_cannot_see_player_who_is_outside_vision_area() -> void:
	guard.can_see_player = true
	guard.update_can_see_player()
	assert_false(guard.can_see_player)


func _put_visible_player_at(position: Vector3) -> Node3D:
	var player: Node3D = add_child_autofree(Node3D.new())
	player.global_position = position
	guard.player = player
	guard.player_in_area = true
	guard.can_see_player = true
	return player


func test_catches_visible_player_within_catch_distance() -> void:
	watch_signals(guard)
	var player := _put_visible_player_at(Vector3(0.8, 0, 0))
	guard.check_caught_player()
	assert_true(guard.has_caught_player)
	assert_signal_emitted_with_parameters(guard, "caught_player", [player])


func test_catch_distance_ignores_height() -> void:
	_put_visible_player_at(Vector3(0.8, 3, 0))
	guard.check_caught_player()
	assert_true(guard.has_caught_player)


func test_does_not_catch_player_beyond_catch_distance() -> void:
	watch_signals(guard)
	_put_visible_player_at(Vector3(1.5, 0, 0))
	guard.check_caught_player()
	assert_false(guard.has_caught_player)
	assert_signal_not_emitted(guard, "caught_player")


func test_does_not_catch_player_it_cannot_see() -> void:
	watch_signals(guard)
	_put_visible_player_at(Vector3(0.5, 0, 0))
	guard.can_see_player = false
	guard.check_caught_player()
	assert_signal_not_emitted(guard, "caught_player")


func test_catches_player_only_once() -> void:
	watch_signals(guard)
	_put_visible_player_at(Vector3(0.5, 0, 0))
	guard.check_caught_player()
	guard.check_caught_player()
	assert_signal_emit_count(guard, "caught_player", 1)


func test_guard_is_in_guards_group() -> void:
	assert_true(guard.is_in_group(World.GUARD_GROUP))

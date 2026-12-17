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

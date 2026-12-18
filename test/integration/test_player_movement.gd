extends GutTest
## Player movement from Input Map actions, on a real floor.

const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const SPEED := 5.0

var player: CharacterBody3D


func before_each() -> void:
	add_child_autofree(TestWorldBuilder.make_floor())
	player = PlayerScene.instantiate()
	player.SPEED = SPEED
	add_child_autofree(player)
	await wait_physics_frames(2)


func after_each() -> void:
	for action in ["walk_up", "walk_down", "walk_left", "walk_right"]:
		Input.action_release(action)


func test_stands_still_without_input() -> void:
	await wait_physics_frames(10)
	assert_almost_eq(Vector2(player.velocity.x, player.velocity.z), Vector2.ZERO, Vector2.ONE * 0.001)


func test_walk_up_moves_north_at_speed() -> void:
	Input.action_press("walk_up")
	await wait_physics_frames(10)
	assert_almost_eq(player.velocity.z, -SPEED, 0.001)
	assert_lt(player.global_position.z, -0.5)


func test_each_direction_moves_the_right_way() -> void:
	var expected := {
		"walk_up": Vector3(0, 0, -1),
		"walk_down": Vector3(0, 0, 1),
		"walk_left": Vector3(-1, 0, 0),
		"walk_right": Vector3(1, 0, 0),
	}
	for action in expected:
		Input.action_press(action)
		await wait_physics_frames(3)
		var flat := Vector3(player.velocity.x, 0, player.velocity.z)
		assert_almost_eq(flat, expected[action] * SPEED, Vector3.ONE * 0.001, action)
		Input.action_release(action)


func test_diagonal_movement_is_not_faster() -> void:
	Input.action_press("walk_up")
	Input.action_press("walk_right")
	await wait_physics_frames(5)
	var flat := Vector2(player.velocity.x, player.velocity.z)
	assert_almost_eq(flat.length(), SPEED, 0.001)


func test_stops_immediately_on_release() -> void:
	Input.action_press("walk_up")
	await wait_physics_frames(5)
	Input.action_release("walk_up")
	await wait_physics_frames(2)
	assert_almost_eq(player.velocity.z, 0.0, 0.001)


func test_model_turns_to_face_where_the_player_walks() -> void:
	var model: Node3D = player.get_node("PlayerModel")
	Input.action_press("walk_right")
	await wait_physics_frames(30)
	assert_almost_eq(-model.global_basis.z, Vector3.RIGHT, Vector3.ONE * 0.02)
	assert_gt(model.walk_blend, 0.9, "walking pose")
	Input.action_release("walk_right")
	await wait_physics_frames(30)
	assert_almost_eq(-model.global_basis.z, Vector3.RIGHT, Vector3.ONE * 0.02, "still facing right")
	assert_eq(model.walk_blend, 0.0, "standing pose")


func test_stays_on_floor() -> void:
	await wait_physics_frames(30)
	assert_true(player.is_on_floor())


func test_pushes_rigid_bodies_out_of_the_way() -> void:
	var crate := RigidBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	crate.add_child(shape)
	crate.position = Vector3(0, 0.5, -1.5)
	add_child_autofree(crate)
	await wait_physics_frames(5)

	Input.action_press("walk_up")
	await wait_seconds(1.0)
	assert_lt(crate.global_position.z, -2.0, "crate should be pushed north")

extends GutTest
## The player's commuter model: its jointed parts and the procedural animation in
## player_model.gd, driven by calling animate() directly (no CharacterBody3D parent).

const ModelScene := preload("res://scenes/characters/player/player_model.tscn")
const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const DT := 1.0 / 60.0

var model: Node3D


func before_each() -> void:
	model = ModelScene.instantiate()
	add_child_autofree(model)


func _run(velocity: Vector3, frames: int) -> void:
	for i in frames:
		model.animate(velocity, DT)


func _forward() -> Vector3:
	return -model.global_basis.z


func test_model_has_jointed_parts() -> void:
	for path in ["Body", "Body/Head", "Body/ArmL", "Body/ArmR", "LegL", "LegR"]:
		assert_true(model.get_node_or_null(path) is MeshInstance3D, "%s is a mesh part" % path)


func test_joints_sit_at_hips_shoulders_and_neck() -> void:
	assert_almost_eq(model.get_node("LegL").position, Vector3(-0.08, 0.5, 0), Vector3.ONE * 0.001)
	assert_almost_eq(model.get_node("LegR").position, Vector3(0.08, 0.5, 0), Vector3.ONE * 0.001)
	assert_almost_eq(model.get_node("Body/Head").global_position.y, 1.17, 0.001)
	assert_almost_eq(model.get_node("Body/ArmR").global_position.y, 1.08, 0.001)


func test_turns_to_face_movement() -> void:
	_run(Vector3(5, 0, 0), 60)
	assert_almost_eq(_forward(), Vector3.RIGHT, Vector3.ONE * 0.01)
	_run(Vector3(0, 0, 5), 60)
	assert_almost_eq(_forward(), Vector3.BACK, Vector3.ONE * 0.01)


func test_keeps_facing_when_stopped() -> void:
	_run(Vector3(-5, 0, 0), 60)
	_run(Vector3.ZERO, 60)
	assert_almost_eq(_forward(), Vector3.LEFT, Vector3.ONE * 0.01)


func test_legs_and_arms_swing_in_opposition_while_walking() -> void:
	_run(Vector3(0, 0, -5), 7)
	var leg_l: float = model.get_node("LegL").rotation.x
	var leg_r: float = model.get_node("LegR").rotation.x
	assert_gt(absf(leg_l), 0.1, "legs are mid-stride")
	assert_almost_eq(leg_l, -leg_r, 0.0001, "legs swing opposite each other")
	assert_lt(model.get_node("Body/ArmL").rotation.x * leg_l, 0.0, "left arm swings against the left leg")


func test_walk_cycle_follows_distance_not_time() -> void:
	_run(Vector3(0, 0, -5), 30)
	var fast_phase: float = model._phase
	model._phase = 0.0
	_run(Vector3(0, 0, -2.5), 60)
	assert_almost_eq(model._phase, fast_phase, 0.001, "same distance, same point in the cycle")


func test_settles_to_a_standing_pose_when_stopped() -> void:
	_run(Vector3(0, 0, -5), 20)
	_run(Vector3.ZERO, 30)
	assert_eq(model.walk_blend, 0.0)
	assert_almost_eq(model.get_node("LegL").rotation.x, 0.0, 0.0001)
	assert_almost_eq(model.get_node("Body").rotation.x, 0.0, 0.0001)


func test_player_scene_uses_the_model_and_keeps_its_capsule() -> void:
	var player: CharacterBody3D = autofree(PlayerScene.instantiate())
	assert_not_null(player.get_node_or_null("PlayerModel"), "player has the commuter model")
	for child in player.get_children():
		assert_false(child is MeshInstance3D and child.mesh is CapsuleMesh, "the placeholder capsule mesh is gone")
	var shape: CollisionShape3D = player.get_node("CollisionShape3D")
	assert_true(shape.shape is CapsuleShape3D)
	assert_almost_eq(shape.shape.height, 1.6, 0.0001)
	assert_almost_eq(shape.shape.radius, 0.3, 0.0001)

extends GutTest
## The guards' models (guard_model.gd): both outfits' jointed rigs, the procedural animation
## driven by calling animate() directly, and how a guard picks its outfit and reports the
## alertness the model acts out.

const GuardScene := preload("res://scenes/characters/guard/guard.tscn")
const DT := 1.0 / 60.0
const PARTS := ["Body", "Body/Head", "Body/ArmL", "Body/ArmR", "LegL", "LegR", "Exclaim", "Question"]

var model: GuardModel


func _make_model(outfit: GuardModel.Outfit) -> GuardModel:
	var m := GuardModel.new()
	m.outfit = outfit
	add_child_autofree(m)
	return m


func before_each() -> void:
	model = _make_model(GuardModel.Outfit.WAITER)


func _run(velocity: Vector3, state: GuardModel.State, frames: int, look_yaw := NAN) -> void:
	for i in frames:
		var yaw := model.global_rotation.y if is_nan(look_yaw) else look_yaw
		model.animate(velocity, yaw, state, DT)


func _forward() -> Vector3:
	return -model.global_basis.z


func test_every_outfit_has_jointed_parts() -> void:
	for outfit in GuardModel.Outfit.values():
		var m := _make_model(outfit)
		for path in PARTS:
			assert_true(m.get_node_or_null("Rig/" + path) is MeshInstance3D, "%s has %s" % [outfit, path])


func test_changing_outfit_rebuilds_the_rig() -> void:
	model.outfit = GuardModel.Outfit.COOK
	assert_eq(model.style, GuardModel.STYLES[GuardModel.Outfit.COOK])
	assert_eq(model.get_children().size(), 1, "the old rig is gone")
	assert_not_null(model.get_node_or_null("Rig/Body/ArmR"))


func test_turns_to_face_movement() -> void:
	_run(Vector3(3, 0, 0), GuardModel.State.PATROL, 60)
	assert_almost_eq(_forward(), Vector3.RIGHT, Vector3.ONE * 0.01)


func test_standing_still_turns_to_where_he_looks() -> void:
	_run(Vector3.ZERO, GuardModel.State.PATROL, 60, PI / 2)  # yaw PI/2 faces -X
	assert_almost_eq(_forward(), Vector3.LEFT, Vector3.ONE * 0.01)


func test_head_turns_towards_where_he_looks_while_walking() -> void:
	# Walking towards -Z while his vision faces -X (yaw PI/2): the head turns left.
	_run(Vector3(0, 0, -3), GuardModel.State.CHASE, 60, PI / 2)
	assert_almost_eq(model.head.rotation.y, 1.2, 0.05, "head turns as far as it can")


func test_legs_swing_in_opposition_while_walking() -> void:
	_run(Vector3(0, 0, -3), GuardModel.State.PATROL, 8)
	var leg_l: float = model.leg_l.rotation.x
	assert_gt(absf(leg_l), 0.1, "legs are mid-stride")
	assert_almost_eq(leg_l, -model.leg_r.rotation.x, 0.0001)
	assert_lt(model.arm_r.rotation.x * model.leg_r.rotation.x, 0.0, "the free arm swings against its leg")


func test_settles_to_a_standing_pose() -> void:
	_run(Vector3(0, 0, -3), GuardModel.State.PATROL, 20)
	_run(Vector3.ZERO, GuardModel.State.PATROL, 40)
	assert_eq(model.walk_blend, 0.0)
	assert_almost_eq(model.leg_l.rotation.x, 0.0, 0.0001)
	assert_almost_eq(model.body.rotation.x, 0.0, 0.0001)


func test_marks_are_hidden_on_patrol() -> void:
	_run(Vector3(0, 0, -3), GuardModel.State.PATROL, 30)
	assert_false(model.exclaim.visible)
	assert_false(model.question.visible)


func test_chase_shows_exclaim_and_leans_into_a_run() -> void:
	_run(Vector3(0, 0, -3), GuardModel.State.CHASE, 30)
	assert_true(model.exclaim.visible)
	assert_false(model.question.visible)
	assert_almost_eq(model.exclaim.scale.x, GuardModel.MARK_SCALE, 0.05, "the mark has popped up to full size")
	assert_lt(model.body.rotation.x, -deg_to_rad(10.0), "leaning forward")


func test_spotting_the_player_makes_him_hop() -> void:
	_run(Vector3.ZERO, GuardModel.State.PATROL, 5)
	_run(Vector3.ZERO, GuardModel.State.CHASE, 10)
	assert_gt(model.get_node("Rig").position.y, 0.05, "mid-hop")
	_run(Vector3.ZERO, GuardModel.State.CHASE, 30)
	assert_almost_eq(model.get_node("Rig").position.y, 0.0, 0.0001, "landed")


func test_search_shows_question_and_sweeps_the_head() -> void:
	_run(Vector3.ZERO, GuardModel.State.SEARCH, 30)
	assert_true(model.question.visible)
	assert_false(model.exclaim.visible, "no ! while searching")
	var sweep_a: float = model.head.rotation.y
	_run(Vector3.ZERO, GuardModel.State.SEARCH, 30)
	assert_gt(absf(model.head.rotation.y - sweep_a), 0.2, "the head moves while he searches")


func test_marks_pop_out_when_he_calms_down() -> void:
	_run(Vector3.ZERO, GuardModel.State.SEARCH, 30)
	_run(Vector3.ZERO, GuardModel.State.PATROL, 60)
	assert_false(model.question.visible)


func test_cook_raises_his_cleaver_in_a_chase() -> void:
	model = _make_model(GuardModel.Outfit.COOK)
	_run(Vector3.ZERO, GuardModel.State.PATROL, 30)
	assert_almost_eq(model.arm_r.rotation.x, 0.0, 0.01, "cleaver hangs at his side")
	_run(Vector3.ZERO, GuardModel.State.CHASE, 60)
	assert_gt(model.arm_r.rotation.x, deg_to_rad(130.0), "cleaver held overhead")


func test_waiter_keeps_his_tray_arm_still() -> void:
	_run(Vector3(0, 0, -3), GuardModel.State.CHASE, 40)
	assert_lt(absf(model.arm_l.rotation.x), deg_to_rad(8.0))


func test_caught_lunges_with_the_free_arm() -> void:
	_run(Vector3(0, 0, -3), GuardModel.State.CHASE, 20)
	_run(Vector3(0, 0, -3), GuardModel.State.CAUGHT, 40)
	assert_gt(model.arm_r.rotation.x, deg_to_rad(75.0), "reaching forward")
	assert_lt(model.body.rotation.x, -deg_to_rad(12.0), "lunging forward")
	assert_eq(model.walk_blend, 0.0, "legs stop when he grabs")
	assert_true(model.exclaim.visible)


# -- In a guard -------------------------------------------------------------

func _make_guard() -> CharacterBody3D:
	var guard: CharacterBody3D = GuardScene.instantiate()
	guard.get_node("BeehaveTree").enabled = false
	add_child_autofree(guard)
	guard.set_physics_process(false)
	return guard


func test_guard_uses_the_model_and_keeps_its_capsule() -> void:
	var guard := _make_guard()
	assert_true(guard.get_node_or_null("Model") is GuardModel)
	for child in guard.get_children():
		assert_false(child is MeshInstance3D and not child is GuardTorch, "the placeholder capsule mesh is gone")
	var shape: CollisionShape3D = guard.get_node("CollisionShape3D")
	assert_almost_eq(shape.shape.height, 1.6, 0.0001)


func test_guard_outfit_sets_the_model() -> void:
	var guard: CharacterBody3D = GuardScene.instantiate()
	guard.outfit = GuardModel.Outfit.COOK
	add_child_autofree(guard)
	assert_eq(guard.get_node("Model").outfit, GuardModel.Outfit.COOK, "set before the guard is in the tree")
	guard.outfit = GuardModel.Outfit.WAITER
	assert_eq(guard.get_node("Model").outfit, GuardModel.Outfit.WAITER, "and after")


func test_alertness_follows_sight_memory_and_catch() -> void:
	var guard := _make_guard()
	assert_eq(guard.get_alertness(), GuardModel.State.PATROL)
	guard.get_node("BeehaveTree").blackboard.set_value("last_known_player_location", Vector3.ONE)
	assert_eq(guard.get_alertness(), GuardModel.State.SEARCH)
	guard.can_see_player = true
	assert_eq(guard.get_alertness(), GuardModel.State.CHASE)
	guard.has_caught_player = true
	assert_eq(guard.get_alertness(), GuardModel.State.CAUGHT)


func test_caught_guard_keeps_animating_while_paused() -> void:
	var guard := _make_guard()
	var guard_model: GuardModel = guard.get_node("Model")
	guard_model._physics_process(DT)
	assert_eq(guard_model.process_mode, Node.PROCESS_MODE_INHERIT)
	guard.has_caught_player = true
	guard_model._physics_process(DT)
	assert_eq(guard_model.process_mode, Node.PROCESS_MODE_ALWAYS, "plays on behind the game over screen")

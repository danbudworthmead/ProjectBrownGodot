extends GutTest
## Guard line of sight: what blocks the RayToPlayer check and what doesn't.

const GuardScene := preload("res://scenes/characters/guard/guard.tscn")

var guard: CharacterBody3D
var player: Node3D


func before_each() -> void:
	add_child_autofree(TestWorldBuilder.make_floor())
	guard = GuardScene.instantiate()
	guard.get_node("BeehaveTree").free()
	add_child_autofree(guard)
	guard.set_physics_process(false)

	player = add_child_autofree(Node3D.new())
	player.global_position = Vector3(0, 1, -6)
	guard._on_vision_area_body_entered(player)


## The ray only refreshes on physics frames, so update, step, update.
func _look() -> bool:
	for i in 3:
		guard.update_can_see_player()
		await wait_physics_frames(1)
	guard.update_can_see_player()
	return guard.can_see_player


func _add_wall_between(layer: int) -> void:
	add_child_autofree(TestWorldBuilder.make_box(Vector3(0, 1, -3), Vector3(4, 3, 0.5), layer))
	await wait_physics_frames(2)


func test_sees_player_in_open_space() -> void:
	assert_true(await _look())


func test_walls_block_sight() -> void:
	await _add_wall_between(TestWorldBuilder.LAYER_ENVIRONMENT)
	assert_false(await _look())


func test_safe_zones_block_sight() -> void:
	await _add_wall_between(TestWorldBuilder.LAYER_SAFEZONE)
	assert_false(await _look())


func test_other_guards_do_not_block_sight() -> void:
	await _add_wall_between(TestWorldBuilder.LAYER_ENEMY)
	assert_true(await _look())


func test_door_panels_block_sight() -> void:
	await _add_wall_between(TestWorldBuilder.LAYER_DOOR)
	assert_false(await _look())


func test_door_frames_do_not_block_sight() -> void:
	await _add_wall_between(TestWorldBuilder.LAYER_DOOR_FRAME)
	assert_true(await _look())


func test_loses_sight_when_player_leaves_vision_area() -> void:
	assert_true(await _look())
	guard._on_vision_area_body_exited(player)
	assert_false(await _look())


func test_vision_area_detects_real_player() -> void:
	var real_player: CharacterBody3D = preload("res://scenes/characters/player/player.tscn").instantiate()
	guard._on_vision_area_body_exited(player)
	real_player.position = Vector3(0, 0, -1.5)
	add_child_autofree(real_player)
	await wait_physics_frames(5)
	assert_true(guard.player_in_area)
	assert_eq(guard.player, real_player)

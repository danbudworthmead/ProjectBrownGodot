extends GutTest
## Locked doors (door.gd) and the KeyPickup that unlocks them.


## door_02 still references a pre-4.8 texture UID; it loads fine by path (see CLAUDE.md).
func _handle_stale_uid_warnings() -> void:
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true


func _door(locked: bool) -> Node3D:
	var door: Node3D = load("res://scenes/interactables/door_02.tscn").instantiate()
	_handle_stale_uid_warnings()
	door.locked = locked
	add_child_autofree(door)
	return door


func _blocker(door: Node) -> StaticBody3D:
	return door.get_node_or_null("LockBlocker")


func test_unlocked_door_has_no_blocker() -> void:
	var door := _door(false)
	assert_null(_blocker(door))


func test_locked_door_blocks_the_player_layer() -> void:
	var door := _door(true)
	var blocker := _blocker(door)
	assert_not_null(blocker, "locked door fills its doorway")
	# The player's mask includes Environment (layer 1) but not the door layers, which is
	# why the blocker exists at all.
	assert_true(blocker.get_collision_layer_value(1), "blocker is on the Environment layer")


func test_locked_door_stays_shut_with_someone_in_the_doorway() -> void:
	var door := _door(true)
	var body := CharacterBody3D.new()
	body.collision_layer = 2  # Player
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	body.add_child(shape)
	body.position = Vector3(0.5, 0.9, 0.0)
	add_child_autofree(body)
	await wait_physics_frames(10)
	assert_true(door.is_shut(), "locked door panel doesn't swing")
	door.unlock()
	await wait_physics_frames(10)
	assert_false(door.is_shut(), "unlocked, it swings open for whoever is in the doorway")


func test_unlock_removes_the_blocker() -> void:
	var door := _door(true)
	door.unlock()
	await wait_process_frames(2)
	assert_false(door.locked)
	assert_null(_blocker(door), "blocker is gone")


func test_key_pickup_unlocks_its_door_and_disappears() -> void:
	var door := _door(true)
	var key: Area3D = load("res://scenes/interactables/key_pickup.tscn").instantiate()
	key.door = door
	add_child_autofree(key)
	var picked := [false]
	key.picked_up.connect(func(): picked[0] = true)
	var player := CharacterBody3D.new()
	player.collision_layer = 2  # Player
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	player.add_child(shape)
	add_child_autofree(player)
	player.global_position = key.global_position
	await wait_physics_frames(4)
	assert_true(picked[0], "picked_up was emitted")
	assert_false(door.locked, "door unlocked")
	assert_false(is_instance_valid(key) and key.is_inside_tree(), "key removed")

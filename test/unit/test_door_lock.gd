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


# -- lock marks ----------------------------------------------------------------

const BLUE := Color("#4d9be6")


func _marked_door(locked := true) -> Node3D:
	var door: Node3D = load("res://scenes/interactables/door_02.tscn").instantiate()
	_handle_stale_uid_warnings()
	door.locked = locked
	door.mark_shape = LockMark.Shape.TRIANGLE
	door.mark_colour = BLUE
	add_child_autofree(door)
	return door


func _key_for(door: Node3D) -> KeyPickup:
	var key: KeyPickup = load("res://scenes/interactables/key_pickup.tscn").instantiate()
	key.door = door
	add_child_autofree(key)
	return key


func test_plain_door_keeps_its_window_and_colour() -> void:
	var door := _door(true)
	assert_true(door.window.visible, "the glass window shows")
	assert_null(door.get_node("PhysicsDoor/Door_01").material_override, "the panel keeps its own material")
	assert_null(door.get_node_or_null("PhysicsDoor/Mark"), "no mark")


func test_marked_door_shows_its_mark_in_place_of_the_window() -> void:
	var door := _marked_door()
	assert_false(door.window.visible, "the rectangular window is hidden")
	var mark: LockMark = door.get_node("PhysicsDoor/Mark")
	assert_eq(mark.shape, LockMark.Shape.TRIANGLE)
	assert_eq(mark.colour, BLUE)
	var window_at: Vector3 = door.physics_door.to_local(door.window.global_position)
	assert_almost_eq(mark.position, window_at, Vector3.ONE * 0.001, "the mark sits where the window was")
	var panel: StandardMaterial3D = door.get_node("PhysicsDoor/Door_01").material_override
	assert_not_null(panel, "the panel is repainted")
	assert_almost_eq(panel.albedo_color.h, BLUE.h, 0.02, "in the mark's colour")


func test_mark_swings_with_the_panel() -> void:
	var door := _marked_door()
	assert_eq(door.get_node("PhysicsDoor/Mark").get_parent(), door.physics_door)


func test_lock_glow_shows_until_the_door_is_unlocked() -> void:
	var door := _marked_door()
	var glow: OmniLight3D = door.get_node("LockGlow")
	assert_true(glow.visible, "a locked door glows")
	assert_almost_eq(glow.light_color.h, BLUE.h, 0.02, "in its colour")
	door.unlock()
	assert_false(glow.visible, "the glow goes out once it's unlocked")
	assert_not_null(door.get_node_or_null("PhysicsDoor/Mark"), "but the mark stays, to show which door it was")


func test_clearing_the_mark_restores_the_plain_door() -> void:
	var door := _marked_door()
	door.mark_shape = LockMark.Shape.NONE
	assert_true(door.window.visible)
	assert_null(door.get_node("PhysicsDoor/Door_01").material_override)
	assert_null(door.get_node_or_null("PhysicsDoor/Mark"))
	assert_null(door.get_node_or_null("LockGlow"))


func test_key_hangs_its_doors_mark() -> void:
	var door := _marked_door()
	var key := _key_for(door)
	assert_eq(key.get_mark(), [LockMark.Shape.TRIANGLE, BLUE])
	var fob: LockMark = key.get_node("Model/Fob")
	assert_eq(fob.shape, LockMark.Shape.TRIANGLE, "fob is the door's shape")
	assert_eq(fob.colour, BLUE, "in the door's colour")
	assert_almost_eq(key.get_node("Glow").light_color.h, BLUE.h, 0.02, "and glows that colour")


func test_key_for_a_plain_door_gets_the_first_preset() -> void:
	var key := _key_for(_door(true))
	assert_eq(key.get_mark(), LockMark.PRESETS[0])


func test_every_mark_shape_builds_a_closed_mesh() -> void:
	for shape in LockMark.Shape.values():
		if shape == LockMark.Shape.NONE:
			continue
		var points := LockMark.outline(shape)
		assert_gt(Geometry2D.triangulate_polygon(points).size(), 0, "%s triangulates" % LockMark.Shape.keys()[shape])
		var mesh := LockMark.extrude(points, 0.5, 0.1)
		var aabb := mesh.get_aabb()
		assert_almost_eq(aabb.size.z, 0.1, 0.001, "%s is extruded" % LockMark.Shape.keys()[shape])
		assert_between(aabb.size.y, 0.4, 0.56, "%s is about 0.5 tall" % LockMark.Shape.keys()[shape])


func test_presets_differ_in_both_shape_and_colour() -> void:
	var shapes := {}
	var colours := {}
	for preset in LockMark.PRESETS:
		shapes[preset[0]] = true
		colours[preset[1]] = true
	assert_eq(shapes.size(), LockMark.PRESETS.size(), "every preset has its own shape")
	assert_eq(colours.size(), LockMark.PRESETS.size(), "and its own colour")

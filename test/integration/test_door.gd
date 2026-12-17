extends GutTest
## door.gd: the hinge motor holds the door shut unless something is in the doorway.

const DoorScene := preload("res://scenes/interactables/door_base.tscn")

var door: Node3D
var hinge: HingeJoint3D
var door_area: Area3D


func before_each() -> void:
	door = DoorScene.instantiate()
	add_child_autofree(door)
	hinge = door.hinge
	door_area = door.door_area
	await wait_physics_frames(3)


func _make_body(layer: int) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(layer, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.2, 0.2, 0.2)
	shape.shape = box
	body.add_child(shape)
	# Inside the doorway area but in front of the door slab, so it doesn't push the door.
	# Set before adding: spawning at the origin would overlap the slab and shove it.
	body.position = door_area.global_position + Vector3(0, 0, 0.4)
	add_child_autofree(body)
	return body


func test_motor_enabled_when_doorway_clear() -> void:
	assert_true(hinge.get("motor/enable"))


func test_player_in_doorway_releases_motor() -> void:
	_make_body(TestWorldBuilder.LAYER_PLAYER)
	await wait_physics_frames(3)
	assert_false(hinge.get("motor/enable"))


func test_guard_in_doorway_releases_motor() -> void:
	_make_body(TestWorldBuilder.LAYER_ENEMY)
	await wait_physics_frames(3)
	assert_false(hinge.get("motor/enable"))


func test_environment_bodies_do_not_count() -> void:
	_make_body(TestWorldBuilder.LAYER_ENVIRONMENT)
	await wait_physics_frames(3)
	assert_true(hinge.get("motor/enable"))


func test_leaving_doorway_re_engages_motor() -> void:
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER)
	await wait_physics_frames(3)
	body.global_position += Vector3(0, 10, 0)
	await wait_physics_frames(3)
	assert_true(hinge.get("motor/enable"))


func test_door_stays_closed_when_undisturbed() -> void:
	await wait_seconds(0.5)
	assert_almost_eq(door.physics_door.rotation_degrees.y, 0.0, 1.0)


func test_swings_shut_after_being_pushed_open() -> void:
	# Shove the door open with a player-layer body overlapping the slab, then remove it.
	var body := _make_body(TestWorldBuilder.LAYER_PLAYER)
	body.global_position = door.physics_door.global_position + Vector3(0.5, 0.8, 0)
	await wait_physics_frames(5)
	body.global_position += Vector3(0, 10, 0)
	await wait_physics_frames(2)
	assert_gt(absf(door.physics_door.rotation_degrees.y), 20.0, "door should have been pushed open")

	await wait_seconds(3.0)
	assert_almost_eq(door.physics_door.rotation_degrees.y, 0.0, 5.0, "door should swing back shut")

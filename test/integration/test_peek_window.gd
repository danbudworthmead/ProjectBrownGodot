extends GutTest
## Looking through a PeekWindow: the camera moves to show the whole room while the player
## is at the window, and snaps back to him when he walks away.

const L := preload("res://test/helpers/world_builder.gd")
const CameraRigScene := preload("res://scenes/camera/camera_rig.tscn")
const PeekWindowScene := preload("res://scenes/interactables/peek_window.tscn")
## A 10 x 6 m room whose back wall is at z = -10. The window is in that wall.
const ROOM := Rect2(-4, -10, 10, 6)
const AT_WINDOW := Vector3(0, 0, -10.8)
const AWAY := Vector3(0, 0, -14)

var root: Node3D
var player: CharacterBody3D
var rig: FollowCamera
var camera: Camera3D
var rest: Transform3D


func before_each() -> void:
	root = add_child_autofree(Node3D.new())
	player = _make_body("Player", 1 << (L.LAYER_PLAYER - 1), AWAY)
	rig = CameraRigScene.instantiate()
	rig.position = AWAY
	root.add_child(rig)
	camera = rig.get_node("Camera")
	rest = camera.transform
	_make_window(0, ROOM)


func _make_body(body_name: String, layer: int, at: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.3
	shape.shape.height = 1.6
	shape.position.y = 0.8
	body.add_child(shape)
	body.position = at
	root.add_child(body)
	return body


func _make_window(x: float, room: Rect2) -> PeekWindow:
	var window: PeekWindow = PeekWindowScene.instantiate()
	window.room = room
	window.position = Vector3(x, 0, -10)
	window.rotation_degrees.y = 180  # facing north, out of the back of the building
	root.add_child(window)
	return window


func _corners(room: Rect2) -> Array:
	return [room.position, room.end, Vector2(room.position.x, room.end.y), Vector2(room.end.x, room.position.y)]


func test_window_shows_the_whole_room() -> void:
	await wait_physics_frames(5)
	assert_false(rig.is_peeking())
	assert_true(camera.transform.is_equal_approx(rest), "on the player until he gets there")
	player.position = AT_WINDOW
	await wait_seconds(FollowCamera.PEEK_TIME + 0.2)
	assert_true(rig.is_peeking())
	for corner in _corners(ROOM):
		for y in [0.0, FollowCamera.ROOM_HEIGHT]:
			assert_true(camera.is_position_in_frustum(Vector3(corner.x, y, corner.y)), "corner %s at %s m" % [corner, y])
	assert_true(camera.is_position_in_frustum(AT_WINDOW), "and the player at the window")


func test_camera_snaps_back_when_he_walks_away() -> void:
	player.position = AT_WINDOW
	await wait_seconds(FollowCamera.PEEK_TIME + 0.2)
	assert_false(camera.transform.is_equal_approx(rest))
	player.position = AWAY
	await wait_seconds(FollowCamera.RETURN_TIME + 0.15)
	assert_false(rig.is_peeking())
	assert_true(camera.transform.is_equal_approx(rest), "back on the player")


func test_leaving_early_comes_straight_back() -> void:
	player.position = AT_WINDOW
	await wait_seconds(0.15)
	player.position = AWAY
	await wait_seconds(FollowCamera.RETURN_TIME + 0.15)
	assert_true(camera.transform.is_equal_approx(rest))


func test_moving_to_the_next_window_stays_inside() -> void:
	var next_room := Rect2(6, -10, 5, 6)
	_make_window(1.6, next_room)
	player.position = AT_WINDOW
	await wait_seconds(FollowCamera.PEEK_TIME + 0.2)
	var height := camera.global_position.y
	player.position = AT_WINDOW + Vector3(1.6, 0, 0)
	for i in 30:
		await wait_physics_frames(1)
		if not rig.is_peeking():
			fail_test("it left the building on the way")
			return
	await wait_seconds(0.5)
	assert_ne(camera.global_position.y, height, "it's showing the other room now")
	for corner in _corners(next_room):
		assert_true(camera.is_position_in_frustum(Vector3(corner.x, 0, corner.y)))


func test_only_the_player_looks_in() -> void:
	_make_body("Guard", 1 << (L.LAYER_ENEMY - 1), AT_WINDOW)
	await wait_physics_frames(10)
	assert_false(rig.is_peeking())


func test_room_fits_whatever_the_shape_of_the_screen() -> void:
	var viewport := SubViewport.new()
	add_child_autofree(viewport)
	root.reparent(viewport)
	for size in [Vector2i(1920, 1080), Vector2i(1280, 1024), Vector2i(3440, 1440), Vector2i(720, 1280)]:
		viewport.size = size
		for room in [ROOM, Rect2(-14, -14, 28, 4), Rect2(-2, -19, 4, 11)]:
			var bounds := AABB(Vector3(room.position.x, 0, room.position.y), Vector3(room.size.x, 2, room.size.y))
			var view := rig.room_view(bounds)
			camera.global_transform = view
			camera.make_current()
			for i in 8:
				assert_true(camera.is_position_in_frustum(bounds.get_endpoint(i)), "%s on %s" % [room, size])

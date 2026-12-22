extends GutTest
## Turning the lights out (scenes/interactables/light_switch.gd): what the guards and cameras
## can see in the dark, and who comes to put the lights back on, in real physics.

const L := preload("res://test/helpers/world_builder.gd")
const SwitchScene := preload("res://scenes/interactables/light_switch.tscn")
const CameraScene := preload("res://scenes/interactables/security_camera.tscn")
const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")

## The dark room is x -8..8, z -8..8. The lever is well outside it.
const ROOM := Rect2(-8, -8, 16, 16)
const LEVER := Vector3(0, 0, 14)

var lever: LightSwitch
var player: CharacterBody3D


func before_each() -> void:
	autofree(L.make_nav_floor(self))
	lever = _lever(LEVER)


func _lever(at: Vector3) -> LightSwitch:
	var made: LightSwitch = SwitchScene.instantiate()
	made.position = at
	made.rooms = [ROOM] as Array[Rect2]
	add_child_autofree(made)
	return made


func _put_player(at: Vector3) -> void:
	player = PlayerScene.instantiate()
	player.position = at
	player.set_physics_process(false)
	add_child_autofree(player)
	await wait_physics_frames(3)


## A sentry facing north (-Z).
func _sentry(at: Vector3) -> Node3D:
	var path := L.make_patrol_path([at] as Array[Vector3])
	add_child_autofree(path)
	var guard: Node3D = GuardScene.instantiate()
	guard.position = at
	guard.speed = 2.5
	guard.turn_speed = 20.0
	guard.patrol_path = path
	add_child_autofree(guard)
	return guard


func test_a_guard_sees_by_torchlight_in_the_dark() -> void:
	var guard := _sentry(Vector3.ZERO)
	guard.get_node("BeehaveTree").disable()
	await _put_player(Vector3(0, 0, 12))
	var places := {
		Vector3(0, 0, -4.5): false,  # past the end of the beam
		Vector3(0, 0, -2.6): true,
		Vector3(2.0, 0, -1.5): false,  # beside it
		Vector3(0, 0, 1.8): false,  # behind him
		Vector3(0, 0, 1.0): true,  # near enough to hear him breathe
	}
	for off in [false, true]:
		if off:
			lever.switch_off()
		for place in places:
			player.global_position = place
			await wait_physics_frames(3)
			assert_eq(guard.can_make_out(place), places[place] or not off, "%s, dark %s" % [place, off])
			assert_eq(guard.can_see_player, places[place] or not off, "%s, dark %s" % [place, off])
			guard.has_caught_player = false
			guard.global_position = Vector3.ZERO


func test_only_the_rooms_on_the_switch_go_dark() -> void:
	assert_false(LightSwitch.is_dark_at(self_node(), Vector3.ZERO))
	watch_signals(lever)
	lever.switch_off()
	assert_signal_emitted_with_parameters(lever, "switched", [false])
	assert_true(LightSwitch.is_dark_at(self_node(), Vector3.ZERO))
	assert_false(LightSwitch.is_dark_at(self_node(), Vector3(9, 0, 0)))
	lever.switch_on()
	assert_false(LightSwitch.is_dark_at(self_node(), Vector3.ZERO))


func self_node() -> Node3D:
	return lever


func test_the_torch_only_shows_in_the_dark() -> void:
	var guard := _sentry(Vector3.ZERO)
	var torch: GuardTorch = guard.get_node("Torch")
	await wait_physics_frames(3)
	assert_false(torch.visible)
	lever.switch_off()
	await wait_physics_frames(3)
	assert_true(torch.visible)


func test_the_player_pulls_it_by_walking_up_to_it() -> void:
	await _put_player(LEVER + Vector3(0, 0, -3))
	assert_true(lever.is_on)
	player.global_position = lever.stand()
	await wait_physics_frames(4)
	assert_false(lever.is_on)


func test_somebody_comes_to_put_the_lights_on() -> void:
	lever.dark_time = 0.5
	var near := _sentry(Vector3(0, 0, 6))
	var far := _sentry(Vector3(0, 0, -12))
	await wait_physics_frames(5)
	lever.switch_off()
	await wait_physics_frames(10)
	assert_eq(near.get_alertness(), GuardModel.State.PATROL, "nobody minds at first")
	await wait_until(func(): return near.get_alertness() == GuardModel.State.SEARCH, 3.0)
	assert_eq(near.get_alertness(), GuardModel.State.SEARCH, "the nearest guard is on his way")
	assert_eq(far.get_alertness(), GuardModel.State.PATROL, "the other isn't")
	assert_false(lever.is_on, "he has to get there first")
	await wait_until(func(): return lever.is_on, 8.0)
	assert_true(lever.is_on)
	assert_lt(near.global_position.distance_to(lever.stand()), 1.3)


func test_two_levers_work_the_same_lights() -> void:
	var other := _lever(Vector3(5, 0, 14))
	lever.twin = other
	other.twin = lever
	for pair in [[lever, other], [other, lever]]:
		pair[0].switch_off()
		assert_false(pair[1].is_on, "both levers go down")
		assert_true(LightSwitch.is_dark_at(lever, Vector3.ZERO))
		assert_false(pair[0].darkens(Vector3.ZERO) and pair[1].darkens(Vector3.ZERO), "it's only dark once")
		pair[1].switch_off()
		pair[1].switch_on()
		assert_true(pair[0].is_on, "and either puts them back")
		assert_false(LightSwitch.is_dark_at(lever, Vector3.ZERO))


func test_cameras_are_blind_in_the_dark() -> void:
	var camera: SecurityCamera = CameraScene.instantiate()
	camera.sweep_degrees = 0.0
	camera.view_range = 6.0
	add_child_autofree(camera)
	camera.set_physics_process(false)
	await _put_player(Vector3(0, 0, -4))
	assert_true(camera.can_see(player))
	lever.switch_off()
	assert_false(camera.can_see(player))


func test_a_sentry_stands_facing_the_right_way_and_goes_back_to_it() -> void:
	var guard := _sentry(Vector3(3, 0, 3))
	guard.patrol_path.get_child(0).rotation_degrees.y = 90
	await wait_seconds(0.8)
	assert_true(guard.is_at_post())
	assert_almost_eq(guard.rotation_degrees.y, 90.0, 1.0, "facing west")
	guard.investigate(Vector3(-3, 0, 3), 1.0)
	await wait_until(func(): return not guard.is_at_post(), 2.0)
	assert_false(guard.is_at_post(), "he goes to look")
	await wait_until(func(): return guard.is_at_post() and absf(guard.rotation_degrees.y - 90.0) < 1.0, 12.0)
	assert_true(guard.is_at_post(), "and comes back")
	assert_almost_eq(guard.rotation_degrees.y, 90.0, 1.0)

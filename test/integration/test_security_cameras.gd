extends GutTest
## Security cameras (scenes/interactables/security_camera.gd), the switch that turns them
## off, and the guards they call, in real physics.

const L := preload("res://test/helpers/world_builder.gd")
const CameraScene := preload("res://scenes/interactables/security_camera.tscn")
const SwitchScene := preload("res://scenes/interactables/camera_switch.tscn")
const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")

var camera: SecurityCamera
var player: CharacterBody3D


func before_each() -> void:
	autofree(L.make_nav_floor(self))
	camera = CameraScene.instantiate()
	camera.sweep_degrees = 0.0
	camera.view_range = 6.0
	add_child_autofree(camera)
	# The tests step it themselves.
	camera.set_physics_process(false)


func _put_player(at: Vector3) -> void:
	player = PlayerScene.instantiate()
	player.position = at
	player.set_physics_process(false)
	add_child_autofree(player)
	await wait_physics_frames(2)


func test_it_sees_the_player_only_in_its_beam() -> void:
	await _put_player(Vector3(0, 0, -4))
	assert_true(camera.can_see(player), "straight ahead")
	for hidden in [Vector3(0, 0, -7), Vector3(3, 0, -3), Vector3(0, 0, 3)]:
		player.global_position = hidden
		assert_false(camera.can_see(player), "out of the beam at %s" % hidden)


func test_tall_things_hide_the_player_and_desks_dont() -> void:
	await _put_player(Vector3(0, 0, -4))
	for case in [["partition", false], ["desk", true], ["filing_cabinet", false], ["bookshelf", false]]:
		var cover: Node3D = load("res://scenes/props/office/%s.tscn" % case[0]).instantiate()
		cover.position = Vector3(0, 0, -2)
		add_child(cover)
		await wait_physics_frames(2)
		assert_eq(camera.can_see(player), case[1], case[0])
		cover.free()
	var glass: Node3D = load("res://scenes/structures/office/glass_wall.tscn").instantiate()
	glass.position = Vector3(0, 0, -2)
	add_child_autofree(glass)
	await wait_physics_frames(2)
	assert_true(camera.can_see(player), "glass hides nothing")


func test_safe_zones_and_scaffolds_hide_the_player() -> void:
	await _put_player(Vector3(0, 2.3, -4))
	assert_false(camera.can_see(player), "he's above it")
	player.global_position.y = 0
	assert_true(camera.can_see(player))
	add_child_autofree(L.make_box(Vector3(0, 1, -4), Vector3(3, 3, 3), L.LAYER_SAFEZONE))
	await wait_physics_frames(2)
	assert_false(camera.can_see(player), "in a safe zone")


func test_the_alarm_needs_a_moment_and_then_calms_down() -> void:
	await _put_player(Vector3(0, 0, -4))
	watch_signals(camera)
	camera.step(camera.notice_time * 0.5)
	assert_eq(camera.state, SecurityCamera.State.WATCHING, "a glimpse isn't enough")
	camera.step(camera.notice_time * 0.6)
	assert_eq(camera.state, SecurityCamera.State.ALARM)
	assert_signal_emit_count(camera, "alarm_raised", 1)
	player.global_position = Vector3(5, 0, 5)
	for i in 30:
		camera.step(0.1)
	assert_eq(camera.state, SecurityCamera.State.WATCHING)
	assert_eq(camera.suspicion, 0.0)


func test_it_sweeps_from_side_to_side() -> void:
	camera.sweep_degrees = 40.0
	camera.sweep_time = 2.0
	var lowest := 0.0
	var highest := 0.0
	for i in 200:
		camera.step(0.05)
		lowest = minf(lowest, camera.angle)
		highest = maxf(highest, camera.angle)
	assert_almost_eq(lowest, -40.0, 1.0)
	assert_almost_eq(highest, 40.0, 1.0)


func test_a_switched_off_camera_sees_nothing() -> void:
	await _put_player(Vector3(0, 0, -4))
	var switch: CameraSwitch = SwitchScene.instantiate()
	switch.cameras = [camera] as Array[Node3D]
	switch.position = Vector3(10, 0, 0)
	add_child_autofree(switch)
	assert_true(camera.is_on())
	watch_signals(switch)
	player.global_position = Vector3(10, 0, 0.9)
	await wait_physics_frames(4)
	assert_false(switch.is_on, "the player pulls the plug by walking up to it")
	assert_signal_emit_count(switch, "switched_off", 1)
	assert_false(camera.is_on())
	player.global_position = Vector3(0, 0, -4)
	assert_false(camera.can_see(player))


## The alarm brings the nearest guard over, off his patrol, to where the player was seen.
func test_the_alarm_calls_the_nearest_guard() -> void:
	var near := _guard(Vector3(6, 0, 6), Vector3(12, 0, 6))
	var far := _guard(Vector3(-12, 0, 14), Vector3(-15, 0, 14))
	await _put_player(Vector3(0, 0, -4))
	await wait_physics_frames(5)
	for i in 10:
		camera.step(0.1)
	assert_eq(camera.state, SecurityCamera.State.ALARM)
	await wait_physics_frames(3)
	assert_eq(near.get_alertness(), GuardModel.State.SEARCH, "the near guard is on his way")
	assert_eq(far.get_alertness(), GuardModel.State.PATROL, "the far one isn't")
	player.global_position = Vector3(0, 0, 15)
	await wait_until(func(): return near.global_position.distance_to(Vector3(0, 0, -4)) < 2.0, 6.0)
	assert_lt(near.global_position.distance_to(Vector3(0, 0, -4)), 2.0, "he goes to have a look")


func _guard(a: Vector3, b: Vector3) -> Node3D:
	var path := L.make_patrol_path([a, b] as Array[Vector3])
	add_child_autofree(path)
	var guard: Node3D = GuardScene.instantiate()
	guard.position = a
	guard.patrol_path = path
	guard.speed = 3.0
	add_child_autofree(guard)
	return guard

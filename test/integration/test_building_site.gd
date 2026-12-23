extends GutTest
## What moves on the building sites, and what the player falls into, in real physics:
## platforms, lifts, crane loads and pits (scenes/interactables/moving_platform.gd, pit.gd).

const L := preload("res://test/helpers/world_builder.gd")
const PlatformScene := preload("res://scenes/interactables/site_platform.tscn")
const LiftScene := preload("res://scenes/interactables/site_lift.tscn")
const PanelScene := preload("res://scenes/interactables/crane_panel.tscn")
const PitScene := preload("res://scenes/interactables/pit.tscn")
const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")

var player: CharacterBody3D


func before_each() -> void:
	# Two banks with a 6 m gap between them, from z 3 to -3.
	add_child_autofree(L.make_box(Vector3(0, -0.5, 8), Vector3(20, 1, 10)))
	add_child_autofree(L.make_box(Vector3(0, -0.5, -8), Vector3(20, 1, 10)))


func after_each() -> void:
	for action in ["walk_up", "walk_down"]:
		Input.action_release(action)


func _add(node: Node3D, at: Vector3) -> Node3D:
	node.position = at
	return add_child_autofree(node)


func _pit() -> Pit:
	var pit: Pit = PitScene.instantiate()
	pit.size = Vector2(20, 6)
	return _add(pit, Vector3.ZERO)


func _player(at: Vector3) -> CharacterBody3D:
	player = PlayerScene.instantiate()
	player.SPEED = 5.0
	return _add(player, at)


func _platform(wait := 1.0) -> MovingPlatform:
	var platform: MovingPlatform = PlatformScene.instantiate()
	platform.stops = PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -4)])
	platform.wait_time = wait
	return _add(platform, Vector3(0, 0, 2))


func test_a_platform_waits_goes_and_comes_back() -> void:
	var platform := _platform()
	var trip := platform.get_trip_time()
	assert_almost_eq(trip, 2 * (1.0 + 4.0 / platform.speed), 0.001)
	assert_eq(platform.offset_at(0.0), Vector3.ZERO)
	assert_eq(platform.offset_at(0.9), Vector3.ZERO, "still waiting")
	assert_almost_eq(platform.offset_at(trip / 2), Vector3(0, 0, -4), Vector3.ONE * 0.001)
	assert_almost_eq(platform.offset_at(trip + 0.5), Vector3.ZERO, Vector3.ONE * 0.001)


func test_a_round_trip_goes_straight_back_to_the_first_stop() -> void:
	var platform: MovingPlatform = PlatformScene.instantiate()
	platform.stops = PackedVector3Array([Vector3.ZERO, Vector3(4, 0, 0), Vector3(4, 0, 3)])
	platform.round_trip = true
	_add(platform, Vector3.ZERO)
	assert_almost_eq(platform.get_trip_time(), 3 * platform.wait_time + (4 + 3 + 5) / platform.speed, 0.001)


## Walks on, rides across without touching anything, and walks off the other side.
func test_the_player_rides_a_platform_over_a_pit() -> void:
	_pit()
	var platform := _platform()
	_player(Vector3(0, 0.05, 2))
	watch_signals(player)
	await wait_until(func(): return platform.position.z < -1.95, 8.0)
	assert_almost_eq(player.position.z, platform.position.z, 0.15, "carried along")
	assert_almost_eq(player.position.y, 0.02, 0.05)
	Input.action_press("walk_up")
	await wait_physics_frames(50)
	Input.action_release("walk_up")
	assert_lt(player.position.z, -3.3, "off the far side")
	assert_signal_not_emitted(player, "fell")


func test_the_player_rides_a_lift_up_and_down() -> void:
	var lift: MovingPlatform = LiftScene.instantiate()
	lift.stops = PackedVector3Array([Vector3.ZERO, Vector3(0, 2.28, 0)])
	lift.wait_time = 0.5
	_add(lift, Vector3(0, 0, 0))
	_player(Vector3(0, 0.05, 0))
	await wait_until(func(): return lift.position.y > 2.27, 5.0)
	assert_almost_eq(player.position.y, 2.3, 0.06, "at the top")
	await wait_until(func(): return lift.position.y < 0.01, 5.0)
	assert_almost_eq(player.position.y, 0.02, 0.06, "and down again")


## He walks in, sinks, and is put back where he last stood safely.
func test_a_pit_puts_the_player_back_where_he_came_from() -> void:
	_pit()
	_player(Vector3(0, 0.05, 5))
	watch_signals(player)
	Input.action_press("walk_up")
	await wait_for_signal(player.fell, 4.0)
	Input.action_release("walk_up")
	assert_signal_emit_count(player, "fell", 1)
	assert_true(player.is_sinking())
	await wait_until(func(): return not player.is_sinking(), 3.0)
	await wait_physics_frames(10)
	assert_between(player.position.z, 3.3, 5.0, "back on the side he came from")
	assert_almost_eq(player.position.y, 0.0, 0.05)


func test_guards_stay_out_of_pits_but_see_over_them() -> void:
	_pit()
	var guard: CharacterBody3D = GuardScene.instantiate()
	guard.position = Vector3(0, 0.05, 5)
	add_child_autofree(guard)
	guard.get_node("BeehaveTree").free()
	guard.set_physics_process(false)
	await wait_physics_frames(3)
	for i in 120:
		guard.velocity = Vector3(0, 0, -4)
		guard.move_and_slide()
	assert_gt(guard.position.z, 3.2, "he stops at the edge")
	var ray: RayCast3D = guard.get_node("RayToPlayer")
	ray.target_position = ray.to_local(Vector3(0, 0.5, -4))
	ray.force_raycast_update()
	assert_false(ray.is_colliding(), "and can see right across")


func _panel(stops := PackedVector3Array([Vector3.ZERO])) -> MovingPlatform:
	var panel: MovingPlatform = PanelScene.instantiate()
	panel.stops = stops
	panel.wait_time = 0.2
	return _add(panel, Vector3(0, 0, 6))


func test_a_crane_load_hides_the_player_and_stops_him() -> void:
	_panel()
	_player(Vector3(0, 0.05, 8))
	await wait_physics_frames(3)
	var space := player.get_world_3d().direct_space_state
	var sight := PhysicsRayQueryParameters3D.create(Vector3(0, 1.5, 4), Vector3(0, 0.1, 8), 1 | 32 | 64)
	assert_false(space.intersect_ray(sight).is_empty(), "it hides him")
	Input.action_press("walk_up")
	await wait_physics_frames(60)
	assert_gt(player.position.z, 6.3, "he can't walk through it")


func test_a_crane_load_waits_for_someone_in_its_way() -> void:
	var panel := _panel(PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0)]))
	_player(Vector3(4, 0.05, 6))
	await wait_physics_frames(240)
	assert_almost_eq(player.position.x, 4.0, 0.02, "it doesn't push him")
	assert_between(panel.position.x, 1.4, 1.75, "it stops just short of him")
	player.position.z = 8.0
	await wait_physics_frames(180)
	assert_gt(panel.position.x, 2.5, "and carries on once he's gone")


func test_leaning_on_a_crane_load_doesnt_stop_it() -> void:
	var panel := _panel(PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0)]))
	_player(Vector3(1.5, 0.05, 6.8))
	Input.action_press("walk_up")
	await wait_physics_frames(75)
	assert_gt(panel.position.x, 0.5)
	assert_gt(player.position.z, 6.3)


## Where from, and where to. The last three meet the end of it head on.
func test_a_guard_walks_round_a_crane_load(way = use_parameters([
	[Vector3(0.3, 0.05, 8), Vector3(0, 0, 4)],
	[Vector3(3.5, 0.05, 6), Vector3(-3.5, 0, 6)],
	[Vector3(3.5, 0.05, 6.03), Vector3(-3.5, 0, 5)],
	[Vector3(-3.5, 0.05, 5.9), Vector3(3.5, 0, 7)],
])) -> void:
	_panel()
	var guard: CharacterBody3D = GuardScene.instantiate()
	guard.get_node("BeehaveTree").free()
	guard.set_physics_process(false)
	_add(guard, way[0])
	await wait_physics_frames(3)
	var to: Vector3 = way[1]
	var gap := INF
	for i in 270:
		guard.velocity = guard.global_position.direction_to(MovingPlatform.way_round(guard, to)) * 2.5
		guard.velocity.y = 0
		guard.move_and_slide()
		gap = Vector2(guard.position.x - to.x, guard.position.z - to.z).length()
		if gap < 0.2:
			break
	assert_lt(gap, 0.2, "he gets to the other side")

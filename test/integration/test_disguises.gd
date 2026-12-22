extends GutTest
## The uniforms in the hospitals (scenes/interactables/disguise.gd): who each one fools, when,
## and how the player changes, in real physics.

const L := preload("res://test/helpers/world_builder.gd")
const RailScene := preload("res://scenes/interactables/disguise.tscn")
const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")
const STAFF := [GuardModel.Outfit.DOCTOR, GuardModel.Outfit.NURSE, GuardModel.Outfit.PORTER, GuardModel.Outfit.SECURITY]

var player: CharacterBody3D
var guard: Node3D


func before_each() -> void:
	autofree(L.make_nav_floor(self))


func _put_player(at: Vector3) -> void:
	player = PlayerScene.instantiate()
	player.position = at
	player.set_physics_process(false)
	add_child_autofree(player)
	await wait_physics_frames(3)


func _put_guard(outfit: GuardModel.Outfit) -> void:
	guard = GuardScene.instantiate()
	guard.outfit = outfit
	guard.speed = 0.0
	guard.turn_speed = 20.0
	var path := L.make_patrol_path([Vector3.ZERO] as Array[Vector3])
	add_child_autofree(path)
	guard.patrol_path = path
	add_child_autofree(guard)
	guard.get_node("BeehaveTree").disable()


func test_each_uniform_only_fools_the_staff_who_wear_it(outfit = use_parameters(STAFF)) -> void:
	_put_guard(outfit)
	await _put_player(Vector3(0, 0, -3))
	assert_true(guard.can_see_player, "nobody is fooled by a mac")
	for kind in [Disguise.Kind.COAT, Disguise.Kind.SCRUBS, Disguise.Kind.PORTER]:
		player.global_position = Vector3(0, 0, 9)
		await wait_physics_frames(3)
		player.wear(kind)
		player.global_position = Vector3(0, 0, -3)
		await wait_physics_frames(3)
		var fooled: bool = Disguise.FOOLS[kind] == outfit
		assert_eq(guard.is_taken_in(), fooled)
		assert_eq(guard.can_see_player, not fooled, "%s and %s" % [outfit, kind])


func test_every_uniform_has_somebody_to_fool() -> void:
	for kind in Disguise.Kind.values():
		if kind != Disguise.Kind.NONE:
			assert_true(STAFF.any(func(outfit): return Disguise.fools(kind, outfit)))
	for outfit in STAFF:
		assert_false(Disguise.fools(Disguise.Kind.NONE, outfit))
	for kind in Disguise.RAILS:
		assert_false(Disguise.fools(kind, GuardModel.Outfit.SECURITY), "nothing fools security")


func test_he_says_hello_once() -> void:
	_put_guard(GuardModel.Outfit.DOCTOR)
	await _put_player(Vector3(0, 0, 9))
	player.wear(Disguise.Kind.COAT)
	watch_signals(guard)
	player.global_position = Vector3(0, 0, -3)
	await wait_physics_frames(10)
	assert_signal_emit_count(guard, "greeted", 1)
	player.global_position = Vector3(0, 0, -0.6)
	await wait_physics_frames(3)
	assert_false(guard.has_caught_player, "he can walk right past")


func test_changing_in_front_of_him_doesnt_work() -> void:
	_put_guard(GuardModel.Outfit.DOCTOR)
	await _put_player(Vector3(0, 0, -3))
	assert_true(guard.can_see_player)
	player.wear(Disguise.Kind.COAT)
	await wait_physics_frames(5)
	assert_true(guard.can_see_player, "he saw who that was")
	player.global_position = Vector3(0, 0, 9)
	await wait_physics_frames(3)
	player.global_position = Vector3(0, 0, -3)
	await wait_physics_frames(3)
	assert_false(guard.can_see_player, "but he's fooled the next time")


func test_the_player_changes_by_walking_up_to_a_rail() -> void:
	var rail: Disguise = RailScene.instantiate()
	rail.kind = Disguise.Kind.SCRUBS
	add_child_autofree(rail)
	await _put_player(Vector3(0, 0, -4))
	assert_eq(player.disguise, Disguise.Kind.NONE)
	watch_signals(player)
	player.global_position = Vector3(0, 0, -0.8)
	await wait_physics_frames(4)
	assert_eq(player.disguise, Disguise.Kind.SCRUBS)
	assert_signal_emitted_with_parameters(player, "changed", [Disguise.Kind.SCRUBS])
	player.global_position = Vector3(0, 0, -4)
	await wait_physics_frames(4)
	assert_eq(player.disguise, Disguise.Kind.SCRUBS, "he keeps it on")


func test_his_model_changes_with_him() -> void:
	await _put_player(Vector3.ZERO)
	var body: MeshInstance3D = player.find_child("Body", true, false)
	var before := body.mesh
	for kind in [Disguise.Kind.COAT, Disguise.Kind.SCRUBS, Disguise.Kind.PORTER]:
		player.wear(kind)
		await wait_seconds(0.6)
		assert_ne(body.mesh, before, "a different uniform")
		before = body.mesh

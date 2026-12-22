extends GutTest
## What the player hears: walls muffle, his ears go where he looks, guards speak up when they
## notice him, and the music follows the chase.

const BaseWorld := preload("res://scenes/worlds/base_world.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")

var world: World
var player: CharacterBody3D
var guard: CharacterBody3D
## The names of the sounds the guard has made, in order.
var heard: Array[String]


func before_each() -> void:
	autofree(TestWorldBuilder.make_nav_floor(self))
	world = BaseWorld.instantiate()
	world.get_node("OutsideSafeZone").free()
	world.get_node("ToiiletSafeZone").free()
	world.get_node("Goal").position = Vector3(30, 0, 30)
	world.get_node("Start").position = Vector3(-30, 0, 30)
	world.get_node("GameOverScreen").pause_game = false
	player = world.get_node("Player")
	player.position = Vector3.ZERO
	var path := TestWorldBuilder.make_patrol_path([Vector3(0, 0, 12), Vector3(1, 0, 12)])
	world.add_child(path)
	guard = GuardScene.instantiate()
	guard.patrol_path = path
	guard.position = Vector3(0, 0, 7)
	heard = []
	guard.child_entered_tree.connect(func(node):
		if node is AudioStreamPlayer3D:
			heard.append(node.stream.resource_path.get_file().get_basename().left(-2)))
	world.add_child(guard)
	add_child_autofree(world)
	await wait_physics_frames(3)


func test_a_guard_calls_out_once_when_he_sees_the_player_and_once_when_he_catches_him() -> void:
	assert_does_not_have(heard, "waiter_hey")
	# Behind him, so step in front.
	player.position = Vector3(0, 0, 10.5)
	await wait_until(func(): return world.is_game_over, 5.0)
	await wait_physics_frames(3)
	assert_eq(heard.count("waiter_hey"), 1)
	assert_eq(heard.count("waiter_caught"), 1)


func test_the_music_chases_with_the_guard_and_stops_when_he_catches_him() -> void:
	assert_eq(Soundtrack.instance.song, world.song)
	assert_eq(Soundtrack.instance.mood, Soundtrack.Mood.CALM)
	guard.speed = 0.0
	player.position = Vector3(0, 0, 10.5)
	await wait_until(func(): return Soundtrack.instance.mood == Soundtrack.Mood.CHASE, 2.0)
	assert_eq(Soundtrack.instance.mood, Soundtrack.Mood.CHASE)
	guard.speed = 3.0
	await wait_until(func(): return world.is_game_over, 5.0)
	assert_eq(Soundtrack.instance.song, &"")


func test_guards_can_be_heard_walking() -> void:
	await wait_until(func(): return heard.has("step_concrete"), 3.0)
	assert_has(heard, "step_concrete")


func test_a_wall_muffles_and_the_open_does_not() -> void:
	var ears := Sounds.find_ears(world)
	assert_eq(ears.global_position.snappedf(0.01), Vector3(0, Sounds.EAR_HEIGHT, 0), "his ears are on his head")
	assert_eq(Sounds.bus_for(guard, ears), Sounds.WORLD_BUS)
	add_child_autofree(TestWorldBuilder.make_box(Vector3(0, 1.5, 3), Vector3(6, 3, 0.2)))
	await wait_physics_frames(2)
	assert_eq(Sounds.bus_for(guard, ears), Sounds.MUFFLED_BUS)


func test_his_ears_go_into_the_room_he_looks_into() -> void:
	var window: PeekWindow = load("res://scenes/interactables/peek_window.tscn").instantiate()
	window.position = Vector3(20, 0, 0)
	window.room = Rect2(17, -6, 6, 6)
	world.add_child(window)
	player.position = Vector3(20, 0, 0.7)
	await wait_physics_frames(6)
	var ears := Sounds.find_ears(world)
	assert_lt(ears.global_position.z, -1.0, "inside, past the wall")
	player.position = Vector3(20, 0, 6)
	await wait_physics_frames(6)
	assert_gt(ears.global_position.z, 4.0, "back on his head")


func test_far_away_sounds_are_not_played() -> void:
	guard.position = Vector3(0, 0, 60)
	assert_false(Sounds.play_at(&"step_tile", guard))

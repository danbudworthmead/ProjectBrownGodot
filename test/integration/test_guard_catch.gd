extends GutTest
## A guard in base_world chases the real player down, and the world ends the game.

const BaseWorld := preload("res://scenes/worlds/base_world.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")
const GameOverScreenScene := preload("res://scenes/ui/game_over_screen.tscn")

var world: World
var player: CharacterBody3D
var guard: CharacterBody3D
var screen: GameOverScreen


func before_each() -> void:
	autofree(TestWorldBuilder.make_nav_floor(self))

	world = BaseWorld.instantiate()
	# base_world's safe zones cover the origin and would hide the player, and
	# Goal/Start sit there too, so clear them out of the way.
	world.get_node("OutsideSafeZone").free()
	world.get_node("ToiiletSafeZone").free()
	world.get_node("Goal").position = Vector3(30, 0, 30)
	world.get_node("Start").position = Vector3(-30, 0, 30)
	screen = world.get_node("GameOverScreen")
	screen.pause_game = false  # a paused tree would stop GUT as well

	player = world.get_node("Player")
	player.position = Vector3(0, 0, 0)

	var path := TestWorldBuilder.make_patrol_path([Vector3(0, 0, -8), Vector3(4, 0, -8)])
	world.add_child(path)
	guard = GuardScene.instantiate()
	guard.patrol_path = path
	# The guard heads for its first waypoint, so the player is straight ahead of it.
	guard.position = Vector3(0, 0, 3)
	world.add_child(guard)

	add_child_autofree(world)
	await wait_physics_frames(3)


func test_game_over_screen_starts_hidden() -> void:
	assert_false(screen.visible)
	assert_false(world.is_game_over)


func test_guard_catches_player_and_ends_the_game() -> void:
	watch_signals(world)
	await wait_until(func(): return world.is_game_over, 5.0)
	assert_true(guard.has_caught_player, "guard should have reached the player")
	assert_signal_emitted(world, "game_over")
	assert_true(screen.visible, "game over screen should be showing")


func test_player_hidden_behind_wall_is_not_caught() -> void:
	# Walls block the guard's sight, so it never starts the chase.
	add_child_autofree(TestWorldBuilder.make_box(Vector3(0, 1, 1.5), Vector3(4, 3, 0.4)))
	await wait_seconds(1.5)
	assert_false(world.is_game_over)
	assert_false(screen.visible)


func test_opening_screen_pauses_the_game() -> void:
	var paused_screen: GameOverScreen = add_child_autofree(GameOverScreenScene.instantiate())
	paused_screen.open()
	var was_paused := get_tree().paused
	get_tree().paused = false  # unpause straight away so GUT carries on
	assert_true(was_paused)
	assert_true(paused_screen.visible)

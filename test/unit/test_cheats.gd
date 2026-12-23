extends GutTest
## The cheat menu, and what its cheats do.

const L := preload("res://test/helpers/world_builder.gd")
const MenuScene := preload("res://scenes/debug/cheat_menu.tscn")
const PlayerScene := preload("res://scenes/characters/player/player.tscn")
const GuardScene := preload("res://scenes/characters/guard/guard.tscn")
const CameraScene := preload("res://scenes/interactables/security_camera.tscn")
const DINER := "res://scenes/worlds/levels/1_diner_world.tscn"
const HARD := 24


func before_each() -> void:
	Cheats.clear()
	Progress.forget()


func after_each() -> void:
	Input.action_release("walk_up")


func after_all() -> void:
	Cheats.clear()
	Progress.forget()
	LevelSelect.last_level = 0


func _key(code := CheatMenu.KEY) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _button(menu: CheatMenu, text: String) -> Button:
	for button: Button in menu.list.get_children():
		if button.text.begins_with(text):
			return button
	return null


func _diner() -> World:
	var level: World = load(DINER).instantiate()
	for screen in ["GameOverScreen", "WinScreen", "PauseMenu", "CheatMenu"]:
		level.get_node(screen).pause_game = false
	add_child_autofree(level)
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	return level


func test_f1_opens_and_closes_it() -> void:
	var menu: CheatMenu = MenuScene.instantiate()
	menu.pause_game = false
	add_child_autofree(menu)
	assert_false(menu.visible)
	menu._input(_key())
	assert_true(menu.visible)
	assert_true(menu.list.get_child(0).has_focus())
	menu._input(_key())
	assert_false(menu.visible)


func test_it_leaves_the_pause_as_it_found_it() -> void:
	var menu: CheatMenu = add_child_autofree(MenuScene.instantiate())
	for was_paused: bool in [false, true]:
		get_tree().paused = was_paused
		menu.open()
		var paused := get_tree().paused
		menu.close()
		var after := get_tree().paused
		get_tree().paused = false
		assert_true(paused)
		assert_eq(after, was_paused)


func test_a_scene_change_under_it_doesnt_leave_the_game_paused() -> void:
	var menu: CheatMenu = MenuScene.instantiate()
	add_child(menu)
	menu.open()
	menu.free()
	var paused := get_tree().paused
	get_tree().paused = false
	assert_false(paused)


func test_switches_say_whether_theyre_on() -> void:
	var menu: CheatMenu = add_child_autofree(MenuScene.instantiate())
	var button := _button(menu, "Can't be seen")
	assert_eq(button.text, "Can't be seen: off")
	button.pressed.emit()
	assert_true(Cheats.is_on(Cheats.UNSEEN))
	assert_eq(button.text, "Can't be seen: on")
	button.pressed.emit()
	assert_false(Cheats.is_on(Cheats.UNSEEN))
	assert_null(_button(menu, "Win"), "there's no level to win here")


func test_every_letter_is_in_the_font() -> void:
	var menu: CheatMenu = _diner().get_node("CheatMenu")
	var font: Font = load("res://assets/fonts/road_paint.ttf")
	var words := "CHEATS on off"
	for button: Button in menu.list.get_children():
		words += button.text
	for c in words:
		assert_true(font.has_char(c.unicode_at(0)), "'%s'" % c)


func test_all_levels_open_and_lock_again_without_touching_his_stars() -> void:
	var menu: MainMenu = add_child_autofree(load(MainMenu.SCENE).instantiate())
	var cheats: CheatMenu = menu.get_node("CheatMenu")
	assert_false(Progress.is_open(HARD))
	assert_eq(menu.town._pictures[HARD].material_override.albedo_color, Town.LIGHTS_OUT)
	_button(cheats, "All levels").pressed.emit()
	assert_true(Progress.is_open(HARD))
	assert_eq(Progress.total(), 0)
	assert_eq(menu.town._pictures[HARD].material_override.albedo_color, Color.WHITE, "the lights come on")
	assert_eq(menu.town._names.size(), MainMenu.LEVELS.size())
	assert_eq(menu.town._counts.size(), MainMenu.LEVELS.size())
	assert_false(Cheats.is_helping(), "playing any level is fair")
	_button(cheats, "All levels").pressed.emit()
	assert_false(Progress.is_open(HARD))
	assert_eq(menu.town._pictures[HARD].material_override.albedo_color, Town.LIGHTS_OUT)


func test_guards_dont_see_or_catch_him() -> void:
	add_child_autofree(L.make_floor())
	var player: CharacterBody3D = PlayerScene.instantiate()
	player.set_physics_process(false)
	add_child_autofree(player)
	var path := L.make_patrol_path([Vector3(0, 0, 0.8)])
	add_child_autofree(path)
	var guard: CharacterBody3D = GuardScene.instantiate()
	guard.patrol_path = path
	guard.position = Vector3(0, 0, 0.8)
	Cheats.switch(Cheats.UNSEEN)
	add_child_autofree(guard)
	watch_signals(guard)
	await wait_physics_frames(10)
	assert_true(guard.player_in_area, "he's right in front of him")
	assert_false(guard.can_see_player)
	Cheats.switch(Cheats.UNSEEN)
	Cheats.switch(Cheats.UNCATCHABLE)
	await wait_physics_frames(10)
	assert_true(guard.can_see_player)
	assert_signal_not_emitted(guard, "caught_player")
	Cheats.switch(Cheats.UNCATCHABLE)
	await wait_physics_frames(10)
	assert_signal_emitted(guard, "caught_player", "back to normal")


func test_cameras_dont_see_him() -> void:
	var camera: SecurityCamera = CameraScene.instantiate()
	camera.sweep_degrees = 0.0
	add_child_autofree(camera)
	camera.set_physics_process(false)
	var player: CharacterBody3D = PlayerScene.instantiate()
	player.position = Vector3(0, 0, -4)
	player.set_physics_process(false)
	add_child_autofree(player)
	await wait_physics_frames(2)
	assert_true(camera.can_see(player))
	Cheats.switch(Cheats.UNSEEN)
	assert_false(camera.can_see(player))


func _player_on_a_floor() -> CharacterBody3D:
	add_child_autofree(L.make_floor())
	var player: CharacterBody3D = PlayerScene.instantiate()
	player.SPEED = 5.0
	add_child_autofree(player)
	await wait_physics_frames(3)
	return player


func test_he_runs_fast() -> void:
	var player := await _player_on_a_floor()
	Cheats.switch(Cheats.FAST)
	Input.action_press("walk_up")
	await wait_physics_frames(5)
	assert_almost_eq(player.velocity.z, -5.0 * Cheats.SPEED_UP, 0.001)


func test_he_walks_through_walls() -> void:
	add_child_autofree(L.make_box(Vector3(0, 1, -1.5), Vector3(4, 3, 0.4)))
	var player := await _player_on_a_floor()
	Input.action_press("walk_up")
	await wait_physics_frames(50)
	assert_gt(player.global_position.z, -1.5, "the wall stops him")
	Cheats.switch(Cheats.GHOST)
	await wait_physics_frames(40)
	Input.action_release("walk_up")
	assert_lt(player.global_position.z, -2.5)
	assert_almost_eq(player.global_position.y, 0.0, 0.05)
	player.fall_in()
	assert_false(player.is_sinking(), "pits don't catch him either")


func test_he_isnt_left_off_the_edge_of_the_level() -> void:
	var player := await _player_on_a_floor()
	var spot: Vector3 = player.global_position
	Cheats.switch(Cheats.GHOST)
	await wait_physics_frames(2)
	player.global_position = Vector3(500, 0, 500)
	Cheats.switch(Cheats.GHOST)
	await wait_physics_frames(2)
	assert_almost_eq(player.global_position, spot, Vector3.ONE * 0.1)


func test_open_every_lock() -> void:
	var level := _diner()
	var locked := func() -> Array:
		return level.find_children("*", "Node3D", true, false).filter(func(node): return "locked" in node and node.locked)
	assert_gt(locked.call().size(), 0)
	_button(level.get_node("CheatMenu"), "Open every lock").pressed.emit()
	await wait_physics_frames(2)
	assert_eq(locked.call().size(), 0)
	assert_eq(level.find_children("*", "Area3D", true, false).filter(func(node): return node is KeyPickup).size(), 0)
	assert_true(level.cheated)


func test_win_the_level_even_from_the_pause_menu() -> void:
	var level := _diner()
	level.get_node("PauseMenu").open()
	var menu: CheatMenu = level.get_node("CheatMenu")
	menu.open()
	_button(menu, "Win").pressed.emit()
	assert_true(level.has_won)
	assert_true(level.win_screen.visible)
	assert_false(menu.visible)
	assert_false(level.get_node("PauseMenu").visible)
	assert_eq(Progress.stars(0), 0, "it doesn't count")


func test_a_run_with_help_doesnt_count() -> void:
	for cheat in [Cheats.FAST, Cheats.ALL_LEVELS]:
		var level := _diner()
		Cheats.switch(cheat)
		await wait_physics_frames(2)
		Cheats.switch(cheat)
		level._on_goal_body_entered(level.player)
		level._on_start_body_entered(level.player)
		assert_eq(Progress.stars(0), 0 if cheat == Cheats.FAST else 3, "even once it's off again")
		level.free()

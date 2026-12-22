extends GutTest
## The main menu and the pause menu.

const PauseMenuScene := preload("res://scenes/ui/pause_menu.tscn")


func _main_menu() -> MainMenu:
	return add_child_autofree(load(MainMenu.SCENE).instantiate())


func before_each() -> void:
	LevelSelect.last_level = 0
	Progress.forget()


func after_all() -> void:
	Progress.forget()


func _pause_menu() -> PauseMenu:
	var menu: PauseMenu = PauseMenuScene.instantiate()
	menu.pause_game = false
	return add_child_autofree(menu)


func _cancel() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event


func test_main_menu_opens_with_play_focused() -> void:
	var menu := _main_menu()
	assert_true(menu.main_list.visible)
	assert_false(menu.level_select.visible)
	assert_true(menu.main_list.get_child(0).has_focus())


func _press(menu: MainMenu, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	menu.level_select._gui_input(event)


func test_the_town_paints_what_the_buttons_say() -> void:
	var menu := _main_menu()
	assert_eq(menu._painted, [["Play", "Levels", "Sound", "Quit"], 0])
	menu.main_list.get_child(2).grab_focus()
	menu._process(0.0)
	assert_eq(menu._painted[1], 2)
	assert_almost_eq(menu.town._goal, Town.bay_spot(2), Vector3.ONE * 0.01, "he goes to stand by it")
	menu.main_list.get_child(2).pressed.emit()
	menu._process(0.0)
	assert_eq(menu._painted[0].size(), 3, "the volumes and Back")
	assert_string_contains(menu._painted[0][0], "Music")


func test_buttons_lie_over_their_bays() -> void:
	var menu := _main_menu()
	await wait_process_frames(2)
	menu.town.jump()
	menu._follow_town()
	for row in 4:
		var button: Button = menu.main_list.get_child(row)
		var middle := button.get_global_transform_with_canvas() * (button.size / 2)
		var ground := menu.town.screen_to_ground(middle)
		var bay := Rect2(Town.BAYS + Vector2(0, row * Town.BAY.y), Town.BAY)
		assert_true(bay.has_point(Vector2(ground.x, ground.z)), "%s is on its bay" % button.text)


func test_levels_button_goes_to_the_levels_and_cancel_goes_back() -> void:
	var menu := _main_menu()
	menu.main_list.get_child(1).pressed.emit()
	assert_false(menu.main_list.visible)
	assert_true(menu.level_select.visible)
	assert_true(menu.level_select.has_focus())
	menu._unhandled_input(_cancel())
	assert_true(menu.main_list.visible)
	assert_true(menu.main_list.get_child(1).has_focus(), "back on Levels")
	assert_false(menu.level_select.visible)


func test_back_and_the_car_park_lead_out_of_the_levels() -> void:
	var menu := _main_menu()
	menu.show_levels()
	menu.level_select.back_button.pressed.emit()
	assert_true(menu.main_list.visible)
	menu.main_list.get_child(1).pressed.emit()
	_press(menu, "ui_left")
	assert_true(menu.main_list.visible, "the car park is left of the first level")


func test_arrow_keys_reach_every_level() -> void:
	var menu := _main_menu()
	menu.show_levels()
	for i in MainMenu.LEVELS.size():
		assert_eq(LevelSelect.last_level, i, "right runs through all of them")
		assert_almost_eq(menu.town._goal, Town.plot_at(i) + Vector3(0, 0, Town.LANE), Vector3.ONE * 0.01)
		_press(menu, "ui_right")
	assert_eq(LevelSelect.last_level, MainMenu.LEVELS.size() - 1, "and stops at the last")
	_press(menu, "ui_up")
	assert_eq(LevelSelect.last_level, 19, "up is the street behind")
	_press(menu, "ui_up")
	_press(menu, "ui_up")
	assert_eq(LevelSelect.last_level, 9)
	_press(menu, "ui_down")
	assert_eq(LevelSelect.last_level, 14)


func test_a_locked_level_keeps_him_out() -> void:
	var menu := _main_menu()
	menu.show_levels()
	menu.level_select.chosen.disconnect(menu.play_level)
	watch_signals(menu.level_select)
	_press(menu, "ui_right")
	assert_eq(LevelSelect.last_level, 1, "he can go and look at it")
	_press(menu, "ui_accept")
	assert_signal_not_emitted(menu.level_select, "chosen")


func test_levels_opens_at_the_next_one_to_play() -> void:
	Progress.finished(0, 1.0)
	LevelSelect.last_level = -1
	_main_menu().show_levels()
	assert_eq(LevelSelect.last_level, 1)


func test_play_offers_the_levels_when_the_next_is_locked() -> void:
	Progress.finished(0, 999.0)
	Progress.finished(1, 999.0)
	var menu := _main_menu()
	menu.main_list.get_child(0).pressed.emit()
	assert_true(menu.level_select.visible, "to go back to one for more stars")


func test_enter_starts_the_level_he_is_at() -> void:
	Progress.finished(0, 1.0)
	var menu := _main_menu()
	menu.show_levels()
	# Or it really would.
	menu.level_select.chosen.disconnect(menu.play_level)
	watch_signals(menu.level_select)
	_press(menu, "ui_right")
	_press(menu, "ui_accept")
	assert_signal_emitted_with_parameters(menu.level_select, "chosen", [MainMenu.LEVELS[1].scene])


func test_click_goes_to_a_level_and_then_in() -> void:
	Progress.finished(0, 1.0)
	var menu := _main_menu()
	menu.show_levels()
	menu.level_select.chosen.disconnect(menu.play_level)
	watch_signals(menu.level_select)
	menu.town.jump()
	for i in 2:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = menu.town.camera.unproject_position(Town.plot_at(1) + Vector3(-12, 0, 0))
		menu.level_select._gui_input(click)
		assert_eq(LevelSelect.last_level, 1)
		assert_signal_emit_count(menu.level_select, "chosen", i)
		menu.town.jump()


func test_every_level_stands_on_its_own_ground() -> void:
	var town: Town = _main_menu().town
	for i in MainMenu.LEVELS.size():
		assert_eq(Town.level_at(Town.plot_at(i)), i, MainMenu.LEVELS[i].name)
		assert_true(ResourceLoader.exists(PlotPicture.PICTURES % PlotPicture.name_of(MainMenu.LEVELS[i])),
				"%s has a picture" % MainMenu.LEVELS[i].name)
	assert_eq(Town.level_at(Town.bay_spot(0)), -1)
	assert_eq(town._names.size(), MainMenu.LEVELS.size())


func test_the_view_fits_the_window() -> void:
	for window: Vector2i in [Vector2i(1152, 648), Vector2i(1920, 1080), Vector2i(3440, 1440), Vector2i(1024, 768)]:
		var viewport: SubViewport = add_child_autofree(SubViewport.new())
		viewport.size = window
		var menu: MainMenu = load(MainMenu.SCENE).instantiate()
		viewport.add_child(menu)
		var room := Rect2(Vector2.ZERO, window)
		for corner: Vector2 in [Vector2.ZERO, Town.BAY * Vector2(1, 4)]:
			var at := Town.BAYS + corner
			assert_true(room.has_point(menu.town.camera.unproject_position(Vector3(at.x, 0, at.y))), "the bays fit in %s" % window)
		menu.show_levels()
		for i in MainMenu.LEVELS.size():
			menu.town.show_level(i)
			menu.town.jump()
			for paint: MeshInstance3D in [menu.town._names[i]] + menu.town._counts[i].get_children():
				if paint.mesh.get_surface_count() == 0:
					continue
				var box := paint.global_transform * paint.get_aabb()
				for corner in 8:
					var at := menu.town.camera.unproject_position(box.get_endpoint(corner))
					assert_true(room.has_point(at), "%s's name fits in %s" % [MainMenu.LEVELS[i].name, window])


func test_every_letter_the_menus_use_has_been_drawn() -> void:
	var words := "CAUGHT SHORT PAUSED CAUGHT! YOU ESCAPED! Press Enter Esc for the main menu 0123456789 < > / ★ more stars to open"
	for level in MainMenu.LEVELS:
		words += level.name
	var font: Font = load("res://assets/fonts/road_paint.ttf")
	for c in words:
		assert_true(c == "?" or RoadLettering._glyph(c) != RoadLettering._glyph("?"), "'%s' is drawn" % c)
		assert_true(font.has_char(c.unicode_at(0)), "'%s' is in the font" % c)


func test_level_list_follows_the_campaign() -> void:
	for i in MainMenu.LEVELS.size():
		var entry: Dictionary = MainMenu.LEVELS[i]
		var level: World = autofree(load(entry.scene).instantiate())
		for err in get_errors():
			if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
				err.handled = true
		var next: String = MainMenu.LEVELS[i + 1].scene if i + 1 < MainMenu.LEVELS.size() else ""
		assert_eq(level.next_level, next, "%s leads to the next in the list" % entry.name)
		assert_not_null(level.get_node_or_null("PauseMenu"), "%s can be paused" % entry.name)


func test_cancel_opens_and_closes_the_pause_menu() -> void:
	var menu := _pause_menu()
	assert_false(menu.visible)
	menu._unhandled_input(_cancel())
	assert_true(menu.visible)
	assert_true(menu.list.get_child(0).has_focus())
	menu._unhandled_input(_cancel())
	assert_false(menu.visible)


func test_pause_menu_pauses_and_resume_unpauses() -> void:
	var menu := _pause_menu()
	menu.pause_game = true
	menu.open()
	var paused := get_tree().paused
	menu.list.get_child(0).pressed.emit()
	assert_true(paused)
	assert_false(get_tree().paused)
	assert_false(menu.visible)


func test_pause_menu_stays_shut_over_an_end_screen() -> void:
	var menu := _pause_menu()
	get_tree().paused = true  # As an end screen leaves it.
	menu._unhandled_input(_cancel())
	get_tree().paused = false
	assert_false(menu.visible)


func test_only_a_moving_mouse_changes_the_focused_button() -> void:
	var menu := _main_menu()
	var play: Button = menu.main_list.get_child(0)
	var quit: Button = menu.main_list.get_child(3)
	var motion := InputEventMouseMotion.new()
	quit.mouse_entered.emit()
	quit.gui_input.emit(motion)
	assert_true(play.has_focus(), "a resting mouse leaves Play focused")
	motion.relative = Vector2(3, 0)
	quit.gui_input.emit(motion)
	assert_true(quit.has_focus(), "moving over Quit focuses it")

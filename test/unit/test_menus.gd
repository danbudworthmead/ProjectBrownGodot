extends GutTest
## The main menu and the pause menu.

const PauseMenuScene := preload("res://scenes/ui/pause_menu.tscn")


func _main_menu() -> MainMenu:
	return add_child_autofree(load(MainMenu.SCENE).instantiate())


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
	assert_false(menu.level_list.visible)
	assert_true(menu.main_list.get_child(0).has_focus())


func test_levels_button_swaps_lists_and_cancel_goes_back() -> void:
	var menu := _main_menu()
	menu.main_list.get_child(1).pressed.emit()
	assert_false(menu.main_list.visible)
	assert_true(menu.level_list.visible)
	assert_true(menu.level_list.get_child(0).has_focus())
	menu._unhandled_input(_cancel())
	assert_true(menu.main_list.visible)
	assert_false(menu.level_list.visible)


func test_cancel_steps_back_from_a_set_to_the_sets() -> void:
	var menu := _main_menu()
	menu.main_list.get_child(1).pressed.emit()
	menu.level_list.get_child(1).pressed.emit()
	assert_true(menu.set_list.get_child(0).has_focus())
	menu._unhandled_input(_cancel())
	assert_false(menu.set_list.visible)
	assert_true(menu.level_list.get_child(1).has_focus(), "on the set he came from")
	menu._unhandled_input(_cancel())
	assert_true(menu.main_list.visible)
	assert_false(menu.level_list.visible)


func test_level_list_follows_the_campaign() -> void:
	var menu := _main_menu()
	assert_eq(menu.level_list.get_child_count(), MainMenu.SETS.size() + 1, "every set, and Back")
	var listed := []
	for i in MainMenu.SETS.size():
		menu.level_list.get_child(i).pressed.emit()
		assert_false(menu.level_list.visible)
		assert_true(menu.set_list.visible)
		var buttons := menu.set_list.get_children().map(func(button): return button.text)
		assert_eq(buttons.pop_back(), "Back")
		assert_eq(buttons.size(), 5, MainMenu.SETS[i])
		listed.append_array(buttons)
	for i in MainMenu.LEVELS.size():
		assert_eq(listed[i], "%d. %s" % [i + 1, MainMenu.LEVELS[i].name])
	for i in MainMenu.LEVELS.size():
		var level: World = autofree(load(MainMenu.LEVELS[i].scene).instantiate())
		for err in get_errors():
			if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
				err.handled = true
		var next: String = MainMenu.LEVELS[i + 1].scene if i + 1 < MainMenu.LEVELS.size() else ""
		assert_eq(level.next_level, next, "%s leads to the next in the list" % MainMenu.LEVELS[i].name)
		assert_not_null(level.get_node_or_null("PauseMenu"), "%s can be paused" % MainMenu.LEVELS[i].name)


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

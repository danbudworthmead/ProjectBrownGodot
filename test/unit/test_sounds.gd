extends GutTest
## The sound tables and files, the volume settings, and who makes a noise when.

const GuardModelScript := preload("res://scenes/characters/guard/guard_model.gd")
const SOUND_DIR := "res://assets/audio/sounds"
const LOOP_DIR := "res://assets/audio/loops"

var _settings_path: String


func before_each() -> void:
	_settings_path = SoundSettings.path
	SoundSettings.path = "user://test_sound.cfg"


func after_each() -> void:
	if FileAccess.file_exists(SoundSettings.path):
		DirAccess.remove_absolute(SoundSettings.path)
	SoundSettings.path = _settings_path
	SoundSettings.apply()


## Which sounds are playing straight from a node, by file name without the variation.
func _sounds_on(node: Node) -> Array[String]:
	var found: Array[String] = []
	for child in node.get_children(true):
		if child is AudioStreamPlayer3D and not child is SoundLoop:
			found.append(child.stream.resource_path.get_file().get_basename().rstrip("0123456789").trim_suffix("_"))
	return found


func _door(path: String, locked := false) -> Node3D:
	var door: Node3D = load(path).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	door.locked = locked
	add_child_autofree(door)
	return door


func _body_at(at: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 2  # Player
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	body.add_child(shape)
	body.position = at
	return add_child_autofree(body)


# -- files ---------------------------------------------------------------------

func test_every_sound_in_the_table_has_its_files_and_no_others_exist() -> void:
	var expected := {}
	for sound in Sounds.SOUNDS:
		for i in Sounds.SOUNDS[sound].n:
			var path: String = Sounds.ONE_SHOT % [sound, i + 1]
			expected[path.get_file()] = true
			assert_true(ResourceLoader.exists(path), path)
	for file in DirAccess.get_files_at(SOUND_DIR):
		if file.get_extension() == "wav":
			assert_true(expected.has(file), "%s isn't in Sounds.SOUNDS" % file)


func test_every_loop_in_the_table_has_its_file_and_no_others_exist() -> void:
	for loop in Sounds.LOOPS:
		assert_true(ResourceLoader.exists(Sounds.LOOP % loop), loop)
	for file in DirAccess.get_files_at(LOOP_DIR):
		if file.get_extension() == "ogg":
			assert_true(Sounds.LOOPS.has(StringName(file.get_basename())), "%s isn't in Sounds.LOOPS" % file)


func test_every_floor_and_guard_has_a_sound() -> void:
	for floor_name in Sounds.FLOORS:
		assert_true(Sounds.SOUNDS.has(Sounds.FLOORS[floor_name]), floor_name)
	for voice in GuardSounds.VOICES.values():
		for words in ["hey", "huh", "hmph", "caught"]:
			assert_true(Sounds.SOUNDS.has(StringName("%s_%s" % [voice, words])), "%s_%s" % [voice, words])


func test_a_songs_stems_are_the_same_length() -> void:
	for song in ["diner", "truck_stop", "night_shift", "banquet_hall", "grand_hotel"]:
		var lengths := []
		for stem in Soundtrack.STEMS:
			lengths.append(load(Soundtrack.SONG % [song, stem]).get_length())
		assert_almost_eq(lengths[1], lengths[0], 0.0005, song)
		assert_almost_eq(lengths[2], lengths[0], 0.0005, song)


# -- settings ------------------------------------------------------------------

func test_volumes_are_kept_and_set_the_buses() -> void:
	assert_eq(SoundSettings.get_volume(&"music"), SoundSettings.DEFAULT)
	SoundSettings.set_volume(&"music", 5)
	assert_eq(SoundSettings.get_volume(&"music"), 5)
	assert_eq(SoundSettings.get_volume(&"effects"), SoundSettings.DEFAULT, "the other one is left alone")
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")), -6.0, 0.01)
	SoundSettings.set_volume(&"music", -3)
	assert_eq(SoundSettings.get_volume(&"music"), 0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "0 is silent")


func test_the_default_volume_is_the_mix_as_made() -> void:
	SoundSettings.apply()
	for bus in SoundSettings.BUSES.values():
		assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)), 0.0, 0.01, bus)


# -- who makes a noise ---------------------------------------------------------

func test_feet_take_turns_and_land_in_step_with_the_legs() -> void:
	for path in ["res://scenes/characters/player/player_model.tscn", ""]:
		var model: Node3D = load(path).instantiate() if path else GuardModelScript.new()
		add_child_autofree(model)
		model.set_physics_process(false)
		var feet: Array[bool] = []
		model.stepped.connect(func(left): feet.append(left))
		for i in 60:
			if path:
				model.animate(Vector3(3, 0, 0), 1 / 60.0)
			else:
				model.animate(Vector3(3, 0, 0), 0.0, GuardModel.State.PATROL, 1 / 60.0)
		assert_between(feet.size(), 3, 5, "steps in a second at 3 m/s")
		for i in range(1, feet.size()):
			assert_ne(feet[i], feet[i - 1], "left, right, left")


func test_a_door_sounds_once_as_it_opens_and_once_as_it_shuts() -> void:
	var door := _door("res://scenes/interactables/door_02.tscn")
	await wait_physics_frames(5)
	assert_eq(_sounds_on(door), [] as Array[String], "quiet until it moves")
	var body := _body_at(Vector3(0.5, 0.9, 0.0))
	await wait_physics_frames(15)
	assert_eq(_sounds_on(door), ["door_open"] as Array[String])
	body.position.z = 10.0
	await wait_until(door.is_shut, 6.0)
	assert_has(_sounds_on(door), "door_shut")


func test_the_front_door_rings_its_bell() -> void:
	var door := _door("res://scenes/interactables/door_01.tscn")
	_body_at(Vector3(0.5, 0.9, 0.0))
	await wait_physics_frames(15)
	assert_has(_sounds_on(door), "door_bell")


func test_a_locked_door_rattles_once_for_each_try_and_clunks_when_unlocked() -> void:
	var door := _door("res://scenes/interactables/door_02.tscn", true)
	for i in 20:
		door.rattle()
	assert_eq(_sounds_on(door), ["door_locked"] as Array[String], "not once a frame")
	door.unlock()
	door.unlock()
	assert_eq(_sounds_on(door).count("door_unlock"), 1)


# -- menus ---------------------------------------------------------------------

func _action(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	return event


func test_both_menus_open_the_volume_settings_and_come_back() -> void:
	var main: MainMenu = add_child_autofree(load(MainMenu.SCENE).instantiate())
	main.main_list.get_child(2).pressed.emit()
	assert_true(main.sound_list.visible)
	assert_false(main.main_list.visible)
	main._unhandled_input(_action("ui_cancel"))
	assert_true(main.main_list.visible)
	assert_false(main.sound_list.visible)

	var pause: PauseMenu = load("res://scenes/ui/pause_menu.tscn").instantiate()
	pause.pause_game = false
	add_child_autofree(pause)
	pause.open()
	pause.show_sound()
	pause._unhandled_input(_action("ui_cancel"))
	assert_true(pause.visible, "Esc goes back a page before it closes the menu")
	assert_true(pause.list.visible)
	pause._unhandled_input(_action("ui_cancel"))
	assert_false(pause.visible)


func test_left_and_right_change_a_volume() -> void:
	var menu := SoundMenu.new()
	add_child_autofree(menu)
	menu.open()
	var button: VolumeButton = menu.get_child(0)
	button._gui_input(_action("ui_left"))
	assert_eq(SoundSettings.get_volume(&"music"), SoundSettings.DEFAULT - 1)
	assert_string_contains(button.text, str(SoundSettings.DEFAULT - 1))
	button._gui_input(_action("ui_right"))
	button._gui_input(_action("ui_right"))
	assert_eq(SoundSettings.get_volume(&"music"), SoundSettings.DEFAULT + 1)

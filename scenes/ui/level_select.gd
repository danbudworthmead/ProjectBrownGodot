class_name LevelSelect extends Control
## Choosing a level: the arrow keys send the commuter up and down the town's streets, and
## Enter sends him in. With the mouse, a click sends him to a level and another sends him in.
##
## This only takes the input. What it looks like is all in Town.

signal chosen(scene: String)
signal closed

## The level he was last at, by its place in MainMenu.LEVELS, so coming back from a level finds
## him outside it. -1 until he's been to one.
static var last_level := -1

## Set by the main menu.
var town: Town

@onready var back_button: Button = %BackButton


func _ready() -> void:
	focus_mode = FOCUS_ALL
	back_button.pressed.connect(_go_back)


func open() -> void:
	show()
	back_button.hide()
	grab_focus()
	if last_level < 0:
		last_level = maxi(Progress.next_up(), 0)
	town.show_level(last_level)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# The keyboard has Esc.
		if event.relative != Vector2.ZERO:
			back_button.show()
		var pointed_at := Town.level_at(town.screen_to_ground(event.position))
		mouse_default_cursor_shape = CURSOR_ARROW if pointed_at < 0 else CURSOR_POINTING_HAND
		return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var clicked := Town.level_at(town.screen_to_ground(event.position))
			if clicked == last_level:
				_choose()
			elif clicked >= 0:
				_go_to(clicked)
		return
	if event.is_action_pressed("ui_accept"):
		_choose()
	elif event.is_action_pressed("ui_left") and last_level == 0:
		# The car park is next door.
		_go_back()
	elif event.is_action_pressed("ui_left", true):
		_go_to(maxi(last_level - 1, 0))
	elif event.is_action_pressed("ui_right", true):
		_go_to(mini(last_level + 1, MainMenu.LEVELS.size() - 1))
	elif event.is_action_pressed("ui_up", true):
		_go_to(_across_from(last_level, -1))
	elif event.is_action_pressed("ui_down", true):
		_go_to(_across_from(last_level, 1))
	else:
		return
	accept_event()


func _go_to(i: int) -> void:
	if i == last_level:
		return
	last_level = i
	Sounds.play(&"ui_move")
	town.show_level(i)


## The level in the same place on the next street up or down, or the same one if there isn't one.
func _across_from(i: int, streets: int) -> int:
	var there := Town.place_of(i) + Vector2i(0, streets)
	for j in MainMenu.LEVELS.size():
		if Town.place_of(j) == there:
			return j
	return i


func _choose() -> void:
	if not Progress.is_open(last_level):
		Sounds.play(&"door_locked")
		town.refuse(last_level)
		return
	Sounds.play(&"ui_select")
	chosen.emit(MainMenu.LEVELS[last_level].scene)


func _go_back() -> void:
	Sounds.play(&"ui_back")
	closed.emit()

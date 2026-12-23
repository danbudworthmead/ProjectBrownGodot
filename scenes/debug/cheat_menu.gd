class_name CheatMenu
extends CanvasLayer
## The cheats, for trying things out: F1 opens it in a level or the main menu, and F1 or Esc
## closes it. It's in base_world and main_menu, and takes itself out of a release build.

## Cheats.ALL_LEVELS was switched, so some levels have opened or locked.
signal locks_changed

const KEY := KEY_F1

## Pause the scene tree while the menu is up. Tests turn this off, because GUT stops too when
## the tree is paused.
@export var pause_game := true

## The level it's in, or null in the main menu.
var world: World

var _was_paused := false
var _focus_before: Control

@onready var list: MenuList = %List


func _ready() -> void:
	hide()
	if not OS.is_debug_build():
		queue_free()
		return
	world = get_parent() as World
	_add_switch("Can't be seen", Cheats.UNSEEN)
	_add_switch("Can't be caught", Cheats.UNCATCHABLE)
	_add_switch("Walk through walls", Cheats.GHOST)
	_add_switch("Run fast", Cheats.FAST)
	_add_switch("All levels open", Cheats.ALL_LEVELS)
	_add_switch("Autopilot", Cheats.AUTOPILOT)
	if world:
		list.add_button("Open every lock", open_locks)
		list.add_button("Win the level", win)
	list.add_button("Close", close, &"ui_back")


func _exit_tree() -> void:
	# The scene can change under it, and the next one shouldn't start paused.
	if visible and pause_game:
		get_tree().paused = _was_paused


func open() -> void:
	if visible:
		return
	_focus_before = get_viewport().gui_get_focus_owner()
	_was_paused = get_tree().paused
	if pause_game:
		get_tree().paused = true
	show()
	list.open()


## Leaves the game as it was, paused or not.
func close() -> void:
	hide()
	if pause_game:
		get_tree().paused = _was_paused
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	_focus_before = null


## Unlocks the level's doors and takes away their keys.
func open_locks() -> void:
	world.cheated = true
	for node in world.find_children("*", "Node3D", true, false):
		if node is KeyPickup:
			node.queue_free()
		elif node.has_method("unlock"):
			node.unlock()
	close()


## Ends the run as if he'd been to the restroom and got back out.
func win() -> void:
	world.cheated = true
	close()
	var pause_menu: PauseMenu = world.get_node_or_null("PauseMenu")
	if pause_menu and pause_menu.visible:
		pause_menu.close()
	world._on_goal_body_entered(world.player)
	world._on_start_body_entered(world.player)


func _add_switch(label: String, cheat: int) -> void:
	var button := list.add_button("", _switch.bind(cheat))
	button.set_meta(&"label", label)
	button.set_meta(&"cheat", cheat)
	_write(button)


func _switch(cheat: int) -> void:
	Cheats.switch(cheat)
	for button: Button in list.get_children():
		if button.has_meta(&"cheat"):
			_write(button)
	if cheat == Cheats.ALL_LEVELS:
		locks_changed.emit()


func _write(button: Button) -> void:
	button.text = "%s: %s" % [button.get_meta(&"label"), "on" if Cheats.is_on(button.get_meta(&"cheat")) else "off"]


## Before the menus under it, which would take the Esc for themselves.
func _input(event: InputEvent) -> void:
	var is_key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY
	if visible and (is_key or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_back")
		close()
	elif is_key:
		get_viewport().set_input_as_handled()
		Sounds.play(&"ui_select")
		open()

class_name VolumeButton
extends Button
## A menu button that sets a volume: left and right turn it down and up, and so does clicking
## left or right of the number.

## "music" or "effects" (see SoundSettings).
var kind: StringName
var label := ""
## Where along the button its left side ends and its right begins, for clicks.
var middle := 0.5


func _ready() -> void:
	_show()


func change(by: int) -> void:
	SoundSettings.set_volume(kind, SoundSettings.get_volume(kind) + by)
	_show()
	# Hear the new volume.
	Sounds.play(&"ui_move")


func _show() -> void:
	text = "%s  <  %d  >" % [label, SoundSettings.get_volume(kind)]


func _gui_input(event: InputEvent) -> void:
	var by := 0
	if event.is_action_pressed("ui_left", true):
		by = -1
	elif event.is_action_pressed("ui_right", true):
		by = 1
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		by = -1 if event.position.x < size.x * middle else 1
	if by != 0:
		accept_event()
		change(by)

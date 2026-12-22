class_name SoundMenu
extends MenuList
## The volume settings, shown in the main menu and the pause menu.

signal closed


func _ready() -> void:
	_add_volume(&"music", "Music")
	_add_volume(&"effects", "Sounds")
	add_button("Back", closed.emit, &"ui_back")
	hide()


func _add_volume(kind: StringName, label: String) -> void:
	var button := VolumeButton.new()
	button.kind = kind
	button.label = label
	add_item(button)

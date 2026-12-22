class_name CameraSwitch
extends Area3D
## The desk the security cameras are watched from. When the player walks up to it he pulls
## the plug: its `cameras` go off for good, and its screens go dark.

signal switched_off

## The cameras this desk runs.
@export var cameras: Array[Node3D] = []

var is_on := true

@onready var _screens: Node3D = $Model/Screens
@onready var _glow: OmniLight3D = $Glow


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func switch_off() -> void:
	if not is_on:
		return
	is_on = false
	_screens.visible = false
	_glow.light_color = SecurityCamera.ALARMED
	_glow.light_energy = 0.5
	for camera in cameras:
		if camera:
			camera.turn_off()
	Sounds.play_at(&"cameras_off", self)
	switched_off.emit()


func _on_body_entered(_body: Node3D) -> void:
	# The collision mask only includes the Player layer, so any body here is the player.
	switch_off()

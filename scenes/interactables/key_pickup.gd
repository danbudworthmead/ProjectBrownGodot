class_name KeyPickup extends Area3D
## A key the player picks up by walking into it. Picking it up unlocks `door` (a door
## scene using door.gd) and removes the key. The model spins and bobs so it reads as a
## pickup from the game camera.

signal picked_up

## The door this key unlocks.
@export var door: Node3D
@export var spin_speed := 1.5
@export var bob_height := 0.06
@export var bob_speed := 2.5

@onready var _model: Node3D = $Model
@onready var _model_rest_y: float = _model.position.y
var _time := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_model.rotate_y(spin_speed * delta)
	_model.position.y = _model_rest_y + sin(_time * bob_speed) * bob_height


func _on_body_entered(_body: Node3D) -> void:
	# The collision mask only includes the Player layer, so any body here is the player.
	if door and door.has_method("unlock"):
		door.unlock()
	picked_up.emit()
	queue_free()

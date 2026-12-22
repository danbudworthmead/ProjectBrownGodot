@tool
class_name KeyPickup extends Area3D
## A key the player picks up by walking into it. Picking it up unlocks `door` (a door
## scene using door.gd) and removes the key. The model spins and bobs so it reads as a
## pickup from the game camera.
##
## Its fob is the door's lock mark (LockMark): the same shape in the same colour as the
## door's window, and its glow is that colour too, so the player can see which door it
## opens. A door without a mark gets the first preset, the red circle.
##
## A @tool script so the fob shows in the editor. Spinning and pickup only run in game.

signal picked_up

## Size of the fob in the key model's own units (the model is scaled up in the scene),
## and where it hangs: under the eyelet at the top of the old paddle.
const FOB_SIZE := 0.25
const FOB_CENTRE := Vector3(0, 0.145, 0)

## The door this key unlocks. Its lock mark is the key's fob.
@export var door: Node3D:
	set(value):
		door = value
		if is_node_ready():
			_build_fob()
@export var spin_speed := 1.5
@export var bob_height := 0.06
@export var bob_speed := 2.5

@onready var _model: Node3D = $Model
@onready var _glow: OmniLight3D = $Glow
@onready var _model_rest_y: float = _model.position.y
var _time := 0.0
var _fob: LockMark


func _ready() -> void:
	_build_fob()
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	LightSwitch.never_dark(self)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_model.rotate_y(spin_speed * delta)
	_model.position.y = _model_rest_y + sin(_time * bob_speed) * bob_height


## The shape and colour of the lock this key opens: the door's, or the first preset.
func get_mark() -> Array:
	if door and "mark_shape" in door and door.mark_shape != LockMark.Shape.NONE:
		return [door.mark_shape, door.mark_colour]
	return LockMark.PRESETS[0]


func _build_fob() -> void:
	if _fob:
		_fob.free()
	var mark := get_mark()
	_fob = LockMark.new()
	_fob.name = "Fob"
	_fob.shape = mark[0]
	_fob.colour = mark[1]
	_fob.size = FOB_SIZE
	_fob.thickness = 0.03
	_fob.position = FOB_CENTRE
	_model.add_child(_fob, false, Node.INTERNAL_MODE_BACK)
	_glow.light_color = LockMark.light_colour(mark[1])


func _on_body_entered(_body: Node3D) -> void:
	# The collision mask only includes the Player layer, so any body here is the player.
	if door and door.has_method("unlock"):
		door.unlock()
	Sounds.play(&"key_pickup")
	picked_up.emit()
	queue_free()

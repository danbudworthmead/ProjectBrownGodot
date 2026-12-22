@tool
class_name Disguise
extends Area3D
## A rail of uniforms in a hospital. The player changes into one by walking up to it, and
## keeps it on until he changes again. A uniform fools the staff who wear it: a doctor sees
## another doctor, and leaves him alone. Everybody else sees through it.
##
## It doesn't fool anyone who's already after him. He has to lose them first.
##
## The node goes on the floor against a wall, facing -Z into the room.

enum Kind { NONE, COAT, SCRUBS, PORTER }

## Who each uniform fools.
const FOOLS := {
	Kind.COAT: GuardModel.Outfit.DOCTOR,
	Kind.SCRUBS: GuardModel.Outfit.NURSE,
	Kind.PORTER: GuardModel.Outfit.PORTER,
}
const RAILS := {
	Kind.COAT: preload("res://assets/props/hospital/rail_coat.glb"),
	Kind.SCRUBS: preload("res://assets/props/hospital/rail_scrubs.glb"),
	Kind.PORTER: preload("res://assets/props/hospital/rail_porter.glb"),
}
const COLOURS := {
	Kind.COAT: Color("#ffffff"), Kind.SCRUBS: Color("#30e1b9"), Kind.PORTER: Color("#f04f78"),
}

@export var kind := Kind.COAT:
	set(value):
		kind = value
		if is_node_ready():
			_build()

var _rail: Node3D


static func fools(worn: int, outfit: GuardModel.Outfit) -> bool:
	return FOOLS.get(worn, -1) == outfit


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _build() -> void:
	if _rail:
		remove_child(_rail)
		_rail.free()
	_rail = RAILS[kind].instantiate()
	add_child(_rail, false, INTERNAL_MODE_BACK)
	$Glow.light_color = COLOURS[kind]


func _on_body_entered(body: Node3D) -> void:
	# The collision mask only includes the Player layer, so any body here is the player.
	if body.has_method("wear"):
		body.wear(kind)

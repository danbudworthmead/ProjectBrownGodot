extends Node3D
## A bay of scaffolding turns see-through while the player or a guard is under it, since the
## camera looks down on the level and would lose them.

const CLEAR := 0.75
const FADE_SPEED := 4.0
## Half the bay, plus the edge of a person.
const REACH := 1.4
## The camera looks from the south, so boards this high hide what's a little north of them.
const SHIFT := 0.7
## Feet above this are on the boards, not under them.
const BELOW := 1.5

@onready var _meshes := find_children("*", "MeshInstance3D", true, false)


func _process(delta: float) -> void:
	var hiding := false
	for group in [&"player", &"guards"]:
		for someone: Node3D in get_tree().get_nodes_in_group(group):
			var at := to_local(someone.global_position)
			hiding = hiding or (at.y < BELOW and absf(at.x) < REACH and absf(at.z + SHIFT) < REACH)
	for mesh: MeshInstance3D in _meshes:
		mesh.transparency = move_toward(mesh.transparency, CLEAR if hiding else 0.0, FADE_SPEED * delta)

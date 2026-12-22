@tool
class_name PeekWindow
extends Area3D
## A window the player can look through from outside. While he stands at it, the camera
## shows him the whole room behind it, and when he walks away it snaps back to him (see
## FollowCamera).
##
## It goes on the ground at a wall_window, turned the same way, with +Z pointing out of the
## building. It doesn't include the wall. Light spilling onto the ground marks the spot,
## which matters round the back, where the camera can't see the windows themselves. The
## light brightens while he looks in.
##
## Looking is safe: guards don't see through windows, because the wall piece blocks their
## line of sight.

const LIGHT := Color("#ffe9a0")
const LIGHT_IDLE := 0.6
const LIGHT_PEEKING := 0.95
## The light's shape on the ground: it widens away from the wall and fades out.
const LIGHT_NEAR_WIDTH := 1.1
const LIGHT_FAR_WIDTH := 1.9
const LIGHT_START := 0.14
const LIGHT_LENGTH := 1.9
## Above the paving and the red carpet, which are thin layers of their own.
const LIGHT_HEIGHT := 0.024

## The floor of the room behind the window, in world x and z.
@export var room := Rect2()

var _material: StandardMaterial3D
var _peeking := false


func _ready() -> void:
	_build_light()
	set_process(false)
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	var strength := LIGHT_PEEKING if _peeking else LIGHT_IDLE
	_material.albedo_color.a = move_toward(_material.albedo_color.a, strength, delta * 2.0)
	if _material.albedo_color.a == strength:
		set_process(false)


## What the camera has to show: the room, and the player outside the window.
func get_view_bounds() -> AABB:
	var bounds := AABB(Vector3(room.position.x, 0, room.position.y),
			Vector3(room.size.x, FollowCamera.ROOM_HEIGHT, room.size.y))
	return bounds.expand(global_position + global_basis.z * 1.0)


func _on_body_entered(_body: Node3D) -> void:
	_set_peeking(true)


func _on_body_exited(_body: Node3D) -> void:
	_set_peeking(false)


func _set_peeking(peeking: bool) -> void:
	_peeking = peeking
	set_process(true)
	if not is_inside_tree():
		return
	var rig: FollowCamera = get_tree().get_first_node_in_group(FollowCamera.GROUP)
	if rig == null:
		return
	if peeking:
		rig.peek(self)
	else:
		rig.stop_peeking(self)


## Built from code as an internal child, so it's never saved with the level.
func _build_light() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	# Rows across it, from the wall outwards: how far along, and how strong. The camera often
	# can't see past the wall to the near end, so most of the fading is at the far one.
	for row in [[0.0, 1.0], [0.55, 0.8], [1.0, 0.0]]:
		var half := lerpf(LIGHT_NEAR_WIDTH, LIGHT_FAR_WIDTH, row[0]) / 2.0
		for side in [-1, 1]:
			points.append(Vector3(side * half, 0, LIGHT_START + LIGHT_LENGTH * row[0]))
			normals.append(Vector3.UP)
			colours.append(Color(1, 1, 1, row[1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.vertex_color_use_as_albedo = true
	_material.albedo_color = Color(LIGHT, LIGHT_IDLE)
	var light := MeshInstance3D.new()
	light.name = "Light"
	light.mesh = mesh
	light.material_override = _material
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position.y = LIGHT_HEIGHT
	add_child(light, false, INTERNAL_MODE_BACK)

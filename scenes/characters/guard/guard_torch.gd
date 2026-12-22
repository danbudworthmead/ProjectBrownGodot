class_name GuardTorch
extends MeshInstance3D
## The light of a guard's torch on the floor, which comes on when he's in the dark or looking
## into it (LightSwitch). It's as much as he can see there, near enough: see
## Guard.can_make_out(). Hung under a guard, it needs nothing setting.

const RAYS := 16
## High enough to go over nothing that would hide the player from him.
const RAY_HEIGHT := 0.6
const HEIGHT := 0.03
const MASK := 1 | 64
const COLOUR := Color("#fbffa8")

var _mesh := ImmediateMesh.new()

@onready var _guard: Node3D = get_parent()


func _ready() -> void:
	mesh = _mesh
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = LightSwitch.NEVER_DARK
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.vertex_color_use_as_albedo = true
	light.albedo_color = COLOUR
	material_override = light
	visible = false


func _physics_process(_delta: float) -> void:
	var ahead: Vector3 = -_guard.global_basis.z * _guard.TORCH_RANGE
	visible = LightSwitch.is_dark_at(_guard, _guard.global_position) \
			or LightSwitch.is_dark_at(_guard, _guard.global_position + ahead * 0.6)
	if visible:
		_draw_light()


func _draw_light() -> void:
	global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var space := get_world_3d().direct_space_state
	var from := _guard.global_position + Vector3(0, RAY_HEIGHT, 0)
	var ends: Array[Vector3] = []
	for i in RAYS + 1:
		var turn := deg_to_rad(lerpf(-1.0, 1.0, i / float(RAYS)) * _guard.TORCH_HALF_VIEW)
		var to: Vector3 = from - _guard.global_basis.z.rotated(Vector3.UP, turn) * _guard.TORCH_RANGE
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, MASK))
		var end: Vector3 = hit.position if hit else to
		ends.append(Vector3(end.x, _guard.global_position.y + HEIGHT, end.z))
	var centre := Vector3(from.x, _guard.global_position.y + HEIGHT, from.z)
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RAYS:
		for corner: Vector3 in [centre, ends[i + 1], ends[i]]:
			_mesh.surface_set_color(Color(1, 1, 1, lerpf(0.75, 0.3, corner.distance_to(centre) / _guard.TORCH_RANGE)))
			_mesh.surface_set_normal(Vector3.UP)
			_mesh.surface_add_vertex(corner)
	_mesh.surface_end()

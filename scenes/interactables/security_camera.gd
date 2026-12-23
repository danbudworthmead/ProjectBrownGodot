@tool
class_name SecurityCamera
extends Node3D
## A camera on a wall that sweeps from side to side. The beam on the floor is exactly what it
## can see. Watch out for it turning amber: stay in the beam for `notice_time` and it goes
## red, sounds the alarm and calls the nearest guards to where you are, for as long as it can
## still see you. It can't catch the player itself, and never sees into a safe zone.
##
## It looks for him at SIGHT_HEIGHT, so anything taller than that hides him: walls, shut
## doors, cubicle partitions and shelves. Desks and glass don't. That's one flat slice of the
## level, which is why the beam can show it truthfully.
##
## The node goes on the floor against a wall, facing -Z into the room. A CameraSwitch turns
## cameras off for good.
##
## A @tool script so the beam shows in the editor. Everything else only runs in game.

## It has just gone red. Sent again each time it loses the player and finds him anew.
signal alarm_raised

enum State { WATCHING, ALARM, OFF }

## Physics layers it can't see through, the same as the guards: Environment, Safezone, Door.
const SIGHT_MASK := 1 | 32 | 64
## Above a desk (0.75 m), below a cubicle partition (1.4 m).
const SIGHT_HEIGHT := 1.2
## Its sight starts this far in front of it, clear of the wall it's on.
const WALL_CLEARANCE := 0.25
const RAYS := 22
## The beam lies above the thickest floor covering (the red carpet, at 19 mm).
const BEAM_HEIGHT := 0.03
## How many times faster suspicion drains away than it builds up.
const FORGET_RATE := 0.6
## In an alarm it calls the guards again this often, with where he is now.
const CALL_TIME := 0.5
const CALM := Color("#4d9be6")
const NOTICING := Color("#f9c22b")
const ALARMED := Color("#e83b3b")

## How far it turns each way from straight ahead, in degrees. 0 stares straight ahead.
@export_range(0, 85) var sweep_degrees := 45.0
## Seconds to sweep from one end to the other and settle there.
@export var sweep_time := 4.0
## Where in its sweep it starts: 0 and 1 are one full there-and-back apart.
@export_range(0, 1) var sweep_start := 0.0
## Half the width of the beam, in degrees.
@export_range(5, 60) var half_view := 20.0:
	set(value):
		half_view = value
		_draw_soon()
@export var view_range := 6.0:
	set(value):
		view_range = value
		_draw_soon()
## Seconds the player has to be in the beam before the alarm goes.
@export var notice_time := 0.7
## How many guards an alarm calls: the nearest ones that aren't chasing already.
@export var guards_called := 1
## How long they look for him before they give up, in seconds. Long enough to walk there.
@export var search_time := 8.0

## The autopilot's training turns this off: nobody's watching, and it takes half the time.
static var draws_beams := true

var state := State.WATCHING
## 0 to 1. The alarm goes at 1.
var suspicion := 0.0
## Which way it's looking, in degrees from straight ahead. Positive is to its left.
var angle := 0.0

var _time := 0.0
var _until_call := 0.0
var _player: Node3D
var _beam: MeshInstance3D
var _mesh := ImmediateMesh.new()
var _material: StandardMaterial3D

@onready var _head: Node3D = $Model/Head
@onready var _lamp: OmniLight3D = $Lamp


func _ready() -> void:
	_time = sweep_start * sweep_time * 2.0
	angle = _sweep_angle()
	_build_beam()
	if Engine.is_editor_hint():
		_draw_soon()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or state == State.OFF:
		return
	step(delta)


## Advances it by delta seconds.
func step(delta: float) -> void:
	# In the dark it's blind (LightSwitch), and its beam goes out.
	_beam.visible = not LightSwitch.is_dark_at(self, global_transform * Vector3(0, 0, -1))
	_lamp.visible = _beam.visible
	var seen := can_see(_find_player())
	suspicion = clampf(suspicion + delta / notice_time * (1.0 if seen else -FORGET_RATE), 0.0, 1.0)
	if state == State.WATCHING:
		if seen and suspicion - delta / notice_time <= 0.0:
			Sounds.play_at(&"camera_notice", self, 1.8)
		if suspicion >= 1.0:
			_raise_alarm()
	elif suspicion <= 0.0:
		state = State.WATCHING
	if state == State.ALARM and seen:
		_until_call -= delta
		if _until_call <= 0.0:
			_until_call = CALL_TIME
			call_guards(_player.global_position)
	_turn(seen, delta)
	if draws_beams:
		_draw()


## Whether a player there is in the beam with nothing tall in the way.
func can_see(player: Node3D) -> bool:
	if state == State.OFF or player == null or Cheats.is_on(Cheats.UNSEEN):
		return false
	if LightSwitch.is_dark_at(self, player.global_position):
		return false
	var to := player.global_position - global_position
	# Standing up on a scaffold, he's over its head.
	if to.y > SIGHT_HEIGHT or to.y < -SIGHT_HEIGHT:
		return false
	to.y = 0.0
	if to.length() > view_range or absf(angle_difference(deg_to_rad(angle), _bearing(to))) > deg_to_rad(half_view):
		return false
	var from := _eye()
	var target := Vector3(player.global_position.x, from.y, player.global_position.z)
	return _cast(from, target).is_empty()


## Sends the nearest guards in this level to have a look at a place.
func call_guards(place: Vector3) -> void:
	var world := _world()
	var guards := get_tree().get_nodes_in_group(&"guards").filter(func(guard):
		return world.is_ancestor_of(guard) and guard.get_alertness() < GuardModel.State.CHASE)
	guards.sort_custom(func(a, b):
		return a.global_position.distance_squared_to(place) < b.global_position.distance_squared_to(place))
	for guard in guards.slice(0, guards_called):
		guard.investigate(place, search_time)


## For good: its light goes out and its head drops.
func turn_off() -> void:
	if state == State.OFF:
		return
	state = State.OFF
	suspicion = 0.0
	_beam.visible = false
	_lamp.visible = false
	create_tween().tween_property(_head, "rotation:x", deg_to_rad(-35.0), 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func is_on() -> bool:
	return state != State.OFF


func _raise_alarm() -> void:
	state = State.ALARM
	_until_call = 0.0
	Sounds.play_at(&"camera_alarm", self, 1.8)
	alarm_raised.emit()


## Follows the player while it can see him, as far as it turns. Otherwise it gets on with
## its sweep, easing back into it.
func _turn(seen: bool, delta: float) -> void:
	var target: float
	if seen:
		var to := _player.global_position - global_position
		target = clampf(rad_to_deg(_bearing(to)), -sweep_degrees, sweep_degrees)
	else:
		if suspicion <= 0.0:
			_time += delta
		target = _sweep_angle()
	angle = move_toward(angle, target, maxf(sweep_degrees * 4.0 / sweep_time, 30.0) * delta)
	_head.rotation.y = deg_to_rad(angle)


## There and back, with a pause at each end.
func _sweep_angle() -> float:
	var t := pingpong(_time / sweep_time, 1.0)
	return lerpf(-sweep_degrees, sweep_degrees, smoothstep(0.12, 0.88, t))


## The turn from straight ahead to a direction in the world, in radians.
func _bearing(to: Vector3) -> float:
	var local := global_basis.inverse() * to
	return atan2(-local.x, -local.z)


func _eye() -> Vector3:
	return global_transform * Vector3(0, SIGHT_HEIGHT, -WALL_CLEARANCE)


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, SIGHT_MASK))


func _find_player() -> Node3D:
	if not is_instance_valid(_player):
		var world := _world()
		for player in get_tree().get_nodes_in_group(&"player"):
			if world.is_ancestor_of(player):
				_player = player
	return _player


## The level this camera is in, or the whole tree in a scene that isn't one.
func _world() -> Node:
	var node: Node = self
	while node and not node is World:
		node = node.get_parent()
	return node if node else get_tree().root


# -- the beam ------------------------------------------------------------------

func _build_beam() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.vertex_color_use_as_albedo = true
	_material.albedo_color = CALM
	_beam = MeshInstance3D.new()
	_beam.name = "Beam"
	_beam.mesh = _mesh
	_beam.material_override = _material
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam, false, INTERNAL_MODE_BACK)


func _draw_soon() -> void:
	if is_node_ready() and Engine.is_editor_hint():
		_draw()


## A fan along the floor, cut short wherever something tall is in the way.
func _draw() -> void:
	var colour := CALM.lerp(NOTICING, minf(suspicion * 3.0, 1.0)) if state == State.WATCHING else ALARMED
	_material.albedo_color = colour
	_lamp.light_color = colour
	var from := _eye()
	var centre := Vector3(0, BEAM_HEIGHT, -WALL_CLEARANCE)
	var ends: Array[Vector3] = []
	for i in RAYS + 1:
		var turn := deg_to_rad(angle + lerpf(-half_view, half_view, i / float(RAYS)))
		var out := Vector3(-sin(turn), 0, -cos(turn)) * view_range
		var reach := 1.0
		if not Engine.is_editor_hint():
			var hit := _cast(from, from + global_basis * (out - Vector3(0, 0, -WALL_CLEARANCE)))
			if hit:
				reach = from.distance_to(hit.position) / (out - Vector3(0, 0, -WALL_CLEARANCE)).length()
		ends.append(centre.lerp(Vector3(out.x, BEAM_HEIGHT, out.z), reach))
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RAYS:
		for corner: Vector3 in [centre, ends[i + 1], ends[i]]:
			# Brighter towards the far edge, where it's easy to blunder into.
			var along := corner.distance_to(centre) / view_range
			_mesh.surface_set_color(Color(1, 1, 1, lerpf(0.2, 0.55, along)))
			_mesh.surface_set_normal(Vector3.UP)
			_mesh.surface_add_vertex(corner)
	_mesh.surface_end()

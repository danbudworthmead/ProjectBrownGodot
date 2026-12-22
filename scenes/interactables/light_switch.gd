@tool
class_name LightSwitch
extends Area3D
## The lever that turns out the lights in a museum's `rooms`. The player pulls it by walking
## up to it. In the dark a guard can only see him by torchlight (see Guard.can_make_out()),
## and a security camera can't see him at all.
##
## It doesn't last. After `dark_time` the nearest guard with nothing better to do comes to
## see about it, and the lights are back on once somebody gets to the lever.
##
## The node goes on the floor against a wall, facing -Z into the room, like a camera.

## The lights have gone off, or come back on.
signal switched(on: bool)

const GROUP := &"light_switches"
## Things on this render layer are never darkened: people, keys and the lever itself.
const NEVER_DARK := 2
const NIGHT := Color("#17132b")
const MURK := 0.965
## The dark stops this far short of the middle of the walls, so their tops stay lit.
const WALL := 0.14
const HEIGHT := 3.0
const FADE_TIME := 0.3
## Where somebody has to be to work the lever: this far in front of it, give or take REACH.
const STAND := 0.7
const REACH := 1.1
## The guard on his way is told again this often, in case he's been distracted.
const CALL_TIME := 1.0
const LIT := Color("#8ff8e2")
const UNLIT := Color("#e83b3b")

## The rooms it lights, in x and z in the world.
@export var rooms: Array[Rect2] = []
## Seconds before somebody comes to put the lights back on.
@export var dark_time := 14.0
## A lever for the same lights on the other side of a door. Pulling either pulls both.
@export var twin: LightSwitch
## How long he has to get to the lever before he's called again, in seconds.
@export var search_time := 12.0

var is_on := true
## Whether it was the twin that was pulled, which then sees to the dark and to the guards.
var follows_twin := false
## Seconds the lights have been off.
var dark_for := 0.0

var _until_call := 0.0
var _decals: Array[Decal] = []

@onready var _lever: Node3D = $Model/Lever
@onready var _glow: OmniLight3D = $Glow


## Whether it's dark at a place in the same world as `node`.
static func is_dark_at(node: Node3D, place: Vector3) -> bool:
	if not node.is_inside_tree():
		return false
	for switch: LightSwitch in node.get_tree().get_nodes_in_group(GROUP):
		if switch.darkens(place) and switch.get_world_3d() == node.get_world_3d():
			return true
	return false


## Keeps everything under a node bright in the dark, so the player can still make it out.
static func never_dark(node: Node) -> void:
	for mesh: VisualInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		mesh.layers = NEVER_DARK


func _ready() -> void:
	never_dark($Model)
	_show()
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	body_entered.connect(_on_body_entered)
	for room in rooms:
		_decals.append(_make_dark(room))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_on or follows_twin:
		return
	step(delta)


## Advances the time in the dark by delta seconds.
func step(delta: float) -> void:
	dark_for += delta
	if dark_for < dark_time:
		return
	var guards := _free_guards()
	for guard in guards:
		if is_in_reach(guard.global_position):
			switch_on()
			return
	_until_call -= delta
	if _until_call <= 0.0 and guards:
		_until_call = CALL_TIME
		guards[0].investigate(stand(), search_time)


func darkens(place: Vector3) -> bool:
	return not is_on and not follows_twin and rooms.any(func(room: Rect2) -> bool: return room.has_point(Vector2(place.x, place.z)))


## Where to stand to work the lever.
func stand() -> Vector3:
	return global_transform * Vector3(0, 0, -STAND)


func is_in_reach(place: Vector3) -> bool:
	var to := place - stand()
	return Vector2(to.x, to.z).length() <= REACH


func switch_off() -> void:
	if not is_on:
		return
	is_on = false
	dark_for = 0.0
	_until_call = 0.0
	if twin:
		twin.follow(false)
	Sounds.play_at(&"lights_off", self, 1.2)
	_changed()


func switch_on() -> void:
	if is_on:
		return
	if follows_twin:
		twin.switch_on()
		return
	is_on = true
	if twin:
		twin.follow(true)
	Sounds.play_at(&"lights_on", self, 1.2)
	_changed()


## Moves the lever because the twin's was.
func follow(on: bool) -> void:
	is_on = on
	follows_twin = not on
	_show()


func _changed() -> void:
	_show()
	for decal in _decals:
		decal.visible = true
		var fade := create_tween()
		fade.tween_property(decal, "albedo_mix", 0.0 if is_on else MURK, FADE_TIME)
		if is_on:
			fade.tween_callback(decal.hide)
	switched.emit(is_on)


func _show() -> void:
	_lever.rotation.x = deg_to_rad(0.0 if is_on else -125.0)
	_glow.light_color = LIT if is_on else UNLIT


## The guards who could come, nearest first.
func _free_guards() -> Array:
	var world := _world()
	var place := stand()
	var guards := get_tree().get_nodes_in_group(&"guards").filter(func(guard):
		return world.is_ancestor_of(guard) and guard.get_alertness() < GuardModel.State.CHASE)
	guards.sort_custom(func(a, b):
		return a.global_position.distance_squared_to(place) < b.global_position.distance_squared_to(place))
	return guards


## The dark in one room: a decal over everything in it.
func _make_dark(room: Rect2) -> Decal:
	var decal := make_shade(room.grow(-WALL), HEIGHT, NIGHT, 0.0)
	decal.top_level = true
	decal.visible = false
	add_child(decal, false, INTERNAL_MODE_BACK)
	return decal


## A box of shade over a rectangle of the ground, covering `murk` of the colours under it.
static func make_shade(area: Rect2, height: float, colour: Color, murk: float) -> Decal:
	var plain := Gradient.new()
	plain.offsets = PackedFloat32Array([0.0])
	plain.colors = PackedColorArray([Color.WHITE])
	var texture := GradientTexture2D.new()
	texture.gradient = plain
	# The outside half pixel blends into nothing, so the more pixels the sharper the edge.
	texture.width = 256
	texture.height = 256
	var decal := Decal.new()
	decal.texture_albedo = texture
	decal.modulate = colour
	decal.albedo_mix = murk
	decal.size = Vector3(area.size.x, height + 0.2, area.size.y)
	decal.position = Vector3(area.get_center().x, height / 2, area.get_center().y)
	# The same all the way down, and on the sides of things as well as the tops.
	decal.upper_fade = 0.0
	decal.lower_fade = 0.0
	decal.normal_fade = 0.0
	decal.cull_mask = 0xFFFFF & ~NEVER_DARK
	return decal


## The level this is in, or the whole tree in a scene that isn't one.
func _world() -> Node:
	var node: Node = self
	while node and not node is World:
		node = node.get_parent()
	return node if node else get_tree().root


func _on_body_entered(_body: Node3D) -> void:
	# The collision mask only includes the Player layer, so any body here is the player.
	switch_off()

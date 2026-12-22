@tool
extends Node3D
## A swing door that the player and guards push through.
##
## The panel (PhysicsDoor) is an AnimatableBody3D turned from code, not a physics
## body on a hinge: the old rigid-body door was flung open by the characters, could be
## shoved past its hinge limit into the wall, and wobbled for a second when it shut.
## Now each frame the door works out how far open it must be to clear everyone in the
## doorway (as if they had pushed it), swings away from whoever comes through first,
## stays put while the doorway is occupied, and eases shut once it has been clear for
## close_delay seconds.
##
## Characters don't collide with doors (their masks leave out the door layers), so the
## door never blocks anyone; but the panel is on the Door layer, which guards' line of
## sight checks, so a closed door hides the player.
##
## A locked door can carry a lock mark (mark_shape, mark_colour): its panel takes the
## colour, its window becomes the shape, lit, and a glow of the colour spills round it
## while it's locked. The key that opens it hangs the same mark (key_pickup.gd).
##
## A @tool script so the mark shows in the editor. Everything else only runs in game.


## Size and position (in the door's own space) of the invisible wall that fills the
## doorway while the door is locked. Matches the closed door panel in door_base.tscn.
const LOCK_BLOCKER_SIZE := Vector3(0.95, 2.0, 0.12)
const LOCK_BLOCKER_OFFSET := Vector3(0.5, 1.0, 0.0)
## The Door physics layer (see project.godot), which guards' line of sight checks.
const DOOR_LAYER := 7
## Radius used for a body whose collision shape the door can't measure.
const DEFAULT_BODY_RADIUS := 0.3
## Below this many degrees open the door counts as shut, and may next swing either way.
const SHUT_ANGLE := 0.5
## A body this many degrees in front of the panel still counts as pushing it.
const PUSH_SIDE_TOLERANCE := 5.0
## The fastest the panel moves to keep clear of someone pushing it, in degrees per second.
const PUSH_MAX_SPEED := 720.0
## Leave a locked door alone for this many seconds and it rattles again when tried.
const RATTLE_REST := 0.5

## The panel, turned about its own origin (the hinge) around Y.
@export var physics_door: Node3D
## Bodies in here can push the door, and keep it from closing.
@export var door_area: Area3D
## A glass door doesn't hide what's behind it: its panel leaves the Door layer, which
## is the layer guards' line of sight checks.
@export var see_through := false:
	set(value):
		see_through = value
		if is_node_ready() and not Engine.is_editor_hint():
			_apply_see_through()
## A locked door stays shut until unlock() is called, for example by a KeyPickup.
@export var locked := false:
	set(value):
		locked = value
		if is_node_ready():
			if not Engine.is_editor_hint():
				_apply_lock()
			_update_glow()

@export_group("Lock mark")
## The shape on this door and on the key that opens it. NONE for a plain door.
@export var mark_shape := LockMark.Shape.NONE:
	set(value):
		mark_shape = value
		if is_node_ready():
			_apply_mark()
## The colour of this door's panel and mark, and of its key's fob.
@export var mark_colour := Color.WHITE:
	set(value):
		mark_colour = value
		if is_node_ready():
			_apply_mark()
## The panel's glass window, which the mark replaces. Its centre is where the mark goes.
@export var window: MeshInstance3D

@export_group("Swing")
## Distance from the hinge to the far edge of the panel, in metres.
@export var panel_length := 0.86
## Half the panel's thickness plus a little room, in metres.
@export var panel_clearance := 0.12
## How far the door opens each way, in degrees. Past about 85 it goes into the wall.
@export_range(10.0, 89.0) var max_open_degrees := 80.0
## How far past the pushing body the door swings, in degrees, so the panel leads the
## body instead of scraping along it.
@export var push_lead_degrees := 20.0
## Opening eases towards its target at this rate per second (higher is snappier)...
@export var open_rate := 10.0
## ...but never slower than this, in degrees per second.
@export var open_min_speed := 90.0
## Seconds the doorway has to be clear before the door starts to close.
@export var close_delay := 0.6
## Closing eases shut at this rate per second, like a door closer...
@export var close_rate := 3.5
## ...but never slower than this, in degrees per second, so it latches.
@export var close_min_speed := 12.0

var _lock_blocker: StaticBody3D
## How far open the door is, in degrees, towards _side.
var _open := 0.0
## How far open the door is heading, in degrees.
var _target := 0.0
## Which way the door swings: +1 turns the panel's far edge towards -Z (away from a
## body on the +Z side), -1 the other way.
var _side := 1.0
var _clear_time := 0.0
## When someone was last pushing on the locked door, in seconds.
var _tried_at := -INF
## Nodes _apply_mark() added, so it can take them away again. Never saved.
var _mark_nodes: Array[Node] = []
var _glow: OmniLight3D


func _ready() -> void:
	_apply_mark()
	if Engine.is_editor_hint():
		return
	_apply_see_through()
	_apply_lock()
	_apply_angle()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if locked:
		_open = 0.0
		_target = 0.0
		_apply_angle()
		return

	var bodies := door_area.get_overlapping_bodies()
	if _open < SHUT_ANGLE:
		_pick_side(bodies)
	var need := _push_angle(bodies, _side)
	if need > 0.0:
		_target = minf(maxf(_target, need + push_lead_degrees), max_open_degrees)

	if bodies.is_empty():
		_clear_time += delta
		if _clear_time >= close_delay:
			_target = 0.0
	else:
		_clear_time = 0.0

	var was_shut := is_shut()
	var opening := _target > _open
	var rate := open_rate if opening else close_rate
	var min_speed := open_min_speed if opening else close_min_speed
	var speed := maxf(min_speed, rate * absf(_target - _open))
	_open = move_toward(_open, _target, speed * delta)
	# Keep ahead of a body that is pushing the panel, quickly but without a jump.
	if need > _open:
		_open = move_toward(_open, need, PUSH_MAX_SPEED * delta)
	_open = clampf(_open, 0.0, max_open_degrees)
	if is_shut() != was_shut:
		_sound_swing()
	_apply_angle()


func unlock() -> void:
	if locked:
		Sounds.play_at(&"door_unlock", self)
	locked = false


## Someone's trying the door while it's locked. Called for as long as they push on it.
func rattle() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now > _tried_at + RATTLE_REST:
		Sounds.play_at(&"door_locked", self)
	_tried_at = now


## How far the door is open, in degrees: positive when the far edge has swung towards
## -Z, negative towards +Z.
func get_open_angle() -> float:
	return _open * _side


func is_shut() -> bool:
	return _open < SHUT_ANGLE


func _sound_swing() -> void:
	Sounds.play_at(&"door_shut" if is_shut() else &"door_open", self)
	# The glass door is the front door, with a bell over it.
	if see_through and not is_shut():
		Sounds.play_at(&"door_bell", self, 2.0)


## While the door is shut it swings away from whoever needs it open most.
func _pick_side(bodies: Array[Node3D]) -> void:
	var forward := _push_angle(bodies, 1.0)
	var back := _push_angle(bodies, -1.0)
	if forward > 0.0 or back > 0.0:
		_side = 1.0 if forward >= back else -1.0


## The smallest opening, in degrees towards `side`, that keeps the panel clear of every
## body pushing it that way, as though they had pushed it there. 0 if nobody is.
func _push_angle(bodies: Array[Node3D], side: float) -> float:
	# How far open the panel is towards `side` right now.
	var current := _open if side == _side else 0.0
	var need := 0.0
	for body in bodies:
		var p := to_local(body.global_position) - physics_door.position
		# In the swing's own 2D frame: x along the shut panel from the hinge, y the way
		# the far edge moves as the door opens.
		var c := Vector2(p.x, -side * p.z)
		var reach := _body_radius(body) + panel_clearance
		var distance := c.length()
		if distance >= panel_length + reach:
			continue  # Past the end of the panel.
		var bearing := rad_to_deg(atan2(c.y, c.x))
		if bearing > current + PUSH_SIDE_TOLERANCE:
			continue  # In front of the panel, so not pushing it this way.
		var angle := 90.0
		if distance > reach:
			angle = bearing + rad_to_deg(asin(reach / distance))
		need = maxf(need, angle)
	return clampf(need, 0.0, max_open_degrees)


func _body_radius(body: Node3D) -> float:
	for child in body.get_children():
		if child is CollisionShape3D and child.shape != null:
			var shape: Shape3D = child.shape
			if shape is CapsuleShape3D or shape is CylinderShape3D or shape is SphereShape3D:
				return shape.radius
			if shape is BoxShape3D:
				return maxf(shape.size.x, shape.size.z) * 0.5
	return DEFAULT_BODY_RADIUS


func _apply_angle() -> void:
	physics_door.rotation.y = deg_to_rad(_open * _side)


func _apply_see_through() -> void:
	(physics_door as CollisionObject3D).set_collision_layer_value(DOOR_LAYER, not see_through)


func _apply_lock() -> void:
	# The player's mask doesn't include the door layers (doors are pushed by characters,
	# not the other way round), so a shut panel alone wouldn't stop anyone. While locked,
	# an Environment-layer box fills the doorway as well.
	if locked and _lock_blocker == null:
		_lock_blocker = StaticBody3D.new()
		_lock_blocker.name = "LockBlocker"
		_lock_blocker.add_to_group(PlayerSounds.LOCK_BLOCKERS)
		_lock_blocker.collision_layer = 1  # Environment
		_lock_blocker.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = LOCK_BLOCKER_SIZE
		shape.shape = box
		_lock_blocker.add_child(shape)
		_lock_blocker.position = LOCK_BLOCKER_OFFSET
		add_child(_lock_blocker)
	elif not locked and _lock_blocker != null:
		_lock_blocker.queue_free()
		_lock_blocker = null


## Colours the panel, swaps the window for the mark and adds the glow, or undoes all
## that for a plain door.
func _apply_mark() -> void:
	for node in _mark_nodes:
		node.free()
	_mark_nodes.clear()
	_glow = null
	var marked := mark_shape != LockMark.Shape.NONE
	if window:
		window.visible = not marked
	var panel_material: Material = null
	for mesh in _panel_meshes():
		if marked:
			panel_material = _tinted(mesh)
		mesh.material_override = panel_material
	if not marked:
		return

	# Where the window sits on the panel, worked out from the transforms so it also
	# works before the door is in the tree.
	var at := Transform3D(Basis(), Vector3(0.5, 1.37, 0))
	if window:
		at = Transform3D()
		var node: Node = window
		while node != physics_door and node is Node3D:
			at = node.transform * at
			node = node.get_parent()
		# Fill the window's hole in the panel, so only the shape shows.
		var cover := MeshInstance3D.new()
		cover.name = "WindowCover"
		var box := BoxMesh.new()
		box.size = window.get_aabb().size + Vector3(0.02, 0.02, 0.02)
		cover.mesh = box
		cover.material_override = panel_material
		cover.transform = at
		_add_mark_node(physics_door, cover)

	var mark := LockMark.new()
	mark.name = "Mark"
	mark.shape = mark_shape
	mark.colour = mark_colour
	mark.size = 0.46
	# Deeper than the panel, so the shape shows on both faces.
	mark.thickness = 0.16
	mark.position = at.origin
	_add_mark_node(physics_door, mark)

	# A glow of the colour while locked, so the door reads from above even edge on.
	_glow = OmniLight3D.new()
	_glow.name = "LockGlow"
	_glow.light_color = LockMark.light_colour(mark_colour)
	_glow.light_energy = 1.2
	_glow.omni_range = 1.8
	_glow.position = physics_door.position + at.origin
	_add_mark_node(self, _glow)
	_update_glow()


func _update_glow() -> void:
	if _glow:
		_glow.visible = locked


func _add_mark_node(parent: Node, node: Node) -> void:
	parent.add_child(node, false, Node.INTERNAL_MODE_BACK)
	_mark_nodes.append(node)


## The panel's own meshes: the MeshInstance3D children of PhysicsDoor.
func _panel_meshes() -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	if physics_door == null:
		return meshes
	for child in physics_door.get_children():
		if child is MeshInstance3D and not _mark_nodes.has(child):
			meshes.append(child)
	return meshes


## The mesh's own material, painted in the mark's colour (a little darker, so the
## mark's rim stands out against it).
func _tinted(mesh: MeshInstance3D) -> Material:
	var source: Material = mesh.mesh.surface_get_material(0) if mesh.mesh else null
	var material: StandardMaterial3D = source.duplicate() if source is StandardMaterial3D else StandardMaterial3D.new()
	material.albedo_color = mark_colour.darkened(0.3)
	return material

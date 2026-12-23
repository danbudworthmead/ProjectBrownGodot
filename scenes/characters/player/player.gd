extends CharacterBody3D


## He's gone into a pit.
signal fell
## He's changed into another uniform (a Disguise.Kind).
signal changed(kind: int)


@export var SPEED: float
const JUMP_VELOCITY = 4.5

## Seconds he flounders in a pit before he climbs out, and how fast he sinks meanwhile.
const FALL_TIME := 0.9
const SINK_SPEED := 0.6
## Ground counts as safe to climb back to if there's more of it this far away on every side.
const SAFE_MARGIN := 0.5

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

## The last solid ground he stood on, well away from any edge.
var _safe_spot: Vector3
## Seconds left in the pit he's in, or 0.
var _sinking := 0.0

## The uniform he's in: a Disguise.Kind. It fools the staff who wear the same.
var disguise := Disguise.Kind.NONE

## Walking through walls (Cheats.GHOST).
var _is_ghost := false


func _ready() -> void:
	_safe_spot = global_position


func _physics_process(delta):
	if _sinking > 0.0:
		_sink(delta)
		return
	if _is_ghost != Cheats.is_on(Cheats.GHOST):
		_is_ghost = not _is_ghost
		if not _is_ghost and not _is_solid_ground():
			# Over a pit or off the edge of the level.
			global_position = _safe_spot
			reset_physics_interpolation()

	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir = Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := SPEED * (Cheats.SPEED_UP if Cheats.is_on(Cheats.FAST) else 1.0)
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	if _is_ghost:
		velocity.y = 0.0
		global_position += velocity * delta
		return

	move_and_slide()
	
	for col_idx in get_slide_collision_count():
		var col := get_slide_collision(col_idx)
		if col.get_collider() is RigidBody3D:
			col.get_collider().apply_central_impulse(-col.get_normal() * 0.3)
			col.get_collider().apply_impulse(-col.get_normal() * 0.01, col.get_position())

	if is_on_floor() and _is_solid_ground():
		_safe_spot = global_position


## He's fallen in a pit. He sinks for a moment, then he's back on the ground he fell from.
func fall_in() -> void:
	if _sinking > 0.0 or _is_ghost:
		return
	_sinking = FALL_TIME
	Sounds.play_at(&"splash", self, 0.5)
	fell.emit()


## Changes into a uniform.
func wear(kind: Disguise.Kind) -> void:
	if disguise == kind:
		return
	disguise = kind
	$PlayerModel.wear(kind)
	Sounds.play_at(&"change_clothes", self)
	changed.emit(kind)


func is_sinking() -> bool:
	return _sinking > 0.0


func _sink(delta: float) -> void:
	velocity = Vector3.ZERO
	global_position.y -= SINK_SPEED * delta
	_sinking = maxf(_sinking - delta, 0.0)
	if _sinking == 0.0:
		global_position = _safe_spot
		reset_physics_interpolation()


## Whether there's still ground under him half a metre each way, none of it a platform.
func _is_solid_ground() -> bool:
	var space := get_world_3d().direct_space_state
	for side: Vector3 in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var from := global_position + side * SAFE_MARGIN + Vector3(0, 0.5, 0)
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.8, 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.collider is AnimatableBody3D:
			return false
	return true

extends Node3D


## Size and position (in the door's own space) of the invisible wall that fills the
## doorway while the door is locked. Matches the closed door panel in door_base.tscn.
const LOCK_BLOCKER_SIZE := Vector3(0.95, 2.0, 0.12)
const LOCK_BLOCKER_OFFSET := Vector3(0.5, 1.0, 0.0)

@export var hinge: HingeJoint3D
@export var physics_door: PhysicsBody3D
@export var door_area: Area3D
@export var door_weight: float
## A locked door stays shut until unlock() is called, for example by a KeyPickup.
@export var locked := false:
	set(value):
		locked = value
		if is_node_ready():
			_apply_lock()

var _lock_blocker: StaticBody3D


func _ready() -> void:
	_apply_lock()


func _physics_process(delta: float) -> void:
	hinge.set("motor/enable", door_area.has_overlapping_bodies() == false)

	var vel = physics_door.rotation_degrees.y
	var new_vel = move_toward(hinge.get("motor/target_velocity"), vel, delta * door_weight)
	hinge.set("motor/target_velocity", new_vel)


func unlock() -> void:
	locked = false


func _apply_lock() -> void:
	# The player's mask doesn't include the door layers (the door is pushed by the
	# player, not the other way round), so freezing the panel alone wouldn't stop
	# anyone. While locked, an Environment-layer box fills the doorway as well.
	physics_door.freeze = locked
	if locked and _lock_blocker == null:
		_lock_blocker = StaticBody3D.new()
		_lock_blocker.name = "LockBlocker"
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


func _on_door_area_body_exited(_body: Node3D) -> void:
	hinge.set("motor/enable", true)
	hinge.set("motor/target_velocity", 0)
	pass

extends Node3D


@export var hinge: HingeJoint3D
@export var physics_door: PhysicsBody3D
@export var door_area: Area3D
@export var door_weight: float


func _physics_process(delta: float) -> void:
	hinge.set("motor/enable", door_area.has_overlapping_bodies() == false)
	
	var vel = physics_door.rotation_degrees.y
	var new_vel = move_toward(hinge.get("motor/target_velocity"), vel, delta * door_weight)
	hinge.set("motor/target_velocity", new_vel)
	print(hinge.get("motor/target_velocity"), hinge.get("motor/enable"))


func _on_door_area_body_exited(_body: Node3D) -> void:
	hinge.set("motor/enable", true)
	hinge.set("motor/target_velocity", 0)
	pass

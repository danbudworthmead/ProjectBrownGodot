extends CharacterBody3D

@export var speed: float

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@export var walk_path: Node

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var map_ready = false
var node_index = 0

func _ready():
	if walk_path == null:
		return
	
	update_target_position(0)
	await get_tree().create_timer(0.1).timeout  # Wait for a short time
	map_ready = true  # Set map_ready to true after waiting

func _physics_process(delta):
	if map_ready:  # Only execute if map is ready
		update_target_position(node_index)
		
		if agent.target_position != global_position:
			look_at(agent.target_position)
		
		rotation.x = 0
		rotation.z = 0
		
		var dist = global_position.distance_to(agent.target_position)
		if dist > 0.5:
			var current_location = global_position
			var next_location = agent.get_next_path_position()
			next_location.y = global_position.y
			var new_velocity = (next_location - current_location).normalized() * speed
			velocity = velocity.move_toward(new_velocity, .25)
		else:
			update_target_position(node_index + 1)
	
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	move_and_slide()


func update_target_position(new_index: int) -> void:
	node_index = (new_index) % walk_path.get_child_count()
	var new_pos = (walk_path.get_child(node_index) as Node3D).global_position
	new_pos.y = global_position.y
	agent.target_position = new_pos


func raycast_down(from_position: Vector3, max_distance: float) -> Dictionary:
	var space_state = get_world_3d().direct_space_state
	var params = PhysicsRayQueryParameters3D.create(from_position, from_position + Vector3.DOWN * max_distance)
	var raycast_result = space_state.intersect_ray(params)
	
	return raycast_result  # This will contain information about what the ray hit

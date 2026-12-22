class_name Player extends CharacterBody3D


## Emitted once, when the guard gets within catch_distance of a player it can see.
signal caught_player(body: Node3D)


@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var ray_to_player: RayCast3D = $RayToPlayer


@export var patrol_path: Node
@export var speed: float
@export var turn_speed: float
@export var player: Node3D
## How close, measured along the ground, the guard has to get to a player it can see to catch them.
@export var catch_distance: float = 1.0
## Which member of staff this guard looks like. Only changes the model, not the behaviour.
@export var outfit := GuardModel.Outfit.WAITER:
	set(value):
		outfit = value
		var model := get_node_or_null("Model")
		if model:
			model.outfit = value


var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var player_in_area := false
var can_see_player := false
var patrol_path_index = 0
var has_caught_player := false


func _physics_process(delta):
	update_can_see_player()
	check_caught_player()

	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	update_velocity(delta)
	
	move_and_slide()


func update_velocity(delta: float) -> void:
	if agent.target_position != global_position:
		look_at(agent.target_position)
	
	rotation.x = 0
	rotation.z = 0
	
	var dist = agent.distance_to_target()
	if dist > 0.1:
		var current_location = global_position
		var next_location = agent.get_next_path_position()
		next_location.y = global_position.y
		var new_velocity = (next_location - current_location).normalized() * speed
		velocity = velocity.move_toward(new_velocity, delta * turn_speed)
	else:
		velocity = velocity.move_toward(Vector3.ZERO, delta * turn_speed)


func chase_player() -> Vector3:
	set_target_position(player.global_position)
	return player.global_position


func follow_path() -> void:
	patrol_path_index = (patrol_path_index) % patrol_path.get_child_count()
	var patrol_node = patrol_path.get_child(patrol_path_index)
	
	var new_position = patrol_node.global_position
	var distance_remaining = set_target_position(new_position)
	if distance_remaining < 1.0:
		patrol_path_index += 1


# return the distance squared to the target
func set_target_position(target_position: Vector3) -> float:
	var new_pos = target_position
	new_pos.y = global_position.y
	agent.target_position = new_pos
	return agent.distance_to_target()


## Someone else (a security camera) has seen the player there: go and look, for up to
## `seconds`. It works through the behaviour tree's Alert sequence, as if he'd lost sight of the
## player there himself. A guard who can see the player has better things to do.
func investigate(place: Vector3, seconds: float) -> void:
	if can_see_player or has_caught_player:
		return
	var blackboard: Blackboard = $BeehaveTree.blackboard
	blackboard.set_value("last_known_player_location", place)
	blackboard.set_value("search_time", seconds)


func update_can_see_player() -> void:
	if player_in_area == false:
		can_see_player = false
		return
	
	# The ray only collides with walls, safe zones and door panels: if it hits
	# anything, our view of the player is blocked.
	
	var ray_target_position := player.global_position
	# ray_target_position.y = ray_to_player.global_position.y
	ray_to_player.target_position = to_local(ray_target_position)
	
	can_see_player = ray_to_player.is_colliding() == false


## How alert the guard is, for his model to act out: chasing a player he can see,
## searching where he last saw one (the behaviour tree's Alert sequence), or patrolling.
func get_alertness() -> GuardModel.State:
	if has_caught_player:
		return GuardModel.State.CAUGHT
	if can_see_player:
		return GuardModel.State.CHASE
	var tree := get_node_or_null("BeehaveTree")
	if tree and tree.blackboard.has_value("last_known_player_location"):
		return GuardModel.State.SEARCH
	return GuardModel.State.PATROL


# A player the guard can't see (behind a wall or inside a safe zone) can't be caught,
# however close they are.
func check_caught_player() -> void:
	if has_caught_player or not can_see_player:
		return
	var offset := player.global_position - global_position
	offset.y = 0
	if offset.length() <= catch_distance:
		has_caught_player = true
		caught_player.emit(player)


func _on_vision_area_body_entered(body: Node3D) -> void:
	player = body
	player_in_area = true


func _on_vision_area_body_exited(_body: Node3D) -> void:
	player = null
	player_in_area = false

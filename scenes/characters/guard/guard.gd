class_name Player extends CharacterBody3D


## Emitted once, when the guard gets within catch_distance of a player it can see.
signal caught_player(body: Node3D)
## Emitted when the guard first sees the player in a uniform like his own, and thinks nothing of it.
signal greeted


## How far a guard sees by torchlight in a room where the lights are out (LightSwitch), in
## metres, and half the width of the beam, in degrees.
const TORCH_RANGE := 3.2
const TORCH_HALF_VIEW := 28.0
## He notices anyone this close in the dark, whichever way he's facing.
const DARK_REACH := 1.2
## How fast a sentry turns to face the right way once he's back at his post, in radians a second.
const SENTRY_TURN := 5.0


@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var ray_to_player: RayCast3D = $RayToPlayer


## His round, as the children of a node. With only one, he's a sentry: he stands there, facing
## the way it does (-Z), and goes back to it whenever he has nothing better to do.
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
## Whether he's looking at the player and taking him for one of his own.
var is_fooled := false
## The spot he's standing on or going back to, if he's a sentry with nothing better to do.
var post: Node3D


func _physics_process(delta):
	update_can_see_player()
	check_caught_player()

	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	update_velocity(delta)
	
	move_and_slide()


func update_velocity(delta: float) -> void:
	if is_at_post():
		var facing := post.global_rotation.y
		rotation = Vector3(0, rotate_toward(rotation.y, facing, SENTRY_TURN * delta), 0)
		velocity = velocity.move_toward(Vector3.ZERO, delta * turn_speed)
		return
	if agent.target_position != global_position:
		look_at(agent.target_position)
	
	rotation.x = 0
	rotation.z = 0
	
	var dist = agent.distance_to_target()
	if dist > 0.1:
		var current_location = global_position
		var next_location = MovingPlatform.way_round(self, agent.get_next_path_position())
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
	if patrol_path.get_child_count() == 1:
		post = patrol_node
	elif distance_remaining < 1.0:
		patrol_path_index += 1


## Whether he's a sentry, standing where he should be.
func is_at_post() -> bool:
	if post == null:
		return false
	var offset := post.global_position - global_position
	return Vector2(offset.x, offset.z).length() < 0.2


# return the distance squared to the target
func set_target_position(target_position: Vector3) -> float:
	post = null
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
	if player_in_area == false or Cheats.is_on(Cheats.UNSEEN):
		can_see_player = false
		is_fooled = false
		return
	
	# The ray only collides with walls, safe zones and door panels: if it hits
	# anything, our view of the player is blocked.
	
	var ray_target_position := player.global_position
	# ray_target_position.y = ray_to_player.global_position.y
	ray_to_player.target_position = to_local(ray_target_position)
	
	var in_view := ray_to_player.is_colliding() == false and can_make_out(player.global_position)
	# A uniform doesn't help once he's given chase, until he loses the player.
	var was_fooled := is_fooled
	is_fooled = in_view and not can_see_player and is_taken_in()
	can_see_player = in_view and not is_fooled
	if is_fooled and not was_fooled:
		greeted.emit()


## Whether there's light enough to see someone at a place: always, unless the lights are out
## there and he's not in the torchlight.
func can_make_out(place: Vector3) -> bool:
	if not LightSwitch.is_dark_at(self, place):
		return true
	var to := to_local(place)
	to.y = 0
	return to.length() <= DARK_REACH or (to.length() <= TORCH_RANGE
			and absf(atan2(to.x, -to.z)) <= deg_to_rad(TORCH_HALF_VIEW))


## Whether the player is dressed like this guard.
func is_taken_in() -> bool:
	return "disguise" in player and Disguise.fools(player.disguise, outfit)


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
	if has_caught_player or not can_see_player or Cheats.is_on(Cheats.UNCATCHABLE):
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

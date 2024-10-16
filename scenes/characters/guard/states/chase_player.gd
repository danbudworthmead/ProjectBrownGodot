extends State


@export var player: CharacterBody3D


var finished: bool = false
var node_index = 0


func enter() -> void:
	super.enter()


# returns false if there is no more work left to do
func tick(delta: float) -> bool:
	# check for interruptions
	if super.tick(delta):
		return true
	
	update_target_position()
	
	if agent.target_position != character.global_position:
		character.look_at(agent.target_position)
	
	character.rotation.x = 0
	character.rotation.z = 0
	
	var dist = character.global_position.distance_to(agent.target_position)
	if dist > 0.5:
		var current_location = character.global_position
		var next_location = agent.get_next_path_position()
		next_location.y = character.global_position.y
		var new_velocity = (next_location - current_location).normalized() * character.speed
		character.velocity = character.velocity.move_toward(new_velocity, .25)
	return false


func exit() -> void:
	super.exit()


func update_target_position() -> void:
	var new_pos = player.global_position
	new_pos.y = character.global_position.y
	agent.target_position = new_pos

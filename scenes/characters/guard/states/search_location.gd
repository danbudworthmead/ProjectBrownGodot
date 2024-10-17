extends State


func enter() -> void:
	super.enter()


func tick(delta: float) -> bool:
	# check for interruptions
	if super.tick(delta):
		return true
	
	var dist = character.global_position.distance_to(agent.get_final_position())
	if dist > 0.5:
		var current_location = character.global_position
		var next_location = agent.get_next_path_position()
		next_location.y = character.global_position.y
		var new_velocity = (next_location - current_location).normalized() * character.speed
		character.velocity = character.velocity.move_toward(new_velocity, .25)
		return false
	character.velocity = Vector3.ZERO
	return true


func exit() -> void:
	print(character.global_position.distance_to(agent.get_final_position()))
	super.exit()

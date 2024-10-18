extends ActionLeaf


func tick(actor: Node, blackboard: Blackboard) -> int:
	if actor.can_see_player:
		return SUCCESS
	
	var pos = blackboard.get_value("last_known_player_location", Vector3.ZERO)
	var distance_squared = actor.set_target_position(pos)
	if distance_squared < 0.1:
		return SUCCESS
	return RUNNING

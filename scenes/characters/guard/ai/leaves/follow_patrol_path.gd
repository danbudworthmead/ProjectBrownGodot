extends ActionLeaf


func tick(actor: Node, blackboard: Blackboard) -> int:
	# Finish when there's something better to do, or the selector would stay on this branch:
	# the player is in sight, or a security camera has called him over (guard.investigate()).
	if actor.can_see_player or blackboard.has_value("last_known_player_location"):
		return SUCCESS
	
	actor.follow_path()
	return RUNNING

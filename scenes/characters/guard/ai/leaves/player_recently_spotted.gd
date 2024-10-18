extends ConditionLeaf


func tick(actor: Node, blackboard: Blackboard) -> int:
	var recently_spotted = blackboard.has_value("last_known_player_location")
	if recently_spotted:
		return SUCCESS
	else:
		return FAILURE

extends ConditionLeaf


func tick(actor, _blackboard) -> int:
	if actor.can_see_player:
		return SUCCESS
	return FAILURE

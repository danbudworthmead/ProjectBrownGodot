extends ActionLeaf


func tick(actor: Node, _blackboard: Blackboard) -> int:
	if actor.can_see_player:
		return SUCCESS
	
	actor.follow_path()
	return RUNNING

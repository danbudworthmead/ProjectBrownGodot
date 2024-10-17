extends ActionLeaf


func tick(actor, _blackboard) -> int:
	actor.chase_player()
	return SUCCESS

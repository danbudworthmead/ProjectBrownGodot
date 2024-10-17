extends ActionLeaf


func tick(actor: Node, _blackboard: Blackboard) -> int:
	actor.follow_path()
	return SUCCESS

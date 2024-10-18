extends ConditionLeaf

@export var key_to_erase: String

func tick(_actor: Node, blackboard: Blackboard) -> int:
	if blackboard.has_value(key_to_erase):
		blackboard.erase_value(key_to_erase)
		return SUCCESS
	return FAILURE

extends ConditionLeaf

@export var key_to_check: String

func tick(_actor: Node, blackboard: Blackboard) -> int:
	return SUCCESS if blackboard.has_value(key_to_check) else FAILURE

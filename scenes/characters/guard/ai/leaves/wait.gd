extends ActionLeaf


@export var time_to_wait: float
@onready var timer := $Timer

func before_run(actor: Node, blackboard: Blackboard) -> void:
	timer.start(time_to_wait)

func tick(actor, _blackboard) -> int:
	if timer.is_stopped():
		return SUCCESS
	
	return FAILURE

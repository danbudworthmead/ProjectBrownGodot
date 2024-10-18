extends ActionLeaf


@onready var give_up_timer = $GiveUpTimer


func before_run(_actor: Node, _blackboard: Blackboard) -> void:
	give_up_timer.start()
	pass


func tick(actor: Node, blackboard: Blackboard) -> int:
	if actor.can_see_player or give_up_timer.is_stopped():
		return SUCCESS
	
	var pos = blackboard.get_value("last_known_player_location", Vector3.ZERO)
	var distance_squared = actor.set_target_position(pos)
	if distance_squared < 0.1:
		return SUCCESS
	return RUNNING

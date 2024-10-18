extends ActionLeaf


func tick(actor, blackboard) -> int:
	var last_known_player_location = actor.chase_player()
	blackboard.set_value("last_known_player_location", last_known_player_location)
	return SUCCESS

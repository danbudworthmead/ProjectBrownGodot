extends ActionLeaf


@onready var give_up_timer = $GiveUpTimer
## How long he searches when nobody has told him how long.
@onready var _own_search_time: float = give_up_timer.wait_time


func before_run(_actor: Node, _blackboard: Blackboard) -> void:
	give_up_timer.start(_own_search_time)


func tick(actor: Node, blackboard: Blackboard) -> int:
	# Sent here by a security camera, which may be further off than he'd search by himself.
	if blackboard.has_value("search_time"):
		give_up_timer.start(blackboard.get_value("search_time"))
		blackboard.erase_value("search_time")

	if actor.can_see_player or give_up_timer.is_stopped():
		return SUCCESS
	
	var pos = blackboard.get_value("last_known_player_location", Vector3.ZERO)
	var distance_squared = actor.set_target_position(pos)
	if distance_squared < 0.1:
		return SUCCESS
	return RUNNING

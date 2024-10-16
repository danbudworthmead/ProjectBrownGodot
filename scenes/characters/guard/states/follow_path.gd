extends State

@export var walk_path: Node
var finished: bool = false
var node_index = 0


var mapRID = null


func enter() -> void:
	super.enter()
	if !NavigationServer3D.map_changed.is_connected(on_map_ready):
		NavigationServer3D.map_changed.connect(on_map_ready)


func on_map_ready(map: RID) -> void:
	NavigationServer3D.map_changed.disconnect(on_map_ready)
	mapRID = map


# returns false if there is no more work left to do
func tick(delta: float) -> bool:
	# check for interruptions
	if super.tick(delta):
		return true
	
	if mapRID == null:
		return false
	
	update_target_position(node_index)
	
	if agent.target_position != character.global_position:
		character.look_at(agent.target_position)
	
	character.rotation.x = 0
	character.rotation.z = 0
	
	var dist = character.global_position.distance_to(agent.target_position)
	if dist > 0.5:
		var current_location = character.global_position
		var next_location = agent.get_next_path_position()
		next_location.y = character.global_position.y
		var new_velocity = (next_location - current_location).normalized() * character.speed
		character.velocity = character.velocity.move_toward(new_velocity, .25)
	else:
		update_target_position(node_index + 1)
	return false


func exit() -> void:
	super.exit()


func update_target_position(new_index: int) -> void:
	node_index = (new_index) % walk_path.get_child_count()
	var new_pos = (walk_path.get_child(node_index) as Node3D).global_position
	new_pos.y = character.global_position.y
	agent.target_position = new_pos

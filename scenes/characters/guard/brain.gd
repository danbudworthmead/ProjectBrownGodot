class_name Brain extends Node3D


var current_state_index = 0


var character: CharacterBody3D
var agent: NavigationAgent3D


func init() -> void:
	current_state().enter()


func tick(delta: float) -> void:
	if current_state().tick(delta):
		next_state()


func current_state() -> State:
	return get_child(current_state_index)


func next_state() -> void:
	current_state().exit()
	current_state_index = (current_state_index + 1) % get_child_count()
	print("entering state " + current_state().name)
	current_state().enter()

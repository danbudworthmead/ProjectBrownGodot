class_name Brain extends Node


var current_state_index = 0


var character: CharacterBody3D
var agent: NavigationAgent3D


func init() -> void:
	current_state().enter()


func tick(delta: float) -> void:
	if current_state().tick(delta):
		print("Next state!")
		next_state()


func current_state() -> State:
	return get_child(current_state_index)


func next_state() -> void:
	current_state().exit()
	current_state_index = (current_state_index + 1) % get_child_count()
	current_state().enter()

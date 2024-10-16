class_name Brain extends Node


var current_state_index = 0


var character: CharacterBody3D
var agent: NavigationAgent3D


func init(c: CharacterBody3D, a: NavigationAgent3D) -> void:
	self.character = c
	self.agent = a
	current_state().enter(character, agent)


func tick(delta: float) -> void:
	if current_state().tick(delta) == false:
		next_state()


func current_state() -> State:
	return get_child(current_state_index)


func next_state() -> void:
	current_state().exit()
	current_state_index = (current_state_index + 1) % get_child_count()
	current_state().enter(character, agent)

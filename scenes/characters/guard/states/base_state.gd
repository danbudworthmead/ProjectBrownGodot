class_name State extends Node


var character: CharacterBody3D
var agent: NavigationAgent3D


func enter(c: CharacterBody3D, a: NavigationAgent3D) -> void:
	self.character = c
	self.agent = a


# returns false if there is no more work left to do
func tick(_delta: float) -> bool:
	return false


func exit() -> void:
	pass

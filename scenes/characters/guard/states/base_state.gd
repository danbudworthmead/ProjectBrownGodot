class_name State extends Node3D


@export var character: CharacterBody3D
@export var agent: NavigationAgent3D


func enter() -> void:
	for child in get_children():
		if child is State:
			child.enter()


func tick(delta: float) -> bool:
	for child in get_children():
		if child is State and child.tick(delta):
			return true
	return false


func exit() -> void:
	for child in get_children():
		if child is State:
			child.exit()

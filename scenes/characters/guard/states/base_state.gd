class_name State extends Node


@export var character: CharacterBody3D
@export var agent: NavigationAgent3D


func enter() -> void:
	for child: State in get_children():
		child.enter()


func tick(delta: float) -> bool:
	for child in get_children():
		if child.tick(delta):
			return true
	return false


func exit() -> void:
	for child: State in get_children():
		child.exit()

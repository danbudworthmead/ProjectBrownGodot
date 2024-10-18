class_name World extends Node3D


var has_reached_goal: bool = false


func _on_goal_body_entered(_body: Node3D) -> void:
	print("Player entered goal")
	has_reached_goal = true


func _on_start_body_entered(_body: Node3D) -> void:
	print("Player entered start")
	if has_reached_goal:
		print("Game won!")

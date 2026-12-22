class_name World extends Node3D


## Emitted once, when a guard in this world catches the player.
signal game_over
## Emitted once, when the player first reaches the Goal.
signal goal_reached
## Emitted once, when the player gets back to Start after reaching the Goal.
signal won


const GUARD_GROUP := &"guards"


## The level the win screen moves on to. Leave empty to replay this one.
@export_file("*.tscn") var next_level := ""
## The level's music: a song from tools/audio/music.py.
@export var song := &"diner"


var has_reached_goal: bool = false
var has_won := false
var is_game_over := false


@onready var game_over_screen: EndScreen = get_node_or_null("GameOverScreen")
@onready var win_screen: EndScreen = get_node_or_null("WinScreen")


func _ready() -> void:
	# Guards join the group in guard.tscn. Only listen to this world's own guards.
	for guard in get_tree().get_nodes_in_group(GUARD_GROUP):
		if is_ancestor_of(guard):
			guard.caught_player.connect(_on_guard_caught_player)


func _on_goal_body_entered(_body: Node3D) -> void:
	print("Player entered goal")
	if has_reached_goal:
		return
	has_reached_goal = true
	goal_reached.emit()


func _on_start_body_entered(_body: Node3D) -> void:
	print("Player entered start")
	if not has_reached_goal or has_won or is_game_over:
		return
	print("Game won!")
	has_won = true
	won.emit()
	if win_screen:
		win_screen.next_scene = next_level
		win_screen.open()


func _on_guard_caught_player(_body: Node3D) -> void:
	if is_game_over or has_won:
		return
	print("Caught by a guard!")
	is_game_over = true
	game_over.emit()
	if game_over_screen:
		game_over_screen.open()

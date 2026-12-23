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
## Seconds since the player first moved.
var time := 0.0
## Whether he's had any help from the cheat menu in this run, in which case it doesn't count.
var cheated := false
## The level's place in the campaign, or -1 for the test levels.
var level := -1


@onready var player: CharacterBody3D = get_node_or_null("Player")
@onready var game_over_screen: EndScreen = get_node_or_null("GameOverScreen")
@onready var win_screen: EndScreen = get_node_or_null("WinScreen")


## Before the StarClock's _ready, which needs it.
func _enter_tree() -> void:
	level = Progress.find(scene_file_path)


func _ready() -> void:
	# Guards join the group in guard.tscn. Only listen to this world's own guards.
	for guard in get_tree().get_nodes_in_group(GUARD_GROUP):
		if is_ancestor_of(guard):
			guard.caught_player.connect(_on_guard_caught_player)


func _physics_process(delta: float) -> void:
	if has_won or is_game_over or player == null:
		return
	cheated = cheated or Cheats.is_helping()
	if time > 0.0 or Vector2(player.velocity.x, player.velocity.z).length() > 0.1:
		time += delta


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
	if level >= 0 and not cheated:
		Progress.finished(level, time)
	if win_screen:
		var next := Progress.find(next_level)
		if next < 0 or Progress.is_open(next):
			win_screen.next_scene = next_level
		else:
			win_screen.show_locked(next)
		win_screen.open()
		if level >= 0:
			win_screen.show_stars(Progress.stars_for(level, time))


func _on_guard_caught_player(_body: Node3D) -> void:
	if is_game_over or has_won:
		return
	print("Caught by a guard!")
	is_game_over = true
	game_over.emit()
	if game_over_screen:
		game_over_screen.open()

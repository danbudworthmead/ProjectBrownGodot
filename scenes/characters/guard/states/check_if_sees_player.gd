extends State


@export var area: Area3D


var sees_player: bool = false


func enter() -> void:
	super.enter()
	area.body_entered.connect(body_entered)


func tick(delta: float) -> bool:
	if super.tick(delta):
		return true
	
	return sees_player


func exit() -> void:
	super.exit()
	area.body_entered.disconnect(body_entered)
	sees_player = false


func body_entered(_body: Node3D) -> void:
	print("Player spotted!")
	sees_player = true

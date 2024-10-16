extends State


@export var area: Area3D


func enter() -> void:
	super.enter()


func tick(delta: float) -> bool:
	if super.tick(delta):
		return true
	
	return area.get_overlapping_bodies().size()


func exit() -> void:
	super.exit()

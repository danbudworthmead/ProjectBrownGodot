extends State


func enter() -> void:
	super.enter()


func tick(delta: float) -> bool:
	if !super.tick(delta):
		return true
	return false


func exit() -> void:
	super.exit()

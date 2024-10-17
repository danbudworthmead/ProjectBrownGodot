extends State


@export var area: Area3D
@export var ray: RayCast3D


func enter() -> void:
	super.enter()


func tick(delta: float) -> bool:
	if super.tick(delta):
		return true
	
	var bodies = area.get_overlapping_bodies()
	ray.enabled = bodies.size() > 0
	if ray.enabled:
		ray.force_raycast_update()
		var player_position = bodies[0].global_position
		player_position.y = global_position.y
		ray.target_position = to_local(player_position)
		var hit = ray.is_colliding()
		if hit:
			return false
		else:
			return true
	return false


func exit() -> void:
	super.exit()
	ray.enabled = false

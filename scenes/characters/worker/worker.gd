@tool
class_name Worker
extends Customer
## Someone at work at a desk: typing, reading what's on the screen, stretching, and staring at
## nothing. Scenery, like the diners' customers, whose rigs and arms they borrow. They have no
## colliders, never give the player away, and stop to watch a chase.
##
## The node stands on the floor under the worker's hips and faces -Z, towards the desk.

## What they do from moment to moment.
enum Job { TYPE, READ, STRETCH, DAYDREAM }

const JOB_TIME := {Job.TYPE: 4.5, Job.READ: 3.5, Job.STRETCH: 2.4, Job.DAYDREAM: 4.0}
const TYPING_CHANCE := 0.5

var job := Job.TYPE
var _job_time := 0.0


func _rebuild() -> void:
	super()
	if not is_node_ready():
		return
	for prop in [_dish, _drink, _menu, _fork]:
		if prop:
			prop.visible = false
	job = Job.values()[_rng.randi() % Job.size()]
	_job_time = _rng.randf() * JOB_TIME[job]


## No meals here: the state stays as it is, and jobs go round instead.
func _advance_state(delta: float) -> void:
	_job_time += delta
	if _job_time < JOB_TIME[job]:
		return
	_job_time = 0.0
	job = Job.TYPE if job != Job.TYPE else Job.values()[_rng.randi() % Job.size()]
	if job == Job.TYPE and randf() < TYPING_CHANCE:
		Sounds.play_at(&"typing", self, table_height)


func wants_service() -> bool:
	return false


func _pose(delta: float, commotion: Node3D) -> void:
	var keys := table_height + HAND_HEIGHT
	var left := Vector3(-0.12, keys, -plate_distance)
	var right := Vector3(0.12, keys, -plate_distance)
	var lean := 4.0
	var pitch := -4.0
	var yaw := 0.0
	match job:
		Job.TYPE:
			left += Vector3(sin(_time * 5.0) * 0.04, absf(sin(_time * 17.0)) * 0.025, 0)
			right += Vector3(sin(_time * 4.3 + 1.0) * 0.04, absf(cos(_time * 15.0)) * 0.025, 0)
			pitch += sin(_time * 1.3) * 3.0
		Job.READ:
			# Nose to the screen, one hand on the mouse.
			right += Vector3(0.2 + sin(_time * 2.0) * 0.03, 0, 0)
			lean = 12.0
			yaw = sin(_time * 1.5) * 8.0
		Job.STRETCH:
			var up := sin(PI * clampf(_job_time / JOB_TIME[job], 0.0, 1.0))
			left = left.lerp(Vector3(-0.3, seat_height + 1.25, -0.05), up)
			right = right.lerp(Vector3(0.3, seat_height + 1.25, -0.05), up)
			lean = lerpf(4.0, -10.0, up)
			pitch = 18.0 * up
		Job.DAYDREAM:
			left = _from_head(Vector3(-0.05, -0.02, -0.17))
			lean = 9.0
			yaw = 25.0 + sin(_time * 0.5) * 15.0
	if _stare > 0.0:
		var calm := 1.0 - _stare
		lean = lerpf(-3.0, lean, calm)
		pitch *= calm
		if commotion:
			yaw = lerpf(rad_to_deg(_yaw_to(commotion)), yaw, calm)

	var blend := 1.0 if is_inf(delta) else 1.0 - exp(-10.0 * delta)
	_lean = lerpf(_lean, lean, blend)
	_head_pitch = lerpf(_head_pitch, pitch, blend)
	_head_yaw = lerpf(_head_yaw, clampf(yaw, -75.0, 75.0), blend * 0.6 if blend < 1.0 else 1.0)
	_body.rotation = Vector3(-deg_to_rad(_lean + sin(_time * 1.8) * 0.8), 0.0, 0.0)
	_head.rotation = Vector3(deg_to_rad(_head_pitch + _lean * 0.6), deg_to_rad(_head_yaw), 0.0)
	_hands[0] = _hands[0].lerp(left, blend)
	_hands[1] = _hands[1].lerp(right, blend)
	for side in 2:
		_reach(side)

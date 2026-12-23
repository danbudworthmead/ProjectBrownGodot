class_name PilotHands
extends Object
## Works the walk keys for the autopilot. Its choices are 0 to stand still, or 1 to 8 for the
## ways in PilotSenses.WAYS.

const KEYS: Array[StringName] = [&"walk_up", &"walk_right", &"walk_down", &"walk_left"]


static func walk(choice: int) -> void:
	var way := Vector3.ZERO if choice == 0 else PilotSenses.WAYS[choice - 1]
	_hold(&"walk_up", way.z < -0.1)
	_hold(&"walk_down", way.z > 0.1)
	_hold(&"walk_left", way.x < -0.1)
	_hold(&"walk_right", way.x > 0.1)


static func let_go() -> void:
	walk(0)


static func _hold(key: StringName, is_down: bool) -> void:
	if is_down:
		Input.action_press(key)
	else:
		Input.action_release(key)

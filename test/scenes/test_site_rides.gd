extends GutTest
## Rides every platform and lift in levels 11 to 15, there and back, in real physics: on from
## solid ground, across without touching anything, and off again on solid ground at the other
## end. It runs at SPEED_UP times normal speed, with the same length of physics step.

const LEVEL := "res://scenes/worlds/levels/%s.tscn"
const SPEED_UP := 8
const DECK := 2.3
## The rides: where he gets on, what he rides (more than one where he changes on the way, at
## the first one's last stop), and where he gets off. A third number is a height.
const RIDES := {
	"11_building_plot_world": [
		[[-6, -6.4], ["PlatformWest"], [-6, -13.6]],
		[[6, -6.4], ["PlatformEast"], [6, -13.5]],
	],
	"12_roadworks_world": [
		[[-1.4, -11], ["PlatformA", "PlatformB"], [-10.7, -11]],
		[[7, -7.6], ["PlatformC"], [7, -14.3]],
	],
	"13_scaffold_yard_world": [
		[[-7.4, -5], ["LiftWest"], [-9, -7, DECK]],
		[[-1, -11.4], ["LiftMiddle"], [-3, -13, DECK]],
		[[1.4, -5], ["LiftEast"], [3, -7, DECK]],
		[[4.6, -13], ["LiftBack"], [3, -11, DECK]],
	],
	"14_crane_yard_world": [
		[[-7.6, -13], ["PlatformWest"], [-1.1, -13]],
		[[1.1, -13], ["PlatformEast"], [7.6, -13]],
	],
	"15_high_rise_world": [
		[[-12, -9], ["PlatformWest"], [-12, -16.2]],
		[[-6, -9], ["PlatformEast"], [-6, -16.2]],
		[[5.6, -13], ["PlatformStore"], [12.4, -13]],
		[[-7.4, -17.4], ["LiftLanding"], [-9, -19.8, DECK]],
		[[-9, -27.4], ["LiftShaft"], [-9, -23.8, DECK]],
	],
}

var level: World
var player: CharacterBody3D
var _usual_ticks: int
var _usual_steps: int


func before_all() -> void:
	_usual_ticks = Engine.physics_ticks_per_second
	_usual_steps = Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = _usual_ticks * SPEED_UP
	Engine.max_physics_steps_per_frame = _usual_steps * SPEED_UP
	Engine.time_scale = SPEED_UP


func after_all() -> void:
	Engine.physics_ticks_per_second = _usual_ticks
	Engine.max_physics_steps_per_frame = _usual_steps
	Engine.time_scale = 1.0


func after_each() -> void:
	_steer(Vector2.ZERO)


func _enter(level_name: String) -> void:
	level = load(LEVEL % level_name).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	for screen_name in ["GameOverScreen", "WinScreen"]:
		level.get_node(screen_name).pause_game = false
	for guard in level.find_children("*", "CharacterBody3D", true, false):
		if guard.is_in_group("guards"):
			guard.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(level)
	player = level.get_node("Player")
	watch_signals(player)


func _steer(way: Vector2) -> void:
	for action in {"walk_right": way.x, "walk_left": -way.x, "walk_down": way.y, "walk_up": -way.y}.keys():
		var strength: float = {"walk_right": way.x, "walk_left": -way.x, "walk_down": way.y, "walk_up": -way.y}[action]
		if strength > 0.01:
			Input.action_press(action, strength)
		else:
			Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Walks him there by the controls. Gives up after 3 seconds.
func _walk_to(to: Vector2) -> bool:
	for i in 3 * _usual_ticks:
		var left := to - Vector2(player.global_position.x, player.global_position.z)
		if left.length() < 0.12:
			_steer(Vector2.ZERO)
			return true
		_steer(left.normalized())
		await get_tree().physics_frame
	_steer(Vector2.ZERO)
	return false


## Waits until they're all at that end of their routes with at least a second left there.
func _until_docked(rides: Array, stop: int) -> bool:
	for i in 40 * _usual_ticks:
		if rides.all(func(ride):
				var there: Vector3 = ride.stops[stop]
				return (ride.offset_at(ride._time).distance_to(there) < 0.01
						and ride.offset_at(ride._time + 1.0).distance_to(there) < 0.01)):
			return true
		await get_tree().physics_frame
	return false


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _place(at: Array) -> Vector3:
	return Vector3(at[0], at[2] if at.size() > 2 else 0.0, at[1])


## `order` is the way he goes along the rides' stops: 0 to 1, or back again.
func _ride(what: String, from: Array, rides: Array, first: int, to: Array) -> void:
	player.global_position = _place(from) + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	await _frames(10)
	assert_true(player.is_on_floor(), "%s: he can stand at %s" % [what, from])
	assert_true(await _until_docked([rides[0]], first), "%s: it comes" % what)
	assert_true(await _walk_to(_xz(rides[0])), "%s: he gets on" % what)
	if rides.size() > 1:
		# They meet at the far end of the first one's route, which is the second one's too.
		assert_true(await _until_docked(rides, 1), "%s: they meet" % what)
		assert_true(await _walk_to(_xz(rides[1])), "%s: he changes" % what)
		assert_true(await _until_docked([rides[1]], 0), "%s: it arrives" % what)
	else:
		assert_true(await _until_docked(rides, 1 - first), "%s: it arrives" % what)
	assert_true(await _walk_to(Vector2(to[0], to[1])), "%s: he gets off" % what)
	await _frames(10)
	assert_almost_eq(player.global_position, _place(to), Vector3(0.3, 0.1, 0.3), "%s: he's across" % what)
	assert_signal_not_emitted(player, "fell")


func test_every_platform_and_lift_is_ridden(level_name = use_parameters(RIDES.keys())) -> void:
	await _enter(level_name)
	var ridden := []
	for ride in RIDES[level_name]:
		ridden.append_array(ride[1])
	var there := level.get_node("Platforms").get_children().map(func(node): return String(node.name)).filter(
			func(node_name): return not node_name.begins_with("Panel"))
	there.sort()
	ridden.sort()
	assert_eq(there, ridden)


func test_he_can_ride_there_and_back(level_name = use_parameters(RIDES.keys())) -> void:
	await _enter(level_name)
	for ride in RIDES[level_name]:
		var rides: Array = ride[1].map(func(node_name): return level.get_node("Platforms/" + node_name))
		var what := "%s, %s" % [level_name, ride[1]]
		await _ride(what, ride[0], rides, 0, ride[2])
		rides.reverse()
		await _ride(what + " back", ride[2], rides, 0 if rides.size() > 1 else 1, ride[0])

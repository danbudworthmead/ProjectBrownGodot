@tool
class_name Customer
extends Node3D
## Someone eating out. They sit where they're placed and go round and round a meal: read the
## menu, wave for a waiter, get served, eat, sit back full, and have the plate taken away.
##
## They are scenery. They have no colliders, aren't in the navmesh, and never give the player
## away, though they do stop and stare at a chase.
##
## The waiters who serve them are the guards. A customer with a hand up is served by any
## waiter on his round who passes within serve_distance: he reaches out as he walks (see
## GuardModel.serve()) and the dish flies from his tray to the table. He doesn't slow down or
## turn his head, so his patrol and what he can see are just the same.
##
## The node stands on the floor under the customer's hips and faces -Z, towards the table. Its
## rig comes from assets/characters/customers/ (tools/blender/build_customers.py). Hands are
## placed with inverse kinematics, so any seat and table height works.

enum Look { TRUCKER, GRANNY, SALESMAN, TEEN, KID, SOCIALITE, GENT, NIGHTHAWK }
enum Dish { BURGER, PANCAKES, PIE, STEAK, SUNDAE }
enum Drink { NONE, COFFEE, MILKSHAKE, SODA, WINE }
## Where they are in their meal.
enum State { READING, CALLING, WAITING, SERVED, EATING, FULL }
## What they do from moment to moment while eating.
enum Beat { BITE, SIP, CHAT }

const RIGS := {
	Look.TRUCKER: preload("res://assets/characters/customers/trucker.glb"),
	Look.GRANNY: preload("res://assets/characters/customers/granny.glb"),
	Look.SALESMAN: preload("res://assets/characters/customers/salesman.glb"),
	Look.TEEN: preload("res://assets/characters/customers/teen.glb"),
	Look.KID: preload("res://assets/characters/customers/kid.glb"),
	Look.SOCIALITE: preload("res://assets/characters/customers/socialite.glb"),
	Look.GENT: preload("res://assets/characters/customers/gent.glb"),
	Look.NIGHTHAWK: preload("res://assets/characters/customers/nighthawk.glb"),
}
const DISHES := {
	Dish.BURGER: preload("res://assets/props/food/burger.glb"),
	Dish.PANCAKES: preload("res://assets/props/food/pancakes.glb"),
	Dish.PIE: preload("res://assets/props/food/pie.glb"),
	Dish.STEAK: preload("res://assets/props/food/steak.glb"),
	Dish.SUNDAE: preload("res://assets/props/food/sundae.glb"),
}
const DRINKS := {
	Drink.COFFEE: preload("res://assets/props/food/coffee.glb"),
	Drink.MILKSHAKE: preload("res://assets/props/food/milkshake.glb"),
	Drink.SODA: preload("res://assets/props/food/soda.glb"),
	Drink.WINE: preload("res://assets/props/food/wine.glb"),
}
const MENU := preload("res://assets/props/food/menu.glb")
const FORK := preload("res://assets/props/food/fork.glb")

const KID_SCALE := 0.85
const BITES := 8
const BEAT_TIME := {Beat.BITE: 2.2, Beat.SIP: 2.6, Beat.CHAT: 2.8}
## Seconds a dish takes to fly between a waiter's tray and the table, and how high it arcs.
const FLIGHT_TIME := 0.6
const FLIGHT_ARC := 0.45
## They wave at least this long before anyone serves them, so the player sees them ask.
const MIN_CALL_TIME := 1.2
## Physics layers a waiter can't serve through: Environment and Door.
const WALLS := 1 | 64
## Height of the sight line to a waiter, clear of the furniture.
const EYE_HEIGHT := 1.3
## A chase this close, in metres, is worth putting the fork down for.
const STARE_DISTANCE := 8.0
## Gap kept between the hand and the tabletop.
const HAND_HEIGHT := 0.045
const FORK_LENGTH := 0.12
## How high each one's voice is.
const VOICES := {
	Look.TRUCKER: 0.72, Look.GRANNY: 1.15, Look.SALESMAN: 0.85, Look.TEEN: 1.05,
	Look.KID: 1.45, Look.SOCIALITE: 1.22, Look.GENT: 0.8, Look.NIGHTHAWK: 0.76,
}
## How many of the times they could say something they do, so a full room isn't a racket.
const CALL_CHANCE := 0.4
const GASP_CHANCE := 0.5
## The front of the mouth, from the neck joint.
const MOUTH := Vector3(0.0, 0.09, -0.17)

@export var look := Look.TRUCKER:
	set(value):
		look = value
		_rebuild()
@export var dish := Dish.BURGER:
	set(value):
		dish = value
		_rebuild()
@export var drink := Drink.COFFEE:
	set(value):
		drink = value
		_rebuild()
## What they're doing when the level starts.
@export var first_state := State.READING:
	set(value):
		first_state = value
		_rebuild()
## Height of the seat, in metres: a booth is 0.5, a chair 0.42 and a counter stool 0.76.
@export var seat_height := 0.5:
	set(value):
		seat_height = value
		_rebuild()
## Height of the tabletop: a booth's is 0.75, a dining table's 0.8 and the counter's 0.97.
@export var table_height := 0.75:
	set(value):
		table_height = value
		_rebuild()
## How far in front of them their plate goes.
@export var plate_distance := 0.45:
	set(value):
		plate_distance = value
		_rebuild()
## How near a waiter on his round has to come to serve them or clear their plate.
@export var serve_distance := 4.0

var state := State.READING
## How much of the food is left, from 1 to 0.
var food_left := 1.0

var _rig: Node3D
var _body: Node3D
var _head: Node3D
var _arms: Array[Node3D]   # left, right
var _fores: Array[Node3D]
var _shins: Array[Node3D]
var _dish: Node3D
var _food: Node3D
var _drink: Node3D
var _menu: Node3D
var _fork: Node3D

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _state_time := 0.0
## How long this state lasts, for the ones that end by themselves.
var _state_length := 0.0
var _beat := Beat.BITE
var _beat_time := 0.0
var _bitten := false
var _sipped := false
var _chat_yaw := 0.0
## 0 to 1 while a dish is in the air, -1 when none is.
var _flight := -1.0
var _flight_tray: Vector3
var _clearing := false
## Whose tray the plate is on its way back to.
var _clearing_waiter: Node3D
var _stare := 0.0

# The pose, eased towards its target each frame. Hands are in this node's space.
var _hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _lean := 0.0
var _twist := 0.0
var _head_pitch := 0.0
var _head_yaw := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		step(delta)


## Advances them by delta seconds.
func step(delta: float) -> void:
	_time += delta
	var commotion := _find_commotion()
	if commotion and _stare == 0.0 and randf() < GASP_CHANCE:
		_say(&"customer_gasp")
	_stare = move_toward(_stare, 1.0 if commotion else 0.0, delta * 4.0)
	if commotion == null:
		_state_time += delta
		_advance_state(delta)
	_advance_flight(delta)
	_pose(delta, commotion)


## True when they have a hand up and have been waving for long enough to be served.
func wants_service() -> bool:
	return state == State.CALLING and _state_time >= MIN_CALL_TIME and _flight < 0.0


## Sends their dish flying to the table from a tray at this position in the world.
func serve_from(tray: Vector3) -> void:
	_flight = 0.0
	_flight_tray = tray
	_clearing = false
	food_left = 1.0
	_dish.visible = true
	_enter(State.SERVED)


# -- the meal ------------------------------------------------------------------

func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	match state:
		State.READING:
			_state_length = _rng.randf_range(5.0, 10.0)
		State.CALLING:
			_state_length = _rng.randf_range(9.0, 14.0)
		State.WAITING:
			_state_length = _rng.randf_range(3.0, 6.0)
		State.SERVED:
			_state_length = FLIGHT_TIME + 0.9
		State.EATING:
			_start_beat(Beat.BITE)
		State.FULL:
			_state_length = _rng.randf_range(4.0, 7.0)


func _advance_state(delta: float) -> void:
	var ended := _state_time >= _state_length
	match state:
		State.READING:
			if ended:
				_enter(State.CALLING)
				if randf() < CALL_CHANCE:
					_say(&"customer_call")
		State.CALLING:
			if wants_service():
				var waiter := _find_waiter()
				if waiter and waiter.get_node("Model").serve():
					serve_from(waiter.get_node("Model").tray_position())
					return
			if ended:
				_enter(State.WAITING)
		State.WAITING:
			if ended:
				_enter(State.CALLING)
		State.SERVED:
			if ended:
				_enter(State.EATING)
		State.EATING:
			_advance_beat(delta)
		State.FULL:
			if ended and _flight < 0.0:
				var waiter := _find_waiter()
				if waiter and waiter.get_node("Model").serve():
					_flight = 0.0
					_clearing = true
					_clearing_waiter = waiter


func _start_beat(beat: Beat) -> void:
	_beat = beat
	_beat_time = 0.0
	_bitten = false
	_sipped = false
	_chat_yaw = deg_to_rad(_rng.randf_range(-45.0, 45.0))


func _advance_beat(delta: float) -> void:
	_beat_time += delta
	var t: float = _beat_time / BEAT_TIME[_beat]
	if _beat == Beat.BITE and t >= 0.6 and not _bitten:
		_bitten = true
		food_left = maxf(food_left - 1.0 / BITES, 0.0)
		Sounds.play_at(&"munch" if dish == Dish.BURGER else &"cutlery", self)
	if _beat == Beat.SIP and t >= 0.45 and not _sipped:
		_sipped = true
		Sounds.play_at(&"slurp", self)
	if t < 1.0:
		return
	if food_left <= 0.01:
		food_left = 0.0
		_enter(State.FULL)
		_say(&"customer_mm")
	elif _beat != Beat.BITE or _rng.randf() < 0.55:
		_start_beat(Beat.BITE)
	elif drink != Drink.NONE and _rng.randf() < 0.5:
		_start_beat(Beat.SIP)
	else:
		_start_beat(Beat.CHAT)


func _advance_flight(delta: float) -> void:
	if _flight < 0.0:
		return
	_flight += delta / FLIGHT_TIME
	if _flight < 1.0:
		return
	_flight = -1.0
	if not _clearing:
		Sounds.play_at(&"plate_down", self)
	if _clearing:
		_clearing = false
		_clearing_waiter = null
		_dish.visible = false
		_enter(State.READING)


## Makes a noise in their own voice.
func _say(sound: StringName) -> void:
	Sounds.play_at(sound, self, EYE_HEIGHT, 0.0, VOICES[look])


## The nearest waiter near enough to serve them, if he's calmly on his round.
func _find_waiter() -> Node3D:
	return _nearest_guard(serve_distance, func(guard):
		return (guard.outfit == GuardModel.Outfit.WAITER and guard.get_alertness() == GuardModel.State.PATROL
				and _is_in_view(guard)))


## Whether there's no wall or shut door between them and a guard.
func _is_in_view(guard: Node3D) -> bool:
	var up := Vector3.UP * EYE_HEIGHT
	var ray := PhysicsRayQueryParameters3D.create(global_position + up, guard.global_position + up, WALLS)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## The nearest guard close by who is after the player.
func _find_commotion() -> Node3D:
	return _nearest_guard(STARE_DISTANCE, func(guard):
		return guard.get_alertness() in [GuardModel.State.CHASE, GuardModel.State.CAUGHT])


func _nearest_guard(within: float, matches: Callable) -> Node3D:
	# In the editor the guards' scripts aren't running, so there's nobody to ask.
	if Engine.is_editor_hint() or not is_inside_tree():
		return null
	var nearest: Node3D = null
	for guard in get_tree().get_nodes_in_group(&"guards"):
		var distance: float = global_position.distance_to(guard.global_position)
		if distance <= within and matches.call(guard):
			nearest = guard
			within = distance
	return nearest


# -- building ------------------------------------------------------------------

func _rebuild() -> void:
	if not is_node_ready():
		return
	for node in [_rig, _dish, _drink, _menu, _fork]:
		if node:
			remove_child(node)
			node.free()
	_rig = _add(RIGS[look], "Rig")
	_rig.position.y = seat_height
	_rig.scale = Vector3.ONE * (KID_SCALE if look == Look.KID else 1.0)
	_body = _rig.get_node("Body")
	_head = _rig.get_node("Body/Head")
	_arms.assign([_rig.get_node("Body/ArmL"), _rig.get_node("Body/ArmR")])
	_fores.assign([_rig.get_node("Body/ArmL/ForeL"), _rig.get_node("Body/ArmR/ForeR")])
	_shins.assign([_rig.get_node("ShinL"), _rig.get_node("ShinR")])
	_dish = _add(DISHES[dish], "Dish")
	_food = _dish.get_node("Food")
	_drink = _add(DRINKS[drink], "Drink") if drink != Drink.NONE else null
	_menu = _add(MENU, "Menu")
	_fork = _add(FORK, "Fork")

	# Seeded, so a level starts the same every time, with everyone at a different moment.
	_rng.seed = hash("%s %s %s" % [name, look, position])
	_time = _rng.randf() * 20.0
	_flight = -1.0
	_clearing = false
	food_left = 1.0
	_enter(first_state)
	if first_state == State.EATING:
		food_left = 1.0 - _rng.randi_range(0, BITES / 2) / float(BITES)
		_beat_time = _rng.randf() * BEAT_TIME[_beat] * 0.5
	elif first_state == State.FULL:
		food_left = 0.0
	elif first_state != State.SERVED:
		_state_time = _rng.randf() * _state_length * 0.5
	_dish.visible = first_state in [State.SERVED, State.EATING, State.FULL]
	_pose(INF, null)


## Internal children: they show in the editor's view but are never saved in the level.
func _add(scene: PackedScene, node_name: String) -> Node3D:
	var node: Node3D = scene.instantiate()
	node.name = node_name
	add_child(node, false, INTERNAL_MODE_BACK)
	return node


# -- posing --------------------------------------------------------------------

func _plate_spot() -> Vector3:
	return Vector3(0.0, table_height, -plate_distance)


func _drink_spot() -> Vector3:
	return Vector3(-0.2, table_height, -plate_distance + 0.07)


## A point given from the neck joint, in this node's space.
func _from_head(point: Vector3) -> Vector3:
	return _rig.transform * (_body.transform * (_head.transform * point))


## Works out the pose for this moment, eases towards it and places the hands and props.
## delta INF snaps straight to it.
func _pose(delta: float, commotion: Node3D) -> void:
	var top := table_height + HAND_HEIGHT
	var left := Vector3(-0.2, top, -plate_distance + 0.14)
	var right := Vector3(0.22, top, -plate_distance + 0.14)
	var lean := 2.0
	var twist := 0.0
	var pitch := 0.0
	var yaw := 0.0
	var mouth := _from_head(MOUTH)
	var plate := _plate_spot()
	var fork_tip := plate + Vector3(0.0, 0.05, 0.0)
	var with_fork := state == State.EATING and dish != Dish.BURGER
	var burger_lift := 0.0
	var sip := 0.0
	var tilt_cup := 0.0

	match state:
		State.READING:
			left = Vector3(-0.15, table_height + 0.13, -0.3)
			right = Vector3(0.15, table_height + 0.13, -0.3)
			pitch = -14.0
			yaw = sin(_time * 0.9) * 9.0
		State.CALLING:
			right = Vector3(0.3 + sin(_time * 9.0) * 0.11, seat_height + 1.2, -0.12)
			lean = -2.0
			pitch = 8.0
			yaw = rad_to_deg(_yaw_to(_find_waiter()))
		State.WAITING:
			# Chin on one hand, drumming the fingers of the other.
			left = _from_head(Vector3(-0.05, -0.02, -0.17))
			right.y += absf(sin(_time * 11.0)) * 0.03
			lean = 9.0
			yaw = sin(_time * 0.8) * 25.0
		State.SERVED:
			# Hands up out of the way, delighted.
			left = Vector3(-0.24, table_height + 0.24, -0.3)
			right = Vector3(0.24, table_height + 0.24, -0.3)
			lean = -4.0
			pitch = -8.0 + sin(_time * 14.0) * 4.0
		State.EATING:
			var t: float = clampf(_beat_time / BEAT_TIME[_beat], 0.0, 1.0)
			match _beat:
				Beat.BITE:
					# Down at the plate, up to the mouth, then back down, chewing.
					var lift := smoothstep(0.3, 0.55, t) * (1.0 - smoothstep(0.68, 0.9, t))
					var chew := smoothstep(0.62, 0.68, t)
					lean = lerpf(13.0, 8.0, lift)
					pitch = lerpf(-20.0, -4.0, lift) + sin(_time * 13.0) * 2.5 * chew
					if dish == Dish.BURGER:
						burger_lift = lift
						var hold := (plate + Vector3(-0.02, 0.08, 0.0)).lerp(mouth + Vector3(0.0, -0.02, -0.05), lift)
						left = hold + Vector3(-0.09, 0.0, 0.03)
						right = hold + Vector3(0.09, 0.0, 0.03)
					else:
						var dig := sin(_time * 10.0) * 0.012 * (1.0 - lift)
						fork_tip = fork_tip.lerp(mouth, lift) + Vector3(dig, 0.0, dig)
				Beat.SIP:
					sip = smoothstep(0.2, 0.45, t) * (1.0 - smoothstep(0.75, 0.95, t))
					tilt_cup = smoothstep(0.42, 0.5, t) * (1.0 - smoothstep(0.65, 0.75, t))
					pitch = tilt_cup * 14.0
				Beat.CHAT:
					# Turned to their neighbour, talking with the free hand.
					left += Vector3(sin(_time * 5.0) * 0.05, 0.13 + sin(_time * 7.0) * 0.05, 0.02)
					yaw = rad_to_deg(_chat_yaw)
					twist = yaw * 0.2
					pitch = sin(_time * 6.0) * 5.0
			if with_fork:
				var from_tip := Vector3(0.5, 0.55, 0.65)
				if _beat == Beat.BITE:
					from_tip = from_tip.lerp(Vector3(0.6, -0.45, -0.65), clampf(inverse_lerp(
							plate.y + 0.05, mouth.y, fork_tip.y), 0.0, 1.0))
				right = fork_tip + from_tip.normalized() * FORK_LENGTH
		State.FULL:
			# Sat back, one hand patting a full stomach.
			lean = -5.0
			right = Vector3(0.08, seat_height + 0.26 + sin(_time * 5.0) * 0.015, -0.17)
			pitch = 6.0
			yaw = sin(_time * 0.6) * 20.0

	if _drink:
		var cup := _drink_spot().lerp(mouth + Vector3(0.0, -0.1, -0.05), sip)
		if state == State.EATING and _beat == Beat.SIP:
			var reach := smoothstep(0.0, 0.2, _beat_time / BEAT_TIME[_beat])
			left = left.lerp(cup + Vector3(-0.055, 0.05, 0.01), reach)

	if _stare > 0.0:
		# Everything stops: hands down, sit up and look.
		var calm := 1.0 - _stare
		lean = lerpf(-3.0, lean, calm)
		pitch *= calm
		if commotion:
			yaw = lerpf(rad_to_deg(_yaw_to(commotion)), yaw, calm)
			twist = lerpf(yaw * 0.25, twist, calm)

	var blend := 1.0 if is_inf(delta) else 1.0 - exp(-10.0 * delta)
	_lean = lerpf(_lean, lean, blend)
	_twist = lerpf(_twist, twist, blend)
	_head_pitch = lerpf(_head_pitch, pitch, blend)
	_head_yaw = lerpf(_head_yaw, clampf(yaw, -75.0, 75.0), blend * 0.6 if blend < 1.0 else 1.0)

	# Negative X rotation tips the top of the body forward, towards -Z.
	_body.rotation = Vector3(-deg_to_rad(_lean + sin(_time * 1.8) * 0.8), deg_to_rad(_twist), 0.0)
	_head.rotation = Vector3(deg_to_rad(_head_pitch + _lean * 0.6), deg_to_rad(_head_yaw - _twist), 0.0)
	_hands[0] = _hands[0].lerp(left, blend)
	_hands[1] = _hands[1].lerp(right, blend)
	for side in 2:
		_reach(side)
	# The kid can't keep his feet still.
	if look == Look.KID:
		for side in 2:
			_shins[side].rotation.x = sin(_time * 5.0 + side * PI) * 0.3 - 0.1

	_place_props(burger_lift, sip, tilt_cup, with_fork, fork_tip)


func _place_props(burger_lift: float, sip: float, tilt_cup: float, with_fork: bool, fork_tip: Vector3) -> void:
	var middle := (_hands[0] + _hands[1]) / 2.0
	_menu.visible = state in [State.READING, State.CALLING, State.WAITING]
	if state == State.READING:
		_menu.position = middle + Vector3(0.0, 0.05, -0.03)
		_menu.rotation = Vector3(deg_to_rad(-35.0), 0.0, 0.0)
	else:
		# Put down, cover up.
		_menu.position = _plate_spot() + Vector3(0.0, 0.004, 0.0)
		_menu.rotation = Vector3(deg_to_rad(90.0), 0.0, 0.0)

	_fork.visible = with_fork
	if with_fork and not fork_tip.is_equal_approx(_hands[1]):
		_fork.transform = Transform3D(Basis.looking_at(fork_tip - _hands[1]), _hands[1])

	if _drink:
		var spot := _drink_spot()
		if sip > 0.0:
			spot = spot.lerp(_hands[0] + Vector3(0.055, -0.05, -0.01), minf(sip * 4.0, 1.0))
		_drink.position = spot
		# Tipped towards the face, which is on the +Z side of it.
		_drink.rotation.x = deg_to_rad(50.0) * tilt_cup

	_place_dish(burger_lift, middle)


func _place_dish(burger_lift: float, middle: Vector3) -> void:
	var plate := _plate_spot()
	_dish.position = plate
	_dish.rotation = Vector3.ZERO
	_dish.scale = Vector3.ONE
	if _flight >= 0.0:
		var tray := _flight_tray
		if _clearing and is_instance_valid(_clearing_waiter):
			tray = _clearing_waiter.get_node("Model").tray_position()
		var t := smoothstep(0.0, 1.0, _flight)
		var landed := 1.0 - t if _clearing else t
		_dish.position = to_local(tray).lerp(plate, landed) + Vector3.UP * sin(landed * PI) * FLIGHT_ARC
		_dish.rotation.y = (1.0 - landed) * TAU
		_dish.scale = Vector3.ONE * lerpf(0.35, 1.0, landed)

	_food.visible = food_left > 0.0
	_food.position = Vector3.ZERO
	_food.scale = Vector3.ONE * lerpf(0.45, 1.0, food_left)
	if burger_lift > 0.0 and state == State.EATING:
		_food.position = Vector3.ZERO.lerp(middle - plate - Vector3(-0.02, 0.08 * _food.scale.y, 0.03),
				minf(burger_lift * 6.0, 1.0))


## The turn, in this node's space, that faces a node. 0 for none, or for one behind them.
func _yaw_to(node: Node3D) -> float:
	if node == null:
		return 0.0
	var to := to_local(node.global_position)
	return atan2(-to.x, -to.z)


## Bends an arm at the elbow so that its hand is at _hands[side], or as near as it goes.
func _reach(side: int) -> void:
	var arm := _arms[side]
	var fore := _fores[side]
	var target := (_rig.transform * _body.transform).affine_inverse() * _hands[side]
	var upper_length := -fore.position.y
	var fore_length := upper_length  # both are 0.27 (UPPER and FORE in build_customers.py)
	var to := target - arm.position
	var distance := clampf(to.length(), 0.08, upper_length + fore_length - 0.004)
	var direction := to.normalized() if to.length() > 0.001 else Vector3.DOWN
	# The elbow bends down, out to the side and a little back.
	var along := (upper_length * upper_length + distance * distance - fore_length * fore_length) / (2.0 * distance)
	var out := sqrt(maxf(upper_length * upper_length - along * along, 0.0))
	var pole := Vector3(-0.7 if side == 0 else 0.7, -1.0, 0.45)
	pole = (pole - direction * pole.dot(direction)).normalized()
	var elbow := direction * along + pole * out
	arm.basis = _hanging_along(elbow)
	fore.basis = arm.basis.inverse() * _hanging_along(direction * distance - elbow)


## The basis that turns a limb modelled hanging straight down to point along a direction.
func _hanging_along(direction: Vector3) -> Basis:
	var up := -direction.normalized()
	var side := Vector3.RIGHT - up * up.x
	if side.length() < 0.05:
		side = Vector3.BACK - up * up.z
	side = side.normalized()
	return Basis(side, up, side.cross(up))

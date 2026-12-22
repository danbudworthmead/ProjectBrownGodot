@tool
class_name GuardModel
extends Node3D
## A guard's body and its procedural animation. It builds its rig from the .glb for its
## outfit (assets/characters/guards/, made by tools/blender/build_characters.py). The rig's
## parts have their origins at the joints: Body (parent of Head, ArmL, ArmR), LegL and LegR,
## plus the Exclaim and Question marks that float over his head.
##
## Under a guard it reads the guard's velocity, facing and get_alertness() each physics
## frame. On its own, as in the pose garden, it acts out demo_state on the spot.
##
## Body language by state:
## - PATROL: an even walk, or breathing and glancing about when he stops.
## - SEARCH: hunched forward, head sweeping side to side, a "?" over his head.
## - CHASE: a hop and a "!" when he spots you, then a lean-forward run with pumping arms.
##   The cook raises his cleaver.
## - CAUGHT: lunges with his free arm out. This keeps playing behind the game over screen.

## A foot has come down: the left or the right.
signal stepped(left: bool)

## The diners have waiters and cooks, the offices security guards and a boss, the building
## sites a foreman and builders, the museums watchmen and a curator, and the hospitals doctors,
## nurses and porters.
enum Outfit { WAITER, COOK, SECURITY, BOSS, FOREMAN, BUILDER, WATCHMAN, CURATOR, DOCTOR, NURSE, PORTER }
## What the guard is up to, as far as his body language goes.
enum State { PATROL, SEARCH, CHASE, CAUGHT }

const RIGS := {
	Outfit.WAITER: preload("res://assets/characters/guards/waiter.glb"),
	Outfit.COOK: preload("res://assets/characters/guards/cook.glb"),
	Outfit.SECURITY: preload("res://assets/characters/guards/security.glb"),
	Outfit.BOSS: preload("res://assets/characters/guards/boss.glb"),
	Outfit.FOREMAN: preload("res://assets/characters/guards/foreman.glb"),
	Outfit.BUILDER: preload("res://assets/characters/guards/builder.glb"),
	Outfit.WATCHMAN: preload("res://assets/characters/guards/watchman.glb"),
	Outfit.CURATOR: preload("res://assets/characters/guards/curator.glb"),
	Outfit.DOCTOR: preload("res://assets/characters/guards/doctor.glb"),
	Outfit.NURSE: preload("res://assets/characters/guards/nurse.glb"),
	Outfit.PORTER: preload("res://assets/characters/guards/porter.glb"),
}

## How each outfit moves. Angles are in degrees; arm swings are fractions of the leg swing.
## The carry arm holds the outfit's prop (the waiter's tray, the cook's cleaver) and has its
## own angles: 0 hangs as modelled, positive swings it forward and up.
const STYLES := {
	# Glides along upright and nose in the air, keeping his tray level even at a run.
	Outfit.WAITER: {
		stride_rate = 4.2, leg_swing = 28.0, run_leg_swing = 40.0,
		arm_swing = 0.6, run_arm_swing = 1.4,
		lean = 2.0, run_lean = 14.0, sway = 2.0, bob = 0.025, chin = 7.0,
		carry_arm = "ArmL", carry_swing = 0.05,
		carry_search = 0.0, carry_chase = 0.0, carry_caught = 0.0, carry_shake = 3.0,
	},
	# Stomps and rolls from side to side, and waves the cleaver over his head in a chase.
	Outfit.COOK: {
		stride_rate = 3.6, leg_swing = 30.0, run_leg_swing = 42.0,
		arm_swing = 0.7, run_arm_swing = 1.2,
		lean = 3.0, run_lean = 12.0, sway = 5.0, bob = 0.04, chin = 0.0,
		carry_arm = "ArmR", carry_swing = 0.45,
		carry_search = 50.0, carry_chase = 150.0, carry_caught = 165.0, carry_shake = 10.0,
	},
	# Marches, chest out, and shines his torch ahead of him when he's looking for you.
	Outfit.SECURITY: {
		stride_rate = 4.0, leg_swing = 32.0, run_leg_swing = 42.0,
		arm_swing = 0.9, run_arm_swing = 1.3,
		lean = 0.0, run_lean = 14.0, sway = 1.5, bob = 0.03, chin = 3.0,
		carry_arm = "ArmR", carry_swing = 0.5,
		carry_search = 65.0, carry_chase = 80.0, carry_caught = 95.0, carry_shake = 4.0,
	},
	# Struts belly first, with his coffee held out in front, spilling it when he runs.
	Outfit.BOSS: {
		stride_rate = 4.4, leg_swing = 24.0, run_leg_swing = 36.0,
		arm_swing = 0.8, run_arm_swing = 1.6,
		lean = -5.0, run_lean = 8.0, sway = 4.0, bob = 0.03, chin = 5.0,
		carry_arm = "ArmL", carry_swing = 0.05,
		carry_search = 0.0, carry_chase = 12.0, carry_caught = 20.0, carry_shake = 9.0,
	},
	# Hurries everywhere bent forward, hugging his clipboard, and waves it when he's cross.
	Outfit.FOREMAN: {
		stride_rate = 4.6, leg_swing = 32.0, run_leg_swing = 42.0,
		arm_swing = 1.0, run_arm_swing = 1.4,
		lean = 6.0, run_lean = 16.0, sway = 2.0, bob = 0.03, chin = 0.0,
		carry_arm = "ArmL", carry_swing = 0.05,
		carry_search = 5.0, carry_chase = 75.0, carry_caught = 90.0, carry_shake = 14.0,
	},
	# Plods, rolling his shoulders, and swings his hammer up over his head in a chase.
	Outfit.BUILDER: {
		stride_rate = 3.5, leg_swing = 28.0, run_leg_swing = 40.0,
		arm_swing = 0.8, run_arm_swing = 1.2,
		lean = 3.0, run_lean = 13.0, sway = 6.0, bob = 0.045, chin = 0.0,
		carry_arm = "ArmR", carry_swing = 0.6,
		carry_search = 35.0, carry_chase = 140.0, carry_caught = 160.0, carry_shake = 10.0,
	},
	# Shuffles along on bad knees with his lantern held out in front of him.
	Outfit.WATCHMAN: {
		stride_rate = 4.6, leg_swing = 22.0, run_leg_swing = 36.0,
		arm_swing = 0.7, run_arm_swing = 1.3,
		lean = 7.0, run_lean = 15.0, sway = 5.0, bob = 0.025, chin = -2.0,
		carry_arm = "ArmR", carry_swing = 0.12,
		carry_search = 25.0, carry_chase = 40.0, carry_caught = 55.0, carry_shake = 8.0,
	},
	# Minces about dusting things, and brandishes the feather duster like a sword.
	Outfit.CURATOR: {
		stride_rate = 5.0, leg_swing = 24.0, run_leg_swing = 40.0,
		arm_swing = 0.5, run_arm_swing = 1.3,
		lean = 1.0, run_lean = 13.0, sway = 2.5, bob = 0.02, chin = 9.0,
		carry_arm = "ArmR", carry_swing = 0.3,
		carry_search = 45.0, carry_chase = 120.0, carry_caught = 100.0, carry_shake = 16.0,
	},
	# Strides along with his clipboard under his arm: he has somewhere to be.
	Outfit.DOCTOR: {
		stride_rate = 4.1, leg_swing = 32.0, run_leg_swing = 42.0,
		arm_swing = 0.9, run_arm_swing = 1.4,
		lean = 3.0, run_lean = 14.0, sway = 1.5, bob = 0.03, chin = 5.0,
		carry_arm = "ArmL", carry_swing = 0.05,
		carry_search = 5.0, carry_chase = 60.0, carry_caught = 80.0, carry_shake = 10.0,
	},
	# Quick little steps, and a very big syringe when there's trouble.
	Outfit.NURSE: {
		stride_rate = 5.2, leg_swing = 26.0, run_leg_swing = 40.0,
		arm_swing = 0.8, run_arm_swing = 1.4,
		lean = 3.0, run_lean = 14.0, sway = 2.5, bob = 0.03, chin = 2.0,
		carry_arm = "ArmR", carry_swing = 0.3,
		carry_search = 45.0, carry_chase = 85.0, carry_caught = 100.0, carry_shake = 6.0,
	},
	# Slopes along pushing his mop, and couches it like a lance in a chase.
	Outfit.PORTER: {
		stride_rate = 3.7, leg_swing = 28.0, run_leg_swing = 42.0,
		arm_swing = 0.9, run_arm_swing = 1.2,
		lean = -2.0, run_lean = 13.0, sway = 5.0, bob = 0.04, chin = 0.0,
		carry_arm = "ArmR", carry_swing = 0.1,
		carry_search = 12.0, carry_chase = 75.0, carry_caught = 85.0, carry_shake = 6.0,
	},
}

## Seconds of the hop when he first spots the player.
const SURPRISE_TIME := 0.35
## Seconds he takes to hand a dish to a customer, or take a plate, as he walks past.
const SERVE_TIME := 0.7
## Seconds he takes to nod to a colleague, and how far his head dips, in degrees.
const NOD_TIME := 0.7
const NOD := 28.0
## Spring that pops the marks in and out (with a little overshoot).
const MARK_STIFFNESS := 320.0
const MARK_DAMPING := 15.0
## The marks are modelled about 0.45 tall; this makes them read from the game camera.
const MARK_SCALE := 1.4

## Which guard this is. A guard sets it from its own outfit export.
@export var outfit := Outfit.WAITER:
	set(value):
		outfit = value
		if _rig:
			_build_rig()
## How quickly he turns to face his movement (higher is snappier).
@export var turn_speed := 10.0
## Speed below which he counts as standing still, in m/s.
@export var still_speed := 0.1
## Without a guard above it, the model plays this state...
@export var demo_state := State.PATROL
## ...walking on the spot at this speed (m/s; 0 stands still).
@export var demo_speed := 0.0

var state := State.PATROL
## 0 standing, 1 walking. Each blend eases between poses so nothing snaps.
var walk_blend := 0.0
var chase_blend := 0.0
var search_blend := 0.0
var caught_blend := 0.0
var style: Dictionary

var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var exclaim: Node3D
var question: Node3D

var _rig: Node3D
var _phase := 0.0
var _time := 0.0
var _surprise := 0.0
## Seconds left of handing over a dish.
var _serving := 0.0
## Seconds left of nodding hello.
var _nodding := 0.0
var _body_rest: Vector3
var _mark_rest: float
var _exclaim_size := 0.0
var _exclaim_speed := 0.0
var _question_size := 0.0
var _question_speed := 0.0


func _ready() -> void:
	# A guard's outfit decides the model's. This also works in the editor, where the
	# guard's own script doesn't run.
	var guard := get_parent()
	if guard and "outfit" in guard:
		outfit = guard.outfit
	_build_rig()


func _build_rig() -> void:
	if _rig:
		remove_child(_rig)
		_rig.free()
	style = STYLES[outfit]
	_rig = RIGS[outfit].instantiate()
	_rig.name = "Rig"
	add_child(_rig)
	body = _rig.get_node("Body")
	head = _rig.get_node("Body/Head")
	arm_l = _rig.get_node("Body/ArmL")
	arm_r = _rig.get_node("Body/ArmR")
	leg_l = _rig.get_node("LegL")
	leg_r = _rig.get_node("LegR")
	exclaim = _rig.get_node("Exclaim")
	question = _rig.get_node("Question")
	_body_rest = body.position
	_mark_rest = exclaim.position.y
	exclaim.visible = false
	question.visible = false
	# So the player can see him coming when the lights are out.
	LightSwitch.never_dark(_rig)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var guard := get_parent()
	if guard is CharacterBody3D and guard.has_method("get_alertness"):
		var alertness: State = guard.get_alertness()
		if alertness == State.CAUGHT:
			# The game over screen pauses the tree: keep lunging behind it.
			process_mode = Node.PROCESS_MODE_ALWAYS
		animate(guard.velocity, guard.global_rotation.y, alertness, delta)
	else:
		animate(-global_basis.z * demo_speed, global_rotation.y, demo_state, delta)


## Advances the animation by delta seconds. velocity is the guard's (world space), look_yaw
## the way he's looking (his vision cone), and new_state how alert he is.
func animate(velocity: Vector3, look_yaw: float, new_state: State, delta: float) -> void:
	if new_state == State.CHASE and state != State.CHASE and state != State.CAUGHT:
		_surprise = 1.0
	state = new_state
	var caught := state == State.CAUGHT
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := 0.0 if caught else flat.length()
	var moving := speed > still_speed

	# Face the way he walks; standing still (or grabbing), the way he looks. The model
	# faces -Z, so this yaw points it along the movement.
	var target_yaw := atan2(-flat.x, -flat.z) if moving else look_yaw
	global_rotation.y = lerp_angle(global_rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))

	walk_blend = move_toward(walk_blend, 1.0 if moving else 0.0, delta * 6.0)
	chase_blend = move_toward(chase_blend, 1.0 if state == State.CHASE or caught else 0.0, delta * 5.0)
	search_blend = move_toward(search_blend, 1.0 if state == State.SEARCH else 0.0, delta * 4.0)
	caught_blend = move_toward(caught_blend, 1.0 if caught else 0.0, delta * 6.0)
	var phase := _phase + speed * float(style.stride_rate) * delta
	# A foot lands each time the legs are furthest apart, twice a cycle.
	var step := floori(phase / PI + 0.5)
	if step != floori(_phase / PI + 0.5):
		stepped.emit(step % 2 == 0)
	_phase = fmod(phase, TAU)
	_time += delta
	_surprise = maxf(_surprise - delta / SURPRISE_TIME, 0.0)
	_serving = maxf(_serving - delta, 0.0) if state == State.PATROL else 0.0
	_nodding = maxf(_nodding - delta, 0.0)

	_pose_legs_and_arms()
	_pose_body()
	_pose_head(look_yaw)
	_pose_marks(delta)


## Reaches out to a customer as he walks past. Returns false if he can't: he's busy with
## another one, or not calmly on his round. His head, which shows the player where he's
## looking, doesn't move.
func serve() -> bool:
	if state != State.PATROL or _serving > 0.0:
		return false
	_serving = SERVE_TIME
	return true


## Nods to someone he takes for a colleague.
func nod() -> void:
	_nodding = NOD_TIME


## Where dishes come from and go back to, in the world: the hand of his carrying arm, which
## is up beside his head on the waiter, with the tray on it.
func tray_position() -> Vector3:
	var side := -1.0 if style.carry_arm == "ArmL" else 1.0
	return _rig.to_global(Vector3(side * 0.42, 1.4, -0.04))


func _pose_legs_and_arms() -> void:
	var leg_degrees := lerpf(style.leg_swing, style.run_leg_swing, chase_blend)
	var swing := sin(_phase) * deg_to_rad(leg_degrees) * walk_blend
	leg_l.rotation.x = swing
	leg_r.rotation.x = -swing

	# Each arm swings against the leg on its own side.
	var free_arm := arm_r if style.carry_arm == "ArmL" else arm_l
	var carry_arm := arm_l if style.carry_arm == "ArmL" else arm_r
	var free_side := 1.0 if free_arm == arm_r else -1.0
	var arm_amount := lerpf(style.arm_swing, style.run_arm_swing, chase_blend)
	var reach := deg_to_rad(85.0) * caught_blend
	free_arm.rotation.x = lerpf(free_side * swing * arm_amount, 0.0, caught_blend) + reach
	# Handing over a dish: the free arm swings up and out, and back, without breaking step.
	var serve_blend := sin(PI * _serving / SERVE_TIME)
	free_arm.rotation.x = lerpf(free_arm.rotation.x, deg_to_rad(80.0), serve_blend)
	free_arm.rotation.z = free_side * deg_to_rad(30.0) * serve_blend

	var carry := lerpf(0.0, style.carry_search, search_blend)
	carry = lerpf(carry, style.carry_chase, chase_blend)
	carry = lerpf(carry, style.carry_caught, caught_blend)
	var shake := sin(_time * 14.0) * float(style.carry_shake) * chase_blend
	carry_arm.rotation.x = deg_to_rad(carry + shake) - free_side * swing * float(style.carry_swing)


func _pose_body() -> void:
	var bob := absf(sin(_phase)) * float(style.bob) * walk_blend
	var breathe := sin(_time * 2.0) * 0.008 * (1.0 - walk_blend)
	var crouch := -0.03 * search_blend
	body.position = _body_rest + Vector3(0.0, bob + breathe + crouch, 0.0)
	var lean := lerpf(style.lean, style.run_lean, chase_blend) * walk_blend
	lean += 8.0 * search_blend + 16.0 * caught_blend
	# Negative X rotation tips the top of the body forward (towards -Z).
	body.rotation.x = -deg_to_rad(lean)
	body.rotation.z = sin(_phase) * deg_to_rad(style.sway) * walk_blend
	# A startled hop off the ground when he first spots the player.
	_rig.position.y = sin(PI * (1.0 - _surprise)) * 0.1 if _surprise > 0.0 else 0.0


func _pose_head(look_yaw: float) -> void:
	# The head turns towards where the guard is really looking, so the player can read his
	# vision cone; a search sweeps it side to side, and standing still he glances about.
	var to_look := clampf(wrapf(look_yaw - global_rotation.y, -PI, PI), -1.2, 1.2)
	var sweep := sin(_time * 3.0) * deg_to_rad(50.0) * search_blend
	var calm := (1.0 - walk_blend) * (1.0 - search_blend) * (1.0 - chase_blend)
	var glance := sin(_time * 0.7) * deg_to_rad(15.0) * calm
	head.rotation.y = to_look + sweep + glance
	# Keep the eyes level against the body's lean, chin up when calm.
	var lean := -body.rotation.x
	head.rotation.x = lean * 0.6 + deg_to_rad(style.chin) * (1.0 - chase_blend)
	head.rotation.x -= sin(PI * _nodding / NOD_TIME) * deg_to_rad(NOD)


func _pose_marks(delta: float) -> void:
	var exclaim_target := 1.0 if state == State.CHASE or state == State.CAUGHT else 0.0
	var question_target := 1.0 if state == State.SEARCH else 0.0
	var acc := MARK_STIFFNESS * (exclaim_target - _exclaim_size) - MARK_DAMPING * _exclaim_speed
	_exclaim_speed += acc * delta
	_exclaim_size += _exclaim_speed * delta
	acc = MARK_STIFFNESS * (question_target - _question_size) - MARK_DAMPING * _question_speed
	_question_speed += acc * delta
	_question_size += _question_speed * delta

	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var bob := sin(_time * 4.0) * 0.03
	for pair in [[exclaim, _exclaim_size, exclaim_target], [question, _question_size, question_target]]:
		var mark: Node3D = pair[0]
		var size: float = pair[1]
		mark.visible = size > 0.05 or pair[2] > 0.0
		if not mark.visible:
			continue
		mark.position.y = _mark_rest + bob
		# Turn the mark's front (-Z) to the camera so it reads from any angle.
		if camera:
			var to_camera := camera.global_position - mark.global_position
			if to_camera.length() > 0.01 and absf(to_camera.normalized().y) < 0.999:
				mark.look_at(camera.global_position, Vector3.UP)
		mark.scale = Vector3.ONE * maxf(size, 0.01) * MARK_SCALE

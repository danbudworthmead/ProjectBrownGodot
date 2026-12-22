extends Node3D
## Procedural animation for the player's commuter model (assets/characters/player/commuter.glb,
## built by tools/blender/build_characters.py). The model is split into parts with their
## origins at the joints: Body (parent of Head, ArmL, ArmR), LegL and LegR.
##
## It reads the parent CharacterBody3D's velocity each physics frame: it turns to face the way
## he's moving, swings his legs and arms in step with the distance covered, and bobs. Standing
## still, he breathes and glances nervously from side to side.

## A foot has come down: the left or the right.
signal stepped(left: bool)

## The same commuter in each uniform. They have the same joints, so changing his clothes only
## means swapping the parts' meshes.
const CLOTHES := {
	Disguise.Kind.NONE: preload("res://assets/characters/player/commuter.glb"),
	Disguise.Kind.COAT: preload("res://assets/characters/player/commuter_coat.glb"),
	Disguise.Kind.SCRUBS: preload("res://assets/characters/player/commuter_scrubs.glb"),
	Disguise.Kind.PORTER: preload("res://assets/characters/player/commuter_porter.glb"),
}
const PARTS := [^"Body", ^"Body/Head", ^"Body/ArmL", ^"Body/ArmR", ^"LegL", ^"LegR"]
## Seconds he takes to spin round into his new clothes.
const CHANGE_TIME := 0.45

## Radians of walk cycle per metre travelled. One full cycle is two steps.
@export var stride_rate := 4.5
## Furthest the legs swing from vertical, in degrees.
@export var leg_swing_degrees := 40.0
## How much the arms swing, as a fraction of the legs. The right arm holds the newspaper.
@export var arm_swing := 0.8
@export var newspaper_arm_swing := 0.25
## How quickly he turns to face his movement (higher is snappier).
@export var turn_speed := 14.0
## Forward lean while walking, in degrees.
@export var lean_degrees := 8.0
## Speed below which he counts as standing still, in m/s.
@export var still_speed := 0.1

@onready var body: Node3D = $Body
@onready var head: Node3D = $Body/Head
@onready var arm_l: Node3D = $Body/ArmL
@onready var arm_r: Node3D = $Body/ArmR
@onready var leg_l: Node3D = $LegL
@onready var leg_r: Node3D = $LegR

## 0 standing still, 1 walking. Eases between the two so poses don't snap.
var walk_blend := 0.0
var _phase := 0.0
var _idle_time := 0.0
var _body_rest: Vector3
## Seconds left of changing his clothes.
var _changing := 0.0


func _ready() -> void:
	_body_rest = body.position
	LightSwitch.never_dark(self)


func _physics_process(delta: float) -> void:
	var mover := get_parent() as CharacterBody3D
	if mover:
		animate(mover.velocity, delta)


## Puts on a uniform, with a twirl.
func wear(kind: Disguise.Kind) -> void:
	var clothes: Node = CLOTHES[kind].instantiate()
	for part: NodePath in PARTS:
		(get_node(part) as MeshInstance3D).mesh = (clothes.get_node(part) as MeshInstance3D).mesh
	clothes.free()
	_changing = CHANGE_TIME


## Advances the animation by delta seconds for a character moving at velocity (world space).
func animate(velocity: Vector3, delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	var moving := speed > still_speed

	if moving:
		# The model faces -Z, so this yaw points it along the movement.
		var target_yaw := atan2(-flat.x, -flat.z)
		global_rotation.y = lerp_angle(global_rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))

	walk_blend = move_toward(walk_blend, 1.0 if moving else 0.0, delta * 6.0)
	var phase := _phase + speed * stride_rate * delta
	# A foot lands each time the legs are furthest apart, twice a cycle.
	var step := floori(phase / PI + 0.5)
	if step != floori(_phase / PI + 0.5):
		stepped.emit(step % 2 == 0)
	_phase = fmod(phase, TAU)
	_idle_time += delta

	var swing := sin(_phase) * deg_to_rad(leg_swing_degrees) * walk_blend
	leg_l.rotation.x = swing
	leg_r.rotation.x = -swing
	arm_l.rotation.x = -swing * arm_swing
	arm_r.rotation.x = swing * newspaper_arm_swing

	var still := 1.0 - walk_blend
	var bob := absf(sin(_phase)) * 0.05 * walk_blend
	var breathe := sin(_idle_time * 2.2) * 0.008 * still
	_changing = maxf(_changing - delta, 0.0)
	var change := 1.0 - _changing / CHANGE_TIME
	body.position = _body_rest + Vector3(0.0, bob + breathe + sin(PI * change) * 0.12, 0.0)
	body.rotation.y = TAU * change
	# Negative X rotation tips the top of the body forward (towards -Z).
	body.rotation.x = -deg_to_rad(lean_degrees) * walk_blend
	# Nervous glances left and right while waiting; eyes front when on the move.
	head.rotation.y = sin(_idle_time * 0.9) * deg_to_rad(25.0) * still
	head.rotation.x = deg_to_rad(lean_degrees * 0.5) * walk_blend

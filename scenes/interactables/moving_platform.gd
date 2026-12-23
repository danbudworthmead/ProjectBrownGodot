class_name MovingPlatform
extends AnimatableBody3D
## Something on a building site that goes back and forth between stops: a deck hanging from a
## crane that carries the player over a pit, a lift that takes him up to a scaffold, or a load
## that swings through a yard and hides him from the guards. Which one it is depends on the
## scene (site_platform, site_lift, crane_panel), and its collision layer:
## - decks are on the Environment layer, so characters stand on them and they block sight.
## - a crane_panel is a wall. It's on the Door layer, like a door's panel, so it blocks sight,
##   and on Interactable and GuardBarrier, so it blocks the player and the guards. It stops for
##   anyone in its way, and guards walk round it (way_round()).
##
## The player rides a deck without doing anything: CharacterBody3D carries him. Guards never
## get on. They have no path to a platform, and GuardBarrier walls keep them out of the pits.
##
## A deck's movement depends only on the time since the level started, so two given the same
## timings always meet in the same place.

## What every wall that moves is in.
const WALLS := &"moving_walls"
const PEOPLE := 1 << 1 | 1 << 2
## How close it gets to someone in its way before it stops.
const GAP := 0.1
## How near a guard gets to a wall before he turns to go round it, and how wide of its end he goes.
const TURN_ASIDE := 1.5
const CLEAR := 0.6

## The stops, measured from where the platform is placed. Always include (0, 0, 0).
@export var stops := PackedVector3Array([Vector3.ZERO, Vector3(4, 0, 0)])
## Go from the last stop straight to the first, instead of back the way it came.
@export var round_trip := false
## In m/s, at its average. It eases in and out of its stops.
@export var speed := 1.6
## Seconds at each stop.
@export var wait_time := 1.8
## Seconds into its journey when the level starts.
@export var head_start := 0.0
## Wait for anyone in its way, so that it can't push them into something.
@export var stops_for_people := false

## It's waiting for someone in its way.
var is_held_up := false

var _start: Transform3D
var _time := 0.0
## The whole journey: {from, to, starts, ends} for each leg, in order.
var _legs: Array[Dictionary] = []
var _length := 0.0


func _ready() -> void:
	_start = transform
	_plan()
	_time = head_start
	# Straight there, before anyone can be standing on it.
	transform = Transform3D(_start.basis, _start * offset_at(_time))


func _physics_process(delta: float) -> void:
	# Characters are only carried along with this on. It isn't on from the start, because then
	# nothing but physics can move the body, not even the script that builds the level.
	if not sync_to_physics:
		sync_to_physics = true
	is_held_up = stops_for_people and _is_someone_ahead(delta)
	if is_held_up:
		return
	_time += delta
	transform = Transform3D(_start.basis, _start * offset_at(_time))


## Where it is after that many seconds, measured from where it was placed.
func offset_at(seconds: float) -> Vector3:
	if _length <= 0.0:
		return stops[0] if stops else Vector3.ZERO
	var now := fposmod(seconds, _length)
	for leg in _legs:
		if now < leg.ends:
			# It waits first, then goes.
			var t := inverse_lerp(leg.starts + wait_time, leg.ends, now)
			return (leg.from as Vector3).lerp(leg.to, smoothstep(0.0, 1.0, t))
	return stops[0]


## Where a guard should walk to next, on his way to a place. It's the place itself, unless a
## moving wall is just ahead of him, and then it's round the nearer end of that. The navmesh
## knows nothing of moving walls.
static func way_round(guard: Node3D, to: Vector3) -> Vector3:
	for wall: MovingPlatform in guard.get_tree().get_nodes_in_group(WALLS):
		var here := wall.to_local(guard.global_position)
		var there := wall.to_local(to)
		var half := wall._get_box().size.x / 2.0
		var side := signf(here.x)
		var off_end := absf(here.x) - half
		if off_end > 0.0 and off_end < TURN_ASIDE and there.x * side < half:
			# He's off one end of it and making for the other. If he'd meet the end head on, he
			# steps aside first: it waits for him, so neither would ever get by.
			var at_end := lerpf(here.z, there.z, off_end / (absf(here.x) - there.x * side))
			var way := 1.0 if there.z >= 0.0 else -1.0
			if absf(at_end) < CLEAR - 0.1 and here.z * way < CLEAR - 0.1:
				# Clear of the end as well, or he'd catch on its corner.
				var aside := wall.to_global(Vector3(maxf(absf(here.x), half + 0.4) * side, 0, CLEAR * way))
				aside.y = to.y
				return aside
		if absf(here.z) > TURN_ASIDE or here.z * there.z >= 0.0:
			continue
		var crossing := lerpf(here.x, there.x, here.z / (here.z - there.z))
		if absf(crossing) > half + CLEAR / 2.0:
			continue
		var end := (half + CLEAR) * (1.0 if here.x + there.x >= 0.0 else -1.0)
		# Along it first, then past its end.
		var is_past := absf(here.x) > half + CLEAR / 2.0 and here.x * end > 0.0
		var next := wall.to_global(Vector3(end, 0, 0.0 if is_past else here.z))
		next.y = to.y
		return next
	return to


## How fast it goes when nobody's in its way, in m/s in the world.
func get_velocity() -> Vector3:
	return _start.basis * (offset_at(_time + 0.1) - offset_at(_time)) * 10.0


## Seconds for the whole journey, back to where it began.
func get_trip_time() -> float:
	return _length


func _get_box() -> BoxShape3D:
	return ($CollisionShape3D as CollisionShape3D).shape


## Whether it would run into someone if it carried on.
func _is_someone_ahead(delta: float) -> bool:
	var motion := _start.basis * (offset_at(_time + delta) - offset_at(_time))
	if motion.is_zero_approx():
		return false
	# A little slimmer than it is, so that leaning on its side doesn't stop it.
	var box := BoxShape3D.new()
	box.size = _get_box().size - Vector3.ONE * GAP
	var ahead := PhysicsShapeQueryParameters3D.new()
	ahead.shape = box
	ahead.collision_mask = PEOPLE
	ahead.transform = $CollisionShape3D.global_transform.translated(motion + motion.normalized() * GAP * 1.5)
	return not get_world_3d().direct_space_state.intersect_shape(ahead, 1).is_empty()


func _plan() -> void:
	_legs.clear()
	_length = 0.0
	var order := Array(stops)
	if not round_trip:
		var back := order.slice(1, order.size() - 1)
		back.reverse()
		order.append_array(back)
	for i in order.size():
		var from: Vector3 = order[i]
		var to: Vector3 = order[(i + 1) % order.size()]
		var leg := {from = from, to = to, starts = _length, ends = 0.0}
		_length += wait_time + from.distance_to(to) / speed
		leg.ends = _length
		_legs.append(leg)

class_name MovingPlatform
extends AnimatableBody3D
## Something on a building site that goes back and forth between stops: a deck hanging from a
## crane that carries the player over a pit, a lift that takes him up to a scaffold, or a load
## that swings through a yard and hides him from the guards. Which one it is depends on the
## scene (site_platform, site_lift, crane_panel), and its collision layer:
## - decks are on the Environment layer, so characters stand on them and they block sight.
## - a crane_panel is on the Door layer, like a door's panel: it blocks sight, but nobody
##   bumps into it, so the player can walk along behind it.
##
## The player rides a deck without doing anything: CharacterBody3D carries him. Guards never
## get on. They have no path to a platform, and GuardBarrier walls keep them out of the pits.
##
## Its movement depends only on the time since the level started, so two platforms given the
## same timings always meet in the same place.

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


## Seconds for the whole journey, back to where it began.
func get_trip_time() -> float:
	return _length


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

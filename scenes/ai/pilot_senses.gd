class_name PilotSenses
extends RefCounted
## What the autopilot sees, ten times a second, as a row of numbers of about -1 to 1. It's told
## what a player can see for himself from the camera overhead: where he is, the way to the next
## thing to do, and the people, cameras, platforms and switches nearby. Directions are the
## world's, which are the screen's and the walk keys' too.
##
## The network is trained on exactly this layout, so changing it means training again
## (training/README.md). training/layout.py names the places the trainer needs to know.

const SIZE := 248
## Physics ticks between looks, and so between decisions.
const TICKS := 6

## The ways to walk, in the order of the pilot's choices: up the screen, then clockwise.
const WAYS: Array[Vector3] = [
	Vector3(0, 0, -1), Vector3(0.70710678, 0, -0.70710678), Vector3(1, 0, 0), Vector3(0.70710678, 0, 0.70710678),
	Vector3(0, 0, 1), Vector3(-0.70710678, 0, 0.70710678), Vector3(-1, 0, 0), Vector3(-0.70710678, 0, -0.70710678),
]
const GUARDS := 5
const CAMERAS := 2
const RAILS := 2
const PLATFORMS := 3
const WALLS := 2
const RAYS := 16
const RAY_LENGTH := 6.0
## How far ahead on the way it looks, in cells of the map.
const AHEAD: Array[int] = [5, 13, 30]
## He notices nothing further away than this.
const REACH := 15.0

## How far off it checks whether anyone can see, each way.
const PEEPS: Array[float] = [1.5, 3.0]
## How high up a guard's eyes are. He looks level (RayToPlayer), so this is how high the player is
## looked for too: a ray to his feet would stop at the floor.
const EYES := Vector3(0, 1.5, 0)
## A guard's VisionArea (guard.tscn): all round him this close, and a wedge in front. The player
## only has to touch it, so it reaches as much further as he's wide.
const SEEN_NEAR := 2.0
const SEEN_FAR := 5.0
const WIDTH := 0.3

const SOLID := 1 | 1 << 4
const SAFE_ZONE := 1 << 5
## What stops a guard from seeing him, as on the guards' RayToPlayer.
const HIDES := 1 | 1 << 5 | 1 << 6

var world: World
var map: PilotMap
var player: CharacterBody3D

var _space: PhysicsDirectSpaceState3D
var _guards: Array[Node3D] = []
var _cameras: Array[SecurityCamera] = []
var _levers: Array[LightSwitch] = []
var _rails: Array[Disguise] = []
var _desks: Array[CameraSwitch] = []
var _platforms: Array[MovingPlatform] = []
## The ones that are walls (crane_panel).
var _walls: Array[MovingPlatform] = []
var _par := 60.0
var _out := PackedFloat32Array()
var _at := 0
var _best_cell := -1
## The places on the way that _look_ahead() told it about.
var _places := PackedVector3Array()


func _init(in_world: World, with_map: PilotMap) -> void:
	world = in_world
	map = with_map
	player = world.player
	_space = world.get_world_3d().direct_space_state
	if world.level >= 0:
		_par = MainMenu.LEVELS[world.level].par
	for node in world.find_children("*", "Node3D", true, false):
		if node is SecurityCamera:
			_cameras.append(node)
		elif node is LightSwitch:
			_levers.append(node)
		elif node is Disguise:
			_rails.append(node)
		elif node is CameraSwitch:
			_desks.append(node)
		elif node is MovingPlatform:
			if node.collision_layer & 1:
				_platforms.append(node)
			else:
				_walls.append(node)
		elif node.is_in_group(World.GUARD_GROUP):
			_guards.append(node)


## The first thing on the map's list that isn't done.
func get_objective() -> int:
	for i in map.objectives.size():
		match map.objectives[i].kind:
			PilotMap.Kind.KEY:
				var key := world.get_node_or_null(map.objectives[i].node)
				if key and not key.is_queued_for_deletion():
					return i
			PilotMap.Kind.GOAL:
				if not world.has_reached_goal:
					return i
			PilotMap.Kind.START:
				return i
	return map.objectives.size() - 1


## How far there is to go to finish the level, in the map's costs, or -1 if he's off the map.
func get_left_to_go() -> int:
	var i := get_objective()
	var cost := map.cost_from(player.global_position, i)
	return -1 if cost >= PilotMap.FAR else cost + map.objectives[i].rest


func look() -> PackedFloat32Array:
	_out.resize(SIZE)
	_out.fill(0.0)
	_at = 0
	var here := player.global_position
	_look_ahead(here)
	_feel_around(here)
	_look_at_self(here)
	_look_at_guards(here)
	_look_at_cameras(here)
	_look_at_things(here)
	_look_at_platforms(here)
	_look_out(here)
	_look_at_walls(here)
	assert(_at == SIZE)
	return _out


func _put(value: float) -> void:
	_out[_at] = clampf(value, -3.0, 3.0)
	_at += 1


func _put_flag(value: bool) -> void:
	_out[_at] = 1.0 if value else 0.0
	_at += 1


## 13 numbers: the way to the next thing to do.
func _look_ahead(here: Vector3) -> void:
	var i := get_objective()
	var objective := map.objectives[i]
	var cell := map.cell_at(here)
	if cell >= 0 and objective.field[cell] < PilotMap.FAR:
		_best_cell = cell
	else:
		# Pressed into a corner between cells: go by the last one.
		cell = _best_cell
	var way := map.way(cell, i, AHEAD[-1] + 1)
	# As far as the next lift, or he'd set off for where it's going before he was on it.
	var climb := 0.0
	for step in range(1, way.size()):
		climb = map.place_of(way[step]).y - map.place_of(way[step - 1]).y
		if climb != 0.0:
			way = way.slice(0, step)
			break
	_places.clear()
	for ahead in AHEAD:
		if way.is_empty():
			_at += 2
			continue
		var place := map.place_of(way[mini(ahead, way.size() - 1)])
		_places.append(place)
		var to := place - here
		_put(to.x / (ahead * PilotMap.STEP))
		_put(to.z / (ahead * PilotMap.STEP))
	var cost: float = objective.field[cell] if cell >= 0 else 0
	_put(cost / PilotMap.COST_PER_METRE / 30.0)
	_put((cost + objective.rest) / PilotMap.COST_PER_METRE / 100.0)
	for kind in 3:
		_put_flag(objective.kind == kind)
	var next := way[mini(AHEAD[0], way.size() - 1)] if way else -1
	_put(climb / PilotMap.DECK)
	_put_flag(map.is_ride(next))


## 8 numbers for whether there's ground to step on, and 16 for how close the walls are.
func _feel_around(here: Vector3) -> void:
	for way in WAYS:
		var from := here + way * 0.55 + Vector3(0, 0.4, 0)
		_put_flag(not _cast(from, from + Vector3(0, -0.8, 0), 1).is_empty())
	var middle := here + Vector3(0, 0.6, 0)
	for i in RAYS:
		var turn := TAU * i / RAYS
		var hit := _cast(middle, middle + Vector3(sin(turn), 0, -cos(turn)) * RAY_LENGTH, SOLID)
		_put(1.0 if hit.is_empty() else hit.position.distance_to(middle) / RAY_LENGTH)


## 11 numbers.
func _look_at_self(here: Vector3) -> void:
	_put(player.velocity.x / 5.0)
	_put(player.velocity.z / 5.0)
	_put_flag(here.y > PilotMap.DECK / 2.0)
	_put_flag(player.is_sinking())
	var point := PhysicsPointQueryParameters3D.new()
	point.position = here + Vector3(0, 0.8, 0)
	point.collision_mask = SAFE_ZONE
	_put_flag(not _space.intersect_point(point, 1).is_empty())
	_put_flag(_platforms.any(_is_on))
	_put_flag(LightSwitch.is_dark_at(player, here))
	_put(world.time / _par)
	for kind in [Disguise.Kind.COAT, Disguise.Kind.SCRUBS, Disguise.Kind.PORTER]:
		_put_flag(player.disguise == kind)


## 13 numbers for each of the nearest five.
func _look_at_guards(here: Vector3) -> void:
	var near := _nearest(_guards, here, GUARDS)
	for guard in near:
		var to: Vector3 = guard.global_position - here
		to.y = 0.0
		var facing: Vector3 = -guard.global_basis.z
		var alertness: int = guard.get_alertness()
		_put_flag(true)
		_put(to.x / 10.0)
		_put(to.z / 10.0)
		_put(1.0 - to.length() / REACH)
		_put(facing.x)
		_put(facing.z)
		_put(guard.velocity.x / 3.0)
		_put(guard.velocity.z / 3.0)
		_put_flag(alertness == GuardModel.State.SEARCH)
		_put_flag(alertness >= GuardModel.State.CHASE)
		_put_flag(_cast(guard.global_position + EYES, here + EYES, HIDES).is_empty())
		_put_flag(guard.player_in_area)
		_put_flag(Disguise.fools(player.disguise, guard.outfit))
	_at += (GUARDS - near.size()) * 13


## 8 numbers for each of the nearest two that are on.
func _look_at_cameras(here: Vector3) -> void:
	var near := _nearest(_cameras.filter(func(camera): return camera.is_on()), here, CAMERAS)
	for camera: SecurityCamera in near:
		var to := camera.global_position - here
		var beam := camera.global_basis * Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(camera.angle))
		_put_flag(true)
		_put(to.x / 8.0)
		_put(to.z / 8.0)
		_put(beam.x)
		_put(beam.z)
		_put(camera.view_range / 8.0)
		_put(camera.suspicion)
		_put_flag(camera.can_see(player))
	_at += (CAMERAS - near.size()) * 8


## 20 numbers: the nearest lever, uniforms, and desk to turn cameras off from.
func _look_at_things(here: Vector3) -> void:
	var levers := _nearest(_levers, here, 1)
	for lever: LightSwitch in levers:
		var to := lever.stand() - here
		_put_flag(true)
		_put(to.x / 10.0)
		_put(to.z / 10.0)
		_put_flag(lever.is_on)
		_put(0.0 if lever.is_on else lever.dark_for / lever.dark_time)
	_at += (1 - levers.size()) * 5
	var rails := _nearest(_rails, here, RAILS)
	for rail: Disguise in rails:
		var to := rail.global_position - here
		_put_flag(true)
		_put(to.x / 10.0)
		_put(to.z / 10.0)
		for kind in [Disguise.Kind.COAT, Disguise.Kind.SCRUBS, Disguise.Kind.PORTER]:
			_put_flag(rail.kind == kind)
	_at += (RAILS - rails.size()) * 6
	var desks := _nearest(_desks.filter(func(desk): return desk.is_on), here, 1)
	for desk: CameraSwitch in desks:
		var to := desk.global_position - here
		_put_flag(true)
		_put(to.x / 10.0)
		_put(to.z / 10.0)
	_at += (1 - desks.size()) * 3


## 10 numbers for each of the nearest three.
func _look_at_platforms(here: Vector3) -> void:
	var near := _nearest(_platforms, here, PLATFORMS)
	for platform: MovingPlatform in near:
		var to := platform.global_position - here
		var soon := platform._start * platform.offset_at(platform._time + 0.1)
		var speed := (soon - platform._start * platform.offset_at(platform._time)) * 10.0
		_put_flag(true)
		_put(to.x / 5.0)
		_put(to.y / PilotMap.DECK)
		_put(to.z / 5.0)
		_put(speed.x / 2.0)
		_put(speed.y / 2.0)
		_put(speed.z / 2.0)
		_put_flag(_is_on(platform))
		var phase := TAU * platform._time / maxf(platform.get_trip_time(), 0.1)
		_put(sin(phase))
		_put(cos(phase))
	_at += (PLATFORMS - near.size()) * 10


## 49 numbers: where the nearest five are off to, how close they really are, which ways he'd be
## walking into somebody's view, and whether anyone's watching the way ahead.
func _look_out(here: Vector3) -> void:
	var near := _nearest(_guards, here, GUARDS)
	for guard in near:
		var next: Vector3 = guard.agent.target_position
		var after := next
		if guard.get_alertness() == GuardModel.State.PATROL and guard.patrol_path:
			var stops: int = guard.patrol_path.get_child_count()
			next = guard.patrol_path.get_child(guard.patrol_path_index % stops).global_position
			after = guard.patrol_path.get_child((guard.patrol_path_index + 1) % stops).global_position
		_put((next.x - here.x) / 10.0)
		_put((next.z - here.z) / 10.0)
		_put((after.x - here.x) / 10.0)
		_put((after.z - here.z) / 10.0)
		var to: Vector3 = guard.global_position - here
		to.y = 0.0
		var close := to.normalized() * exp(-to.length() / 2.5)
		_put(close.x)
		_put(close.z)
	_at += (GUARDS - near.size()) * 6
	for peep in PEEPS:
		for way in WAYS:
			var place := here + way * peep
			_put_flag(near.any(func(guard): return _would_see(guard, place)))
	for i in AHEAD.size():
		_put_flag(i < _places.size() and near.any(func(guard): return _would_see(guard, _places[i])))


## 10 numbers for each of the nearest two walls that move: where it is, which way it lies, how it's
## moving, and how far through its journey it is. The rays only tell how close it is right now.
func _look_at_walls(here: Vector3) -> void:
	var near := _nearest(_walls, here, WALLS)
	for wall: MovingPlatform in near:
		var to := wall.global_position - here
		var along := wall.global_basis.x.abs() * wall._get_box().size.x / 2.0
		var speed := wall.get_velocity()
		_put_flag(true)
		_put(to.x / 5.0)
		_put(to.z / 5.0)
		_put(along.x / 2.0)
		_put(along.z / 2.0)
		_put(speed.x / 2.0)
		_put(speed.z / 2.0)
		_put_flag(wall.is_held_up)
		var phase := TAU * wall._time / maxf(wall.get_trip_time(), 0.1)
		_put(sin(phase))
		_put(cos(phase))
	_at += (WALLS - near.size()) * 10


## Whether a guard would see the player if he were at a place.
func _would_see(guard: Node3D, place: Vector3) -> bool:
	var to := guard.to_local(place)
	if absf(to.y) > 2.0:
		return false
	var ahead := -to.z
	if Vector2(to.x, to.z).length() > SEEN_NEAR + WIDTH and (ahead < 0.0 or ahead > SEEN_FAR + WIDTH
			or absf(to.x) > 1.0 + WIDTH + 3.0 * ahead / SEEN_FAR):
		return false
	return (guard.can_make_out(place) and not Disguise.fools(player.disguise, guard.outfit)
			and _cast(guard.global_position + EYES, place + EYES, HIDES).is_empty())


func _is_on(platform: MovingPlatform) -> bool:
	var to := player.global_position - platform.global_position
	return absf(to.x) < 1.1 and absf(to.z) < 1.1 and absf(to.y) < 0.3


static func _nearest(nodes: Array, here: Vector3, most: int) -> Array:
	var near := []
	for node: Node3D in nodes:
		var distance := node.global_position.distance_squared_to(here)
		if distance < REACH * REACH:
			near.append([distance, node])
	near.sort_custom(func(a, b): return a[0] < b[0])
	return near.slice(0, most).map(func(pair): return pair[1])


func _cast(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))

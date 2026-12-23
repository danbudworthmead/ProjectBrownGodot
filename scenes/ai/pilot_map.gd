class_name PilotMap
extends RefCounted
## What the autopilot knows of a level's layout: everywhere the player can walk, the order to
## fetch the keys in, and how far each spot is from the next thing to do.
##
## It's worked out from the level's colliders on a grid, so no level needs a route written for
## it. A cell is on the ground or up on the scaffolding. Where a MovingPlatform goes counts as
## somewhere to walk, and a lift joins the two heights. It says nothing about guards, or
## where a platform is at the moment: those are for the pilot to deal with.

enum Kind { KEY, GOAL, START }

## The size of a cell, in metres. Small enough to get through the 1 m doorways.
const STEP := 0.2
const DECK := 2.3
## The player's capsule, a little slimmer so that the grid doesn't have to line up with the gaps.
const RADIUS := 0.27
const HEIGHT := 1.4
## The part of the world the grid covers, in x and z.
const AREA := Rect2(-22, -36, 44, 41)
## Environment and Interactable: what the player bumps into, apart from guards.
const SOLID := 1 | 1 << 4
const GROUND := 1

const FAR := 1 << 29
## Costs are whole numbers: this much for a step along a row, so a metre is 50.
const ROW := 10
const DIAGONAL := 14
const COST_PER_METRE := ROW / STEP
## What it costs to take a lift, as much as walking this far.
const LIFT_COST := 200
## Has to be more than the dearest step.
const BUCKETS := 256

const WALKABLE := 1
## Only a platform or a lift ever makes it possible to stand here.
const RIDE := 2

const DECKED := 1
const LIFT := 2

## The things to do, in order: {kind, node (path from the world), door, rect, field, next,
## length, rest, path}. `field` is the cost from each cell, `next` the cell to go to from it,
## `length` the cost from where the last one is done, and `rest` that of all the ones after it.
var objectives: Array[Dictionary] = []
## The cost of the whole level from where the player was.
var total := 0

var _wide := int(AREA.size.x / STEP)
var _deep := int(AREA.size.y / STEP)
var _layer_size := _wide * _deep
var _cells := PackedByteArray()
## Which locked door fills a cell, counted from 1.
var _locks := PackedByteArray()
var _weights := PackedInt32Array()
## Whether a platform goes there (DECKED), and takes him from one height to the other (LIFT).
var _lifts := PackedByteArray()
var _layers := 1
var _space: PhysicsDirectSpaceState3D
var _body := PhysicsShapeQueryParameters3D.new()
var _moving: Array[RID] = []


## Works a level out. The physics server has to know about its colliders already, so wait for a
## physics frame after adding it to the tree. False if there's no way to finish it.
func build(world: World) -> bool:
	_space = world.get_world_3d().direct_space_state
	var doors: Array[Node3D] = []
	var keys: Array[KeyPickup] = []
	var platforms: Array[MovingPlatform] = []
	for node in world.find_children("*", "Node3D", true, false):
		if node is KeyPickup:
			if not node.is_queued_for_deletion():
				keys.append(node)
		elif node is MovingPlatform:
			# A wall that moves is never in the way for long, so it isn't part of the map.
			_moving.append(node.get_rid())
			if node.collision_layer & GROUND:
				platforms.append(node)
		elif node.has_method("unlock") and node.locked:
			doors.append(node)
	_map_cells(world, doors, platforms)
	return _plan(world, doors, keys)


## The cell nearest to a place that he can stand in, or -1.
func cell_at(place: Vector3) -> int:
	var layer := 1 if _layers > 1 and place.y > DECK / 2.0 else 0
	var x := int((place.x - AREA.position.x) / STEP)
	var z := int((place.z - AREA.position.y) / STEP)
	var best := -1
	var best_distance := INF
	for reach in [0, 1, 3]:
		for dz in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var cell := _cell(x + dx, z + dz, layer)
				if cell < 0 or not _cells[cell]:
					continue
				var distance := place_of(cell).distance_squared_to(place)
				if distance < best_distance:
					best_distance = distance
					best = cell
		if best >= 0:
			return best
	return -1


func place_of(cell: int) -> Vector3:
	var flat := cell % _layer_size
	return Vector3(AREA.position.x + (flat % _wide + 0.5) * STEP, DECK if cell >= _layer_size else 0.0,
			AREA.position.y + (flat / _wide + 0.5) * STEP)


## Whether he can only stand there on a platform.
func is_ride(cell: int) -> bool:
	return cell >= 0 and _cells[cell] == RIDE


## The cost from a place to finishing an objective, or FAR.
func cost_from(place: Vector3, objective: int) -> int:
	var cell := cell_at(place)
	return FAR if cell < 0 else objectives[objective].field[cell]


## The cells on the way from one to an objective, at most `most` of them.
func way(cell: int, objective: int, most := 1 << 20) -> PackedInt32Array:
	var next: PackedInt32Array = objectives[objective].next
	var cells := PackedInt32Array()
	while cell >= 0 and cells.size() < most:
		cells.append(cell)
		cell = next[cell]
	return cells


func _cell(x: int, z: int, layer: int) -> int:
	if x < 0 or z < 0 or x >= _wide or z >= _deep:
		return -1
	return layer * _layer_size + z * _wide + x


func _map_cells(world: World, doors: Array[Node3D], platforms: Array[MovingPlatform]) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	_body.shape = capsule
	_body.collision_mask = SOLID
	var exclude := _moving.duplicate()
	for door in doors:
		if door._lock_blocker:
			exclude.append(door._lock_blocker.get_rid())
	_body.exclude = exclude

	for platform in platforms:
		for stop in platform.stops:
			if absf(stop.y) > 1.0:
				_layers = 2
	var size := _layer_size * _layers
	_cells.resize(size)
	_locks.resize(size)
	_lifts.resize(size)
	_weights.resize(size)
	_weights.fill(ROW)
	for platform in platforms:
		_map_ride(platform)
	_flood(world.player.global_position)
	for i in doors.size():
		_map_lock(doors[i], i + 1)
	_weigh()


## Marks where a platform goes, whether or not he fits there. _flood() sees to that.
func _map_ride(platform: MovingPlatform) -> void:
	var is_lift := platform.stops.size() > 1 and Array(platform.stops).any(func(stop): return absf(stop.y) > 1.0)
	var half := 1.0
	var count := platform.stops.size()
	for i in count:
		var from := platform._start * platform.stops[i]
		var to := platform._start * platform.stops[(i + 1) % count]
		if i == count - 1 and not platform.round_trip:
			to = from
		var least := Vector2(minf(from.x, to.x) - half, minf(from.z, to.z) - half)
		var most := Vector2(maxf(from.x, to.x) + half, maxf(from.z, to.z) + half)
		for layer in _layers:
			for z in range(int((least.y - AREA.position.y) / STEP), int((most.y - AREA.position.y) / STEP) + 1):
				for x in range(int((least.x - AREA.position.x) / STEP), int((most.x - AREA.position.x) / STEP) + 1):
					var cell := _cell(x, z, layer)
					if cell < 0 or (layer == 1 and not is_lift):
						continue
					# He's only sure to go up with it if he's well on.
					var at := place_of(cell)
					var is_well_on := absf(at.x - from.x) < 0.6 and absf(at.z - from.z) < 0.6
					_lifts[cell] = LIFT if is_lift and is_well_on else maxi(_lifts[cell], DECKED)


## Finds every cell he can get to from a place, going through locked doors.
func _flood(from: Vector3) -> void:
	var tried := PackedByteArray()
	tried.resize(_cells.size())
	var start := _cell(int((from.x - AREA.position.x) / STEP), int((from.z - AREA.position.y) / STEP),
			1 if _layers > 1 and from.y > DECK / 2.0 else 0)
	if start < 0:
		return
	var todo := PackedInt32Array([start])
	tried[start] = 1
	while not todo.is_empty():
		var cell := todo[-1]
		todo.remove_at(todo.size() - 1)
		_cells[cell] = _stands_at(cell)
		if not _cells[cell]:
			continue
		var x := cell % _layer_size % _wide
		var nexts := [cell - 1 if x > 0 else -1, cell + 1 if x < _wide - 1 else -1, cell - _wide, cell + _wide]
		if _lifts[cell] == LIFT:
			nexts.append(cell + _layer_size if cell < _layer_size else cell - _layer_size)
		var layer := cell / _layer_size
		for i in nexts.size():
			var next: int = nexts[i]
			if next < 0 or next >= _cells.size() or (i < 4 and next / _layer_size != layer) or tried[next]:
				continue
			tried[next] = 1
			todo.append(next)


func _stands_at(cell: int) -> int:
	var place := place_of(cell)
	_body.transform.origin = place + Vector3(0, 0.15 + HEIGHT / 2.0, 0)
	if not _space.intersect_shape(_body, 1).is_empty():
		return 0
	var down := PhysicsRayQueryParameters3D.create(place + Vector3(0, 0.3, 0), place + Vector3(0, -0.3, 0), GROUND, _moving)
	if not _space.intersect_ray(down).is_empty():
		return WALKABLE
	return RIDE if _lifts[cell] else 0


func _map_lock(door: Node3D, number: int) -> void:
	var half := Vector3(0.5 + 0.3, 0, 0.06 + 0.3)
	for cell in _layer_size:
		if not _cells[cell]:
			continue
		var at: Vector3 = door.to_local(place_of(cell))
		if absf(at.x - 0.5) < half.x and absf(at.z) < half.z:
			_locks[cell] = number


## Makes it dearer to go right beside things, so that the way goes down the middle of doorways.
func _weigh() -> void:
	for cell in _cells.size():
		if not _cells[cell]:
			continue
		var layer := cell / _layer_size
		var flat := cell % _layer_size
		var x := flat % _wide
		var z := flat / _wide
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var near := _cell(x + step.x, z + step.y, layer)
			if near < 0 or not _cells[near]:
				_weights[cell] = ROW + 8
				break
			near = _cell(x + step.x * 2, z + step.y * 2, layer)
			if near < 0 or not _cells[near]:
				_weights[cell] = ROW + 3


## The keys nearest first, each one as soon as it can be reached, until the Goal can be.
func _plan(world: World, doors: Array[Node3D], keys: Array[KeyPickup]) -> bool:
	var locked := {}
	for i in doors.size():
		locked[i + 1] = true
	var here := cell_at(world.player.global_position)
	if here < 0:
		return false
	var goal := _seeds(world.get_node("Goal"))
	var is_finished := world.has_reached_goal
	while not is_finished:
		var reach := _spread(PackedInt32Array([here]), locked)
		if _nearest(goal, reach.field) >= 0:
			here = _add(world, Kind.GOAL, world.get_node("Goal"), null, goal, locked, here)
			break
		var best: KeyPickup
		var best_cost := FAR
		for key in keys:
			var number := doors.find(key.door) + 1
			if not locked.has(number):
				continue
			var cell := _nearest(_seeds(key), reach.field)
			if cell >= 0 and reach.field[cell] < best_cost:
				best_cost = reach.field[cell]
				best = key
		if best == null:
			return false
		here = _add(world, Kind.KEY, best, best.door, _seeds(best), locked, here)
		locked.erase(doors.find(best.door) + 1)
	var start := _seeds(world.get_node("Start"))
	if _nearest(start, _spread(PackedInt32Array([here]), locked).field) < 0:
		return false
	_add(world, Kind.START, world.get_node("Start"), null, start, locked, here)
	for i in range(objectives.size() - 1, -1, -1):
		objectives[i].rest = total
		total += objectives[i].length
	return true


## Adds an objective, and returns the cell where he'll be once it's done.
func _add(world: World, kind: Kind, node: Node3D, door: Node3D, seeds: PackedInt32Array, locked: Dictionary, from: int) -> int:
	var spread := _spread(seeds, locked)
	var objective := {kind = kind, node = world.get_path_to(node), door = world.get_path_to(door) if door else NodePath(),
			field = spread.field, next = spread.next, length = spread.field[from], rest = 0, path = PackedInt32Array()}
	objectives.append(objective)
	objective.path = way(from, objectives.size() - 1)
	return objective.path[-1]


## The cells where he sets off an area by standing in them.
func _seeds(area: Node3D) -> PackedInt32Array:
	var shape: CollisionShape3D = area.get_node("CollisionShape3D")
	var box: AABB = shape.global_transform * AABB(-shape.shape.size / 2.0, shape.shape.size)
	var cells := PackedInt32Array()
	for layer in _layers:
		var height := DECK if layer else 0.0
		if box.position.y > height + 1.5 or box.end.y < height + 0.1:
			continue
		for z in range(int((box.position.z - AREA.position.y) / STEP), int((box.end.z - AREA.position.y) / STEP) + 1):
			for x in range(int((box.position.x - AREA.position.x) / STEP), int((box.end.x - AREA.position.x) / STEP) + 1):
				var cell := _cell(x, z, layer)
				if cell >= 0 and _cells[cell]:
					cells.append(cell)
	return cells


static func _nearest(cells: PackedInt32Array, field: PackedInt32Array) -> int:
	var best := -1
	var least := FAR
	for cell in cells:
		if field[cell] < least:
			least = field[cell]
			best = cell
	return best


## The cost to the nearest of some cells from every other, and the way there.
func _spread(seeds: PackedInt32Array, locked: Dictionary) -> Dictionary:
	var field := PackedInt32Array()
	field.resize(_cells.size())
	field.fill(FAR)
	var next := PackedInt32Array()
	next.resize(_cells.size())
	next.fill(-1)
	var buckets: Array[PackedInt32Array] = []
	buckets.resize(BUCKETS)
	for cell in seeds:
		field[cell] = 0
		buckets[0].append(cell)
	var waiting := seeds.size()
	var cost := 0
	while waiting > 0:
		var bucket := buckets[cost % BUCKETS]
		buckets[cost % BUCKETS] = PackedInt32Array()
		waiting -= bucket.size()
		for cell in bucket:
			if field[cell] != cost:
				continue
			var base := cell - cell % _layer_size
			var flat := cell - base
			var x := flat % _wide
			if x == 0 or x == _wide - 1 or flat < _wide or flat >= _layer_size - _wide:
				continue
			var row_cost := cost + _weights[cell]
			var diagonal_cost := cost + _weights[cell] * DIAGONAL / ROW
			var open := [_is_open(cell - 1, locked), _is_open(cell + 1, locked),
					_is_open(cell - _wide, locked), _is_open(cell + _wide, locked)]
			for i in 8:
				var near: int
				var near_cost := row_cost
				match i:
					0: near = cell - 1 if open[0] else -1
					1: near = cell + 1 if open[1] else -1
					2: near = cell - _wide if open[2] else -1
					3: near = cell + _wide if open[3] else -1
					4: near = cell - _wide - 1 if open[0] and open[2] and _is_open(cell - _wide - 1, locked) else -1
					5: near = cell - _wide + 1 if open[1] and open[2] and _is_open(cell - _wide + 1, locked) else -1
					6: near = cell + _wide - 1 if open[0] and open[3] and _is_open(cell + _wide - 1, locked) else -1
					7: near = cell + _wide + 1 if open[1] and open[3] and _is_open(cell + _wide + 1, locked) else -1
				if i > 3:
					near_cost = diagonal_cost
				if near >= 0 and near_cost < field[near]:
					field[near] = near_cost
					next[near] = cell
					buckets[near_cost % BUCKETS].append(near)
					waiting += 1
			if _lifts[cell] == LIFT:
				var other := cell + _layer_size if base == 0 else cell - _layer_size
				if _cells[other] and cost + LIFT_COST < field[other]:
					field[other] = cost + LIFT_COST
					next[other] = cell
					buckets[(cost + LIFT_COST) % BUCKETS].append(other)
					waiting += 1
		cost += 1
	return {field = field, next = next}


func _is_open(cell: int, locked: Dictionary) -> bool:
	return _cells[cell] != 0 and (_locks[cell] == 0 or not locked.has(_locks[cell]))

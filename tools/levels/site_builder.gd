extends "res://tools/levels/level_builder.gd"
## What the building site levels (11 to 15) have over the diners: pits of wet cement with
## platforms swinging over them, lifts, scaffolding above the guards' heads, and crane loads to
## walk behind. See docs/levels/building_sites.md.
##
## Set `pits` before calling ground_and_street(), which cuts the ground and every floor round
## them, then call dig() to fill them in. Nothing that moves, and none of the scaffolding, goes
## under Environment, so none of it is baked into the navmesh. Guards stay on the ground.

const SITE := "res://scenes/props/site/%s.tscn"
const PIT := "res://scenes/interactables/pit.tscn"
const PLATFORM := "res://scenes/interactables/site_platform.tscn"
const LIFT := "res://scenes/interactables/site_lift.tscn"
const PANEL := "res://scenes/interactables/crane_panel.tscn"
const SCAFFOLD := "res://scenes/structures/site/%s.tscn"

const SLAB := Color("#9babb2")
const SLAB_DARK := Color("#90a0a8")
const DIRT := Color("#966c6c")
const DIRT_DARK := Color("#8d6464")
const STONE := Color("#625565")
const PLY := Color("#ab947a")
const PLY_DARK := Color("#a0896f")

## The top of the scaffolding's boards, and how high a lift has to go to be level with them.
const DECK_HEIGHT := 2.3
const LIFT_TRAVEL := 2.28


func _initialize() -> void:
	wall_kit = "site"
	front_door = DOOR_SOLID
	street_props = false
	super()


func site(prop_name: String, parent: Node, pos: Vector3, rot_y := 0.0) -> Node3D:
	return place(SITE % prop_name, parent, pos, rot_y)


func slab() -> StandardMaterial3D:
	return checker_material(SLAB, SLAB_DARK, 2.0)


func dirt() -> StandardMaterial3D:
	return checker_material(DIRT, DIRT_DARK, 0.5)


func ply() -> StandardMaterial3D:
	return checker_material(PLY, PLY_DARK, 1.0)


## A room's floor laid on top of another floor, for a cabin or a washroom in a yard.
func room_floor_above(parent: Node, name: String, x0: float, z0: float, x1: float, z1: float, material: Material) -> void:
	room_floor(parent, name, x0, z0, x1, z1, material)
	parent.get_node(name).position.y = 0.018


## Puts the cement in every hole in `pits`.
func dig() -> void:
	for i in pits.size():
		var centre := pits[i].get_center()
		var pit := place(PIT, apart("Pits"), Vector3(centre.x, 0, centre.y), 0, "Pit%d" % (i + 1))
		pit.size = pits[i].size
		var neighbours: Array[Rect2] = []
		for other in pits:
			if other != pits[i] and other.grow(0.01).intersects(pits[i]):
				neighbours.append(Rect2(other.position - centre, other.size))
		pit.joined = neighbours


# -- things that move -------------------------------------------------------------

## A 2 x 2 deck on a crane. `at` is where its middle starts, and `stops` where else it goes,
## both as (x, z) in the level. Its edge has to come right up to the ground, so stop it with
## its middle 1 m from a pit's edge.
func platform(name: String, at: Vector2, stops: Array, speed := 1.7, wait := 1.8, head_start := 0.0,
		round_trip := false) -> Node3D:
	var node := place(PLATFORM, apart("Platforms"), Vector3(at.x, 0, at.y), 0, name)
	_set_route(node, at, stops, speed, wait, head_start, round_trip)
	return node


## A concrete wall panel, 4 m long along X (or Z with rot_y 90), swinging between stops. It
## hides whoever is behind it, and nobody can walk through it. Give it a route along its own
## length, so that it never sweeps anyone aside.
func panel(name: String, at: Vector2, stops: Array, rot_y := 0.0, speed := 1.4, wait := 1.5, head_start := 0.0) -> Node3D:
	var node := place(PANEL, apart("Platforms"), Vector3(at.x, 0, at.y), rot_y, name)
	_set_route(node, at, stops, speed, wait, head_start, false)
	return node


func _set_route(node: Node3D, at: Vector2, stops: Array, speed: float, wait: float, head_start: float,
		round_trip: bool) -> void:
	# The platform measures its stops in its own space, so turn them back if it's turned.
	var back := node.basis.inverse()
	var route := PackedVector3Array([Vector3.ZERO])
	for stop: Vector2 in stops:
		route.append((back * Vector3(stop.x - at.x, 0, stop.y - at.y)).snappedf(0.001))
	node.stops = route
	node.speed = speed
	node.wait_time = wait
	node.head_start = head_start
	node.round_trip = round_trip


## A lift from the ground up to the scaffolding. Guards walk round it.
func lift(name: String, x: float, z: float, wait := 2.2, head_start := 0.0) -> Node3D:
	var node := place(LIFT, apart("Platforms"), Vector3(x, 0, z), 0, name)
	node.stops = PackedVector3Array([Vector3.ZERO, Vector3(0, LIFT_TRAVEL, 0)])
	node.speed = 1.3
	node.wait_time = wait
	node.head_start = head_start
	# Out of the guards' way: a low box that only they notice, which also cuts the navmesh.
	box_body(env, name + "Base", Vector3(x, 0.3, z), Vector3(1.9, 0.6, 1.9))
	var body: StaticBody3D = env.get_node(name + "Base")
	body.collision_layer = 0
	body.set_collision_layer_value(Pit.GUARD_BARRIER, true)
	body.collision_mask = 0
	return node


# -- scaffolding ------------------------------------------------------------------

## A walkway of 2 m bays, given by their centres (x, z), with rails round the outside. A rail
## is left out next to each of `gaps`, points on the edge where the player gets on or off.
func scaffold(name: String, bays: Array, gaps := []) -> void:
	var parent := group(apart("Scaffolding"), name)
	for bay: Vector2 in bays:
		place(SCAFFOLD % "scaffold_deck", parent, Vector3(bay.x, 0, bay.y))
		for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			if bays.has(bay + side * 2):
				continue
			var edge := bay + side
			if gaps.any(func(gap: Vector2): return gap.distance_to(edge) < 0.6):
				continue
			var inset := edge - side * 0.06
			place(SCAFFOLD % "scaffold_rail", parent, Vector3(inset.x, 0, inset.y), 90.0 if side.x else 0.0)


# -- outside ----------------------------------------------------------------------

## A site's outside: hoarding, mud, machinery and a crane.
func yard(half_width: float, z_back: float, random_seed: int) -> Dresser:
	var out := Dresser.new(self, half_width, z_back, random_seed)
	out.ground()
	out.perimeter("site/fence_site", "site/fence_site", "fence_chain")
	out.on_front("site/facade_site", 4, 1.2)
	out.put("site/site_sign", -2.2, -2.3, 180)
	out.put("site/site_barrier", 4.4, 0.7, 180)
	out.put("site/site_barrier", -4.4, 0.7, 180)
	for side in [-1, 1]:
		out.put("traffic_cone", side * 2.0, 1.0)
		out.put("street_lamp", side * 5.0, 11.4, 0)
		out.paving("Mud%s" % ("East" if side > 0 else "West"), side * (half_width + 1.2), -4.0,
				side * (half_width + 5.5), z_back, Dresser.YARD)
	return out


func finish_yard(out: Dresser) -> void:
	out.outer_trees(["tree_round", "tree_pine", "tree_pine", "bush"])
	out.scatter(35, ["grass_tuft", "grass_tuft", "grass_tuft", "rock", "rock", "bush"])

extends "res://tools/levels/level_builder.gd"
## What the office levels (6 to 10) have over the diners: desks with people at them, cubicles,
## glass partitions and security cameras. See docs/levels/offices.md.
##
## Heights are what matters here. Guards and cameras see over desks. Cubicle partitions,
## filing cabinets and bookshelves hide the player from both. Glass hides nothing.

const OFFICE := "res://scenes/props/office/%s.tscn"
const SWITCH := "res://scenes/interactables/camera_switch.tscn"
const WORKER := "res://scenes/characters/worker/worker.tscn"

const CARPET_GREY := Color("#7f708a")
const CARPET_GREY_DARK := Color("#756780")
const CARPET_NAVY := Color("#484a77")
const CARPET_NAVY_DARK := Color("#41436d")
const CARPET_GREEN := Color("#547e64")
const CARPET_GREEN_DARK := Color("#4c745c")
const MARBLE := Color("#c7dcd0")
const MARBLE_DARK := Color("#b4cbc2")
const VINYL := Color("#9babb2")
const SERVER_TILE := Color("#374e4a")

## A piece for wall_x() and wall_z(): see-through walls, and one with a doorway.
const GLASS := "glass_wall"
const GLASS_DOOR := "glass_wall_door"
## An empty cubicle: see cubicles().
const NOOK := -2

var _workers := 0


func _initialize() -> void:
	wall_kit = "office"
	super()


func office(prop_name: String, parent: Node, pos: Vector3, rot_y := 0.0) -> Node3D:
	return place(OFFICE % prop_name, parent, pos, rot_y)


## Carpet tiles, a metre across, in two shades close enough to read as one colour.
func carpet(light: Color, dark: Color) -> StandardMaterial3D:
	var material := checker_material(light, dark, 1.0)
	material.roughness = 1.0
	return material


# -- furniture -------------------------------------------------------------------

## A desk with its chair. Unturned, whoever sits at it is on its south side, facing north.
## Give it a Look to put someone there.
func desk(parent: Node, x: float, z: float, rot_y := 0.0, look := -1, kind := "desk") -> void:
	var turn := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
	var at := Vector3(x, 0, z)
	var seat := at + turn * Vector3(0, 0, 0.68 if kind == "desk" else 0.8)
	office(kind, parent, at, rot_y)
	office("office_chair", parent, seat, rot_y)
	if look >= 0:
		_seat_worker(seat, rot_y, look)


func _seat_worker(seat: Vector3, rot_y: float, look: int) -> void:
	_workers += 1
	var worker := place(WORKER, apart("Workers"), seat, rot_y, "Worker%d" % _workers)
	worker.look = look


## Two desks back to back, 1.6 x 2.9 with the chairs, and whoever sits at them: the one on
## the south side, then the one on the north. With `screen`, a partition between them.
func pod(parent: Node, x: float, z: float, south := -1, north := -1, screen := false) -> void:
	var gap := 0.43 if screen else 0.38
	desk(parent, x, z + gap, 0, south)
	desk(parent, x, z - gap, 180, north)
	if screen:
		office("partition", parent, Vector3(x, 0, z))


## Cubicle partitions along X on the line z, from x0 to x1 (a whole number of metres).
func screens_x(parent: Node, z: float, x0: float, x1: float) -> void:
	_screens(parent, Vector3(x0, 0, z), Vector3.RIGHT, x1 - x0, 0)


## The same along Z on the line x, from z0 (the south end) north to z1.
func screens_z(parent: Node, x: float, z0: float, z1: float) -> void:
	_screens(parent, Vector3(x, 0, z0), Vector3.FORWARD, z0 - z1, 90)


func _screens(parent: Node, start: Vector3, way: Vector3, length: float, rot_y: float) -> void:
	var done := 0.0
	while length - done > 0.9:
		var long := length - done >= 1.9
		office("partition" if long else "partition_short", parent, start + way * (done + (1.0 if long else 0.5)), rot_y)
		done += 2.0 if long else 1.0


## A row of cubicles along X, back to back along a partition on the line z, starting at x0.
## Each is 2 m wide and 1 m deep, open to the aisle. `south` and `north` say what's in each,
## from the west: a Look for a worker at a desk, -1 for an empty desk, or NOOK for an empty
## cubicle, which is somewhere to hide.
func cubicles(parent: Node, x0: float, z: float, south: Array, north: Array) -> void:
	for i in south.size():
		var x := x0 + 1.0 + 2.0 * i
		office("partition", parent, Vector3(x, 0, z))
		if south[i] != NOOK:
			desk(parent, x, z + 0.43, 0, south[i])
		if north[i] != NOOK:
			desk(parent, x, z - 0.43, 180, north[i])
	for i in south.size() + 1:
		office("partition", parent, Vector3(x0 + 2.0 * i, 0, z), 90)


## A meeting table with chairs down both long sides. `looks` puts people in them, west to
## east down the south side and then the north, with -1 for an empty chair.
func meeting_set(parent: Node, x: float, z: float, rot_y := 0.0, looks := []) -> void:
	var turn := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
	var at := Vector3(x, 0, z)
	office("meeting_table", parent, at, rot_y)
	for i in 6:
		var south := i < 3
		var seat := at + turn * Vector3(-0.95 + 0.95 * (i % 3), 0, 1.0 if south else -1.0)
		office("office_chair", parent, seat, rot_y + (0.0 if south else 180.0))
		if i < looks.size() and looks[i] >= 0:
			_seat_worker(seat, rot_y + (0.0 if south else 180.0), looks[i])


# -- security --------------------------------------------------------------------

## The desk that turns `cameras` off. Unturned, its screens face south.
func camera_switch(parent: Node, name: String, pos: Vector3, rot_y: float, cameras: Array) -> Node3D:
	var node := place(SWITCH, parent, pos, rot_y, name)
	var typed: Array[Node3D] = []
	typed.assign(cameras)
	node.cameras = typed
	return node


# -- outside ----------------------------------------------------------------------

## An office's outside: hedges, lawns, a car park and some planters. Returns the Dresser, so a
## level can add its own props before it calls finish_grounds().
func grounds(half_width: float, z_back: float, random_seed: int, sign_name: String, sign_x: float) -> Dresser:
	var out := Dresser.new(self, half_width, z_back, random_seed)
	out.ground()
	out.perimeter("hedge", "hedge", "hedge")
	out.on_front("office/" + sign_name, sign_x, 1.2)
	for side in [-1, 1]:
		out.put("topiary_cone", side * 1.7, -2.35)
		out.put("street_lamp", side * (half_width + 3.4), 1.6, 90 * side)
		out.put("street_lamp", side * 5.0, 11.4, 0)
	out.put("bike_rack", -half_width - 1.0, -1.6, 0)
	out.put("ac_unit", -3.0, z_back - 0.15, 0)
	out.put("ac_unit", -1.7, z_back - 0.15, 0)
	return out


## Trees and planting. Last, so they keep off everything else.
func finish_grounds(out: Dresser, kinds := ["tree_round", "tree_round", "tree_blossom", "bush"]) -> void:
	out.outer_trees(kinds)
	out.scatter(50)

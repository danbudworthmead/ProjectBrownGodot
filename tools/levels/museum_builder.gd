extends "res://tools/levels/level_builder.gd"
## What the museum levels (16 to 20) have over the others: exhibits, paintings, and light
## switches that turn whole rooms dark. It's night outside. See docs/levels/museums.md.
##
## The guards look over anything lower than 1.5 m, so only the taller exhibits hide the player.

const MUSEUM := "res://scenes/props/museum/%s.tscn"
const OFFICE := "res://scenes/props/office/%s.tscn"
const SWITCH := "res://scenes/interactables/light_switch.tscn"
const WATCHMAN := GuardModel.Outfit.WATCHMAN
const CURATOR := GuardModel.Outfit.CURATOR

const PARQUET := Color("#a77b5b")
const PARQUET_DARK := Color("#9c7153")
const MARBLE := Color("#c7dcd0")
const MARBLE_DARK := Color("#9babb2")
const CARPET_WINE := Color("#7a3045")
const CARPET_WINE_DARK := Color("#722c40")
const SLATE := Color("#625565")
const SLATE_DARK := Color("#5a4e5d")

## The night over everything outside the building.
const NIGHT_SKY := Color("#1f2347")
const NIGHT_DEPTH := 0.86
## How far the outer walls' faces are from their lines, and how far the night keeps off them. If
## it ended on a face, rounding would put each pixel of the wall in or out of it by chance.
const WALL_FACE := 0.1
const NIGHT_GAP := 0.02


func _initialize() -> void:
	wall_kit = "museum"
	super()


func museum(prop_name: String, parent: Node, x: float, z: float, rot_y := 0.0) -> Node3D:
	return place(MUSEUM % prop_name, parent, Vector3(x, 0, z), rot_y)


## Hangs something on a wall, from `x` and `z` on the wall's face. 180 faces it south, 0
## north, -90 east and 90 west.
func hang(prop_name: String, parent: Node, x: float, z: float, rot_y := 180.0, y := 0.75) -> Node3D:
	return place(MUSEUM % prop_name, parent, Vector3(x, y, z), rot_y)


func parquet() -> StandardMaterial3D:
	return checker_material(PARQUET, PARQUET_DARK, 0.5)


func marble() -> StandardMaterial3D:
	return checker_material(MARBLE, MARBLE_DARK, 1.0)


func soft(light: Color, dark: Color) -> StandardMaterial3D:
	var material := checker_material(light, dark, 1.0)
	material.roughness = 1.0
	return material


## A lever on a wall that turns the lights out in the named rooms (see room_floor()). (x, z) is
## on the wall's centre line and rot_y the way it faces, as for camera().
func light_switch(name: String, x: float, z: float, rot_y: float, floors: Array, dark_time := 14.0) -> Node3D:
	var lever := place(SWITCH, apart("LightSwitches"), Vector3(x, 0, z), rot_y, name)
	var typed: Array[Rect2] = []
	typed.assign(floors.map(func(floor_name: String) -> Rect2: return rooms[floor_name]))
	lever.rooms = typed
	lever.dark_time = dark_time
	return lever


## A second lever for the same lights, for the far side of a door that's watched.
func two_way(lever: Node3D, x: float, z: float, rot_y: float) -> Node3D:
	var twin := place(SWITCH, apart("LightSwitches"), Vector3(x, 0, z), rot_y, lever.name + "Inside")
	twin.rooms = lever.rooms
	twin.dark_time = lever.dark_time
	twin.twin = lever
	lever.twin = twin
	return twin


# -- outside ----------------------------------------------------------------------

## A museum's outside, at night. Returns the Dresser, so a level can add its own props before it
## calls finish_grounds().
func grounds(half_width: float, z_back: float, random_seed: int, sign_name: String, sign_x: float) -> Dresser:
	var out := Dresser.new(self, half_width, z_back, random_seed)
	out.ground()
	out.perimeter("hedge", "hedge", "hedge")
	out.on_front("museum/" + sign_name, sign_x, 1.2)
	for side in [-1, 1]:
		out.put("topiary_ball", side * 1.7, -2.35)
		out.put("street_lamp", side * (half_width + 3.4), 1.6, 90 * side)
		out.put("street_lamp", side * 5.0, 11.4, 0)
	out.put("bike_rack", -half_width - 1.0, -1.6, 0)
	return out


## Trees and planting, then the dark. Last, so they keep off everything else.
func finish_grounds(out: Dresser, kinds := ["tree_round", "tree_pine", "tree_round", "bush"]) -> void:
	out.outer_trees(kinds)
	out.scatter(45)
	var sky := group(out.root, "Night")
	var off := WALL_FACE + NIGHT_GAP
	var w: float = out.half_width + off
	var front := -3.0 + off
	var back: float = out.z_back - off
	# A metre past the edges of the ground, which would show as a bright line.
	for part in [
		["Front", Rect2(-76, front, 152, 61 - front)], ["Back", Rect2(-76, -76, 152, 76 + back)],
		["East", Rect2(w, back - 0.1, 76 - w, front - back + 0.2)], ["West", Rect2(-76, back - 0.1, 76 - w, front - back + 0.2)],
	]:
		var shade := LightSwitch.make_shade(part[1], 9.0, NIGHT_SKY, NIGHT_DEPTH)
		shade.name = part[0]
		sky.add_child(shade)
		own(shade)

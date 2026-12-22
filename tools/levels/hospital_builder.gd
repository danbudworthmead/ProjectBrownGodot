extends "res://tools/levels/level_builder.gd"
## What the hospital levels (21 to 25) have over the others: wards, screens, and rails of
## uniforms for the player to change into. See docs/levels/hospitals.md.

const HOSPITAL := "res://scenes/props/hospital/%s.tscn"
const OFFICE := "res://scenes/props/office/%s.tscn"
const MUSEUM := "res://scenes/props/museum/%s.tscn"
const DISGUISE := "res://scenes/interactables/disguise.tscn"
const DOCTOR := GuardModel.Outfit.DOCTOR
const NURSE := GuardModel.Outfit.NURSE
const PORTER := GuardModel.Outfit.PORTER
const COAT := Disguise.Kind.COAT
const SCRUBS := Disguise.Kind.SCRUBS
const JACKET := Disguise.Kind.PORTER

const TILE := Color("#e4f0ea")
const TILE_DARK := Color("#c7dcd0")
const MINT := Color("#b5dccb")
const MINT_DARK := Color("#a9d2c0")
const SKY_LINO := Color("#a9cfe4")
const SKY_LINO_DARK := Color("#9dc4da")
const PEACH := Color("#f0cdb8")
const PEACH_DARK := Color("#e8c2ab")
const GREY := Color("#9babb2")
const GREY_DARK := Color("#90a0a8")


func _initialize() -> void:
	wall_kit = "hospital"
	super()


func ward(prop_name: String, parent: Node, x: float, z: float, rot_y := 0.0) -> Node3D:
	return place(HOSPITAL % prop_name, parent, Vector3(x, 0, z), rot_y)


func office(prop_name: String, parent: Node, x: float, z: float, rot_y := 0.0) -> Node3D:
	return place(OFFICE % prop_name, parent, Vector3(x, 0, z), rot_y)


## Hangs something on a wall, as in museum_builder.gd.
func hang(prop_name: String, parent: Node, x: float, z: float, rot_y := 180.0, y := 0.7) -> Node3D:
	return place(HOSPITAL % prop_name, parent, Vector3(x, y, z), rot_y)


func lino(light: Color, dark: Color, tile := 1.0) -> StandardMaterial3D:
	return checker_material(light, dark, tile)


## A row of beds along X with their heads on the line z: to the north, or to the south with
## `south`. Each is a bed's prop, or "" for a gap. A cabinet stands beside each.
func beds(parent: Node, x0: float, step: float, z: float, kinds: Array, south := false) -> void:
	var out := -1.0 if south else 1.0
	for i in kinds.size():
		if kinds[i] == "":
			continue
		var x := x0 + step * i
		var half := 0.92 if kinds[i] == "childs_bed" else 1.08
		ward(kinds[i], parent, x, z + out * half, 0.0 if south else 180.0)
		ward("bedside_cabinet", parent, x + 0.85, z + out * 0.3, 0.0 if south else 180.0)


## A rail of uniforms on a wall. (x, z) is on the wall's centre line and rot_y the way it
## faces, as for camera().
func uniforms(name: String, kind: Disguise.Kind, x: float, z: float, rot_y: float) -> Node3D:
	var rail := place(DISGUISE, apart("Disguises"), Vector3(x, 0, z), rot_y, name)
	rail.kind = kind
	return rail


# -- outside ----------------------------------------------------------------------

## A hospital's outside. Returns the Dresser, so a level can add its own props before it calls
## finish_grounds().
func grounds(half_width: float, z_back: float, random_seed: int, sign_name: String, sign_x: float) -> Dresser:
	var out := Dresser.new(self, half_width, z_back, random_seed)
	out.ground()
	out.perimeter("hedge", "hedge", "hedge")
	out.on_front("hospital/" + sign_name, sign_x, 1.2)
	for side in [-1, 1]:
		out.put("flower_bed", side * (half_width + 3.6), -7.0, 90)
		out.put("street_lamp", side * (half_width + 3.4), 1.6, 90 * side)
		out.put("street_lamp", side * 5.0, 11.4, 0)
	out.put("bike_rack", -half_width - 1.0, -1.6, 0)
	out.put("ac_unit", -3.0, z_back - 0.15, 0)
	out.put("ac_unit", -1.7, z_back - 0.15, 0)
	return out


## Trees and planting. Last, so they keep off everything else.
func finish_grounds(out: Dresser, kinds := ["tree_round", "tree_blossom", "tree_round", "bush"]) -> void:
	out.outer_trees(kinds)
	out.scatter(50)

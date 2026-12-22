extends "res://tools/levels/level_builder.gd"
## Builds res://scenes/worlds/gardens/garden_exterior_props.tscn: every exterior prop lined
## up in rows, to look over after changing tools/blender/build_exterior_props.py.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_exterior_props_garden.gd
##   ./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_exterior_props.tscn -Camera RowCamera1
##
## RowCamera1, RowCamera2... each look at one row, from the first (nearest the player).

const EXTERIOR := "res://scenes/props/exterior/%s.tscn"
const ROW_GAP := 9.0

## Each row's props with the space each one takes along X.
const ROWS := [
	{"car_red": 2.4, "car_mint": 2.4, "car_cream": 2.4, "car_blue": 2.4, "taxi": 2.4, "pickup": 2.4,
		"limo": 2.4, "limo_wedding": 2.4, "motorbike": 1.6},
	{"semi_truck": 3.2, "box_truck": 3.2, "fuel_pump": 1.6, "oil_drums": 2.0, "tyre_stack": 1.8,
		"traffic_cone": 1.0, "pallet_stack": 1.8, "crate_stack": 1.9},
	{"tree_round": 2.8, "tree_blossom": 2.6, "tree_pine": 2.4, "bush": 1.5, "grass_tuft": 0.7,
		"flowers_white": 0.9, "flowers_pink": 0.9, "rock": 1.1, "topiary_ball": 1.1, "topiary_cone": 1.1,
		"flower_bed": 2.4, "window_box": 1.4},
	{"hedge": 4.3, "fence_picket": 4.3, "fence_wood": 4.3, "fence_chain": 4.3},
	{"pylon_diner": 2.9, "pylon_gas": 2.4, "pylon_24h": 2.4, "pylon_hotel": 2.9, "street_lamp": 1.2, "lantern": 1.0,
		"flagpole": 1.6, "bus_stop": 1.0},
	{"facade_diner": 2.0, "facade_truck": 2.0, "facade_stop": 2.0, "facade_24h": 1.8, "facade_banquet": 2.1,
		"facade_hotel": 2.0},
	{"bench": 2.0, "mailbox": 1.0, "newspaper_box": 0.9, "fire_hydrant": 0.8, "parking_block": 2.0,
		"bike_rack": 1.8, "phone_box": 1.4, "vending_machine": 1.4, "picnic_table": 2.4},
	{"dumpster": 2.3, "bin_bags": 1.4, "gas_tank": 2.2, "ac_unit": 1.3, "rope_barrier": 2.0, "luggage_trolley": 1.6,
		"flower_arch": 2.2, "festoon": 4.4},
	{"fountain": 3.2},
]


func _init() -> void:
	out_path = "res://scenes/worlds/gardens/garden_exterior_props.tscn"
	root_name = "ExteriorPropsGarden"


func build() -> void:
	var ground := group(env, "Ground")
	var depth := ROW_GAP * ROWS.size() + 14
	box_body(ground, "GroundBody", Vector3(0, -0.5, 8 - depth / 2), Vector3(50, 1, depth))
	floor_plane(ground, "Floor", Vector3(0, 0, 8 - depth / 2), Vector2(50, depth), colour_material(SIDEWALK))
	var props := group(env, "Props")
	for r in ROWS.size():
		var row: Dictionary = ROWS[r]
		var width := 0.0
		for prop_name in row:
			width += row[prop_name]
		var x := -width / 2
		var z := -5.0 - r * ROW_GAP
		for prop_name in row:
			# Fronts turned to the player, except the vehicles, which show their three-quarter view.
			place(EXTERIOR % prop_name, props, Vector3(x + row[prop_name] / 2, 0, z), 150.0 if r == 0 else 180.0)
			x += row[prop_name]
		var cam := Camera3D.new()
		cam.name = "RowCamera%d" % (r + 1)
		cam.fov = 40
		var back := maxf(width * 0.78, 5.0)
		cam.position = Vector3(0, 0.8 + back * 0.6, z + back * 0.8)
		cam.rotation_degrees = Vector3(-36.87, 0, 0)
		level.add_child(cam)
		own(cam)
	# Out of the way of the rows.
	level.get_node("Goal").position = Vector3(0, 0, 6 - depth + 4)
	level.get_node("ToiiletSafeZone").position = Vector3(0, 1, 6 - depth + 4)

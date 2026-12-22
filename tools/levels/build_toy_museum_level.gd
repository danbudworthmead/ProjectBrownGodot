extends "res://tools/levels/museum_builder.gd"
## Builds res://scenes/worlds/levels/16_toy_museum_world.tscn, level 16.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_toy_museum_level.gd
##
## The first museum. One room everything goes through, two watchmen walking round and round
## it, and one lever that turns its lights out. See docs/levels/16_toy_museum_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -19  +-----------+-----------+
##            | WORKSHOP  | RESTROOM  |
##            | KEY       | LOCKED    |
##   z = -14  +--- door --+-- door ---+
##            |  THE TOYS (dark)      |
##            |      train table      |
##   z = -8   +- gap -----+gap -LEVER-+
##            |  FOYER and gift shop  |
##   z = -3   +----------door---------+
##          x = -8                  x = 8

const OUT := "res://scenes/worlds/levels/16_toy_museum_world.tscn"
const NEXT := "res://scenes/worlds/levels/17_art_gallery_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "ToyMuseumWorld"
	next_level = NEXT
	song = &"museum"


func build() -> void:
	var ground := ground_and_street(8, 19)
	room_floor(ground, "FoyerFloor", -8, -3, 8, -8, marble())
	room_floor(ground, "GalleryFloor", -8, -8, 8, -14, parquet())
	room_floor(ground, "StoreFloor", -8, -14, 0, -19, colour_material(CONCRETE))
	room_floor(ground, "RestroomFloor", 0, -14, 8, -19, bathroom_material())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	shell(-8, 8, -19, {-6: curtains, 6: curtains}, {-6: win}, {-11: win}, {-11: curtains, -5: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -8, -8, 8, {-5: "", 1: ""})
	wall_x(walls, -14, -8, 8, {-3: door_piece, 5: door_piece})
	wall_z(walls, 0, -14, -19)
	doorway_x(walls, -3, -14, "WorkshopDoor")
	restroom_door = door_x(walls, 5, -14, "RestroomDoor")
	restroom_door.locked = true

	build_foyer()
	build_toys()
	build_workshop()
	build_restroom()

	two_way(light_switch("ToyLights", 5, -8, 180, ["GalleryFloor"], 16.0), 0, -16.4, 90)
	add_guard("Watchman1", WATCHMAN, 2.2, [
		Vector3(-6.0, 0, -12.7), Vector3(6.0, 0, -12.7), Vector3(6.0, 0, -9.4), Vector3(-3.2, 0, -9.4),
		Vector3(-6.0, 0, -10.6),
	])
	# Keeps an eye on the workshop door.
	add_sentry("Watchman2", WATCHMAN, 2.2, -7.2, -12.9, -90)
	build_exterior()
	overview_camera(8, -19)


func build_foyer() -> void:
	var room := group(env, "Foyer")
	museum("ticket_desk", room, -4.4, -4.9, 180)
	museum("gift_shelf", room, -2.0, -7.6, 180)
	museum("teddy", room, 7.2, -3.9, 90)
	museum("robot_toy", room, -7.2, -7.2, 180)
	prop("potted_plant", room, Vector3(3.0, 0, -3.8))


func build_toys() -> void:
	var room := group(env, "Toys")
	museum("train_table", room, 0.4, -11.1)
	museum("rocking_horse", room, 4.2, -11.2, 90)
	museum("dolls_house", room, -3.6, -11.6, 180)
	museum("robot_toy", room, 7.2, -8.9, 90)
	museum("teddy", room, 0.9, -13.2, 180)
	hang("painting_modern", room, -5.6, -13.87)


func build_workshop() -> void:
	var room := group(env, "Workshop")
	museum("crate", room, -7.0, -18.0, 12)
	museum("crate_tall", room, -7.2, -15.2)
	museum("dolls_house", room, -1.4, -18.3, 180)
	museum("crate", room, -3.0, -18.1, -8)
	key(room, "RestroomKey", Vector3(-5.2, 0.5, -17.4), restroom_door)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [2.0, 4.0, 6.0]:
		prop("toilet", restroom, Vector3(x, 0, -18.5), 180)
	prop("restroom_sink", restroom, Vector3(7.63, 0, -15.6), 90)
	restroom_zone(0, -14, 8, -19, Vector3(4, 0, -17.2))


func build_exterior() -> void:
	var out := grounds(8, -19, 1616, "facade_toys", 4)
	out.park("car_mint", -2)
	out.park("car_red", 3)
	out.wheel_stops([-3, -2, -1, 1, 2, 3])
	out.put("museum/rocking_horse", -11.4, -8.0, 40)
	out.put("bench", 11.2, -7.0, 90)
	out.put("flower_bed", 11.2, -11.0, 90)
	finish_grounds(out)

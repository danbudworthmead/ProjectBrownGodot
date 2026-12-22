extends "res://tools/levels/museum_builder.gd"
## Builds res://scenes/worlds/levels/20_national_museum_world.tscn, level 20.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_national_museum_level.gd
##
## The last museum: three keys, three levers and three cameras, which can't see in the dark.
## See docs/levels/20_national_museum_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -25  +--------------+----------+------------------+
##            | STORE        | RESTROOM | ARCHIVE          |
##            | KEY 1, A, B  | LOCKED(3)| LOCKED(1) KEY 2,C|
##   z = -18  +--- door -----+-- door --+------- door -----+
##            | THE WORLD | ROTUNDA (B)        | TREASURES |
##            | (A)      gap   cameras, C   gap   (C)    |
##   z = -10  +-- gap ----+-- gap ---- gap ----+-----------+
##            | EGYPT     | FOYER              | SECURITY  |
##            | LEVER A  gap                  door LOCKED(2)
##            |           |                    |  KEY 3    |
##   z =  -3  +-----------+------- door -------+-----------+
##          x = -16     x = -8               x = 8       x = 16

const OUT := "res://scenes/worlds/levels/20_national_museum_world.tscn"
const NEXT := "res://scenes/worlds/levels/21_health_centre_world.tscn"

var archive_door: Node3D
var security_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "NationalMuseumWorld"
	next_level = NEXT
	song = &"night_museum"


func build() -> void:
	var ground := ground_and_street(16, 25)
	room_floor(ground, "FoyerFloor", -8, -3, 8, -10, marble())
	room_floor(ground, "GalleryFloor", -16, -3, -8, -10, soft(PARQUET, PARQUET_DARK))
	room_floor(ground, "SecurityFloor", 8, -3, 16, -10, colour_material(SLATE))
	room_floor(ground, "RotundaFloor", -8, -10, 8, -18, marble())
	room_floor(ground, "ExhibitFloor", -16, -10, -8, -18, parquet())
	room_floor(ground, "HallFloor", 8, -10, 16, -18, soft(CARPET_WINE, CARPET_WINE_DARK))
	room_floor(ground, "StoreFloor", -16, -18, -4, -25, colour_material(CONCRETE))
	room_floor(ground, "RestroomFloor", -4, -18, 4, -25, bathroom_material())
	room_floor(ground, "ArchiveFloor", 4, -18, 16, -25, parquet())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	shell(-16, 16, -25, {-12: win, -4: curtains, 12: win}, {-10: win, 10: curtains},
			{-7: curtains, -13: curtains}, {-7: curtains, -13: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, -8, -3, -10, {-5: ""})
	wall_z(walls, 8, -3, -10, {-7: door_piece})
	wall_x(walls, -10, -16, -8, {-15: ""})
	wall_x(walls, -10, -8, 8, {-5: "", 5: ""})
	wall_x(walls, -10, 8, 16)
	wall_z(walls, -8, -10, -18, {-13: ""})
	wall_z(walls, 8, -10, -18, {-13: ""})
	wall_x(walls, -18, -16, 4, {-13: door_piece, 1: door_piece})
	wall_x(walls, -18, 4, 16, {13: door_piece})
	wall_z(walls, -4, -18, -25)
	wall_z(walls, 4, -18, -25)
	doorway_x(walls, -13, -18, "StoreDoor")
	archive_door = doorway_x(walls, 13, -18, "ArchiveDoor")
	archive_door.locked = true
	security_door = doorway_z(walls, 8, -7, "SecurityDoor")
	security_door.locked = true
	restroom_door = door_x(walls, 1, -18, "RestroomDoor")
	restroom_door.locked = true

	build_foyer()
	build_egypt()
	build_security()
	build_world()
	build_rotunda()
	build_treasures()
	build_store()
	build_archive()
	build_restroom()

	two_way(light_switch("WorldLights", -11, -10, 180, ["ExhibitFloor"], 15.0), -10, -18, 0)
	light_switch("RotundaLights", -4, -21.5, 90, ["RotundaFloor"], 18.0)
	two_way(light_switch("TreasureLights", 8, -11, 90, ["HallFloor"], 15.0), 9, -18, 0)
	camera("RotundaCamera1", -8, -16.0, -90, 40, 7.0, 0.0, 4.0)
	camera("RotundaCamera2", 8, -16.0, 90, 40, 7.0, 0.5, 4.0)
	camera("TreasureCamera", 16, -14.0, 90, 40, 6.5, 0.3, 3.8)
	add_guard("WorldWatchman1", WATCHMAN, 2.4, [
		Vector3(-14.6, 0, -11.4), Vector3(-9.4, 0, -11.4), Vector3(-9.4, 0, -16.6), Vector3(-14.6, 0, -16.6),
	])
	# On the doors to the store and the archive.
	add_sentry("WorldWatchman2", WATCHMAN, 2.4, -13.8, -12.8, 0)
	add_guard("RotundaWatchman", WATCHMAN, 2.5, [
		Vector3(-6.4, 0, -11.4), Vector3(6.4, 0, -11.4), Vector3(6.4, 0, -16.6), Vector3(-6.4, 0, -16.6),
	])
	add_sentry("TreasureGuard", SECURITY, 2.5, 14.2, -12.8, 0)
	add_guard("Curator", CURATOR, 2.4, [
		Vector3(-13.4, 0, -4.6), Vector3(-9.4, 0, -5.0), Vector3(-4.6, 0, -5.0), Vector3(5.4, 0, -5.0),
		Vector3(5.4, 0, -8.4), Vector3(5.4, 0, -5.0), Vector3(-4.6, 0, -5.0), Vector3(-9.4, 0, -5.0),
	])
	build_exterior()
	overview_camera(16, -25)


func build_foyer() -> void:
	var room := group(env, "Foyer")
	museum("ticket_desk", room, 0.0, -7.2, 180)
	museum("statue_venus", room, -3.0, -8.8, 180)
	museum("statue_venus", room, 3.0, -8.8, 180)
	prop("potted_plant", room, Vector3(-7.3, 0, -9.2))
	prop("potted_plant", room, Vector3(7.3, 0, -3.8))


func build_egypt() -> void:
	var room := group(env, "Egypt")
	museum("sarcophagus", room, -12.6, -7.0)
	museum("vase_case", room, -15.3, -5.2)
	museum("stone_head", room, -8.9, -8.9, 180)


func build_security() -> void:
	var room := group(env, "Security")
	place(OFFICE % "desk", room, Vector3(12.0, 0, -8.6), 180)
	place(OFFICE % "filing_cabinet", room, Vector3(15.5, 0, -7.4), 90)
	place(OFFICE % "water_cooler", room, Vector3(9.0, 0, -4.0), 180)
	key(room, "RestroomKey", Vector3(12.0, 0.8, -7.4), restroom_door, 2)


func build_world() -> void:
	var room := group(env, "World")
	museum("globe", room, -12.0, -13.0)
	museum("stone_head", room, -12.0, -14.8, 180)
	museum("cannon", room, -9.9, -17.2, 180)
	hang("painting_sea", room, -15.8, -15.0, -90)


func build_rotunda() -> void:
	var room := group(env, "Rotunda")
	museum("t_rex", room, 0.0, -14.0)
	museum("statue_modern", room, -4.4, -14.0)
	museum("statue_bust", room, 4.2, -14.0, 180)
	museum("coin_case", room, -3.2, -17.4, 180)
	museum("info_stand", room, 5.0, -17.2, 180)


func build_treasures() -> void:
	var room := group(env, "Treasures")
	museum("coin_case", room, 12.0, -13.2)
	museum("vase_case", room, 12.0, -15.0)
	museum("sailing_ship", room, 10.6, -17.4, 180)
	hang("painting_portrait", room, 11.0, -10.13, 0)
	hang("painting_portrait", room, 13.0, -10.13, 0)


func build_store() -> void:
	var room := group(env, "Store")
	museum("crate", room, -15.2, -19.6)
	museum("crate_tall", room, -15.2, -24.0)
	museum("sarcophagus", room, -11.8, -24.0, 180)
	museum("crate", room, -7.6, -24.0, 12)
	museum("crate_tall", room, -8.6, -20.6, 20)
	key(room, "ArchiveKey", Vector3(-9.8, 0.5, -22.4), archive_door)


func build_archive() -> void:
	var room := group(env, "Archive")
	for x in [7.0, 11.0]:
		place(OFFICE % "bookshelf", room, Vector3(x, 0, -21.4))
	place(OFFICE % "bookshelf", room, Vector3(14.6, 0, -24.45), 180)
	museum("fossil_case", room, 8.0, -24.0, 180)
	museum("crate", room, 5.0, -24.0)
	key(room, "SecurityKey", Vector3(10.6, 0.5, -23.6), security_door, 1)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [-2.6, -0.6, 1.4]:
		prop("toilet", restroom, Vector3(x, 0, -24.5), 180)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -20.6), 90)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -21.8), 90)
	restroom_zone(-4, -18, 4, -25, Vector3(0, 0, -22.8))


func build_exterior() -> void:
	var out := grounds(16, -25, 2020, "facade_museum", 4)
	out.park("limo", -4)
	out.park("car_cream", 3)
	out.park("car_blue", 6)
	out.wheel_stops([-6, -5, -3, -2, 2, 3, 4, 5, 6])
	out.paving("Court", -21.4, -6.0, -17.6, -16.0)
	out.put("fountain", -19.5, -11.0)
	out.put("museum/statue_venus", 19.2, -8.0, 90)
	out.put("museum/statue_venus", 19.2, -12.0, 90)
	finish_grounds(out)

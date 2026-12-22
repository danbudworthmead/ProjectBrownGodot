extends "res://tools/levels/museum_builder.gd"
## Builds res://scenes/worlds/levels/19_dinosaur_hall_world.tscn, level 19.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_dinosaur_hall_level.gd
##
## One enormous room with three watchmen, and only its skeletons to hide behind. See
## docs/levels/19_dinosaur_hall_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -23  +------------+-----------+----------------+
##            | STORE      | RESTROOM  |  ICE AGE       |
##            | KEY 1, A   | LOCKED(2) | LOCKED(1)KEY2,B|
##   z = -18  +--- door ---+-- door ---+---+---- door --+
##            |  THE GREAT HALL (A)        | FOSSILS (B)|
##            |    diplodocus     t. rex  gap           |
##   z = -8   +- door -+- gap ------ gap --+--- door ---+
##            | SHOP   | FOYER             | OFFICE     |
##            | LEVER A gap               door LEVER B  |
##   z = -3   +--------+------ door -------+------------+
##          x = -16  x = -8              x = 8        x = 16

const OUT := "res://scenes/worlds/levels/19_dinosaur_hall_world.tscn"
const NEXT := "res://scenes/worlds/levels/20_national_museum_world.tscn"

var ice_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "DinosaurHallWorld"
	next_level = NEXT
	song = &"night_museum"


func build() -> void:
	var ground := ground_and_street(16, 23)
	room_floor(ground, "FoyerFloor", -8, -3, 8, -8, marble())
	room_floor(ground, "ShopFloor", -16, -3, -8, -8, soft(CARPET_WINE, CARPET_WINE_DARK))
	room_floor(ground, "OfficeFloor", 8, -3, 16, -8, soft(CARPET_WINE, CARPET_WINE_DARK))
	room_floor(ground, "ExhibitFloor", -16, -8, 8, -18, parquet())
	room_floor(ground, "GalleryFloor", 8, -8, 16, -18, soft(SLATE, SLATE_DARK))
	room_floor(ground, "StoreFloor", -16, -18, -4, -23, colour_material(CONCRETE))
	room_floor(ground, "RestroomFloor", -4, -18, 4, -23, bathroom_material())
	room_floor(ground, "RotundaFloor", 4, -18, 16, -23, marble())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	shell(-16, 16, -23, {-12: curtains, -4: curtains, 12: curtains}, {-10: win, 10: win},
			{-5: curtains, -13: curtains}, {-13: win, -5: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, -8, -3, -8, {-5: ""})
	wall_z(walls, 8, -3, -8, {-5: door_piece})
	wall_x(walls, -8, -16, -8, {-13: door_piece})
	wall_x(walls, -8, -8, 8, {-5: "", 5: ""})
	wall_x(walls, -8, 8, 16, {13: door_piece})
	wall_z(walls, 8, -8, -18, {-13: ""})
	wall_x(walls, -18, -16, 4, {-11: door_piece, 1: door_piece})
	wall_x(walls, -18, 4, 16, {13: door_piece})
	wall_z(walls, -4, -18, -23)
	wall_z(walls, 4, -18, -23)
	doorway_x(walls, -13, -8, "ShopDoor")
	doorway_z(walls, 8, -5, "OfficeDoor")
	doorway_x(walls, 13, -8, "FossilDoor")
	doorway_x(walls, -11, -18, "StoreDoor")
	ice_door = doorway_x(walls, 13, -18, "IceAgeDoor")
	ice_door.locked = true
	restroom_door = door_x(walls, 1, -18, "RestroomDoor")
	restroom_door.locked = true

	build_foyer()
	build_shop()
	build_office()
	build_hall()
	build_fossils()
	build_store()
	build_ice_age()
	build_restroom()

	two_way(light_switch("HallLights", -10, -8, 180, ["ExhibitFloor"], 17.0), -8, -18, 0)
	two_way(light_switch("FossilLights", 10, -8, 180, ["GalleryFloor"], 16.0), 10, -18, 0)
	add_guard("HallWatchman1", WATCHMAN, 2.6, [
		Vector3(-14.6, 0, -9.4), Vector3(6.6, 0, -9.4), Vector3(6.6, 0, -16.6), Vector3(-14.6, 0, -16.6),
	])
	# On the doors to the store and the ice age.
	add_sentry("HallWatchman2", WATCHMAN, 2.6, -6.6, -16.1, 90)
	add_guard("HallWatchman3", WATCHMAN, 2.2, [
		Vector3(-3.6, 0, -10.0), Vector3(-3.6, 0, -16.0), Vector3(-3.6, 0, -13.0),
	])
	add_sentry("FossilWatchman", WATCHMAN, 2.3, 14.2, -12.7, 0)
	add_guard("Curator", CURATOR, 2.3, [
		Vector3(13.6, 0, -5.4), Vector3(9.6, 0, -5.0), Vector3(5.0, 0, -5.2), Vector3(-5.0, 0, -5.2),
		Vector3(5.0, 0, -5.2), Vector3(9.6, 0, -5.0),
	])
	build_exterior()
	overview_camera(16, -23)


func build_foyer() -> void:
	var room := group(env, "Foyer")
	museum("ticket_desk", room, -0.2, -6.2, 180)
	museum("triceratops_skull", room, 3.0, -6.9, 180)
	museum("info_stand", room, -3.4, -6.4, 180)
	prop("potted_plant", room, Vector3(-7.3, 0, -3.8))
	prop("potted_plant", room, Vector3(7.3, 0, -3.8))


func build_shop() -> void:
	var room := group(env, "Shop")
	museum("gift_shelf", room, -14.0, -3.5)
	museum("gift_shelf", room, -11.6, -3.5)
	museum("dino_egg_nest", room, -11.8, -5.8)
	museum("gift_shelf", room, -15.5, -6.0, -90)


func build_office() -> void:
	var room := group(env, "Office")
	place(OFFICE % "desk_boss", room, Vector3(12.0, 0, -3.8), 180)
	place(OFFICE % "bookshelf", room, Vector3(15.5, 0, -5.2), 90)
	museum("globe", room, 9.0, -7.1)


func build_hall() -> void:
	var room := group(env, "GreatHall")
	museum("diplodocus", room, -9.6, -13.0)
	museum("t_rex", room, 1.6, -13.0, 180)
	museum("fossil_case", room, -6.0, -17.4, 180)
	museum("fossil_case", room, 4.0, -17.4, 180)
	museum("info_stand", room, -1.6, -11.6)
	museum("dino_egg_nest", room, 5.7, -13.2)


func build_fossils() -> void:
	var room := group(env, "Fossils")
	museum("triceratops_skull", room, 12.1, -13.0, 180)
	museum("fossil_case", room, 12.0, -11.0)
	museum("fossil_case", room, 12.0, -15.0)
	museum("stone_head", room, 9.2, -17.2, 180)


func build_store() -> void:
	var room := group(env, "Store")
	museum("crate", room, -15.1, -19.2)
	museum("crate_tall", room, -15.2, -21.9)
	museum("crate", room, -13.4, -22.1, 9)
	museum("triceratops_skull", room, -5.3, -22.2, 180)
	museum("crate", room, -11.0, -22.2, -6)
	key(room, "IceAgeKey", Vector3(-7.6, 0.5, -21.6), ice_door)


func build_ice_age() -> void:
	var room := group(env, "IceAge")
	museum("triceratops_skull", room, 5.3, -22.2, 180)
	museum("fossil_case", room, 9.2, -20.6)
	museum("stone_head", room, 15.2, -22.1, 180)
	key(room, "RestroomKey", Vector3(7.0, 0.6, -21.6), restroom_door, 1)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [-2.6, -0.6, 1.4]:
		prop("toilet", restroom, Vector3(x, 0, -22.5), 180)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -20.0), 90)
	restroom_zone(-4, -18, 4, -23, Vector3(0, 0, -21.2))


func build_exterior() -> void:
	var out := grounds(16, -23, 1919, "facade_dinos", 4)
	out.park("car_red", -5)
	out.park("taxi", 3, true)
	out.park("car_mint", 5)
	out.wheel_stops([-6, -5, -4, -3, -2, 2, 3, 4, 5, 6])
	out.put("museum/t_rex", -19.0, -10.0, 90)
	out.put("bench", 18.6, -8.0, 90)
	out.put("flower_bed", 19.2, -12.0, 90)
	finish_grounds(out)

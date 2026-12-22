extends "res://tools/levels/museum_builder.gd"
## Builds res://scenes/worlds/levels/18_maritime_museum_world.tscn, level 18.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_maritime_museum_level.gd
##
## A liner fills the middle of the ship hall, so there's always a side of it to be on. Two
## keys, and a lever at each end of the building. See docs/levels/18_maritime_museum_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -21  +----------+----------+---------------+
##            | STORE    | RESTROOM | DIVING ROOM   |
##            | KEY 1, A | LOCKED(2)|LOCKED(1)KEY2,B|
##   z = -16  +-- door --+-- door --+---- door -----+
##            |  SHIP HALL (A)      | LIGHTHOUSE (B)|
##            |     ==liner==      LEVER B, gap     |
##   z = -8   +- gap ------- gap ---+---- door -----+
##            |  FOYER             door CHART ROOM, |
##            |                     |   LEVER A     |
##   z = -3   +-------- door -------+---------------+
##          x = -12               x = 4           x = 12

const OUT := "res://scenes/worlds/levels/18_maritime_museum_world.tscn"
const NEXT := "res://scenes/worlds/levels/19_dinosaur_hall_world.tscn"

var diving_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "MaritimeMuseumWorld"
	next_level = NEXT
	song = &"museum"


func build() -> void:
	var ground := ground_and_street(12, 21)
	room_floor(ground, "FoyerFloor", -12, -3, 4, -8, marble())
	room_floor(ground, "ShopFloor", 4, -3, 12, -8, soft(CARPET_WINE, CARPET_WINE_DARK))
	room_floor(ground, "ExhibitFloor", -12, -8, 4, -16, parquet())
	room_floor(ground, "GalleryFloor", 4, -8, 12, -16, parquet())
	room_floor(ground, "StoreFloor", -12, -16, -4, -21, colour_material(CONCRETE))
	room_floor(ground, "RestroomFloor", -4, -16, 4, -21, bathroom_material())
	room_floor(ground, "RotundaFloor", 4, -16, 12, -21, soft(SLATE, SLATE_DARK))

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	shell(-12, 12, -21, {-8: curtains, -4: curtains, 8: curtains}, {-8: win, 8: win}, {-11: win, -5: curtains},
			{-5: curtains, -11: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, 4, -3, -8, {-5: door_piece})
	wall_x(walls, -8, -12, 4, {-9: "", 1: ""})
	wall_x(walls, -8, 4, 12, {9: door_piece})
	wall_z(walls, 4, -8, -16, {-11: ""})
	wall_x(walls, -16, -12, 4, {-9: door_piece, 1: door_piece})
	wall_x(walls, -16, 4, 12, {9: door_piece})
	wall_z(walls, -4, -16, -21)
	wall_z(walls, 4, -16, -21)
	doorway_z(walls, 4, -5, "ChartRoomDoor")
	doorway_x(walls, 9, -8, "LighthouseDoor")
	doorway_x(walls, -9, -16, "StoreDoor")
	diving_door = doorway_x(walls, 9, -16, "DivingDoor")
	diving_door.locked = true
	restroom_door = door_x(walls, 1, -16, "RestroomDoor")
	restroom_door.locked = true

	build_foyer()
	build_chart_room()
	build_ship_hall()
	build_lighthouse()
	build_store()
	build_diving_room()
	build_restroom()

	two_way(light_switch("ShipLights", 6, -8, 180, ["ExhibitFloor"], 15.0), -12, -18.8, -90)
	two_way(light_switch("LighthouseLights", 4, -13.6, 90, ["GalleryFloor"], 15.0), 12, -19.0, 90)
	add_guard("ShipWatchman1", WATCHMAN, 2.5, [
		Vector3(-10.6, 0, -9.4), Vector3(2.6, 0, -9.4), Vector3(2.6, 0, -14.6), Vector3(-10.6, 0, -14.6),
	])
	# On the doors to the store and the diving room.
	add_sentry("ShipWatchman2", WATCHMAN, 2.5, -4.6, -14.3, 90)
	add_sentry("LighthouseWatchman", WATCHMAN, 2.2, 9.9, -10.8, 0)
	# In and out of his chart room.
	add_guard("Curator", CURATOR, 2.3, [
		Vector3(7.0, 0, -5.2), Vector3(10.6, 0, -6.6), Vector3(7.0, 0, -5.0), Vector3(2.6, 0, -5.0),
		Vector3(-3.0, 0, -5.0), Vector3(2.6, 0, -5.0),
	])
	build_exterior()
	overview_camera(12, -21)


func build_foyer() -> void:
	var room := group(env, "Foyer")
	museum("ticket_desk", room, -4.0, -6.9, 180)
	museum("anchor", room, -7.0, -6.6, 180)
	museum("cannon", room, -10.4, -4.4, 180)
	museum("gift_shelf", room, -5.4, -3.5)
	prop("potted_plant", room, Vector3(3.4, 0, -7.3))


func build_chart_room() -> void:
	var room := group(env, "ChartRoom")
	museum("globe", room, 9.0, -5.0)
	place(OFFICE % "bookshelf", room, Vector3(11.5, 0, -5.4), 90)
	place(OFFICE % "desk_boss", room, Vector3(6.2, 0, -3.75), 180)
	hang("ships_wheel", room, 11.0, -7.87, 180, 0.8)


func build_ship_hall() -> void:
	var room := group(env, "ShipHall")
	museum("ship_model", room, -4.2, -12.0)
	museum("sailing_ship", room, -4.2, -15.5, 180)
	museum("anchor", room, 0.6, -11.8, 90)
	museum("coin_case", room, -8.9, -11.9, 90)
	hang("painting_sea", room, -11.8, -13.0, -90)
	hang("ships_wheel", room, -3.0, -8.13, 0, 0.8)


func build_lighthouse() -> void:
	var room := group(env, "Lighthouse")
	museum("lighthouse_lamp", room, 8.1, -12.0)
	museum("sailing_ship", room, 11.4, -12.0, 90)
	hang("painting_sea", room, 6.0, -15.87)


func build_store() -> void:
	var room := group(env, "Store")
	museum("crate", room, -5.0, -17.0)
	museum("crate_tall", room, -6.6, -20.2)
	museum("crate", room, -5.2, -20.1, 10)
	museum("cannon", room, -10.6, -20.2, 180)
	key(room, "DivingKey", Vector3(-7.4, 0.5, -18.6), diving_door)


func build_diving_room() -> void:
	var room := group(env, "DivingRoom")
	museum("diving_suit", room, 5.2, -20.2, 160)
	museum("diving_suit", room, 11.0, -20.2, 200)
	museum("coin_case", room, 8.0, -18.8)
	key(room, "RestroomKey", Vector3(8.0, 0.6, -19.9), restroom_door, 1)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [-2.6, -0.6, 1.4]:
		prop("toilet", restroom, Vector3(x, 0, -20.5), 180)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -18.0), 90)
	restroom_zone(-4, -16, 4, -21, Vector3(0, 0, -19.2))


func build_exterior() -> void:
	var out := grounds(12, -21, 1818, "facade_ships", 4)
	out.park("pickup", -4)
	out.park("car_blue", 2)
	out.wheel_stops([-5, -4, -3, -2, 2, 3, 4, 5])
	out.put("museum/anchor", -15.0, -7.5, 60)
	out.put("museum/cannon", 15.2, -7.0, 90)
	out.put("museum/cannon", 15.2, -10.0, 90)
	out.put("bench", -14.6, -12.0, -90)
	finish_grounds(out)

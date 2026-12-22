extends "res://tools/levels/hospital_builder.gd"
## Builds res://scenes/worlds/levels/23_childrens_ward_world.tscn, level 23.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_childrens_ward_level.gd
##
## The nurses have the ward and the porters have the corridor, and there's a key at the end of
## each. See docs/levels/23_childrens_ward_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -21  +----------+----------+---------------+
##            | LAUNDRY  | RESTROOM | PLAYROOM      |
##            | KEY 1    | LOCKED(2)| LOCKED(1)KEY 2|
##   z = -16  +-- door --+-- door --+--------- door-+
##            |  THE WARD (nurses)  S PORTERS       |
##            |                    gap              |
##   z = -8   +- gap ------- gap ---+---- door -----+
##            |  RECEPTION         door CLOAKROOM J |
##   z = -3   +-------- door -------+---------------+
##          x = -12               x = 4           x = 12
##
## J is a rail of porters' jackets and S one of scrubs.

const OUT := "res://scenes/worlds/levels/23_childrens_ward_world.tscn"
const NEXT := "res://scenes/worlds/levels/24_accident_emergency_world.tscn"

var playroom_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "ChildrensWardWorld"
	next_level = NEXT
	song = &"clinic"


func build() -> void:
	var ground := ground_and_street(12, 21)
	room_floor(ground, "WaitingFloor", -12, -3, 4, -8, lino(PEACH, PEACH_DARK))
	room_floor(ground, "OfficeFloor", 4, -3, 12, -8, lino(GREY, GREY_DARK))
	room_floor(ground, "WardFloor", -12, -8, 4, -16, lino(SKY_LINO, SKY_LINO_DARK))
	room_floor(ground, "HallFloor", 4, -8, 12, -16, lino(TILE, TILE_DARK))
	room_floor(ground, "SluiceFloor", -12, -16, -4, -21, lino(GREY, GREY_DARK))
	room_floor(ground, "RestroomFloor", -4, -16, 4, -21, bathroom_material())
	room_floor(ground, "ClinicFloor", 4, -16, 12, -21, lino(MINT, MINT_DARK))

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -21, {-8: blinds, -4: blinds, 8: blinds}, {-8: win, 8: win}, {-11: win, -5: blinds},
			{-5: blinds, -11: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, 4, -3, -8, {-5: door_piece})
	wall_x(walls, -8, -12, 4, {-9: "", 1: ""})
	wall_x(walls, -8, 4, 12, {7: door_piece})
	wall_z(walls, 4, -8, -16, {-9: ""})
	wall_x(walls, -16, -12, 4, {-9: door_piece, 1: door_piece})
	wall_x(walls, -16, 4, 12, {11: door_piece})
	wall_z(walls, -4, -16, -21)
	wall_z(walls, 4, -16, -21)
	doorway_z(walls, 4, -5, "CloakroomDoor")
	doorway_x(walls, 7, -8, "PortersDoor")
	doorway_x(walls, -9, -16, "LaundryDoor")
	playroom_door = doorway_x(walls, 11, -16, "PlayroomDoor")
	playroom_door.locked = true
	restroom_door = door_x(walls, 1, -16, "RestroomDoor")
	restroom_door.locked = true

	build_reception()
	build_cloakroom()
	build_ward()
	build_corridor()
	build_laundry()
	build_playroom()
	build_restroom()

	uniforms("CloakroomJackets", JACKET, 12, -5.6, 90)
	uniforms("CorridorScrubs", SCRUBS, 4, -11.3, -90)
	# On the doors to the laundry and the restroom.
	add_sentry("WardNurse1", NURSE, 2.4, -9.0, -12.0, 0)
	add_sentry("WardNurse2", NURSE, 2.4, 1.0, -12.0, 0)
	add_guard("Porter1", PORTER, 2.2, [
		Vector3(5.6, 0, -9.4), Vector3(10.6, 0, -9.4), Vector3(10.6, 0, -14.6), Vector3(5.6, 0, -14.6),
	])
	# On the playroom door.
	add_sentry("Porter2", PORTER, 2.2, 10.8, -11.6, 0)
	add_guard("ReceptionNurse", NURSE, 2.1, [
		Vector3(2.4, 0, -5.0), Vector3(-6.0, 0, -4.4), Vector3(-10.4, 0, -6.8), Vector3(-6.0, 0, -4.4),
	])
	build_exterior()
	overview_camera(12, -21)


func build_reception() -> void:
	var room := group(env, "Reception")
	ward("nurse_station", room, -4.0, -6.6, 180)
	ward("waiting_chairs", room, -9.8, -3.6)
	ward("toy_blocks", room, -7.2, -6.9)
	place(MUSEUM % "rocking_horse", room, Vector3(3.2, 0, -7.0), 180)
	prop("potted_plant", room, Vector3(-11.4, 0, -7.3))


func build_cloakroom() -> void:
	var room := group(env, "Cloakroom")
	ward("laundry_cart", room, 5.2, -7.0, 180)
	ward("wheelchair", room, 10.6, -7.2, 180)
	office("filing_cabinet", room, 9.0, -3.6)
	ward("laundry_cart", room, 5.6, -3.8)


func build_ward() -> void:
	var room := group(env, "Ward")
	beds(room, -11.0, 2.3, -15.8, ["childs_bed", "", "childs_bed", "childs_bed", "childs_bed"])
	beds(room, -7.2, 2.3, -8.2, ["childs_bed", "childs_bed", "childs_bed"], true)
	place(MUSEUM % "teddy", room, Vector3(3.2, 0, -15.2), 180)
	ward("toy_blocks", room, 3.1, -9.0)


func build_corridor() -> void:
	var room := group(env, "Corridor")
	ward("hospital_bed", room, 8.0, -12.4, 90)
	ward("laundry_cart", room, 5.2, -15.2)
	ward("wheelchair", room, 10.4, -8.8)
	ward("supply_trolley", room, 7.8, -15.4, 180)


func build_laundry() -> void:
	var room := group(env, "Laundry")
	ward("laundry_cart", room, -11.2, -17.7)
	ward("laundry_cart", room, -11.2, -19.2, 8)
	ward("laundry_cart", room, -6.4, -20.2, 180)
	ward("supply_trolley", room, -10.2, -20.4, 180)
	key(room, "PlayroomKey", Vector3(-8.0, 0.5, -19.0), playroom_door)


func build_playroom() -> void:
	var room := group(env, "Playroom")
	place(MUSEUM % "train_table", room, Vector3(8.4, 0, -18.6))
	place(MUSEUM % "dolls_house", room, Vector3(5.2, 0, -20.3), 180)
	place(MUSEUM % "robot_toy", room, Vector3(11.2, 0, -20.2), 180)
	key(room, "RestroomKey", Vector3(8.6, 0.5, -20.0), restroom_door, 1)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [-2.6, -0.6, 1.4]:
		prop("toilet", restroom, Vector3(x, 0, -20.5), 180)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -18.0), 90)
	restroom_zone(-4, -16, 4, -21, Vector3(0, 0, -19.2))


func build_exterior() -> void:
	var out := grounds(12, -21, 2323, "facade_kids", 4)
	out.park("car_red", -3)
	out.park("car_cream", 4)
	out.wheel_stops([-5, -4, -3, -2, 2, 3, 4, 5])
	out.put("museum/rocking_horse", -15.6, -12.0, 30)
	out.put("museum/teddy", 15.4, -11.0, 90)
	finish_grounds(out)

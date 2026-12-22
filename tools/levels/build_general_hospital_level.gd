extends "res://tools/levels/hospital_builder.gd"
## Builds res://scenes/worlds/levels/25_general_hospital_world.tscn, level 25.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_general_hospital_level.gd
##
## The last level: three uniforms, three keys, and one light switch for the two men no uniform
## will fool. See docs/levels/25_general_hospital_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -25  +--------------+----------+--------------+
##            | LAUNDRY      | RESTROOM | THEATRE      |
##            | KEY 1        | LOCKED(3)| LOCKED(2)KEY3|
##   z = -18  +--- door -----+-- door --+----- door ---+
##            | PORTERS   |  THE WARD (nurses) | X-RAY   |
##            |        S gap                  gap KEY 2|
##   z = -10  +-- door ---+-- gap ---- gap ----+- door -+
##            | CLOAKROOM | RECEPTION          | OFFICE |
##            | J        door (security)      door C, LEVER, LOCKED(1)
##   z =  -3  +-----------+------- door -------+--------+
##          x = -16     x = -8               x = 8    x = 16
##
## J, S and C are the rails of porters' jackets, scrubs and white coats.

const OUT := "res://scenes/worlds/levels/25_general_hospital_world.tscn"
const SWITCH := "res://scenes/interactables/light_switch.tscn"

var office_door: Node3D
var theatre_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "GeneralHospitalWorld"
	song = &"hospital"


func build() -> void:
	var ground := ground_and_street(16, 25)
	room_floor(ground, "WaitingFloor", -8, -3, 8, -10, lino(SKY_LINO, SKY_LINO_DARK))
	room_floor(ground, "SluiceFloor", -16, -3, -8, -10, lino(GREY, GREY_DARK))
	room_floor(ground, "OfficeFloor", 8, -3, 16, -10, lino(PEACH, PEACH_DARK))
	room_floor(ground, "WardFloor", -8, -10, 8, -18, lino(MINT, MINT_DARK))
	room_floor(ground, "HallFloor", -16, -10, -8, -18, lino(TILE, TILE_DARK))
	room_floor(ground, "ClinicFloor", 8, -10, 16, -18, lino(TILE, TILE_DARK))
	room_floor(ground, "StoreFloor", -16, -18, -4, -25, lino(GREY, GREY_DARK))
	room_floor(ground, "RestroomFloor", -4, -18, 4, -25, bathroom_material())
	room_floor(ground, "TheatreFloor", 4, -18, 16, -25, lino(MINT, MINT_DARK))

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-16, 16, -25, {-12: blinds, -4: blinds, 12: blinds}, {-10: win, 10: win},
			{-7: blinds, -13: blinds}, {-7: blinds, -13: win})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, -8, -3, -10, {-5: door_piece})
	wall_z(walls, 8, -3, -10, {-7: door_piece})
	wall_x(walls, -10, -16, -8, {-13: door_piece})
	wall_x(walls, -10, -8, 8, {-5: "", 5: ""})
	wall_x(walls, -10, 8, 16, {13: door_piece})
	wall_z(walls, -8, -10, -18, {-13: ""})
	wall_z(walls, 8, -10, -18, {-13: ""})
	wall_x(walls, -18, -16, 4, {-13: door_piece, 1: door_piece})
	wall_x(walls, -18, 4, 16, {13: door_piece})
	wall_z(walls, -4, -18, -25)
	wall_z(walls, 4, -18, -25)
	doorway_z(walls, -8, -5, "CloakroomDoor")
	doorway_x(walls, -13, -10, "PortersDoor")
	doorway_x(walls, -13, -18, "LaundryDoor")
	doorway_x(walls, 13, -10, "XRayDoor")
	office_door = doorway_z(walls, 8, -7, "OfficeDoor")
	office_door.locked = true
	theatre_door = doorway_x(walls, 13, -18, "TheatreDoor")
	theatre_door.locked = true
	restroom_door = door_x(walls, 1, -18, "RestroomDoor")
	restroom_door.locked = true

	build_reception()
	build_cloakroom()
	build_office()
	build_corridor()
	build_ward()
	build_x_ray()
	build_laundry()
	build_theatre()
	build_restroom()

	uniforms("Jackets", JACKET, -16, -7.0, -90)
	uniforms("CorridorScrubs", SCRUBS, -8, -15.6, 90)
	uniforms("Coats", COAT, 16, -8.0, 90)
	uniforms("XRayScrubs", SCRUBS, 8, -15.6, -90)
	light_switch("XRayLights", 10.4, -10, 180, 18.0)
	var twin := light_switch("XRayLightsInside", 9, -18, 0, 18.0)
	twin.twin = level.get_node("LightSwitches/XRayLights")
	twin.twin.twin = twin
	add_guard("ReceptionSecurity", SECURITY, 2.4, [
		Vector3(6.4, 0, -4.6), Vector3(-5.0, 0, -4.6), Vector3(-6.4, 0, -8.6), Vector3(-5.0, 0, -4.6),
	])
	add_guard("Porter1", PORTER, 2.3, [
		Vector3(-14.6, 0, -11.4), Vector3(-9.6, 0, -11.4), Vector3(-9.6, 0, -16.4), Vector3(-14.6, 0, -16.4),
	])
	# On the laundry door.
	add_sentry("Porter2", PORTER, 2.3, -13.8, -13.4, 0)
	add_guard("Nurse1", NURSE, 2.4, [
		Vector3(-6.4, 0, -14.0), Vector3(6.4, 0, -14.0), Vector3(0.0, 0, -14.0), Vector3(6.4, 0, -14.0),
	])
	# On the restroom door.
	add_sentry("Nurse2", NURSE, 2.4, 1.0, -14.0, 0)
	add_guard("XRaySecurity1", SECURITY, 2.3, [
		Vector3(9.6, 0, -11.4), Vector3(14.6, 0, -11.4), Vector3(14.6, 0, -16.6), Vector3(9.6, 0, -16.6),
	])
	# On the theatre door.
	add_sentry("XRaySecurity2", SECURITY, 2.3, 14.4, -12.8, 0)
	add_guard("Surgeon1", DOCTOR, 2.2, [
		Vector3(14.4, 0, -21.6), Vector3(5.6, 0, -21.6), Vector3(5.6, 0, -19.6), Vector3(5.6, 0, -21.6),
	])
	add_guard("Surgeon2", DOCTOR, 2.2, [
		Vector3(5.6, 0, -19.6), Vector3(14.4, 0, -19.6), Vector3(14.4, 0, -21.6), Vector3(14.4, 0, -19.6),
	])
	build_exterior()
	overview_camera(16, -25)


## A lever for the X-ray room's lights, as in museum_builder.gd.
func light_switch(name: String, x: float, z: float, rot_y: float, dark_time: float) -> Node3D:
	var lever := place(SWITCH, apart("LightSwitches"), Vector3(x, 0, z), rot_y, name)
	var lit: Array[Rect2] = [rooms["ClinicFloor"]]
	lever.rooms = lit
	lever.dark_time = dark_time
	return lever


func build_reception() -> void:
	var room := group(env, "Reception")
	ward("nurse_station", room, 0.0, -7.4, 180)
	ward("waiting_chairs", room, -2.6, -7.2, 90)
	ward("waiting_chairs", room, 2.8, -7.2, -90)
	ward("wheelchair", room, 7.2, -9.0, 150)
	prop("potted_plant", room, Vector3(-7.3, 0, -3.7))
	prop("potted_plant", room, Vector3(7.3, 0, -3.7))


func build_cloakroom() -> void:
	var room := group(env, "Cloakroom")
	ward("laundry_cart", room, -11.0, -7.4, 10)
	ward("laundry_cart", room, -9.2, -9.0, 180)
	office("filing_cabinet", room, -12.0, -3.6)
	ward("wheelchair", room, -15.0, -4.0, 40)


func build_office() -> void:
	var room := group(env, "Office")
	office("desk_boss", room, 12.0, -5.2, 180)
	office("bookshelf", room, 12.0, -3.55)
	ward("skeleton_model", room, 9.0, -3.8, 20)
	office("filing_cabinet", room, 15.4, -5.0, 90)
	hang("eye_chart", room, 9.0, -9.87)


func build_corridor() -> void:
	var room := group(env, "Corridor")
	ward("hospital_bed", room, -12.0, -13.2, 90)
	ward("laundry_cart", room, -12.0, -14.8)
	ward("supply_trolley", room, -10.6, -17.4, 180)
	ward("wheelchair", room, -15.2, -14.0, 100)


func build_ward() -> void:
	var room := group(env, "Ward")
	beds(room, -6.6, 2.4, -17.8, ["hospital_bed_granny", "hospital_bed_patient", "hospital_bed"])
	beds(room, 4.2, 2.4, -17.8, ["hospital_bed_patient", "hospital_bed_granny"])
	beds(room, -2.4, 2.4, -10.2, ["hospital_bed_patient", "hospital_bed_granny", "hospital_bed"], true)
	ward("privacy_screen", room, -0.6, -16.6, 90)
	ward("privacy_screen", room, 3.0, -16.6, 90)
	ward("privacy_screen", room, -3.5, -11.3, 90)
	ward("heart_monitor", room, 7.3, -10.8)


func build_x_ray() -> void:
	var room := group(env, "XRay")
	ward("xray_machine", room, 12.0, -14.4, 180)
	ward("skeleton_model", room, 8.9, -17.2, 180)
	ward("privacy_screen", room, 12.0, -12.6)
	ward("medicine_cabinet", room, 10.6, -17.5, 180)
	key(room, "TheatreKey", Vector3(12.0, 0.5, -16.0), theatre_door, 1)


func build_laundry() -> void:
	var room := group(env, "Laundry")
	for at in [Vector2(-15.0, -19.4), Vector2(-15.0, -21.0), Vector2(-8.6, -21.6), Vector2(-5.4, -24.0)]:
		ward("laundry_cart", room, at.x, at.y, 5)
	ward("supply_trolley", room, -12.0, -24.4, 180)
	ward("supply_trolley", room, -7.6, -24.4, 180)
	key(room, "OfficeKey", Vector3(-10.0, 0.5, -23.0), office_door)


func build_theatre() -> void:
	var room := group(env, "Theatre")
	ward("exam_couch", room, 10.0, -22.8, 90)
	ward("heart_monitor", room, 12.0, -24.2, 180)
	ward("drip_stand", room, 8.2, -23.8)
	ward("medicine_cabinet", room, 6.0, -24.5, 180)
	ward("supply_trolley", room, 14.2, -24.4, 180)
	key(room, "RestroomKey", Vector3(9.8, 0.5, -24.1), restroom_door, 2)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [-2.6, -0.6, 1.4]:
		prop("toilet", restroom, Vector3(x, 0, -24.5), 180)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -20.6), 90)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -21.8), 90)
	restroom_zone(-4, -18, 4, -25, Vector3(0, 0, -22.8))


func build_exterior() -> void:
	var out := grounds(16, -25, 2525, "facade_hospital", 4)
	out.put("hospital/ambulance", -19.4, -18.0, 180)
	out.put("hospital/ambulance", 19.6, -13.0, 180)
	out.park("car_cream", -4)
	out.park("taxi", 4, true)
	out.park("car_mint", 6)
	out.wheel_stops([-6, -5, -4, -3, -2, 2, 3, 4, 5, 6])
	finish_grounds(out)

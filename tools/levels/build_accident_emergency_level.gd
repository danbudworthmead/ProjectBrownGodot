extends "res://tools/levels/hospital_builder.gd"
## Builds res://scenes/worlds/levels/24_accident_emergency_world.tscn, level 24.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_accident_emergency_level.gd
##
## The first hospital with security, who aren't fooled by anything, and a porter there's no
## jacket for. See docs/levels/24_accident_emergency_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -21  +--------------+----------+--------------+
##            | THEATRE      | RESTROOM | PHARMACY     |
##            | LOCKED(1)KEY2| LOCKED(2)| KEY 1        |
##   z = -16  +---- door ----+ door ----+---- door ----+
##            | RESUS (doctors)    |  WARD (nurses)    |
##            |                   gap COATS           |
##   z = -8   +- door -----+-- gap + gap --+-- door ---+
##            | AMBULANCE  | WAITING ROOM  | STAFF     |
##            | BAY       door (security) door SCRUBS |
##   z = -3   +------------+---- door -----+-----------+
##          x = -16      x = -8          x = 8       x = 16

const OUT := "res://scenes/worlds/levels/24_accident_emergency_world.tscn"
const NEXT := "res://scenes/worlds/levels/25_general_hospital_world.tscn"

var theatre_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "AccidentEmergencyWorld"
	next_level = NEXT
	song = &"hospital"


func build() -> void:
	var ground := ground_and_street(16, 21)
	room_floor(ground, "WaitingFloor", -8, -3, 8, -8, lino(SKY_LINO, SKY_LINO_DARK))
	room_floor(ground, "SluiceFloor", -16, -3, -8, -8, colour_material(CONCRETE))
	room_floor(ground, "OfficeFloor", 8, -3, 16, -8, lino(PEACH, PEACH_DARK))
	room_floor(ground, "ClinicFloor", -16, -8, 0, -16, lino(TILE, TILE_DARK))
	room_floor(ground, "WardFloor", 0, -8, 16, -16, lino(MINT, MINT_DARK))
	room_floor(ground, "TheatreFloor", -16, -16, -4, -21, lino(MINT, MINT_DARK))
	room_floor(ground, "RestroomFloor", -4, -16, 4, -21, bathroom_material())
	room_floor(ground, "StoreFloor", 4, -16, 16, -21, lino(GREY, GREY_DARK))

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-16, 16, -21, {-12: blinds, -4: blinds, 12: blinds}, {-10: win, 10: win},
			{-5: blinds, -11: win}, {-11: blinds, -5: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, -8, -3, -8, {-5: door_piece})
	wall_z(walls, 8, -3, -8, {-5: door_piece})
	wall_x(walls, -8, -16, -8, {-13: door_piece})
	wall_x(walls, -8, -8, 8, {-5: "", 5: ""})
	wall_x(walls, -8, 8, 16, {13: door_piece})
	wall_z(walls, 0, -8, -16, {-11: ""})
	wall_x(walls, -16, -16, -4, {-11: door_piece})
	wall_x(walls, -16, -4, 4, {-3: door_piece})
	wall_x(walls, -16, 4, 16, {11: door_piece})
	wall_z(walls, -4, -16, -21)
	wall_z(walls, 4, -16, -21)
	doorway_z(walls, -8, -5, "AmbulanceDoor")
	doorway_z(walls, 8, -5, "StaffDoor")
	doorway_x(walls, -13, -8, "ResusDoor")
	doorway_x(walls, 13, -8, "WardDoor")
	doorway_x(walls, 11, -16, "PharmacyDoor")
	theatre_door = doorway_x(walls, -11, -16, "TheatreDoor")
	theatre_door.locked = true
	restroom_door = door_x(walls, -3, -16, "RestroomDoor")
	restroom_door.locked = true

	build_waiting_room()
	build_ambulance_bay()
	build_staff_room()
	build_resus()
	build_ward()
	build_theatre()
	build_pharmacy()
	build_restroom()

	uniforms("Scrubs", SCRUBS, 16, -6.0, 90)
	uniforms("Coats", COAT, 0, -14, -90)
	add_guard("Security", SECURITY, 2.4, [
		Vector3(-6.6, 0, -4.4), Vector3(6.4, 0, -4.4), Vector3(6.4, 0, -6.8), Vector3(6.4, 0, -4.4),
	])
	add_guard("Doctor1", DOCTOR, 2.4, [
		Vector3(-14.6, 0, -12.0), Vector3(-1.4, 0, -12.0), Vector3(-1.4, 0, -9.4), Vector3(-1.4, 0, -12.0),
	])
	# On the theatre door.
	add_sentry("Doctor2", DOCTOR, 2.4, -11.4, -12.0, 0)
	add_guard("Nurse1", NURSE, 2.3, [
		Vector3(1.6, 0, -12.0), Vector3(14.4, 0, -12.0), Vector3(8.0, 0, -12.0), Vector3(14.4, 0, -12.0),
	])
	# On the pharmacy door.
	add_sentry("Nurse2", NURSE, 2.3, 11.0, -12.0, 0)
	# Mops from the ambulances to the ward and back.
	add_guard("Porter", PORTER, 2.1, [
		Vector3(-13.0, 0, -6.4), Vector3(-13.0, 0, -11.2), Vector3(5.0, 0, -11.2), Vector3(-13.0, 0, -11.2),
	])
	build_exterior()
	overview_camera(16, -21)


func build_waiting_room() -> void:
	var room := group(env, "WaitingRoom")
	ward("nurse_station", room, 0.0, -6.6, 180)
	for x in [-3.4, 3.4]:
		ward("waiting_chairs", room, x, -6.0, 90 if x < 0 else -90)
	ward("wheelchair", room, 7.2, -7.2, 150)
	prop("potted_plant", room, Vector3(-7.3, 0, -7.3))


func build_ambulance_bay() -> void:
	var room := group(env, "AmbulanceBay")
	ward("hospital_bed", room, -10.4, -6.6, 180)
	ward("wheelchair", room, -15.0, -4.0, 30)
	ward("supply_trolley", room, -11.6, -3.6)
	ward("laundry_cart", room, -15.2, -7.0, 90)


func build_staff_room() -> void:
	var room := group(env, "StaffRoom")
	office("desk", room, 11.0, -5.8, 180)
	office("water_cooler", room, 9.0, -7.3, 180)
	office("filing_cabinet", room, 10.6, -3.6)
	ward("waiting_chairs", room, 13.4, -3.6)


func build_resus() -> void:
	var room := group(env, "Resus")
	beds(room, -8.6, 2.8, -15.8, ["hospital_bed_patient", "hospital_bed"])
	beds(room, -10.2, 2.8, -8.2, ["hospital_bed_granny"], true)
	beds(room, -2.8, 2.8, -8.2, ["hospital_bed_patient"], true)
	ward("privacy_screen", room, -7.0, -14.6, 90)
	ward("privacy_screen", room, -11.6, -9.3, 90)
	ward("heart_monitor", room, -9.7, -15.2, 180)
	ward("drip_stand", room, -15.2, -15.2)
	ward("medicine_cabinet", room, -13.6, -15.5, 180)
	ward("supply_trolley", room, -8.0, -9.0)


func build_ward() -> void:
	var room := group(env, "Ward")
	beds(room, 4.0, 2.4, -15.8, ["hospital_bed_granny", "hospital_bed_patient"])
	beds(room, 13.6, 2.4, -15.8, ["hospital_bed_patient"])
	beds(room, 7.8, 2.4, -8.2, ["hospital_bed_patient", "hospital_bed"], true)
	ward("privacy_screen", room, 8.0, -14.6, 90)
	ward("privacy_screen", room, 6.4, -9.3, 90)
	ward("heart_monitor", room, 15.4, -9.0)
	ward("drip_stand", room, 9.0, -8.8)


func build_theatre() -> void:
	var room := group(env, "Theatre")
	ward("exam_couch", room, -8.0, -18.6, 90)
	ward("heart_monitor", room, -6.2, -20.3, 180)
	ward("drip_stand", room, -7.6, -20.2)
	ward("supply_trolley", room, -13.2, -20.4, 180)
	ward("skeleton_model", room, -15.2, -17.0, 0)
	key(room, "RestroomKey", Vector3(-10.4, 0.5, -19.6), restroom_door, 1)


func build_pharmacy() -> void:
	var room := group(env, "Pharmacy")
	for x in [6.0, 8.0]:
		ward("medicine_cabinet", room, x, -20.5, 180)
	ward("medicine_cabinet", room, 14.0, -20.5, 180)
	ward("medicine_cabinet", room, 7.4, -18.2, 180)
	ward("supply_trolley", room, 15.2, -17.6, 90)
	key(room, "TheatreKey", Vector3(10.4, 0.5, -19.4), theatre_door)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [-1.0, 1.0, 3.0]:
		prop("toilet", restroom, Vector3(x, 0, -20.5), 180)
	prop("restroom_sink", restroom, Vector3(3.63, 0, -17.6), 90)
	restroom_zone(-4, -16, 4, -21, Vector3(1, 0, -19.0))


func build_exterior() -> void:
	var out := grounds(16, -21, 2424, "facade_ae", 4)
	out.put("hospital/ambulance", -19.4, -13.5, 180)
	out.park("taxi", -5, true)
	out.park("car_blue", 3)
	out.park("car_red", 5)
	out.wheel_stops([-6, -5, -4, -3, -2, 2, 3, 4, 5, 6])
	out.put("bench", 18.8, -12.0, 90)
	finish_grounds(out)

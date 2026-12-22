extends "res://tools/levels/hospital_builder.gd"
## Builds res://scenes/worlds/levels/22_dental_practice_world.tscn, level 22.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_dental_practice_level.gd
##
## Two uniforms. The nurses' room is on the way to the coats, and the coats are the way past
## the dentists. See docs/levels/22_dental_practice_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -17  +-----------------------------+-----------+
##            |  SURGERY (dentists)    KEY  | RESTROOM  |
##            |                            door LOCKED  |
##   z = -10  +- gap ----COATS-+---- gap ---+-----------+
##            |  STERILISING   | WAITING    | STAFF     |
##            |  (nurses)     gap         gap  SCRUBS   |
##   z =  -3  +----------------+-- door ----+-----------+
##          x = -12          x = -4       x = 4       x = 12

const OUT := "res://scenes/worlds/levels/22_dental_practice_world.tscn"
const NEXT := "res://scenes/worlds/levels/23_childrens_ward_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "DentalPracticeWorld"
	next_level = NEXT
	song = &"clinic"


func build() -> void:
	var ground := ground_and_street(12, 17)
	room_floor(ground, "WaitingFloor", -4, -3, 4, -10, lino(PEACH, PEACH_DARK))
	room_floor(ground, "WardFloor", -12, -3, -4, -10, lino(MINT, MINT_DARK))
	room_floor(ground, "OfficeFloor", 4, -3, 12, -10, lino(SKY_LINO, SKY_LINO_DARK))
	room_floor(ground, "ClinicFloor", -12, -10, 4, -17, lino(TILE, TILE_DARK))
	room_floor(ground, "RestroomFloor", 4, -10, 12, -17, bathroom_material())

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -17, {-8: win, 8: blinds}, {-8: blinds, 0: win}, {-7: blinds, -13: blinds}, {-7: win})

	var walls := group(env, "InnerWalls")
	wall_z(walls, -4, -3, -10, {-5: ""})
	wall_z(walls, 4, -3, -10, {-7: ""})
	wall_x(walls, -10, -12, -4, {-11: ""})
	wall_x(walls, -10, -4, 4, {1: ""})
	wall_x(walls, -10, 4, 12)
	wall_z(walls, 4, -10, -17, {-13: "wall_door_inner"})
	restroom_door = door_z(walls, 4, -13, "RestroomDoor")
	restroom_door.locked = true

	build_waiting_room()
	build_sterilising()
	build_staff_room()
	build_surgery()
	build_restroom()

	uniforms("Scrubs", SCRUBS, 9, -10, 180)
	uniforms("Coats", COAT, -7, -10, 180)
	add_guard("Dentist1", DOCTOR, 2.4, [
		Vector3(-10.6, 0, -11.4), Vector3(2.6, 0, -11.4), Vector3(2.6, 0, -14.6), Vector3(-10.6, 0, -14.6),
	])
	# On the restroom door.
	add_sentry("Dentist2", DOCTOR, 2.4, 1.2, -13.0, -90)
	add_guard("Nurse1", NURSE, 2.1, [
		Vector3(-5.4, 0, -4.6), Vector3(-10.6, 0, -4.6), Vector3(-10.6, 0, -8.8), Vector3(-5.4, 0, -8.8),
	])
	# On the way in from the waiting room.
	add_sentry("Nurse2", NURSE, 2.1, -8.0, -5.2, -90)
	# Calls the next patient, and goes to the staff room for his tea.
	add_guard("Dentist3", DOCTOR, 2.1, [
		Vector3(2.8, 0, -7.0), Vector3(-1.4, 0, -8.0), Vector3(2.8, 0, -7.0), Vector3(6.0, 0, -7.0),
		Vector3(8.4, 0, -4.8), Vector3(6.0, 0, -7.0),
	])
	build_exterior()
	overview_camera(12, -17)


func build_waiting_room() -> void:
	var room := group(env, "WaitingRoom")
	ward("nurse_station", room, 0.6, -6.0, 180)
	ward("waiting_chairs", room, -3.4, -8.1, -90)
	ward("giant_tooth", room, 3.1, -4.2, 180)
	prop("potted_plant", room, Vector3(-3.4, 0, -3.7))


func build_sterilising() -> void:
	var room := group(env, "Sterilising")
	ward("supply_trolley", room, -8.6, -6.6)
	ward("medicine_cabinet", room, -7.2, -6.6)
	ward("laundry_cart", room, -11.2, -3.8, 20)
	ward("medicine_cabinet", room, -11.45, -7.2, -90)
	ward("heart_monitor", room, -4.8, -9.3, 180)


func build_staff_room() -> void:
	var room := group(env, "StaffRoom")
	office("desk", room, 10.6, -6.2, 90)
	office("water_cooler", room, 5.0, -4.0, 0)
	office("filing_cabinet", room, 11.4, -8.4, 90)
	ward("waiting_chairs", room, 8.0, -3.6)
	hang("eye_chart", room, 6.0, -9.87)


func build_surgery() -> void:
	var room := group(env, "Surgery")
	for x in [-8.2, -4.2, -0.2]:
		ward("dentist_chair", room, x, -13.0, 180)
	ward("privacy_screen", room, -6.2, -13.0, 90)
	ward("privacy_screen", room, -2.2, -13.0, 90)
	for x in [-10.0, -4.4]:
		ward("medicine_cabinet", room, x, -16.5, 180)
	ward("supply_trolley", room, -6.6, -16.4, 180)
	ward("giant_tooth", room, 3.2, -16.2, 180)
	key(room, "RestroomKey", Vector3(-7.3, 0.5, -16.0), restroom_door)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [7.0, 9.0, 11.0]:
		prop("toilet", restroom, Vector3(x, 0, -16.5), 180)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -11.6), 90)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -12.8), 90)
	restroom_zone(4, -10, 12, -17, Vector3(8, 0, -14.4))


func build_exterior() -> void:
	var out := grounds(12, -17, 2222, "facade_dentist", 4)
	out.park("car_mint", -4)
	out.park("limo", 3)
	out.wheel_stops([-5, -4, -3, -2, 2, 4, 5])
	out.put("hospital/giant_tooth", -15.2, -11.0, 200)
	out.put("bench", 15.0, -12.0, 90)
	finish_grounds(out)

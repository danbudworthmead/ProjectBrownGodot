extends "res://tools/levels/hospital_builder.gd"
## Builds res://scenes/worlds/levels/21_health_centre_world.tscn, level 21.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_health_centre_level.gd
##
## The first hospital. A bare corridor with two doctors in it, and a rail of white coats
## outside. See docs/levels/21_health_centre_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -19  +----------+------+----------+
##            | SURGERY 2|      | RESTROOM |
##            | KEY     door   door LOCKED |
##   z = -14  +----------+ HALL +----------+
##            | SURGERY 1|      | TREATMENT|
##            |         door   door        |
##   z = -8   +-- COATS -+-gap--+----------+
##            |  WAITING ROOM               |
##   z = -3   +------------door------------+
##          x = -8     x = -2  x = 2     x = 8

const OUT := "res://scenes/worlds/levels/21_health_centre_world.tscn"
const NEXT := "res://scenes/worlds/levels/22_dental_practice_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "HealthCentreWorld"
	next_level = NEXT
	song = &"clinic"


func build() -> void:
	var ground := ground_and_street(8, 19)
	room_floor(ground, "WaitingFloor", -8, -3, 8, -8, lino(SKY_LINO, SKY_LINO_DARK))
	room_floor(ground, "HallFloor", -2, -8, 2, -19, lino(TILE, TILE_DARK))
	room_floor(ground, "ClinicFloor", -8, -8, -2, -14, lino(MINT, MINT_DARK))
	room_floor(ground, "OfficeFloor", -8, -14, -2, -19, lino(PEACH, PEACH_DARK))
	room_floor(ground, "WardFloor", 2, -8, 8, -14, lino(MINT, MINT_DARK))
	room_floor(ground, "RestroomFloor", 2, -14, 8, -19, bathroom_material())

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-8, 8, -19, {-6: blinds, 6: blinds}, {-6: win}, {-11: win, -5: blinds}, {-11: blinds, -5: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -8, -8, 8, {-1: "", 1: ""})
	wall_z(walls, -2, -8, -19, {-11: door_piece, -17: door_piece})
	wall_z(walls, 2, -8, -19, {-11: door_piece, -17: door_piece})
	wall_x(walls, -14, -8, -2)
	wall_x(walls, -14, 2, 8)
	doorway_z(walls, -2, -11, "Surgery1Door")
	doorway_z(walls, -2, -17, "Surgery2Door")
	doorway_z(walls, 2, -11, "TreatmentDoor")
	restroom_door = door_z(walls, 2, -17, "RestroomDoor")
	restroom_door.locked = true

	build_waiting_room()
	build_surgeries()
	build_restroom()

	uniforms("Coats", COAT, -5, -8, 180)
	add_sentry("Doctor1", DOCTOR, 2.2, 0, -18.0, 180)
	add_guard("Doctor2", DOCTOR, 2.1, [
		Vector3(-4.6, 0, -16.4), Vector3(0.6, 0, -16.8), Vector3(0.6, 0, -11.0), Vector3(3.8, 0, -11.0),
		Vector3(0.6, 0, -11.0), Vector3(0.6, 0, -16.8),
	])
	add_guard("Nurse", NURSE, 2.0, [
		Vector3(6.4, 0, -6.8), Vector3(-5.0, 0, -6.6), Vector3(-6.6, 0, -4.4), Vector3(-5.0, 0, -6.6),
	])
	build_exterior()
	overview_camera(8, -19)


func build_waiting_room() -> void:
	var room := group(env, "WaitingRoom")
	ward("nurse_station", room, 4.4, -5.2, 180)
	ward("waiting_chairs", room, -2.8, -5.0, 0)
	ward("waiting_chairs", room, -4.7, -5.0, 0)
	ward("toy_blocks", room, 7.0, -7.2)
	prop("potted_plant", room, Vector3(-7.3, 0, -7.3))
	prop("potted_plant", room, Vector3(2.4, 0, -3.7))


func build_surgeries() -> void:
	var one := group(env, "Surgery1")
	ward("exam_couch", one, -6.9, -12.4, 180)
	ward("skeleton_model", one, -3.0, -13.2, 180)
	office("desk", one, -5.4, -9.4, 180)
	hang("eye_chart", one, -4.6, -13.87)
	var two := group(env, "Surgery2")
	office("desk", two, -5.8, -16.2, 180)
	ward("medicine_cabinet", two, -3.4, -18.5, 180)
	ward("privacy_screen", two, -6.6, -18.4, 180)
	hang("eye_chart", two, -7.83, -16.0, -90)
	key(two, "RestroomKey", Vector3(-5.8, 0.8, -16.1), restroom_door)
	var treatment := group(env, "Treatment")
	ward("hospital_bed", treatment, 6.0, -12.8, 180)
	ward("drip_stand", treatment, 4.9, -13.3)
	ward("supply_trolley", treatment, 7.4, -9.6, 90)
	ward("wheelchair", treatment, 3.2, -13.0, 160)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [4.0, 6.0]:
		prop("toilet", restroom, Vector3(x, 0, -18.5), 180)
	prop("restroom_sink", restroom, Vector3(7.63, 0, -15.6), 90)
	restroom_zone(2, -14, 8, -19, Vector3(5.4, 0, -17.2))


func build_exterior() -> void:
	var out := grounds(8, -19, 2121, "facade_doctor", 4)
	out.park("car_blue", -3)
	out.park("car_cream", 2)
	out.wheel_stops([-3, -2, -1, 1, 2, 3])
	out.put("bench", 11.4, -12.0, 90)
	out.put("hospital/wheelchair", -10.6, -4.2, 200)
	finish_grounds(out)

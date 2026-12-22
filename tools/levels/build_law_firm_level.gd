extends "res://tools/levels/office_builder.gd"
## Builds res://scenes/worlds/levels/8_law_firm_world.tscn, level 8.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_law_firm_level.gd
##
## Two keys, one corridor and a camera at each end of it. The desk that runs the cameras is
## in the security room, and so is a guard. See docs/levels/8_law_firm_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -21  +--------------+-----------+--------------+
##            |  PARTNER     |  ARCHIVE  |  RESTROOM    |
##            |  KEY 1 (boss)|  LOCKED(1)|  LOCKED (2)  |
##            |              |  KEY 2    |              |
##   z = -14  +---- door ----+-- door ---+------- door--+
##            CAM2      corridor (guard: end to end)  CAM3
##   z = -10  +- glass door -+--- gap ---+--------------+
##            |  MEETING     | RECEPTION |  SECURITY    |
##            |  ROOM        glass  CAM1 ]  THE SWITCH  |
##   z =  -3  +--------------+-- door ---+--------------+
##          x = -12        x = -4      x = 4         x = 12

const OUT := "res://scenes/worlds/levels/8_law_firm_world.tscn"
const NEXT := "res://scenes/worlds/levels/9_headquarters_world.tscn"
const PANEL_FLOOR := Color("#9e4539")

var archive_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "LawFirmWorld"
	next_level = NEXT
	song = &"head_office"


func build() -> void:
	var ground := ground_and_street(12, 21)
	room_floor(ground, "ReceptionFloor", -4, -3, 4, -10, checker_material(MARBLE, MARBLE_DARK, 1.0))
	room_floor(ground, "MeetingFloor", -12, -3, -4, -10, carpet(CARPET_NAVY, CARPET_NAVY_DARK))
	room_floor(ground, "SecurityFloor", 4, -3, 12, -10, colour_material(VINYL))
	room_floor(ground, "PassageFloor", -12, -10, 12, -14, carpet(CARPET_GREEN, CARPET_GREEN_DARK))
	room_floor(ground, "BoardroomFloor", -12, -14, -4, -21, carpet(CARPET_NAVY, CARPET_NAVY_DARK))
	room_floor(ground, "ArchiveFloor", -4, -14, 4, -21, colour_material(PANEL_FLOOR))
	room_floor(ground, "RestroomFloor", 4, -14, 12, -21, bathroom_material())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -21, {-8: curtains, -6: curtains, 8: win, 10: blinds}, {-8: win, 0: blinds},
			{-7: blinds}, {-7: curtains, -17: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, -4, -3, -10, {-5: GLASS, -7: GLASS_DOOR, -9: GLASS})
	wall_z(walls, 4, -3, -10, {-7: door_piece})
	wall_x(walls, -10, -12, -4, {-11: GLASS, -9: GLASS_DOOR, -7: GLASS, -5: GLASS})
	wall_x(walls, -10, -4, 4, {-1: "", 1: ""})
	wall_x(walls, -10, 4, 12, {9: door_piece})
	wall_x(walls, -14, -12, -4, {-7: door_piece})
	wall_x(walls, -14, -4, 4, {1: door_piece})
	wall_x(walls, -14, 4, 12, {7: door_piece})
	wall_z(walls, -4, -14, -21)
	wall_z(walls, 4, -14, -21)
	doorway_z(walls, 4, -7, "SecurityDoor")
	doorway_x(walls, 9, -10, "SecurityBackDoor")
	doorway_x(walls, -7, -14, "PartnerDoor")
	archive_door = doorway_x(walls, 1, -14, "ArchiveDoor")
	archive_door.locked = true
	restroom_door = door_x(walls, 7, -14, "RestroomDoor")
	restroom_door.locked = true

	build_reception()
	build_meeting_room()
	build_security()
	build_partner()
	build_archive()
	build_restroom()

	var cameras := [
		camera("Camera1", 4, -4.6, 90, 40, 6.0, 0.0, 4.0),
		camera("Camera2", -12, -12, -90, 24, 9.0, 0.2, 3.6),
		camera("Camera3", 12, -12, 90, 24, 9.0, 0.7, 3.6),
	]
	camera_switch(env.get_node("SecurityRoom"), "CameraSwitch", Vector3(6.4, 0, -9.5), 0, cameras)

	# Watches the screens, then does his rounds of reception.
	add_guard("DeskGuard", SECURITY, 2.4, [
		Vector3(6.4, 0, -8.0), Vector3(5.2, 0, -7.0), Vector3(1.8, 0, -7.0), Vector3(1.8, 0, -4.3),
		Vector3(-2.6, 0, -4.3), Vector3(-2.6, 0, -8.6), Vector3(1.8, 0, -8.6), Vector3(5.2, 0, -7.0),
	])
	add_guard("CorridorGuard", SECURITY, 2.8, [Vector3(-10.8, 0, -12.0), Vector3(10.8, 0, -12.0)])
	# The senior partner: between his desk and the meeting he's late for.
	add_guard("Partner", BOSS, 2.3, [
		Vector3(-7.0, 0, -15.3), Vector3(-10.8, 0, -15.6), Vector3(-10.8, 0, -19.6), Vector3(-10.8, 0, -15.6),
		Vector3(-7.0, 0, -15.3), Vector3(-9.0, 0, -11.2), Vector3(-9.0, 0, -8.9), Vector3(-9.0, 0, -11.2),
	])
	build_exterior()
	overview_camera(12, -21)


func build_reception() -> void:
	var room := group(env, "Reception")
	office("reception_desk", room, Vector3(-0.3, 0, -6.6), 180)
	office("sofa", room, Vector3(-3.4, 0, -4.6), -90)
	prop("potted_plant", room, Vector3(-3.5, 0, -9.4))
	prop("potted_plant", room, Vector3(3.5, 0, -9.4))


func build_meeting_room() -> void:
	var room := group(env, "MeetingRoom")
	meeting_set(room, -8.4, -6.4, 0, [Look.GENT, -1, Look.SOCIALITE, -1, Look.SALESMAN, Look.GRANNY])
	office("whiteboard", room, Vector3(-11.8, 0.7, -5.0), -90)
	prop("potted_plant", room, Vector3(-11.4, 0, -9.4))
	office("bookshelf", room, Vector3(-5.4, 0, -3.45))


func build_security() -> void:
	var room := group(env, "SecurityRoom")
	office("filing_cabinet", room, Vector3(11.5, 0, -7.6), 90)
	desk(room, 8.8, -5.2, 90)
	office("bookshelf", room, Vector3(5.6, 0, -3.45))
	office("water_cooler", room, Vector3(11.6, 0, -4.4), 90)


func build_partner() -> void:
	var room := group(env, "Partner")
	desk(room, -7.6, -18.4, 180, -1, "desk_boss")
	office("bookshelf", room, Vector3(-4.4, 0, -17.0), 90)
	office("bookshelf", room, Vector3(-4.4, 0, -19.2), 90)
	office("sofa", room, Vector3(-10.0, 0, -20.4), 0)
	prop("coat_stand", room, Vector3(-4.6, 0, -14.6))
	key(room, "ArchiveKey", Vector3(-6.8, 0.8, -18.1), archive_door)


func build_archive() -> void:
	var room := group(env, "Archive")
	for z in [-16.6, -18.6]:
		office("bookshelf", room, Vector3(-1.8, 0, z))
		office("bookshelf", room, Vector3(1.4, 0, z))
	office("filing_cabinet", room, Vector3(2.6, 0, -20.55), 180)
	desk(room, -2.6, -20.4)
	key(room, "RestroomKey", Vector3(-2.0, 0.78, -20.25), restroom_door, 1)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [6.0, 8.0, 10.0]:
		prop("toilet", restroom, Vector3(x, 0, -20.5), 180)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -15.6), 90)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -16.8), 90)
	restroom_zone(4, -14, 12, -21, Vector3(8, 0, -19.2))


func build_exterior() -> void:
	var out := grounds(12, -21, 808, "facade_office", 4)
	out.park("limo", -3)
	out.park("car_cream", 3)
	out.park("car_mint", 5)
	out.park("taxi", -5, true)
	out.wheel_stops([-5, -4, -2, -1, 1, 2, 3, 4, 5])
	out.put("flagpole", -10.6, -2.3, 180)
	out.put("flagpole", 11.6, -2.3, 180)
	out.paving("Courtyard", -17.0, -6.0, -13.4, -16.0)
	out.put("fountain", -15.3, -11.0)
	out.put("bench", -14.4, -7.4, 0)
	out.put("bench", -14.4, -14.8, 180)
	out.put("flower_bed", 15.4, -8.0, 90)
	out.put("flower_bed", 15.4, -12.0, 90)
	finish_grounds(out)

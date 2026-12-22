extends "res://tools/levels/office_builder.gd"
## Builds res://scenes/worlds/levels/10_executive_tower_world.tscn, level 10.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_executive_tower_level.gd
##
## The last of the offices: three keys, six cameras and six guards, with the only toilet on
## the far side of all of them. See docs/levels/10_executive_tower_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -27  +-------------+-------------+-------------+
##            |  CEO SUITE  |  BOARDROOM  |  RESTROOM   |
##            |  LOCKED (2) |  (boss)     |  LOCKED (3) |
##            |  KEY 3      |             |             |
##   z = -20  +--- door ----+-glass door--+---- door ---+
##            CAM4       top corridor (guard)        CAM5
##   z = -16  +--------+ gap  +----------+----- door ---+
##            | ARCHIVE| HALL | SECURITY |  SERVER ROOM |
##            | KEY 1  ](guard] SWITCH   |  LOCKED (1)  |
##            |        | CAM3 | (guard)  |  KEY 2  CAM6 |
##   z = -10  +--------+ gap  +----------+--------------+
##            CAM1   open plan (guard)  (guard)      CAM2
##   z =  -3  +------------------ door -----------------+
##          x = -14   x = -6 -2        x = 6          x = 14
##                          (CEO suite x -14..-4, boardroom -4..4)

const OUT := "res://scenes/worlds/levels/10_executive_tower_world.tscn"
const NEXT := "res://scenes/worlds/levels/11_building_plot_world.tscn"
const WALNUT := Color("#7a3045")

var server_door: Node3D
var suite_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "ExecutiveTowerWorld"
	next_level = NEXT
	song = &"head_office"


func build() -> void:
	var ground := ground_and_street(14, 27)
	room_floor(ground, "OpenPlanFloor", -14, -3, 14, -10, carpet(CARPET_NAVY, CARPET_NAVY_DARK))
	room_floor(ground, "ArchiveFloor", -14, -10, -6, -16, colour_material(WALNUT))
	room_floor(ground, "PassageFloor", -14, -16, 14, -20, carpet(CARPET_GREEN, CARPET_GREEN_DARK))
	floor_plane(ground, "PassageFloorHall", Vector3(-4, 0.01, -13), Vector2(4, 6), carpet(CARPET_GREEN, CARPET_GREEN_DARK))
	room_floor(ground, "SecurityFloor", -2, -10, 6, -16, colour_material(VINYL))
	room_floor(ground, "ServerFloor", 6, -10, 14, -16, checker_material(SERVER_TILE, Color("#313638"), 1.0))
	room_floor(ground, "BoardroomFloor", -4, -20, 4, -27, carpet(CARPET_GREY, CARPET_GREY_DARK))
	room_floor(ground, "MeetingFloor", -14, -20, -4, -27, colour_material(WALNUT))
	room_floor(ground, "RestroomFloor", 4, -20, 14, -27, bathroom_material())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	var blinds := "wall_window_blinds"
	shell(-14, 14, -27, {-10: blinds, -8: win, 8: blinds, 10: blinds}, {-8: win, -2: curtains, 2: curtains},
			{-7: blinds, -13: blinds}, {-7: blinds, -13: win, -23: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -10, -14, -6)
	wall_x(walls, -10, -2, 14)
	wall_x(walls, -16, -14, -6)
	wall_x(walls, -16, -2, 14, {9: door_piece})
	wall_z(walls, -6, -10, -16, {-13: door_piece})
	wall_z(walls, -2, -10, -16, {-13: door_piece})
	wall_z(walls, 6, -10, -16)
	wall_x(walls, -20, -14, -4, {-9: door_piece})
	wall_x(walls, -20, -4, 4, {-3: GLASS, -1: GLASS, 1: GLASS_DOOR, 3: GLASS})
	wall_x(walls, -20, 4, 14, {9: door_piece})
	wall_z(walls, -4, -20, -27)
	wall_z(walls, 4, -20, -27)
	doorway_z(walls, -6, -13, "ArchiveDoor")
	doorway_z(walls, -2, -13, "SecurityDoor")
	server_door = doorway_x(walls, 9, -16, "ServerDoor")
	server_door.locked = true
	suite_door = doorway_x(walls, -9, -20, "SuiteDoor")
	suite_door.locked = true
	restroom_door = door_x(walls, 9, -20, "RestroomDoor")
	restroom_door.locked = true

	build_open_plan()
	build_archive()
	build_security()
	build_server_room()
	build_suite()
	build_boardroom()
	build_restroom()

	var cameras := [
		camera("Camera1", -14, -8.8, -90, 38, 7.0, 0.0, 4.0),
		camera("Camera2", 14, -8.8, 90, 38, 7.0, 0.6, 4.0),
		camera("Camera3", -2, -10.8, 90, 58, 6.0, 0.3, 4.4),
		camera("Camera4", -14, -18, -90, 24, 9.0, 0.5, 3.6),
		camera("Camera5", 14, -18, 90, 24, 9.0, 0.1, 3.6),
	]
	# The server room's own camera isn't on the security desk's circuit.
	camera("Camera6", 14, -13, 90, 40, 5.5, 0.0, 3.2)
	camera_switch(env.get_node("SecurityRoom"), "CameraSwitch", Vector3(2.4, 0, -15.5), 0, cameras)

	add_guard("WestGuard", SECURITY, 2.6, [
		Vector3(-12.8, 0, -4.3), Vector3(-1.6, 0, -4.3), Vector3(-1.6, 0, -8.8), Vector3(-12.8, 0, -8.8),
	])
	add_guard("EastGuard", SECURITY, 2.6, [
		Vector3(12.8, 0, -8.8), Vector3(12.8, 0, -4.3), Vector3(1.4, 0, -4.3), Vector3(1.4, 0, -8.8),
	])
	add_guard("HallGuard", SECURITY, 2.8, [
		Vector3(-4.0, 0, -8.8), Vector3(-4.0, 0, -17.6), Vector3(-4.2, 0, -13.1), Vector3(-7.4, 0, -13.0),
		Vector3(-4.2, 0, -13.1),
	])
	add_guard("CorridorGuard", SECURITY, 3.0, [Vector3(12.8, 0, -18.0), Vector3(-12.8, 0, -18.0)])
	add_guard("DeskGuard", SECURITY, 2.4, [
		Vector3(2.4, 0, -14.0), Vector3(4.8, 0, -12.0), Vector3(0.0, 0, -13.0), Vector3(-4.0, 0, -13.4),
		Vector3(0.0, 0, -13.0),
	])
	# The chief executive, from the boardroom to his own front door and back.
	add_guard("ChiefExecutive", BOSS, 2.4, [
		Vector3(-2.9, 0, -21.4), Vector3(1.0, 0, -21.4), Vector3(1.0, 0, -18.8), Vector3(-9.0, 0, -18.8),
		Vector3(1.0, 0, -18.8), Vector3(1.0, 0, -21.4), Vector3(2.9, 0, -21.6), Vector3(1.0, 0, -21.4),
	])
	build_exterior()
	overview_camera(14, -27)


func build_open_plan() -> void:
	var room := group(env, "OpenPlan")
	cubicles(room, -11, -6.5, [Look.GENT, NOOK, Look.GRANNY, -1], [-1, Look.SOCIALITE, NOOK, Look.SALESMAN])
	cubicles(room, 3, -6.5, [NOOK, Look.TEEN, Look.NIGHTHAWK, NOOK], [Look.GRANNY, -1, NOOK, Look.GENT])
	office("reception_desk", room, Vector3(0, 0, -6.6), 180)
	office("water_cooler", room, Vector3(3.4, 0, -9.65), 180)
	office("photocopier", room, Vector3(8.0, 0, -9.5), 180)
	office("poster", room, Vector3(5.6, 0.9, -9.87), 180)
	prop("potted_plant", room, Vector3(-1.6, 0, -3.6))


func build_archive() -> void:
	var room := group(env, "Archive")
	for x in [-9.0, -11.2]:
		office("bookshelf", room, Vector3(x, 0, -12.2), 90)
		office("bookshelf", room, Vector3(x, 0, -14.4), 90)
	office("filing_cabinet", room, Vector3(-13.4, 0, -14.6), -90)
	key(room, "ServerKey", Vector3(-13.2, 1.55, -14.6), server_door)


func build_security() -> void:
	var room := group(env, "SecurityRoom")
	desk(room, 4.0, -10.9, 180, -1)
	office("filing_cabinet", room, Vector3(5.5, 0, -13.8), 90)
	office("bookshelf", room, Vector3(-0.6, 0, -10.45))
	office("water_cooler", room, Vector3(-1.4, 0, -15.4), 180)


func build_server_room() -> void:
	var room := group(env, "ServerRoom")
	for x in [8.6, 10.8]:
		for i in 3:
			office("server_rack", room, Vector3(x, 0, -11.6 - 0.82 * i), -90)
	office("filing_cabinet", room, Vector3(12.6, 0, -10.45), 0)
	key(room, "SuiteKey", Vector3(12.2, 1.55, -10.7), suite_door, 1)


func build_suite() -> void:
	var room := group(env, "Suite")
	desk(room, -9.0, -24.6, 180, -1, "desk_boss")
	office("sofa", room, Vector3(-13.4, 0, -21.8), -90)
	office("sofa", room, Vector3(-13.4, 0, -24.0), -90)
	office("bookshelf", room, Vector3(-5.0, 0, -26.55))
	office("bookshelf", room, Vector3(-4.4, 0, -22.4), 90)
	prop("potted_plant", room, Vector3(-13.4, 0, -26.4))
	key(room, "RestroomKey", Vector3(-8.2, 0.8, -24.3), restroom_door, 2)


func build_boardroom() -> void:
	var room := group(env, "Boardroom")
	meeting_set(room, 0, -24.2)
	office("whiteboard", room, Vector3(-3.8, 0.7, -24.0), -90)
	prop("potted_plant", room, Vector3(3.4, 0, -26.4))


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [6.6, 9.0, 11.4]:
		prop("toilet", restroom, Vector3(x, 0, -26.5), 180)
	prop("restroom_sink", restroom, Vector3(13.63, 0, -21.6), 90)
	prop("restroom_sink", restroom, Vector3(13.63, 0, -22.8), 90)
	restroom_zone(4, -20, 14, -27, Vector3(9, 0, -25.0))


func build_exterior() -> void:
	var out := grounds(14, -27, 1010, "facade_tower", 4)
	out.red_carpet()
	for bay in [-6, -4, -2, 2, 5]:
		out.park("limo" if bay % 4 == 0 or bay == 5 else "car_cream", bay)
	out.wheel_stops([-6, -5, -3, -2, -1, 1, 2, 3, 4, 6])
	out.put("flagpole", -12.2, -2.3, 180)
	out.put("flagpole", 13.0, -2.3, 180)
	for z in [-6.0, -20.0]:
		out.put("flower_bed", 17.4, z, 90)
	out.paving("Plaza", 15.4, -8.0, 19.4, -18.0)
	out.put("fountain", 17.4, -13.0)
	out.paving("Terrace", -19.4, -17.0, -15.4, -26.0)
	out.put("bench", -17.4, -18.4, 0)
	out.put("bench", -17.4, -24.6, 180)
	out.put("gas_tank", -8.4, -29.6, 0)
	out.put("dumpster", 9.0, -29.6, 0)
	finish_grounds(out)

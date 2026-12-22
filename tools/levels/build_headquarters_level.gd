extends "res://tools/levels/office_builder.gd"
## Builds res://scenes/worlds/levels/9_headquarters_world.tscn, level 9.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_headquarters_level.gd
##
## Four cameras, five guards and two keys. The security room has two ways in and a guard who
## leaves it now and then. See docs/levels/9_headquarters_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -23  +------------+-----------+--------+---------+
##            |  DIRECTOR  |  BOARD-   | SERVER | REST-   |
##            |  KEY 1     ]  ROOM     | ROOM(1)| ROOM (2)|
##            |  (boss)    |           | KEY 2  |         |
##   z = -16  +--- door ---+-glass door+--door--+--door---+
##            CAM2        corridor (guard)             CAM3
##   z = -12  +--- door ---+--- gap ---+------- door -----+
##            |  OPEN PLAN |  LOBBY    |  SECURITY        |
##            |  cubicles  ]           ]  THE SWITCH      |
##            |  (guard)   |      CAM1 |  (guard)         |
##   z =  -3  +------------+-- door ---+------------------+
##          x = -14      x = -4      x = 4              x = 14
##                             (server room x 2..8, restroom x 8..14)

const OUT := "res://scenes/worlds/levels/9_headquarters_world.tscn"
const NEXT := "res://scenes/worlds/levels/10_executive_tower_world.tscn"

var server_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "HeadquartersWorld"
	next_level = NEXT
	song = &"head_office"


func build() -> void:
	var ground := ground_and_street(14, 23)
	room_floor(ground, "ReceptionFloor", -4, -3, 4, -12, checker_material(MARBLE, MARBLE_DARK, 1.0))
	room_floor(ground, "OpenPlanFloor", -14, -3, -4, -12, carpet(CARPET_GREY, CARPET_GREY_DARK))
	room_floor(ground, "SecurityFloor", 4, -3, 14, -12, colour_material(VINYL))
	room_floor(ground, "PassageFloor", -14, -12, 14, -16, carpet(CARPET_NAVY, CARPET_NAVY_DARK))
	room_floor(ground, "MeetingFloor", -14, -16, -6, -23, carpet(CARPET_GREEN, CARPET_GREEN_DARK))
	room_floor(ground, "BoardroomFloor", -6, -16, 2, -23, carpet(CARPET_GREY, CARPET_GREY_DARK))
	room_floor(ground, "ServerFloor", 2, -16, 8, -23, checker_material(SERVER_TILE, Color("#313638"), 1.0))
	room_floor(ground, "RestroomFloor", 8, -16, 14, -23, bathroom_material())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	var blinds := "wall_window_blinds"
	shell(-14, 14, -23, {-10: blinds, -8: blinds, 8: win, 10: blinds}, {-10: win, -2: win, 0: curtains, 4: blinds},
			{-7: blinds}, {-5: blinds, -9: blinds, -19: curtains})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_z(walls, -4, -3, -12, {-9: door_piece})
	wall_z(walls, 4, -3, -12, {-7: door_piece})
	wall_x(walls, -12, -14, -4, {-11: door_piece})
	wall_x(walls, -12, -4, 4, {-1: "", 1: ""})
	wall_x(walls, -12, 4, 14, {11: door_piece})
	wall_x(walls, -16, -14, -6, {-9: door_piece})
	wall_x(walls, -16, -6, 2, {-5: GLASS, -3: GLASS, -1: GLASS_DOOR, 1: GLASS})
	wall_x(walls, -16, 2, 14, {5: door_piece, 11: door_piece})
	wall_z(walls, -6, -16, -23, {-19: door_piece})
	wall_z(walls, 2, -16, -23)
	wall_z(walls, 8, -16, -23)
	doorway_z(walls, -4, -9, "OpenPlanDoor")
	doorway_x(walls, -11, -12, "OpenPlanBackDoor")
	doorway_z(walls, 4, -7, "SecurityDoor")
	doorway_x(walls, 11, -12, "SecurityBackDoor")
	doorway_x(walls, -9, -16, "DirectorDoor")
	doorway_z(walls, -6, -19, "DirectorSideDoor")
	server_door = doorway_x(walls, 5, -16, "ServerDoor")
	server_door.locked = true
	restroom_door = door_x(walls, 11, -16, "RestroomDoor")
	restroom_door.locked = true

	build_lobby()
	build_open_plan()
	build_security()
	build_director()
	build_boardroom()
	build_server_room()
	build_restroom()

	var cameras := [
		camera("Camera1", 4, -9.4, 90, 50, 7.0, 0.0, 4.0),
		camera("Camera2", -14, -14, -90, 24, 9.0, 0.5, 3.6),
		camera("Camera3", 14, -14, 90, 24, 9.0, 0.1, 3.6),
	]
	# The server room's own camera isn't on the security desk's circuit.
	camera("Camera4", 8, -21.4, 90, 45, 5.5, 0.3, 3.2)
	camera_switch(env.get_node("SecurityRoom"), "CameraSwitch", Vector3(8.4, 0, -3.65), 180, cameras)

	add_guard("LobbyGuard", SECURITY, 2.6, [
		Vector3(-2.6, 0, -4.3), Vector3(2.6, 0, -4.3), Vector3(2.6, 0, -10.6), Vector3(-2.6, 0, -10.6),
	])
	add_guard("FloorGuard", SECURITY, 2.4, [
		Vector3(-12.9, 0, -4.4), Vector3(-5.2, 0, -4.4), Vector3(-5.2, 0, -10.8), Vector3(-12.9, 0, -10.8),
	])
	add_guard("CorridorGuard", SECURITY, 3.0, [Vector3(-12.8, 0, -14.0), Vector3(12.8, 0, -14.0)])
	# Watches the screens, then goes round by the corridor to stretch his legs.
	add_guard("DeskGuard", SECURITY, 2.4, [
		Vector3(8.4, 0, -5.4), Vector3(5.6, 0, -7.0), Vector3(2.4, 0, -7.4), Vector3(5.6, 0, -7.0),
		Vector3(11.0, 0, -10.4), Vector3(11.0, 0, -13.2), Vector3(11.0, 0, -10.4), Vector3(8.4, 0, -5.4),
	])
	add_guard("Director", BOSS, 2.4, [
		Vector3(-9.0, 0, -17.4), Vector3(-7.4, 0, -19.0), Vector3(-4.6, 0, -19.0), Vector3(-4.6, 0, -17.3),
		Vector3(0.9, 0, -17.3), Vector3(-4.6, 0, -17.3), Vector3(-4.6, 0, -19.0), Vector3(-7.4, 0, -19.0),
	])
	build_exterior()
	overview_camera(14, -23)


func build_lobby() -> void:
	var room := group(env, "Lobby")
	office("reception_desk", room, Vector3(0, 0, -7.2), 180)
	office("sofa", room, Vector3(-3.4, 0, -6.4), -90)
	prop("potted_plant", room, Vector3(-3.5, 0, -11.4))
	prop("potted_plant", room, Vector3(3.5, 0, -11.4))
	prop("potted_plant", room, Vector3(-1.6, 0, -3.6))


func build_open_plan() -> void:
	var room := group(env, "OpenPlan")
	cubicles(room, -12, -7.6, [Look.GRANNY, NOOK, Look.SALESMAN], [NOOK, Look.TEEN, -1])
	office("filing_cabinet", room, Vector3(-7.4, 0, -11.55), 180)
	office("photocopier", room, Vector3(-5.0, 0, -11.45), 180)
	office("water_cooler", room, Vector3(-13.6, 0, -11.6), -45)
	office("bookshelf", room, Vector3(-9.0, 0, -3.45))


func build_security() -> void:
	var room := group(env, "SecurityRoom")
	office("filing_cabinet", room, Vector3(13.5, 0, -6.4), 90)
	desk(room, 7.6, -9.4, 0)
	office("bookshelf", room, Vector3(6.0, 0, -11.55), 0)
	office("server_rack", room, Vector3(13.4, 0, -9.6), 90)
	office("water_cooler", room, Vector3(4.5, 0, -4.0), -90)


func build_director() -> void:
	var room := group(env, "Director")
	desk(room, -11.2, -19.8, 180, -1, "desk_boss")
	office("sofa", room, Vector3(-13.4, 0, -17.2), -90)
	office("bookshelf", room, Vector3(-7.4, 0, -22.55))
	prop("potted_plant", room, Vector3(-13.4, 0, -22.4))
	key(room, "ServerKey", Vector3(-10.4, 0.8, -19.5), server_door)


func build_boardroom() -> void:
	var room := group(env, "Boardroom")
	meeting_set(room, -1.9, -20.0)
	office("whiteboard", room, Vector3(1.8, 0.7, -19.0), 90)
	prop("potted_plant", room, Vector3(-5.4, 0, -22.4))
	prop("potted_plant", room, Vector3(1.4, 0, -22.4))


func build_server_room() -> void:
	var room := group(env, "ServerRoom")
	# Two rows of racks, back to back with the aisles between them.
	for z in [-18.4, -20.6]:
		for i in 3:
			office("server_rack", room, Vector3(4.2 + 0.82 * i, 0, z), 180)
	key(room, "RestroomKey", Vector3(2.7, 0.8, -22.3), restroom_door, 1)
	office("filing_cabinet", room, Vector3(3.2, 0, -22.55), 180)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [9.6, 11.4]:
		prop("toilet", restroom, Vector3(x, 0, -22.5), 180)
	prop("restroom_sink", restroom, Vector3(13.63, 0, -17.6), 90)
	prop("restroom_sink", restroom, Vector3(13.63, 0, -18.8), 90)
	restroom_zone(8, -16, 14, -23, Vector3(11, 0, -21.0))


func build_exterior() -> void:
	var out := grounds(14, -23, 909, "facade_tower", 4)
	out.red_carpet()
	for bay in [-6, -5, -2, 2, 4, 6]:
		out.park(["car_blue", "limo", "car_cream", "car_red"][absi(bay) % 4], bay)
	out.wheel_stops([-6, -4, -3, -2, -1, 1, 2, 3, 4, 5, 6])
	out.put("flagpole", -12.2, -2.3, 180)
	out.put("flagpole", 13.0, -2.3, 180)
	out.paving("Plaza", -19.2, -6.0, -15.4, -18.0)
	out.put("fountain", -17.3, -12.0)
	out.put("bench", -16.4, -8.0, 0)
	out.put("bench", -16.4, -16.0, 180)
	out.paving("Loading", 15.4, -8.0, 19.4, -18.0, Dresser.YARD)
	out.put("box_truck", 17.4, -13.0, 180, "Vehicles")
	out.put("crate_stack", 16.4, -17.2, 6)
	out.put("gas_tank", 5.0, -25.4, 0)
	finish_grounds(out)

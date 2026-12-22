extends "res://tools/levels/office_builder.gd"
## Builds res://scenes/worlds/levels/7_call_centre_world.tscn, level 7.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_call_centre_level.gd
##
## One huge floor of cubicles. Their partitions hide the player from guards and cameras, and
## the aisles between them are where both are looking. See docs/levels/7_call_centre_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -19  +--------------+-----------+---------------+
##            |  SUPERVISOR  |  PRINT    |   RESTROOM    |
##            |  KEY (boss)  ]  ROOM     |   LOCKED      |
##   z = -14  +-- glass door-+-gap--CAM2-+--------- door-+
##            |      back aisle                         CAM3
##            |   [][][][] cubicles     [][][][]         |
##            CAM1   middle aisle                        |
##            |   [][][][] (guard)      [][][][] (guard) |
##   z =  -3  +------------------ door ------------------+
##          x = -12        x = -4      x = 4          x = 12

const OUT := "res://scenes/worlds/levels/7_call_centre_world.tscn"
const NEXT := "res://scenes/worlds/levels/8_law_firm_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "CallCentreWorld"
	next_level = NEXT
	song = &"office"


func build() -> void:
	var ground := ground_and_street(12, 19)
	room_floor(ground, "CubicleFloor", -12, -3, 12, -14, carpet(CARPET_GREY, CARPET_GREY_DARK))
	room_floor(ground, "MeetingFloor", -12, -14, -4, -19, carpet(CARPET_GREEN, CARPET_GREEN_DARK))
	room_floor(ground, "PrintFloor", -4, -14, 4, -19, colour_material(VINYL))
	room_floor(ground, "RestroomFloor", 4, -14, 12, -19, bathroom_material())

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -19, {-8: blinds, -6: win, 8: blinds, 10: blinds}, {-8: win, 0: blinds},
			{-7: blinds}, {-5: blinds, -11: blinds, -17: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -14, -12, -4, {-11: GLASS, -9: GLASS, -7: GLASS, -5: door_piece})
	wall_x(walls, -14, -4, 4, {-1: ""})
	wall_x(walls, -14, 4, 12, {9: door_piece})
	wall_z(walls, -4, -14, -19, {-17: door_piece})
	wall_z(walls, 4, -14, -19)
	nav_link(walls, "PrintRoomLink", Vector3(-1, 0, -14), true)
	doorway_x(walls, -5, -14, "SupervisorDoor")
	doorway_z(walls, -4, -17, "SupervisorSideDoor")
	restroom_door = door_x(walls, 9, -14, "RestroomDoor")
	restroom_door.locked = true

	build_floor()
	build_supervisor()
	build_print_room()
	build_restroom()

	# Down the middle aisle from the west, across the back aisle from its middle, and over
	# the restroom door.
	camera("Camera1", -12, -8.5, -90, 26, 8.0, 0.0, 4.5)
	camera("Camera2", 3, -14, 180, 55, 6.0, 0.4, 5.0)
	camera("Camera3", 12, -11.4, 90, 48, 6.0, 0.7, 4.0)

	# The two guards go round their blocks in opposite directions.
	add_guard("WestGuard", SECURITY, 2.6, [
		Vector3(-11.0, 0, -4.2), Vector3(-0.9, 0, -4.2), Vector3(-0.9, 0, -12.9), Vector3(-11.0, 0, -12.9),
	])
	add_guard("EastGuard", SECURITY, 2.6, [
		Vector3(11.0, 0, -12.9), Vector3(11.0, 0, -4.2), Vector3(0.9, 0, -4.2), Vector3(0.9, 0, -12.9),
	])
	# The supervisor checks on his key, then goes out to breathe down people's necks.
	add_guard("Supervisor", BOSS, 2.2, [
		Vector3(-9.6, 0, -15.1), Vector3(-5.0, 0, -15.1), Vector3(-5.0, 0, -12.7), Vector3(-10.8, 0, -8.5),
		Vector3(-1.4, 0, -8.5), Vector3(-5.0, 0, -12.9), Vector3(-5.0, 0, -15.1),
	])
	build_exterior()
	overview_camera(12, -19)


func build_floor() -> void:
	var plan := group(env, "Cubicles")
	cubicles(plan, -10, -6.5, [Look.TEEN, NOOK, Look.GRANNY, -1], [Look.SALESMAN, -1, NOOK, Look.GENT])
	cubicles(plan, -10, -10.5, [-1, Look.SOCIALITE, Look.NIGHTHAWK, NOOK], [NOOK, Look.TEEN, -1, Look.SALESMAN])
	cubicles(plan, 2, -6.5, [NOOK, Look.SALESMAN, -1, Look.TEEN], [Look.GRANNY, NOOK, Look.SOCIALITE, -1])
	cubicles(plan, 2, -10.5, [Look.GENT, -1, NOOK, Look.GRANNY], [-1, Look.NIGHTHAWK, Look.TEEN, NOOK])
	prop("potted_plant", plan, Vector3(-1.6, 0, -3.6))
	prop("potted_plant", plan, Vector3(1.6, 0, -3.6))
	office("water_cooler", plan, Vector3(11.6, 0, -6.4), 90)
	office("poster", plan, Vector3(6.4, 0.9, -13.87), 180)


func build_supervisor() -> void:
	var room := group(env, "Supervisor")
	desk(room, -8.0, -17.2, 180, -1, "desk_boss")
	office("filing_cabinet", room, Vector3(-11.5, 0, -16.6), -90)
	prop("potted_plant", room, Vector3(-11.4, 0, -14.7))
	office("whiteboard", room, Vector3(-5.8, 0.7, -18.8), 180)
	key(room, "RestroomKey", Vector3(-7.3, 0.8, -16.95), restroom_door)


func build_print_room() -> void:
	var room := group(env, "PrintRoom")
	office("photocopier", room, Vector3(-1.6, 0, -18.5), 180)
	office("photocopier", room, Vector3(0.4, 0, -18.5), 180)
	office("bookshelf", room, Vector3(3.6, 0, -16.6), 90)
	office("filing_cabinet", room, Vector3(2.4, 0, -18.55), 180)
	office("water_cooler", room, Vector3(-3.6, 0, -14.6), -90)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [6.0, 8.0, 10.0]:
		prop("toilet", restroom, Vector3(x, 0, -18.5), 180)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -15.2), 90)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -16.4), 90)
	restroom_zone(4, -14, 12, -19, Vector3(9, 0, -17.2))


func build_exterior() -> void:
	var out := grounds(12, -19, 707, "facade_office", 4)
	for bay in [-5, -3, -2, 2, 3, 5]:
		out.park(["car_blue", "car_red", "car_cream", "car_mint"][absi(bay * 3) % 4], bay, bay % 2 == 0)
	out.wheel_stops([-5, -4, -3, -2, -1, 1, 2, 3, 4, 5])
	out.oil_stains([-4, 1])
	out.put("bus_stop", 9.0, -0.35, 180)
	out.paving("SmokingArea", 13.3, -5.0, 17.0, -12.0)
	out.put("bench", 15.4, -6.6, -90)
	out.put("bench", 15.4, -9.6, -90)
	out.put("newspaper_box", 14.2, -11.2, -90)
	out.put("dumpster", -15.6, -8.0, -90)
	out.put("crate_stack", -15.4, -11.0, 70)
	out.put("gas_tank", 6.0, -21.4, 0)
	finish_grounds(out)

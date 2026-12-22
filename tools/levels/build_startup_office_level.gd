extends "res://tools/levels/office_builder.gd"
## Builds res://scenes/worlds/levels/6_startup_office_world.tscn, level 6.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_startup_office_level.gd
##
## The first office, and the first security camera: one room of desks, one camera sweeping
## its back wall, a guard on his rounds and a boss pacing between the meeting and the
## biscuits. See docs/levels/6_startup_office_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -15  +-----------+--------+------------+
##            |  MEETING  | BREAK  |  RESTROOM  |
##            |  KEY      ] ROOM   |  LOCKED    |
##   z = -10  +-- glass --+- gap --+--- door ---+
##            |   CAM                           |
##            |     desks     (guard: round)    |
##            |     desks                       |
##   z =  -3  +------------- door --------------+
##          x = -8      x = -2   x = 2        x = 8

const OUT := "res://scenes/worlds/levels/6_startup_office_world.tscn"
const NEXT := "res://scenes/worlds/levels/7_call_centre_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "StartupOfficeWorld"
	next_level = NEXT
	song = &"office"


func build() -> void:
	var ground := ground_and_street(8, 15)
	room_floor(ground, "OpenPlanFloor", -8, -3, 8, -10, carpet(CARPET_GREY, CARPET_GREY_DARK))
	room_floor(ground, "MeetingFloor", -8, -10, -2, -15, carpet(CARPET_NAVY, CARPET_NAVY_DARK))
	room_floor(ground, "BreakRoomFloor", -2, -10, 2, -15, colour_material(VINYL))
	room_floor(ground, "RestroomFloor", 2, -10, 8, -15, bathroom_material())

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-8, 8, -15, {-4: win, -6: blinds, 6: blinds}, {-4: win, 0: blinds},
			{-7: blinds}, {-7: blinds, -13: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -10, -8, -2, {-7: GLASS, -5: GLASS, -3: door_piece})
	wall_x(walls, -10, -2, 2, {-1: "", 1: "wall_straight_inner"})
	wall_x(walls, -10, 2, 8, {5: door_piece})
	wall_z(walls, -2, -10, -15, {-13: door_piece})
	wall_z(walls, 2, -10, -15)
	nav_link(walls, "BreakRoomLink", Vector3(-1, 0, -10), true)
	doorway_x(walls, -3, -10, "MeetingDoor")
	doorway_z(walls, -2, -13, "MeetingSideDoor")
	restroom_door = door_x(walls, 5, -10, "RestroomDoor")
	restroom_door.locked = true

	build_open_plan()
	build_meeting_room()
	build_break_room()
	build_restroom()
	# Over the restroom's end of the back wall, sweeping the way to its door.
	camera("Camera1", 7.86, -6.5, 90, 42, 6.5)
	add_guard("Guard", SECURITY, 2.4, [
		Vector3(-6.8, 0, -8.5),
		Vector3(6.4, 0, -8.5),
		Vector3(6.4, 0, -4.2),
		Vector3(-6.8, 0, -4.2),
	])
	# Out through the break room and back in at the front, so the meeting room is empty while
	# he goes round.
	add_guard("Boss", BOSS, 2.2, [
		Vector3(-3.2, 0, -11.2),
		Vector3(-7.3, 0, -11.2),
		Vector3(-3.0, 0, -11.2),
		Vector3(-3.0, 0, -13.0),
		Vector3(-0.6, 0, -13.0),
		Vector3(-1.0, 0, -9.2),
		Vector3(-3.0, 0, -9.2),
	])
	build_exterior()
	overview_camera(8, -15)


func build_open_plan() -> void:
	var plan := group(env, "OpenPlan")
	pod(plan, -4.4, -6.5, Look.SALESMAN, Look.TEEN)
	pod(plan, -2.7, -6.5, -1, Look.SOCIALITE)
	pod(plan, 1.9, -6.5, Look.GRANNY)
	pod(plan, 3.6, -6.5, -1, Look.GENT)
	office("filing_cabinet", plan, Vector3(-0.4, 0, -6.5), 90)
	office("photocopier", plan, Vector3(3.2, 0, -9.5), 180)
	office("water_cooler", plan, Vector3(1.4, 0, -9.65), 180)
	prop("potted_plant", plan, Vector3(-1.6, 0, -3.6))
	prop("potted_plant", plan, Vector3(1.6, 0, -3.6))
	office("sofa", plan, Vector3(-7.5, 0, -6.5), -90)
	office("poster", plan, Vector3(1.0, 0.9, -9.87), 180)


func build_meeting_room() -> void:
	var meeting := group(env, "Meeting")
	meeting_set(meeting, -5.3, -13.0)
	office("whiteboard", meeting, Vector3(-7.82, 0.7, -11.6), -90)
	prop("potted_plant", meeting, Vector3(-2.6, 0, -14.4))
	key(meeting, "RestroomKey", Vector3(-6.55, 0.77, -13.0), restroom_door)


func build_break_room() -> void:
	var room := group(env, "BreakRoom")
	unit_row(room, Vector3(-1.5, 0, -14.72), Vector3(1, 0, 0), 90, ["counter_top_01", "counter_top_sink_01"])
	prop("coffee_machine", room, Vector3(-1.5, 0.73, -14.55), 180)
	fridge(room, "Fridge", Vector3(1.42, 0, -14.55), 90)
	office("water_cooler", room, Vector3(1.6, 0, -12.6), 90)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	prop("toilet", restroom, Vector3(6.4, 0, -14.5), 180)
	prop("toilet", restroom, Vector3(4.4, 0, -14.5), 180)
	prop("restroom_sink", restroom, Vector3(7.63, 0, -11.2), 90)
	restroom_zone(2, -10, 8, -15, Vector3(5.4, 0, -13.2))


func build_exterior() -> void:
	var out := grounds(8, -15, 606, "facade_office", 3)
	out.park("car_blue", -3)
	out.park("car_red", 2)
	out.park("car_blue", 4, true)
	out.put("motorbike", -11.4, 4.0, -10, "Vehicles")
	out.wheel_stops([-3, -2, -1, 1, 2, 3])
	out.paving("Terrace", -13.0, -5.0, -9.3, -13.0)
	out.put("bench", -11.6, -6.6, 90)
	out.put("bench", -11.6, -11.0, 90)
	out.put("dumpster", 11.6, -9.0, 90)
	out.put("bin_bags", 11.4, -11.0, 20)
	out.put("tree_round", 11.4, -17.0)
	out.put("tree_blossom", -11.0, -17.6)
	finish_grounds(out)

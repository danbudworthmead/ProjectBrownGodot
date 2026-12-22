extends "res://tools/levels/site_builder.gd"
## Builds res://scenes/worlds/levels/15_high_rise_world.tscn, level 15, the last one.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_high_rise_level.gd
##
## Everything at once: three keys, two pits, scaffolding into a room with no door, moving
## cover, and two security cameras. See docs/levels/15_high_rise_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z). # is scaffolding, L a lift:
##
##   z = -29  +--------------+----------+-------------+
##            |  LIFT SHAFT  |  OFFICE  |  WASHROOM   |
##            |  (no door)   |  LOCKED  |  LOCKED (3) |
##            |  KEY 1    L  |  (2)     |             |
##            |           #  |  KEY 3   |             |
##   z = -20  +-----------#--+--- door -+--- door ----+
##            |           L   landing  ====         CAM2
##   z = -16  +=============+       +- door ----------+
##            | cement      | cause-|  STORE          |
##            | P ^     v P | way CAM1 LOCKED (1)     |
##            |             |       |  [ P > ]  KEY 2 |
##   z = -10  +=============+       +-----------------+
##            |     ====   ground floor (three)       |
##   z =  -3  +---------------- door -----------------+
##          x = -14       x = -4   x = 4            x = 14

const OUT := "res://scenes/worlds/levels/15_high_rise_world.tscn"

var store_door: Node3D
var office_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "HighRiseWorld"
	next_level = "res://scenes/worlds/levels/16_toy_museum_world.tscn"
	song = &"high_rise"
	pits = [Rect2(-13.9, -15.6, 9.7, 6), Rect2(6.2, -15.9, 5.6, 5.8)]


func build() -> void:
	var ground := ground_and_street(14, 29)
	room_floor(ground, "SlabFloor", -14, -3, 14, -10, slab())
	room_floor(ground, "DirtFloor", -14, -10, 4, -20, dirt())
	floor_plane(ground, "DirtFloorLanding", Vector3(9, 0.01, -18), Vector2(10, 4), dirt())
	room_floor(ground, "StoreroomFloor", 4, -10, 14, -16, colour_material(STONE))
	room_floor(ground, "ShaftFloor", -14, -20, -4, -29, colour_material(STONE))
	room_floor(ground, "CabinFloor", -4, -20, 4, -29, ply())
	room_floor(ground, "RestroomFloor", 4, -20, 14, -29, bathroom_material())
	dig()

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-14, 14, -29, {-8: win, -10: blinds, 8: blinds, 10: blinds}, {-8: win, 0: blinds},
			{-5: blinds, -13: win}, {-5: blinds, -17: blinds, -25: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -10, 4, 14)
	wall_x(walls, -16, 4, 14, {5: door_piece})
	wall_z(walls, 4, -10, -16)
	wall_x(walls, -20, -14, -4)
	wall_x(walls, -20, -4, 4, {1: door_piece})
	wall_x(walls, -20, 4, 14, {9: door_piece})
	wall_z(walls, -4, -20, -29)
	wall_z(walls, 4, -20, -29)
	store_door = doorway_x(walls, 5, -16, "StoreDoor")
	store_door.locked = true
	office_door = doorway_x(walls, 1, -20, "OfficeDoor")
	office_door.locked = true
	restroom_door = door_x(walls, 9, -20, "RestroomDoor")
	restroom_door.locked = true

	# Over the wall into the lift shaft, which has no other way in.
	lift("LiftLanding", -9, -17.8)
	scaffold("Shaft", [Vector2(-9, -19.8), Vector2(-9, -21.8), Vector2(-9, -23.8)],
			[Vector2(-9, -18.8), Vector2(-9, -24.8)])
	lift("LiftShaft", -9, -25.8, 2.2, 2.0)

	build_ground_floor()
	build_store()
	build_shaft()
	build_office()
	build_washroom()

	var half_trip := 1.8 + 4.0 / 1.7
	platform("PlatformWest", Vector2(-12, -10.6), [Vector2(-12, -14.6)])
	platform("PlatformEast", Vector2(-6, -10.6), [Vector2(-6, -14.6)], 1.7, 1.8, half_trip)
	platform("PlatformStore", Vector2(7.2, -13), [Vector2(10.8, -13)])
	panel("PanelFront", Vector2(8, -6.2), [Vector2(-8, -6.2)], 0, 1.7, 1.2)
	panel("PanelLanding", Vector2(1.4, -18.1), [Vector2(9.6, -18.1)], 0, 1.5, 1.6)

	camera("Camera1", 4, -13, 90, 52, 7.0, 0.0, 4.2)
	camera("Camera2", 14, -18, 90, 24, 8.0, 0.4, 3.6)

	add_guard("Foreman", FOREMAN, 2.8, [Vector3(-1.4, 0, -4.3), Vector3(-12.4, 0, -4.3)])
	add_guard("Mate", BUILDER, 2.5, [Vector3(12.4, 0, -8.2), Vector3(-12.4, 0, -8.2)])
	add_guard("CausewayBuilder", BUILDER, 2.5, [
		Vector3(-2.6, 0, -8.8), Vector3(-2.6, 0, -16.2), Vector3(2.6, 0, -16.2), Vector3(2.6, 0, -8.8),
	])
	# Past the lift to the store's door and back, so there's time to ride up behind him.
	add_guard("LandingBuilder", BUILDER, 2.5, [
		Vector3(-12.6, 0, -18.4), Vector3(-12.0, 0, -16.4), Vector3(4.4, 0, -16.7), Vector3(-12.0, 0, -16.4),
	])
	add_guard("SiteManager", BOSS, 2.4, [Vector3(12.4, 0, -17.0), Vector3(-1.6, 0, -17.0), Vector3(-1.6, 0, -19.2),
		Vector3(12.4, 0, -19.2)])
	add_guard("Security", SECURITY, 2.6, [Vector3(12.4, 0, -4.3), Vector3(1.4, 0, -4.3)])
	build_exterior()
	overview_camera(14, -29)


func build_ground_floor() -> void:
	var room := group(env, "GroundFloor")
	site("block_stack", room, Vector3(-11.2, 0, -6.2))
	site("block_stack", room, Vector3(11.2, 0, -6.2))
	site("cement_mixer", room, Vector3(-12.8, 0, -6.2), 30)
	site("brick_stack", room, Vector3(13.2, 0, -6.2), 90)
	site("tool_chest", room, Vector3(9.4, 0, -9.45))
	site("cable_drum", room, Vector3(0, 0, -12.6))
	# Cover on the landing, either side of the lift.
	site("block_stack", room, Vector3(-6.2, 0, -18.7), 90)
	site("brick_stack", room, Vector3(-11.4, 0, -19.3))
	site("block_stack", room, Vector3(0.1, 0, -10.8))
	site("work_lamp", room, Vector3(-13.3, 0, -3.8), -40)


func build_store() -> void:
	var room := group(env, "Store")
	site("workbench", room, Vector3(13.4, 0, -13), -90)
	site("block_stack", room, Vector3(4.9, 0, -10.8))
	key(room, "OfficeKey", Vector3(13.3, 0.95, -12.8), office_door, 1)


func build_shaft() -> void:
	var room := group(env, "Shaft")
	site("beam_stack", room, Vector3(-13.2, 0, -23.0), 90)
	site("pipe_stack", room, Vector3(-5.0, 0, -22.6), 90)
	site("tool_chest", room, Vector3(-12.6, 0, -28.5), 180)
	key(room, "StoreKey", Vector3(-12.5, 1.0, -28.3), store_door)


func build_office() -> void:
	var room := group(env, "Office")
	place("res://scenes/props/office/desk_boss.tscn", room, Vector3(-1.4, 0, -26.4), 180)
	place("res://scenes/props/office/office_chair.tscn", room, Vector3(-1.4, 0, -27.2), 180)
	place("res://scenes/props/office/filing_cabinet.tscn", room, Vector3(2.6, 0, -28.55), 180)
	place("res://scenes/props/office/whiteboard.tscn", room, Vector3(3.8, 0.7, -24.6), 90)
	site("workbench", room, Vector3(-3.4, 0, -22.6), 90)
	key(room, "RestroomKey", Vector3(-0.8, 0.8, -26.1), restroom_door, 2)


func build_washroom() -> void:
	var room := group(env, "Restroom")
	for x in [7.0, 9.0, 11.0]:
		site("portaloo", room, Vector3(x, 0, -28.2), 180)
	restroom_zone(4, -20, 14, -29, Vector3(9, 0, -26.2))


func build_exterior() -> void:
	var out := yard(14, -29, 1515)
	for bay in [-6, -4, -2, 3, 5]:
		out.park("pickup" if bay % 2 == 0 else "car_red", bay)
	out.put("site/crane_mast", 17.4, -8.0)
	out.put("site/crane_mast", -17.4, -24.0)
	out.put("site/dump_truck", -17.4, -10.0, 180, "Vehicles")
	out.put("site/digger", 17.4, -15.0, -20, "Vehicles")
	out.put("site/beam_stack", 17.2, -21.6, 90)
	out.put("site/pipe_stack", -17.2, -16.4, 88)
	out.put("site/skip", 8.0, -31.8)
	out.put("site/dirt_pile", -6.0, -31.8, 10)
	out.put("site/block_stack", 0, -31.4)
	finish_yard(out)

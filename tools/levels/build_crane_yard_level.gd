extends "res://tools/levels/site_builder.gd"
## Builds res://scenes/worlds/levels/14_crane_yard_world.tscn, level 14.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_crane_yard_level.gd
##
## Cranes swing wall panels through the yard, and the player walks along behind them. The
## first key is on an island in the middle of the foundations.
## See docs/levels/14_crane_yard_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z). ==== is a moving panel:
##
##   z = -25  +--------------+--------+--------------+
##            |  STORE       | STACKS |  WASHROOM    |
##            |  LOCKED (1)  |        |  LOCKED (2)  |
##            |  KEY 2       |        |              |
##   z = -20  +----- door ---+        +---- door ----+
##            |  |      back road (builder)      |   |
##   z = -17  |  |   +====================+      |   |
##            |  |   | cement  +-----+    |      |   |
##            | west | P > < P |KEY 1| P > < P   east|
##            | road |         +-----+    | road     |
##   z =  -9  |      +====================+          |
##            |   ====   front yard (foreman, mate)  |
##   z =  -3  +---------------- door ----------------+
##          x = -14   x = -7            x = 7     x = 14

const OUT := "res://scenes/worlds/levels/14_crane_yard_world.tscn"
const NEXT := "res://scenes/worlds/levels/15_high_rise_world.tscn"

var store_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "CraneYardWorld"
	next_level = NEXT
	song = &"high_rise"
	# A ring round the island.
	pits = [
		Rect2(-7, -11.6, 14, 2.6), Rect2(-7, -17, 14, 2.6),
		Rect2(-7, -14.4, 5.6, 2.8), Rect2(1.4, -14.4, 5.6, 2.8),
	]


func build() -> void:
	var ground := ground_and_street(14, 25)
	room_floor(ground, "SlabFloor", -14, -3, 14, -9, slab())
	room_floor(ground, "DirtFloor", -14, -9, 14, -25, dirt())
	room_floor_above(ground, "PlyFloor", -14, -20, -4, -25, ply())
	room_floor_above(ground, "RestroomFloor", 4, -20, 14, -25, bathroom_material())
	dig()

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-14, 14, -25, {-8: win, -10: blinds, 8: blinds, 10: blinds}, {-10: win, 0: win},
			{-5: blinds, -13: blinds}, {-5: blinds, -13: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -20, -14, -4, {-9: door_piece})
	wall_x(walls, -20, 4, 14, {9: door_piece})
	wall_z(walls, -4, -20, -25)
	wall_z(walls, 4, -20, -25)
	store_door = doorway_x(walls, -9, -20, "StoreDoor")
	store_door.locked = true
	restroom_door = door_x(walls, 9, -20, "RestroomDoor")
	restroom_door.locked = true

	build_yard()
	build_store()
	build_washroom()

	# On to the island from the west road, and off it to the east.
	platform("PlatformWest", Vector2(-6, -13), [Vector2(-2.4, -13)], 1.7, 1.8)
	platform("PlatformEast", Vector2(2.4, -13), [Vector2(6, -13)], 1.7, 1.8, 2.0)
	# One panel crosses the front yard between the two guards there. The others go up and
	# down the side roads.
	panel("PanelFront", Vector2(-8, -6.2), [Vector2(8, -6.2)], 0, 1.7, 1.2)
	panel("PanelWest", Vector2(-10.6, -12), [Vector2(-10.6, -15.8)], 90, 1.3, 1.6)
	panel("PanelEast", Vector2(10.6, -15.8), [Vector2(10.6, -12)], 90, 1.3, 1.6)

	add_guard("Foreman", FOREMAN, 2.7, [Vector3(-12.4, 0, -4.3), Vector3(12.4, 0, -4.3)])
	add_guard("Mate", BUILDER, 2.5, [Vector3(12.4, 0, -8.0), Vector3(-12.4, 0, -8.0)])
	add_guard("WestBuilder", BUILDER, 2.5, [
		Vector3(-12.7, 0, -9.6), Vector3(-12.7, 0, -18.4), Vector3(-8.4, 0, -18.4), Vector3(-8.4, 0, -9.6),
	])
	add_guard("EastBuilder", BUILDER, 2.5, [
		Vector3(8.4, 0, -18.4), Vector3(12.7, 0, -18.4), Vector3(12.7, 0, -9.6), Vector3(8.4, 0, -9.6),
	])
	add_guard("BackBuilder", BUILDER, 2.4, [
		Vector3(-5.8, 0, -18.3), Vector3(5.8, 0, -18.3), Vector3(2.8, 0, -20.6), Vector3(2.8, 0, -23.6),
		Vector3(2.8, 0, -20.6),
	])
	build_exterior()
	overview_camera(14, -25)


func build_yard() -> void:
	var room := group(env, "Yard")
	site("cable_drum", room, Vector3(0, 0, -13))
	key(room, "StoreKey", Vector3(0, 0.95, -13), store_door)
	site("block_stack", room, Vector3(-11.3, 0, -6.2))
	site("block_stack", room, Vector3(11.3, 0, -6.2))
	site("brick_stack", room, Vector3(-13.2, 0, -6.2), 90)
	site("tool_chest", room, Vector3(13.4, 0, -6.2), 90)
	site("work_lamp", room, Vector3(-13.3, 0, -19.3), -45)
	site("work_lamp", room, Vector3(13.3, 0, -19.3), 45)
	# The stacks at the back.
	site("beam_stack", room, Vector3(-3.2, 0, -22.6), 90)
	site("block_stack", room, Vector3(-0.6, 0, -21.4))
	site("pipe_stack", room, Vector3(0, 0, -24.1))


func build_store() -> void:
	var store := group(env, "Store")
	site("workbench", store, Vector3(-9.0, 0, -24.4), 180)
	site("block_stack", store, Vector3(-11.6, 0, -22.4))
	site("cement_mixer", store, Vector3(-5.2, 0, -21.4), -60)
	site("plank_stack", store, Vector3(-12.4, 0, -24.4))
	key(store, "RestroomKey", Vector3(-8.7, 0.95, -24.3), restroom_door, 1)


func build_washroom() -> void:
	var room := group(env, "Restroom")
	for x in [7.0, 9.0, 11.0]:
		site("portaloo", room, Vector3(x, 0, -24.2), 180)
	restroom_zone(4, -20, 14, -25, Vector3(9, 0, -22.6))


func build_exterior() -> void:
	var out := yard(14, -25, 1414)
	for bay in [-5, -3, 3, 4]:
		out.park("pickup" if bay % 2 else "car_blue", bay)
	out.put("site/crane_mast", -17.4, -8.0)
	out.put("site/crane_mast", 17.4, -20.0)
	out.put("site/dump_truck", 17.4, -10.0, 0, "Vehicles")
	out.put("site/digger", -17.4, -15.0, 20, "Vehicles")
	out.put("site/beam_stack", -17.2, -21.0, 90)
	out.put("site/skip", -8.0, -27.8)
	out.put("site/dirt_pile", 6.0, -27.8, 10)
	out.put("site/cable_drum", 0, -27.4)
	finish_yard(out)

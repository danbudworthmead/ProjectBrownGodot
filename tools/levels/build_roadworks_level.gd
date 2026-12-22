extends "res://tools/levels/site_builder.gd"
## Builds res://scenes/worlds/levels/12_roadworks_world.tscn, level 12.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_roadworks_level.gd
##
## Two trenches either side of a guarded causeway. The first key is at the far end of the
## west trench, two platforms away: they meet in the middle, and only for a moment.
## See docs/levels/12_roadworks_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -23  +------------+--------+-------------+
##            |  STORE     | STACKS |  WASHROOM   |
##            |  LOCKED (1)| (lad)  |  LOCKED (2) |
##            |  KEY 2     |        |             |
##   z = -18  +---- door --+        +---- door ---+
##            |        top road (builder)         |
##   z = -14  +--wall--=========+      +==========|
##            | KEY 1  | B > < A| CAUSE| PLATFORM |
##            |        | cement | WAY  | ^ cement |
##   z =  -8  +--wall--=========+      +==========|
##            |     front road (foreman)          |
##   z =  -3  +------------- door ----------------+
##          x = -12  -10      -2      3          12

const OUT := "res://scenes/worlds/levels/12_roadworks_world.tscn"
const NEXT := "res://scenes/worlds/levels/13_scaffold_yard_world.tscn"

var store_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "RoadworksWorld"
	next_level = NEXT
	song = &"building_site"
	pits = [Rect2(-10, -13.8, 8, 5.6), Rect2(3, -13.8, 8.9, 5.6)]


func build() -> void:
	var ground := ground_and_street(12, 23)
	room_floor(ground, "SlabFloor", -12, -3, 12, -11, colour_material(STONE))
	room_floor(ground, "DirtFloor", -12, -11, 12, -23, dirt())
	room_floor_above(ground, "PlyFloor", -12, -18, -4, -23, ply())
	room_floor_above(ground, "RestroomFloor", 4, -18, 12, -23, bathroom_material())
	dig()

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -23, {-8: blinds, -6: blinds, 6: win, 8: blinds}, {-8: win, 0: win},
			{-5: blinds, -15: blinds}, {-5: blinds, -21: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -8, -12, -8)
	wall_x(walls, -14, -12, -8)
	wall_x(walls, -18, -12, -4, {-7: door_piece})
	wall_x(walls, -18, 4, 12, {7: door_piece})
	wall_z(walls, -4, -18, -23)
	wall_z(walls, 4, -18, -23)
	store_door = doorway_x(walls, -7, -18, "StoreDoor")
	store_door.locked = true
	restroom_door = door_x(walls, 7, -18, "RestroomDoor")
	restroom_door.locked = true

	build_roads()
	build_store()
	build_washroom()

	# A and B meet over the middle of the west trench, side by side, then part again.
	platform("PlatformA", Vector2(-3, -11), [Vector2(-5, -11)], 1.2, 1.8)
	platform("PlatformB", Vector2(-9, -11), [Vector2(-7, -11)], 1.2, 1.8)
	platform("PlatformC", Vector2(7, -9.2), [Vector2(7, -12.8)], 1.7, 2.0, 1.0)

	add_guard("Foreman", FOREMAN, 2.7, [Vector3(-10.4, 0, -4.8), Vector3(10.4, 0, -4.8)])
	add_guard("CausewayBuilder", BUILDER, 2.4, [Vector3(0.5, 0, -6.6), Vector3(0.5, 0, -16.6)])
	add_guard("RoadBuilder", BUILDER, 2.5, [Vector3(10.4, 0, -16.4), Vector3(-10.4, 0, -16.4)])
	add_guard("Lad", BUILDER, 2.6, [
		Vector3(0, 0, -21.6), Vector3(-2.8, 0, -19.4), Vector3(0, 0, -17.2), Vector3(2.8, 0, -19.4),
	])
	build_exterior()
	overview_camera(12, -23)


func build_roads() -> void:
	var road := group(env, "Roads")
	site("site_barrier", road, Vector3(-4.6, 0, -6.8))
	site("site_barrier", road, Vector3(5.0, 0, -6.8))
	site("block_stack", road, Vector3(-9.0, 0, -7.0))
	site("cement_mixer", road, Vector3(10.6, 0, -6.5), 20)
	site("block_stack", road, Vector3(1.75, 0, -10.4), 90)
	site("cable_drum", road, Vector3(-1.2, 0, -12.4))
	site("block_stack", road, Vector3(-4.6, 0, -14.8))
	site("pipe_stack", road, Vector3(9.6, 0, -14.75))
	site("sandbags", road, Vector3(4.6, 0, -15.0))
	site("tool_chest", road, Vector3(-11.4, 0, -12.9), -90)
	key(road, "StoreKey", Vector3(-11.3, 1.0, -12.6), store_door)
	# The stacks between the two rooms.
	site("brick_stack", road, Vector3(-0.8, 0, -19.6), 90)
	site("block_stack", road, Vector3(0.7, 0, -19.6), 90)
	site("plank_stack", road, Vector3(2.4, 0, -22.4))


func build_store() -> void:
	var store := group(env, "Store")
	site("workbench", store, Vector3(-8.0, 0, -22.4), 180)
	site("block_stack", store, Vector3(-9.6, 0, -20.4))
	site("beam_stack", store, Vector3(-11.3, 0, -20.6), 90)
	site("cable_drum", store, Vector3(-5.0, 0, -22.0))
	key(store, "RestroomKey", Vector3(-7.7, 0.95, -22.3), restroom_door, 1)


func build_washroom() -> void:
	var room := group(env, "Restroom")
	for x in [6.0, 8.0, 10.0]:
		site("portaloo", room, Vector3(x, 0, -22.2), 180)
	restroom_zone(4, -18, 12, -23, Vector3(8, 0, -20.6))


func build_exterior() -> void:
	var out := yard(12, -23, 1212)
	out.park("pickup", -4)
	out.park("pickup", 3, true)
	out.park("car_red", 5)
	out.put("site/digger", 15.6, -9.0, 170, "Vehicles")
	out.put("site/dump_truck", -15.4, -11.0, 0, "Vehicles")
	out.put("site/dirt_pile", 15.4, -14.6, 80)
	out.put("site/pipe_stack", -15.2, -17.4, 88)
	out.put("site/skip", 0, -25.6)
	out.put("site/crane_mast", 8.0, -25.8)
	for x in [-9.0, -7.0, 7.0, 9.0]:
		out.put("traffic_cone", x, 1.0)
	finish_yard(out)

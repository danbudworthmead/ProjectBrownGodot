extends "res://tools/levels/site_builder.gd"
## Builds res://scenes/worlds/levels/13_scaffold_yard_world.tscn, level 13.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_scaffold_yard_level.gd
##
## The way over: lifts up to scaffolding that crosses the dividing wall above the guards'
## heads. Nobody looks up, but you have to come down again.
## See docs/levels/13_scaffold_yard_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z). # is scaffolding, L a lift:
##
##   z = -21  +------------+---------+------------+
##            |  CABIN     | STACKS  |  WASHROOM  |
##            |  LOCKED (1)| (lad)   |  LOCKED (2)|
##            |  KEY 2     |         |            |
##   z = -16  +-KEY 1-door-+         +---- door --+
##            |   ## # # # L    L                 |
##            |   #   back yard (builder)         |
##   z = -10  +---#-------------#---------- door -+
##            |   #   front     #          (mate) |
##            |   L   yard      L                 |
##   z =  -3  +-------------- door ---------------+
##          x = -12   x = -4       x = 4        x = 12

const OUT := "res://scenes/worlds/levels/13_scaffold_yard_world.tscn"
const NEXT := "res://scenes/worlds/levels/14_crane_yard_world.tscn"

var cabin_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "ScaffoldYardWorld"
	next_level = NEXT
	song = &"building_site"


func build() -> void:
	var ground := ground_and_street(12, 21)
	room_floor(ground, "SlabFloor", -12, -3, 12, -10, slab())
	room_floor(ground, "DirtFloor", -12, -10, 12, -21, dirt())
	room_floor_above(ground, "CabinFloor", -12, -16, -4, -21, ply())
	room_floor_above(ground, "RestroomFloor", 4, -16, 12, -21, bathroom_material())

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -21, {-6: win, -8: blinds, 6: blinds, 8: blinds}, {-8: win, 0: win},
			{-5: blinds, -13: blinds}, {-5: blinds, -13: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	wall_x(walls, -10, -12, 12, {9: door_piece})
	wall_x(walls, -16, -12, -4, {-7: door_piece})
	wall_x(walls, -16, 4, 12, {7: door_piece})
	wall_z(walls, -4, -16, -21)
	wall_z(walls, 4, -16, -21)
	doorway_x(walls, 9, -10, "YardDoor")
	cabin_door = doorway_x(walls, -7, -16, "CabinDoor")
	cabin_door.locked = true
	restroom_door = door_x(walls, 7, -16, "RestroomDoor")
	restroom_door.locked = true

	# Up in the front yard, over the wall, and down again in the back. The key is on a spur
	# off the west one.
	lift("LiftWest", -9, -5)
	scaffold("West", [Vector2(-9, -7), Vector2(-9, -9), Vector2(-9, -11), Vector2(-9, -13), Vector2(-9, -15),
			Vector2(-7, -13), Vector2(-5, -13), Vector2(-3, -13)], [Vector2(-9, -6), Vector2(-2, -13)])
	lift("LiftMiddle", -1, -13, 2.2, 2.0)
	lift("LiftEast", 3, -5, 2.2, 3.0)
	scaffold("East", [Vector2(3, -7), Vector2(3, -9), Vector2(3, -11)], [Vector2(3, -6), Vector2(3, -12)])
	lift("LiftBack", 3, -13, 2.2, 1.0)
	key(level.get_node("Scaffolding"), "CabinKey", Vector3(-9, DECK_HEIGHT + 0.6, -15.2), cabin_door)

	build_yards()
	build_cabin()
	build_washroom()

	add_guard("Foreman", FOREMAN, 2.7, [
		Vector3(-6.4, 0, -4.4), Vector3(0.6, 0, -4.4), Vector3(0.6, 0, -8.6), Vector3(-6.4, 0, -8.6),
	])
	# Through the door between the yards and back.
	add_guard("Mate", BUILDER, 2.5, [
		Vector3(6.2, 0, -4.6), Vector3(10.6, 0, -4.6), Vector3(9.0, 0, -8.4), Vector3(9.0, 0, -12.4),
		Vector3(9.0, 0, -8.4), Vector3(6.2, 0, -8.4),
	])
	add_guard("Builder", BUILDER, 2.5, [
		Vector3(-6.6, 0, -11.3), Vector3(6.4, 0, -11.3), Vector3(6.4, 0, -14.9), Vector3(-6.6, 0, -14.9),
	])
	add_guard("Lad", BUILDER, 2.4, [Vector3(-2.6, 0, -17.6), Vector3(2.6, 0, -17.6), Vector3(2.6, 0, -15.0),
		Vector3(-2.6, 0, -15.0)])
	build_exterior()
	overview_camera(12, -21)


func build_yards() -> void:
	var front := group(env, "FrontYard")
	site("block_stack", front, Vector3(-3.0, 0, -6.4), 90)
	site("brick_stack", front, Vector3(-4.6, 0, -6.4), 90)
	site("cement_mixer", front, Vector3(-10.9, 0, -9.0), 30)
	site("block_stack", front, Vector3(7.8, 0, -6.5))
	site("tool_chest", front, Vector3(11.5, 0, -7.4), 90)
	site("work_lamp", front, Vector3(-11.2, 0, -3.8), -40)
	var back := group(env, "BackYard")
	site("pipe_stack", back, Vector3(-10.8, 0, -12.2), 90)
	site("sandbags", back, Vector3(-5.0, 0, -12.6))
	site("cable_drum", back, Vector3(11.0, 0, -15.0))
	site("block_stack", back, Vector3(11.2, 0, -11.2))
	site("block_stack", back, Vector3(-1.4, 0, -20.2))
	site("plank_stack", back, Vector3(2.0, 0, -20.4))


func build_cabin() -> void:
	var cabin := group(env, "Cabin")
	site("workbench", cabin, Vector3(-9.0, 0, -20.4), 180)
	place("res://scenes/props/office/filing_cabinet.tscn", cabin, Vector3(-5.2, 0, -20.55), 180)
	place("res://scenes/props/office/desk.tscn", cabin, Vector3(-11.4, 0, -18.4), 90)
	place("res://scenes/props/office/office_chair.tscn", cabin, Vector3(-10.7, 0, -18.4), 90)
	key(cabin, "RestroomKey", Vector3(-8.6, 0.95, -20.3), restroom_door, 1)


func build_washroom() -> void:
	var room := group(env, "Restroom")
	for x in [6.0, 8.0, 10.0]:
		site("portaloo", room, Vector3(x, 0, -20.2), 180)
	restroom_zone(4, -16, 12, -21, Vector3(8, 0, -18.6))


func build_exterior() -> void:
	var out := yard(12, -21, 1313)
	out.park("pickup", -3)
	out.park("car_mint", 4)
	out.park("pickup", 5)
	out.put("site/dump_truck", 15.4, -10.0, 180, "Vehicles")
	out.put("site/beam_stack", -15.2, -8.0, 90)
	out.put("site/beam_stack", -15.0, -13.0, 86)
	out.put("site/skip", 15.4, -16.6, 90)
	out.put("site/crane_mast", -6.0, -23.8)
	out.put("site/dirt_pile", 3.0, -23.6, 10)
	finish_yard(out)

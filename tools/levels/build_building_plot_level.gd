extends "res://tools/levels/site_builder.gd"
## Builds res://scenes/worlds/levels/11_building_plot_world.tscn, level 11.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_building_plot_level.gd
##
## The first building site. A trench of wet cement cuts it in half, and the only ways over are
## two platforms on cranes, one leaving as the other arrives.
## See docs/levels/11_building_plot_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -19  +-----------------------+-----------+
##            |  FOOTINGS   (builder) | WASHROOM  |
##            | KEY   stacks          ]  LOCKED   |
##            |                       +-----------+  z = -14
##   z = -13  |=======================================|
##            |   PLATFORM  ^     cement    v PLATFORM|
##   z =  -7  |=======================================|
##            |  FRONT YARD (foreman: end to end)     |
##   z =  -3  +--------------- door ------------------+
##          x = -10                  x = 4       x = 10

const OUT := "res://scenes/worlds/levels/11_building_plot_world.tscn"
const NEXT := "res://scenes/worlds/levels/12_roadworks_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "BuildingPlotWorld"
	next_level = NEXT
	song = &"building_site"
	pits = [Rect2(-9.9, -13, 19.8, 6)]


func build() -> void:
	var ground := ground_and_street(10, 19)
	room_floor(ground, "SlabFloor", -10, -3, 10, -10, slab())
	room_floor(ground, "DirtFloor", -10, -10, 10, -19, dirt())
	room_floor_above(ground, "RestroomFloor", 4, -14, 10, -19, bathroom_material())
	dig()

	var win := "wall_window"
	var blinds := "wall_window_blinds"
	shell(-10, 10, -19, {-6: win, -8: blinds, 6: blinds, 8: blinds}, {-6: win, -2: blinds},
			{-5: blinds}, {-5: blinds})

	var walls := group(env, "InnerWalls")
	wall_x(walls, -14, 4, 10)
	wall_z(walls, 4, -14, -19, {-17: "wall_door_inner"})
	restroom_door = door_z(walls, 4, -17, "RestroomDoor")
	restroom_door.locked = true

	build_front_yard()
	build_footings()
	build_washroom()

	# One leaves as the other arrives.
	var half_trip := 1.8 + 4.0 / 1.7
	platform("PlatformWest", Vector2(-6, -8), [Vector2(-6, -12)])
	platform("PlatformEast", Vector2(6, -8), [Vector2(6, -12)], 1.7, 1.8, half_trip)

	add_guard("Foreman", FOREMAN, 2.6, [Vector3(-8.4, 0, -4.5), Vector3(8.4, 0, -4.5)])
	add_guard("Builder", BUILDER, 2.3, [
		Vector3(-7.6, 0, -14.1), Vector3(2.4, 0, -14.1), Vector3(2.4, 0, -17.8), Vector3(-7.6, 0, -17.8),
	])
	build_exterior()
	overview_camera(10, -19)


func build_front_yard() -> void:
	var yard_props := group(env, "FrontYard")
	site("cement_mixer", yard_props, Vector3(-3.2, 0, -5.7))
	site("block_stack", yard_props, Vector3(3.0, 0, -5.7))
	site("block_stack", yard_props, Vector3(-9.0, 0, -6.2), 90)
	site("tool_chest", yard_props, Vector3(9.3, 0, -6.0), 90)
	site("sandbags", yard_props, Vector3(0, 0, -5.8))
	site("work_lamp", yard_props, Vector3(9.2, 0, -3.8), 40)


func build_footings() -> void:
	var room := group(env, "Footings")
	site("block_stack", room, Vector3(-5.2, 0, -16.0))
	site("brick_stack", room, Vector3(-3.7, 0, -16.0))
	site("block_stack", room, Vector3(-0.6, 0, -16.0), 90)
	site("pipe_stack", room, Vector3(-1.0, 0, -18.2))
	site("workbench", room, Vector3(-9.4, 0, -16.0), 90)
	site("work_lamp", room, Vector3(-9.3, 0, -18.4), -40)
	key(room, "RestroomKey", Vector3(-9.3, 0.95, -15.7), restroom_door)


func build_washroom() -> void:
	var room := group(env, "Restroom")
	site("portaloo", room, Vector3(6.2, 0, -18.2), 180)
	site("portaloo", room, Vector3(8.2, 0, -18.2), 180)
	restroom_zone(4, -14, 10, -19, Vector3(7, 0, -16.6))


func build_exterior() -> void:
	var out := yard(10, -19, 1111)
	out.park("pickup", -3)
	out.park("car_cream", 3)
	out.put("site/dump_truck", 13.3, -9.0, 0, "Vehicles")
	out.put("site/digger", -13.6, -10.0, 160, "Vehicles")
	out.put("site/dirt_pile", -13.4, -16.0, 20)
	out.put("site/skip", 13.4, -15.6, 92)
	out.put("site/crane_mast", 6.0, -21.6)
	out.put("site/beam_stack", -5.0, -21.0, 4)
	out.put("site/cable_drum", 0, -21.2)
	finish_yard(out)

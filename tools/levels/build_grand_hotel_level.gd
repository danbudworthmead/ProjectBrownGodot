extends "res://tools/levels/level_builder.gd"
## Builds res://scenes/worlds/levels/5_grand_hotel_world.tscn, level 5, the last.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_grand_hotel_level.gd
##
## A hotel ground floor with seven staff and three keys in a chain, each across the
## building from the door it opens. The reception key opens the manager's office; the
## office key opens the kitchen pantry; the pantry key opens the restroom. Every trip
## crosses the hallway, where a fast porter walks end to end. See
## docs/levels/5_grand_hotel_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -25  +---------+----------+----------------+--------+---------+
##            | PANTRY  |          |  RESTAURANT    | OFFICE |RESTROOM |
##            | KEY 3   | KITCHEN  ]  tables        | KEY 2  | (Goal)  |
##   z = -20  +-LOCKED2-+ (cook 1, ]  (waiter)      | (mgr)  |         |
##            |   [island] cook 2)                  |        |         |
##   z = -14  +----- gap -----------+----- open ----+LOCKED1-+-LOCKED3-+
##            |   HALLWAY (porter walks end to end)                     |
##   z = -10  +------------------------- open --------------------------+
##            |  LOBBY  [booth][booth] (bellhop)   [reception KEY 1]    |
##            |                                     (receptionist)      |
##   z =  -3  +------------------------- door --------------------------+
##           x = -14   x = -10    x = -4          x = 6   x = 10    x = 14

const OUT := "res://scenes/worlds/levels/5_grand_hotel_world.tscn"

var office_door: Node3D
var pantry_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "GrandHotelWorld"
	# The last level: the win screen replays it.
	next_level = ""


func build() -> void:
	var ground := ground_and_street(14, 25)
	var marble := checker_material(Color("#c7dcd0"), Color("#9babb2"), 1.0)
	room_floor(ground, "LobbyFloor", -14, -3, 14, -10, marble)
	room_floor(ground, "HallwayFloor", -14, -10, 14, -14, colour_material(CARPET_RED))
	# The kitchen is L-shaped, round the pantry in its back corner.
	room_floor(ground, "KitchenFloor", -14, -14, -4, -20, colour_material(KITCHEN_TILE))
	room_floor(ground, "KitchenFloorBack", -10, -20, -4, -25, colour_material(KITCHEN_TILE))
	room_floor(ground, "PantryFloor", -14, -20, -10, -25, colour_material(CONCRETE))
	room_floor(ground, "RestaurantFloor", -4, -14, 6, -25, colour_material(WOOD))
	room_floor(ground, "OfficeFloor", 6, -14, 10, -25, colour_material(CARPET_BLUE))
	room_floor(ground, "RestroomFloor", 10, -14, 14, -25, bathroom_material())

	var win := "wall_window"
	shell(-14, 14, -25, {-12: win, -8: win, -4: win, 4: win, 8: win, 12: win}, {-6: win, 0: win},
			{-5: win, -7: win}, {-5: win, -7: win, -17: win})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	# Lobby / hallway, open in the middle.
	wall_x(walls, -10, -14, 14, {-1: "", 1: ""})
	# Hallway / back rooms: the kitchen's gap, the restaurant's opening, two locked doors.
	wall_x(walls, -14, -14, 14, {-7: "", -1: "", 1: "", 7: door_piece, 11: door_piece})
	# Kitchen / restaurant (with a gap the second cook walks through), restaurant /
	# office, office / restroom.
	wall_z(walls, -4, -14, -25, {-19: ""})
	wall_z(walls, 6, -14, -25)
	wall_z(walls, 10, -14, -25)
	# The pantry in the kitchen's back corner.
	wall_x(walls, -20, -14, -10, {-11: door_piece})
	wall_z(walls, -10, -20, -25)
	nav_link(walls, "KitchenGapLink", Vector3(-7, 0, -14), true)
	nav_link(walls, "RestaurantGapLink", Vector3(-4, 0, -19), false)

	office_door = door_x(walls, 7, -14, "OfficeDoor")
	office_door.locked = true
	restroom_door = door_x(walls, 11, -14, "RestroomDoor")
	restroom_door.locked = true
	pantry_door = door_x(walls, -11, -20, "PantryDoor")
	pantry_door.locked = true

	build_lobby()
	build_hallway()
	build_kitchen()
	build_restaurant()
	build_office()
	build_restroom()
	build_guards()
	overview_camera(14, -25)


func build_lobby() -> void:
	var lobby := group(env, "Lobby")
	# Lounge on the west side, for the bellhop to circle.
	booth_set(lobby, Vector3(-10, 0, -6.8))
	booth_set(lobby, Vector3(-7.5, 0, -6.8))
	prop("jukebox", lobby, Vector3(-13.55, 0, -6.8), -90)
	# Reception on the east side. The office key sits on the far end of the desk.
	diner_counter_x(lobby, 5, -7.6, 6, false)
	prop("cash_register", lobby, Vector3(6.0, 0.97, -7.65))
	prop("coffee_machine", lobby, Vector3(8.0, 0.97, -7.75))
	prop("menu_board", lobby, Vector3(7.5, 1.15, -9.84), 180)
	key(lobby, "OfficeKey", Vector3(9.9, 0.97, -7.75), office_door)
	prop("coat_stand", lobby, Vector3(-1.6, 0, -3.6))
	prop("coat_stand", lobby, Vector3(1.6, 0, -3.6))
	prop("potted_plant", lobby, Vector3(-13.4, 0, -3.6))
	prop("potted_plant", lobby, Vector3(13.4, 0, -3.6))
	prop("potted_plant", lobby, Vector3(13.4, 0, -9.4))
	prop("trash_can", lobby, Vector3(3.0, 0, -9.5))
	var outside: Node = env.get_node("Outside")
	prop("neon_open_sign", outside, Vector3(-4.0, 1.1, -2.84), 180)


func build_hallway() -> void:
	var hallway := group(env, "Hallway")
	prop("potted_plant", hallway, Vector3(-13.4, 0, -13.4))
	prop("potted_plant", hallway, Vector3(13.4, 0, -13.4))
	prop("wet_floor_sign", hallway, Vector3(4.0, 0, -10.5))


func build_kitchen() -> void:
	var kitchen := group(env, "Kitchen")
	unit_row(kitchen, Vector3(-13.73, 0, -14.6), Vector3(0, 0, -1), 180,
			["counter_top_01", "counter_top_hobs_01", "counter_top_hobs_01", "counter_top_sink_01", "counter_top_01"])
	unit_row(kitchen, Vector3(-9.0, 0, -24.72), Vector3(1, 0, 0), 90,
			["counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01", "counter_top_sink_01", "counter_top_01"])
	island_x(kitchen, Vector3(-7.5, 0, -17.4), 3)
	prop("plate_stack", kitchen, Vector3(-8.0, 0.73, -17.4))
	prop("pie_stand", kitchen, Vector3(-7.0, 0.73, -17.35))
	prop("coffee_machine", kitchen, Vector3(-5.0, 0.73, -24.55), 180)
	prop("trash_can", kitchen, Vector3(-4.6, 0, -14.6))

	var pantry := group(env, "Pantry")
	unit_row(pantry, Vector3(-13.73, 0, -21.0), Vector3(0, 0, -1), 180,
			["counter_top_01", "counter_top_01", "counter_top_01", "counter_top_01"])
	fridge(pantry, "Fridge", Vector3(-10.7, 0, -24.45), 90)
	prop("plate_stack", pantry, Vector3(-13.7, 0.73, -21.5))
	key(pantry, "RestroomKey", Vector3(-13.7, 0.73, -24.0), restroom_door, 2)


func build_restaurant() -> void:
	var restaurant := group(env, "Restaurant")
	for x in [-0.5, 3.0]:
		for z in [-17.3, -22.0]:
			dining_table(restaurant, Vector3(x, 0, z), 0, 0)
	prop("potted_plant", restaurant, Vector3(-3.4, 0, -24.4))
	prop("potted_plant", restaurant, Vector3(5.4, 0, -24.4))


func build_office() -> void:
	var office := group(env, "Office")
	dining_table(office, Vector3(8.9, 0, -19.5), 0, 0)
	key(office, "PantryKey", Vector3(8.9, 0.78, -19.5), pantry_door, 1)
	prop("coat_stand", office, Vector3(9.4, 0, -14.6))
	prop("potted_plant", office, Vector3(9.4, 0, -24.4))
	prop("trash_can", office, Vector3(9.5, 0, -16.5))


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	prop("toilet", restroom, Vector3(12, 0, -24.5), 180)
	prop("restroom_sink", restroom, Vector3(13.63, 0, -17.0), 90)
	prop("restroom_sink", restroom, Vector3(13.63, 0, -18.2), 90)
	restroom_zone(10, -14, 14, -25, Vector3(12, 0, -23.0))


func build_guards() -> void:
	# Receptionist: paces behind the desk. Take the key from the customer side while
	# he's at the west end.
	add_guard("Receptionist", WAITER, 2.5, [
		Vector3(10.9, 0, -9.0),
		Vector3(4.6, 0, -9.0),
	])
	# Bellhop: round the lounge, fast.
	add_guard("Bellhop", WAITER, 3.2, [
		Vector3(-12.5, 0, -4.6),
		Vector3(-4.8, 0, -4.6),
		Vector3(-4.8, 0, -9.1),
		Vector3(-12.5, 0, -9.1),
	])
	# Porter: the hallway end to end, fastest of all. Every trip crosses his path.
	add_guard("Porter", WAITER, 3.5, [
		Vector3(-12.8, 0, -12.0),
		Vector3(12.8, 0, -12.0),
	])
	# Restaurant waiter: round the tables, along the front where the restaurant opens
	# onto the hallway.
	add_guard("RestaurantWaiter", WAITER, 3.0, [
		Vector3(-2.6, 0, -19.65),
		Vector3(4.8, 0, -19.65),
		Vector3(4.8, 0, -15.0),
		Vector3(-2.6, 0, -15.0),
	])
	# Cook 1: round the island, past the pantry door.
	add_guard("Cook1", COOK, 3.2, [
		Vector3(-12.5, 0, -15.4),
		Vector3(-5.0, 0, -15.4),
		Vector3(-5.0, 0, -19.4),
		Vector3(-12.5, 0, -19.4),
	])
	# Cook 2: the back of the kitchen and out into the restaurant.
	add_guard("Cook2", COOK, 3.2, [
		Vector3(-9.0, 0, -22.6),
		Vector3(-5.3, 0, -22.6),
		Vector3(-2.6, 0, -19.6),
		Vector3(-5.3, 0, -22.6),
	])
	# Manager: paces the length of his office, past the desk with the pantry key.
	add_guard("Manager", WAITER, 2.5, [
		Vector3(7.2, 0, -15.4),
		Vector3(7.2, 0, -23.8),
	])

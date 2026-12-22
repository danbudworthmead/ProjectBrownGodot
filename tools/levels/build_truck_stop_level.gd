extends "res://tools/levels/level_builder.gd"
## Builds res://scenes/worlds/levels/2_truck_stop_world.tscn, level 2.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_truck_stop_level.gd
##
## A wider diner on a truck route. Three staff: two waiters split the dining room, and the
## cook works the kitchen and the manager's office, where the restroom key hangs. See
## docs/levels/2_truck_stop_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -17  +------------------+-------------+------------+
##            |  KITCHEN         |  OFFICE     |  RESTROOM  |
##            |  island, units   ]  desk  KEY  |  (Goal,    |
##            |  (cook)          ]  (cook)     |  safe)     |
##   z = -10  +-- gap -- window --+-- door -----+-- LOCKED --+
##            |  waiter B paces here     [counter + stools]  |
##            |  booth  booth    (waiter A: aisle)  booth  booth
##   z =  -3  +----------------------- door -----------------+
##           x = -10      x = -2     x = 0      x = 4       x = 10

const OUT := "res://scenes/worlds/levels/2_truck_stop_world.tscn"
const NEXT := "res://scenes/worlds/levels/3_night_shift_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "TruckStopWorld"
	next_level = NEXT


func build() -> void:
	var ground := ground_and_street(10, 17)
	room_floor(ground, "DiningFloor", -10, -3, 10, -10, checker_material())
	room_floor(ground, "KitchenFloor", -10, -10, -2, -17, colour_material(KITCHEN_TILE))
	room_floor(ground, "OfficeFloor", -2, -10, 4, -17, colour_material(CARPET_BLUE))
	room_floor(ground, "RestroomFloor", 4, -10, 10, -17, bathroom_material())

	var win := "wall_window"
	shell(-10, 10, -17, {-8: win, -4: win, 4: win, 8: win}, {-6: win},
			{-5: win, -7: win}, {-5: win, -7: win, -13: win})

	var walls := group(env, "InnerWalls")
	# Dining room / back rooms. The kitchen has an open gap and a pass-through window.
	wall_x(walls, -10, -10, 10, {-5: "", -3: "wall_straight_inner_window",
			1: "wall_door_inner", 7: "wall_door_inner"})
	# Kitchen / office, with a gap the cook walks through.
	wall_z(walls, -2, -10, -17, {-13: ""})
	# Office / restroom.
	wall_z(walls, 4, -10, -17)
	door_x(walls, 1, -10, "OfficeDoor")
	restroom_door = door_x(walls, 7, -10, "RestroomDoor")
	restroom_door.locked = true
	nav_link(walls, "KitchenGapLink", Vector3(-5, 0, -10), true)
	nav_link(walls, "OfficeGapLink", Vector3(-2, 0, -13), false)

	build_dining_room()
	build_kitchen()
	build_office()
	build_restroom()
	build_guards()
	overview_camera(10, -17)


func build_dining_room() -> void:
	var dining := group(env, "DiningRoom")
	for x in [-8.0, -5.0, 5.0, 8.0]:
		booth_set(dining, Vector3(x, 0, -4.15))
	# Counter east of the office door; the staff side behind it hides the way to the door.
	diner_counter_x(dining, 2, -8, 5)
	var top := 0.97
	prop("coffee_machine", dining, Vector3(2, top, -8.15))
	prop("pie_stand", dining, Vector3(3.5, top, -7.95), 180)
	prop("plate_stack", dining, Vector3(4.6, top, -8.1))
	prop("cash_register", dining, Vector3(5.9, top, -8.05))
	prop("menu_board", dining, Vector3(3.0, 1.15, -9.84), 180)
	prop("jukebox", dining, Vector3(-9.55, 0, -6.6), -90)
	prop("potted_plant", dining, Vector3(-9.4, 0, -9.4))
	prop("coat_stand", dining, Vector3(-1.6, 0, -3.6))
	prop("potted_plant", dining, Vector3(1.6, 0, -3.6))
	prop("trash_can", dining, Vector3(9.5, 0, -3.5))
	prop("wet_floor_sign", dining, Vector3(9.45, 0, -6.2), 90)
	var outside: Node = env.get_node("Outside")
	prop("neon_open_sign", outside, Vector3(4.0, 1.1, -2.84), 180)


func build_kitchen() -> void:
	var kitchen := group(env, "Kitchen")
	unit_row(kitchen, Vector3(-9.73, 0, -10.6), Vector3(0, 0, -1), 180,
			["counter_top_01", "counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01", "counter_top_sink_01"])
	fridge(kitchen, "Fridge", Vector3(-9.71, 0, -16.45), 180)
	unit_row(kitchen, Vector3(-7.5, 0, -16.72), Vector3(1, 0, 0), 90,
			["counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01", "counter_top_sink_01"])
	island_x(kitchen, Vector3(-6, 0, -13.5), 2)
	prop("plate_stack", kitchen, Vector3(-6.4, 0.73, -13.5))
	prop("coffee_machine", kitchen, Vector3(-4.5, 0.73, -16.55), 180)
	prop("trash_can", kitchen, Vector3(-2.6, 0, -16.4))


func build_office() -> void:
	var office := group(env, "Office")
	# The manager's desk, long side north-south. The narrow gap east of it, along the
	# filing cabinets, is the player's way to the key.
	dining_table(office, Vector3(1.5, 0, -13.2), 0, 0)
	place(FURN % "chair_01", office, Vector3(0.65, 0, -13.2), -90)
	unit_row(office, Vector3(3.73, 0, -12.5), Vector3(0, 0, -1), 0,
			["counter_top_01", "counter_top_01", "counter_top_01", "counter_top_01"])
	key(office, "RestroomKey", Vector3(3.7, 0.73, -15.5), restroom_door)
	prop("coffee_machine", office, Vector3(3.7, 0.73, -12.5), -90)
	prop("coat_stand", office, Vector3(-1.5, 0, -10.6))
	prop("potted_plant", office, Vector3(-1.4, 0, -16.4))
	prop("trash_can", office, Vector3(0.5, 0, -16.5))


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	prop("toilet", restroom, Vector3(7, 0, -16.5), 180)
	prop("restroom_sink", restroom, Vector3(9.63, 0, -12.5), 90)
	prop("restroom_sink", restroom, Vector3(9.63, 0, -13.7), 90)
	restroom_zone(4, -10, 10, -17, Vector3(7, 0, -15.2))


func build_guards() -> void:
	# Waiter A: the aisle between the booths and the stools, then a look up the east side
	# to the restroom door. Go for the restroom while he walks west.
	add_guard("WaiterA", WAITER, 2.5, [
		Vector3(-7.5, 0, -6.05),
		Vector3(8.6, 0, -6.05),
		Vector3(8.6, 0, -8.9),
		Vector3(8.6, 0, -6.05),
	])
	# Waiter B: paces the back of the dining room west of the counter, past the kitchen
	# and up to the office door. His back is to the office door on the walk west.
	add_guard("WaiterB", WAITER, 2.5, [
		Vector3(0.4, 0, -8.7),
		Vector3(-8.6, 0, -8.7),
	])
	# Cook: round the kitchen island, through the gap into the office, down the west side
	# of the desk and along the back to the key corner, then back to the kitchen.
	add_guard("Cook", COOK, 3.0, [
		Vector3(-8.2, 0, -11.6),
		Vector3(-3.5, 0, -11.6),
		Vector3(-0.8, 0, -12.2),
		Vector3(-0.8, 0, -16.0),
		Vector3(2.6, 0, -16.0),
		Vector3(-0.8, 0, -16.0),
		Vector3(-3.5, 0, -15.3),
		Vector3(-8.2, 0, -15.3),
	])

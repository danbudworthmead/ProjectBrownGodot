extends "res://tools/levels/level_builder.gd"
## Builds res://scenes/worlds/levels/3_night_shift_world.tscn, level 3.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_night_shift_level.gd
##
## A diner with a back-of-house corridor and two keys. The manager walks the corridor end
## to end, and every back room opens off it. The staff room holds the storeroom key, and
## the storeroom holds the restroom key. See docs/levels/3_night_shift_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -19  +----------------+--------+---------------+
##            |  STAFF ROOM    |   C    |  RESTROOM     |
##            |  KEY 1 (cook2) ]   O    [  LOCKED (2)   |
##   z = -14  +-- gap ---------+   R    +---------------+
##            |  KITCHEN       |   R    |  STOREROOM    |
##            |  island (cook) ]   I    [  LOCKED (1)   |
##            |                |   D.   |  KEY 2        |
##   z =  -8  +-- window - door+ (mgr)  +---------------+
##            |   booth  booth   (waiter: aisle)  booth  booth
##   z =  -3  +--------------------- door ----------------+
##           x = -10          x = -2   x = 2           x = 10

const OUT := "res://scenes/worlds/levels/3_night_shift_world.tscn"
const NEXT := "res://scenes/worlds/levels/4_banquet_hall_world.tscn"

var storeroom_door: Node3D
var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "NightShiftWorld"
	next_level = NEXT
	song = &"night_shift"


func build() -> void:
	var ground := ground_and_street(10, 19)
	room_floor(ground, "DiningFloor", -10, -3, 10, -8, checker_material())
	room_floor(ground, "CorridorFloor", -2, -8, 2, -19, colour_material(LINO))
	room_floor(ground, "KitchenFloor", -10, -8, -2, -14, colour_material(KITCHEN_TILE))
	room_floor(ground, "StaffRoomFloor", -10, -14, -2, -19, colour_material(WOOD))
	room_floor(ground, "StoreroomFloor", 2, -8, 10, -14, colour_material(CONCRETE))
	room_floor(ground, "RestroomFloor", 2, -14, 10, -19, bathroom_material())

	# The player can look in through "wall_window". The others are covered.
	var win := "wall_window"
	var curtains := "wall_window_curtains"
	var blinds := "wall_window_blinds"
	shell(-10, 10, -19, {-8: curtains, -4: win, 4: curtains, 8: curtains}, {-6: win, 0: win},
			{-5: curtains}, {-5: curtains, -11: blinds})

	var walls := group(env, "InnerWalls")
	var door_piece := "wall_door_inner"
	# Dining room / kitchen and storeroom. The corridor's mouth (x -2..2) is open.
	wall_x(walls, -8, -10, -2, {-7: "wall_straight_inner_window", -3: door_piece})
	wall_x(walls, -8, 2, 10)
	# The corridor's walls, with two doors on each side. The far doors stop 3 m short of
	# the corridor's end, so the manager walks on past them with his back to you.
	wall_z(walls, -2, -8, -19, {-11: door_piece, -15: door_piece})
	wall_z(walls, 2, -8, -19, {-11: door_piece, -15: door_piece})
	# Kitchen / staff room (with a gap the second cook walks through), storeroom / restroom.
	wall_x(walls, -14, -10, -2, {-7: ""})
	wall_x(walls, -14, 2, 10)
	nav_link(walls, "StaffGapLink", Vector3(-7, 0, -14), true)

	door_x(walls, -3, -8, "KitchenDoor")
	door_z(walls, -2, -11, "KitchenSideDoor")
	door_z(walls, -2, -15, "StaffRoomDoor")
	storeroom_door = door_z(walls, 2, -11, "StoreroomDoor")
	storeroom_door.locked = true
	restroom_door = door_z(walls, 2, -15, "RestroomDoor")
	restroom_door.locked = true

	build_dining_room()
	build_kitchen()
	build_staff_room()
	build_storeroom()
	build_restroom()
	build_guards()
	build_customers()
	build_exterior()
	overview_camera(10, -19)


func build_dining_room() -> void:
	var dining := group(env, "DiningRoom")
	for x in [-8.0, -5.0, 5.0, 8.0]:
		booth_set(dining, Vector3(x, 0, -4.15))
	prop("jukebox", dining, Vector3(-9.55, 0, -6.6), -90)
	prop("potted_plant", dining, Vector3(9.4, 0, -7.4))
	prop("coat_stand", dining, Vector3(-1.6, 0, -3.6))
	prop("potted_plant", dining, Vector3(1.6, 0, -3.6))
	prop("menu_board", dining, Vector3(6.0, 1.15, -7.84), 180)
	prop("wet_floor_sign", dining, Vector3(2.6, 0, -7.4))
	var outside: Node = env.get_node("Outside")
	prop("neon_open_sign", outside, Vector3(4.0, 1.1, -2.84), 180)

	var corridor := group(env, "Corridor")
	prop("trash_can", corridor, Vector3(-1.6, 0, -18.5))
	prop("potted_plant", corridor, Vector3(1.4, 0, -14.0))


func build_kitchen() -> void:
	var kitchen := group(env, "Kitchen")
	unit_row(kitchen, Vector3(-9.73, 0, -8.6), Vector3(0, 0, -1), 180,
			["counter_top_sink_01", "counter_top_01", "counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01"])
	island_x(kitchen, Vector3(-5.5, 0, -11), 2)
	prop("plate_stack", kitchen, Vector3(-5.9, 0.73, -11))
	prop("coffee_machine", kitchen, Vector3(-5.0, 0.73, -10.85), 180)
	prop("trash_can", kitchen, Vector3(-2.6, 0, -13.5))


func build_staff_room() -> void:
	var staff := group(env, "StaffRoom")
	# A booth against the west wall to sit in, leaving the floor clear for the cook.
	booth_set(staff, Vector3(-8.85, 0, -16.6), 90)
	fridge(staff, "Fridge", Vector3(-9.71, 0, -18.45), 180)
	unit_row(staff, Vector3(-8.5, 0, -18.72), Vector3(1, 0, 0), 90, ["counter_top_01", "counter_top_sink_01"])
	unit_row(staff, Vector3(-3.5, 0, -18.72), Vector3(1, 0, 0), 90, ["counter_top_01", "counter_top_01"])
	prop("coffee_machine", staff, Vector3(-8.5, 0.73, -18.55), 180)
	prop("coat_stand", staff, Vector3(-9.4, 0, -14.6))
	key(staff, "StoreroomKey", Vector3(-3.0, 0.73, -18.6), storeroom_door)


func build_storeroom() -> void:
	var store := group(env, "Storeroom")
	# Shelving: an island down the middle and a row along the east wall.
	island_z(store, Vector3(6, 0, -11), 3)
	unit_row(store, Vector3(9.73, 0, -9.0), Vector3(0, 0, -1), 0,
			["counter_top_01", "counter_top_01", "counter_top_01", "counter_top_01", "counter_top_01"])
	prop("plate_stack", store, Vector3(6.1, 0.73, -10.0))
	prop("plate_stack", store, Vector3(5.9, 0.73, -12.0), 90)
	prop("trash_can", store, Vector3(2.6, 0, -13.4))
	key(store, "RestroomKey", Vector3(9.7, 0.73, -11.5), restroom_door, 1)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	prop("toilet", restroom, Vector3(8, 0, -18.5), 180)
	prop("toilet", restroom, Vector3(6, 0, -18.5), 180)
	prop("restroom_sink", restroom, Vector3(9.63, 0, -15.0), 90)
	prop("restroom_sink", restroom, Vector3(9.63, 0, -16.2), 90)
	restroom_zone(2, -14, 10, -19, Vector3(7, 0, -17.2))


func build_guards() -> void:
	# Waiter: the dining room aisle, end to end, past the corridor's mouth.
	add_guard("Waiter", WAITER, 2.6, [
		Vector3(-8.6, 0, -6.5),
		Vector3(8.6, 0, -6.5),
	])
	# Manager: walks the corridor end to end and out into the dining room, 4 s each way. Cross
	# it behind him, whichever way he's going: he turns at least 3 m past the doors.
	add_guard("Manager", WAITER, 3.0, [
		Vector3(0, 0, -18.0),
		Vector3(0, 0, -6.6),
	])
	# Cook: round the kitchen island.
	add_guard("Cook", COOK, 3.0, [
		Vector3(-8.5, 0, -9.4),
		Vector3(-3.2, 0, -9.4),
		Vector3(-3.2, 0, -12.8),
		Vector3(-8.5, 0, -12.8),
	])
	# Second cook: on a break. Walks over to the key shelf, back, and right through the kitchen,
	# which leaves the staff room empty for long enough to take the key and get out.
	add_guard("BreakCook", COOK, 2.8, [
		Vector3(-6.6, 0, -16.8),
		Vector3(-7.0, 0, -12.8),
		Vector3(-7.0, 0, -9.6),
		Vector3(-7.0, 0, -12.8),
		Vector3(-6.6, 0, -16.8),
		Vector3(-3.4, 0, -16.8),
	])


## Only a few people are still up: one to a booth. They're scenery and don't change how the
## level plays.
func build_customers() -> void:
	var seats := Seater.new(self)
	seats.booth(Vector3(-8.0, 0, -4.15), 0, Seater.NORTH, Seater.MIDDLE, Look.NIGHTHAWK, Dish.PANCAKES,
			Drink.COFFEE, Meal.EATING)
	seats.booth(Vector3(-5.0, 0, -4.15), 0, Seater.SOUTH, Seater.WEST, Look.SALESMAN, Dish.PIE, Drink.COFFEE,
			Meal.READING)
	seats.booth(Vector3(5.0, 0, -4.15), 0, Seater.NORTH, Seater.MIDDLE, Look.TRUCKER, Dish.BURGER, Drink.COFFEE,
			Meal.CALLING)


## The back streets: a taxi rank, vending machines, and alleys full of bins.
func build_exterior() -> void:
	var out := Dresser.new(self, 10, -19, 303)
	out.ground()
	out.perimeter("fence_chain", "fence_wood", "fence_wood")
	out.on_front("facade_24h", 6, 1.2)
	out.put("phone_box", -6.0, -2.35, 180)
	out.put("newspaper_box", -7.1, -2.5, 180)
	out.put("newspaper_box", -9.3, -2.5, 180)
	out.put("bench", 6.4, -2.45, 180)
	out.put("vending_machine", 9.4, -2.5, 180)
	out.put("bus_stop", 7.8, -0.35, 180)
	out.put("fire_hydrant", -4.6, -0.3, 180)
	out.put("bin_bags", 10.8, -2.3, 180)
	out.put("bike_rack", -11.0, -1.6, 0)
	out.put("pylon_24h", 11.0, 1.4, 180)
	# The lot: a taxi rank by the door.
	out.park("taxi", -1)
	out.park("taxi", 1)
	out.park("taxi", 2, true)
	out.park("car_blue", -3)
	out.park("car_red", 4)
	out.put("motorbike", -10.4, 4.0, -10, "Vehicles")
	out.wheel_stops([-3, -2, -1, 0, 1, 2, 3, 4])
	out.oil_stains([-2, 0, 3])
	for x in [-5.0, 5.0]:
		out.put("street_lamp", x, 11.4, 0)
	for side in [-1, 1]:
		out.put("street_lamp", side * 13.4, 1.6, 90 * side)
	# West alley: bins.
	out.paving("WestAlley", -15.6, -4.0, -11.3, -21.0, Dresser.YARD)
	out.put("dumpster", -14.8, -6.0, -90)
	out.put("bin_bags", -14.8, -7.9, 40)
	out.put("dumpster", -14.8, -10.0, -90)
	out.put("crate_stack", -14.6, -13.0, 80)
	out.put("bin_bags", -11.9, -16.0, 10)
	out.put("street_lamp", -15.2, -15.6, -90)
	# East side: the delivery bay outside the storeroom.
	out.paving("DeliveryBay", 11.3, -4.0, 15.6, -16.5, Dresser.YARD)
	out.put("box_truck", 13.8, -9.4, 180, "Vehicles")
	out.put("pallet_stack", 12.2, -13.6, 4)
	out.put("crate_stack", 14.4, -14.4, -6)
	out.put("traffic_cone", 12.2, -5.0)
	out.put("traffic_cone", 14.9, -4.8)
	# The back yard.
	out.put("ac_unit", 4.0, -19.15, 0)
	out.put("ac_unit", 5.3, -19.15, 0)
	out.put("gas_tank", 4.4, -21.0, 0)
	out.put("oil_drums", 7.4, -21.2, 0)
	out.put("bench", 0, -20.8, 0)
	out.put("dumpster", -9.0, -21.2, 0)
	out.put("tree_round", -4.0, -25.0)
	out.put("tree_round", 6.0, -25.4)
	out.put("tree_round", 13.4, -23.0)
	out.outer_trees(["tree_round", "tree_round", "tree_pine", "bush"])
	out.scatter(45, ["grass_tuft", "grass_tuft", "grass_tuft", "rock", "flowers_white", "bush"])

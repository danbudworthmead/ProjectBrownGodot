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
	song = &"truck_stop"


func build() -> void:
	var ground := ground_and_street(10, 17)
	room_floor(ground, "DiningFloor", -10, -3, 10, -10, checker_material())
	room_floor(ground, "KitchenFloor", -10, -10, -2, -17, colour_material(KITCHEN_TILE))
	room_floor(ground, "OfficeFloor", -2, -10, 4, -17, colour_material(CARPET_BLUE))
	room_floor(ground, "RestroomFloor", 4, -10, 10, -17, bathroom_material())

	# The player can look in through "wall_window". The others are covered.
	var win := "wall_window"
	var curtains := "wall_window_curtains"
	var blinds := "wall_window_blinds"
	shell(-10, 10, -17, {-8: curtains, -4: curtains, 4: win, 8: curtains}, {-6: blinds, 0: win},
			{-5: curtains, -7: curtains}, {-5: curtains, -7: curtains, -13: win})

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
	build_customers()
	build_exterior()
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
	prop("neon_open_sign", outside, Vector3(-4.0, 1.1, -2.84), 180)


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
	place(FURN % "chair_01", office, Vector3(0.65, 0, -13.2))  # its front is +X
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


## Truckers on their break, and a few people passing through. They're scenery and don't
## change how the level plays.
func build_customers() -> void:
	var seats := Seater.new(self)
	var booth := Vector3(-8.0, 0, -4.15)
	seats.booth(booth, 0, Seater.NORTH, Seater.WEST, Look.TRUCKER, Dish.STEAK, Drink.COFFEE, Meal.EATING)
	seats.booth(booth, 0, Seater.SOUTH, Seater.WEST, Look.SALESMAN, Dish.PIE, Drink.COFFEE, Meal.EATING)
	seats.booth(Vector3(-5.0, 0, -4.15), 0, Seater.NORTH, Seater.MIDDLE, Look.NIGHTHAWK, Dish.PANCAKES,
			Drink.SODA, Meal.CALLING)
	booth = Vector3(5.0, 0, -4.15)
	seats.booth(booth, 0, Seater.NORTH, Seater.WEST, Look.GRANNY, Dish.SUNDAE, Drink.COFFEE, Meal.READING)
	seats.booth(booth, 0, Seater.NORTH, Seater.EAST, Look.KID, Dish.BURGER, Drink.MILKSHAKE, Meal.EATING)
	seats.booth(booth, 0, Seater.SOUTH, Seater.WEST, Look.GENT, Dish.STEAK, Drink.COFFEE, Meal.FULL)
	seats.stool(Vector3(3.0, 0, -7.15), Look.TRUCKER, Dish.BURGER, Drink.SODA, Meal.CALLING)
	seats.stool(Vector3(5.0, 0, -7.15), Look.TEEN, Dish.PANCAKES, Drink.MILKSHAKE, Meal.EATING)


## A working truck stop: lorries, a row of fuel pumps, and spares piled down the sides.
func build_exterior() -> void:
	var out := Dresser.new(self, 10, -17, 202)
	out.ground()
	out.perimeter("fence_chain", "fence_chain", "fence_wood")
	out.on_front("facade_truck", -6, 1.2)
	out.on_front("facade_stop", -2, 1.2)
	out.put("bench", -6, -2.45, 180)
	out.put("newspaper_box", -7.6, -2.5, 180)
	out.put("vending_machine", 6.2, -2.5, 180)
	out.put("phone_box", 9.4, -2.35, 180)
	# Fuel pumps on their island, with the price sign beside them.
	out.paving("PumpIsland", -8.4, 0.9, -3.6, 2.1)
	for x in [-7.2, -6.0, -4.8]:
		out.put("fuel_pump", x, 1.5, 180)
	out.put("traffic_cone", -3.9, 1.5)
	out.put("traffic_cone", -8.1, 1.5)
	out.put("pylon_gas", -10.4, 1.5, 180)
	# The lot: lorries on both sides, smaller things between.
	out.put("semi_truck", 7.6, 7.5, 0, "Vehicles")
	out.put("box_truck", 10.4, 5.6, 0, "Vehicles")
	out.put("semi_truck", -13.6, 5.6, 180, "Vehicles")
	out.park("pickup", -2)
	out.park("car_cream", -1, true)
	out.put("motorbike", 2.0, 4.1, 12, "Vehicles")
	out.put("motorbike", 3.1, 4.2, 8, "Vehicles")
	out.oil_stains([-3, 0, 2])
	out.put("traffic_cone", 5.7, 2.6)
	out.put("traffic_cone", 9.0, 1.8)
	out.put("street_lamp", 0, 11.4, 0)
	for side in [-1, 1]:
		out.put("street_lamp", side * 12.2, 0.4, 90 * side)
	# The sides: tyres, drums and pallets on hard standing.
	out.paving("EastYard", 11.6, -4.0, 15.5, -14.0, Dresser.YARD)
	out.put("tyre_stack", 12.6, -5.2, 0)
	out.put("tyre_stack", 14.4, -5.0, 40)
	out.put("oil_drums", 12.8, -8.2, 90)
	out.put("pallet_stack", 13.0, -11.2, 5)
	out.put("crate_stack", 14.6, -13.0, 90)
	out.put("tree_pine", -13.8, -5.6)
	out.put("tree_pine", -13.2, -14.6)
	out.put("picnic_table", -13.4, -10.0, 90)
	# Behind the kitchen.
	out.put("dumpster", -7.4, -19.0, 0)
	out.put("bin_bags", -5.6, -18.9, 0)
	out.put("crate_stack", -9.6, -19.0, -8)
	out.put("gas_tank", -2.0, -19.4, 0)
	out.put("gas_tank", 0.2, -19.4, 0)
	out.put("ac_unit", 2.4, -17.15, 0)
	out.put("oil_drums", 6.0, -19.6, 30)
	out.put("tree_pine", 10.8, -21.0)
	out.outer_trees(["tree_pine", "tree_pine", "tree_pine", "rock", "bush"])
	out.scatter(60, ["grass_tuft", "grass_tuft", "grass_tuft", "rock", "rock", "flowers_white", "bush"])

extends "res://tools/levels/level_builder.gd"
## Builds res://scenes/worlds/levels/4_banquet_hall_world.tscn, level 4.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_banquet_hall_level.gd
##
## A function room in full swing. A wide hall of banquet tables with three waiters on
## crossing rounds, a long kitchen behind it with two cooks, and the restroom key at the
## far end of the kitchen. Little tall cover: the narrow lanes between the table rows
## are where the player hides. See docs/levels/4_banquet_hall_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -21  +--------------------------------------------+-------------+
##            |  KITCHEN  cook line              KEY units |  RESTROOM   |
##            |  [island] (cook 1)     [island] (cook 2)   |  (Goal)     |
##   z = -14  +-- gap ---- gap ------------------------+---+-- LOCKED ---+
##            |   (waiter 3 runs between the two gaps)                    |
##            |   [T]  [T]          (waiter 2)          [T]  [T]   bar    |
##            |   [T]  [T]        centrepiece           [T]  [T]          |
##            |   (waiter 1 walks the whole hall, clockwise)               |
##   z =  -3  +----------------------------- door -------------------------+
##           x = -12                       x = 0                   x = 6   x = 12

const OUT := "res://scenes/worlds/levels/4_banquet_hall_world.tscn"
const NEXT := "res://scenes/worlds/levels/5_grand_hotel_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "BanquetHallWorld"
	next_level = NEXT
	song = &"banquet_hall"


func build() -> void:
	var ground := ground_and_street(12, 21)
	room_floor(ground, "HallFloor", -12, -3, 12, -14, colour_material(CARPET_RED))
	floor_plane(ground, "DanceFloor", Vector3(0, 0.02, -8), Vector2(5, 5), checker_material())
	room_floor(ground, "KitchenFloor", -12, -14, 6, -21, colour_material(KITCHEN_TILE))
	room_floor(ground, "RestroomFloor", 6, -14, 12, -21, bathroom_material())

	# The player can look in through "wall_window". The others are covered.
	var win := "wall_window"
	var curtains := "wall_window_curtains"
	var blinds := "wall_window_blinds"
	shell(-12, 12, -21, {-8: curtains, -4: win, 4: curtains, 8: curtains}, {-8: blinds, -2: win},
			{-5: curtains, -9: curtains}, {-5: curtains, -9: curtains, -17: blinds})

	var walls := group(env, "InnerWalls")
	# Hall / kitchen and restroom. The kitchen has two open service gaps.
	wall_x(walls, -14, -12, 12, {-9: "", -3: "", 1: "wall_straight_inner_window", 9: "wall_door_inner"})
	wall_z(walls, 6, -14, -21)
	nav_link(walls, "WestGapLink", Vector3(-9, 0, -14), true)
	nav_link(walls, "EastGapLink", Vector3(-3, 0, -14), true)
	restroom_door = door_x(walls, 9, -14, "RestroomDoor")
	restroom_door.locked = true

	build_hall()
	build_kitchen()
	build_restroom()
	build_guards()
	build_customers()
	build_exterior()
	overview_camera(12, -21)


func build_hall() -> void:
	var hall := group(env, "Hall")
	# Banquet tables in two blocks of four. The 1.2 m lanes between the rows are too
	# narrow for the waiters, so that's where to hide.
	for x in [-8.0, -4.0, 4.0, 8.0]:
		for z in [-6.5, -10.5]:
			dining_table(hall, Vector3(x, 0, z), 0, 0)
	# A centrepiece on the dance floor for the second waiter to circle.
	prop("booth_table", hall, Vector3(0, 0, -8))
	prop("pie_stand", hall, Vector3(-0.3, 0.91, -8))
	prop("plate_stack", hall, Vector3(0.35, 0.91, -8.05))
	# A bar along the east wall, near the restroom door.
	for i in 4:
		prop("diner_counter", hall, Vector3(11.0, 0, -6.0 - i), 90)
	prop("coffee_machine", hall, Vector3(11.15, 0.97, -6.0), -90)
	prop("milkshake_mixer", hall, Vector3(11.1, 0.97, -7.5), -90)
	prop("jukebox", hall, Vector3(-11.55, 0, -12.5), -90)
	prop("coat_stand", hall, Vector3(-1.6, 0, -3.6))
	prop("coat_stand", hall, Vector3(1.6, 0, -3.6))
	prop("potted_plant", hall, Vector3(-11.4, 0, -3.6))
	prop("potted_plant", hall, Vector3(11.4, 0, -3.6))
	prop("potted_plant", hall, Vector3(11.4, 0, -13.4))
	prop("menu_board", hall, Vector3(1.0, 1.15, -13.84), 180)


func build_kitchen() -> void:
	var kitchen := group(env, "Kitchen")
	fridge(kitchen, "Fridge", Vector3(-11.71, 0, -20.45), 180)
	unit_row(kitchen, Vector3(-11.73, 0, -15.0), Vector3(0, 0, -1), 180,
			["counter_top_01", "counter_top_sink_01", "counter_top_01", "counter_top_01"])
	unit_row(kitchen, Vector3(-10.5, 0, -20.72), Vector3(1, 0, 0), 90,
			["counter_top_hobs_01", "counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01",
			"counter_top_sink_01", "counter_top_01"])
	unit_row(kitchen, Vector3(0.5, 0, -20.72), Vector3(1, 0, 0), 90,
			["counter_top_01", "counter_top_hobs_01", "counter_top_hobs_01", "counter_top_01"])
	# Key shelf along the restroom wall, at the kitchen's far east end.
	unit_row(kitchen, Vector3(5.73, 0, -17.5), Vector3(0, 0, -1), 0,
			["counter_top_01", "counter_top_01", "counter_top_01"])
	island_x(kitchen, Vector3(-7, 0, -17.5), 3)
	island_x(kitchen, Vector3(1.5, 0, -17.5), 3)
	prop("plate_stack", kitchen, Vector3(-7.4, 0.73, -17.5))
	prop("plate_stack", kitchen, Vector3(-6.2, 0.73, -17.45), 90)
	prop("pie_stand", kitchen, Vector3(1.0, 0.73, -17.5))
	prop("coffee_machine", kitchen, Vector3(3.0, 0.73, -20.55), 180)
	prop("trash_can", kitchen, Vector3(-0.6, 0, -14.6))
	key(kitchen, "RestroomKey", Vector3(5.7, 0.73, -19.5), restroom_door)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	prop("toilet", restroom, Vector3(9, 0, -20.5), 180)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -16.0), 90)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -17.2), 90)
	restroom_zone(6, -14, 12, -21, Vector3(9, 0, -19.2))


func build_guards() -> void:
	# Waiter 1: the whole hall clockwise, past the kitchen gaps and the restroom door.
	add_guard("Waiter1", WAITER, 2.8, [
		Vector3(-10.5, 0, -4.4),
		Vector3(-10.5, 0, -12.9),
		Vector3(10.0, 0, -12.9),
		Vector3(9.6, 0, -4.4),
	])
	# Waiter 2: round the centrepiece on the dance floor, the other way.
	add_guard("Waiter2", WAITER, 2.8, [
		Vector3(2.4, 0, -5.1),
		Vector3(-2.4, 0, -5.1),
		Vector3(-2.4, 0, -11.0),
		Vector3(2.4, 0, -11.0),
	])
	# Waiter 3: the service run, in through one kitchen gap and out through the other.
	add_guard("Waiter3", WAITER, 3.0, [
		Vector3(-9.0, 0, -12.6),
		Vector3(-9.0, 0, -15.6),
		Vector3(-3.0, 0, -15.6),
		Vector3(-3.0, 0, -12.6),
	])
	# Cook 1: round the west island.
	add_guard("Cook1", COOK, 3.0, [
		Vector3(-10.4, 0, -15.6),
		Vector3(-10.4, 0, -19.5),
		Vector3(-3.8, 0, -19.5),
		Vector3(-3.8, 0, -15.6),
	])
	# Cook 2: round the east island, past the key shelf.
	add_guard("Cook2", COOK, 3.2, [
		Vector3(-1.2, 0, -15.6),
		Vector3(4.4, 0, -15.6),
		Vector3(4.4, 0, -19.5),
		Vector3(-1.2, 0, -19.5),
	])


## The guests, most of the way through a very long dinner. A few chairs are empty: people are
## late, or dancing. They're scenery and don't change how the level plays.
func build_customers() -> void:
	var seats := Seater.new(self)
	for guest in [
		[-8.0, -6.5, Seater.NORTH, Look.GENT, Dish.STEAK, Drink.WINE, Meal.EATING],
		[-8.0, -6.5, Seater.SOUTH, Look.SOCIALITE, Dish.STEAK, Drink.WINE, Meal.CALLING],
		[-4.0, -6.5, Seater.NORTH, Look.TEEN, Dish.SUNDAE, Drink.SODA, Meal.EATING],
		[-4.0, -6.5, Seater.SOUTH, Look.KID, Dish.SUNDAE, Drink.SODA, Meal.CALLING],
		[4.0, -6.5, Seater.NORTH, Look.GRANNY, Dish.PIE, Drink.WINE, Meal.FULL],
		[4.0, -6.5, Seater.SOUTH, Look.SALESMAN, Dish.STEAK, Drink.WINE, Meal.EATING],
		[8.0, -6.5, Seater.NORTH, Look.SOCIALITE, Dish.PIE, Drink.WINE, Meal.READING],
		[-8.0, -10.5, Seater.NORTH, Look.NIGHTHAWK, Dish.STEAK, Drink.WINE, Meal.READING],
		[-4.0, -10.5, Seater.SOUTH, Look.GENT, Dish.PIE, Drink.WINE, Meal.CALLING],
		[-4.0, -10.5, Seater.NORTH, Look.SOCIALITE, Dish.SUNDAE, Drink.WINE, Meal.EATING],
		[4.0, -10.5, Seater.NORTH, Look.TRUCKER, Dish.STEAK, Drink.WINE, Meal.EATING],
		[8.0, -10.5, Seater.SOUTH, Look.GRANNY, Dish.STEAK, Drink.WINE, Meal.CALLING],
		[8.0, -10.5, Seater.NORTH, Look.GENT, Dish.SUNDAE, Drink.WINE, Meal.EATING],
	]:
		seats.table(Vector3(guest[0], 0, guest[1]), guest[2], guest[3], guest[4], guest[5], guest[6])


## A wedding party: red carpet, a limousine, a fountain and gardens strung with lights.
func build_exterior() -> void:
	var out := Dresser.new(self, 12, -21, 404)
	out.ground()
	out.perimeter("hedge", "hedge", "hedge")
	out.red_carpet()
	out.on_front("facade_banquet", 2, 1.3)
	for x in [-8, -4, 4, 8]:
		out.on_front("window_box", x, 0.66)
	for side in [-1, 1]:
		out.put("flower_bed", side * 6.6, -2.4, 180)
		out.put("topiary_cone", side * 9.8, -2.45)
		out.put("lantern", side * 4.4, -0.3)
		out.put("lantern", side * 11.4, -0.3)
	# The lot: the couple's car at the door, guests parked round a fountain.
	out.put("limo_wedding", 5.4, 1.75, 90, "Vehicles")
	out.park("car_cream", -2)
	out.park("car_mint", -3)
	out.park("car_blue", -5, true)
	out.park("car_red", 5)
	out.paving("FountainCourt", -2.4, 6.6, 2.4, 11.4)
	out.put("fountain", 0, 9.0)
	for x in [-2.0, 2.0]:
		for z in [7.0, 11.0]:
			out.put("topiary_ball", x, z)
	for side in [-1, 1]:
		out.put("lantern", side * 6.0, 11.6)
	# East garden: through the arch to a second fountain, under party lights.
	out.paving("EastWalk", 14.6, -3.2, 16.4, -16.0)
	out.put("flower_arch", 15.5, -4.2)
	for z in [-6.1, -13.9, -16.0]:
		out.put("festoon", 15.5, z)
	out.put("fountain", 15.5, -10.0)
	for z in [-7.4, -12.6]:
		out.put("flower_bed", 13.9, z, 90)
		out.put("flower_bed", 17.1, z, 90)
	out.put("bench", 15.5, -17.2, 180)
	# West garden: tables under the lights.
	out.paving("WestTerrace", -17.2, -4.0, -13.6, -14.6)
	for z in [-5.6, -9.2, -12.8]:
		out.put("picnic_table", -15.4, z, 90)
	for z in [-3.7, -7.4, -11.0]:
		out.put("festoon", -15.4, z)
	out.put("tree_blossom", -15.8, -18.0)
	out.put("tree_blossom", 16.2, -20.2)
	# Behind the kitchen: caterers.
	out.put("box_truck", 0.6, -24.4, 90, "Vehicles")
	out.put("dumpster", -8.4, -23.2, 0)
	out.put("bin_bags", -6.6, -23.0, 0)
	out.put("crate_stack", -4.6, -22.8, 10)
	out.put("pallet_stack", 5.4, -23.0, -4)
	out.put("ac_unit", 7.6, -21.15, 0)
	out.put("tree_round", 11.0, -25.0)
	out.put("tree_round", -13.0, -24.6)
	out.outer_trees(["tree_round", "tree_blossom", "tree_blossom"])
	out.scatter(60, ["grass_tuft", "grass_tuft", "flowers_white", "flowers_pink", "bush"])

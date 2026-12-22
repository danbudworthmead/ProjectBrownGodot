extends "res://tools/levels/level_builder.gd"
## Builds res://scenes/worlds/gardens/garden_customers.tscn: every customer at a table of
## their own in the far row, and every stage of a meal in the near one. A waiter walks
## between the rows, so the ones who wave get served. The wall hides the player from him, so
## walk round it to see how the customers take a chase.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_customers_garden.gd
##   ./tools/screenshot/screenshot.ps1 -Scene res://scenes/worlds/gardens/garden_customers.tscn -Camera LooksCamera1
##
## LooksCamera1 and 2 look at the far row, MealCamera1 and 2 at the near one.

const LOOKS_Z := -8.2
const MEAL_Z := -3.8
const AISLE_Z := -6.2

const DRINKS := [Drink.COFFEE, Drink.COFFEE, Drink.SODA, Drink.MILKSHAKE, Drink.SODA, Drink.WINE, Drink.WINE,
	Drink.COFFEE]


func _init() -> void:
	out_path = "res://scenes/worlds/gardens/garden_customers.tscn"
	root_name = "CustomersGarden"


func build() -> void:
	var ground := group(env, "Ground")
	box_body(ground, "GroundBody", Vector3(0, -0.5, -5), Vector3(26, 1, 26))
	floor_plane(ground, "Floor", Vector3(0, 0, -5), Vector2(26, 26), colour_material(GRASS))
	box_body(ground, "Wall", Vector3(0, 0.9, -1.3), Vector3(19, 1.8, 0.2))
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3(19, 1.8, 0.2)
	mesh.mesh.material = colour_material(SIDEWALK)
	mesh.name = "WallMesh"
	mesh.position = Vector3(0, 0.9, -1.3)
	ground.add_child(mesh)
	own(mesh)

	var tables := group(env, "Tables")
	var seats := Seater.new(self)
	for i in Look.size():
		var at := Vector3(-7.0 + i * 2.0, 0, LOOKS_Z)
		_table(tables, at)
		seats.booth(at, 0, Seater.NORTH, Seater.MIDDLE, i, i % Dish.size(), DRINKS[i], Meal.EATING if i % 2 else Meal.READING)
	for i in Meal.size():
		var at := Vector3(-5.0 + i * 2.0, 0, MEAL_Z)
		var look := (i * 3 + 1) % Look.size()
		_table(tables, at)
		seats.booth(at, 0, Seater.NORTH, Seater.MIDDLE, look, i % Dish.size(), DRINKS[look], i)

	add_guard("Waiter", WAITER, 2.5, [Vector3(-8.5, 0, AISLE_Z), Vector3(8.5, 0, AISLE_Z)])

	for i in 2:
		var x := -4.0 + i * 8.0
		_camera("LooksCamera%d" % (i + 1), Vector3(x, 1.9, LOOKS_Z + 2.5))
		_camera("MealCamera%d" % (i + 1), Vector3(x * 0.75, 1.9, MEAL_Z + 2.3))
	level.get_node("Goal").position = Vector3(0, 0, -14)
	level.get_node("ToiiletSafeZone").position = Vector3(0, 1, -14)


## A booth with only the far bench, so nothing hides whoever is on it.
func _table(parent: Node, at: Vector3) -> void:
	prop("booth_table", parent, at)
	prop("booth_seat", parent, at + Vector3(0, 0, -0.7), 180)


func _camera(name: String, pos: Vector3) -> void:
	var cam := Camera3D.new()
	cam.name = name
	cam.position = pos
	cam.rotation_degrees = Vector3(-18, 0, 0)
	cam.fov = 60
	level.add_child(cam)
	own(cam)

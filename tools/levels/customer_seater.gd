extends RefCounted
## Seats customers in a level, for the level build scripts. They go in a "Customers" group
## beside Environment rather than inside it, so they aren't baked into the navmesh.
##
##   var seats := Seater.new(self)
##   seats.booth(Vector3(-6, 0, -4.15), 0, Seater.NORTH, Seater.WEST, Look.GRANNY, Dish.PIE, Drink.COFFEE, State.EATING)
##
## Directions are for furniture that isn't turned; with a rot_y they turn with it.

const CUSTOMER := "res://scenes/characters/customer/customer.tscn"

const NORTH := -1
const SOUTH := 1
## Which half of a booth's bench. MIDDLE is for someone with it to themselves.
const WEST := -0.4
const EAST := 0.28  # short of the end, where the sauces are
const MIDDLE := -0.1

var _builder: Object
var _group: Node3D


func _init(builder: Object) -> void:
	_builder = builder
	_group = builder.group(builder.level, "Customers")


## On one bench of a booth_set() centred here: side is NORTH or SOUTH, along WEST, EAST or MIDDLE.
func booth(center: Vector3, rot_y: float, side: int, along: float, look: Customer.Look,
		dish: Customer.Dish, drink: Customer.Drink, state: Customer.State) -> Node3D:
	return _seat(center, rot_y, Vector3(along, 0, 0.65 * side), 0.5, 0.75, 0.45, look, dish, drink, state)


## On one of the two chairs that come with a dining_table() centred here.
func table(center: Vector3, side: int, look: Customer.Look, dish: Customer.Dish,
		drink: Customer.Drink, state: Customer.State) -> Node3D:
	return _seat(center, 0, Vector3(0, 0, 0.97 * side), 0.42, 0.8, 0.63, look, dish, drink, state)


## On a counter stool standing here, with the counter to its north.
func stool(pos: Vector3, look: Customer.Look, dish: Customer.Dish, drink: Customer.Drink,
		state: Customer.State) -> Node3D:
	return _seat(pos, 0, Vector3(0, 0, 0.02), 0.76, 0.97, 0.63, look, dish, drink, state)


func _seat(center: Vector3, rot_y: float, offset: Vector3, seat_height: float, table_height: float,
		plate_distance: float, look: Customer.Look, dish: Customer.Dish, drink: Customer.Drink,
		state: Customer.State) -> Node3D:
	var turn := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
	# They face the table, which is to the north of anyone on the south side.
	var facing := rot_y + (180.0 if offset.z < 0.0 else 0.0)
	var name: String = Customer.Look.keys()[look].capitalize()
	var customer: Node3D = _builder.place(CUSTOMER, _group, center + turn * offset, facing, name)
	customer.look = look
	customer.dish = dish
	customer.drink = drink
	customer.first_state = state
	customer.seat_height = seat_height
	customer.table_height = table_height
	customer.plate_distance = plate_distance
	return customer

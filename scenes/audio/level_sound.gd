class_name LevelSound
extends Node
## The sound of a level as a whole, instanced in base_world: its song and mood, the stings,
## and what it sounds like where the player is. That's the street outside, or a room with its
## diners, its echo and the music. It also knows what every floor is made of.
##
## Where the player "is" means where his ears are. While he looks in at a window, they're in
## the room behind it (see PlayerSounds), so he hears what he sees.

## Its group, which is how anyone with feet finds it.
const GROUP := &"level_sound"
## Floors outside the building. Every other floor under Environment is a room.
const OUTSIDE: Array[StringName] = [&"Grass", &"ParkingLot", &"Sidewalk"]
## The room no guard can get into, where the music is dulled.
const RESTROOM := &"RestroomFloor"
## How much echo each kind of floor's room has, 0 to 1.
const ECHO := {&"step_tile": 0.12, &"step_wood": 0.08, &"step_carpet": 0.03, &"step_concrete": 0.15}
const RESTROOM_ECHO := 0.28
## The volume a bed drops by when it's coming through the walls, in dB.
const THROUGH_WALLS := -9.0
## A room with this many customers is as loud as a crowd gets.
const FULL_HOUSE := 8
## Beds fade at this speed, in dB per second.
const BED_FADE := 45.0
const SILENT := -70.0
## A chase that starts again within this many seconds isn't a new surprise.
const STING_REST := 6.0
## The chase music lasts at least this long, so ducking round a corner doesn't chop it up.
const MIN_CHASE := 1.5
const CHECK_TIME := 0.1

## Every floor, highest first: {name, inside, height, faces (corners in x and z), area}.
var _floors: Array[Dictionary] = []
var _guards: Array[Node] = []
## How many customers are in each room, by its floor's name.
var _customers := {}
var _beds := {}
var _bed_targets := {}
var _echo := 0.0
var _room_reverb: AudioEffectReverb
var _until_check := 0.0
var _since_chase := INF

@onready var world: Node = get_parent()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_room_reverb = AudioServer.get_bus_effect(AudioServer.get_bus_index(Sounds.WORLD_BUS), 0)
	for ground in ["Environment/Ground", "Exterior/Ground"]:
		var node := world.get_node_or_null(ground)
		if node:
			for mesh in node.find_children("*", "MeshInstance3D", true, false):
				_add_floor(mesh, ground.begins_with("Environment"))
	_floors.sort_custom(func(a, b): return a.height > b.height)
	for guard in get_tree().get_nodes_in_group(World.GUARD_GROUP):
		if world.is_ancestor_of(guard):
			_guards.append(guard)
	for customer in world.find_children("*", "Customer", true, false):
		var room := floor_name(customer.global_position)
		_customers[room] = _customers.get(room, 0) + 1
	for bed in [&"outdoors", &"room", &"crowd"]:
		var player := AudioStreamPlayer.new()
		player.stream = Sounds.loop(bed)
		player.volume_db = SILENT
		player.bus = Sounds.EFFECTS_BUS
		add_child(player)
		player.play(randf() * player.stream.get_length())
		_beds[bed] = player
		_bed_targets[bed] = SILENT
	if world is World:
		Soundtrack.play(world.song)
		world.goal_reached.connect(_on_goal_reached)
		world.game_over.connect(_on_game_over)
		world.won.connect(_on_won)


func _exit_tree() -> void:
	Soundtrack.set_mood(Soundtrack.Mood.CALM)
	Soundtrack.set_muffled(&"place", false)
	if _room_reverb:
		_room_reverb.wet = 0.0


func _physics_process(delta: float) -> void:
	_since_chase += delta
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = CHECK_TIME
		_update_mood()
		_update_place()
	for bed in _beds:
		_beds[bed].volume_db = move_toward(_beds[bed].volume_db, _bed_targets[bed], BED_FADE * delta)
	_room_reverb.wet = move_toward(_room_reverb.wet, _echo, delta)


## The footstep sound for wherever a node in the world is standing.
static func step_under(walker: Node3D) -> StringName:
	# Decks and scaffolding aren't floors: they're bodies in the "metal" group.
	var from := walker.global_position + Vector3(0, 0.3, 0)
	var under := walker.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.8, 1))
	if under and under.collider.is_in_group(&"metal"):
		return &"step_metal"
	var level: LevelSound = walker.get_tree().get_first_node_in_group(GROUP)
	var floor_here := level.floor_name(walker.global_position) if level else &""
	return Sounds.FLOORS.get(floor_here, Sounds.DEFAULT_STEP)


## The name of the floor at a point, or nothing where there isn't one.
func floor_name(at: Vector3) -> StringName:
	var here := _floor_at(at)
	return here.name if here else &""


func is_inside(at: Vector3) -> bool:
	var here := _floor_at(at)
	return not here.is_empty() and here.inside


# -- mood ----------------------------------------------------------------------

func _update_mood() -> void:
	var mood := Soundtrack.Mood.CALM
	for guard in _guards:
		match guard.get_alertness():
			GuardModel.State.CHASE:
				mood = Soundtrack.Mood.CHASE
			GuardModel.State.SEARCH when mood == Soundtrack.Mood.CALM:
				mood = Soundtrack.Mood.SEARCH
	if mood == Soundtrack.Mood.CHASE:
		if _since_chase > STING_REST:
			Sounds.play(&"sting_spotted")
		_since_chase = 0.0
	elif _since_chase < MIN_CHASE:
		mood = Soundtrack.Mood.CHASE
	Soundtrack.set_mood(mood)


func _on_goal_reached() -> void:
	Sounds.play(&"flush")
	Sounds.play(&"sting_goal", 1.3)


func _on_game_over() -> void:
	Soundtrack.stop()
	# After the guard has had his say.
	Sounds.play(&"sting_caught", 0.45)


func _on_won() -> void:
	Soundtrack.stop()
	Sounds.play(&"sting_win")


# -- place ---------------------------------------------------------------------

func _update_place() -> void:
	var ears := Sounds.find_ears(self)
	if ears == null:
		return
	var here := _floor_at(ears.global_position)
	var inside: bool = not here.is_empty() and here.inside
	var room: StringName = here.name if inside else &""

	_echo = 0.0
	if room == RESTROOM:
		_echo = RESTROOM_ECHO
	elif inside:
		_echo = ECHO.get(Sounds.FLOORS.get(room, Sounds.DEFAULT_STEP), 0.0)
	# The music is playing in the building. A level without rooms plays it as it is.
	Soundtrack.set_muffled(&"place", room == RESTROOM or (not inside and _has_rooms()))

	_set_bed(&"outdoors", 0.0, inside)
	_set_bed(&"room", 0.0 if inside else SILENT, false)
	var diners: int = _customers.get(room, 0) if inside else 0
	if diners > 0:
		_set_bed(&"crowd", linear_to_db(minf(diners / float(FULL_HOUSE), 1.0)), false)
	else:
		_set_bed(&"crowd", SILENT if _customers.is_empty() else 0.0, true)


## Sets how loud a bed should be, from its level in Sounds.LOOPS, and if it's next door.
func _set_bed(bed: StringName, gain: float, through_walls: bool) -> void:
	var target: float = Sounds.LOOPS[bed].db + gain + (THROUGH_WALLS if through_walls else 0.0)
	_bed_targets[bed] = maxf(target, SILENT)
	_beds[bed].bus = Sounds.MUFFLED_BUS if through_walls else Sounds.EFFECTS_BUS


func _has_rooms() -> bool:
	return _floors.any(func(f): return f.inside)


# -- floors --------------------------------------------------------------------

func _add_floor(mesh: MeshInstance3D, in_building: bool) -> void:
	if mesh.mesh == null:
		return
	var faces := PackedVector2Array()
	var height := -INF
	for point in mesh.mesh.get_faces():
		var at := mesh.global_transform * point
		faces.append(Vector2(at.x, at.z))
		height = maxf(height, at.y)
	if faces.is_empty():
		return
	var area := Rect2(faces[0], Vector2.ZERO)
	for corner in faces:
		area = area.expand(corner)
	_floors.append({
		name = StringName(mesh.name), inside = in_building and not OUTSIDE.has(StringName(mesh.name)),
		height = height, faces = faces, area = area,
	})


## The top floor at a point. Empty where there isn't one.
func _floor_at(at: Vector3) -> Dictionary:
	var point := Vector2(at.x, at.z)
	for candidate in _floors:
		# A point on the very edge between two triangles is in neither, so look just beside it too.
		if _covers(candidate, point) or _covers(candidate, point + Vector2(0.01, 0)):
			return candidate
	return {}


func _covers(candidate: Dictionary, point: Vector2) -> bool:
	if not candidate.area.has_point(point):
		return false
	var faces: PackedVector2Array = candidate.faces
	for i in range(0, faces.size(), 3):
		if Geometry2D.point_is_inside_triangle(point, faces[i], faces[i + 1], faces[i + 2]):
			return true
	return false

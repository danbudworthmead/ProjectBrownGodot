class_name Town extends Node3D
## The town the menus happen in: a street for each set of levels, with its levels standing
## along it, and the car park at the start of the first street where the title is painted.
##
## Everything's built from code. The levels are pictures of themselves laid on the ground
## (see PlotPicture), the words are road paint (RoadLettering), and the rest is props. The
## commuter runs to wherever the menus send him, and the camera follows.

## How far apart levels stand along a street, and the streets from each other.
const ALONG := 50.0
const BETWEEN := 64.0
## A street, from the front of its plots at Z = 14 to the far kerb.
const ROAD_NEAR := 14.2
const ROAD_FAR := 22.0
## Where he runs, between the plots and the words.
const LANE := 15.6
const CAR_PARK := Rect2(-76.0, -35.0, 48.0, 49.0)
## The bays with the menu's words in, from the top one's top left corner.
const BAYS := Vector2(-72.0, -6.4)
const BAY := Vector2(18.0, 4.3)
const BAY_COUNT := 4
const WORD_INSET := 4.2
const WORD_CAP := 1.75

const GRASS := Color("#547e64")
const TARMAC := Color("#313638")
const LOT := Color("#3e3546")
const PAVING := Color("#9babb2")
const WHITE := Color("#c7dcd0")
## Paint for what he hasn't got yet, and how dark a locked level is.
const FAINT := Color("#5b676a")
const LIGHTS_OUT := Color("#4a4a5e")

const NAME_CAP := 3.0
const STAR_CAP := 2.5
const STRETCH := 1.25
## Bigger than life, or he'd be lost next to the buildings.
const HIS_SIZE := 1.9
## What the camera takes in on the title screen and at a level, in metres across and up.
const TITLE_VIEW := Vector2(66.0, 46.0)
const LEVEL_VIEW := Vector2(64.0, 46.0)
## Where it looks from its subject.
const TITLE_CENTRE := Vector3(-46.0, 0, -9.0)
const LEVEL_CENTRE := Vector3(0.0, 0, -2.5)
const CAMERA_EASE := 7.0
## He gets anywhere in this many seconds, but doesn't go slower than this many metres a second.
const RUN_TIME := 0.45
const SLOWEST := 9.0
## The legs can't keep up with more than this.
const FASTEST_LEGS := 13.0

var camera := Camera3D.new()
var him := Node3D.new()

var _model: Node3D
var _goal := Vector3.ZERO
var _speed := 0.0
var _look := TITLE_CENTRE
var _view := TITLE_VIEW
var _names: Array[MeshInstance3D] = []
var _pictures: Array[MeshInstance3D] = []
## The stars after each level's name, or the count it's waiting for.
var _counts: Array[Node3D] = []
var _bays := Node3D.new()
var _paints := {}
var _seed := RandomNumberGenerator.new()
var _msaa_before: Viewport.MSAA


func _ready() -> void:
	_seed.seed = 7
	_msaa_before = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_light()
	_ground()
	_car_park()
	for i in MainMenu.LEVELS.size():
		_plot(i)
	_greenery()
	add_child(_bays)
	_model = preload("res://scenes/characters/player/player_model.tscn").instantiate()
	him.add_child(_model)
	him.scale = Vector3.ONE * HIS_SIZE
	add_child(him)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 260
	add_child(camera)
	camera.make_current()
	him.position = bay_spot(0)
	_goal = him.position
	jump()


func _exit_tree() -> void:
	get_viewport().msaa_3d = _msaa_before


# -- where things are ----------------------------------------------------------

## The place of a level on its street, and its street.
static func place_of(i: int) -> Vector2i:
	var set_name: String = MainMenu.LEVELS[i].set
	var along := 0
	for j in i:
		if MainMenu.LEVELS[j].set == set_name:
			along += 1
	return Vector2i(along, MainMenu.SETS.find(set_name))


## A level's origin, where its front door faces.
static func plot_at(i: int) -> Vector3:
	var place := place_of(i)
	return Vector3(place.x * ALONG, 0, place.y * BETWEEN)


## The level whose plot, or road in front of it, has this point in it, or -1.
static func level_at(ground: Vector3) -> int:
	for i in MainMenu.LEVELS.size():
		var from := ground - plot_at(i)
		if absf(from.x) < ALONG / 2 and from.z > PlotPicture.GROUND.position.y and from.z < ROAD_FAR:
			return i
	return -1


## Where he stands in a bay: at its head, before the word.
static func bay_spot(row: int) -> Vector3:
	return Vector3(BAYS.x + 1.9, 0, BAYS.y + (row + 0.5) * BAY.y)


# -- what the menus ask for ----------------------------------------------------

## The title screen, with him in one of the bays.
func show_bay(row: int) -> void:
	_look = TITLE_CENTRE
	_view = TITLE_VIEW
	_run_to(bay_spot(row))


func show_level(i: int) -> void:
	_look = plot_at(i) + LEVEL_CENTRE
	_view = LEVEL_VIEW
	var spot := plot_at(i) + Vector3(0, 0, LANE)
	if absf(him.position.z - spot.z) > BETWEEN / 2:
		# It's too far to run to another street, so he comes in along that one.
		him.position = spot + Vector3(-14, 0, 0)
	_run_to(spot)


## In through the front door of the level he's at.
func go_in(i: int) -> void:
	_run_to(plot_at(i) + Vector3(0, 0, -2.0))
	_view = LEVEL_VIEW * 0.8


## The level he's at is locked: the count it's waiting for jumps.
func refuse(i: int) -> void:
	var count := _counts[i]
	var tween := create_tween()
	tween.tween_property(count, "scale", Vector3.ONE * 1.25, 0.07)
	tween.tween_property(count, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Paints the menu's words in the bays.
func paint_bays(words: Array) -> void:
	for word in _bays.get_children():
		_bays.remove_child(word)
		word.queue_free()
	for row in words.size():
		_word(_bays, words[row], Vector3(BAYS.x + WORD_INSET, 0, BAYS.y + (row + 1) * BAY.y - 1.15), WORD_CAP, WHITE)


## How far into its bay the middle of the gap between two bits of a painted word is, in metres.
func word_middle(text: String, before: String, after: String) -> float:
	var from := RoadLettering.width(text.left(text.find(before) + 1))
	var to := RoadLettering.width(text.left(text.find(after)))
	return WORD_INSET + (from + to) / 2.0 * WORD_CAP / 0.7


## Skips the camera and him to where they're going.
func jump() -> void:
	him.position = _goal
	_move_camera(1.0)


## Metres on the ground around `origin` to pixels on the screen, for a CanvasLayer that has to
## line up with the paint. `unit` is how many of its pixels make a metre.
func ground_to_screen(origin: Vector3, unit: float) -> Transform2D:
	var at := camera.unproject_position(origin)
	return Transform2D((camera.unproject_position(origin + Vector3.RIGHT * 10) - at) / (10 * unit),
			(camera.unproject_position(origin + Vector3.BACK * 10) - at) / (10 * unit), at)


func screen_to_ground(at: Vector2) -> Vector3:
	var from := camera.project_ray_origin(at)
	var ahead := camera.project_ray_normal(at)
	return from - ahead * (from.y / ahead.y)


# -- moving --------------------------------------------------------------------

func _run_to(spot: Vector3) -> void:
	_goal = spot
	_speed = maxf(him.position.distance_to(spot) / RUN_TIME, SLOWEST)


func _process(delta: float) -> void:
	var before := him.position
	him.position = before.move_toward(_goal, _speed * delta)
	var going := (him.position - before) / maxf(delta, 0.0001)
	if going.length() < 0.1:
		# He turns to face us once he's there.
		var facing := lerp_angle(_model.global_rotation.y, PI + deg_to_rad(PlotPicture.TURN), 1.0 - exp(-9.0 * delta))
		_model.global_rotation.y = facing
	_model.animate(going.limit_length(FASTEST_LEGS), delta)
	_move_camera(1.0 - exp(-CAMERA_EASE * delta))


func _move_camera(how_far: float) -> void:
	var size := get_viewport().get_visible_rect().size
	var tall := maxf(_view.y, _view.x * size.y / maxf(size.x, 1.0))
	camera.size = lerpf(camera.size, tall, how_far)
	var look := camera.position - camera.basis.z * 100.0
	camera.basis = PlotPicture.basis()
	camera.position = look.lerp(_look, how_far) + camera.basis.z * 100.0


# -- building ------------------------------------------------------------------

## The same light as in the levels, so they and the town match.
func _light() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment.tonemap_white = 6.0
	world.environment.ssao_enabled = true
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	# The pictures have nothing to reflect.
	world.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.transform = Transform3D(Vector3(0.82098, -0.570957, 0), Vector3(0.261311, 0.37574, -0.889121), Vector3(0.50765, 0.729951, 0.457672), Vector3.ZERO)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 200
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


func _ground() -> void:
	_patch(Rect2(-190, -120, 520, 200 + MainMenu.SETS.size() * BETWEEN), -0.06, GRASS)
	for row in MainMenu.SETS.size():
		var z := row * BETWEEN
		var west := CAR_PARK.position.x - 60
		var long := 420.0
		_patch(Rect2(west, z + ROAD_NEAR, long, ROAD_FAR - ROAD_NEAR), 0.0, TARMAC)
		for kerb in [ROAD_NEAR - 0.2, ROAD_FAR]:
			_patch(Rect2(west, z + kerb, long, 0.2), 0.01, WHITE)
		_patch(Rect2(west, z + ROAD_FAR + 0.2, long, 1.8), 0.0, PAVING)


func _car_park() -> void:
	_patch(CAR_PARK, 0.0, LOT)
	_patch(Rect2(CAR_PARK.end.x - 9, CAR_PARK.end.y - 0.1, 6, 0.4), 0.02, LOT)
	_word(self, "CAUGHT", Vector3(-72.6, 0, -21.4), 7.6, WHITE)
	_word(self, "SHORT", Vector3(-72.6, 0, -9.0), 7.6, WHITE)
	for row in BAY_COUNT + 1:
		_line(Rect2(BAYS.x, BAYS.y + row * BAY.y - 0.08, BAY.x, 0.16))
	_line(Rect2(BAYS.x - 0.08, BAYS.y, 0.16, BAY.y * BAY_COUNT))
	# The other bays have cars in.
	var cars := ["car_red", "", "car_mint", "taxi", "", "car_blue", "pickup"]
	for i in cars.size() + 1:
		_line(Rect2(-52.5 + i * 2.8, BAYS.y + 9.0, 0.14, 6.0))
		if i < cars.size() and cars[i]:
			_prop(cars[i], Vector3(-51.1 + i * 2.8, 0, BAYS.y + 12.0), 180 if i % 3 else 0)
	for z in [-27.0, -14.0, -1.0]:
		_prop("street_lamp", Vector3(CAR_PARK.end.x - 1.2, 0, z), 90)
	_prop("bus_stop", Vector3(-40, 0, 24.2), 180)
	for i in 12:
		_prop("hedge", Vector3(CAR_PARK.position.x + 2 + i * 4, 0, CAR_PARK.position.y - 0.6), 180)
	for i in 12:
		_prop("hedge", Vector3(CAR_PARK.position.x - 0.6, 0, CAR_PARK.position.y + 2 + i * 4), -90)


func _plot(i: int) -> void:
	var level: Dictionary = MainMenu.LEVELS[i]
	var picture := MeshInstance3D.new()
	picture.name = level.name.replace(" ", "")
	picture.mesh = PlotPicture.mesh()
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	look.albedo_texture = load(PlotPicture.PICTURES % PlotPicture.name_of(level))
	picture.material_override = look
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.position = plot_at(i) + Vector3(0, 0.03, 0)
	add_child(picture)
	_pictures.append(picture)
	_light_plot(i)
	_paint_name(i)


## A locked level has its lights out.
func _light_plot(i: int) -> void:
	var look: StandardMaterial3D = _pictures[i].material_override
	look.albedo_color = Color.WHITE if Progress.is_open(i) else LIGHTS_OUT


## Does the lights and the names again, for when the locks have changed.
func update_locks() -> void:
	for paint: Node3D in _names + _counts:
		paint.free()
	_names.clear()
	_counts.clear()
	for i in MainMenu.LEVELS.size():
		_light_plot(i)
		_paint_name(i)


## A level's name, and after it his stars there, or how many of the stars it needs he has.
func _paint_name(i: int) -> void:
	var open := Progress.is_open(i)
	var level: Dictionary = MainMenu.LEVELS[i]
	var earned := Progress.stars(i)
	# What's painted after the name, in white and then faint.
	var words := ["%d/%d%s" % [Progress.total(), level.needs, RoadLettering.STAR], ""]
	if open:
		words = [RoadLettering.STAR.repeat(earned), RoadLettering.STAR.repeat(Progress.MOST - earned)]
	var name_long := RoadLettering.width(level.name + " ") * NAME_CAP / 0.7
	var long := name_long + RoadLettering.width(words[0] + words[1]) * STAR_CAP / 0.7
	var from := plot_at(i) + Vector3(-long / 2, 0, 20.9)
	_names.append(_word(self, level.name, from, NAME_CAP, WHITE if open else FAINT))
	var count := Node3D.new()
	count.position = from + Vector3(name_long, 0, -0.25)
	add_child(count)
	_word(count, words[0], Vector3.ZERO, STAR_CAP, WHITE)
	_word(count, words[1], Vector3(RoadLettering.width(words[0]) * STAR_CAP / 0.7, 0, 0), STAR_CAP, FAINT)
	_counts.append(count)


## Trees between and behind the plots, thicker away from the road.
func _greenery() -> void:
	var kinds := [["tree_round", "tree_blossom", "tree_round"], ["tree_round", "topiary_ball", "tree_blossom"], ["tree_pine", "tree_pine", "tree_round"],
			["tree_round", "topiary_ball", "tree_pine"], ["tree_round", "tree_blossom", "tree_blossom"]]
	for row in MainMenu.SETS.size():
		var x := -110.0
		while x < 235.0:
			for z: float in [-38.4, 25.6]:
				if x < CAR_PARK.end.x and z < 0.0 and row == 0:
					continue
				_tree(kinds[row], Vector3(x, 0, row * BETWEEN + z))
			x += _seed.randf_range(4.0, 8.0)
		for i in 6:
			for z: float in [-30.0, -22.0, -13.0, -4.0, 5.0]:
				if row > 0 or i > 0:
					_tree(kinds[row], Vector3((i - 0.5) * ALONG, 0, row * BETWEEN + z))


	# Round the car park.
	for z in range(-34, 12, 7):
		_tree(kinds[0], Vector3(CAR_PARK.position.x - 5.0, 0, z))
		_tree(kinds[0], Vector3(CAR_PARK.position.x - 11.0, 0, z + 3))
		_tree(kinds[0], Vector3(CAR_PARK.end.x + 3.4, 0, z))
	for x in range(-86, -26, 6):
		_tree(kinds[0], Vector3(x, 0, CAR_PARK.position.y - 9.5))


func _tree(kinds: Array, at: Vector3) -> void:
	_prop(kinds[_seed.randi() % kinds.size()], at + Vector3(_seed.randf_range(-0.7, 0.7), 0, _seed.randf_range(-1.5, 1.5)), _seed.randf_range(0, 360))


func _prop(prop_name: String, at: Vector3, turn: float) -> void:
	var prop: Node3D = load("res://scenes/props/exterior/%s.tscn" % prop_name).instantiate()
	prop.position = at
	prop.rotation_degrees.y = turn
	add_child(prop)


func _patch(rect: Rect2, y: float, colour: Color) -> void:
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = rect.size
	patch.mesh = plane
	var look := StandardMaterial3D.new()
	look.albedo_color = colour
	look.roughness = 1.0
	patch.material_override = look
	patch.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	add_child(patch)


func _line(rect: Rect2) -> void:
	var line := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = rect.size
	line.mesh = plane
	line.material_override = _paint(WHITE)
	line.position = Vector3(rect.get_center().x, 0.02, rect.get_center().y)
	add_child(line)


## A line of paint, from its bottom left corner.
func _word(parent: Node, text: String, at: Vector3, cap: float, colour: Color) -> MeshInstance3D:
	var word := MeshInstance3D.new()
	word.mesh = RoadLettering.mesh(text, cap, STRETCH)
	word.material_override = _paint(colour)
	word.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	word.position = at + Vector3(0, 0.02, 0)
	parent.add_child(word)
	return word


func _paint(colour: Color) -> StandardMaterial3D:
	if not _paints.has(colour):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colour
		paint.roughness = 1.0
		_paints[colour] = paint
	return _paints[colour]

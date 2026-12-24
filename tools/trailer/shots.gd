extends RefCounted
## The trailer's shots, in the order they appear. It follows the trailer for Drop & Run, the
## game this one remakes: a quiet scene that he bursts in on, then white words on a cartoon
## town between clips of the game. See trailer.gd for the helpers and edit.py for the cut.

const Outfit = GuardModel.Outfit
const Look = Customer.Look
const PROPS := "res://scenes/props/%s.tscn"
const INK := Color("#2e222f")

var t: SceneTree
## Called every frame while a shot has something of its own to animate.
var animate := Callable()


func _init(crew: SceneTree) -> void:
	t = crew


func tick(delta: float) -> void:
	if animate.is_valid():
		animate.call(delta)


# -- making things -------------------------------------------------------------

func paint(colour: Color, lit := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 1.0
	if not lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# The tonemapper takes plain white down to grey.
		m.albedo_color = Color(colour.r * 1.9, colour.g * 1.9, colour.b * 1.9)
	return m


func add(parent: Node, mesh: Mesh, at: Vector3, material: Material, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.rotation_degrees = turn
	mi.scale = size
	parent.add_child(mi)
	return mi


func ball(sides := 8, rings := 4) -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = sides
	m.rings = rings
	return m


## Stands a disc up to face -Z, spun by some degrees.
func stand(mi: MeshInstance3D, spin := 0.0) -> MeshInstance3D:
	var size := mi.scale
	mi.basis = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, deg_to_rad(spin)) * Basis.from_scale(size)
	return mi


func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## A flat disc facing -Z once it's turned by 90 degrees about X.
func disc(radius: float, sides: int, thick := 0.01) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = thick
	m.radial_segments = sides
	m.rings = 1
	return m


func prop(name: String, at: Vector3, turn := 0.0, parent: Node = null, size := 1.0) -> Node3D:
	var n: Node3D = load(PROPS % name).instantiate()
	(parent if parent else t.world).add_child(n)
	n.position = at
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	return n


## Blue sky and a few clouds, for the shots that look up. The levels are lit just as before.
func sky(clouds := true, night := false) -> void:
	var holder: WorldEnvironment = t.world.get_node("WorldEnvironment")
	var env: Environment = holder.environment.duplicate()
	var grey: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = grey
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var look := ProceduralSkyMaterial.new()
	look.sky_top_color = Color("#4d9be6")
	look.sky_horizon_color = Color("#b5e3ff")
	look.sky_curve = 0.25
	look.ground_bottom_color = Color("#547e64")
	look.ground_horizon_color = Color("#b5e3ff")
	look.sun_angle_max = 0.0
	if night:
		look.sky_top_color = Color("#17132b")
		look.sky_horizon_color = Color("#323353")
		look.ground_bottom_color = Color("#323353")
		look.ground_horizon_color = Color("#323353")
	env.sky = Sky.new()
	env.sky.sky_material = look
	env.background_mode = Environment.BG_SKY
	holder.environment = env
	if clouds:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 26:
			var angle := TAU * i / 26.0 + rng.randf() * 0.15
			cloud(Vector3(cos(angle) * 170, rng.randf_range(24, 62), sin(angle) * 170), rng.randf_range(5, 9), rng)


func cloud(at: Vector3, size: float, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	t.world.add_child(n)
	n.position = at
	if at.length() > 1.0:
		n.look_at(Vector3(0, at.y, 0))
	for puff in [[-0.85, -0.1, 0.8], [0.0, 0.12, 1.25], [0.9, -0.05, 0.95], [1.6, -0.18, 0.6]]:
		var mi := add(n, ball(7, 3), Vector3(puff[0], puff[1], 0) * size, paint(Color("#f4fbff"), false),
				Vector3(0, rng.randf() * 90, 0), Vector3(1.6, 1.0, 1.0) * puff[2] * size)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Wide eyes and a hanging jaw, over the ones he has.
func shocked_face(model: Node3D) -> Node3D:
	var face := Node3D.new()
	var body: Node3D = model.get_node("Body")
	var head: Node3D = body.get_node("Head")
	# He may be glancing about just now. Fit it to him looking straight ahead.
	body.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	head.add_child(face)
	face.global_transform = model.global_transform
	# The parts are placed as they are on the whole figure: he's facing -Z.
	var flat := Vector3(90, 0, 0)
	for side in [-1, 1]:
		var eye := Node3D.new()
		eye.name = "Eye" + ("L" if side < 0 else "R")
		face.add_child(eye)
		eye.position = Vector3(side * 0.079, 1.366, -0.186)
		stand(add(eye, disc(0.066, 8, 0.008), Vector3.ZERO, paint(Color("#f0f4f4") * 0.62, false)), 22.5)
		add(eye, disc(0.017, 6, 0.008), Vector3(-side * 0.008, 0, -0.005), paint(INK), flat)
	var jaw := Node3D.new()
	jaw.name = "Jaw"
	face.add_child(jaw)
	jaw.position = Vector3(0, 1.222, -0.188)
	stand(add(jaw, disc(0.054, 8, 0.01), Vector3.ZERO, paint(Color("#4a1420"))), 22.5)
	add(jaw, disc(0.03, 6, 0.01), Vector3(0, -0.022, -0.003), paint(Color("#e83b3b")), flat, Vector3(1.0, 1, 0.6))
	return face


## His mouth at full stretch and his eyes popping, by how much he's screaming (0 to 1).
func scream(face: Node3D, now: float, how_much: float) -> void:
	var flutter := sin(now * 71.0) * 0.05
	var jaw: Node3D = face.get_node("Jaw")
	jaw.scale = Vector3(1.0 + 0.22 * how_much, 1.0 + (0.5 + flutter) * how_much, 1.0)
	jaw.position.y = 1.222 - 0.012 * how_much
	for eye in ["EyeL", "EyeR"]:
		face.get_node(eye).scale = Vector3.ONE * (1.0 + (0.16 + flutter * 0.5) * how_much)


## Someone at the counter.
func seat(look: Customer.Look, at: Vector3, dish: Customer.Dish, state := Customer.State.EATING) -> Node3D:
	var c: Node3D = load("res://scenes/characters/customer/customer.tscn").instantiate()
	c.look = look
	c.dish = dish
	c.first_state = state
	c.seat_height = 0.76
	c.table_height = 0.97
	c.plate_distance = 0.63
	c.position = at
	t.world.add_child(c)
	return c


# -- the cold open -------------------------------------------------------------

func street() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	t.player().visible = false
	# The trees on this side of the road would be right in the way.
	for tree in t.node("Exterior").find_children("*", "Node3D", true, false):
		if tree.global_position.z > 20.5 and not tree.scene_file_path.is_empty():
			tree.visible = false
	var taxi := prop("exterior/taxi", Vector3(-20, 0, 18.4), -90)
	t.view(Vector3(-13, 1.3, 24.6), Vector3(-10.5, 2.2, 10), 48)
	await t.settle(30)
	await t.begin()
	t.move_view(Vector3(-1.0, 1.5, 23.5), Vector3(-2.6, 2.0, 0), 40, 4.8, 1)
	animate = func(delta: float) -> void: taxi.position.x += 6.8 * delta
	await t.wait(5.0)


## The room from the front door: the same view for the quiet diner and for the stare.
func _room() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	for c in t.world.find_children("*", "Customer", true, false):
		if c.position.z < -6 or c.position.x > 2:
			c.free()
	seat(Look.TRUCKER, Vector3(-0.5, 0, -7.13), Customer.Dish.STEAK)
	seat(Look.SALESMAN, Vector3(0.5, 0, -7.13), Customer.Dish.PANCAKES)
	seat(Look.GRANNY, Vector3(1.5, 0, -7.13), Customer.Dish.PIE)
	seat(Look.SOCIALITE, Vector3(3.5, 0, -7.13), Customer.Dish.SUNDAE)
	seat(Look.GENT, Vector3(4.5, 0, -7.13), Customer.Dish.STEAK)
	t.player().visible = false
	t.view(Vector3(1.5, 1.5, -3.55), Vector3(1.75, 1.12, -9), 62)


func quiet_diner() -> void:
	await _room()
	var waiter: CharacterBody3D = t.hire(Outfit.WAITER, Vector3(-4.6, 0, -5.9), -90)
	var cook: CharacterBody3D = t.hire(Outfit.COOK, Vector3(-4.0, 0, -11.2), -90)
	await t.settle(60)
	await t.begin()
	t.move_view(Vector3(1.5, 1.5, -3.75), Vector3(1.75, 1.1, -9), 60, 5.0)
	t.walk(waiter, [Vector3(6.4, 0, -5.9)], 1.9)
	t.walk(cook, [Vector3(1, 0, -11.2), Vector3(1, 0, -9.1), Vector3(4.6, 0, -9.1)], 1.8)
	await t.wait(5.0)


func doors_burst() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	var p: CharacterBody3D = t.direct(t.player(), Vector3(0, 0, 3.4), 0)
	var door: Node3D = t.node("FrontDoor")
	door.open_rate = 30.0
	door.push_lead_degrees = 60.0
	var face := shocked_face(p.get_node("PlayerModel"))
	t.view(Vector3(0.35, 0.75, -6.9), Vector3(0, 1.05, -3), 38)
	await t.settle(30)
	await t.begin()
	var clock := [0.0]
	animate = func(delta: float) -> void:
		clock[0] += delta
		scream(face, clock[0], smoothstep(1.12, 1.24, clock[0]))
	await t.wait(0.35)
	t.walk(p, [Vector3(0, 0, -4.1)], 8.5)
	await t.wait(0.62)
	t.shake(0.05, 0.5)
	await t.walked(p)
	await t.wait(1.2)


func close_up() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	var p: CharacterBody3D = t.direct(t.player(), Vector3(0, 0, -4.1), 0)
	var model: Node3D = p.get_node("PlayerModel")
	# Hold the door open behind him.
	var door: Node3D = t.node("FrontDoor")
	door.set_physics_process(false)
	door._open = 80.0
	door._side = 1.0
	door._apply_angle()
	var face := shocked_face(model)
	await t.settle(5)
	model.set_physics_process(false)
	var head: Node3D = model.get_node("Body/Head")
	head.rotation = Vector3.ZERO
	t.view(Vector3(0.0, 1.3, -6.1), Vector3(0, 1.36, -4.1), 24)
	await t.settle(10)
	await t.begin()
	t.move_view(Vector3(0.0, 1.32, -5.7), Vector3(0, 1.37, -4.1), 21, 5.0)
	var clock := [0.0]
	animate = func(delta: float) -> void:
		clock[0] += delta
		var now: float = clock[0]
		# Still screaming. Then he stops, and something stirs, and all of him shakes.
		var loud := 1.0 - smoothstep(1.2, 1.27, now)
		var stir := exp(-pow((now - 2.75) / 0.42, 2.0))
		model.position.x = sin(now * 62.0) * (0.0015 + 0.008 * stir + 0.004 * loud)
		model.position.y = -0.03 * stir
		head.rotation.z = sin(now * 47.0) * (0.02 * stir + 0.012 * loud)
		head.rotation.x = 0.06 * loud
		# The eyes go to one side of the room, then the other.
		var aim := smoothstep(1.5, 1.6, now) - 2.0 * smoothstep(1.95, 2.05, now) + smoothstep(2.4, 2.45, now)
		for eye in ["EyeL", "EyeR"]:
			var pupil: Node3D = face.get_node(eye).get_child(1)
			pupil.position.x = (0.008 if eye == "EyeL" else -0.008) * (1.0 - absf(aim)) + aim * 0.032
			face.get_node(eye).scale = Vector3.ONE * (1.0 + 0.22 * stir)
		if loud > 0.0:
			scream(face, now, loud)
		else:
			face.get_node("Jaw").scale = Vector3(1.0 - 0.25 * stir, 0.92 + 0.25 * stir, 1.0)
	await t.wait(5.0)


## Everybody's stopped to look at him.
func stare() -> void:
	await _room()
	var waiter: CharacterBody3D = t.hire(Outfit.WAITER, Vector3(2.6, 0, -5.9), -90)
	var cook: CharacterBody3D = t.hire(Outfit.COOK, Vector3(2.6, 0, -9.1), -90)
	await t.settle(40)
	var eyes := Vector3(1.0, 1.4, -3.6)
	var turns := []
	for c in t.world.find_children("*", "Customer", true, false):
		if c.position.z < -6:
			c.set_process(false)
			c.set_process_internal(false)
			var to: Vector3 = c.to_local(eyes)
			turns.append([c, atan2(-to.x, -to.z)])
	for who in [waiter, cook]:
		who.get_node("Model").set_physics_process(false)
	await t.begin()
	var clock := [0.0]
	animate = func(delta: float) -> void:
		clock[0] += delta
		for i in turns.size():
			var c: Node3D = turns[i][0]
			var yaw: float = turns[i][1]
			# Right round, like owls, more or less together.
			var turned := smoothstep(0.0, 0.14, clock[0] - 0.22 - 0.03 * ((i * 3) % 5))
			c._body.rotation.y = yaw * 0.3 * turned
			c._head.rotation.y = yaw * 0.7 * turned
			c._head.rotation.x = lerpf(c._head.rotation.x, 0.0, turned)
		for pair in [[waiter, 0.45], [cook, 0.6]]:
			var model: Node3D = pair[0].get_node("Model")
			var to: Vector3 = model.to_local(eyes)
			model.head.rotation.y = atan2(-to.x, -to.z) * smoothstep(0.0, 0.14, clock[0] - pair[1])
	await t.wait(3.5)


# -- the words -----------------------------------------------------------------

## A cartoon of the whole town, crooked, for the words to go over. Everything's here at once
## and each card looks at a different bit of it.
func _collage() -> void:
	t.open_stage()
	var holder := WorldEnvironment.new()
	holder.name = "WorldEnvironment"
	holder.environment = t.grade(Environment.new())
	holder.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	holder.environment.tonemap_white = 6.0
	t.world.add_child(holder)
	sky(false)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	t.world.add_child(sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for spot in [[-34, 25, 4.0], [-8, 31, 3.2], [22, 27, 4.4], [48, 32, 3.6], [74, 26, 4.2], [100, 30, 3.6]]:
		var c := cloud(Vector3(spot[0], spot[1], -60), spot[2], rng)
		c.rotation = Vector3(0, PI, 0)
	# Rolling hills.
	var greens := [Color("#239063"), Color("#1ebc73"), Color("#91db69"), Color("#547e64")]
	var hills := [[-30, 24, 13, -34, 0], [4, 30, 10, -40, 1], [36, 24, 14, -34, 0], [66, 30, 11, -40, 1],
			[98, 26, 13, -34, 0], [-14, 26, 5.5, -16, 2], [22, 28, 4.5, -14, 2], [54, 28, 5.5, -16, 2], [86, 28, 5, -15, 2]]
	for h in hills:
		add(t.world, ball(18, 8), Vector3(h[0], -1.5, h[3]), paint(greens[h[4]]), Vector3(0, h[0], 0),
				Vector3(h[1] * 2, h[2] * 2, 24))
	add(t.world, box(Vector3(260, 1, 60)), Vector3(35, -0.5, 14), paint(greens[1]))
	add(t.world, box(Vector3(260, 0.04, 7)), Vector3(35, 0.02, 4), paint(Color("#3e3546")))
	for i in 60:
		add(t.world, box(Vector3(2, 0.02, 0.2)), Vector3(-80 + i * 4, 0.05, 4), paint(Color("#c7dcd0")))


## A block of flats or offices, drawn by hand and not quite straight.
func _tower(at: Vector3, size: Vector3, lean: float, wall: Color, glass: Color) -> void:
	var n := Node3D.new()
	t.world.add_child(n)
	n.position = at
	n.rotation_degrees = Vector3(0, 0, lean)
	add(n, box(size), Vector3(0, size.y / 2, 0), paint(wall))
	add(n, box(Vector3(size.x + 0.8, 0.7, size.z + 0.8)), Vector3(0, size.y, 0), paint(wall.darkened(0.25)))
	var columns := int(size.x / 1.9)
	var rows := int(size.y / 2.4) - 1
	for x in columns:
		for y in rows:
			var spot := Vector3((x - (columns - 1) / 2.0) * 1.8, 2.8 + y * 2.3, size.z / 2)
			add(n, box(Vector3(1.05, 1.4, 0.12)), spot, paint(wall.darkened(0.35)))
			add(n, box(Vector3(0.85, 1.2, 0.2)), spot, paint(glass))
	add(n, box(Vector3(1.6, 2.0, 0.2)), Vector3(0, 1.0, size.z / 2), paint(INK))


func _crane(at: Vector3, lean := 0.0) -> void:
	var n := Node3D.new()
	t.world.add_child(n)
	n.position = at
	n.rotation_degrees = Vector3(0, 0, lean)
	var steel := paint(Color("#fbb954"))
	for x in [-0.6, 0.6]:
		add(n, box(Vector3(0.25, 17, 0.25)), Vector3(x, 8.5, 0), steel)
	for i in 11:
		add(n, box(Vector3(0.18, 1.9, 0.18)), Vector3(0, 1 + i * 1.5, 0), steel, Vector3(0, 0, 40 if i % 2 else -40))
	add(n, box(Vector3(15, 0.3, 0.3)), Vector3(4, 17, 0), steel)
	add(n, box(Vector3(12, 0.2, 0.2)), Vector3(5, 18.3, 0), steel, Vector3(0, 0, -5))
	for i in 9:
		add(n, box(Vector3(0.15, 1.3, 0.15)), Vector3(-1 + i * 1.4, 17.6, 0), steel, Vector3(0, 0, 35 if i % 2 else -35))
	add(n, box(Vector3(2, 1.8, 1.4)), Vector3(-3, 16.6, 0), paint(Color("#625565")))
	add(n, box(Vector3(1.4, 1.6, 1.3)), Vector3(0, 15.6, 0.4), paint(Color("#8fd3ff")))
	add(n, box(Vector3(0.08, 5, 0.08)), Vector3(9, 14.5, 0), paint(INK))
	add(n, box(Vector3(2.6, 0.5, 0.5)), Vector3(9, 11.8, 0), paint(Color("#ae2334")), Vector3(0, 0, 8))


## The sign from the first game: there's nowhere to go in this town.
func _no_free_toilets(at: Vector3, size := 1.0, lean := -6.0) -> void:
	var n := Node3D.new()
	t.world.add_child(n)
	n.position = at
	n.rotation_degrees = Vector3(0, 0, lean)
	n.scale = Vector3.ONE * size
	add(n, box(Vector3(0.3, 9, 0.3)), Vector3(0, 0, -0.3), paint(Color("#625565")))
	var flat := Vector3(90, 0, 0)
	add(n, disc(3.0, 24, 0.2), Vector3(0, 6.5, 0), paint(Color("#ae2334")), flat)
	add(n, disc(2.45, 24, 0.24), Vector3(0, 6.5, 0), paint(Color("#ffffff")), flat)
	for line in [["FREE", 7.35], ["TOILETS", 5.75]]:
		var word := Label3D.new()
		word.text = line[0]
		word.font = load("res://assets/fonts/road_paint.ttf")
		word.font_size = 128
		word.pixel_size = 0.0085
		word.modulate = INK
		word.position = Vector3(0, line[1], 0.16)
		word.outline_size = 0
		n.add_child(word)
	add(n, box(Vector3(5.2, 0.5, 0.12)), Vector3(0, 6.5, 0.24), paint(Color("#ae2334")), Vector3(0, 0, -45))


## A hoarding with his face on.
func _wanted(at: Vector3, lean := 3.0) -> void:
	var n := Node3D.new()
	t.world.add_child(n)
	n.position = at
	n.rotation_degrees = Vector3(0, 0, lean)
	for x in [-3.0, 3.0]:
		add(n, box(Vector3(0.35, 9, 0.35)), Vector3(x, 3, -0.4), paint(Color("#625565")))
	add(n, box(Vector3(10.4, 6.8, 0.4)), Vector3(0, 8, -0.1), paint(INK))
	add(n, box(Vector3(10, 6.4, 0.4)), Vector3(0, 8, 0), paint(Color("#fdf5e6")))
	var word := Label3D.new()
	word.text = "WANTED"
	word.font = load("res://assets/fonts/road_paint.ttf")
	word.font_size = 160
	word.pixel_size = 0.0098
	word.outline_size = 0
	word.modulate = Color("#ae2334")
	word.position = Vector3(0, 10.1, 0.25)
	n.add_child(word)
	var him: Node3D = load("res://scenes/characters/player/player_model.tscn").instantiate()
	n.add_child(him)
	him.set_physics_process(false)
	him.rotation_degrees.y = 180
	him.scale = Vector3(5.9, 5.9, 0.9)
	him.position = Vector3(0, -0.45, 0.35)
	add(n, box(Vector3(10.6, 5.6, 0.5)), Vector3(0, 1.9, 0.4), paint(Color("#1ebc73")))
	him.get_node("LegL").visible = false
	him.get_node("LegR").visible = false
	# Only his head and shoulders are on the poster.
	him.get_node("Body/ArmR").visible = false
	him.get_node("Body/ArmL").visible = false
	shocked_face(him)


## The words themselves: white with a thick dark edge, as they were in the first game's trailer.
func _words(text: String, size := 210, rise := 0.0) -> void:
	var layer := CanvasLayer.new()
	t.world.add_child(layer)
	var screen: Vector2 = t.root.get_visible_rect().size
	var label := Label.new()
	label.text = text
	var style := LabelSettings.new()
	style.font = load("res://assets/fonts/road_paint.ttf")
	style.font_size = int(size * screen.y / 1080.0)
	style.font_color = Color.WHITE
	style.outline_color = INK
	style.outline_size = int(size * 0.3 * screen.y / 1080.0)
	style.line_spacing = -size * 0.04
	style.shadow_color = Color(INK, 0.9)
	style.shadow_offset = Vector2(0, size * 0.055) * screen.y / 1080.0
	style.shadow_size = style.outline_size
	label.label_settings = style
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = screen
	label.pivot_offset = screen / 2
	label.position.y = -rise * screen.y
	layer.add_child(label)
	var clock := [0.0]
	animate = func(delta: float) -> void:
		clock[0] += delta
		# They land with a bounce, then keep coming very slowly.
		var landing := clampf(clock[0] / 0.28, 0.0, 1.0)
		var bounce := 1.0 + 1.9 * pow(landing - 1.0, 3.0) + 0.9 * pow(landing - 1.0, 2.0)
		label.scale = Vector2.ONE * (maxf(bounce, 0.0) + 0.035 * clock[0])
	label.scale = Vector2.ZERO


func _card(text: String, size: int, rise: float, from: Vector3, at: Vector3, fov := 40.0) -> void:
	t.view(from, at, fov)
	await t.settle(8)
	await t.begin()
	_words(text, size, rise)
	t.move_view(from + Vector3(1.4, 0.25, -0.6), at + Vector3(1.6, 0.1, 0), fov, 3.5)
	await t.wait(3.5)


func card_title() -> void:
	_collage()
	_tower(Vector3(-15, -1, -8), Vector3(9, 24, 6), 14, Color("#9babb2"), Color("#30e1b9"))
	_tower(Vector3(-23, -1, -14), Vector3(8, 20, 6), -5, Color("#c32454"), Color("#8fd3ff"))
	_crane(Vector3(13, 0, -9), -3)
	_tower(Vector3(20, -1, -13), Vector3(10, 15, 6), 4, Color("#5b8a72"), Color("#cddf6c"))
	_no_free_toilets(Vector3(9.6, -2.3, 5), 0.95, -7)
	prop("exterior/tree_round", Vector3(-9, 0, -3), 0, null, 1.7)
	prop("exterior/tree_round", Vector3(5, 0, -5), 40, null, 1.5)
	prop("exterior/tree_blossom", Vector3(-3.5, 0, -4), 0, null, 1.5)
	prop("exterior/taxi", Vector3(-5, 0, 2.8), -90, null, 1.6)
	await _card("CAUGHT SHORT", 232, 0.1, Vector3(0, 3.6, 27), Vector3(0, 7.4, 0))


func card_sneak() -> void:
	_collage()
	_tower(Vector3(-6, -1, -10), Vector3(11, 17, 6), 3, Color("#7f708a"), Color("#8ff8e2"))
	_tower(Vector3(7, -1, -12), Vector3(9, 21, 6), -6, Color("#4d65b4"), Color("#fbff86"))
	# The staff, all looking the wrong way.
	var row := [Outfit.COOK, Outfit.BOSS, Outfit.WAITER, Outfit.NURSE]
	for i in row.size():
		var g := GuardModel.new()
		g.outfit = row[i]
		t.world.add_child(g)
		g.position = Vector3([-9.0, -3.4, 3.6, 9.2][i], -1.7, 11)
		g.scale = Vector3.ONE * 4.6
		g.rotation_degrees.y = [150, 195, 165, 210][i]
	await _card("SNEAK AROUND", 215, 0.25, Vector3(0, 4.4, 27), Vector3(0, 5.6, 0))


func card_keys() -> void:
	_collage()
	_tower(Vector3(14, -1, -8), Vector3(9, 24, 6), -15, Color("#9babb2"), Color("#30e1b9"))
	prop("exterior/pylon_diner", Vector3(-11, 0, 0), 180, null, 3.0)
	prop("exterior/tree_round", Vector3(-16, 0, -4), 0, null, 2.0)
	prop("exterior/tree_round", Vector3(-4.5, 0, -6), 60, null, 1.8)
	prop("exterior/tree_blossom", Vector3(4, 0, -4), 0, null, 1.8)
	var spots := [[-6.6, 1.2, 25], [0.2, 0.7, -15], [6.6, 1.3, 12]]
	var keys := []
	for i in 3:
		var n := Node3D.new()
		t.world.add_child(n)
		n.position = Vector3(spots[i][0], spots[i][1], 13)
		var key: Node3D = prop("diner/key_blank", Vector3.ZERO, 0, n, 9.0)
		n.rotation_degrees.z = spots[i][2]
		keys.append(n)
	await _card("FIND THE KEYS", 215, 0.22, Vector3(0, 4.2, 27), Vector3(0, 6.2, 0))


func card_bathroom() -> void:
	_collage()
	_crane(Vector3(-14, 0, -8), 4)
	_tower(Vector3(-7, -1, -12), Vector3(10, 14, 6), -3, Color("#5b8a72"), Color("#cddf6c"))
	_no_free_toilets(Vector3(-8.6, -2.2, 5), 0.95, 5)
	_wanted(Vector3(9.6, -5.0, 1), -4)
	prop("site/portaloo", Vector3(-1.5, 0, 6), 180, null, 2.4)
	prop("diner/toilet", Vector3(3.2, 0, 9), 200, null, 2.8)
	await _card("LOCATE\nTHE BATHROOM", 190, 0.2, Vector3(0, 4.2, 27), Vector3(0, 7.2, 0))


func card_disguises() -> void:
	_collage()
	_tower(Vector3(-13, -1, -10), Vector3(11, 15, 6), 5, Color("#c7dcd0"), Color("#4d9be6"))
	_tower(Vector3(15, -1, -11), Vector3(9, 19, 6), -8, Color("#ae2334"), Color("#fbb954"))
	prop("site/digger", Vector3(9, 0, -2), 60, null, 2.2)
	prop("hospital/ambulance", Vector3(-7, 0, 2.5), -90, null, 1.7)
	for i in 3:
		var him: Node3D = load("res://scenes/characters/player/player_model.tscn").instantiate()
		t.world.add_child(him)
		him.wear([Disguise.Kind.COAT, Disguise.Kind.SCRUBS, Disguise.Kind.PORTER][i])
		him._changing = 0.0
		him.position = Vector3([-7.0, 0.0, 7.0][i], -2.2, 12)
		him.scale = Vector3.ONE * 4.4
		him.rotation_degrees.y = [165, 180, 195][i]
	await _card("USE DISGUISES\nTO BLEND IN", 190, 0.22, Vector3(0, 4.4, 27), Vector3(0, 5.8, 0))


func card_lights() -> void:
	_collage()
	# The same town at night.
	var look: ProceduralSkyMaterial = t.world.get_node("WorldEnvironment").environment.sky.sky_material
	look.sky_top_color = Color("#17132b")
	look.sky_horizon_color = Color("#484a77")
	look.ground_horizon_color = Color("#484a77")
	t.world.get_node("WorldEnvironment").environment.ambient_light_color = Color("#323353") * 1.3
	for light in t.world.find_children("*", "DirectionalLight3D", true, false):
		light.light_color = Color("#8f8fd6")
		light.light_energy = 0.35
	for c in t.world.get_children():
		if c is Node3D and c.position.z == -60:
			c.visible = false
	_tower(Vector3(-13, -1, -8), Vector3(9, 20, 6), 9, Color("#625565"), Color("#fbff86"))
	_tower(Vector3(13, -1, -9), Vector3(10, 17, 6), -7, Color("#4d65b4"), Color("#fbff86"))
	_tower(Vector3(2, -1, -16), Vector3(9, 16, 6), 2, Color("#625565"), Color("#fbff86"))
	add(t.world, disc(3.2, 20, 0.1), Vector3(-1, 17.5, -55), paint(Color("#fbff86"), false), Vector3(90, 0, 0))
	for x in [-9.0, 9.0]:
		prop("exterior/street_lamp", Vector3(x, 0, 1), 0, null, 2.0)
	await _card("AND KILL THE LIGHTS\nFOR QUICK ESCAPES!", 172, 0.04, Vector3(0, 4.0, 27), Vector3(0, 6.6, 0))


# -- the game ------------------------------------------------------------------

## Past the waiter behind the counter, from the game's own camera.
func sneak_diner() -> void:
	await t.open_level("1_diner")
	var waiter: CharacterBody3D = t.node("Waiter")
	var cook: CharacterBody3D = t.node("Cook")
	t.send_home([waiter, cook])
	t.direct(waiter, Vector3(5.6, 0, -6.2), 90)
	t.direct(cook, Vector3(-5.5, 0, -11.2), -90)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-2.9, 0, -8.9), -90)
	t.view(Vector3(-3.4, 7.2, -4.2), Vector3(-2.2, 0, -8.6), 44)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(3.4, 7.8, -4.0), Vector3(3.2, 0, -8.6), 48, 3.6, 1)
	t.walk(waiter, [Vector3(-5.0, 0, -6.2)], 2.5)
	t.walk(cook, [Vector3(2.5, 0, -12.8)], 3.0)
	t.walk(p, [Vector3(5.4, 0, -8.9), Vector3(6.6, 0, -8.6), Vector3(7, 0, -9.3)], 3.4)
	await t.wait(3.6)


## Round the cubicles, with a guard and a camera on the other side of them.
func sneak_office() -> void:
	await t.open_level("7_call")
	t.send_home()
	var guard: CharacterBody3D = t.hire(Outfit.SECURITY, Vector3(-0.6, 0, -8.5), 90)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-11.0, 0, -12.9), -90)
	t.view(Vector3(-9.5, 12.5, -1.5), Vector3(-7.5, 0, -8.2), 42)
	await t.settle(30)
	await t.begin()
	t.move_view(Vector3(-0.5, 14.5, -1.0), Vector3(-1.5, 0, -8.6), 46, 3.6)
	t.walk(guard, [Vector3(-11, 0, -8.5)], 2.4)
	t.walk(p, [Vector3(0.2, 0, -12.9), Vector3(0.2, 0, -8)], 3.9)
	await t.wait(3.6)


## Round the island and out through the door, with the cook after him.
func chef_chase() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-5.0, 0, -12.9), 180)
	shocked_face(p.get_node("PlayerModel"))
	var cook: CharacterBody3D = t.hire(Outfit.COOK, Vector3(-5.0, 0, -14.3), 180)
	cook.can_see_player = true
	for key in t.world.find_children("*", "KeyPickup", true, false):
		key.visible = false
	t.view(Vector3(-0.9, 1.15, -13.9), Vector3(-5.0, 1.0, -12.2), 50)
	await t.settle(14)
	var way := [Vector3(-5.0, 0, -11.9), Vector3(-4.4, 0, -11.35), Vector3(0.5, 0, -11.35), Vector3(1, 0, -10.8), Vector3(1, 0, -8.9), Vector3(4, 0, -8.9)]
	t.walk(p, way, 3.9)
	t.walk(cook, way, 3.9)
	await t.begin()
	t.move_view(Vector3(2.4, 1.15, -13.8), Vector3(0.7, 1.0, -10.4), 50, 2.6)
	await t.wait(3.4)


## Along behind a wall that's hanging from a crane.
func sneak_crane() -> void:
	await t.open_level("14_crane")
	sky()
	var foreman: CharacterBody3D = t.node("Foreman")
	t.send_home([foreman])
	t.direct(foreman, Vector3(4.6, 0, -4.4), 90)
	var panel: Node3D = t.node("PanelFront")
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-7.2, 0, -7.3), -90)
	await t.settle(100)
	var x := panel.global_position.x
	p.global_position.x = x - 0.3
	foreman.global_position.x = x + 6.5
	t.view(Vector3(x - 3.6, 3.6, -11.6), Vector3(x + 0.9, 0.9, -5.4), 46)
	await t.begin()
	t.move_view(Vector3(x + 1.6, 3.4, -11.6), Vector3(x + 6.1, 0.9, -5.4), 46, 3.4)
	t.walk(p, [Vector3(x + 20, 0, -7.3)], 1.7)
	t.walk(foreman, [Vector3(x - 8, 0, -4.4)], 2.4)
	await t.wait(3.4)


## Under the dinosaur.
func sneak_museum() -> void:
	await t.open_level("19_dinosaur")
	sky()
	t.send_home()
	var watchman: CharacterBody3D = t.hire(Outfit.WATCHMAN, Vector3(5.6, 0, -9.6), 90)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-3.4, 0, -14.4), -90)
	t.view(Vector3(-3.6, 1.0, -7.9), Vector3(1.0, 1.9, -13), 58)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(-2.0, 0.8, -8.2), Vector3(1.6, 1.8, -13), 56, 3.8)
	t.walk(watchman, [Vector3(-6, 0, -9.6)], 2.1)
	t.walk(p, [Vector3(5.6, 0, -14.9)], 3.0)
	await t.wait(3.8)


func key_kitchen() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	var cook: CharacterBody3D = t.hire(Outfit.COOK, Vector3(2.6, 0, -11.3), 90)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-6.4, 0, -11.2), -90)
	t.view(Vector3(-4.7, 1.25, -14.3), Vector3(-2.9, 0.95, -12.3), 44)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(-4.3, 1.2, -14.1), Vector3(-2.9, 1.0, -12.3), 40, 3.4)
	# The cook comes back to where it was a moment too late.
	t.walk(cook, [Vector3(-2.2, 0, -11.35)], 1.75)
	await t.wait(0.5)
	t.walk(p, [Vector3(-3.7, 0, -11.45), Vector3(-3.0, 0, -11.9)], 4.2)
	await t.walked(p)
	await t.wait(0.3)
	t.walk(p, [Vector3(-3.6, 0, -11.3), Vector3(-8, 0, -11.0)], 4.6)
	await t.wait(1.9)


## Behind the boss's back.
func key_office() -> void:
	await t.open_level("6_startup")
	sky()
	t.send_home()
	var boss: CharacterBody3D = t.hire(Outfit.BOSS, Vector3(-3.2, 0, -9.0), 90)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-2.7, 0, -11.0), 90)
	t.view(Vector3(-4.4, 1.55, -14.7), Vector3(-5.9, 0.95, -11.5), 58)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(-5.0, 1.4, -14.6), Vector3(-6.4, 0.95, -11.5), 50, 3.6)
	t.walk(boss, [Vector3(-7.4, 0, -9.0)], 1.5)
	t.walk(p, [Vector3(-7.2, 0, -11.0), Vector3(-7.3, 0, -12.7)], 3.0)
	await t.walked(p)
	await t.wait(0.25)
	t.walk(p, [Vector3(-7.2, 0, -11.0), Vector3(-3, 0, -11.0)], 4.5)
	await t.wait(1.3)


## In at the red door, and there it is.
func restroom_door() -> void:
	await t.open_level("1_diner")
	sky()
	t.send_home()
	var door: Node3D = t.node("RestroomDoor")
	door.unlock()
	door.open_rate = 20.0
	door.push_lead_degrees = 60.0
	var p: CharacterBody3D = t.direct(t.player(), Vector3(7, 0, -5.2), 0)
	t.view(Vector3(7.0, 1.7, -3.6), Vector3(7, 1.1, -10), 52)
	await t.settle(40)
	await t.begin()
	t.walk(p, [Vector3(7, 0, -10.6), Vector3(5.3, 0, -12.0), Vector3(5.2, 0, -12.9)], 6.0)
	await t.wait(0.25)
	t.move_view(Vector3(6.95, 1.35, -11.2), Vector3(6.55, 0.6, -14.5), 48, 1.7, 1)
	await t.wait(2.2)


func portaloos() -> void:
	await t.open_level("14_crane")
	sky()
	t.send_home()
	var p: CharacterBody3D = t.direct(t.player(), Vector3(5.4, 0, -21.6), -90)
	t.view(Vector3(5.6, 2.4, -20.6), Vector3(9.6, 1.0, -24.2), 58)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(8.6, 1.4, -21.0), Vector3(9.0, 1.1, -24.2), 46, 1.7, 1)
	t.walk(p, [Vector3(8.7, 0, -22.2), Vector3(9, 0, -23.2)], 3.4)
	await t.wait(2.4)


## What everybody's here for, in white on the door.
func cubicle() -> void:
	await t.open_level("14_crane")
	sky()
	t.send_home()
	t.player().visible = false
	var loo: Node3D
	for n in t.world.find_children("*", "Node3D", true, false):
		if n.scene_file_path.ends_with("portaloo.tscn") and absf(n.global_position.x - 9.0) < 0.5:
			loo = n
	var white := paint(Color.WHITE, false)
	white.no_depth_test = true
	white.render_priority = 10
	var scene := Node3D.new()
	t.world.add_child(scene)
	scene.global_position = Vector3(8.93, 0.34, -23.5)
	scene.scale = Vector3.ONE * 0.8
	# Side on, facing right.
	var pan: Node3D = prop("diner/toilet", Vector3(0.02, 0, 0), -90, scene, 0.92)
	var him: Node3D = load("res://scenes/characters/player/player_model.tscn").instantiate()
	scene.add_child(him)
	him.set_physics_process(false)
	him.rotation_degrees.y = -90
	him.position = Vector3(0.0, -0.12, 0)
	var body: Node3D = him.get_node("Body")
	var head: Node3D = him.get_node("Body/Head")
	var legs := [him.get_node("LegL"), him.get_node("LegR")]
	var shins := []
	for leg in legs:
		leg.visible = false
		var shin := add(him, box(Vector3(0.1, 0.42, 0.12)), Vector3(0, 0.3, -0.36), white)
		add(shin, box(Vector3(0.1, 0.07, 0.2)), Vector3(0, -0.2, -0.07), white)
		shins.append(shin)
	add(him, box(Vector3(0.12, 0.15, 0.44)), Vector3(0, 0.5, -0.2), white)
	for arm in [him.get_node("Body/ArmL"), him.get_node("Body/ArmR")]:
		arm.rotation_degrees.x = 62
	add(body, box(Vector3(0.02, 0.4, 0.3)), body.to_local(him.to_global(Vector3(0, 1.0, -0.52))), white, Vector3(12, 0, 0))
	for mesh in scene.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = white
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.view(Vector3(9.0, 1.4, -20.6), Vector3(9.0, 1.12, -24.2), 38)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(9.0, 1.3, -20.9), Vector3(9.0, 1.05, -24.2), 36, 7.0)
	var rest := loo.position
	var body_rest := body.position
	var clock := [0.0]
	animate = func(delta: float) -> void:
		clock[0] += delta
		var now: float = clock[0]
		# Waiting, then trying, then done.
		var knees := (1.0 - smoothstep(1.2, 1.5, now))
		for i in 2:
			shins[i].position.y = 0.3 + 0.045 * knees * maxf(0.0, sin(now * 19.0 + PI * i))
		var strain := smoothstep(1.5, 3.1, now) * (1.0 - smoothstep(3.3, 3.36, now))
		var relief := smoothstep(3.75, 4.3, now)
		var hop := exp(-pow((now - 3.42) / 0.07, 2.0))
		him.position.x = sin(now * 74.0) * 0.016 * strain
		body.position = body_rest + Vector3(0, 0.09 * hop, 0)
		body.rotation_degrees.x = -16.0 * strain + 7.0 * relief
		head.rotation_degrees.x = -14.0 * strain + 16.0 * relief + sin(now * 60.0) * 4.0 * strain
		loo.position = rest + Vector3(sin(now * 67.0) * 0.012 * strain, 0.05 * hop, 0)
		loo.rotation_degrees.z = sin(now * 43.0) * 0.7 * strain
	await t.wait(7.0)


func disguise_change() -> void:
	await t.open_level("23_childrens")
	sky()
	t.send_home()
	var p: CharacterBody3D = t.direct(t.player(), Vector3(8.6, 0, -9.2), 90)
	t.view(Vector3(8.0, 1.5, -13.4), Vector3(5.4, 0.95, -11.0), 48)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(7.4, 1.35, -13.2), Vector3(5.2, 1.0, -11.1), 42, 2.6)
	t.walk(p, [Vector3(5.0, 0, -11.2)], 4.4)
	await t.walked(p)
	await t.wait(0.7)
	t.face(p, -50)
	await t.wait(1.2)


## Past a nurse, who thinks he's one too.
func disguise_pass() -> void:
	await t.open_level("23_childrens")
	sky()
	t.send_home()
	var nurse: CharacterBody3D = t.hire(Outfit.NURSE, Vector3(-3.0, 0, -12.6), 180)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(1.4, 0, -11.2), 90)
	p.wear(Disguise.Kind.SCRUBS)
	t.view(Vector3(-2.2, 1.3, -8.5), Vector3(-1.6, 1.05, -12), 50)
	await t.settle(60)
	await t.begin()
	t.move_view(Vector3(-4.2, 1.25, -8.6), Vector3(-3.8, 1.1, -12), 46, 3.8)
	t.walk(p, [Vector3(-9, 0, -11.2)], 2.3)
	await t.wait(0.8)
	nurse.get_node("Model").nod()
	await t.wait(3.7)


func lever() -> void:
	await t.open_level("19_dinosaur")
	t.send_home()
	var lights: LightSwitch = t.node("HallLights")
	for watch in [[Vector3(-13.6, 0, -11), -90, Vector3(-6, 0, -11)], [Vector3(-5.4, 0, -14), 90, Vector3(-12, 0, -14)]]:
		t.walk(t.hire(Outfit.WATCHMAN, watch[0], watch[1]), [watch[2]], 1.6)
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-12.6, 0, -5.4), -90)
	t.view(Vector3(-10.4, 6.4, -1.6), Vector3(-10.0, 0.2, -8.4), 46)
	await t.settle(20)
	await t.begin()
	t.move_view(Vector3(-10.1, 6.0, -2.2), Vector3(-9.8, 0.2, -8.6), 44, 2.8)
	t.walk(p, [Vector3(-10.0, 0, -7.15)], 3.8)
	await t.wait(1.0)
	lights.switch_off()
	await t.wait(1.8)


## Across the hall in the dark, between their torches.
func dark() -> void:
	await t.open_level("19_dinosaur")
	t.send_home()
	t.node("HallLights").switch_off()
	var beats := [
		[Vector3(-12.5, 0, -9.8), -90, [Vector3(-5, 0, -9.8)], 1.8],
		[Vector3(3.2, 0, -16.6), 90, [Vector3(-5, 0, -16.6)], 1.8],
		[Vector3(6.2, 0, -10.0), 180, [Vector3(6.2, 0, -14.8)], 1.6],
	]
	for beat in beats:
		t.walk(t.hire(Outfit.WATCHMAN, beat[0], beat[1]), beat[2], beat[3])
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-6.0, 0, -11.9), -90)
	t.view(Vector3(-6.5, 12.0, -5.2), Vector3(-5.0, 0, -12.6), 46)
	await t.settle(40)
	await t.begin()
	t.move_view(Vector3(-0.5, 11.5, -5.2), Vector3(0.5, 0, -12.8), 46, 4.4)
	t.walk(p, [Vector3(-3.6, 0, -11.2), Vector3(6.2, 0, -11.2)], 2.9)
	await t.wait(4.4)


# -- getting caught ------------------------------------------------------------

## Him and whoever's after him, seen from just ahead of him.
func _chase(level: String, crowd: Array, from: Vector3, to: Vector3, seconds: float, ahead := 3.4, side := 1.3, words := "") -> void:
	await t.open_level(level)
	sky()
	t.send_home()
	var way := (to - from).normalized()
	var across := way.cross(Vector3.UP)
	var facing := rad_to_deg(atan2(-way.x, -way.z))
	var speed := from.distance_to(to) / (seconds + 0.3)
	var p: CharacterBody3D = t.direct(t.player(), from, facing)
	shocked_face(p.get_node("PlayerModel"))
	t.walk(p, [to], speed)
	for i in crowd.size():
		var row := (i + 1) / 2
		var guard: CharacterBody3D = t.hire(crowd[i], from - way * (1.35 + row * 0.95)
				+ across * (0.0 if i == 0 else (1.0 if i % 2 else -1.0)), facing)
		guard.can_see_player = true
		t.walk(guard, [guard.global_position + to - from], speed)
	var eye := way * ahead + across * side + Vector3(0, 1.0, 0)
	var at := -way * 0.9 + Vector3(0, 1.15 if words.is_empty() else 1.75, 0)
	t.view(from + eye, from + at, 52)
	t.move_view(to + eye, to + at, 52, seconds + 0.3)
	await t.settle(14)
	await t.begin()
	if words:
		_words(words, 150, 0.24)
	await t.wait(seconds)


func chase_title() -> void:
	await _chase("5_grand", [Outfit.WAITER, Outfit.COOK, Outfit.WAITER, Outfit.WAITER, Outfit.COOK],
			Vector3(11, 0, -12), Vector3(-9.5, 0, -12), 4.2, 4.0, 0.7, "BUT DON'T GET CAUGHT\nON YOUR WAY OUT!")


func chase_boss() -> void:
	await _chase("7_call", [Outfit.BOSS], Vector3(-9.8, 0, -12.9), Vector3(-1.5, 0, -12.9), 1.3, 3.4, -0.6)


func chase_builder() -> void:
	await _chase("14_crane", [Outfit.FOREMAN, Outfit.BUILDER], Vector3(8.5, 0, -7.6), Vector3(-1.0, 0, -7.6), 1.3, 3.4, -1.3)


func chase_curator() -> void:
	await _chase("19_dinosaur", [Outfit.CURATOR, Outfit.WATCHMAN], Vector3(-11.0, 0, -9.6), Vector3(-1.5, 0, -9.6), 1.3)


func chase_nurse() -> void:
	await _chase("23_childrens", [Outfit.NURSE, Outfit.DOCTOR, Outfit.PORTER], Vector3(0.6, 0, -11.2), Vector3(-7.0, 0, -11.2), 1.3, 3.4, -1.3)


## The waiter gets him, past somebody's dinner.
func tackle() -> void:
	await t.open_level("5_grand")
	sky()
	t.send_home()
	for c in t.world.find_children("*", "Customer", true, false):
		c.free()
	var p: CharacterBody3D = t.direct(t.player(), Vector3(-7.0, 0, -7.6), -90)
	shocked_face(p.get_node("PlayerModel"))
	var waiter: CharacterBody3D = t.hire(Outfit.WAITER, Vector3(-9.4, 0, -7.6), -90)
	waiter.can_see_player = true
	# A table with a glass of red on it, right in front of us.
	var top := add(t.world, box(Vector3(1.5, 0.8, 0.6)), Vector3(0.35, 0.4, -5.6), paint(Color("#fdf5e6")))
	var glass := Node3D.new()
	t.world.add_child(glass)
	glass.position = Vector3(0.72, 0.8, -5.55)
	glass.scale = Vector3.ONE * 1.5
	var clear := paint(Color(0.85, 0.95, 1.0, 0.2))
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add(glass, disc(0.05, 12, 0.008), Vector3(0, 0.004, 0), clear)
	add(glass, disc(0.007, 6, 0.1), Vector3(0, 0.055, 0), clear)
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.045
	bowl.bottom_radius = 0.028
	bowl.height = 0.11
	bowl.radial_segments = 10
	add(glass, bowl, Vector3(0, 0.16, 0), clear)
	var wine := CylinderMesh.new()
	wine.top_radius = 0.036
	wine.bottom_radius = 0.026
	wine.height = 0.05
	wine.radial_segments = 10
	add(glass, wine, Vector3(0, 0.135, 0), paint(Color("#831c5d")))
	t.view(Vector3(0.2, 1.2, -3.6), Vector3(0.15, 0.95, -7.6), 46)
	await t.settle(20)
	await t.begin()
	t.walk(p, [Vector3(2, 0, -7.6)], 5.2)
	t.walk(waiter, [Vector3(-2.9, 0, -7.6)], 7.0)
	await t.walked(waiter)
	# He leaves the ground.
	var model: Node3D = waiter.get_node("Model")
	var his: Node3D = p.get_node("PlayerModel")
	model.set_physics_process(false)
	model.exclaim.visible = false
	model.arm_l.rotation_degrees = Vector3(170, 0, 0)
	model.arm_r.rotation_degrees = Vector3(170, 0, 0)
	model.leg_l.rotation_degrees = Vector3(-18, 0, 0)
	model.leg_r.rotation_degrees = Vector3(12, 0, 0)
	var from := waiter.global_position
	var clock := [0.0]
	var hit := [false]
	var him := [Vector3.ZERO]
	animate = func(delta: float) -> void:
		clock[0] += delta
		var now: float = clock[0]
		var flight := clampf(now / 0.62, 0.0, 1.0)
		waiter.global_position = from + Vector3(flight * 1.9 + smoothstep(0.62, 1.2, now) * 0.45,
				sin(minf(flight * 1.12, 1.0) * PI) * 0.55 + 0.3 * flight, 0)
		model.rotation_degrees.x = -82.0 * smoothstep(0.0, 0.3, now)
		if now > 0.44:
			if not hit[0]:
				hit[0] = true
				t.stop(p)
				his.set_physics_process(false)
				him[0] = p.global_position
				t.shake(0.09, 0.7)
			var fall := smoothstep(0.44, 0.7, now)
			p.global_position = him[0] + Vector3(0.6 * smoothstep(0.44, 1.1, now), 0.16 * fall + 0.35 * sin(fall * PI), 0)
			his.rotation_degrees.x = -86.0 * fall
			his.get_node("Body/ArmL").rotation_degrees.x = 160.0 * fall
			his.get_node("Body/ArmR").rotation_degrees.x = 140.0 * fall
			# The table takes it badly.
			var wobble := exp(-(now - 0.62) * 3.0) * smoothstep(0.6, 0.64, now)
			top.position.y = 0.4 + 0.02 * wobble * absf(sin(now * 30.0))
			var tip := smoothstep(1.0, 1.45, now)
			glass.rotation_degrees.z = 14.0 * wobble * sin(now * 21.0) - 88.0 * tip * tip
			glass.position.y = 0.8 + 0.05 * tip + 0.05 * wobble * absf(sin(now * 15.0))
	await t.wait(2.4)


# -- the end -------------------------------------------------------------------

func _fly(level: String, from: Vector3, to: Vector3, at := Vector3(0, 0, -11), night := false) -> void:
	await t.open_level(level)
	sky(not night, night)
	t.player().visible = false
	t.view(from, at, 41)
	await t.settle(30)
	await t.begin()
	t.move_view(to, at, 39, 2.4)
	await t.wait(2.4)


func fly_restaurant() -> void:
	await _fly("5_grand", Vector3(-19, 15, 13), Vector3(-8, 14, 15))


func fly_office() -> void:
	await _fly("10_executive", Vector3(19, 16, 13), Vector3(9, 14, 15))


func fly_site() -> void:
	await _fly("15_high", Vector3(-20, 14, 12), Vector3(-9, 16, 14))


func fly_museum() -> void:
	await _fly("20_national", Vector3(20, 14, 12), Vector3(9, 16, 14), Vector3(0, 0, -11), true)


func fly_hospital() -> void:
	await _fly("25_general", Vector3(-14, 11, 14), Vector3(0, 21, 20))


## His face in a ring. Just when he thought he was finished...
func badge() -> void:
	t.open_stage()
	var holder := WorldEnvironment.new()
	holder.environment = Environment.new()
	holder.environment.background_mode = Environment.BG_COLOR
	holder.environment.background_color = Color.WHITE
	holder.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	holder.environment.ambient_light_color = Color(0.62, 0.62, 0.7)
	t.world.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 215, 0)
	sun.light_energy = 0.9
	t.world.add_child(sun)
	var him: Node3D = load("res://scenes/characters/player/player_model.tscn").instantiate()
	t.world.add_child(him)
	him.set_physics_process(false)
	add(t.world, disc(0.7, 48, 0.02), Vector3(0, 1.386, 0.6), paint(Color("#4d9be6") * 0.8, false), Vector3(90, 0, 0))
	# A sheet of white with a hole in it, so that the ring cuts him off.
	var sheet := CSGCombiner3D.new()
	t.world.add_child(sheet)
	sheet.position = Vector3(0, 1.33, -0.6)
	var page := CSGBox3D.new()
	page.size = Vector3(8, 6, 0.02)
	page.material = paint(Color.WHITE, false)
	sheet.add_child(page)
	var hole := CSGCylinder3D.new()
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	hole.radius = 0.4
	hole.height = 1
	hole.sides = 48
	hole.rotation_degrees.x = 90
	hole.material = page.material
	sheet.add_child(hole)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.385
	ring.outer_radius = 0.435
	ring.rings = 48
	add(t.world, ring, Vector3(0, 1.33, -0.62), paint(INK * 0.55, false), Vector3(90, 0, 0), Vector3(1, 0.2, 1))
	var layer := CanvasLayer.new()
	t.world.add_child(layer)
	var screen: Vector2 = t.root.get_visible_rect().size
	var label := Label.new()
	label.text = "CAUGHT SHORT"
	var style := LabelSettings.new()
	style.font = load("res://assets/fonts/road_paint.ttf")
	style.font_size = int(120 * screen.y / 1080.0)
	style.font_color = INK
	label.label_settings = style
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(screen.x, 200)
	label.position.y = screen.y * 0.79
	layer.add_child(label)
	var face := shocked_face(him)
	face.visible = false
	var head: Node3D = him.get_node("Body/Head")
	t.view(Vector3(0, 1.2, -3.4), Vector3(0, 1.2, 0), 26)
	await t.settle(8)
	await t.begin()
	var clock := [0.0]
	animate = func(delta: float) -> void:
		clock[0] += delta
		var now: float = clock[0]
		# At peace, for once. Then his stomach has something to say.
		var again := smoothstep(3.0, 3.06, now)
		var stir := exp(-pow((now - 3.5) / 0.4, 2.0))
		face.visible = again > 0.5
		head.rotation_degrees = Vector3(sin(now * 1.6) * 2.0, sin(now * 1.1) * 7.0, sin(now * 1.6) * 3.0) * (1.0 - again)
		him.position.x = sin(now * 63.0) * 0.008 * stir
		him.position.y = -0.02 * stir
		# And he's off.
		var gone := maxf(0.0, now - 4.35)
		if gone > 0.0:
			him.position.x = -6.0 * gone * gone - 1.2 * gone
			him.rotation_degrees.y = 70.0 * smoothstep(0.0, 0.12, gone)
	await t.wait(6.0)

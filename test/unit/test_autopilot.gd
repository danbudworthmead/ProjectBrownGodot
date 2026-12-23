extends GutTest
## The Autopilot cheat: it works the walk keys only while it's on, and its runs don't count.

const DINER := "res://scenes/worlds/levels/1_diner_world.tscn"
const SPARE := "user://test_pilot_brain.json"
const RIGHT := 3


func before_each() -> void:
	Cheats.clear()


func after_each() -> void:
	PilotHands.let_go()
	Cheats.clear()


func after_all() -> void:
	if FileAccess.file_exists(SPARE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SPARE))


## A network of one layer that adds up its first `count` inputs for the choice `best`.
func _brain(best: int, count := 0, inputs := PilotSenses.SIZE) -> PilotBrain:
	var weights := PackedFloat32Array()
	weights.resize(inputs * 9)
	for i in count:
		weights[best * inputs + i] = 1.0
	var biases := PackedFloat32Array()
	biases.resize(9)
	biases[best] = 0.5
	var mean := PackedFloat32Array()
	mean.resize(inputs)
	var spread := mean.duplicate()
	spread.fill(1.0)
	var text := func(numbers: PackedFloat32Array) -> String: return Marshalls.raw_to_base64(numbers.to_byte_array())
	var file := FileAccess.open(SPARE, FileAccess.WRITE)
	file.store_string(JSON.stringify({inputs = inputs, temperature = 0.0, mean = text.call(mean), spread = text.call(spread),
			layers = [{inputs = inputs, outputs = 9, weights = text.call(weights), biases = text.call(biases)}]}))
	file.close()
	return PilotBrain.new(SPARE)


func _diner() -> World:
	var level: World = load(DINER).instantiate()
	for screen in ["GameOverScreen", "WinScreen", "PauseMenu", "CheatMenu"]:
		level.get_node(screen).pause_game = false
	add_child_autofree(level)
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	return level


func test_hands_press_the_keys_for_each_way() -> void:
	for i in PilotSenses.WAYS.size():
		PilotHands.walk(i + 1)
		var held := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
		var way := PilotSenses.WAYS[i]
		assert_almost_eq(held, Vector2(way.x, way.z), Vector2(0.01, 0.01), "way %d" % i)
	PilotHands.walk(0)
	assert_eq(Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down"), Vector2.ZERO)


func test_brain_adds_up_its_inputs() -> void:
	var senses := PackedFloat32Array()
	senses.resize(PilotSenses.SIZE)
	senses[0] = 1.0
	senses[4] = 2.0
	senses[6] = 40.0  # past the count, so it doesn't matter
	var brain := _brain(RIGHT, 5)
	assert_true(brain.is_loaded)
	assert_almost_eq(brain.think(senses)[RIGHT], 3.5, 0.0001)
	assert_eq(brain.choose(senses), RIGHT)


func test_brain_turns_down_a_file_that_doesnt_fit() -> void:
	assert_false(_brain(RIGHT, 0, 12).is_loaded)
	assert_false(PilotBrain.new("user://no_such_brain.json").is_loaded)


func test_does_nothing_until_its_switched_on() -> void:
	var level := _diner()
	level.get_node("Autopilot").brain = _brain(RIGHT)
	await wait_physics_frames(20)
	assert_false(level.get_node("Autopilot").is_driving)
	assert_false(Input.is_action_pressed("walk_right"))
	assert_false(level.cheated)


func test_drives_while_its_on_and_lets_go_after() -> void:
	var level := _diner()
	var pilot: Autopilot = level.get_node("Autopilot")
	pilot.brain = _brain(RIGHT)
	Cheats.switch(Cheats.AUTOPILOT)
	await wait_physics_frames(30)
	assert_true(pilot.is_driving)
	assert_true(Input.is_action_pressed("walk_right"))
	assert_gt(level.player.global_position.x, 0.5, "he's on his way")
	assert_true(level.cheated, "so the time isn't saved")
	Cheats.switch(Cheats.AUTOPILOT)
	await wait_physics_frames(3)
	assert_false(pilot.is_driving)
	assert_false(Input.is_action_pressed("walk_right"))


## The network can only keep out of sight if it's told the truth about who can see it.
func test_knows_when_a_guard_can_see_him() -> void:
	var level := _diner()
	await wait_physics_frames(3)
	var map := PilotMap.new()
	assert_true(map.build(level))
	var senses := PilotSenses.new(level, map)
	var guards := get_tree().get_nodes_in_group(World.GUARD_GROUP)
	for guard in guards:
		guard.catch_distance = 0.0
	seed(7)
	var agreed := 0
	var seen := 0
	const SPOTS := 60
	for i in SPOTS:
		var guard: Node3D = guards[i % guards.size()]
		var cell := -1
		while cell < 0:
			cell = map.cell_at(guard.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
		level.player.global_position = map.place_of(cell)
		await wait_physics_frames(4)
		var is_seen: bool = guard.can_see_player
		seen += int(is_seen)
		agreed += int(senses._would_see(guard, level.player.global_position) == is_seen)
	assert_between(seen, 10, SPOTS - 10, "some in sight and some not")
	assert_gt(float(agreed), SPOTS * 0.9, "%d of %d agree" % [agreed, SPOTS])


## Walls that move are in the last of its senses: a flag, then where it is and which way it's going.
func test_sees_the_walls_that_move() -> void:
	var wall: MovingPlatform = load("res://scenes/interactables/crane_panel.tscn").instantiate()
	wall.stops = PackedVector3Array([Vector3.ZERO, Vector3(4, 0, 0)])
	wall.wait_time = 0.0
	wall.head_start = 1.25
	wall.position = Vector3(0, 0, 4)
	var level: World = load(DINER).instantiate()
	level.add_child(wall)
	add_child_autofree(level)
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	await wait_physics_frames(3)
	var map := PilotMap.new()
	assert_true(map.build(level))
	var senses := PilotSenses.new(level, map)
	var seen := senses.look().slice(-20)
	assert_eq(seen[0], 1.0)
	var to := wall.global_position - level.player.global_position
	assert_almost_eq(Vector2(seen[1], seen[2]) * 5.0, Vector2(to.x, to.z), Vector2(0.01, 0.01))
	assert_almost_eq(Vector2(seen[3], seen[4]) * 2.0, Vector2(2, 0), Vector2(0.01, 0.01), "4 m long, across the screen")
	assert_gt(seen[5], 0.5, "going right")
	assert_almost_eq(seen[6], 0.0, 0.01)
	assert_eq(seen[7], 0.0, "with nothing in its way")
	assert_eq(seen.slice(10), PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), "there's only the one")

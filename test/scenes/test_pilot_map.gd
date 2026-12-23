extends GutTest
## The autopilot (scenes/ai/) can work out every campaign level by itself: which keys to get,
## in what order, and the way to them, the Goal and back to Start. And what it sees fits the
## network it was trained with.

var level: World


func _enter(path: String) -> void:
	level = load(path).instantiate()
	# Old texture UIDs in the shared scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	for screen in ["GameOverScreen", "WinScreen", "PauseMenu", "CheatMenu"]:
		level.get_node(screen).pause_game = false
	add_child_autofree(level)
	await wait_physics_frames(3)


func test_finds_a_way_through(i = use_parameters(range(MainMenu.LEVELS.size()))) -> void:
	await _enter(MainMenu.LEVELS[i].scene)
	var map := PilotMap.new()
	assert_true(map.build(level), "%s can be finished" % MainMenu.LEVELS[i].name)
	var kinds := map.objectives.map(func(objective): return objective.kind)
	assert_eq(kinds.slice(-2), [PilotMap.Kind.GOAL, PilotMap.Kind.START])
	assert_eq(kinds.count(PilotMap.Kind.KEY), kinds.size() - 2, "everything before the Goal is a key")
	assert_gt(kinds.size(), 2, "the restroom is locked, so there's a key to get")
	for objective in map.objectives:
		assert_between(objective.length / PilotMap.COST_PER_METRE, 1.0, 100.0, "a sensible way to %s" % objective.node)

	var senses := PilotSenses.new(level, map)
	assert_eq(senses.get_objective(), 0)
	assert_eq(senses.get_left_to_go(), map.total)
	var seen := senses.look()
	assert_eq(seen.size(), PilotSenses.SIZE)
	for number in seen:
		if not is_finite(number) or absf(number) > 3.0:
			fail_test("sees %f" % number)
			break

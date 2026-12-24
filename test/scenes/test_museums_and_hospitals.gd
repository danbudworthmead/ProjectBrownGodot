extends GutTest
## The light switches in levels 16 to 20 and 25, the uniforms in levels 21 to 25, and the
## sentries who make them worth having.

const LEVEL := "res://scenes/worlds/levels/%s_world.tscn"
const MUSEUMS := ["16_toy_museum", "17_art_gallery", "18_maritime_museum", "19_dinosaur_hall", "20_national_museum"]
const HOSPITALS := ["21_health_centre", "22_dental_practice", "23_childrens_ward", "24_accident_emergency",
	"25_general_hospital"]
const WITH_LIGHTS := MUSEUMS + ["25_general_hospital"]
const LAYER_ENVIRONMENT := 1
## Doors and gaps are 2 m of wall, and a sentry looks up to 5 m ahead.
const SIGHT := 5.3

var level: Node3D


func _load(level_name: String) -> void:
	level = load(LEVEL % level_name).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	add_child_autofree(level)
	level.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
	for guard in _guards():
		guard.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)


func _find(test: Callable) -> Array[Node]:
	return level.find_children("*", "", true, false).filter(test)


func _guards() -> Array[Node]:
	return _find(func(node): return node.is_in_group("guards"))


func _sentries() -> Array[Node]:
	return _guards().filter(func(guard): return guard.patrol_path.get_child_count() == 1)


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


## Whether a place is free for the player to stand in.
func _is_clear(at: Vector3) -> bool:
	var player: CharacterBody3D = level.get_node("Player")
	var params := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.5
	params.shape = capsule
	params.transform = Transform3D(Basis(), Vector3(at.x, 0.85, at.z))
	params.collision_mask = player.collision_mask & ~(1 << 2)
	params.exclude = [player.get_rid()]
	return level.get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


func _is_on_a_wall(thing: Node3D) -> bool:
	var front := thing.global_position + Vector3(0, 1.2, 0)
	var out := -thing.global_basis.z
	return not level.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(front + out * 0.6, front - out * 0.05, LAYER_ENVIRONMENT)).is_empty()


func _levers() -> Array[Node]:
	return _find(func(node): return node is LightSwitch)


func test_levers_are_on_walls_and_can_be_reached(level_name = use_parameters(WITH_LIGHTS)) -> void:
	await _load(level_name)
	assert_gt(_levers().size(), 0)
	for lever: LightSwitch in _levers():
		assert_true(_is_on_a_wall(lever), "%s: %s is on a wall" % [level_name, lever.name])
		assert_true(_is_clear(lever.stand()), "%s: %s has room in front of it" % [level_name, lever.name])


## Whoever comes to put the lights on walks up to the lever, so there has to be one outside.
func test_each_lever_lights_whole_rooms(level_name = use_parameters(WITH_LIGHTS)) -> void:
	await _load(level_name)
	var floors := level.get_node("Environment/Ground").get_children().filter(
			func(node): return node is MeshInstance3D and str(node.name).ends_with("Floor")).map(
			func(node):
				var size: Vector2 = node.mesh.size
				return Rect2(_flat(node.global_position) - size / 2, size))
	for lever: LightSwitch in _levers():
		assert_gt(lever.rooms.size(), 0)
		for room in lever.rooms:
			assert_true(floors.any(func(rect): return rect.is_equal_approx(room)), "%s: %s" % [level_name, lever.name])
			assert_true([lever, lever.twin].any(func(way_in): return way_in and not room.grow(-0.2).has_point(_flat(way_in.stand()))),
					"%s: %s, or its twin, is outside it" % [level_name, lever.name])
		if lever.twin:
			assert_eq(lever.twin.twin, lever)
			assert_eq(lever.twin.rooms, lever.rooms)


## Behind every door a sentry watches there's a lever for the lights in front of it, so that
## nobody is shut in when they come back on.
func test_nobody_is_trapped_by_a_sentry(level_name = use_parameters(WITH_LIGHTS)) -> void:
	await _load(level_name)
	for guard in _sentries():
		var here := _flat(guard.global_position)
		var dark := _levers().filter(func(lever): return lever.rooms.any(func(room): return room.has_point(here)))
		if level_name in HOSPITALS and dark.is_empty():
			continue  # he can be fooled instead
		assert_eq(dark.size(), 2, "%s: %s's lights have a lever each side" % [level_name, guard.name])


## The gadgets have to matter: in the light a sentry sees the way he's watching, and in the dark
## he doesn't.
func test_the_dark_hides_what_a_sentry_watches(level_name = use_parameters(WITH_LIGHTS)) -> void:
	await _load(level_name)
	var checked := 0
	for guard in _sentries():
		var here := _flat(guard.global_position)
		var levers := _levers().filter(func(lever): return lever.rooms.any(func(room): return room.has_point(here)))
		if levers.is_empty():
			continue
		checked += 1
		var watched: Vector3 = guard.global_position - guard.global_basis.z * (SIGHT - 1.3)
		assert_true(guard.can_make_out(watched), "%s: %s" % [level_name, guard.name])
		levers[0].switch_off()
		assert_false(guard.can_make_out(watched), "%s: %s" % [level_name, guard.name])
		levers[0].switch_on()
	assert_gt(checked, 0, "%s has a sentry in the dark" % level_name)


func test_rails_are_on_walls_and_can_be_reached(level_name = use_parameters(HOSPITALS)) -> void:
	await _load(level_name)
	var outfits := _guards().map(func(guard): return guard.outfit)
	var rails := _find(func(node): return node is Disguise)
	assert_gt(rails.size(), 0)
	for rail: Disguise in rails:
		var what := "%s: %s" % [level_name, rail.name]
		assert_true(_is_on_a_wall(rail), "%s is on a wall" % what)
		assert_true(_is_clear(rail.global_position - rail.global_basis.z * 0.9), "%s has room in front of it" % what)
		assert_true(Disguise.FOOLS[rail.kind] in outfits, "%s fools somebody here" % what)


func test_theres_a_uniform_for_every_sentry(level_name = use_parameters(HOSPITALS)) -> void:
	await _load(level_name)
	var kinds := _find(func(node): return node is Disguise).map(func(rail): return rail.kind)
	assert_gt(_sentries().size(), 0)
	for guard in _sentries():
		if guard.outfit != GuardModel.Outfit.SECURITY:
			assert_true(kinds.any(func(kind): return Disguise.fools(kind, guard.outfit)), "%s: %s" % [level_name, guard.name])


## The museums are dark outside, so the light from the open windows still has to show.
func test_the_night_stays_outside(level_name = use_parameters(MUSEUMS)) -> void:
	await _load(level_name)
	var shades := level.get_node("Exterior/Night").get_children()
	assert_eq(shades.size(), 4)
	var goal := _flat(level.get_node("Goal").global_position)
	for shade: Decal in shades:
		var size := Vector2(shade.size.x, shade.size.z)
		assert_false(Rect2(_flat(shade.global_position) - size / 2, size).has_point(goal))


## A shade that ends on the face of a wall covers it in flickering specks.
func test_the_night_keeps_off_the_walls(level_name = use_parameters(MUSEUMS)) -> void:
	await _load(level_name)
	var building := AABB()
	for wall in level.get_node("Environment/OuterWalls").get_children():
		if wall is MeshInstance3D and wall.name.begins_with("WallStraight"):
			var box: AABB = wall.global_transform * wall.get_aabb()
			building = box if building.size == Vector3.ZERO else building.merge(box)
	assert_gt(building.size.x, 10.0)
	for shade: Decal in level.get_node("Exterior/Night").get_children():
		var night := shade.global_transform * AABB(-shade.size / 2, shade.size)
		assert_false(building.grow(0.01).intersects(night), "%s: %s" % [level_name, shade.name])

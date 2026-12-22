extends GutTest
## The people and the cameras in levels 6 to 10, and the cameras in levels 15 and 20. The workers are
## scenery on real chairs, and the cameras are on walls, watch the rooms they're in, and leave
## the player alone where he starts and where he's safe.

const LEVEL := "res://scenes/worlds/levels/%s.tscn"
const OFFICES := [
	"6_startup_office_world",
	"7_call_centre_world",
	"8_law_firm_world",
	"9_headquarters_world",
	"10_executive_tower_world",
]
const WITH_CAMERAS := OFFICES + ["15_high_rise_world", "20_national_museum_world"]
const CHAIR := "res://scenes/props/office/office_chair.tscn"
const LAYER_ENVIRONMENT := 1

var level: Node3D


func _load(level_name: String) -> void:
	level = load(LEVEL % level_name).instantiate()
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	add_child_autofree(level)
	for guard in level.find_children("*", "CharacterBody3D", true, false):
		guard.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)


func _find(test: Callable) -> Array[Node]:
	return level.find_children("*", "", true, false).filter(test)


func _flat(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func test_workers_are_scenery_on_chairs_of_their_own(level_name = use_parameters(OFFICES)) -> void:
	await _load(level_name)
	var workers := _find(func(node): return node is Worker)
	var chairs := _find(func(node): return node.scene_file_path == CHAIR)
	assert_gt(workers.size(), 2, "%s has people in it" % level_name)
	for worker in workers:
		var what := "%s: %s" % [level_name, worker.name]
		assert_false(level.get_node("Environment").is_ancestor_of(worker), "%s would be in the navmesh" % what)
		assert_eq(worker.find_children("*", "CollisionObject3D", true, false), [], "%s collides" % what)
		var here := chairs.filter(func(chair): return _flat(chair).distance_to(_flat(worker)) < 0.3)
		assert_eq(here.size(), 1, "%s is on a chair" % what)
		for other in workers:
			if other != worker:
				assert_gt(_flat(worker).distance_to(_flat(other)), 0.6, "%s is on %s's lap" % [what, other.name])


func test_cameras_are_on_walls_and_look_into_the_room(level_name = use_parameters(WITH_CAMERAS)) -> void:
	await _load(level_name)
	var space := level.get_world_3d().direct_space_state
	var cameras := _find(func(node): return node is SecurityCamera)
	assert_gt(cameras.size(), 0, "%s has a camera" % level_name)
	for camera in cameras:
		var what := "%s: %s" % [level_name, camera.name]
		var ahead: Vector3 = -camera.global_basis.z
		var eye: Vector3 = camera.global_position + Vector3(0, SecurityCamera.SIGHT_HEIGHT, 0)
		var behind := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye + ahead * 0.6, eye - ahead * 0.4,
				LAYER_ENVIRONMENT))
		assert_false(behind.is_empty(), "%s has a wall behind it" % what)
		var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye + ahead * 0.3, eye + ahead * 1.5,
				LAYER_ENVIRONMENT))
		assert_true(blocked.is_empty(), "%s has its nose against something" % what)


func test_cameras_never_see_the_player_where_he_starts_or_is_safe(level_name = use_parameters(WITH_CAMERAS)) -> void:
	await _load(level_name)
	var player: Node3D = level.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var goal: Node3D = level.get_node("Goal")
	for camera in _find(func(node): return node is SecurityCamera):
		camera.process_mode = Node.PROCESS_MODE_DISABLED
		for at in [Vector3.ZERO, goal.global_position]:
			player.global_position = Vector3(at.x, 0, at.z)
			await wait_physics_frames(1)
			for step in 9:
				camera.angle = lerpf(-camera.sweep_degrees, camera.sweep_degrees, step / 8.0)
				assert_false(camera.can_see(player), "%s: %s sees him at %s" % [level_name, camera.name, at])


## Turning the cameras off is part of an office: every desk that does it has cameras to turn off.
func test_every_switch_turns_its_cameras_off(level_name = use_parameters(WITH_CAMERAS)) -> void:
	await _load(level_name)
	for desk in _find(func(node): return node is CameraSwitch):
		assert_gt(desk.cameras.size(), 0, "%s: %s has cameras" % [level_name, desk.name])
		desk.switch_off()
		for camera in desk.cameras:
			assert_eq(camera.state, SecurityCamera.State.OFF, "%s: %s" % [level_name, camera.name])
	pass_test("no switch, or they all work")

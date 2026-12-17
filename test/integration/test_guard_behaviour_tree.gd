extends GutTest
## The full guard scene with its behaviour tree, on a baked navmesh:
## patrol, chase, then search the last known location and go back to patrol.

const GuardScene := preload("res://scenes/characters/guard/guard.tscn")
const KEY := "last_known_player_location"

var guard: CharacterBody3D
var tree: Node
var player: Node3D


func before_each() -> void:
	autofree(TestWorldBuilder.make_nav_floor(self))

	var path := TestWorldBuilder.make_patrol_path(
		[Vector3(4, 0, 0), Vector3(4, 0, 4), Vector3(0, 0, 4)])
	add_child_autofree(path)

	guard = GuardScene.instantiate()
	guard.patrol_path = path
	guard.position = Vector3(0, 0, 0.5)
	add_child_autofree(guard)
	tree = guard.get_node("BeehaveTree")

	player = add_child_autofree(Node3D.new())
	# Wait for the navigation map to sync with the baked region.
	await wait_physics_frames(3)


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func test_patrols_to_first_waypoint_when_player_unseen() -> void:
	await wait_physics_frames(5)
	assert_almost_eq(_flat(guard.agent.target_position), Vector2(4, 0), Vector2.ONE * 0.01)


func test_walks_the_patrol_route() -> void:
	await wait_until(func(): return guard.patrol_path_index >= 2, 8.0)
	assert_gte(guard.patrol_path_index, 2, "guard should have passed two waypoints")


func test_chases_visible_player() -> void:
	player.global_position = Vector3(-3, 1, 0)
	guard._on_vision_area_body_entered(player)
	await wait_physics_frames(10)

	assert_true(guard.can_see_player)
	assert_almost_eq(_flat(guard.agent.target_position), Vector2(-3, 0), Vector2.ONE * 0.01)
	assert_almost_eq(tree.blackboard.get_value(KEY), player.global_position, Vector3.ONE * 0.01)


func test_searches_last_known_location_after_losing_player() -> void:
	player.global_position = Vector3(-3, 1, 0)
	guard._on_vision_area_body_entered(player)
	await wait_physics_frames(10)

	guard._on_vision_area_body_exited(player)
	player.global_position = Vector3(10, 1, 10)
	await wait_physics_frames(5)

	assert_false(guard.can_see_player)
	assert_true(tree.blackboard.has_value(KEY), "should still remember where the player was")
	assert_almost_eq(_flat(guard.agent.target_position), Vector2(-3, 0), Vector2.ONE * 0.01)


func test_returns_to_patrol_after_search() -> void:
	player.global_position = Vector3(-3, 1, 0)
	guard._on_vision_area_body_entered(player)
	await wait_physics_frames(10)
	guard._on_vision_area_body_exited(player)

	# Either reaching the spot or the 2.4 s give-up timer ends the search.
	await wait_until(func(): return not tree.blackboard.has_value(KEY), 6.0)
	assert_false(tree.blackboard.has_value(KEY), "search should end and forget the location")
	await wait_physics_frames(5)
	var waypoint: Node3D = guard.patrol_path.get_child(guard.patrol_path_index % 3)
	assert_almost_eq(_flat(guard.agent.target_position), _flat(waypoint.global_position), Vector2.ONE * 0.01)

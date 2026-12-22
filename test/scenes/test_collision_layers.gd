extends GutTest
## Physics layers and masks that gameplay depends on. Layer numbers are the
## 1-based names from project.godot (see TestWorldBuilder.LAYER_*).

const L := preload("res://test/helpers/world_builder.gd")


func _instance(path: String) -> Node:
	return autofree(load(path).instantiate())


func test_layer_names_match_project_settings() -> void:
	var expected := {
		L.LAYER_ENVIRONMENT: "Environment", L.LAYER_PLAYER: "Player", L.LAYER_ENEMY: "Enemy",
		L.LAYER_AREA: "Area", L.LAYER_INTERACTABLE: "Interactable", L.LAYER_SAFEZONE: "Safezone",
		L.LAYER_DOOR: "Door", L.LAYER_DOOR_FRAME: "DoorFrame",
		L.LAYER_GUARD_BARRIER: "GuardBarrier",
	}
	for layer in expected:
		assert_eq(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % layer), expected[layer])


func test_player_layers() -> void:
	var player: CharacterBody3D = _instance("res://scenes/characters/player/player.tscn")
	assert_true(player.get_collision_layer_value(L.LAYER_PLAYER), "player is on the Player layer")
	assert_true(player.get_collision_mask_value(L.LAYER_ENVIRONMENT), "player collides with walls")
	assert_false(player.get_collision_mask_value(L.LAYER_SAFEZONE), "player walks into safe zones")
	assert_false(player.get_collision_mask_value(L.LAYER_GUARD_BARRIER), "nothing keeps the player out of pits")


func test_guard_layers() -> void:
	var guard: CharacterBody3D = _instance("res://scenes/characters/guard/guard.tscn")
	assert_true(guard.get_collision_layer_value(L.LAYER_ENEMY), "guard is on the Enemy layer")
	assert_true(guard.get_collision_mask_value(L.LAYER_ENVIRONMENT), "guard collides with walls")
	assert_true(guard.get_collision_mask_value(L.LAYER_SAFEZONE), "guard is kept out of safe zones")
	assert_true(guard.get_collision_mask_value(L.LAYER_GUARD_BARRIER), "guard is kept out of pits")


func test_guard_vision_masks() -> void:
	var guard: Node = _instance("res://scenes/characters/guard/guard.tscn")
	var ray: RayCast3D = guard.get_node("RayToPlayer")
	assert_true(ray.get_collision_mask_value(L.LAYER_ENVIRONMENT), "walls block sight")
	assert_true(ray.get_collision_mask_value(L.LAYER_SAFEZONE), "safe zones block sight")
	assert_true(ray.get_collision_mask_value(L.LAYER_DOOR), "door panels block sight")
	assert_false(ray.get_collision_mask_value(L.LAYER_PLAYER), "ray ignores the player itself")

	var area: Area3D = guard.get_node("VisionArea")
	assert_eq(area.collision_mask, 1 << (L.LAYER_PLAYER - 1), "vision area detects only the player")


func test_safe_zones_are_on_safezone_layer() -> void:
	var zone: CollisionObject3D = _instance("res://scenes/areas/safe_zone.tscn")
	assert_true(zone.get_collision_layer_value(L.LAYER_SAFEZONE))

	var world: Node = _instance("res://scenes/worlds/base_world.tscn")
	for zone_name in ["ToiiletSafeZone", "OutsideSafeZone"]:
		var node: CollisionObject3D = world.get_node(zone_name)
		assert_true(node.get_collision_layer_value(L.LAYER_SAFEZONE), zone_name)


func test_goal_areas_detect_only_player() -> void:
	var area: Area3D = _instance("res://scenes/areas/area.tscn")
	assert_eq(area.collision_mask, 1 << (L.LAYER_PLAYER - 1))


func test_door_layers() -> void:
	var door: Node = _instance("res://scenes/interactables/door_base.tscn")
	var physics_door: CollisionObject3D = door.get_node("PhysicsDoor")
	assert_true(physics_door.get_collision_layer_value(L.LAYER_DOOR))
	for layer in [L.LAYER_PLAYER, L.LAYER_ENEMY]:
		assert_true(door.get_node("DoorArea").get_collision_mask_value(layer),
			"doorway detects layer %d" % layer)
	assert_true(door.get_node("DoorFrame").get_collision_layer_value(L.LAYER_DOOR_FRAME))


func test_diner_props_collide_as_environment() -> void:
	var props := ["booth_seat", "booth_table", "counter_stool", "diner_counter", "jukebox",
		"coat_stand", "potted_plant", "trash_can", "wet_floor_sign"]
	for prop_name in props:
		var prop: Node = _instance("res://scenes/props/diner/%s.tscn" % prop_name)
		var bodies := prop.find_children("*", "StaticBody3D", true, false)
		assert_gt(bodies.size(), 0, "%s has collision" % prop_name)
		for body: StaticBody3D in bodies:
			assert_true(body.get_collision_layer_value(L.LAYER_ENVIRONMENT),
				"%s/%s is on the Environment layer" % [prop_name, body.name])


# Counter-top and wall dressing must not snag the player, block guard vision or change the navmesh.
func test_diner_dressing_props_have_no_collision() -> void:
	var props := ["cash_register", "pie_stand", "milkshake_mixer", "coffee_machine", "plate_stack",
		"neon_open_sign", "menu_board"]
	for prop_name in props:
		var prop: Node = _instance("res://scenes/props/diner/%s.tscn" % prop_name)
		assert_eq(prop.find_children("*", "CollisionObject3D", true, false).size(), 0,
			"%s has no collision" % prop_name)


func test_guard_behaviour_tree_priority_order() -> void:
	var guard: Node = _instance("res://scenes/characters/guard/guard.tscn")
	var selector := guard.get_node("BeehaveTree/AlwaysSucceedDecorator/SelectorComposite")
	var order := selector.get_children().map(func(n): return String(n.name))
	assert_eq(order, ["ChasePlayerSequence", "AlertSequence", "PatrolSequence"])

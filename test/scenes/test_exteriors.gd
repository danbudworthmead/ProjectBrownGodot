extends GutTest
## The set dressing outside the campaign levels (tools/levels/exterior_dresser.gd). It has
## to stay out of the building, off the navmesh and clear of the way in, and keep the
## player on the plot. Z-fighting is covered by test_z_fighting.gd.

const L := preload("res://test/helpers/world_builder.gd")
const PROPS_DIR := "res://scenes/props/exterior/"

## Each level's building: half its width, and its back wall's z.
const LEVELS := {
	"res://scenes/worlds/levels/1_diner_world.tscn": [8, -15],
	"res://scenes/worlds/levels/2_truck_stop_world.tscn": [10, -17],
	"res://scenes/worlds/levels/3_night_shift_world.tscn": [10, -19],
	"res://scenes/worlds/levels/4_banquet_hall_world.tscn": [12, -21],
	"res://scenes/worlds/levels/5_grand_hotel_world.tscn": [14, -25],
	"res://scenes/worlds/levels/6_startup_office_world.tscn": [8, -15],
	"res://scenes/worlds/levels/7_call_centre_world.tscn": [12, -19],
	"res://scenes/worlds/levels/8_law_firm_world.tscn": [12, -21],
	"res://scenes/worlds/levels/9_headquarters_world.tscn": [14, -23],
	"res://scenes/worlds/levels/10_executive_tower_world.tscn": [14, -27],
	"res://scenes/worlds/levels/11_building_plot_world.tscn": [10, -19],
	"res://scenes/worlds/levels/12_roadworks_world.tscn": [12, -23],
	"res://scenes/worlds/levels/13_scaffold_yard_world.tscn": [12, -21],
	"res://scenes/worlds/levels/14_crane_yard_world.tscn": [14, -25],
	"res://scenes/worlds/levels/15_high_rise_world.tscn": [14, -29],
	"res://scenes/worlds/levels/16_toy_museum_world.tscn": [8, -19],
	"res://scenes/worlds/levels/17_art_gallery_world.tscn": [12, -17],
	"res://scenes/worlds/levels/18_maritime_museum_world.tscn": [12, -21],
	"res://scenes/worlds/levels/19_dinosaur_hall_world.tscn": [16, -23],
	"res://scenes/worlds/levels/20_national_museum_world.tscn": [16, -25],
	"res://scenes/worlds/levels/21_health_centre_world.tscn": [8, -19],
	"res://scenes/worlds/levels/22_dental_practice_world.tscn": [12, -17],
	"res://scenes/worlds/levels/23_childrens_ward_world.tscn": [12, -21],
	"res://scenes/worlds/levels/24_accident_emergency_world.tscn": [16, -21],
	"res://scenes/worlds/levels/25_general_hospital_world.tscn": [16, -25],
}
## Props with no collider: scattered greenery, and anything hung on a wall.
const NO_COLLISION := ["grass_tuft", "flowers_white", "flowers_pink", "window_box", "facade_diner",
	"facade_truck", "facade_stop", "facade_24h", "facade_banquet", "facade_hotel"]


func _enter(path: String) -> World:
	var level: World = load(path).instantiate()
	# Old texture UIDs in the shared wall scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	level.process_mode = Node.PROCESS_MODE_DISABLED
	# Disabled bodies would leave the physics space, and these tests query it.
	for body: CollisionObject3D in level.find_children("*", "CollisionObject3D", true, false):
		body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	add_child_autofree(level)
	return level


## How far the player's capsule gets from a to b (x, z), from 0 to 1.
func _sweep(level: World, a: Vector2, b: Vector2) -> float:
	var player: CharacterBody3D = level.get_node("Player")
	var shape_node: CollisionShape3D = player.get_node("CollisionShape3D")
	var params := PhysicsShapeQueryParameters3D.new()
	var capsule := (shape_node.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	capsule.height -= 0.1
	params.shape = capsule
	params.transform = Transform3D(Basis(), Vector3(a.x, shape_node.position.y, a.y))
	params.motion = Vector3(b.x - a.x, 0, b.y - a.y)
	params.collision_mask = player.collision_mask & ~(1 << 2)  # not the Enemy layer
	params.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.cast_motion(params)[0]


func _bounds_of(node: Node3D) -> AABB:
	var box := AABB()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mesh.global_transform * mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	return box


func test_dressing_is_outside_the_building_and_the_navmesh(path = use_parameters(LEVELS.keys())) -> void:
	var level := _enter(path)
	var exterior: Node3D = level.get_node_or_null("Exterior")
	assert_not_null(exterior, "%s has an Exterior" % path.get_file())
	assert_null(level.get_node_or_null("Environment/Exterior"), "it isn't baked into the navmesh")
	var half: float = LEVELS[path][0]
	# Down to the walls' centre lines, so props hung on a wall don't count.
	var inside := AABB(Vector3(-half, -1, LEVELS[path][1]), Vector3(half * 2, 5, -3 - LEVELS[path][1]))
	var props := 0
	for group in exterior.get_children():
		for prop in group.get_children():
			if not prop.scene_file_path.begins_with(PROPS_DIR):
				continue
			props += 1
			assert_false(inside.intersects(_bounds_of(prop)), "%s is outside the building" % prop.name)
	assert_gt(props, 100, "%s is dressed" % path.get_file())


func test_way_in_is_clear(path = use_parameters(LEVELS.keys())) -> void:
	var level := _enter(path)
	await wait_physics_frames(2)
	for x in [-0.5, 0.0, 0.5]:
		assert_eq(_sweep(level, Vector2(x, 1.5), Vector2(x, -2.4)), 1.0, "nothing between Start and the door at x = %s" % x)
	assert_eq(_sweep(level, Vector2(0, 1.5), Vector2(0, -4.0)), 1.0, "the front door can be walked through")


## Walks out from beside the building in every direction: something has to stop the player.
func test_player_cannot_leave_the_plot(path = use_parameters(LEVELS.keys())) -> void:
	var level := _enter(path)
	await wait_physics_frames(2)
	var side: float = LEVELS[path][0] + 0.7
	var back: float = LEVELS[path][1] - 0.7
	for i in 20:
		var z := lerpf(back, 10.0, i / 19.0)
		for s in [-1, 1]:
			assert_lt(_sweep(level, Vector2(s * side, z), Vector2(s * 60, z)), 1.0, "stopped going sideways at z = %.1f" % z)
		var x := lerpf(-side, side, i / 19.0)
		assert_lt(_sweep(level, Vector2(x, 0.3), Vector2(x, 60)), 1.0, "stopped going south at x = %.1f" % x)
		assert_lt(_sweep(level, Vector2(x, back), Vector2(x, -60)), 1.0, "stopped going north at x = %.1f" % x)


func test_props_collide_as_environment() -> void:
	var files := Array(ResourceLoader.list_directory(PROPS_DIR)).filter(func(f): return f.ends_with(".tscn"))
	assert_gt(files.size(), 50, "found the props")
	for file: String in files:
		var prop: Node = autofree(load(PROPS_DIR + file).instantiate())
		var bodies := prop.find_children("*", "CollisionObject3D", true, false)
		if file.get_basename() in NO_COLLISION:
			assert_eq(bodies.size(), 0, "%s has no collision" % file)
			continue
		assert_gt(bodies.size(), 0, "%s has collision" % file)
		for body: CollisionObject3D in bodies:
			assert_eq(body.collision_layer, 1 << (L.LAYER_ENVIRONMENT - 1), "%s is on the Environment layer" % file)


## Nothing is parked inside something else. Fence pieces may meet at the corners.
func test_props_do_not_overlap(path = use_parameters(LEVELS.keys())) -> void:
	var level := _enter(path)
	await wait_physics_frames(2)
	var exterior: Node3D = level.get_node("Exterior")
	var space := exterior.get_world_3d().direct_space_state
	var ground: Node = level.get_node("Environment/Ground/GroundBody")
	for body: StaticBody3D in exterior.find_children("*", "StaticBody3D", true, false):
		if body.name == "Bounds" or "/Fences/" in str(body.get_path()) or "/OuterTrees/" in str(body.get_path()):
			continue
		var prop := _prop_of(body, exterior)
		for shape_node: CollisionShape3D in body.find_children("*", "CollisionShape3D", true, false):
			var params := PhysicsShapeQueryParameters3D.new()
			params.shape = shape_node.shape
			# Lifted a little, so standing on the ground doesn't count.
			params.transform = shape_node.global_transform.translated(Vector3(0, 0.02, 0))
			params.collision_mask = 1 << (L.LAYER_ENVIRONMENT - 1)
			params.exclude = [body.get_rid(), ground.get_rid()]
			for hit in space.intersect_shape(params):
				var other := _prop_of(hit.collider, exterior)
				if other != prop:
					fail_test("%s overlaps %s at %s" % [prop.name, level.get_path_to(other), prop.global_position])
	pass_test("checked every prop")


## The placed prop a collider belongs to, or the collider itself outside the Exterior.
func _prop_of(body: Node, exterior: Node) -> Node:
	var node := body
	while node and node.scene_file_path == "" and node != exterior:
		node = node.get_parent()
	return node if node and node != exterior else body

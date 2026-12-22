class_name TestWorldBuilder
## Builds minimal physics worlds for tests: floors, walls and baked navmeshes.

const LAYER_ENVIRONMENT := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 3
const LAYER_AREA := 4
const LAYER_INTERACTABLE := 5
const LAYER_SAFEZONE := 6
const LAYER_DOOR := 7
const LAYER_DOOR_FRAME := 8
const LAYER_GUARD_BARRIER := 9


## A static box. `layer` is a 1-based physics layer number.
static func make_box(position: Vector3, size: Vector3, layer: int = LAYER_ENVIRONMENT) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(layer, true)
	body.position = position

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)

	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	body.add_child(mesh)
	return body


## A flat floor whose top surface sits at y = 0.
static func make_floor(size: float = 40.0) -> StaticBody3D:
	return make_box(Vector3(0, -0.5, 0), Vector3(size, 1, size))


## A floor inside a NavigationRegion3D with a navmesh baked synchronously,
## so NavigationAgent3D paths work straight away.
static func make_nav_floor(parent: Node, size: float = 40.0) -> NavigationRegion3D:
	var region := NavigationRegion3D.new()
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.agent_radius = 0.3
	region.navigation_mesh = nav_mesh
	region.add_child(make_floor(size))
	parent.add_child(region)
	region.bake_navigation_mesh(false)
	return region


## A plain Node3D with Node3D children at the given positions, in the shape
## guard.gd expects for `patrol_path`.
static func make_patrol_path(points: Array[Vector3]) -> Node3D:
	var path := Node3D.new()
	path.name = "PatrolPath"
	for i in points.size():
		var waypoint := Node3D.new()
		waypoint.name = "Waypoint%d" % i
		waypoint.position = points[i]
		path.add_child(waypoint)
	return path

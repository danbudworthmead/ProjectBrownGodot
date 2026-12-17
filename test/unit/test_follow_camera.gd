extends GutTest
## follow_camera.gd, through the camera_rig scene that uses it.

const CameraRigScene := preload("res://scenes/camera/camera_rig.tscn")

var root: Node3D
var target: Node3D
var rig: Node3D


func before_each() -> void:
	# camera_rig.tscn targets "../Player", so give it a sibling with that name.
	root = add_child_autofree(Node3D.new())
	target = Node3D.new()
	target.name = "Player"
	root.add_child(target)
	rig = CameraRigScene.instantiate()
	root.add_child(rig)


func test_moves_part_way_to_target_each_step() -> void:
	rig.set_physics_process(false)
	rig.snappiness = 4.0
	target.position = Vector3(10, 0, 0)
	rig._physics_process(0.1)
	assert_almost_eq(rig.position, Vector3(4, 0, 0), Vector3.ONE * 0.001)


func test_catches_up_with_target_over_time() -> void:
	target.position = Vector3(5, 0, -5)
	await wait_seconds(2.0)
	assert_almost_eq(rig.position, target.position, Vector3.ONE * 0.05)

class_name FollowCamera
extends Node3D
## Follows the player, and looks into rooms for him. While he's at a PeekWindow the camera
## leaves him and moves to show the whole of the room behind it. When he walks away it
## snaps back.
##
## The rig itself goes on following the player the whole time. Only its Camera moves, so
## it always has the right place to come back to.

## Rigs are in this group, which is how a PeekWindow finds its level's.
const GROUP := &"camera_rig"
## Seconds the camera takes to move to a room, and to snap back.
const PEEK_TIME := 0.45
const RETURN_TIME := 0.2
## How far it looks down into a room, in degrees. Steeper than when it follows the player,
## so the near wall hides less of the floor.
const ROOM_TILT := 76.0
## The part of the screen a room may fill.
const ROOM_FILL := 0.94
## Tall enough to frame the people in a room and its walls, not only its floor.
const ROOM_HEIGHT := 2.0

@export var target : NodePath;
@onready var target_node = get_node(target);

@export var snappiness : float;

@onready var _camera: Camera3D = $Camera
@onready var _camera_rest: Transform3D = _camera.transform

## The windows the player is at, the latest last. Two can overlap where they're side by side.
var _windows: Array[PeekWindow] = []
## The view being shown, or left: kept while the camera returns.
var _view: Transform3D
## 0 on the player, 1 on the room.
var _peek := 0.0


func _physics_process(delta):
	# lerp our position to the target's position
	transform.origin = lerp(transform.origin, target_node.transform.origin, snappiness * delta)
	_move_camera(delta)


## Shows the room behind a window until stop_peeking().
func peek(window: PeekWindow) -> void:
	_windows.erase(window)
	_windows.append(window)


func stop_peeking(window: PeekWindow) -> void:
	_windows.erase(window)


func is_peeking() -> bool:
	return not _windows.is_empty()


## The window he's looking in at, or null.
func get_window_peeked() -> PeekWindow:
	return _windows.back() if is_peeking() else null


func _move_camera(delta: float) -> void:
	if is_peeking():
		var view := room_view(_windows.back().get_view_bounds())
		# From one room straight to the next: glide across rather than jump.
		_view = view if _peek == 0.0 else _view.interpolate_with(view, 1.0 - exp(-10.0 * delta))
		_peek = move_toward(_peek, 1.0, delta / PEEK_TIME)
	else:
		_peek = move_toward(_peek, 0.0, delta / RETURN_TIME)
	if _peek == 0.0:
		_camera.transform = _camera_rest
	else:
		_camera.global_transform = (global_transform * _camera_rest).interpolate_with(
				_view, smoothstep(0.0, 1.0, _peek))


## Where the camera has to be, in the world, to get all of a box in the picture, whatever
## the shape of the window the game is in.
func room_view(bounds: AABB) -> Transform3D:
	var basis := Basis.from_euler(Vector3(-deg_to_rad(ROOM_TILT), 0, 0))
	var screen := get_viewport().get_visible_rect().size
	var half_height := tan(deg_to_rad(_camera.fov) / 2.0) * ROOM_FILL
	var half_width := half_height * screen.x / screen.y
	var center := bounds.get_center()
	var distance := 0.0
	for i in 8:
		# Each corner as the camera sees it: how far back it has to be to fit this one in.
		var corner := (bounds.get_endpoint(i) - center) * basis
		distance = maxf(distance, corner.z + maxf(absf(corner.x) / half_width, absf(corner.y) / half_height))
	return Transform3D(basis, center + basis.z * distance)

extends RefCounted
## Makes a building's outside windows ones the player can look through, for the level build
## scripts. Every "wall_window" piece in Environment/OuterWalls, of whichever wall kit, gets a
## PeekWindow that shows the room behind it. They go in a "PeekWindows" group beside
## Environment, so they stay out of the navmesh.

const WALL_WINDOW := "wall_window.tscn"
const PEEK_WINDOW := "res://scenes/interactables/peek_window.tscn"


## `rooms` holds the rooms' floors as Rect2s in x and z. Where rooms overlap, a window
## belongs to the smallest.
static func add_to(builder: Object, rooms: Array) -> void:
	var group: Node3D = builder.group(builder.level, "PeekWindows")
	for wall: Node3D in builder.level.get_node("Environment/OuterWalls").get_children():
		if wall.scene_file_path.get_file() != WALL_WINDOW:
			continue
		var inside := wall.position - wall.basis.z
		var room := Rect2()
		for floor_rect: Rect2 in rooms:
			if floor_rect.has_point(Vector2(inside.x, inside.z)) and (not room.has_area()
					or floor_rect.get_area() < room.get_area()):
				room = floor_rect
		if not room.has_area():
			push_error("no room behind the window at %s" % wall.position)
			continue
		var window: Node3D = builder.place(PEEK_WINDOW, group, wall.position, wall.rotation_degrees.y, "PeekWindow")
		window.room = room

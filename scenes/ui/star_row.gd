class_name StarRow extends Control
## A row of three white stars, each of them full, part gone or gone.

const COLOUR := Color("#c7dcd0")
## What's left where a star has gone.
const GONE := Color("#c7dcd0", 0.22)
const GAP := 0.18

@export var star_size := 40.0

## How full each star is, from 0 to 1. They empty from the top.
var fills: Array[float] = [0.0, 0.0, 0.0]:
	set(value):
		if value != fills:
			fills = value
			queue_redraw()

var _outline := PackedVector2Array()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for p in LockMark.outline(LockMark.Shape.STAR):
		_outline.append(Vector2(p.x + 0.5, 0.5 - p.y) * star_size)
	custom_minimum_size = Vector2(star_size * (Progress.MOST + GAP * (Progress.MOST - 1)), star_size)
	size = custom_minimum_size


## Fills in a run's stars one after another.
func award(count: int, delay := 0.3) -> void:
	show()
	fills = [0.0, 0.0, 0.0]
	var tween := create_tween()
	tween.tween_interval(delay)
	for i in count:
		tween.tween_method(_fill.bind(i), 0.0, 1.0, 0.22)
		tween.tween_interval(0.12)


func _fill(how_full: float, i: int) -> void:
	var now := fills.duplicate()
	now[i] = how_full
	fills = now


func _draw() -> void:
	var left := (size.x - custom_minimum_size.x) / 2.0
	for i in fills.size():
		draw_set_transform(Vector2(left + i * star_size * (1.0 + GAP), 0))
		if fills[i] < 1.0:
			draw_colored_polygon(_outline, GONE)
		if fills[i] <= 0.0:
			continue
		var level := star_size * (1.0 - fills[i])
		var band := PackedVector2Array([Vector2(-star_size, level), Vector2(star_size * 2, level),
				Vector2(star_size * 2, star_size * 2), Vector2(-star_size, star_size * 2)])
		for piece in Geometry2D.intersect_polygons(_outline, band):
			if absf(_area(piece)) < 0.5:
				continue
			draw_colored_polygon(piece, COLOUR)
			# Polygons have hard edges, and lines don't.
			piece.append(piece[0])
			draw_polyline(piece, COLOUR, 1.0, true)


func _area(polygon: PackedVector2Array) -> float:
	var area := 0.0
	for i in polygon.size():
		area += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return area / 2.0

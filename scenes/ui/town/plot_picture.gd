class_name PlotPicture
## How a level's picture is taken, and how it lies in the town, so the two agree.
##
## The town's camera has no perspective, so a picture taken from its angle can be laid flat on
## the ground and still look solid. Every picture covers the same piece of ground: the
## biggest level's plot, up to the edge of the road.

const PICTURES := "res://assets/level_pictures/%s.webp"
## Which way the camera looks, in degrees: down, and round to the right.
const TILT := -50.0
const TURN := -14.0
## The ground in a picture, around the level's origin, and room for what stands on it.
const GROUND := Rect2(-23.0, -36.6, 46.0, 50.6)
const TALLEST := 5.0
const PIXELS_PER_METRE := 36.0


## 1_diner for 1_diner_world.tscn.
static func name_of(level: Dictionary) -> String:
	return level.scene.get_file().get_basename().trim_suffix("_world")


static func basis() -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(TILT), deg_to_rad(TURN), 0))


## What the picture covers, in metres across and up the camera's view.
static func view() -> Rect2:
	var to_view := basis().inverse()
	var box := AABB(Vector3(GROUND.position.x, 0, GROUND.position.y), Vector3(GROUND.size.x, TALLEST, GROUND.size.y))
	var rect := Rect2()
	for i in 8:
		var corner := to_view * box.get_endpoint(i)
		var at := Vector2(corner.x, corner.y)
		rect = Rect2(at, Vector2.ZERO) if i == 0 else rect.expand(at)
	return rect


## Where a point of the camera's view is on the ground.
static func on_ground(at: Vector2) -> Vector3:
	var from := basis() * Vector3(at.x, at.y, 0)
	var ahead := -basis().z
	return from - ahead * (from.y / ahead.y)


## The picture, laid on the ground around the origin.
static func mesh() -> ArrayMesh:
	var rect := view()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(uv)
		st.add_vertex(on_ground(Vector2(lerpf(rect.position.x, rect.end.x, uv.x), lerpf(rect.end.y, rect.position.y, uv.y))))
	return st.commit()

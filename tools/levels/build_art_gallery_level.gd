extends "res://tools/levels/museum_builder.gd"
## Builds res://scenes/worlds/levels/17_art_gallery_world.tscn, level 17.
##
##   & C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . -s tools/levels/build_art_gallery_level.gd
##
## Two levers, two rooms, and never enough time for both. See docs/levels/17_art_gallery_world.md.
##
## Layout (the camera looks towards -Z, so the street is at +Z):
##
##   z = -17  +-----------------------------+-----------+
##            |  SCULPTURE HALL (B)         | RESTROOM  |
##            |                            door LOCKED  |
##   z = -10  +-- gap -LEVER B-+-LEVER A gap+-----------+
##            |  OLD MASTERS   | FOYER      | MODERN (A)|
##            |               gap          gap  KEY     |
##   z =  -3  +----------------+-- door ----+-----------+
##          x = -12          x = -4       x = 4       x = 12

const OUT := "res://scenes/worlds/levels/17_art_gallery_world.tscn"
const NEXT := "res://scenes/worlds/levels/18_maritime_museum_world.tscn"

var restroom_door: Node3D


func _init() -> void:
	out_path = OUT
	root_name = "ArtGalleryWorld"
	next_level = NEXT
	song = &"museum"


func build() -> void:
	var ground := ground_and_street(12, 17)
	room_floor(ground, "FoyerFloor", -4, -3, 4, -10, marble())
	room_floor(ground, "GalleryFloor", -12, -3, -4, -10, parquet())
	room_floor(ground, "ShopFloor", 4, -3, 12, -10, soft(SLATE, SLATE_DARK))
	room_floor(ground, "RotundaFloor", -12, -10, 4, -17, marble())
	room_floor(ground, "RestroomFloor", 4, -10, 12, -17, bathroom_material())

	var win := "wall_window"
	var curtains := "wall_window_curtains"
	shell(-12, 12, -17, {-8: curtains, 8: win}, {-8: win, 0: curtains}, {-7: curtains}, {-7: curtains, -13: curtains})

	var walls := group(env, "InnerWalls")
	wall_z(walls, -4, -3, -10, {-5: ""})
	wall_z(walls, 4, -3, -10, {-7: ""})
	wall_x(walls, -10, -12, -4, {-11: ""})
	wall_x(walls, -10, -4, 4, {1: ""})
	wall_x(walls, -10, 4, 12)
	wall_z(walls, 4, -10, -17, {-13: "wall_door_inner"})
	restroom_door = door_z(walls, 4, -13, "RestroomDoor")
	restroom_door.locked = true

	build_foyer()
	build_old_masters()
	build_modern()
	build_sculpture()
	build_restroom()

	two_way(light_switch("ModernLights", -3, -10, 180, ["ShopFloor"], 13.0), 8, -10, 180)
	two_way(light_switch("SculptureLights", -7, -10, 180, ["RotundaFloor"], 15.0), 6, -10, 0)
	# One stands in front of the way in to the modern art, and one watches the restroom door.
	add_sentry("ModernWatchman", WATCHMAN, 2.3, 9.7, -7.0, 90)
	add_guard("SculptureWatchman1", WATCHMAN, 2.4, [
		Vector3(-10.6, 0, -11.4), Vector3(2.6, 0, -11.4), Vector3(2.6, 0, -15.6), Vector3(-10.6, 0, -15.6),
	])
	add_sentry("SculptureWatchman2", WATCHMAN, 2.4, -0.2, -12.6, -90)
	# Dusts the old masters, and comes out to the foyer to see who's about.
	add_guard("Curator", CURATOR, 2.2, [
		Vector3(-5.4, 0, -8.6), Vector3(-10.6, 0, -8.6), Vector3(-10.6, 0, -4.4), Vector3(-5.4, 0, -5.0),
		Vector3(-1.4, 0, -5.0), Vector3(-1.4, 0, -7.4), Vector3(-1.4, 0, -5.0), Vector3(-5.4, 0, -5.0),
	])
	build_exterior()
	overview_camera(12, -17)


func build_foyer() -> void:
	var room := group(env, "Foyer")
	museum("ticket_desk", room, 1.6, -5.2, 90)
	museum("statue_bust", room, 3.4, -9.3, 180)
	prop("potted_plant", room, Vector3(-3.4, 0, -3.8))


func build_old_masters() -> void:
	var room := group(env, "OldMasters")
	for x in [-9.0, -5.0]:
		hang("painting_portrait", room, x, -9.87)
	hang("painting_sea", room, -11.8, -8.4, -90)
	hang("painting_portrait", room, -11.8, -5.0, -90)
	museum("vase_case", room, -8.0, -6.5)
	place("res://scenes/props/exterior/bench.tscn", room, Vector3(-8.0, 0, -4.0), 0)


func build_modern() -> void:
	var room := group(env, "Modern")
	hang("painting_modern", room, 6.0, -9.87)
	hang("painting_modern", room, 10.0, -9.87)
	hang("painting_modern", room, 11.8, -5.0, 90)
	museum("statue_modern", room, 8.3, -4.6, 20)
	museum("statue_bust", room, 11.3, -9.3, 180)
	key(room, "RestroomKey", Vector3(11.0, 0.5, -4.2), restroom_door)


func build_sculpture() -> void:
	var room := group(env, "Sculpture")
	museum("statue_venus", room, -8.4, -13.5, 180)
	museum("statue_modern", room, -4.0, -13.5)
	museum("stone_head", room, -1.9, -13.7, 180)
	for x in [-10.0, -6.2, -2.0]:
		museum("statue_bust", room, x, -16.4, 180)
	hang("painting_sea", room, 2.0, -16.8)


func build_restroom() -> void:
	var restroom := group(env, "Restroom")
	for x in [7.0, 9.0, 11.0]:
		prop("toilet", restroom, Vector3(x, 0, -16.5), 180)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -11.6), 90)
	prop("restroom_sink", restroom, Vector3(11.63, 0, -12.8), 90)
	restroom_zone(4, -10, 12, -17, Vector3(8, 0, -14.4))


func build_exterior() -> void:
	var out := grounds(12, -17, 1717, "facade_art", 4)
	out.park("car_cream", -3)
	out.park("limo", 4)
	out.wheel_stops([-5, -4, -3, -2, 2, 3, 5])
	out.put("museum/statue_modern", -15.2, -7.0, 15)
	out.put("museum/stone_head", 15.2, -8.0, 180)
	out.put("bench", 14.6, -12.0, 90)
	finish_grounds(out)

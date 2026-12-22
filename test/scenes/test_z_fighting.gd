extends GutTest
## No level has surfaces that z-fight: two of them in the same plane, overlapping, where
## the player can see the picture flicker between them. ZFightFinder has the details of
## what counts.
##
## To fix a failure, move one of the two surfaces at least 2 mm clear of the other, or
## cut it back so they don't overlap. Props and characters are built by tools/blender/, and
## floors and walls by tools/levels/, so fix those there and rebuild.

const LEVELS_DIR := "res://scenes/worlds/levels/"


## Every level in the folder, so new ones are checked without being listed here.
func _level_paths() -> Array:
	var paths := []
	for file in ResourceLoader.list_directory(LEVELS_DIR):
		if file.ends_with(".tscn"):
			paths.append(LEVELS_DIR + file)
	return paths


func test_finds_the_levels() -> void:
	assert_has(_level_paths(), "res://scenes/worlds/levels/1_diner_world.tscn")


func test_level_has_no_z_fighting(level_path = use_parameters(_level_paths())) -> void:
	var level: Node = load(level_path).instantiate()
	# Old texture UIDs in the shared wall scenes log this; they load fine by path (see CLAUDE.md).
	for err in get_errors():
		if err.contains_text("invalid UID") and err.contains_text("using text path instead"):
			err.handled = true
	# Keep everyone in their starting pose, and the doors shut, so every run sees the same.
	level.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(level)

	var fights := ZFightFinder.new().find(level)
	assert_eq(fights.size(), 0, "%s has z-fighting:\n%s\n" % [
		level_path.get_file(), ZFightFinder.summarise(fights, level)])

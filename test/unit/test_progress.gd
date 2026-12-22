extends GutTest
## Stars for quick runs, and the levels they open.

const TEMP := "user://test_progress.cfg"

## MainMenu.LEVELS, by place.
const DINER := 0
const TRUCK_STOP := 1
const NIGHT_SHIFT := 2


func before_each() -> void:
	Progress.forget()


func after_each() -> void:
	Progress.path = ""
	Progress.forget()


func test_the_tests_leave_the_players_progress_alone() -> void:
	assert_eq(Progress.path, "", "run_start.gd ran, and nothing has put the path back")


func test_only_the_first_level_starts_open() -> void:
	for i in MainMenu.LEVELS.size():
		assert_eq(Progress.is_open(i), i == 0, MainMenu.LEVELS[i].name)
	assert_eq(Progress.total(), 0)
	assert_eq(Progress.next_up(), DINER)


func test_stars_come_from_the_time() -> void:
	var par: float = MainMenu.LEVELS[DINER].par
	assert_eq(Progress.stars_for(DINER, par), 3)
	assert_eq(Progress.stars_for(DINER, par + 0.1), 2)
	assert_eq(Progress.stars_for(DINER, par * 2), 2)
	assert_eq(Progress.stars_for(DINER, par * 2 + 0.1), 1)
	assert_eq(Progress.stars_for(DINER, par * 100), 1, "finishing is always worth one")
	assert_eq(Progress.stars(DINER), 0, "but he hasn't yet")


func test_the_stars_drain_one_after_another() -> void:
	var par: float = MainMenu.LEVELS[DINER].par
	assert_eq(Progress.left_of_stars(DINER, 0.0), [1.0, 1.0, 1.0] as Array[float])
	assert_eq(Progress.left_of_stars(DINER, par / 2), [1.0, 1.0, 0.5] as Array[float])
	assert_eq(Progress.left_of_stars(DINER, par * 1.5), [1.0, 0.5, 0.0] as Array[float])
	assert_eq(Progress.left_of_stars(DINER, par * 9), [1.0, 0.0, 0.0] as Array[float])


func test_only_a_better_time_counts() -> void:
	Progress.finished(DINER, 30.0)
	Progress.finished(DINER, 90.0)
	assert_eq(Progress.best_time(DINER), 30.0)
	Progress.finished(DINER, 15.0)
	assert_eq(Progress.best_time(DINER), 15.0)
	assert_eq(Progress.total(), 3)


func test_stars_open_levels() -> void:
	Progress.finished(DINER, 999.0)
	assert_true(Progress.is_open(TRUCK_STOP), "one star is enough for the second level")
	assert_eq(Progress.missing(NIGHT_SHIFT), 2)
	assert_eq(Progress.next_up(), TRUCK_STOP)
	Progress.finished(TRUCK_STOP, 999.0)
	assert_eq(Progress.next_up(), -1, "one star each isn't enough for the third")
	Progress.finished(DINER, 1.0)
	assert_eq(Progress.next_up(), NIGHT_SHIFT, "until he goes back and does better")


func test_two_stars_everywhere_opens_everything() -> void:
	for i in MainMenu.LEVELS.size():
		assert_true(Progress.is_open(i), "%s is open by the time he gets there" % MainMenu.LEVELS[i].name)
		if i > 0:
			assert_gt(MainMenu.LEVELS[i].needs, MainMenu.LEVELS[i - 1].needs, "each level needs more than the last")
		Progress.finished(i, MainMenu.LEVELS[i].par * 2)


func test_progress_is_kept_between_games() -> void:
	Progress.path = TEMP
	Progress.forget()
	Progress.finished(DINER, 25.5)
	Progress.forget()
	assert_eq(Progress.best_time(DINER), 25.5)
	assert_eq(Progress.best_time(TRUCK_STOP), INF)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))

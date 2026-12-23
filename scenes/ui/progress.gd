class_name Progress
extends Object
## How the player is getting on: his best time in each level, kept in a file between games.
## The stars, and so which levels are open, are worked out from the times.
##
## Finishing a level is worth a star, finishing within twice its par two, and within its par
## three. A level opens once there are enough stars from all the others. The pars and how many
## stars each level needs are in MainMenu.LEVELS.

const MOST := 3

## Tests make this empty, which keeps the times out of the player's file (test/helpers/run_start.gd).
static var path := "user://progress.cfg"

static var _file: ConfigFile


## The level's place in MainMenu.LEVELS, or -1 if it isn't part of the campaign.
static func find(scene: String) -> int:
	for i in MainMenu.LEVELS.size():
		if MainMenu.LEVELS[i].scene == scene:
			return i
	return -1


## Keeps a finished run's time if it's his best.
static func finished(i: int, time: float) -> void:
	if time >= best_time(i):
		return
	_times().set_value("times", _key(i), time)
	if path:
		_times().save(path)


## INF if he hasn't finished it.
static func best_time(i: int) -> float:
	return _times().get_value("times", _key(i), INF)


static func stars(i: int) -> int:
	return stars_for(i, best_time(i))


static func stars_for(i: int, time: float) -> int:
	if time == INF:
		return 0
	var par: float = MainMenu.LEVELS[i].par
	return 3 if time <= par else (2 if time <= par * 2 else 1)


## How much is left of each star, from 0 to 1, this long into a run.
static func left_of_stars(i: int, time: float) -> Array[float]:
	var par: float = MainMenu.LEVELS[i].par
	return [1.0, clampf(2.0 - time / par, 0.0, 1.0), clampf(1.0 - time / par, 0.0, 1.0)]


static func total() -> int:
	var sum := 0
	for i in MainMenu.LEVELS.size():
		sum += stars(i)
	return sum


## How many more stars open the level, or 0 if it's open.
static func missing(i: int) -> int:
	if Cheats.is_on(Cheats.ALL_LEVELS):
		return 0
	return maxi(MainMenu.LEVELS[i].needs - total(), 0)


static func is_open(i: int) -> bool:
	return missing(i) == 0


## The first open level he hasn't finished, or -1 if he has to earn more stars first.
static func next_up() -> int:
	for i in MainMenu.LEVELS.size():
		if is_open(i) and stars(i) == 0:
			return i
	return -1


## Drops what's in memory, so the file is read again when it's next needed. (Not reload(): every
## script has one of those already, and it resets `path`.)
static func forget() -> void:
	_file = null


static func _times() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		if path:
			_file.load(path)  # No file yet means he's finished nothing.
	return _file


## By name, so adding a level doesn't shift the rest.
static func _key(i: int) -> String:
	return PlotPicture.name_of(MainMenu.LEVELS[i])

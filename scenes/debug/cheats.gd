class_name Cheats
extends Object
## What's switched on in the cheat menu (CheatMenu, F1). It lasts through restarts and changes
## of level, and is forgotten when the game closes.
##
## A run doesn't count if anything that makes it easier was on: World.cheated keeps its time
## out of Progress.

enum {
	## Guards and cameras can't see him.
	UNSEEN,
	## Guards see and chase him, but never catch him.
	UNCATCHABLE,
	## He walks through walls and locked doors, and over pits.
	GHOST,
	FAST,
	## Every level can be played, whatever stars he has. His stars stay as they are.
	ALL_LEVELS,
	## The trained network plays (Autopilot).
	AUTOPILOT,
}

## How many times faster FAST makes the player.
const SPEED_UP := 2.0

static var _on := {}


static func is_on(cheat: int) -> bool:
	return _on.has(cheat)


static func switch(cheat: int) -> void:
	if not _on.erase(cheat):
		_on[cheat] = true


static func clear() -> void:
	_on.clear()


## Whether anything's on that makes a level easier.
static func is_helping() -> bool:
	return _on.keys().any(func(cheat: int) -> bool: return cheat != ALL_LEVELS)

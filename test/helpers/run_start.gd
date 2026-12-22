extends GutHookScript
## Runs before the tests (.gutconfig.json): keeps the levels they finish out of the player's own
## progress.


func run() -> void:
	Progress.path = ""
	Progress.forget()

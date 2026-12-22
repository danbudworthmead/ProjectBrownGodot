class_name SoundSettings
extends Object
## The player's volume settings, 0 to 10 for the music and for everything else, kept in a file
## between games.

const BUSES := {&"music": &"Music", &"effects": &"Effects"}
const LOUDEST := 10
const DEFAULT := 8
## How much louder than the mix the top setting is, in dB, so the default is the mix as made.
const TOP_DB := 4.0

## Tests point this somewhere else, to leave the player's own settings alone.
static var path := "user://sound.cfg"


static func get_volume(kind: StringName) -> int:
	var file := ConfigFile.new()
	file.load(path)  # No file yet means the defaults.
	return clampi(int(file.get_value("volume", kind, DEFAULT)), 0, LOUDEST)


static func set_volume(kind: StringName, volume: int) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value("volume", kind, clampi(volume, 0, LOUDEST))
	file.save(path)
	apply()


## Sets the volume of the buses from the settings.
static func apply() -> void:
	for kind in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[kind])
		var volume := get_volume(kind)
		AudioServer.set_bus_mute(bus, volume == 0)
		AudioServer.set_bus_volume_db(bus, TOP_DB - (LOUDEST - volume) * 2.0)

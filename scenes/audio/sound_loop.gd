class_name SoundLoop
extends AudioStreamPlayer3D
## Something in a level that hums, sizzles or splashes. It goes in the prop's own scene, so
## every one placed in a level makes the noise. Which noise, and how loud, is in Sounds.LOOPS.

## Seconds between looks for a wall in the way.
const CHECK_TIME := 0.25

## A name from Sounds.LOOPS.
@export var sound: StringName

var _until_check := 0.0


func _ready() -> void:
	var info: Dictionary = Sounds.LOOPS[sound]
	stream = Sounds.loop(sound)
	volume_db = info.db
	max_db = info.db
	max_distance = info.reach
	unit_size = Sounds.FULL_VOLUME / 2.0
	attenuation_filter_db = 0.0
	bus = Sounds.WORLD_BUS
	# Start two of the same somewhere different, so they don't sound like one louder one.
	play(randf() * stream.get_length())
	_until_check = randf() * CHECK_TIME


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = CHECK_TIME
	var ears := Sounds.find_ears(self)
	if ears and ears.global_position.distance_to(global_position) < max_distance:
		bus = Sounds.bus_for(self, ears)

class_name Soundtrack
extends Node
## The music. An autoload, so a song carries on when a level restarts, and fades into the next
## one when the scene changes to something with a different song.
##
## A level's song has three stems that play in step (tools/audio/music.py): `calm` all the
## time, `search` on top when a guard is looking for the player, and `chase` when one is after
## him. set_mood() fades between them. set_muffled() dulls the music, as if from the next
## room, when the player is somewhere safe or the game is paused.
##
## Other scripts go through the static functions, which do nothing when there's no instance
## (scripts run with `-s` are compiled before the autoloads exist).

enum Mood { CALM, SEARCH, CHASE }

const SONG := "res://assets/audio/music/%s_%s.ogg"
const STEMS := ["calm", "search", "chase"]
const BUS := &"Music"
const OFF := -60.0
## The level of each stem, in dB, in each mood.
const MIX := {
	Mood.CALM: [-9.0, OFF, OFF],
	Mood.SEARCH: [-11.0, -6.0, OFF],
	Mood.CHASE: [-13.0, OFF, -8.0],
}
## How fast stems come in and go out, in dB per second. Trouble arrives faster than it leaves.
const RISE := 200.0
const FALL := 24.0
const FADE_TIME := 1.0
## The low-pass filter's frequency when the music is dulled, and when it isn't.
const MUFFLED_HZ := 700.0
const OPEN_HZ := 20000.0
## How far the dulled music drops, in dB.
const MUFFLED_DB := -4.0

static var instance: Soundtrack

var song := &""
var mood := Mood.CALM
## Why the music is dulled at the moment, if it is: "place" and "pause".
var _muffled := {}
## 0 clear, 1 dulled.
var _dullness := 0.0
var _player: AudioStreamPlayer
var _filter: AudioEffectLowPassFilter


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null
		Sounds.forget()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SoundSettings.apply()
	_filter = AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS), 0)


func _process(delta: float) -> void:
	_dullness = move_toward(_dullness, 0.0 if _muffled.is_empty() else 1.0, delta / 0.5)
	# Pitch is heard in ratios, so slide the filter in ratios as well.
	_filter.cutoff_hz = OPEN_HZ * pow(MUFFLED_HZ / OPEN_HZ, _dullness)
	if _player:
		_mix(_player.stream, delta)


## Starts a song, fading out whatever was on. The song that's already on carries on. An
## empty name fades to silence.
static func play(new_song: StringName, fade_time := FADE_TIME) -> void:
	if instance:
		instance._play(new_song, fade_time)


static func stop(fade_time := 0.15) -> void:
	play(&"", fade_time)


static func set_mood(new_mood: Mood) -> void:
	if instance:
		instance.mood = new_mood


## Dulls the music for as long as any reason to is on.
static func set_muffled(why: StringName, on: bool) -> void:
	if instance == null:
		return
	if on:
		instance._muffled[why] = true
	else:
		instance._muffled.erase(why)


func _play(new_song: StringName, fade_time: float) -> void:
	if new_song == song:
		return
	song = new_song
	mood = Mood.CALM
	if _player:
		var old := _player
		_player = null
		var tween := create_tween()
		tween.tween_property(old, "volume_db", OFF, fade_time)
		tween.tween_callback(old.queue_free)
	if song.is_empty():
		return
	_player = AudioStreamPlayer.new()
	_player.stream = _load(song)
	_player.bus = BUS
	add_child(_player)
	_player.play()


static func _load(name: StringName) -> AudioStreamSynchronized:
	var stems: Array[AudioStreamOggVorbis] = []
	for stem in STEMS:
		# The menu's song is only calm.
		if ResourceLoader.exists(SONG % [name, stem]):
			stems.append(load(SONG % [name, stem]))
	var stream := AudioStreamSynchronized.new()
	stream.stream_count = stems.size()
	for i in stems.size():
		stems[i].loop = true
		stream.set_sync_stream(i, stems[i])
		stream.set_sync_stream_volume(i, MIX[Mood.CALM][i])
	return stream


func _mix(stream: AudioStreamSynchronized, delta: float) -> void:
	_player.volume_db = MUFFLED_DB * _dullness
	for i in stream.stream_count:
		var volume := stream.get_sync_stream_volume(i)
		var target: float = MIX[mood][i]
		if volume != target:
			var speed := RISE if target > volume else FALL
			stream.set_sync_stream_volume(i, move_toward(volume, target, speed * delta))

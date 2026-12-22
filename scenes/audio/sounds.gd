class_name Sounds
extends Object
## Every one-shot sound and loop in the game, and how loud each one is: SOUNDS and LOOPS are
## the place to balance the mix. The files are made by tools/audio/build_audio.py, all at
## about the same level, so the numbers here can be compared with each other.
##
## play() is for sounds with no place in the world (menus, stings), play_at() for ones that
## come from somewhere. The player hears a sound behind a wall or a shut door muffled, so he
## can tell a guard in the next room from one in this room.
##
## Sounds are only for the player's ears. Guards don't hear anything.

const ONE_SHOT := "res://assets/audio/sounds/%s_%d.wav"
const LOOP := "res://assets/audio/loops/%s.ogg"

## n: how many variations there are. db: how loud. pitch: how far each play strays from the
## recorded pitch. reach: how far away it can be heard, in metres, for ones in the world.
const SOUNDS := {
	# Footsteps. The one walking changes the level and pitch (see FOOTSTEPS).
	&"step_tile": {n = 5, db = -6.0, pitch = 0.08, reach = 13.0},
	&"step_wood": {n = 5, db = -8.0, pitch = 0.08, reach = 13.0},
	&"step_carpet": {n = 5, db = -5.0, pitch = 0.08, reach = 10.0},
	&"step_concrete": {n = 5, db = -7.0, pitch = 0.08, reach = 13.0},
	&"step_grass": {n = 5, db = -9.0, pitch = 0.08, reach = 11.0},
	&"step_metal": {n = 5, db = -8.0, pitch = 0.08, reach = 13.0},
	# Doors and keys.
	&"door_open": {n = 3, db = -6.0, pitch = 0.05, reach = 14.0},
	&"door_shut": {n = 3, db = -5.0, pitch = 0.05, reach = 14.0},
	&"door_bell": {n = 2, db = -10.0, pitch = 0.0, reach = 16.0},
	&"door_locked": {n = 3, db = -3.0, pitch = 0.03, reach = 14.0},
	&"door_unlock": {n = 1, db = -1.0, pitch = 0.0, reach = 40.0},
	&"key_pickup": {n = 1, db = -4.0, pitch = 0.0},
	# Guards.
	&"waiter_hey": {n = 3, db = -3.0, pitch = 0.04, reach = 22.0},
	&"waiter_huh": {n = 3, db = -5.0, pitch = 0.04, reach = 16.0},
	&"waiter_hmph": {n = 2, db = -7.0, pitch = 0.04, reach = 14.0},
	&"waiter_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"cook_hey": {n = 3, db = -2.0, pitch = 0.04, reach = 22.0},
	&"cook_huh": {n = 3, db = -4.0, pitch = 0.04, reach = 16.0},
	&"cook_hmph": {n = 2, db = -6.0, pitch = 0.04, reach = 14.0},
	&"cook_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"security_hey": {n = 3, db = -3.0, pitch = 0.04, reach = 22.0},
	&"security_huh": {n = 3, db = -5.0, pitch = 0.04, reach = 16.0},
	&"security_hmph": {n = 2, db = -7.0, pitch = 0.04, reach = 14.0},
	&"security_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"boss_hey": {n = 3, db = -3.0, pitch = 0.04, reach = 22.0},
	&"boss_huh": {n = 3, db = -5.0, pitch = 0.04, reach = 16.0},
	&"boss_hmph": {n = 2, db = -7.0, pitch = 0.04, reach = 14.0},
	&"boss_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"foreman_hey": {n = 3, db = -2.0, pitch = 0.04, reach = 24.0},
	&"foreman_huh": {n = 3, db = -4.0, pitch = 0.04, reach = 16.0},
	&"foreman_hmph": {n = 2, db = -6.0, pitch = 0.04, reach = 14.0},
	&"foreman_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"builder_hey": {n = 3, db = -2.0, pitch = 0.04, reach = 22.0},
	&"builder_huh": {n = 3, db = -4.0, pitch = 0.04, reach = 16.0},
	&"builder_hmph": {n = 2, db = -6.0, pitch = 0.04, reach = 14.0},
	&"builder_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"watchman_hey": {n = 3, db = -3.0, pitch = 0.04, reach = 22.0},
	&"watchman_huh": {n = 3, db = -5.0, pitch = 0.04, reach = 16.0},
	&"watchman_hmph": {n = 2, db = -7.0, pitch = 0.04, reach = 14.0},
	&"watchman_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"curator_hey": {n = 3, db = -3.0, pitch = 0.04, reach = 22.0},
	&"curator_huh": {n = 3, db = -5.0, pitch = 0.04, reach = 16.0},
	&"curator_hmph": {n = 2, db = -7.0, pitch = 0.04, reach = 14.0},
	&"curator_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"doctor_hey": {n = 3, db = -3.0, pitch = 0.04, reach = 22.0},
	&"doctor_huh": {n = 3, db = -5.0, pitch = 0.04, reach = 16.0},
	&"doctor_hmph": {n = 2, db = -7.0, pitch = 0.04, reach = 14.0},
	&"doctor_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"doctor_hello": {n = 2, db = -7.0, pitch = 0.04, reach = 10.0},
	&"nurse_hey": {n = 3, db = -4.0, pitch = 0.04, reach = 22.0},
	&"nurse_huh": {n = 3, db = -6.0, pitch = 0.04, reach = 16.0},
	&"nurse_hmph": {n = 2, db = -8.0, pitch = 0.04, reach = 14.0},
	&"nurse_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"nurse_hello": {n = 2, db = -8.0, pitch = 0.04, reach = 10.0},
	&"porter_hey": {n = 3, db = -2.0, pitch = 0.04, reach = 22.0},
	&"porter_huh": {n = 3, db = -4.0, pitch = 0.04, reach = 16.0},
	&"porter_hmph": {n = 2, db = -6.0, pitch = 0.04, reach = 14.0},
	&"porter_caught": {n = 1, db = -3.0, pitch = 0.02, reach = 22.0},
	&"porter_hello": {n = 2, db = -6.0, pitch = 0.04, reach = 10.0},
	# Security cameras. The alarm carries, so the player knows someone's coming.
	&"camera_notice": {n = 2, db = -8.0, pitch = 0.0, reach = 16.0},
	&"camera_alarm": {n = 1, db = -9.0, pitch = 0.0, reach = 30.0},
	&"cameras_off": {n = 1, db = -5.0, pitch = 0.0, reach = 20.0},
	# The museums' light switches. You can hear someone put the lights back on from next door.
	&"lights_off": {n = 1, db = -4.0, pitch = 0.0, reach = 24.0},
	&"lights_on": {n = 1, db = -5.0, pitch = 0.0, reach = 24.0},
	# Office workers, who are as quiet as customers.
	&"typing": {n = 4, db = -17.0, pitch = 0.08, reach = 8.0},
	# Customers. There are a lot of them, so they're quiet.
	&"customer_call": {n = 3, db = -11.0, pitch = 0.04, reach = 11.0},
	&"customer_mm": {n = 3, db = -13.0, pitch = 0.04, reach = 9.0},
	&"customer_gasp": {n = 3, db = -8.0, pitch = 0.05, reach = 12.0},
	&"cutlery": {n = 6, db = -16.0, pitch = 0.08, reach = 9.0},
	&"munch": {n = 4, db = -13.0, pitch = 0.08, reach = 7.0},
	&"slurp": {n = 3, db = -15.0, pitch = 0.06, reach = 7.0},
	&"plate_down": {n = 3, db = -10.0, pitch = 0.05, reach = 11.0},
	# The player.
	&"peek_in": {n = 1, db = -16.0, pitch = 0.03},
	&"peek_out": {n = 1, db = -18.0, pitch = 0.03},
	&"change_clothes": {n = 2, db = -7.0, pitch = 0.04, reach = 10.0},
	&"splash": {n = 2, db = -4.0, pitch = 0.05, reach = 20.0},
	&"flush": {n = 1, db = -9.0, pitch = 0.0},
	# Menus.
	&"ui_move": {n = 1, db = -15.0, pitch = 0.02},
	&"ui_select": {n = 1, db = -10.0, pitch = 0.0},
	&"ui_back": {n = 1, db = -10.0, pitch = 0.0},
	# Stings.
	&"sting_spotted": {n = 1, db = -4.0, pitch = 0.0},
	&"sting_caught": {n = 1, db = -3.0, pitch = 0.0},
	&"sting_win": {n = 1, db = -3.0, pitch = 0.0},
	&"sting_goal": {n = 1, db = -8.0, pitch = 0.0},
}

## Loops in the world have a reach; the others are everywhere (see LevelSound).
const LOOPS := {
	&"fridge": {db = -12.0, reach = 7.0},
	&"ac_unit": {db = -11.0, reach = 8.0},
	&"neon": {db = -23.0, reach = 5.0},
	&"sizzle": {db = -14.0, reach = 9.0},
	&"fountain": {db = -8.0, reach = 13.0},
	&"motor": {db = -19.0, reach = 8.0},
	&"servers": {db = -14.0, reach = 7.0},
	&"outdoors": {db = -14.0},
	&"room": {db = -27.0},
	&"crowd": {db = -13.0},
}

## Each surface's footsteps, by the name of its floor in a level (LevelSound looks it up).
## A floor that isn't here sounds like concrete.
const FLOORS := {
	&"DiningFloor": &"step_tile", &"KitchenFloor": &"step_tile", &"KitchenFloorBack": &"step_tile",
	&"LobbyFloor": &"step_tile", &"RestroomFloor": &"step_tile", &"CorridorFloor": &"step_tile",
	&"HallFloor": &"step_carpet", &"HallwayFloor": &"step_carpet", &"OfficeFloor": &"step_carpet",
	&"Carpet": &"step_carpet",
	&"OpenPlanFloor": &"step_carpet", &"CubicleFloor": &"step_carpet", &"MeetingFloor": &"step_carpet",
	&"BoardroomFloor": &"step_carpet", &"ReceptionFloor": &"step_tile", &"BreakRoomFloor": &"step_tile",
	&"PassageFloor": &"step_carpet",
	&"PassageFloorHall": &"step_carpet", &"SecurityFloor": &"step_tile", &"ServerFloor": &"step_metal",
	&"ArchiveFloor": &"step_wood", &"PrintFloor": &"step_tile",
	&"DirtFloor": &"step_grass", &"PlyFloor": &"step_wood", &"SlabFloor": &"step_concrete",
	&"CabinFloor": &"step_wood", &"DirtFloorLanding": &"step_grass", &"ShaftFloor": &"step_concrete",
	&"FoyerFloor": &"step_tile", &"GalleryFloor": &"step_wood", &"ExhibitFloor": &"step_wood",
	&"RotundaFloor": &"step_tile", &"StoreFloor": &"step_concrete", &"ShopFloor": &"step_carpet",
	&"WaitingFloor": &"step_tile", &"WardFloor": &"step_tile", &"ClinicFloor": &"step_tile",
	&"TheatreFloor": &"step_tile", &"SluiceFloor": &"step_concrete",
	&"DanceFloor": &"step_wood", &"RestaurantFloor": &"step_wood", &"StaffRoomFloor": &"step_wood",
	&"Grass": &"step_grass", &"FarGrass": &"step_grass", &"MownStripes": &"step_grass",
}
const DEFAULT_STEP := &"step_concrete"

const WORLD_BUS := &"World"
const MUFFLED_BUS := &"BehindWall"
const EFFECTS_BUS := &"Effects"
## The player's ears are in this group (AudioListener3D).
const EARS := &"ears"
## Physics layers that muffle a sound: Environment and Door.
const WALLS := 1 | 64
## Rays to a sound run at about this height, over the tables and counters.
const EAR_HEIGHT := 1.4
## Full volume within this many metres, then falling away.
const FULL_VOLUME := 3.0

static var _streams := {}
static var _last := {}


## Plays a sound that isn't anywhere in particular, after `delay` seconds. It carries on
## through pauses and changes of scene.
static func play(sound: StringName, delay := 0.0) -> void:
	if Soundtrack.instance == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = _pick(sound)
	player.volume_db = SOUNDS[sound].db
	player.pitch_scale = _stray(sound)
	player.bus = EFFECTS_BUS
	_start(player, Soundtrack.instance, delay)


## Plays a sound coming from a node in the world, `height` above it. Louder or quieter by
## `gain` dB, higher or lower by `pitch` times. through_pause keeps it going behind the pause
## an end screen makes. Returns false if it's too far away to hear.
static func play_at(sound: StringName, from: Node3D, height := 1.0, gain := 0.0, pitch := 1.0,
		through_pause := false) -> bool:
	if Engine.is_editor_hint() or not from.is_inside_tree():
		return false
	var info: Dictionary = SOUNDS[sound]
	var ears := find_ears(from)
	if ears and ears.global_position.distance_to(from.global_position) > info.reach:
		return false
	var player := AudioStreamPlayer3D.new()
	player.stream = _pick(sound)
	player.volume_db = info.db + gain
	player.pitch_scale = _stray(sound) * pitch
	player.unit_size = FULL_VOLUME
	player.max_db = player.volume_db  # Otherwise it goes on getting louder up close.
	player.max_distance = info.reach
	# How far away it is shows in the volume. Dullness is kept for walls.
	player.attenuation_filter_db = 0.0
	player.bus = bus_for(from, ears)
	player.position.y = height
	if through_pause:
		player.process_mode = Node.PROCESS_MODE_ALWAYS
	_start(player, from)
	return true


static func loop(sound: StringName) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(LOOP % sound)
	stream.loop = true
	return stream


## Lets go of the loaded files when the game quits, or Godot reports them as leaked.
static func forget() -> void:
	_streams.clear()


## The listener where the player's ears are, or null in a scene without one.
static func find_ears(near: Node) -> Node3D:
	return near.get_tree().get_first_node_in_group(EARS)


## The bus for a sound at a node: the muffled one if there's a wall or a shut door in the way.
static func bus_for(source: Node3D, ears: Node3D) -> StringName:
	return MUFFLED_BUS if ears and is_behind_wall(source, ears.global_position) else WORLD_BUS


static func is_behind_wall(source: Node3D, ears: Vector3) -> bool:
	if not source.is_inside_tree():
		return false
	var to := source.global_position
	to.y = maxf(to.y, EAR_HEIGHT)
	var ray := PhysicsRayQueryParameters3D.create(ears, to, WALLS)
	var hit := source.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return false
	# A door or a fridge doesn't muffle itself, nor does a wall a thing stands against.
	var maker: Node = source.get_parent() if source is AudioStreamPlayer3D else source
	return not maker.is_ancestor_of(hit.collider) and hit.position.distance_to(to) > 0.3


static func _start(player: Node, parent: Node, delay := 0.0) -> void:
	player.finished.connect(player.queue_free)
	# Internal, so it never shows up among a node's own children or gets saved with it.
	parent.add_child(player, false, Node.INTERNAL_MODE_BACK)
	if delay > 0.0:
		player.create_tween().tween_callback(player.play).set_delay(delay)
	else:
		player.play()


## A variation, never the same one twice running.
static func _pick(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		var streams: Array[AudioStream] = []
		for i in SOUNDS[sound].n:
			streams.append(load(ONE_SHOT % [sound, i + 1]))
		_streams[sound] = streams
	var count: int = _streams[sound].size()
	var pick := randi() % count
	if count > 1 and pick == _last.get(sound, -1):
		pick = (pick + 1 + randi() % (count - 1)) % count
	_last[sound] = pick
	return _streams[sound][pick]


static func _stray(sound: StringName) -> float:
	var amount: float = SOUNDS[sound].pitch
	return randf_range(1.0 - amount, 1.0 + amount)

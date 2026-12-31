extends Node
## Sound effects, ambience and music (autoload "Sfx"). Files named x_1, x_2, ...
## are variations of "x": one is picked at random, never the same twice in a row.

const DIR := "res://assets/audio"
const WORLDS := { # ambience, music, room size, echo
	"camp": ["amb_camp", "camp", 0.30, 0.05], "tutorial": ["amb_creek", "camp", 0.32, 0.05], "creek": ["amb_creek", "calm", 0.35, 0.06],
	"switchworks": ["amb_workshop", "camp", 0.55, 0.14], "lighthouse": ["amb_coast", "calm", 0.35, 0.05],
	"floodworks": ["amb_flood", "calm", 0.60, 0.14], "skyrail": ["amb_sky", "calm", 0.40, 0.06],
	"grove": ["amb_grove", "deep", 0.55, 0.12], "ruins": ["amb_creek", "calm", 0.40, 0.08], "lagoon": ["amb_flood", "calm", 0.42, 0.08], "meadow": ["amb_night", "deep", 0.40, 0.09], "penguins": ["amb_ice", "calm", 0.45, 0.10], "seasons": ["amb_creek", "calm", 0.40, 0.08], "mine": ["amb_mine", "deep", 0.85, 0.24],
	"observatory": ["amb_night", "deep", 0.60, 0.12],
	"cliff": ["amb_sky", "climb", 0.45, 0.08], "falls": ["amb_ice", "climb", 0.60, 0.13],
	"clockwork": ["amb_clock", "climb", 0.70, 0.18], "tree": ["amb_camp", "climb", 0.40, 0.07],
	"giant": ["amb_giant", "climb", 0.55, 0.12],
}

var _sounds := {}
var _loops := {}
var _last := {}
var _flat: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer3D] = []
var _next_flat := 0
var _next_world := 0
var _music := AudioStreamPlayer.new()
var _ambient := AudioStreamPlayer.new()
var _weather := AudioStreamPlayer.new() ## a storm over the usual background
var _storm := 0.0
var _duck := 0.0
var _reverb := AudioEffectReverb.new()
var _reported := {}
var _list := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_list = OS.get_cmdline_user_args().has("--list-sounds")
	for f: String in ResourceLoader.list_directory(DIR):
		if f.ends_with(".wav"):
			var n := f.get_basename()
			var parts := n.rsplit("_", true, 1)
			if parts.size() == 2 and parts[1].is_valid_int():
				n = parts[0]
			if not _sounds.has(n):
				_sounds[n] = []
			_sounds[n].append(load(DIR + "/" + f))
	for b: String in ["World", "Interface", "Music", "Ambience"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_reverb.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("World"), _reverb)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), AudioEffectHardLimiter.new())
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Interface"
		add_child(p)
		_flat.append(p)
	for i in 16:
		var p := AudioStreamPlayer3D.new()
		p.bus = "World"
		p.unit_size = 11.0
		p.max_db = 2.0
		p.max_distance = 60.0
		p.attenuation_filter_cutoff_hz = 20500.0
		p.panning_strength = 0.8
		add_child(p)
		_world.append(p)
	_music.bus = "Music"
	_ambient.bus = "Ambience"
	_weather.bus = "Ambience"
	add_child(_weather)
	add_child(_music)
	add_child(_ambient)
	Settings.changed.connect(_volumes)
	_volumes()


func _volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), linear_to_db(maxf(Settings.sfx, 0.0001)) + 3.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Interface"), linear_to_db(maxf(Settings.sfx, 0.0001)) + 3.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(maxf(Settings.sfx, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(Settings.music, 0.0001)) - 2.0)


func _process(delta: float) -> void:
	_duck = maxf(_duck - delta, 0.0)
	_music.volume_db = move_toward(_music.volume_db, -16.0 if _duck > 0.0 else -9.0 * _storm, delta * (60.0 if _duck > 0.0 else 9.0))


## `at` places the sound in the world; without it the sound belongs to the screen.
## A sound of an explorer's voice: "jump_", "heave_". Whoever plays the part has a voice of their own.
func speak(n: String, who: String, pitch := 1.0, db := 0.0, at := Vector3.INF) -> void:
	var v := Cast.voice(n, who)
	play(v[0], pitch * float(v[1]), db, at)


func play(n: String, pitch := 1.0, db := 0.0, at := Vector3.INF) -> void:
	if not _sounds.has(n):
		if OS.is_debug_build() and not _reported.has(n):
			_reported[n] = true
			print("NO SOUND ", n)
		return
	if _list and not _reported.has(n):
		_reported[n] = true
		print("SOUND ", n)
	if Settings.sfx <= 0.01:
		return
	var pool: Array = _sounds[n]
	var i := randi() % pool.size()
	if pool.size() > 1 and _last.get(n, -1) == i:
		i = (i + 1) % pool.size()
	_last[n] = i
	if at == Vector3.INF:
		var p := _flat[_next_flat]
		_next_flat = (_next_flat + 1) % _flat.size()
		p.stream = pool[i]
		p.pitch_scale = pitch
		p.volume_db = db
		p.play()
	else:
		var p := _world[_next_world]
		var least := INF
		for k in _world.size(): # a free one; only if all of them are busy, the one that is over next has to stop, never a long roar
			var q := _world[(_next_world + k) % _world.size()]
			if not q.playing:
				p = q
				break
			var left := q.stream.get_length() / q.pitch_scale - q.get_playback_position()
			if left < least:
				least = left
				p = q
		_next_world = (_world.find(p) + 1) % _world.size()
		p.stream = pool[i]
		p.pitch_scale = pitch
		p.volume_db = db
		p.global_position = at
		p.play()


## A looping sound for things that move for a while, see Hum.
func loop_stream(n: String) -> AudioStream:
	if not _sounds.has(n):
		play(n) # reports the missing name in debug builds
		return null
	if not _loops.has(n): # a copy: the sound itself may also be played once, and then it has to stop
		var s: AudioStreamWAV = (_sounds[n][0] as AudioStreamWAV).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		s.set_meta("n", n)
		_loops[n] = s
	return _loops[n]


func report(s: AudioStream) -> void:
	var n: String = s.get_meta("n", "")
	if _list and not _reported.has(n):
		_reported[n] = true
		print("SOUND ", n)


## Wind and rain over the usual background, 0 to 1. The music steps back for it.
func weather(k: float) -> void:
	_storm = clampf(k, 0.0, 1.0)
	if _storm < 0.01:
		_weather.stop()
		return
	if not _weather.playing:
		_loop(_weather, "amb_storm")
	_weather.volume_db = linear_to_db(_storm)


## A jingle that the music makes room for.
func jingle(n: String, seconds := 2.0) -> void:
	_duck = seconds
	play(n)


## Background, music and echo of a place.
func place(world: String) -> void:
	var w: Array = WORLDS.get(world, WORLDS.camp)
	_loop(_ambient, w[0])
	_loop(_music, w[1])
	_reverb.room_size = w[2]
	_reverb.wet = w[3]


func _loop(p: AudioStreamPlayer, n: String) -> void:
	var path := "%s/%s.ogg" % [DIR, n]
	if not ResourceLoader.exists(path):
		if OS.is_debug_build():
			print("NO SOUND ", n)
		return
	var s: AudioStreamOggVorbis = load(path)
	s.loop = true
	if p.stream != s or not p.playing:
		p.stream = s
		p.play()

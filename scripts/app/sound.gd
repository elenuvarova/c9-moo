class_name Sound
extends Node
## Sound effects and music. One small pool of players for effects so sounds
## can overlap, one player for the music loop. Missing files are skipped, so
## the game runs silently without assets (and in tests).

const SFX_DIR := "res://assets/audio/sfx/"
## The night theme loops by itself: its import sets loop_begin (after the
## intro) and the file ends exactly at the loop end, so there is no seam.
const MUSIC_PATH := "res://assets/audio/music/night.wav"
const POOL := 8
## Every effect in SFX_DIR. They and the music are loaded with the game: loaded
## at the first press, they froze the first night for a third of a second.
const NAMES: Array[StringName] = [&"bark", &"blip", &"combo", &"confirm", &"hm", &"hour", &"hum", &"lamp", &"moo", &"nerves", &"pop", &"reset", &"rooster", &"shutters", &"slipper"]
## Effects and music sit a little below full scale; dawn over a full beam still
## stacks to 1.5 times full scale, so a limiter on the Master bus holds the peaks.
const SFX_DB := -4.0
const MUSIC_DB := -12.0
## The beam hum: a loop (its import loops the whole file) that fades in and
## out over HUM_FADE seconds, so starting and stopping it does not click.
const HUM := &"hum"
const HUM_DB := -6.0
const HUM_FADE := 0.06

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _music: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _hum_gain := 0.0
## True while the beam hum is wanted; tests read it.
var humming := false
## Names actually played, newest last; tests read it.
var played: Array[StringName] = []
## How many effects were asked for since the start (played keeps the last 32).
var played_count := 0
## Video takes: every effect played, as [frame, name, pitch, volume_db], so
## tools/record_take.sh can mix the take's sound without an audio device.
var event_log: Array = []
var log_events := false
## The frame number written into event_log; Main sets it for takes.
var clock: Callable = Engine.get_process_frames
## True while the operator menu is open: the music and the beam hum hold
## where they are (the menu's own blips still play).
var hushed := false:
	set(value):
		hushed = value
		if _music != null:
			_music.stream_paused = value
		# The hum stops outright; the arena asks for it again every frame
		# once the game runs, and it fades back in.
		if value and _hum != null:
			_hum.stop()
## Whether the game wants music now (a night is on), whatever the menu says.
var _want_music := false
## Set from the operator menu; music() stays silent while it is off. Turned
## back on during a night, the night gets its music back.
var music_enabled := true:
	set(value):
		var was := music_enabled
		music_enabled = value
		if value != was:
			music(_want_music)


func _ready() -> void:
	_limit_master()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = SFX_DB
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	_hum = AudioStreamPlayer.new()
	add_child(_hum)
	_load_all()


func _load_all() -> void:
	if ResourceLoader.exists(MUSIC_PATH):
		_music.stream = load(MUSIC_PATH)
	var all: Array[AudioStream] = [_music.stream]
	for sfx in NAMES:
		all.append(_stream(sfx))
	for stream in to_register(all, OS.has_feature("web")):
		if not AudioServer.is_stream_registered_as_sample(stream):
			AudioServer.register_stream_as_sample(stream)


## The browser plays its own copy of each sound, made before the first night;
## making the music's is the slow part. Elsewhere there is nothing to make.
static func to_register(all: Array[AudioStream], web: bool) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	if web:
		out.assign(all.filter(func(stream: AudioStream) -> bool: return stream != null))
	return out


## Without it the loudest moments crackle on loud speakers. Bus effects do not
## run in the browser build, so this protects the desktop builds only.
static func _limit_master() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(bus, limiter)


## The beam hum, on while the beam is on. Pitch follows the load.
func hum(on: bool, pitch := 1.0) -> void:
	if log_events and on != humming:
		# Takes: the hum's stretches, so the mix can lay the loop under them.
		event_log.append([clock.call(), "hum_on" if on else "hum_off", 1.0, 0.0])
	humming = on
	if _hum == null:
		return
	_hum.pitch_scale = clampf(pitch, 0.5, 2.0)
	if on and not _hum.playing and not hushed:
		_hum.stream = _stream(HUM)
		if _hum.stream != null:
			_hum_gain = 0.0
			_hum.volume_db = linear_to_db(0.0001)
			_hum.play()


func _process(delta: float) -> void:
	if _hum == null or not _hum.playing or hushed:
		return
	_hum_gain = move_toward(_hum_gain, 1.0 if humming else 0.0, delta / HUM_FADE)
	if _hum_gain <= 0.0:
		_hum.stop()
		return
	_hum.volume_db = SFX_DB + HUM_DB + linear_to_db(_hum_gain)

## Plays an effect by file name (without extension), optionally pitched.
func play(sfx: StringName, pitch := 1.0, volume_db := 0.0) -> void:
	played.append(sfx)
	played_count += 1
	if log_events:
		event_log.append([clock.call(), String(sfx), pitch, volume_db])
	if played.size() > 32:
		played.pop_front()
	var stream := _stream(sfx)
	if stream == null or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = SFX_DB + volume_db
	p.play()


func music(on: bool) -> void:
	_want_music = on
	if _music == null:
		return
	if not on or not music_enabled:
		_music.stop()
		return
	if _music.playing:
		return
	if _music.stream != null:
		_music.play()
		_music.stream_paused = hushed # started under the menu, it waits for it to close


## Whether the night's music is heard right now.
func music_playing() -> bool:
	return _music != null and _music.playing and not _music.stream_paused


func _stream(sfx: StringName) -> AudioStream:
	if not _streams.has(sfx):
		var path := SFX_DIR + String(sfx) + ".wav"
		_streams[sfx] = load(path) if ResourceLoader.exists(path) else null
	return _streams[sfx]

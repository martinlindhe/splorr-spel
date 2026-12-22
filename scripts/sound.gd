extends Node
## Autoload "Sound": plays effects and one looping song. Files come from
## tools/build_sound.gd.

const VOICES := 14
const EFFECT_DB := -5.0
const MUSIC_DB := -13.0

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music := AudioStreamPlayer.new()
var _song := ""
var _files := {}
## When each effect last started, so a crowd of equal sounds does not pile up.
var _last := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.read()
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		v.volume_db = EFFECT_DB
		add_child(v)
		_voices.append(v)
	_music.volume_db = MUSIC_DB
	add_child(_music)


func play(effect: String, spread := 0.05) -> void:
	var now := Time.get_ticks_msec()
	if not Settings.sound or now - _last.get(effect, -1000) < 35:
		return
	_last[effect] = now
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = _file(effect)
	v.pitch_scale = randf_range(1.0 - spread, 1.0 + spread)
	v.play()


## Pew!
func pew() -> void:
	play("pew%d" % randi_range(1, 3), 0.08)


func music(song: String) -> void:
	_song = song
	if song == "" or not Settings.music:
		_music.stop()
		return
	var stream := _file(song)
	if _music.stream == stream and _music.playing:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_music.stream = stream
	_music.play()


## Call after a change in the settings.
func refresh() -> void:
	music(_song)


func hush(quiet: bool) -> void:
	_music.volume_db = MUSIC_DB - (12.0 if quiet else 0.0)


func _file(name_: String) -> AudioStreamWAV:
	if not _files.has(name_):
		_files[name_] = load("res://assets/audio/%s.wav" % name_)
	return _files[name_]

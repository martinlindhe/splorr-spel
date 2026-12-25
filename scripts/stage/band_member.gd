class_name BandMember
extends Sprite2D
## One of the five in the band: looks, skills, health and animation. Moving is done by
## Band, for the one in front as well as for those who follow.

## "face" is the row in the first frame where the portrait starts.
const LIST := [
	{"id": "guitarist", "name": "GUITARIST", "throws": "guitar", "speed": 158.0, "jump": 432.0, "rest": 0.12, "hearts": 4, "face": 22},
	{"id": "drummer", "name": "DRUMMER", "throws": "drum", "speed": 150.0, "jump": 486.0, "rest": 0.16, "hearts": 4, "face": 24},
	{"id": "soundartist", "name": "SOUND ARTIST", "throws": "noise", "speed": 192.0, "jump": 432.0, "rest": 0.22, "hearts": 4, "face": 22},
	{"id": "keyboardist", "name": "KEYBOARDIST", "throws": "keyboard", "speed": 146.0, "jump": 420.0, "rest": 0.05, "hearts": 4, "face": 24},
	{"id": "bassist", "name": "BASSIST", "throws": "bolt", "speed": 142.0, "jump": 426.0, "rest": 0.24, "hearts": 6, "face": 23},
]
const SHEETS := {
	"guitarist": preload("res://assets/band/guitarist.png"), "drummer": preload("res://assets/band/drummer.png"),
	"soundartist": preload("res://assets/band/soundartist.png"), "keyboardist": preload("res://assets/band/keyboardist.png"),
	"bassist": preload("res://assets/band/bassist.png"),
}
## Frames in one direction. See tools/band_art.gd.
const FRAMES := 71
const IDLE_TIMES: Array[float] = [0.9, 0.25, 0.9, 0.14]
const WALK_STEPS: Array[float] = [6, 5, 4, 5, 6, 5, 4, 5]
## Pull back, swing, let go, follow through (held a little longer), recover.
const ATTACK_TIMES: Array[float] = [0.09, 0.05, 0.06, 0.13, 0.05]
const RELEASE := 0.14
const PLAY_SECONDS := 0.197

var info: Dictionary
var hearts := 0
var facing := 1
## Feet, before rounding to whole pixels.
var at := Vector2.ZERO
var on_floor := true
## Shrinks to zero while two members change places.
var slide := Vector2.ZERO
var hurt := 0.0
var playing := false
## False while they are still on their way, at the start of the level.
var visible_in_scene := true

var _attack := -1.0
var _rest := 0.0
var _walked := 0.0
var _clock := 0.0
var _speed := 0.0
var _rising := false


func _init(number: int) -> void:
	info = LIST[number]
	hearts = info.hearts
	texture = SHEETS[info.id]
	hframes = 16
	vframes = 9
	centered = false
	offset = Vector2(-48, -95)
	_clock = number * 0.37


func awake() -> bool:
	return hearts > 0


func can_attack() -> bool:
	return _attack < 0.0 and _rest <= 0.0 and hurt <= 0.0


func attacking() -> bool:
	return _attack >= 0.0


func start_attack() -> void:
	_attack = 0.0


func stop_attack() -> void:
	_attack = -1.0


## Moves the animation on. Returns true at the moment the instrument leaves the hands.
func animate(delta: float, moved: float) -> bool:
	var released := false
	_clock += delta
	_rest = maxf(0.0, _rest - delta)
	hurt = maxf(0.0, hurt - delta)
	slide = slide.move_toward(Vector2.ZERO, delta * 420.0)
	_walked = fposmod(_walked + absf(moved), 40.0)
	_speed = absf(moved) / maxf(delta, 0.0001)
	var walking := _speed > 12.0 or slide != Vector2.ZERO
	if slide != Vector2.ZERO:
		_walked = fposmod(_walked + delta * 200.0, 40.0)
	if _attack >= 0.0:
		released = _attack < RELEASE and _attack + delta >= RELEASE
		_attack += delta
		if _attack >= 0.38:
			_attack = -1.0
			_rest = info.rest
	var f := 0
	if playing:
		f = 22 + int(_clock / PLAY_SECONDS) % 4
	elif not awake():
		f = 20 + int(_clock / 0.5) % 2
	elif hurt > 0.0:
		f = 19
	elif _attack >= 0.0:
		var step := _at(ATTACK_TIMES, _attack)
		if not on_floor:
			f = 26 + step
		elif walking:
			f = 31 + step * 8 + _at(WALK_STEPS, _walked)
		else:
			f = 12 + step
	elif not on_floor:
		f = 17 if _rising else 18
	elif walking:
		f = 4 + _at(WALK_STEPS, _walked)
	else:
		f = _at(IDLE_TIMES, fmod(_clock, 2.19))
	frame = f + (0 if facing > 0 else FRAMES)
	position = (at + slide).round()
	return released


func set_air(floor_here: bool, going_up: bool) -> void:
	on_floor = floor_here
	_rising = going_up


## Which step of a list of lengths a value falls in.
func _at(lengths: Array[float], value: float) -> int:
	for i in lengths.size():
		value -= lengths[i]
		if value < 0.0:
			return i
	return lengths.size() - 1

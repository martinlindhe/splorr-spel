class_name Ship
extends Sprite2D
## The band's ship: flies, flashes its bubble and goes pew pew.

const SPEED := 205.0
## How quickly it reaches the wanted speed, per second.
const GRIP := 9.0
const FIRE_GAP := 0.17
const SAFE_SECONDS := 1.6
const MAX_HEARTS := 5
const MAX_LASER := 3
const MAX_ENERGY := 100.0
const RADIUS := 13.0
## The gun's mouth, seen from the ship's position.
const MUZZLE := Vector2(34, 16)

var at := Vector2(-60, 180)
var vel := Vector2.ZERO
var hearts := MAX_HEARTS
var laser := 1
var energy := 0.0
var safe := 0.0
## Taken over by the level: flying in at the start and off at the end.
var autopilot := true

var _reload := 0.0
var _clock := 0.0
var _hurt := 0.0


func _init() -> void:
	texture = preload("res://assets/space/ship.png")
	hframes = 4
	vframes = 5
	centered = false
	offset = Vector2(-42, -38)


func fly(delta: float, wish: Vector2, field: Rect2) -> void:
	var target := wish.limit_length() * SPEED
	# Exact for any frame rate, unlike a plain lerp.
	vel = target + (vel - target) * exp(-GRIP * delta)
	at += vel * delta
	if not autopilot:
		at = at.clamp(field.position, field.end)


## True when it is time for the next shot.
func fire(delta: float, wanted: bool) -> bool:
	_reload = maxf(0.0, _reload - delta)
	if not wanted or _reload > 0.0:
		return false
	_reload = FIRE_GAP
	return true


func charge(amount: float) -> void:
	energy = minf(MAX_ENERGY, energy + amount)


## Returns false while the ship is still protected from the last hit.
func hit() -> bool:
	if safe > 0.0 or autopilot or hearts <= 0:
		return false
	hearts -= 1
	laser = maxi(1, laser - 1)
	safe = SAFE_SECONDS
	_hurt = 0.5
	return true


func animate(delta: float) -> void:
	_clock += delta
	safe = maxf(0.0, safe - delta)
	_hurt = maxf(0.0, _hurt - delta)
	var row := 0
	if _hurt > 0.0:
		row = 4
	elif vel.y < -70.0:
		row = 1
	elif vel.y > 70.0:
		row = 2
	elif fmod(_clock, 3.1) < 0.14:
		row = 3
	frame_coords = Vector2i(int(_clock / 0.06) % 4, row)
	position = at.round()
	Level.flash(self, _hurt > 0.4)
	visible = safe <= 0.0 or _hurt > 0.3 or fmod(safe, 0.16) < 0.1

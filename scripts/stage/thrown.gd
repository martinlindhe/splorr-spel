class_name Thrown
extends Sprite2D
## Something the band threw, a blast of noise or a bolt of lightning. How it flies depends on what it is.

const KINDS := {
	"guitar": {"art": preload("res://assets/fx/guitar.png"), "frames": 8, "rows": 1, "step": 0.045, "damage": 3, "reach": Vector2(13, 13), "life": 3.0, "sound": "guitar", "cast": "sing"},
	"drum": {"art": preload("res://assets/fx/drum.png"), "frames": 8, "rows": 1, "step": 0.05, "damage": 2, "reach": Vector2(12, 12), "life": 3.2, "sound": "drum", "cast": "throw"},
	"noise": {"art": preload("res://assets/fx/noise.png"), "frames": 5, "rows": 2, "step": 0.07, "damage": 1, "reach": Vector2(20, 34), "life": 0.35, "sound": "hit", "cast": "noise"},
	"keyboard": {"art": preload("res://assets/fx/keyboard.png"), "frames": 8, "rows": 1, "step": 0.03, "damage": 2, "reach": Vector2(15, 10), "life": 2.4, "sound": "keys", "cast": "throw"},
	"bolt": {"art": preload("res://assets/fx/bolt.png"), "frames": 4, "rows": 2, "step": 0.04, "damage": 2, "reach": Vector2(24, 10), "life": 0.42, "sound": "hit", "cast": "bass"},
}

var kind := ""
var info: Dictionary
var at := Vector2.ZERO
var vel := Vector2.ZERO
var dir := 1
var gone := false
## Already hit something, now just falling out of the picture.
var spent := false
## Monsters hit so far, so nobody is hit twice by the same bounce.
var met := {}

var _age := 0.0
var _bounces := 0
var _back := false


func _init(what: String, from: Vector2, way: int, push: float) -> void:
	kind = what
	info = KINDS[what]
	texture = info.art
	hframes = info.frames
	vframes = info.rows
	at = from
	dir = way
	match kind:
		"guitar":
			vel = Vector2(way * 330.0 + push, -150.0)
		"drum":
			vel = Vector2(way * 190.0 + push, -190.0)
		"noise":
			vel = Vector2(way * 190.0 + push, 0)
			at += Vector2(way * 26, -4)
		"keyboard":
			vel = Vector2(way * 440.0, 0)
			at.y += 8.0
		"bolt":
			# From the bass on the hip, straight on through everything.
			vel = Vector2(way * 540.0, 0)
			at += Vector2(way * 20, 15)


## Returns true when it bounced or landed, for sound and sparks.
func tick(delta: float, map: StageMap, thrower: Vector2) -> bool:
	_age += delta
	var landed := false
	match kind:
		"guitar":
			_fall(delta, 560.0)
			if not spent and map.solid(_cell(at)):
				landed = true
				spend()
		"drum":
			_fall(delta, 900.0)
			if not spent:
				landed = _bounce(map)
		"noise":
			at += vel * delta
		"bolt":
			at += vel * delta
			if map.solid(_cell(at + Vector2(dir * 14, 0))):
				landed = true
				gone = true
		"keyboard":
			# Out, a moment still in the air, and back to the hand.
			if not _back:
				vel.x = move_toward(vel.x, 0.0, 760.0 * delta)
				if map.solid(_cell(at + Vector2(dir * 14, 0))):
					vel.x = 0.0
					landed = true
				if vel.x == 0.0:
					_back = true
					met.clear()
			else:
				vel = vel.move_toward((thrower - at).normalized() * 460.0, 1500.0 * delta)
				gone = at.distance_to(thrower) < 24.0
			at += vel * delta
	if _age > info.life or at.y > StageMap.FLOOR_Y + 300.0:
		gone = true
	var f := int(_age / info.step)
	# Everything that spins turns the way it was thrown.
	var turn := f if kind == "bolt" else f * dir
	frame_coords = Vector2i(mini(f, 4) if kind == "noise" else posmod(turn, info.frames), 0)
	if info.rows == 2:
		frame_coords.y = 0 if dir > 0 else 1
	position = at.round()
	return landed


func _cell(point: Vector2) -> Vector2i:
	return Vector2i((point / StageMap.TILE).floor())


func _fall(delta: float, gravity: float) -> void:
	at += vel * delta + Vector2(0, 0.5 * gravity * delta * delta)
	vel.y += gravity * delta


func _bounce(map: StageMap) -> bool:
	if vel.y > 0.0:
		var ground := map.floor_between(at.x, 5.0, at.y + 12.0 - vel.y * 0.034, at.y + 12.0, false)
		if ground < INF:
			at.y = ground - 12.0
			vel.y = -290.0
			_bounces += 1
			met.clear()
			if _bounces > 4:
				spend()
			return true
	if map.solid(_cell(at + Vector2(signf(vel.x) * 12.0, 0))):
		vel.x = -vel.x
		dir = -dir
		return true
	return false


## Bounces up off whatever it hit and falls through the street.
func spend() -> void:
	spent = true
	vel = Vector2(-dir * 70.0, -230.0)


func box() -> Rect2:
	return Rect2(at - info.reach, info.reach * 2.0)

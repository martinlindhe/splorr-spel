class_name Monster
extends Sprite2D
## A monster from outer space, loose in the street. "at" is at its feet, or below its
## arms for the floater.

signal spat(from: Vector2, vel: Vector2)

const KINDS := {
	# box: half width and height. head: everything higher than this above the feet.
	"slime": {"art": preload("res://assets/foes/slime.png"), "frames": 6, "cell": Vector2(60, 48), "foot": Vector2(30, 45), "half": 17.0, "tall": 27.0, "head": 16.0, "hp": 5, "score": 200, "tone": Palette.LIME},
	"floater": {"art": preload("res://assets/foes/floater.png"), "frames": 8, "cell": Vector2(56, 68), "foot": Vector2(28, 42), "half": 16.0, "tall": 32.0, "head": 14.0, "hp": 4, "score": 250, "tone": Palette.PINK},
	"crab": {"art": preload("res://assets/foes/crab.png"), "frames": 7, "cell": Vector2(76, 56), "foot": Vector2(38, 53), "half": 22.0, "tall": 44.0, "head": 27.0, "hp": 6, "score": 300, "tone": Palette.ORANGE},
	"worm": {"art": preload("res://assets/foes/worm.png"), "frames": 7, "cell": Vector2(64, 76), "foot": Vector2(32, 73), "half": 15.0, "tall": 58.0, "head": 33.0, "hp": 6, "score": 300, "tone": Palette.SKY},
}
const GRAVITY := 900.0

var kind := ""
var info: Dictionary
var body: Body
var hp := 1
var facing := -1
var tucked := false
## Part of the last fight: awake from the start, and never strays far from the band.
var hunts := false

var _age := 0.0
var _clock := 0.0
var _white := 0.0
var _home := Vector2.ZERO
var _diving := false
var _spit := -1.0
var _awake := false
var _pushed := 0.0
var _hero := Vector2.ZERO


func _init(what: String, map: StageMap, feet: Vector2) -> void:
	kind = what
	info = KINDS[what]
	texture = info.art
	hframes = info.frames
	vframes = 2
	centered = false
	offset = -info.foot
	hp = info.hp
	body = Body.new(map, feet, info.half, info.tall)
	_home = feet
	_clock = fmod(feet.x * 0.013, 1.0)


## Middle of the body.
func middle() -> Vector2:
	return body.at - Vector2(0, info.tall / 2.0)


func box() -> Rect2:
	var tall: float = 28.0 if tucked else info.tall
	return Rect2(body.at.x - info.half, body.at.y - tall, info.half * 2.0, tall)


func tick(delta: float, hero: Vector2) -> void:
	_white = maxf(0.0, _white - delta)
	_hero = hero
	_awake = _awake or hunts or absf(hero.x - body.at.x) < 420.0
	if _awake:
		_age += delta
		_clock += delta
		_pushed = maxf(0.0, _pushed - delta)
		match kind:
			"slime":
				_hop(delta, hero)
			"floater":
				_float(delta, hero)
			"crab":
				_patrol(delta)
			"worm":
				_lurk(delta, hero)
	_show()


## Breathes on the spot while the band is arriving.
func wait(delta: float) -> void:
	_age += delta
	_show()


func _hop(delta: float, hero: Vector2) -> void:
	if body.on_floor and _pushed <= 0.0:
		body.vel.x = 0.0
		if absf(hero.x - body.at.x) > 6.0:
			facing = int(signf(hero.x - body.at.x))
		if _clock > 1.15:
			_clock = 0.0
			body.vel = Vector2(facing * 105.0, -285.0)
			# Never hops into the water.
			if _hole_ahead(facing * 62.0):
				body.vel.x = 0.0
	body.move(delta, GRAVITY)


func _hole_ahead(step: float) -> bool:
	return body.map.floor_between(body.at.x + step, 4.0, body.at.y, body.at.y + 200.0, false) == INF


func _float(delta: float, hero: Vector2) -> void:
	facing = int(signf(hero.x - body.at.x)) if absf(hero.x - body.at.x) > 4.0 and not _diving else facing
	if _diving:
		body.at += body.vel * delta
		if _clock > 0.75 or body.at.y > StageMap.FLOOR_Y - 14.0:
			_diving = false
			_clock = 0.0
		return
	var goal := Vector2(hero.x if hunts else clampf(hero.x, _home.x - 190.0, _home.x + 190.0), _home.y + sin(_age * 2.4) * 10.0)
	body.at.x = move_toward(body.at.x, goal.x, 58.0 * delta)
	body.at.y = move_toward(body.at.y, goal.y, 90.0 * delta)
	if _clock > 1.7 and absf(hero.x - body.at.x) < 110.0 and hero.y > body.at.y:
		_diving = true
		_clock = 0.0
		body.vel = (hero + Vector2(0, -26) - body.at).normalized() * 230.0


## Tucks its eyes in now and then. Only the eyes are soft.
func _patrol(delta: float) -> void:
	tucked = fmod(_age, 4.2) > 3.2
	if tucked and _pushed <= 0.0:
		body.vel.x = 0.0
	elif _pushed <= 0.0:
		if hunts and absf(_hero.x - body.at.x) > 130.0:
			facing = 1 if _hero.x > body.at.x else -1
		body.vel.x = facing * (62.0 if hunts else 44.0)
	var ahead := body.map.floor_between(body.at.x + facing * (info.half + 2.0), 1.0, body.at.y, body.at.y + 0.5, false)
	if body.on_floor and _pushed <= 0.0 and ahead == INF:
		facing = -facing
		body.vel.x = 0.0
	body.move(delta, GRAVITY)
	if body.wall != 0 and _pushed <= 0.0:
		facing = -body.wall


func _lurk(delta: float, hero: Vector2) -> void:
	facing = 1 if hero.x > body.at.x else -1
	if _spit >= 0.0:
		var before := _spit
		_spit += delta
		if before < 0.45 and _spit >= 0.45:
			var from := body.at + Vector2(facing * 18, -48)
			# Lobbed so that it comes down where the leader stands now.
			var fall := 0.95
			spat.emit(from, Vector2(clampf((hero.x - from.x) / fall, -260.0, 260.0), (hero.y - 26.0 - from.y) / fall - 0.5 * 520.0 * fall))
		if _spit > 0.85:
			_spit = -1.0
			_clock = 0.0
	elif _clock > 1.7 and absf(hero.x - body.at.x) < 330.0:
		_spit = 0.0


func _show() -> void:
	var f := 0
	match kind:
		"slime":
			f = 5 if _white > 0.0 else 4 if not body.on_floor else [0, 1, 2, 3][int(_age / 0.17) % 4]
		"floater":
			f = 6 + int(_age / 0.08) % 2 if _diving else int(_age / 0.13) % 6
		"crab":
			f = 6 if tucked else int(_age / 0.10) % 6
		"worm":
			f = 4 + (0 if _spit < 0.4 else 1 if _spit < 0.62 else 2) if _spit >= 0.0 else [0, 1, 2, 1, 0, 3][int(_age / 0.24) % 6]
	frame_coords = Vector2i(f, 0 if facing > 0 else 1)
	if kind == "worm":
		# Its hole is off the middle of the picture.
		offset.x = -28 if facing > 0 else -36
	position = body.at.round()
	Level.flash(self, _white > 0.0)


## "high" is the top of the thing that hits. Returns the damage done, doubled for a hit
## on the head; 0 when it bounced off armour.
func strike(damage: int, high: float, push: int, piercing := false) -> int:
	var head: bool = body.at.y - high > info.head
	if kind == "crab" and not piercing and (tucked or not head):
		return 0
	if head and not tucked:
		damage *= 2
	hp -= damage
	_white = 0.08
	if kind != "worm":
		_pushed = 0.22
		body.vel = Vector2(push * 120.0, -90.0 if kind != "floater" else 0.0)
		_diving = false
	return damage


func was_head(high: float) -> bool:
	return body.at.y - high > info.head and not tucked

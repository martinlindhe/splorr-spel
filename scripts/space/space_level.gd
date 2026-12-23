class_name SpaceLevel
extends Level
## Level 1: fly to the right through space monsters, then beat the space ant.

## The start screen's star layers, from the farthest to the nearest, and their speeds.
const STARS := [preload("res://assets/space/stars_1.png"), preload("res://assets/space/stars_2.png"), preload("res://assets/space/stars_3.png")]
const STAR_SPEEDS: Array[float] = [4.0, 11.0, 23.0]

enum Phase { START, FLY, BOSS, WON, LOST }
enum Pickup { HEART, LASER, BATTERY }

const BOSS_TIME := 66.0
## Room for the ship inside the 360 pixels tall field. The top is kept free for the status bar.
const EDGE := Vector2(46, 34)
const TOP := 58.0

## [second, kind, height 0..1, how many, seconds between, height step, pickup]
## The last one of a group carries the pickup.
const WAVES := [
	[2.5, "jelly", 0.35, 3, 0.7, 0.0, -1],
	[6.0, "jelly", 0.7, 3, 0.7, 0.0, Pickup.LASER],
	[10.0, "rock_big", 0.3, 1, 0.0, 0.0, -1],
	[11.5, "rock_small", 0.6, 3, 0.5, 0.12, -1],
	[14.5, "flyling", 0.2, 4, 0.45, 0.18, Pickup.BATTERY],
	[19.0, "bat_eye", 0.35, 1, 0.0, 0.0, -1],
	[21.0, "jelly", 0.75, 4, 0.6, -0.03, Pickup.HEART],
	[25.5, "rock_big", 0.65, 2, 1.6, -0.4, -1],
	[28.0, "flyling", 0.8, 5, 0.35, -0.14, Pickup.LASER],
	[32.0, "bat_eye", 0.3, 2, 0.8, 0.35, Pickup.BATTERY],
	[36.0, "jelly", 0.2, 3, 0.5, 0.0, -1],
	[36.4, "jelly", 0.8, 3, 0.5, 0.0, -1],
	[40.0, "rock_big", 0.2, 3, 1.1, 0.28, Pickup.HEART],
	[42.0, "flyling", 0.5, 6, 0.4, 0.0, -1],
	[46.5, "bat_eye", 0.2, 3, 0.7, 0.28, Pickup.LASER],
	[51.0, "rock_small", 0.1, 8, 0.28, 0.11, -1],
	[54.0, "flyling", 0.15, 4, 0.3, 0.05, -1],
	[55.5, "flyling", 0.85, 4, 0.3, -0.05, Pickup.BATTERY],
	[58.5, "jelly", 0.3, 5, 0.5, 0.1, Pickup.HEART],
]

var phase := Phase.START
var ship := Ship.new()
var boss: SpaceAnt
var foes: Array[SpaceFoe] = []

var _shots: Array[Dictionary] = []
var _acid: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
var _layers: Array[Dictionary] = []
var _field := Node2D.new()
var _clock := 0.0
## How far the sky has gone by, in seconds at full speed.
var _travel := 0.0
var _boarding: Boarding
## Hides the drifting stars behind the planet, on the start screen only.
var _planet: Sprite2D
var beaten := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 20
	var sky := _layer(preload("res://assets/space/space_sky.png"), 0.0)
	sky.region_enabled = false
	_layer(preload("res://assets/space/nebula.png"), 9.0)
	_layer(preload("res://assets/space/space_far.png"), 24.0)
	_layer(preload("res://assets/space/space_near.png"), 130.0)
	add_child(_field)
	_field.add_child(ship)
	_field.add_child(effects)
	_layer(preload("res://assets/space/space_front.png"), 210.0)
	for w in WAVES:
		for i in w[3]:
			_queue.append({"time": w[0] + i * w[4], "kind": w[1], "y": lerpf(50.0, 330.0, clampf(w[2] + i * w[5], 0.0, 1.0)),
				"drop": w[6] if i == w[3] - 1 else -1})
	_queue.sort_custom(func(a, b): return a.time < b.time)


func _layer(art: Texture2D, speed: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = art
	s.centered = false
	s.region_enabled = true
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(s)
	_layers.append({"sprite": s, "speed": speed})
	return s


## How far to the boss, 0 to 1.
func progress() -> float:
	return 1.0 if beaten else clampf(_clock / BOSS_TIME, 0.0, 1.0)


## The start screen: drifting stars, and the band walking in and climbing aboard.
func start_screen() -> void:
	_queue.clear()
	_clock = -INF
	ship.at = Boarding.CRUISE
	# Starts where the big station hangs to the right of the dock.
	_travel = 41.0
	for i in 3:
		var stars := _layer(STARS[i], STAR_SPEEDS[i])
		move_child(stars, i + 1)
		_layers.insert(i + 1, _layers.pop_back())
	_planet = Sprite2D.new()
	_planet.texture = preload("res://assets/space/planet.png")
	_planet.centered = false
	add_child(_planet)
	move_child(_planet, 4)
	_boarding = Boarding.new()
	_field.add_child(_boarding)
	_field.move_child(_boarding, 0)


func start_at_boss() -> void:
	_clock = BOSS_TIME - 0.5
	_queue.clear()


# --- Every frame ------------------------------------------------------------

func _step(delta: float, input: Controls) -> void:
	_clock += delta
	_travel += delta * (_boarding.pace if _boarding else 1.0)
	_fly(delta, input)
	if phase in [Phase.FLY, Phase.BOSS]:
		_spawn()
		_shoot(delta, input)
	for f in foes:
		f.tick(delta, ship.at, view.x)
		if f.wants_shot:
			_throw(f.at + Vector2(-10, 0), (ship.at - f.at).normalized() * 135.0, "eye")
	if boss:
		boss.tick(delta, view.x)
		# The last tick of the fight removes the boss.
		if boss and boss.state == SpaceAnt.State.DYING:
			_die_slowly(delta)
	_move_shots(delta)
	_move_acid(delta)
	_move_pickups(delta)
	_crash()
	ship.animate(delta)
	if _boarding:
		_boarding.tick(delta, ship, view.x)
	if ship.hearts <= 0 and phase != Phase.LOST:
		_lose()


func _fly(delta: float, input: Controls) -> void:
	var wish := input.move
	if _boarding:
		return
	match phase:
		Phase.START:
			wish = Vector2(0.75, 0)
			if ship.at.x > 120.0:
				ship.autopilot = false
				phase = Phase.FLY
		Phase.WON:
			wish = Vector2(0, 0) if _clock < 1.2 else Vector2(2, 0)
			if _clock > 1.2:
				ship.at.x += (_clock - 1.2) * 420.0 * delta
			if ship.at.x > view.x + 90.0:
				phase = Phase.LOST
				finished.emit()
		Phase.LOST:
			return
	ship.fly(delta, wish, Rect2(EDGE.x, TOP, view.x - EDGE.x * 2.0, FIELD - TOP - EDGE.y))


func _spawn() -> void:
	while _queue and _queue[0].time <= _clock:
		var q: Dictionary = _queue.pop_front()
		var f := SpaceFoe.new(q.kind, Vector2(view.x + 40, q.y))
		f.drop = q.drop
		_add_foe(f)
	if phase == Phase.FLY and _clock > BOSS_TIME:
		phase = Phase.BOSS
		boss = SpaceAnt.new()
		boss.at = Vector2(view.x + 190, 176)
		boss.spat.connect(_on_spat)
		boss.wing_lost.connect(_on_wing_lost)
		boss.beaten.connect(_on_beaten)
		_field.add_child(boss)
		_field.move_child(boss, 0)
		Sound.play("roar", 0.0)


func _add_foe(f: SpaceFoe) -> void:
	foes.append(f)
	_field.add_child(f)
	_field.move_child(f, 0)


func _shoot(delta: float, input: Controls) -> void:
	if ship.autopilot:
		return
	var from := ship.at + Ship.MUZZLE
	if input.special and ship.energy >= Ship.MAX_ENERGY:
		ship.energy = 0.0
		_shot(from + Vector2(6, -14), Vector2(430, 0), "mega")
		Sound.play("mega", 0.0)
		shake(0.3)
	if ship.fire(delta, input.attack):
		match ship.laser:
			1:
				_shot(from, Vector2(560, 0), "laser")
			2:
				_shot(from + Vector2(0, -5), Vector2(560, 0), "laser")
				_shot(from + Vector2(0, 5), Vector2(560, 0), "laser")
			_:
				_shot(from, Vector2(580, 0), "laser")
				_shot(from + Vector2(-4, -6), Vector2(560, -70), "laser")
				_shot(from + Vector2(-4, 6), Vector2(560, 70), "laser")
		effects.sparks(from, 2, Palette.CREAM, 50.0, 0.0, Vector2(120, 0))
		Sound.pew()


func _shot(from: Vector2, vel: Vector2, kind: String) -> void:
	var s := Sprite2D.new()
	if kind == "mega":
		s.texture = preload("res://assets/fx/mega.png")
		s.hframes = 4
	else:
		s.texture = preload("res://assets/fx/laser.png")
		s.vframes = 3
		s.frame = ship.laser - 1
	_field.add_child(s)
	s.position = from.round()
	_shots.append({"sprite": s, "at": from, "vel": vel, "mega": kind == "mega", "age": 0.0, "met": {}})


func _throw(from: Vector2, vel: Vector2, kind: String) -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://assets/fx/acid.png") if kind == "acid" else preload("res://assets/fx/eye_shot.png")
	s.hframes = 4 if kind == "acid" else 2
	_field.add_child(s)
	s.position = from.round()
	_acid.append({"sprite": s, "at": from, "vel": vel, "age": 0.0, "kind": kind})


# --- Things that fly --------------------------------------------------------

func _move_shots(delta: float) -> void:
	for s in _shots:
		s.age += delta
		s.at += s.vel * delta
		s.sprite.position = (s.at as Vector2).round()
		if s.mega:
			s.sprite.frame = int(s.age / 0.05) % 4
		var gone: bool = s.at.x > view.x + 40
		var reach := 18.0 if s.mega else 4.0
		for f in foes:
			if gone or f.hp <= 0 or s.met.has(f):
				continue
			var d: Vector2 = f.at - s.at
			if absf(d.x) < f.radius + reach and absf(d.y) < f.radius + (40.0 if s.mega else 3.0):
				s.met[f] = true
				_hurt_foe(f, 8 if s.mega else 1, s.at)
				gone = not s.mega
		if boss and not gone:
			gone = _hit_boss(s, reach)
		s["gone"] = gone
	_shots = _sweep(_shots)
	foes = foes.filter(func(f): return is_instance_valid(f) and not f.is_queued_for_deletion())


## Returns true when the shot is used up.
func _hit_boss(s: Dictionary, reach: float) -> bool:
	if s.mega:
		# The wall of light burns every part it passes, once each.
		for part in 7:
			var middle := boss.at + (AntShape.target(part) if part < 6 else SpaceAnt.HEAD)
			if not s.met.has(part) and absf(middle.x - s.at.x) < 20.0 and absf(middle.y - s.at.y) < 58.0:
				if part < 6 and boss.wings[part] <= 0:
					continue
				s.met[part] = true
				if boss.hit(part, 7):
					effects.sparks(middle, 8, Palette.WHITE, 150.0)
		return false
	var part := boss.part_at(s.at, reach)
	if part < 0:
		return false
	if boss.hit(part, 1):
		effects.sparks(s.at, 3, Palette.ICE if part < 6 else Palette.AMBER, 90.0)
		Sound.play("hit")
		score += 10
	else:
		effects.sparks(s.at, 3, Palette.WHITE, 130.0, 0.0, Vector2(-120, 0))
		Sound.play("tink")
	return true


func _hurt_foe(f: SpaceFoe, damage: int, where: Vector2) -> void:
	if not f.hit(damage):
		effects.sparks(where, 3, SpaceFoe.TONES[f.kind], 90.0)
		Sound.play("hit")
		return
	score += f.points()
	ship.charge(9.0)
	effects.boom(f.at)
	effects.sparks(f.at, 10, SpaceFoe.TONES[f.kind], 170.0)
	effects.word(f.at, str(f.points()))
	Sound.play("boom" if f.kind == "rock_big" else "pop")
	if f.drop >= 0:
		_drop(f.at, f.drop)
	if f.kind == "rock_big":
		for i in 3:
			var small := SpaceFoe.new("rock_small", f.at + Vector2(0, (i - 1) * 14))
			small.vel = Vector2(-80 - i * 18, (i - 1) * 60)
			_add_foe(small)
	f.queue_free()


func _drop(at: Vector2, kind: int) -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://assets/fx/pickups.png")
	s.hframes = 4
	s.vframes = 4
	s.frame_coords = Vector2i(0, kind)
	_field.add_child(s)
	_pickups.append({"sprite": s, "at": at, "age": 0.0, "kind": kind})


func _move_acid(delta: float) -> void:
	for a in _acid:
		a.age += delta
		a.at += a.vel * delta
		a.sprite.position = (a.at as Vector2).round()
		a.sprite.frame = int(a.age / 0.08) % a.sprite.hframes
		a["gone"] = a.at.x < -20 or a.at.y < -60 or a.at.y > FIELD + 60 or a.at.x > view.x + 60
		for s in _shots:
			# The big shot wipes everything out of its way.
			if s.mega and absf(s.at.x - a.at.x) < 22.0 and absf(s.at.y - a.at.y) < 46.0:
				a.gone = true
				effects.sparks(a.at, 4, Palette.LIME, 80.0)
		if not a.gone and a.at.distance_to(ship.at) < Ship.RADIUS + 4.0:
			_hurt_ship()
			a.gone = true
			effects.sparks(a.at, 8, Palette.LIME if a.kind == "acid" else Palette.AMBER, 110.0)
	_acid = _sweep(_acid)


func _move_pickups(delta: float) -> void:
	for p in _pickups:
		p.age += delta
		p.at.x -= 38.0 * delta
		var shown: Vector2 = p.at + Vector2(0, sin(p.age * 3.0) * 5.0)
		p.sprite.position = shown.round()
		p.sprite.frame_coords.x = int(p.age / 0.15) % 4
		p["gone"] = p.at.x < -20
		if not p.gone and shown.distance_to(ship.at) < 34.0 and phase != Phase.LOST:
			p.gone = true
			_take(p.kind)
	_pickups = _sweep(_pickups)


func _take(kind: int) -> void:
	score += 100
	match kind:
		Pickup.HEART:
			ship.hearts = mini(Ship.MAX_HEARTS, ship.hearts + 1)
			effects.word(ship.at + Vector2(0, -34), "+1", Palette.PINK)
			Sound.play("pickup")
		Pickup.LASER:
			ship.laser = mini(Ship.MAX_LASER, ship.laser + 1)
			effects.word(ship.at + Vector2(0, -34), "MORE PEW!", Palette.YELLOW)
			Sound.play("power", 0.0)
		Pickup.BATTERY:
			ship.charge(45.0)
			effects.word(ship.at + Vector2(0, -34), "POWER", Palette.PINK)
			Sound.play("pickup")


## Removes everything marked as gone, with its sprite.
func _sweep(things: Array[Dictionary]) -> Array[Dictionary]:
	for t in things:
		if t.get("gone", false):
			t.sprite.queue_free()
	return things.filter(func(t): return not t.get("gone", false))


# --- Trouble ----------------------------------------------------------------

func _crash() -> void:
	for f in foes:
		if f.at.x < -60:
			f.queue_free()
		elif f.at.distance_to(ship.at) < f.radius + Ship.RADIUS - 2.0 and ship.safe <= 0.0 and not ship.autopilot:
			_hurt_ship()
			_hurt_foe(f, 3, f.at)
	foes = foes.filter(func(f): return not f.is_queued_for_deletion())
	if boss and boss.touches(ship.at, Ship.RADIUS):
		_hurt_ship()


func _hurt_ship() -> void:
	if not ship.hit():
		return
	Sound.play("hurt")
	shake(0.35)
	freeze(0.05)
	effects.sparks(ship.at, 12, Palette.AMBER, 150.0)


func _lose() -> void:
	phase = Phase.LOST
	ship.hide()
	ship.safe = 1000.0
	ship.set_process(false)
	for i in 4:
		effects.boom(ship.at + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-16, 16)), i * 0.12)
	effects.sparks(ship.at, 40, Palette.CREAM, 220.0)
	Sound.play("bigboom", 0.0)
	shake(0.7)
	failed.emit()


func _on_spat(from: Vector2, count: int, spread: float) -> void:
	Sound.play("spit")
	var aim := (ship.at - from).angle()
	for i in count:
		var turn := (i - (count - 1) / 2.0) * spread
		_throw(from, Vector2.from_angle(aim + turn) * SpaceAnt.ACID_SPEED, "acid")
	effects.sparks(from, 6, Palette.LIME, 70.0, 0.0, Vector2(-60, 0))


func _on_wing_lost(at: Vector2, left: int) -> void:
	score += 500
	effects.boom(at)
	effects.sparks(at, 14, Palette.ICE, 170.0)
	effects.word(at, "HIT ITS HEAD!" if left == 0 else "500", Palette.YELLOW if left == 0 else Palette.CREAM)
	Sound.play("wing")
	shake(0.3)
	freeze(0.06)
	if left == 0:
		Sound.play("roar", 0.0)
	elif left == 3:
		_drop(at, Pickup.HEART)
	elif left == 1:
		_drop(at, Pickup.BATTERY)


func _die_slowly(delta: float) -> void:
	if _rng.randf() < delta * 9.0:
		effects.boom(boss.at + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-40, 50)))
		Sound.play("pop")
		shake(0.15)


func _on_beaten() -> void:
	beaten = true
	score += 5000
	for i in 9:
		effects.boom(boss.at + Vector2(_rng.randf_range(-100, 90), _rng.randf_range(-50, 50)), i * 0.05)
	effects.sparks(boss.at, 70, Palette.CREAM, 260.0)
	effects.word(boss.at, "5000", Palette.YELLOW)
	Sound.play("bigboom", 0.0)
	shake(0.9)
	boss.queue_free()
	boss = null
	for a in _acid:
		a["gone"] = true
	phase = Phase.WON
	ship.autopilot = true
	ship.safe = 0.0
	_clock = 0.0


# --- Camera -----------------------------------------------------------------

func update_camera(_delta: float) -> float:
	var middle := (view.y - FIELD) / 2
	var top := middle
	if top < 0:
		# A phone shows only part of the height, and the ship decides which. The start
		# screen shows the lowest part, so that the dock stays clear of the logo.
		var share := 1.0 if _boarding else clampf(inverse_lerp(TOP, FIELD - EDGE.y, roundf(ship.at.y)), 0.0, 1.0)
		top = -roundi(share * (FIELD - view.y))
	_field.position = Vector2(0, top) + shake_offset()
	for i in _layers.size():
		var s: Sprite2D = _layers[i].sprite
		if i == 0:
			# The planet hangs in the upper right of the screen.
			s.position = Vector2(clampi(view.x - 960, view.x - 1280, 0), clampi(middle - 190, view.y - 720, 0))
			if _planet:
				_planet.position = s.position + Vector2(715, 215)
			continue
		var from := Vector2(floorf(_travel * _layers[i].speed), 0)
		var front := i == _layers.size() - 1
		s.region_rect = Rect2(from, Vector2(view.x, 40 if front else view.y))
	return 0.0

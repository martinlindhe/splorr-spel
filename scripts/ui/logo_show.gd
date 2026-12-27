class_name LogoShow
extends Control
## The logo on the title screen and its tricks. It rests most of the time. In between, at
## uneven moments, a shine sweeps past, the picture hunts for focus like an old camera, or it
## falls apart into big blocks and two lasers from the corners of the screen burn it sharp
## again. The lasers also draw it when the title opens.

## The lasers have met and the logo is whole.
signal etched

enum Act { REST, SHINE, HUNT, LOSE, ETCH }

const LOGO := preload("res://assets/ui/logo.png")
const FOCUS := preload("res://assets/ui/logo_focus.png")
const W := 460
const H := 122
const STEP := 0.05
const SHINE_FRAMES := 12
## Frames of logo_focus.png: blocks of 2, 4, 8 and 16 pixels, and white-hot. SHARP is
## the logo itself.
enum { SHARP = -1, B2, B4, B8, B16, HOT }
const HUNTING: Array[int] = [B2, B4, B4, B8, B8, B8, B8, B4, B2, B2, SHARP, SHARP, B2, B4, B4, B2]
const LOSING: Array[int] = [B2, B2, B4, B4, B8, B8, B16, B16]
## The blocks stay for a moment, then the lasers cross the letters and meet in the O.
const HOLD := 0.35
const BURN := 1.5
const MEET := 257
## Rows that never move: the bar.
const BAR_Y := 64
const BAR_END := 75
const REST_MIN := 2.5
const REST_MAX := 5.5
## Outer ring, inner ring and core of each beam.
const BEAMS := [[Palette.PLUM, Palette.PINK, Palette.WHITE], [Palette.COBALT, Palette.ICE, Palette.WHITE]]
## Sparks go out before they get so dark that they look like dirt on the letters.
const SPENT: Array[Color] = [Palette.PLUM, Palette.COBALT, Palette.STEEL]

var act := Act.REST
var age := 0.0
## Sparks: at, speed, tone, size and the time to the next darker tone.
var sparks: Array[Dictionary] = []

var _rest := 2.0
var _bag: Array[Act] = []
var _tear: Array[int] = [0, 0, 0, 0, 0, 0]
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		tick(delta)


## From blocks to letters, as when the title opens.
func start() -> void:
	sparks.clear()
	_bag.clear()
	_go(Act.ETCH)


func sharp() -> bool:
	return act == Act.REST or act == Act.SHINE


func tick(delta: float) -> void:
	var before := int(age / STEP)
	age += delta
	if int(age / STEP) != before:
		# Strips of the picture slip sideways, in even steps.
		for i in _tear.size():
			_tear[i] = _rng.randi_range(-4, 4) * 2 if _rng.randf() < 0.35 else 0
	match act:
		Act.REST:
			if age >= _rest:
				_go(_pick())
		Act.SHINE:
			if age >= SHINE_FRAMES * STEP:
				_go(Act.REST)
		Act.HUNT:
			if age >= HUNTING.size() * STEP:
				_go(Act.REST)
		Act.LOSE:
			if age >= LOSING.size() * STEP:
				_go(Act.ETCH)
		Act.ETCH:
			if age >= HOLD:
				_burn(delta)
			if age >= HOLD + BURN:
				_go(Act.REST)
				etched.emit()
	for s in sparks:
		s.speed.y += 160.0 * delta
		s.at += s.speed * delta
		s.left -= delta
		if s.left <= 0.0:
			s.left = 0.09
			s.tone = Palette.DARKER[s.tone]
	sparks = sparks.filter(func(s): return s.tone not in SPENT)
	queue_redraw()


func _go(next: Act) -> void:
	act = next
	age = 0.0
	if act == Act.REST:
		_rest = _rng.randf_range(REST_MIN, REST_MAX)


## Every trick comes round, but in no fixed order.
func _pick() -> Act:
	if _bag.is_empty():
		_bag = [Act.SHINE, Act.HUNT, Act.SHINE, Act.LOSE]
	return _bag.pop_at(_rng.randi() % _bag.size())


## Where a laser hits: 0 goes right from the left end, 1 goes left from the right end.
func contact(which: int) -> Vector2:
	var t := clampf((age - HOLD) / BURN, 0.0, 1.0)
	var x := lerpf(12.0 if which == 0 else W - 12.0, MEET, t)
	var y := 58.0 + 40.0 * cos(t * TAU * 3.0 + which * PI)
	return Vector2(floorf(x / 2.0) * 2.0, roundf(y))


func _burn(delta: float) -> void:
	_owed += delta * 130.0
	while _owed >= 1.0:
		_owed -= 1.0
		var which := _rng.randi() % 2
		var up := Vector2.from_angle(_rng.randf_range(-PI, 0.0)) * _rng.randf_range(20.0, 95.0)
		sparks.append({"at": contact(which), "speed": up, "tone": BEAMS[which][_rng.randi_range(1, 2)], "size": _rng.randi_range(1, 2), "left": _rng.randf_range(0.05, 0.16)})


func _draw() -> void:
	match act:
		Act.REST:
			_strip(LOGO, 0, 0, W)
		Act.SHINE:
			_strip(LOGO, mini(int(age / STEP), SHINE_FRAMES - 1), 0, W)
		Act.HUNT:
			_torn(HUNTING[mini(int(age / STEP), HUNTING.size() - 1)])
		Act.LOSE:
			_torn(LOSING[mini(int(age / STEP), LOSING.size() - 1)])
		Act.ETCH:
			_etching()
	for s in sparks:
		draw_rect(Rect2(s.at.floor(), Vector2.ONE * s.size), s.tone)


## The columns from one x to another.
func _strip(from: Texture2D, frame: int, x0: int, x1: int) -> void:
	if x1 > x0:
		draw_texture_rect_region(from, Rect2(x0, 0, x1 - x0, H), Rect2(x0, frame * H, x1 - x0, H))


## A whole frame in rows that slip sideways. The bar holds still.
func _torn(frame: int) -> void:
	if frame == SHARP:
		_strip(LOGO, 0, 0, W)
		return
	var rows := [0, 24, 40, BAR_Y, BAR_END, 88, 104, H]
	for i in rows.size() - 1:
		var bar: bool = rows[i] == BAR_Y
		var slip := 0 if bar else _tear[i if i < 3 else i - 1]
		draw_texture_rect_region(FOCUS, Rect2(slip, rows[i], W, rows[i + 1] - rows[i]), Rect2(0, frame * H + rows[i], W, rows[i + 1] - rows[i]))


## Sharp behind the lasers, white-hot where they were just now, and blocks ahead.
func _etching() -> void:
	var cuts := [[-W, SHARP], [-12, HOT], [0, B2], [8, B4], [24, B8], [56, B16], [W * 2, B16]]
	var fronts := [int(contact(0).x), int(contact(1).x)]
	if age < HOLD:
		_torn(B16)
	else:
		for i in cuts.size() - 1:
			var texture: Texture2D = LOGO if cuts[i][1] == SHARP else FOCUS
			var frame := maxi(cuts[i][1], 0)
			_strip(texture, frame, clampi(fronts[0] + cuts[i][0], 0, MEET), clampi(fronts[0] + cuts[i + 1][0], 0, MEET))
			_strip(texture, frame, clampi(fronts[1] - cuts[i + 1][0], MEET, W), clampi(fronts[1] - cuts[i][0], MEET, W))
	# Each beam comes from the far corner, so that it crosses the part still in blocks.
	var corner := -global_position
	var wide := get_viewport_rect().size.x
	var grown := clampf((age - HOLD + 0.12) / 0.12, 0.0, 1.0)
	if grown > 0.0:
		for which in 2:
			var from := corner + Vector2(wide if which == 0 else 0.0, 0.0)
			_beam(from, from.lerp(contact(which), grown), BEAMS[which])


## A straight beam in whole pixels: two rings and a white core.
func _beam(from: Vector2, to: Vector2, tones: Array) -> void:
	var way := to - from
	var flat := absf(way.x) >= absf(way.y)
	var steps := int(maxf(absf(way.x), absf(way.y)))
	# The outer ring flickers.
	var wide := 2 if int(age / STEP) % 3 > 0 else 1
	for ring in 3:
		var half := maxi(0, wide - ring) if ring < 2 else 0
		if ring == 1:
			half = 1
		var first := from.round()
		var last := first
		for i in range(1, steps + 1):
			var at := (from + way * i / steps).round()
			if (at.y != first.y if flat else at.x != first.x):
				_piece(first, last, half, flat, tones[ring])
				first = at
			last = at
		_piece(first, last, half, flat, tones[ring])
	# The spot where it hits.
	draw_rect(Rect2(to.round() - Vector2(3, 1), Vector2(7, 3)), tones[1])
	draw_rect(Rect2(to.round() - Vector2(1, 3), Vector2(3, 7)), tones[1])
	draw_rect(Rect2(to.round() - Vector2(1, 1), Vector2(3, 3)), tones[2])


func _piece(a: Vector2, b: Vector2, half: int, flat: bool, tone: Color) -> void:
	var low := a.min(b)
	var side := Vector2(0, half) if flat else Vector2(half, 0)
	draw_rect(Rect2(low - side, a.max(b) - low + Vector2.ONE + side * 2.0), tone)

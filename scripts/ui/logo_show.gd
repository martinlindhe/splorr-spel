class_name LogoShow
extends Control
## The logo on the title screen and its tricks. When the title opens, two lasers from the
## corners of the screen burn it out of big blocks. Then it rests most of the time. In
## between, at uneven moments, a shine sweeps past or something goes wrong: the hologram runs
## short of power, the cable garbles the picture, or the letters turn into signs from another
## alphabet. Now and then it blurs into blocks until nothing is left, stays away for a few
## seconds and teleports back into place.

## The logo is whole again, after the lasers or the teleport.
signal whole
## The first spark of the teleport.
signal blipped

enum Act { REST, SHINE, POWER, CABLE, SCRAMBLE, LOSE, VANISH, GONE, TELEPORT, ETCH }

const LOGO := preload("res://assets/ui/logo.png")
const FOCUS := preload("res://assets/ui/logo_focus.png")
const GLINT := preload("res://assets/ui/glint.png")
const GLYPHS := preload("res://assets/ui/logo_glyphs.png")
const W := 460
const H := 122
const STEP := 0.05
const SHINE_FRAMES := 12
## Frames of logo_focus.png: blocks of 2, 4, 8 and 16 pixels, white-hot, a weak hologram,
## its outline, and flat blue and pink shapes. SHARP is the logo itself, OUT is nothing.
enum { OUT = -2, SHARP, B2, B4, B8, B16, HOT, HOLO, WIRE, BLUE, ROSE }
## Two ways to run short of power: what shows, and for how many steps. The light never comes
## and goes more than three times a second, which is hard on the eyes.
const POWER := [
	[[HOLO, 3], [SHARP, 7], [HOLO, 4], [WIRE, 3], [OUT, 4], [WIRE, 2], [HOLO, 9], [SHARP, 3]],
	[[HOLO, 8], [WIRE, 2], [HOLO, 6], [OUT, 7], [WIRE, 4], [HOLO, 7]],
]
const CABLE := 1.3
## The letters are signs until it is their turn, from the left.
const SCRAMBLE := 1.4
const SCRAMBLED := 0.6
## Where each letter starts, and where the last one ends.
const LETTERS: Array[int] = [10, 84, 158, 227, 294, 367, 446]
const LOSING: Array[int] = [B2, B2, B2, B4, B4, B4, B8, B8, B8, B16, B16, B16]
## The blocks go out one by one, and the bar closes towards the middle.
const CELL := 16
const VANISH := 1.1
const SHRINK := 0.12
const CLOSE := 0.3
const AWAY_MIN := 3.0
const AWAY_MAX := 4.5
## The teleport: a star, the bar shoots out, and then the letters arrive in columns of light,
## the middle first.
const COLUMN := 8
const OPEN_AT := 0.12
const OPEN := 0.2
const ARRIVE_AT := 0.5
const ARRIVE := 0.7
const LIGHT := 0.3
## What a column shows once it is there, step by step.
const ARRIVING: Array[int] = [HOT, HOT, B4, B2]
const TELEPORT := 1.5
## The blocks stay for a moment, then the lasers cross the letters and meet in the O.
const HOLD := 0.35
const BURN := 1.5
const MEET := 257
## Rows that never move: the bar.
const BAR_Y := 64
const BAR_END := 75
const REST_MIN := 3.0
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
## When each block goes out, or each column arrives, from 0 to 1.
var _order := PackedFloat32Array()
var _away := AWAY_MIN
## Chance for the glitches, thrown again at every step.
var _dice := PackedFloat32Array()
var _power := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_dice.resize(128)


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


## How much of the bar shows: 0 is nothing, 1 reaches the edges of the screen.
func bar_reach() -> float:
	match act:
		Act.POWER:
			return 0.0 if _powered() == OUT else 1.0
		Act.GONE:
			return clampf(1.0 - age / CLOSE, 0.0, 1.0)
		Act.TELEPORT:
			return clampf((age - OPEN_AT) / OPEN, 0.0, 1.0)
	return 1.0


## Whether the bar is short of power too.
func bar_dim() -> bool:
	return act == Act.POWER and _powered() != SHARP


## What there is power for at this moment, or OUT past the end.
func _powered() -> int:
	var step := int(age / STEP)
	for part in POWER[_power]:
		step -= part[1]
		if step < 0:
			return part[0]
	return OUT


func tick(delta: float) -> void:
	var before := int(age / STEP)
	age += delta
	if int(age / STEP) != before:
		# Strips of the picture slip sideways, in even steps.
		for i in _tear.size():
			_tear[i] = _rng.randi_range(-4, 4) * 2 if _rng.randf() < 0.35 else 0
		if act == Act.POWER or int(age / STEP) % 2 == 0:
			for i in _dice.size():
				_dice[i] = _rng.randf()
	match act:
		Act.REST:
			if age >= _rest:
				_go(_pick())
		Act.SHINE:
			if age >= SHINE_FRAMES * STEP:
				_go(Act.REST)
		Act.POWER:
			var steps := 0
			for part in POWER[_power]:
				steps += part[1]
			if age >= steps * STEP:
				_go(Act.REST)
		Act.CABLE:
			if age >= CABLE:
				_go(Act.REST)
		Act.SCRAMBLE:
			if age >= SCRAMBLE:
				_go(Act.REST)
		Act.LOSE:
			if age >= LOSING.size() * STEP:
				_go(Act.VANISH)
		Act.VANISH:
			_shed(age - delta, age)
			if age >= VANISH:
				_go(Act.GONE)
		Act.GONE:
			if age >= _away:
				_go(Act.TELEPORT)
				blipped.emit()
		Act.TELEPORT:
			if age >= TELEPORT:
				_go(Act.REST)
				whole.emit()
		Act.ETCH:
			if age >= HOLD:
				_burn(delta)
			if age >= HOLD + BURN:
				_go(Act.REST)
				whole.emit()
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
	elif act == Act.POWER:
		_power = _rng.randi() % POWER.size()
	elif act == Act.GONE:
		_away = _rng.randf_range(AWAY_MIN, AWAY_MAX)
	elif act == Act.VANISH:
		_order.resize(ceili(float(W) / CELL) * ceili(float(H) / CELL))
		for i in _order.size():
			_order[i] = _rng.randf()
	elif act == Act.TELEPORT:
		_order.resize(ceili(float(W) / COLUMN))
		for i in _order.size():
			_order[i] = 0.65 * absf((i + 0.5) * COLUMN / W - 0.5) * 2.0 + 0.35 * _rng.randf()


## Every trick comes round, but in no fixed order.
func _pick() -> Act:
	if _bag.is_empty():
		_bag = [Act.SHINE, Act.POWER, Act.CABLE, Act.SCRAMBLE, Act.LOSE]
	return _bag.pop_at(_rng.randi() % _bag.size())


## Blocks that go out between two moments leave a spark.
func _shed(from: float, to: float) -> void:
	var cols := ceili(float(W) / CELL)
	for i in _order.size():
		var at := _order[i] * (VANISH - SHRINK) + SHRINK
		if at > from and at <= to:
			var y := i / cols * CELL + CELL / 2
			sparks.append({"at": Vector2(i % cols * CELL + CELL / 2, y), "speed": Vector2(_rng.randf_range(-30.0, 30.0), _rng.randf_range(-70.0, -20.0)), "tone": Palette.ICE if y < BAR_Y else Palette.PINK, "size": 2, "left": _rng.randf_range(0.05, 0.16)})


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
		Act.POWER:
			_starved()
		Act.CABLE:
			_garbled()
		Act.SCRAMBLE:
			_scrambled()
		Act.LOSE:
			_torn(LOSING[mini(int(age / STEP), LOSING.size() - 1)])
		Act.VANISH:
			_vanishing()
		Act.GONE:
			_star(age - CLOSE)
		Act.TELEPORT:
			_arriving()
			_star(age)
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


## One piece of a frame, moved.
func _bit(frame: int, piece: Rect2, by := Vector2.ZERO) -> void:
	piece = piece.intersection(Rect2(0, 0, W, H))
	var from := LOGO if frame == SHARP else FOCUS
	draw_texture_rect_region(from, Rect2(piece.position + by, piece.size), Rect2(piece.position + Vector2(0, maxi(frame, 0) * H), piece.size))


## The hologram without enough power: lines drop out, others slip.
func _starved() -> void:
	var frame := _powered()
	if frame == SHARP:
		_strip(LOGO, 0, 0, W)
	elif frame != OUT:
		for i in ceili(H / 6.0):
			if _dice[i] > 0.14:
				_bit(frame, Rect2(0, i * 6, W, 6), Vector2(roundf((_dice[i + 40] - 0.5) * 24.0) if _dice[i] > 0.88 else 0.0, 0))


## Bad data in the cable: colors split, pieces land in the wrong place, columns smear, and
## there are specks all over. It comes in two bursts.
func _garbled() -> void:
	var bad := 1.0 if age < 0.45 or age > 0.75 else 0.3
	var split := roundf((8.0 + _dice[0] * 8.0) * bad)
	_bit(BLUE, Rect2(0, 0, W, H), Vector2(-split, 0))
	_bit(ROSE, Rect2(0, 0, W, H), Vector2(split, 0))
	_strip(LOGO, 0, 0, W)
	for i in int(16 * bad):
		var d := i * 5 + 1
		var piece := Rect2(int(_dice[d] * 56) * 8, int(_dice[d + 1] * 29) * 4, 16 + int(_dice[d + 2] * 10) * 8, 4 + int(_dice[d + 3] * 4) * 4)
		var kind := int(_dice[d + 4] * 10)
		if kind == 0:
			# A piece is lost.
			draw_rect(piece, Palette.BLACK)
		else:
			_bit([SHARP, SHARP, SHARP, SHARP, B8, B8, HOT, HOLO, B16, ROSE][kind], piece, Vector2(roundf((_dice[d + 2] - 0.5) * 20.0) * 4.0, roundf((_dice[d + 4] * 10.0 - kind - 0.5) * 4.0) * 4.0))
	for i in int(4 * bad):
		# One column repeated over and over.
		var x := int(_dice[90 + i] * (W - 80))
		var y := int(_dice[94 + i] * 12) * 8
		for k in 24 + int(_dice[98 + i] * 48):
			_bit(SHARP, Rect2(x, y, 1, 16), Vector2(k, 0))
	for i in int(24 * bad):
		var at := Vector2(int(_dice[i + 100] * W), int(_dice[127 - i] * H))
		draw_rect(Rect2(at, Vector2(2 + i % 3 * 4, 2)), [Palette.WHITE, Palette.PINK, Palette.ICE][i % 3])


func _scrambled() -> void:
	for i in 6:
		var x0 := LETTERS[i]
		var x1 := LETTERS[i + 1]
		var mine := SCRAMBLED + i * (SCRAMBLE - SCRAMBLED) / 6.0
		if age < i * 0.05 or age >= mine + 0.1:
			_strip(LOGO, 0, x0, x1)
		elif age >= mine:
			_strip(FOCUS, HOT, x0, x1)
		else:
			var sign_ := int(_dice[i] * 8)
			draw_texture_rect_region(GLYPHS, Rect2((x0 + x1) / 2 - 32, 12, 64, 96), Rect2(sign_ * 64, 0, 64, 96))
	# The bar runs in front of the signs.
	draw_texture_rect_region(LOGO, Rect2(0, BAR_Y, W, BAR_END - BAR_Y), Rect2(0, BAR_Y, W, BAR_END - BAR_Y))


## The blocks that are left. The last thing seen of each is a smaller block.
func _vanishing() -> void:
	var cols := ceili(float(W) / CELL)
	for i in _order.size():
		var left := _order[i] * (VANISH - SHRINK) + SHRINK - age
		if left > 0.0:
			var size := CELL if left > SHRINK else CELL / 2
			var at := Vector2(i % cols, i / cols) * CELL + Vector2.ONE * (CELL - size) / 2.0
			# Not past the end of the frame, where the next one starts.
			var piece := Rect2(at, Vector2(size, size)).intersection(Rect2(0, 0, W, H))
			draw_texture_rect_region(FOCUS, piece, Rect2(piece.position + Vector2(0, B16 * H), piece.size))


## Columns of light that turn into letters.
func _arriving() -> void:
	for i in _order.size():
		var x := i * COLUMN
		var since := age - ARRIVE_AT - _order[i] * ARRIVE
		if since >= ARRIVING.size() * STEP:
			_strip(LOGO, 0, x, mini(x + COLUMN, W))
		elif since >= 0.0:
			_strip(FOCUS, ARRIVING[int(since / STEP)], x, mini(x + COLUMN, W))
		elif since > -LIGHT:
			_light(x + 3, 1.0 + since / LIGHT, i % 2)


## A thin column of light: dashes that climb, longer and brighter until the letters are there.
func _light(x: int, grown: float, row: int) -> void:
	var tones: Array = BEAMS[1 - row]
	var tone: Color = tones[mini(int(grown * 3.0), 2)]
	var half := int(12.0 + grown * 62.0)
	var wide := 1 if grown < 0.5 else 2
	var middle := (BAR_Y + BAR_END) / 2
	var climb := int(age * 160.0) % 8
	for y in range(-half, half, 8):
		draw_rect(Rect2(x, middle + y - climb, wide, 5), tone)


## The star in the middle of the bar where it closes and opens.
func _star(since: float) -> void:
	var f := int(floorf(since / 0.06))
	if f >= 0 and f < 7:
		draw_texture_rect_region(GLINT, Rect2(W / 2 - 13, (BAR_Y + BAR_END) / 2 - 13, 27, 27), Rect2(f * 27, 0, 27, 27))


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

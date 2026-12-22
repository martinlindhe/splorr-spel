extends "res://tools/figure.gd"
## Draws the space monsters, the space ant and the band's ship.

const ACID: Array = [P.MOSS, P.LEAF, P.LIME, P.CREAM]


## Puts frames next to each other. paint(frame, row) draws one cell.
func _grid(columns: int, rows: int, cell: Vector2i, origin: Vector2i, rim: Color, facing: Callable, paint: Callable) -> Image:
	var out := Image.create_empty(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGBA8)
	for r in rows:
		for f in columns:
			begin(cell.x, cell.y, origin, facing.call(r), rim)
			paint.call(f, r)
			out.blit_rect(_shade(), Rect2i(Vector2i.ZERO, cell), Vector2i(f * cell.x, r * cell.y))
	return out


func _always_right(_row: int) -> int:
	return 1


func _always_left(_row: int) -> int:
	return -1


## Row 0 faces right, row 1 faces left.
func _both(row: int) -> int:
	return 1 if row == 0 else -1


func _eye(at: Vector2, r: float, look: Vector2, iris: Color, blink := false) -> void:
	_ellipse(_solid(P.INK), at.x, at.y, r + 1.0, r + 1.0)
	if blink:
		_capsule(_solid(P.PEARL), at + Vector2(-r * 0.7, 0), at + Vector2(r * 0.7, 0), 0.8, 0.8)
		return
	_ellipse(_solid(P.WHITE), at.x, at.y, r, r)
	_ellipse(_solid(iris), at.x + look.x, at.y + look.y, r * 0.62, r * 0.62)
	_ellipse(_solid(P.BLACK), at.x + look.x * 1.2, at.y + look.y * 1.2, r * 0.36, r * 0.4)
	_box(_solid(P.WHITE), at.x + look.x - r * 0.4, at.y + look.y - r * 0.45, maxf(1.0, r * 0.25), maxf(1.0, r * 0.25))


# --- The ship ---------------------------------------------------------------

## 4 flame frames across; rows: level, climbing, diving, blinking, hurt. 88x64 cells.
## Parked: one column, with the engine off and nobody inside.
func ship(parked := false) -> Image:
	return _ships(1 if parked else 4, 5, not parked, func(f: int, r: int): return Vector3i(f, r, 0 if parked else 5))


## Parked while the band climbs in: 0 to 5 of them under the dome. The second row blinks.
func ship_boarding() -> Image:
	return _ships(6, 2, false, func(f: int, r: int): return Vector3i(0, r * 3, f))


## look(column, row) gives the flame frame, the row of ship() and how many are aboard.
func _ships(columns: int, rows: int, engine: bool, pick: Callable) -> Image:
	return _grid(columns, rows, Vector2i(88, 64), Vector2i(42, 38), P.WHITE, _always_right, func(column: int, row: int):
		var which: Vector3i = pick.call(column, row)
		var f := which.x
		var r := which.y
		var nose: float = [0.0, -4.0, 4.0, 0.0, 1.0][r]
		var long: float = [9.0, 13.0, 7.0, 11.0][f]
		var tail := Vector2(-27, 1 - nose * 0.5)
		if engine:
			_capsule(_solid(P.EMBER), tail, tail + Vector2(-long, 0), 6.0, 1.5)
			_capsule(_solid(P.AMBER), tail, tail + Vector2(-long * 0.7, 0), 4.2, 1.0)
			_capsule(_solid(P.CREAM), tail, tail + Vector2(-long * 0.4, 0), 2.6, 0.8)
		_box(_part([P.INK, P.DUSK, P.STEEL, P.PEARL], false), -31, tail.y - 6, 7, 13)
		var red := [P.RUST, P.BRICK, P.RED, P.EMBER]
		# Far fin, body, then the near fin on top.
		_poly(_part(_darker(red), false), PackedVector2Array([Vector2(-22, -6), Vector2(-34, -24), Vector2(-20, -22), Vector2(-6, -9)]))
		# The band sits squeezed together under a glass dome.
		_ellipse(_part([P.NIGHT, P.DEEP, P.COBALT, P.AZURE], true), -5, -12, 19, 15)
		_heads(f, which.z)
		_box(_solid(P.ICE), -17, -20, 2, 5)
		_box(_solid(P.WHITE), -15, -23, 4, 2)
		var hull := _part([P.SLATE, P.ASH, P.PEARL, P.WHITE], true)
		_capsule(hull, tail + Vector2(5, 1), Vector2(16, 3 + nose), 11.5, 14.0)
		_capsule(_part(red, false), tail + Vector2(6, 10), Vector2(8, 15 + nose), 2.2, 2.0)
		_poly(_part(red, false), PackedVector2Array([Vector2(-14, 8), Vector2(-33, 23), Vector2(-18, 23), Vector2(0, 12)]))
		# Two riveted panels.
		_box(_solid(P.ASH), -13, -4, 1, 11)
		for y in [-3, 1, 5]:
			_box(_solid(P.STEEL), -16, y, 1, 1)
		# The laser gun hangs under the chin.
		_capsule(_part([P.INK, P.DUSK, P.STEEL, P.PEARL], false), Vector2(8, 16 + nose), Vector2(30, 16 + nose), 3.2, 2.2)
		_box(_solid(P.PINK), 30, 15 + nose, 3, 3)
		# A silly face: goggle eyes and a grin.
		var look: Vector2 = [Vector2(1.6, 0), Vector2(1.2, -1.6), Vector2(1.2, 1.6), Vector2.ZERO, Vector2(-1, 0)][r]
		_eye(Vector2(11, -4 + nose), 6.6, look, P.COBALT, r == 3)
		_eye(Vector2(23, -3 + nose), 5.6, look, P.COBALT, r == 3)
		if r == 4:
			_ellipse(_solid(P.INK), 19, 9 + nose, 5, 4)
			_ellipse(_solid(P.BRICK), 19, 10 + nose, 3, 2)
		else:
			_poly(_solid(P.INK), PackedVector2Array([Vector2(8, 5 + nose), Vector2(28, 5 + nose), Vector2(24, 11 + nose), Vector2(13, 11 + nose)]))
			for x in [10, 14, 18, 22]:
				_box(_solid(P.WHITE), x, 5 + nose, 3, 3))


## The first "aboard" of them, counted from the front seat.
func _heads(f: int, aboard: int) -> void:
	var hop := f % 2
	var skin := [P.BROWN, P.TAN, P.SAND, P.GOLD]
	# Bassist, keyboardist, sound artist, drummer and guitarist, from the back seat to the front.
	if aboard > 4:
		_ellipse(_part(skin, false), -18, -14 + hop, 3.4, 4)
		_box(_solid(P.ASH), -20, -13 + hop, 6, 4)
		_box(_solid(P.BLACK), -18, -16 + hop, 4, 2)
		_box(_solid(P.DUSK), -21, -19 + hop, 7, 3)
	if aboard > 3:
		_ellipse(_part(skin, false), -11, -15 - hop, 3.4, 4)
		_box(_solid(P.ICE), -10, -16 - hop, 3, 2)
		_box(_solid(P.PEARL), -14, -21 - hop, 7, 4)
		_box(_solid(P.WHITE), -14, -12 - hop, 7, 2)
	if aboard > 2:
		_ellipse(_part([P.MOSS, P.FERN, P.LEAF, P.TAN], false), -4.5, -16 + hop, 5, 6)
		_ellipse(_part([P.RUST, P.EMBER, P.ORANGE, P.ORANGE], false), -3.5, -16 + hop, 4.2, 5.0)
		_box(_solid(P.SAND), -3, -16 + hop, 3, 3)
		_box(_solid(P.INK), -2, -16 + hop, 1, 1)
	if aboard > 1:
		_ellipse(_part(skin, false), 1, -14 - hop, 3.4, 4)
		_box(_solid(P.INK), 2, -15 - hop, 1, 1)
		_box(_solid(P.UMBER), 1, -13 - hop, 3, 1)
		_box(_solid(P.ASH), -3, -20 - hop, 7, 4)
		_box(_solid(P.STEEL), -3, -16 - hop, 2, 5)
	if aboard > 0:
		_ellipse(_part([P.STEEL, P.MIST, P.PEARL, P.WHITE], false), 7, -14 + hop, 3.4, 4.4)
		_box(_solid(P.INK), 8, -15 + hop, 1, 1)
		_box(_solid(P.INK), 7, -13 + hop, 3, 1)
		_box(_solid(P.INK), 3, -18 + hop, 9, 1)
		_box(_solid(P.SLATE), 4, -21 + hop, 6, 3)


# --- Space monsters ---------------------------------------------------------

## A wobbling space jellyfish, 6 frames of 44x52.
func jelly() -> Image:
	return _grid(6, 1, Vector2i(44, 52), Vector2i(22, 20), P.BLUSH, _always_left, func(f: int, _r: int):
		var a := f * TAU / 6.0
		var squash := sin(a) * 1.5
		var arm := _part([P.WINE, P.PLUM, P.ORCHID, P.PINK], false)
		for k in 4:
			var x := -11.0 + k * 7.3
			var from := Vector2(x, 6)
			for j in 4:
				var to := Vector2(x + sin(a + j * 1.1 + k) * 2.6, 6 + (j + 1) * (5.4 - squash * 0.4))
				_capsule(arm, from, to, 2.2 - j * 0.35, 1.8 - j * 0.35)
				from = to
		_ellipse(_part([P.WINE, P.PLUM, P.ORCHID, P.PINK], true), 0, -1, 16 + squash, 14 - squash)
		_ellipse(_solid(P.PLUM), 0, 9 - squash * 0.5, 13 + squash, 3)
		_eye(Vector2(2, -3), 4.6, Vector2(1.4, 0), P.PLUM)
		_eye(Vector2(11, -2), 3.8, Vector2(1.2, 0), P.PLUM)
		_box(_solid(P.INK), 4, 4, 6, 1))


## A flying eyeball on bat wings, 6 frames of 64x48.
func bat_eye() -> Image:
	return _grid(6, 1, Vector2i(64, 48), Vector2i(32, 24), P.WHITE, _always_left, func(f: int, _r: int):
		var up: float = [-15.0, -11.0, 0.0, 10.0, 6.0, -6.0][f]
		var far := _part([P.SOIL, P.UMBER, P.RUST, P.BRICK], false)
		_poly(far, PackedVector2Array([Vector2(2, -6), Vector2(16, up - 4), Vector2(26, up + 2), Vector2(19, up + 7), Vector2(12, 4)]))
		_ellipse(_part([P.STEEL, P.ASH, P.PEARL, P.WHITE], true), 0, 0, 13, 13)
		# Veins on the back of the ball.
		for q in [[-11, -5, -5, -3], [-12, 2, -6, 3], [-9, 8, -4, 6]]:
			_capsule(_solid(P.RED), Vector2(q[0], q[1]), Vector2(q[2], q[3]), 0.6, 0.6)
		_ellipse(_solid(P.FERN), 6, 0, 6.4, 7.4)
		_ellipse(_solid(P.LIME), 6, -0.5, 5, 6)
		_ellipse(_solid(P.BLACK), 7, 0, 1.8, 5)
		_box(_solid(P.WHITE), 4, -4, 2, 2)
		_capsule(_part([P.UMBER, P.RUST, P.BRICK, P.RED], false), Vector2(-2, -12), Vector2(12, -8), 1.8, 1.4)
		_poly(_part([P.UMBER, P.RUST, P.BRICK, P.EMBER], false), PackedVector2Array([Vector2(-3, -6), Vector2(-13, up - 6), Vector2(-28, up), Vector2(-22, up + 4), Vector2(-20, up + 10), Vector2(-13, up + 8), Vector2(-5, 5)])))


## A small winged space ant, 4 frames of 60x44.
func flyling() -> Image:
	return _grid(4, 1, Vector2i(60, 44), Vector2i(30, 26), P.AMBER, _always_left, func(f: int, _r: int):
		var skin := [P.UMBER, P.BRICK, P.RED, P.ORANGE]
		var wing: float = [-1.9, -1.4, -0.7, -1.3][f]
		_wing(Vector2(-1, -5), wing + 0.5, 19, 4.2, true)
		_ellipse(_part(skin, true), -15, 3, 11, 7.5)
		for x in [-20.0, -15.0, -10.0]:
			_capsule(_solid(P.RUST), Vector2(x + 1, -3), Vector2(x, 9), 0.6, 0.6)
		_capsule(_solid(P.CREAM), Vector2(-25, 4), Vector2(-29, 5), 1.2, 0.5)
		for k in 3:
			_capsule(_part(skin, false), Vector2(-4 + k * 4, 5), Vector2(-7 + k * 5, 12 + f % 2), 1.2, 0.8)
		_ellipse(_part(skin, true), 0, 1, 7, 6)
		_ellipse(_part(skin, true), 13, 0, 9, 7.5)
		_capsule(_solid(P.EMBER), Vector2(14, -7), Vector2(20, -14 + f % 2), 0.7, 0.7)
		_capsule(_part([P.RUST, P.BRICK, P.EMBER, P.AMBER], false), Vector2(18, 4), Vector2(24, 7), 1.4, 0.7)
		_eye(Vector2(15, -1), 3.6, Vector2(1, 0), P.RED)
		_wing(Vector2(-3, -5), wing, 21, 4.6, false))


## Rocks turning in space, 8 frames.
func asteroid(cell: int, seed_value: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var reach := cell / 2.0 - 3.0
	var bumps: Array[float] = []
	for k in 11:
		bumps.append(reach * rng.randf_range(0.74, 1.0))
	var pits: Array = []
	for k in 4:
		pits.append([rng.randf() * TAU, reach * rng.randf_range(0.2, 0.6), reach * rng.randf_range(0.1, 0.2)])
	return _grid(8, 1, Vector2i(cell, cell), Vector2i(cell / 2, cell / 2), P.PEARL, _always_right, func(f: int, _r: int):
		var turn := f * TAU / 8.0
		var points := PackedVector2Array()
		for k in bumps.size():
			points.append(Vector2.from_angle(turn + k * TAU / bumps.size()) * bumps[k])
		_poly(_part([P.DUSK, P.SLATE, P.STEEL, P.MIST], true), points)
		for pit in pits:
			var at: Vector2 = Vector2.from_angle(turn + pit[0]) * pit[1]
			_ellipse(_solid(P.ASH), at.x + 0.8, at.y + 0.8, pit[2] + 0.6, pit[2] + 0.6)
			_ellipse(_solid(P.DUSK), at.x, at.y, pit[2], pit[2]))


# --- Stage monsters ---------------------------------------------------------
# All sheets: row 0 faces right, row 1 faces left, feet at drawing y 0.

## A hopping slime. 4 idle, 1 in the air, 1 hurt. 60x48 cells.
func slime() -> Image:
	return _grid(6, 2, Vector2i(60, 48), Vector2i(30, 44), P.CREAM, _both, func(f: int, _r: int):
		var tall: float = [15.0, 13.0, 12.0, 14.0, 19.0, 11.0][f]
		var wide: float = [19.0, 21.0, 22.0, 20.0, 15.0, 23.0][f]
		var body := _part(ACID, true)
		_ellipse(body, 0, -tall, wide, tall)
		if f != 4:
			_trap(body, -9, 0, -wide * 0.96, wide * 0.96, -wide - 1, wide + 1)
		else:
			for x in [-8, 0, 7]:
				_capsule(body, Vector2(x, -4), Vector2(x - 1, 0), 2.4, 1.2)
		for q in [[-11, 0.8, 3.0], [-6, 1.35, 2.0], [-14, 1.2, 1.6]]:
			_ellipse(_solid(P.LEAF), q[0], -tall * q[1], q[2], q[2])
		# Three eyes and one crooked tooth row.
		_eye(Vector2(-1, -tall * 1.55), 3.4, Vector2(1, 0), P.RED, f == 5)
		_eye(Vector2(8, -tall * 1.3), 4.6, Vector2(1.4, 0), P.RED, f == 5)
		_eye(Vector2(14, -tall * 0.95), 2.6, Vector2(0.8, 0), P.RED, f == 5)
		_poly(_solid(P.MOSS), PackedVector2Array([Vector2(-3, -tall * 0.75), Vector2(13, -tall * 0.55), Vector2(6, -tall * 0.3), Vector2(-1, -tall * 0.4)]))
		_box(_solid(P.WHITE), 1, -tall * 0.72, 2, 3)
		_box(_solid(P.WHITE), 6, -tall * 0.66, 2, 3))


## A floating brain with one eye and hanging arms. 6 floating, 2 diving. 56x68 cells.
func floater() -> Image:
	return _grid(8, 2, Vector2i(56, 68), Vector2i(28, 24), P.WHITE, _both, func(f: int, _r: int):
		var a := f * TAU / 6.0
		var dive := f >= 6
		var arm := _part([P.WINE, P.PLUM, P.ORCHID, P.PINK], false)
		for k in 5:
			var x := -12.0 + k * 6.0
			var from := Vector2(x, 9)
			for j in 4:
				var to := Vector2(x + sin(a + j * 1.2 + k * 0.9) * 3.5, 9 + (j + 1) * 6.5)
				if dive:
					to = Vector2(x - (j + 1) * 5.0, 9 + (j + 1) * (2.0 - k * 0.8) + (f % 2) * j)
				_capsule(arm, from, to, 2.4 - j * 0.4, 2.0 - j * 0.4)
				from = to
		_ellipse(_part([P.PLUM, P.ORCHID, P.PINK, P.BLUSH], true), 0, -3, 19, 15)
		# Folds of the brain.
		var fold := _solid(P.ORCHID)
		for q in [[-15, -6, -8, -10], [-8, -10, -10, -15], [-3, -8, 3, -14], [-13, 2, -6, -2], [-5, 5, -11, 8]]:
			_capsule(fold, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 0.9, 0.9)
		_eye(Vector2(8, -2), 7.4, Vector2(2.0, 1.6 if dive else 0.0), P.EMBER)
		if dive:
			_capsule(_solid(P.PLUM), Vector2(1, -11), Vector2(15, -8), 1.8, 1.6))


## An armoured crab. Only its eyes on stalks are soft. 6 walking, 1 tucked in. 76x56 cells.
func crab() -> Image:
	return _grid(7, 2, Vector2i(76, 56), Vector2i(38, 52), P.CREAM, _both, func(f: int, _r: int):
		var hide := f == 6
		var step := f * TAU / 6.0
		var leg := _part([P.UMBER, P.RUST, P.BRICK, P.EMBER], false)
		var low := 4.0 if hide else absf(sin(step)) * 1.5
		for k in 4:
			var x := -17.0 + k * 11.0
			var lift := 0.0 if hide else maxf(0.0, sin(step + k * 1.7)) * 4.0
			var swing := 0.0 if hide else cos(step + k * 1.7) * 4.0
			var foot := Vector2(x * 1.35 + swing, -1 - lift)
			_capsule(leg, Vector2(x * 0.8, -12 + low), Vector2(x * 1.4, -12 + low), 2.6, 2.2)
			_capsule(leg, Vector2(x * 1.4, -12 + low), foot, 2.2, 1.0)
		if not hide:
			for k in 2:
				var root := Vector2(9 + k * 8, -24 + low)
				var top := root + Vector2(3 + sin(step + k), -14)
				_capsule(leg, root, top, 1.4, 1.4)
				_eye(top, 5.0, Vector2(1.4, 0), P.PLUM)
		var shell := _part([P.RUST, P.EMBER, P.ORANGE, P.GOLD], true)
		_ellipse(shell, 0, -14 + low, 25, 14)
		_trap(_part([P.UMBER, P.RUST, P.BRICK, P.EMBER], false), -13 + low, -6 + low, -25, 25, -18, 19)
		var spike := _part([P.WOOD, P.AMBER, P.CREAM, P.WHITE], false)
		for q in [[-16, -24], [-5, -28], [6, -27]]:
			_poly(spike, PackedVector2Array([Vector2(q[0] - 4, q[1] + 4 + low), Vector2(q[0] - 1, q[1] - 5 + low), Vector2(q[0] + 4, q[1] + 4 + low)]))
		_box(_solid(P.INK), 12, -11 + low, 8, 2)
		# The big claw in front.
		var claw := _part([P.RUST, P.BRICK, P.EMBER, P.AMBER], false)
		var grip := Vector2(26, -13 + low + (0.0 if hide else sin(step) * 2.0))
		_capsule(claw, Vector2(18, -10 + low), grip, 3, 3)
		_ellipse(claw, grip.x + 4, grip.y - 2, 6, 5)
		_capsule(claw, grip + Vector2(6, -4), grip + Vector2(10, -9), 2.4, 1.0)
		_capsule(claw, grip + Vector2(8, 0), grip + Vector2(11, -5), 1.8, 0.8))


## A worm in a hole that spits. 4 idle, 3 spitting. 64x76 cells.
func worm() -> Image:
	return _grid(7, 2, Vector2i(64, 76), Vector2i(28, 72), P.WHITE, _both, func(f: int, _r: int):
		var spit := f - 4
		var sway: float = sin(f * TAU / 4.0) * 3.0 if f < 4 else [-9.0, 7.0, 3.0][spit]
		var tall: float = -44.0 + ([0.0, 1.0, 2.0, 1.0][f] if f < 4 else [6.0, 2.0, 0.0][spit])
		var body := _part([P.NIGHT, P.COBALT, P.SKY, P.ICE], true)
		var from := Vector2(-2, 2)
		for k in 6:
			var t := (k + 1) / 6.0
			var to := Vector2(-2 + sway * t * t - sin(t * PI) * 5.0, lerpf(2, tall, t))
			_capsule(body, from, to, 10.5 - k * 0.5, 10.0 - k * 0.5)
			if k > 0:
				_capsule(_solid(P.COBALT), from + Vector2(-7, 1), from + Vector2(7, 2), 0.7, 0.7)
			from = to
		var open: float = 3.0 if f < 4 else [2.0, 9.0, 6.0][spit]
		_ellipse(body, from.x + 2, from.y - 2, 13, 12)
		_ellipse(_part([P.UMBER, P.PLUM, P.ORCHID, P.PINK], false), from.x + 11, from.y, 5.5, open + 2.5)
		_ellipse(_solid(P.UMBER), from.x + 12, from.y, 4, open)
		for s in [-1, 1]:
			_capsule(_solid(P.CREAM), from + Vector2(11, s * open), from + Vector2(12, s * open * 0.3), 1.1, 0.5)
		_eye(from + Vector2(-1, -9), 4.6, Vector2(1.2, 0), P.RED, f == 3)
		_eye(from + Vector2(7, -10), 3.6, Vector2(1.0, 0), P.RED, f == 3)
		# Broken paving around the hole.
		var stone := _part([P.INK, P.SHADE, P.SLATE, P.STEEL], false)
		for q in [[-15, 5], [-8, 3], [8, 4], [14, 5]]:
			_poly(stone, PackedVector2Array([Vector2(q[0] - 4, 1), Vector2(q[0] - 1, -q[1]), Vector2(q[0] + 4, 1)])))


# --- The space ant ----------------------------------------------------------

const ANT: Array = [P.UMBER, P.BRICK, P.RED, P.ORANGE]
const Shape := preload("res://scripts/space/ant_shape.gd")


func _wing(root: Vector2, angle: float, reach: float, width: float, back: bool) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	var film := _part([P.DEEP, P.COBALT, P.AZURE, P.SKY] if back else [P.COBALT, P.SKY, P.ICE, P.WHITE], true)
	_capsule(film, root, root + d * reach * 0.6, width * 0.25, width)
	_capsule(film, root + d * reach * 0.6, root + d * reach, width, width * 0.5)
	var vein := _solid(P.COBALT if back else P.AZURE)
	_capsule(vein, root, root + d * reach * 0.95, 0.7, 0.5)
	if width > 6.0:
		for k in 3:
			var at := root + d * reach * (0.35 + k * 0.2)
			_capsule(vein, at, at + (d * 0.9 + n * 0.5) * width * 0.9, 0.6, 0.5)
			_capsule(vein, at, at + (d * 0.9 - n * 0.5) * width * 0.9, 0.6, 0.5)


## 4 flaps across, one row per wing, 208x208 cells with the root of the chest in the middle.
func ant_wings() -> Image:
	return _grid(4, 6, Vector2i(208, 208), Vector2i(104, 104), P.WHITE, _always_left, func(f: int, r: int):
		var flap: float = [-0.16, 0.0, 0.16, 0.0][f] * (1.0 if r % 2 == 0 else -1.0)
		_wing(Shape.ROOTS[r], Shape.ANGLES[r] + flap, Shape.REACH, 12.5, false))


## Chest, legs and abdomen. 4 frames of 200x150.
func ant_body() -> Image:
	return _grid(4, 1, Vector2i(200, 150), Vector2i(130, 62), P.AMBER, _always_left, func(f: int, _r: int):
		var a := f * TAU / 4.0
		var back := _part(_darker(ANT), false)
		for k in 3:
			var hip := Vector2(16 - k * 11, 12)
			var knee := hip + Vector2(10 - k * 11, 22 + sin(a + k * 1.6) * 3.0)
			_capsule(back, hip, knee, 3.4, 2.8)
			_capsule(back, knee, knee + Vector2(-4 - k * 2, 21 + sin(a + k * 1.6 + 0.8) * 3.0), 2.6, 1.2)
		# Abdomen with a sting.
		var y := 14.0 + sin(a) * 2.0
		_capsule(_part([P.DUSK, P.ASH, P.PEARL, P.WHITE], false), Vector2(-108, y + 12), Vector2(-122, y + 17), 3.4, 0.8)
		var bulk := _part(ANT, true)
		_ellipse(bulk, -66, y, 45, 31)
		_ellipse(bulk, -92, y + 8, 21, 18)
		for x in [-34.0, -52.0, -71.0, -89.0]:
			var half := 30.0 * sqrt(maxf(0.05, 1.0 - pow((x + 66.0) / 46.0, 2.0)))
			_capsule(_solid(P.RUST), Vector2(x + 3, y - half), Vector2(x - 2, y + half), 1.4, 1.4)
		# Glowing acid sacs along the side.
		for x in [-44.0, -62.0, -80.0]:
			_ellipse(_solid(P.MOSS), x, y + 8, 5.4, 6.4)
			_ellipse(_solid(P.LEAF), x, y + 8, 4.2, 5.2)
			_ellipse(_solid(P.LIME), x - 1, y + 7, 2.4, 3.2)
		_ellipse(_part(ANT, true), -20, 6 + sin(a), 8, 9)
		_ellipse(_part(ANT, true), 6, 0, 24, 19)
		_ellipse(_solid(P.RUST), 0, 4, 9, 7)
		_capsule(_part(ANT, false), Vector2(26, -1), Vector2(40, -1), 7, 7)
		var front := _part(ANT, false)
		for k in 3:
			var hip := Vector2(18 - k * 12, 12)
			var knee := hip + Vector2(14 - k * 12, 19 + sin(a + k * 1.6 + PI) * 3.0)
			_capsule(front, hip, knee, 3.8, 3.2)
			_capsule(front, knee, knee + Vector2(-2 - k * 2, 23 + sin(a + k * 1.6 + PI + 0.8) * 3.0), 3.0, 1.4))


## 2 calm, 2 spitting, hurt, 2 scared, defeated. 128x120 cells.
func ant_head() -> Image:
	return _grid(8, 1, Vector2i(128, 120), Vector2i(34, 70), P.AMBER, _always_left, _ant_face)


func _ant_face(f: int, _r: int) -> void:
	var scared := f in [5, 6]
	var open: float = [0.0, 2.0, 9.0, 12.0, 6.0, 4.0, 7.0, 8.0][f]
	var bend: float = [0.0, 2.0, -3.0, 3.0, 5.0, -4.0, 4.0, 9.0][f]
	var feeler := _part(ANT, false)
	_capsule(feeler, Vector2(16, -20), Vector2(24, -44 + bend * 0.5), 2.0, 1.8)
	_capsule(feeler, Vector2(24, -44 + bend * 0.5), Vector2(56, -52 + bend), 1.8, 2.8)
	var head := _part(ANT, true)
	_ellipse(head, 14, 0, 29, 24)
	# Mouth first, with acid in it, then the snout and the jaws.
	_ellipse(_solid(P.UMBER), 40, 17 + open * 0.4, 13, 7 + open * 0.8)
	if f in [2, 3]:
		_ellipse(_solid(P.LEAF), 42, 18 + open * 0.3, 9, 8)
		_ellipse(_solid(P.LIME), 43, 17 + open * 0.3, 6.5, 6)
		_ellipse(_solid(P.CREAM), 44, 16 + open * 0.3, 3, 3)
	_ellipse(head, 33, 6 - open * 0.3, 18, 11)
	var jaw := _part([P.RUST, P.EMBER, P.AMBER, P.CREAM], false)
	_capsule(jaw, Vector2(30, 21 + open * 0.6), Vector2(48, 28 + open), 5, 4)
	_capsule(jaw, Vector2(48, 28 + open), Vector2(60, 19 + open * 0.8), 3.6, 1.0)
	_capsule(jaw, Vector2(45, 6 - open * 0.3), Vector2(58, 9 - open * 0.2), 3.4, 2.4)
	_capsule(jaw, Vector2(58, 9 - open * 0.2), Vector2(62, 16), 2.4, 0.8)
	_box(_solid(P.RUST), -4, -10, 2, 14)
	_box(_solid(P.RUST), 1, 12, 9, 2)
	# The eye tells how the fight is going.
	var eye := Vector2(23, -7)
	_ellipse(_solid(P.UMBER), eye.x, eye.y, 14, 14.5)
	match f:
		4:
			_capsule(_solid(P.LIME), eye + Vector2(-9, -3), eye + Vector2(8, 1), 1.8, 1.8)
			_capsule(_solid(P.LIME), eye + Vector2(-9, 5), eye + Vector2(8, 1), 1.8, 1.8)
		7:
			_capsule(_solid(P.WHITE), eye + Vector2(-7, -7), eye + Vector2(7, 7), 1.8, 1.8)
			_capsule(_solid(P.WHITE), eye + Vector2(7, -7), eye + Vector2(-7, 7), 1.8, 1.8)
		_:
			if scared:
				_ellipse(_solid(P.WHITE), eye.x, eye.y, 12, 12.5)
				_ellipse(_solid(P.RED), eye.x + 3, eye.y + (f - 5) * 2, 3.4, 3.4)
				_ellipse(_solid(P.BLACK), eye.x + 3, eye.y + (f - 5) * 2, 1.6, 1.6)
			else:
				_ellipse(_solid(P.LEAF), eye.x, eye.y, 12, 12.5)
				_ellipse(_solid(P.LIME), eye.x - 1, eye.y - 1.5, 10.5, 10.5)
				for q in [[-5, -5], [1, -6], [6, -3], [-7, 1], [-2, 0], [4, 1], [-4, 6], [2, 6]]:
					_box(_solid(P.MOSS), eye.x + q[0], eye.y + q[1], 3, 3)
				_box(_solid(P.WHITE), eye.x - 6, eye.y - 9, 4, 3)
				# An angry brow.
				_capsule(_part(ANT, false), eye + Vector2(-10, -14), eye + Vector2(15, -7), 4.0, 3.2)


## A glob of acid, 4 frames of 18x18.
func acid() -> Image:
	return _grid(4, 1, Vector2i(18, 18), Vector2i(9, 9), P.WHITE, _always_left, func(f: int, _r: int):
		var a := f * TAU / 4.0
		var body := _part(ACID, false)
		_ellipse(body, 0, 0, 5.5 + sin(a), 5.5 - sin(a))
		_capsule(body, Vector2(-3, 0), Vector2(-6, sin(a) * 2.0), 2.4, 1.0)
		_box(_solid(P.WHITE), 1, -3, 2, 2))

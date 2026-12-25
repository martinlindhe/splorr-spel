extends RefCounted
## Draws everything that is not alive: space, street, props, effects and interface
## pictures. The towers behind the street come from city_art.gd.

const Canvas := preload("res://tools/canvas.gd")
const P := preload("res://scripts/palette.gd")

const TILE := 32

const HEART := [
	".##...##.",
	"####.####",
	"#########",
	"#########",
	".#######.",
	"..#####..",
	"...###...",
	"....#....",
]
const BOLT := [
	"....###",
	"...###.",
	"..###..",
	".######",
	"...###.",
	"..###..",
	".###...",
	".#.....",
]
const NOTE := [
	"...######",
	"...######",
	"...#....#",
	"...#....#",
	"...#....#",
	".###..###",
	"####.####",
	".##...##.",
]

var _rng := RandomNumberGenerator.new()


# --- Space ------------------------------------------------------------------

## The sky that never moves: stars, and the rainy planet the band is heading for.
func space_sky() -> Canvas:
	var c := Canvas.new(1280, 720)
	_rng.seed = 12
	c.rect(0, 0, 1280, 720, P.INK)
	for i in 420:
		c.px(_rng.randi_range(0, 1279), _rng.randi_range(0, 719), [P.DUSK, P.DUSK, P.SLATE, P.STEEL, P.DEEP][i % 5])
	for i in 14:
		var at := Vector2i(_rng.randi_range(20, 1260), _rng.randi_range(20, 700))
		c.rect(at.x - 1, at.y, 3, 1, P.STEEL)
		c.rect(at.x, at.y - 1, 1, 3, P.STEEL)
		c.px(at.x, at.y, P.PEARL)
	# Halo in flat rings, then the night side with city lights.
	var mid := Vector2(800, 300)
	c.ellipse(mid.x, mid.y, 84, 84, P.NIGHT)
	c.ellipse(mid.x, mid.y, 77, 77, P.DEEP)
	c.ellipse(mid.x, mid.y, 70, 70, P.PLUM)
	c.ellipse(mid.x + 5, mid.y + 6, 65, 65, P.WINE)
	c.ellipse(mid.x + 14, mid.y + 15, 53, 53, P.INK)
	for i in 34:
		var y := mid.y + _rng.randi_range(-58, 58)
		var half := sqrt(maxf(0.0, 62.0 * 62.0 - pow(y - mid.y, 2.0)))
		var from := mid.x + _rng.randf_range(-half, half * 0.5)
		c.rect(roundi(from), roundi(y), mini(_rng.randi_range(8, 40), roundi(mid.x + half - from)), 1, [P.WINE, P.PLUM, P.NIGHT][i % 3])
	for i in 90:
		var at := mid + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 52.0 + Vector2(10, 10)
		if at.distance_to(mid) < 66.0:
			c.px(int(at.x), int(at.y), [P.AMBER, P.GOLD, P.ORCHID, P.SAND][i % 4])
	# A thin ring of traffic, in front of the planet and behind it.
	for i in 720:
		var a := i * TAU / 720.0
		var at := mid + Vector2(cos(a) * 122.0, sin(a) * 20.0 - cos(a) * 26.0)
		if sin(a) < 0.0 and at.distance_to(mid) < 72.0:
			continue
		c.px(int(at.x), int(at.y), P.PINK if i % 9 == 0 else P.PLUM)
	return c


## Three layers of drifting stars for the start screen, from the farthest, dimmest and
## smallest to the nearest. Each repeats every 960 pixels.
func stars(layer: int) -> Canvas:
	var c := Canvas.new(960, 720)
	_rng.seed = 200 + layer
	var tones: Array = [[P.DUSK, P.SLATE, P.DEEP], [P.STEEL, P.SLATE, P.AZURE, P.PLUM], [P.MIST, P.ICE, P.PINK, P.ASH]][layer]
	for i in [300, 150, 64][layer]:
		var x := _rng.randi_range(3, 956)
		var y := _rng.randi_range(3, 716)
		c.px(x, y, tones[i % tones.size()])
		if layer == 1 and i % 5 == 0:
			c.px(x + 1, y, tones[i % tones.size()])
		if layer == 2 and i % 4 == 0:
			# A few have four short rays.
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				c.px(x + d.x, y + d.y, P.STEEL)
			c.px(x, y, P.WHITE)
	return c


## The planet cut out of the sky, so that the drifting stars pass behind it. 170x170.
func planet() -> Canvas:
	var c := Canvas.new(170, 170)
	var sky := space_sky()
	for y in 170:
		for x in 170:
			if Vector2(x + 0.5 - 85.0, y + 0.5 - 85.0).length() <= 84.0:
				c.px(x, y, sky.img.get_pixel(715 + x, 215 + y))
	return c


## The landing dock on the start screen, 2 frames below each other with the lamps taking
## turns. 340x48, the deck lies at the top.
func dock() -> Canvas:
	var c := Canvas.new(340, 96)
	for f in 2:
		var o := f * 48
		# Braces under the deck, then the deck.
		for k in 9:
			var x := k * 38 - 8
			c.line(x, o + 9, x + 19, o + 25, P.SLATE)
			c.line(x + 1, o + 9, x + 20, o + 25, P.DUSK)
			c.line(x + 38, o + 9, x + 19, o + 25, P.DUSK)
		c.box(0, o + 24, 316, 4, P.DUSK, P.SLATE, P.INK)
		c.box(0, o, 340, 10, P.SLATE, P.ASH, P.INK)
		c.rect(0, o + 1, 339, 1, P.STEEL)
		for k in 17:
			c.rect(k * 20 + 9, o + 3, 1, 5, P.DUSK)
		# Warning stripes where the ship stands.
		for k in 13:
			c.rect(224 + k * 8, o + 3, 4, 2, P.AMBER)
			c.rect(222 + k * 8, o + 5, 4, 2, P.AMBER)
		for k in 8:
			var on := k % 2 == f
			c.rect(k * 40 + 24, o + 11, 4, 2, P.GOLD if on else P.WOOD)
			if on:
				c.rect(k * 40 + 22, o + 13, 8, 1, P.WOOD)
				c.rect(k * 40 + 23, o + 14, 6, 1, P.UMBER)
		# Two engines keep it afloat.
		for x in [60, 250]:
			c.box(x, o + 26, 30, 9, P.SHADE, P.SLATE, P.INK)
			c.rect(x + 5, o + 35, 20, 3 + f, P.AZURE)
			c.rect(x + 8, o + 35, 14, 6 + f * 2, P.SKY)
			c.rect(x + 11, o + 35, 8, 4 + f, P.ICE)
	return c


## Torn clouds of gas. Repeats every 640 pixels.
func nebula() -> Canvas:
	var c := Canvas.new(640, 720)
	_rng.seed = 31
	for i in 15:
		var cx := _rng.randi_range(0, 639)
		var cy := _rng.randi_range(0, 719)
		var wide := _rng.randi_range(60, 150)
		var rows := _rng.randi_range(10, 22)
		var body: Color = [P.NIGHT, P.WINE][i % 2]
		for r in rows:
			var t := 1.0 - absf(r - rows * 0.5) / (rows * 0.5)
			var long := roundi(wide * sqrt(t) * _rng.randf_range(0.6, 1.0))
			var from := cx - long / 2 + roundi(sin(r * 0.7) * 9.0)
			for k in long:
				c.rect((from + k + 640) % 640, cy + r * 2, 1, 2, body)
			if r % 5 == 2:
				for k in long / 3:
					c.px((from + long / 4 + k + 640) % 640, cy + r * 2, P.PLUM if body == P.WINE else P.DEEP)
	return c


## Far rocks and two dark space stations with lit windows. Repeats every 1280 pixels.
func space_far() -> Canvas:
	var c := Canvas.new(1280, 360)
	_rng.seed = 44
	for i in 46:
		var r := _rng.randf_range(1.5, 7.0)
		var at := Vector2(_rng.randf_range(10, 1270), _rng.randf_range(0, 360))
		c.ellipse(at.x, at.y, r * 1.3, r, P.DUSK)
		c.ellipse(at.x - r * 0.25, at.y - r * 0.3, r * 0.8, r * 0.55, P.SLATE)
	_station(c, 250, 262, 3)
	_station(c, 880, 88, 5)
	return c


func _station(c: Canvas, x: int, y: int, seed_value: int) -> void:
	c.box(x - 70, y - 5, 140, 10, P.SHADE, P.SLATE, P.INK)
	for k in [-56, 40]:
		c.box(x + k, y - 32, 17, 64, P.SHADE, P.SLATE, P.INK)
		for row in 9:
			c.rect(x + k + 2, y - 29 + row * 7, 13, 5, P.NIGHT if row % 2 else P.DEEP)
	c.box(x - 26, y - 24, 52, 48, P.SHADE, P.SLATE, P.INK)
	c.box(x - 16, y - 40, 32, 17, P.SHADE, P.SLATE, P.INK)
	c.rect(x, y - 58, 1, 18, P.SLATE)
	c.rect(x - 1, y - 60, 3, 2, P.RED)
	for wy in 9:
		for wx in 11:
			if _rng.randf() < 0.5:
				c.rect(x - 21 + wx * 4, y - 20 + wy * 5, 2, 2, [P.AMBER, P.GOLD, P.SAND][(wx + wy) % 3])
	# A neon sign in no human alphabet.
	c.glow(x, y - 31, 26, 14, P.ORCHID, [0.25, 0.45])
	for k in 3:
		c.glyph(x - 12 + k * 9, y - 35, 7, 8, seed_value + k, P.PINK)


## Dust and small bright stones that rush by. Repeats every 640 pixels.
func space_near() -> Canvas:
	var c := Canvas.new(640, 360)
	_rng.seed = 71
	for i in 44:
		var at := Vector2i(_rng.randi_range(0, 630), _rng.randi_range(0, 359))
		c.rect(at.x, at.y, _rng.randi_range(2, 7), 1, [P.SLATE, P.DUSK, P.COBALT][i % 3])
	return c


## Dark wreckage in front of everything, only along the edges of the picture.
func space_front() -> Canvas:
	var c := Canvas.new(1280, 40)
	_rng.seed = 90
	for k in 5:
		var x := 60 + k * 250
		var wide := _rng.randi_range(40, 90)
		for i in 7:
			c.box(x + _rng.randi_range(0, wide), _rng.randi_range(-10, 12), _rng.randi_range(12, 34), _rng.randi_range(5, 16), P.BLACK, P.INK, P.BLACK)
		c.cable(x, 6, x + wide + 20, 4, 22, P.BLACK)
	return c


# --- Shots and effects ------------------------------------------------------

## Laser bolts, one row per laser level. 26x8.
func laser() -> Canvas:
	var c := Canvas.new(26, 24)
	for r in 3:
		var y := r * 8
		var glow: Color = [P.PINK, P.ICE, P.YELLOW][r]
		c.rect(2, y + 1, 22, 6, [P.PLUM, P.COBALT, P.ORANGE][r])
		c.rect(0, y + 2, 26, 4, glow)
		c.rect(4, y + 3, 21, 2, P.WHITE)
	return c


## The big one: a wall of light, 4 frames of 40x84.
func mega() -> Canvas:
	var c := Canvas.new(160, 84)
	for f in 4:
		for band in [[20.0, P.PLUM], [16.0, P.ORCHID], [12.0, P.PINK], [7.0, P.WHITE]]:
			for y in 84:
				var t := (y - 41.5) / 42.0
				var half: float = band[0] * (1.0 - t * t)
				if half < 1.0:
					continue
				var mid := 34.0 - t * t * 22.0 + sin(y * 0.55 + f * TAU / 4.0) * 1.6
				c.rect(f * 40 + roundi(mid - half), y, roundi(half), 1, band[1])
	return c


## The bat eye's shot, 2 frames of 12x12.
func eye_shot() -> Canvas:
	var c := Canvas.new(24, 12)
	for f in 2:
		c.ellipse(f * 12 + 6, 6, 5.5 - f, 5.5 - f, P.RED)
		c.ellipse(f * 12 + 6, 6, 4, 4, P.AMBER)
		c.ellipse(f * 12 + 5.5, 5.5, 2.2, 2.2, P.WHITE)
	return c


## A blast in 7 flat frames that cools down through the palette. 64x64.
func boom() -> Canvas:
	var c := Canvas.new(64 * 7, 64)
	_rng.seed = 3
	var puffs: Array[Vector3] = []
	for i in 9:
		var a := i * TAU / 9.0 + _rng.randf() * 0.4
		puffs.append(Vector3(cos(a), sin(a), _rng.randf_range(0.7, 1.15)))
	var looks := [
		[10.0, 0.0, [P.WHITE]], [17.0, 0.0, [P.AMBER, P.CREAM, P.WHITE]], [22.0, 0.0, [P.EMBER, P.AMBER, P.CREAM]],
		[25.0, 9.0, [P.BRICK, P.EMBER, P.AMBER]], [27.0, 17.0, [P.RUST, P.BRICK, P.EMBER]],
		[28.0, 22.0, [P.UMBER, P.RUST]], [29.0, 26.0, [P.SHADE, P.UMBER]],
	]
	for f in 7:
		var o := f * 64 + 32
		var reach: float = looks[f][0]
		var tones: Array = looks[f][2]
		for t in tones.size():
			var k := 1.0 - t * 0.24
			for q in puffs:
				c.ellipse(o + q.x * reach * 0.55 * k, 32 + q.y * reach * 0.55 * k, reach * 0.42 * q.z * k, reach * 0.42 * q.z * k, tones[t])
			if looks[f][1] == 0.0:
				c.ellipse(o, 32, reach * 0.62 * k, reach * 0.62 * k, tones[t])
		if looks[f][1] > 0.0:
			for y in range(32 - 24, 32 + 24):
				for x in range(o - 24, o + 24):
					if Vector2(x + 0.5 - o, y + 0.5 - 32).length() < looks[f][1] * 0.72 + sin((x * 3 + y * 5) * 0.4) * 2.0:
						c.clear(x, y, 1, 1)
	return c


## A blast from the noise box: arcs of sound, 5 frames of 48x80, right on row 0, left on row 1.
func noise() -> Canvas:
	var c := Canvas.new(48 * 5, 160)
	var tones := [P.WHITE, P.CREAM, P.GOLD, P.ORANGE, P.EMBER]
	for r in 2:
		for f in 5:
			for k in 3:
				var reach := 12.0 + f * 5.0 + k * 7.0 - 6.0
				var tone: Color = tones[mini(f + (2 - k), 4)]
				for i in 70:
					var a := lerpf(-0.95, 0.95, i / 69.0)
					var at := Vector2(cos(a) * reach, sin(a) * reach * 1.15)
					var x := roundi(at.x + 1.0)
					c.rect(f * 48 + (x if r == 0 else 46 - x), r * 80 + 40 + roundi(at.y), 2, 1, tone)
	return c


## The bassist's lightning, 4 crackling frames of 56x28, right on row 0, left on row 1.
func bolt() -> Canvas:
	var c := Canvas.new(56 * 4, 56)
	_rng.seed = 12
	for f in 4:
		var points: Array[Vector2i] = [Vector2i(3, 14)]
		for k in 5:
			points.append(Vector2i(12 + k * 9, 14 + (-1 if (k + f) % 2 else 1) * _rng.randi_range(4, 9)))
		points.append(Vector2i(53, 14))
		for pass_ in [[3, P.COBALT], [2, P.SKY], [1, P.WHITE]]:
			for k in points.size() - 1:
				for i in 24:
					var at := Vector2(points[k]).lerp(points[k + 1], i / 23.0).round()
					var wide: int = pass_[0]
					for r in 2:
						var x := at.x if r == 0 else 55.0 - at.x
						c.rect(f * 56 + clampi(int(x) - wide / 2, 0, 56 - wide), r * 28 + clampi(int(at.y) - wide / 2 - (1 if wide == 3 else 0), 0, 28 - wide), wide, wide + (2 if wide == 3 else 0), pass_[1])
	return c


## Heart, laser bolt, battery and note, 4 glint frames each. 16x16.
func pickups() -> Canvas:
	var c := Canvas.new(64, 64)
	for row in 4:
		for f in 4:
			var p := Canvas.new(16, 16)
			var hot := f == 1
			match row:
				0:
					p.stamp(3, 4, HEART, P.RED)
					p.rect(5, 5, 2, 2, P.WHITE if hot else P.PINK)
				1:
					p.stamp(4, 4, BOLT, P.YELLOW)
					p.rect(8, 4, 2, 2, P.WHITE if hot else P.CREAM)
				2:
					p.rect(4, 4, 8, 9, P.ORCHID)
					p.rect(6, 2, 4, 2, P.PEARL)
					p.rect(4, 4, 2, 9, P.PINK)
					p.rect(7, 6, 3, 5, P.WHITE if hot else P.BLUSH)
				3:
					p.stamp(3, 4, NOTE, P.GOLD)
					p.rect(6, 4, 6, 1, P.WHITE if hot else P.CREAM)
			p.outline(P.SHADE, P.BLACK)
			c.blit(p.img, f * 16, row * 16)
	return c


## A knocked-out person's stars, 4 frames of 32x12.
func dizzy() -> Canvas:
	var c := Canvas.new(128, 12)
	for f in 4:
		for k in 3:
			var a := (f / 4.0 + k) * TAU / 3.0
			var x := f * 32 + 16 + roundi(cos(a) * 12.0)
			var y := 6 + roundi(sin(a) * 3.0)
			var tone := P.CREAM if sin(a) > 0.0 else P.AMBER
			c.rect(x - 1, y, 3, 1, tone)
			c.rect(x, y - 1, 1, 3, tone)
	return c


# --- Street -----------------------------------------------------------------

## 16 tiles in a row: street top x3, top left edge, top right edge, inside x2, inside
## left edge, inside right edge, walkway left/middle/right, crate, container
## left/middle/right.
func tiles() -> Canvas:
	var c := Canvas.new(TILE * 16, TILE)
	_rng.seed = 17
	for i in 9:
		var x := i * TILE
		var top := i < 5
		c.rect(x, 0, TILE, TILE, P.INK)
		# Dark stone blocks with thin seams.
		for r in 2:
			var y := r * 16
			c.rect(x, y + 15, TILE, 1, P.BLACK)
			var seam := x + (10 if (r + i) % 2 else 22)
			c.rect(seam, y, 1, 15, P.BLACK)
			c.rect(seam + 1, y + 1, 5, 1, P.SHADE)
		for k in 4:
			c.rect(x + _rng.randi_range(1, 27), _rng.randi_range(12, 29), _rng.randi_range(1, 4), 1, P.SHADE)
		if top:
			c.rect(x, 0, TILE, 9, P.SHADE)
			c.rect(x, 0, TILE, 1, P.STEEL)
			c.rect(x, 1, TILE, 1, P.SLATE)
			c.rect(x, 2, TILE, 1, P.DUSK)
			c.rect(x, 9, TILE, 2, P.BLACK)
			c.rect(x + 15 + i % 2 * 7, 3, 1, 6, P.INK)
			# Wet patches that catch the sky.
			for k in 3:
				c.rect(x + _rng.randi_range(1, 20), _rng.randi_range(4, 7), _rng.randi_range(4, 10), 1, [P.DEEP, P.PLUM, P.COBALT][k])
		if i in [3, 7]:
			c.rect(x, 1 if top else 0, 1, TILE, P.SLATE)
			c.rect(x + 1, 11 if top else 0, 1, TILE, P.DUSK)
		if i in [4, 8]:
			c.rect(x + TILE - 2, 9 if top else 0, 2, TILE, P.BLACK)
	c.stamp(5 * TILE + 8, 6, [".###.", "#...#", "#.#.#", "#...#", ".###."], P.DUSK)
	# Walkway: a steel grate on brackets, with a strip of light under the edge.
	for i in 3:
		var x := (9 + i) * TILE
		c.rect(x, 0, TILE, 7, P.DUSK)
		c.rect(x, 0, TILE, 1, P.MIST)
		c.rect(x, 1, TILE, 1, P.STEEL)
		for k in 8:
			c.rect(x + k * 4 + 1, 3, 2, 2, P.INK)
		c.rect(x, 6, TILE, 1, P.BLACK)
		c.rect(x, 7, TILE, 1, P.ORCHID)
		for k in 4:
			c.px(x + 5 + k * 8, 7, P.PINK)
		c.line(x + 6, 8, x + 12, 13, P.SLATE)
		c.line(x + 25, 8, x + 19, 13, P.DUSK)
		c.rect(x + 12, 13, 8, 1, P.SLATE)
		if i == 0:
			c.rect(x, 0, 2, 8, P.STEEL)
		if i == 2:
			c.rect(x + 30, 0, 2, 8, P.INK)
	_crate(c, 12 * TILE)
	for i in 3:
		_container(c, (13 + i) * TILE, i)
	return c


func _crate(c: Canvas, x: int) -> void:
	c.box(x, 0, TILE, TILE, P.BROWN, P.PEACH, P.SOIL)
	for y in [8, 16, 24]:
		c.rect(x + 1, y, 30, 1, P.UMBER)
	c.box(x + 3, 0, 4, TILE, P.WOOD, P.TAN, P.UMBER)
	c.box(x + 25, 0, 4, TILE, P.WOOD, P.TAN, P.UMBER)
	c.rect(x + 1, 0, 30, 1, P.SAND)
	c.glyph(x + 12, 10, 9, 11, 7, P.SAND)


func _container(c: Canvas, x: int, part: int) -> void:
	c.rect(x, 0, TILE, TILE, P.DEEP)
	for k in 8:
		c.rect(x + k * 4, 3, 1, 26, P.COBALT)
		c.rect(x + k * 4 + 3, 3, 1, 26, P.NIGHT)
	c.rect(x, 0, TILE, 3, P.COBALT)
	c.rect(x, 0, TILE, 1, P.ICE)
	c.rect(x, 29, TILE, 3, P.NIGHT)
	c.rect(x, 31, TILE, 1, P.BLACK)
	if part == 0:
		c.box(x, 0, 4, TILE, P.COBALT, P.ICE, P.NIGHT)
	elif part == 2:
		c.box(x + 28, 0, 4, TILE, P.DEEP, P.SKY, P.BLACK)
	else:
		c.glyph(x + 10, 9, 12, 13, 19, P.SKY)


## The ringed light of the street lamp. StageMap draws it half see-through. 72x60.
func lamp_glow() -> Canvas:
	var c := Canvas.new(72, 60)
	for ring in [[34, P.BROWN], [17, P.WOOD]]:
		c.ellipse(36, 30, ring[0], ring[0] * 0.85, ring[1])
	return c


## A tall street lamp without its light. 72x150.
func lamp() -> Canvas:
	var c := Canvas.new(72, 150)
	c.rect(35, 24, 2, 126, P.STEEL)
	c.rect(37, 24, 1, 126, P.INK)
	c.box(31, 140, 10, 10, P.SHADE, P.SLATE, P.BLACK)
	c.box(24, 18, 25, 6, P.DUSK, P.STEEL, P.INK)
	c.rect(26, 24, 21, 5, P.ORANGE)
	c.rect(28, 24, 17, 4, P.GOLD)
	c.rect(31, 24, 11, 3, P.CREAM)
	return c


## Neon signs on poles, 3 looks of 64x128: letters, an eye, an ant.
func signs() -> Canvas:
	var c := Canvas.new(192, 128)
	for k in 3:
		var x := k * 64
		var tone: Color = [P.ORCHID, P.MINT, P.ORANGE][k]
		var rings: Array = [[P.WINE, P.PLUM], [P.INK, P.MOSS], [P.UMBER, P.RUST]][k]
		c.ellipse(x + 32, 36, 31, 36, rings[0])
		c.ellipse(x + 32, 36, 25, 30, rings[1])
		c.rect(x + 31, 60, 2, 68, P.SLATE)
		c.rect(x + 33, 60, 1, 68, P.BLACK)
		c.box(x + 26, 122, 12, 6, P.SHADE, P.SLATE, P.BLACK)
		c.box(x + 16, 12, 32, 48, P.BLACK, P.SLATE, P.BLACK)
		c.frame(x + 18, 14, 28, 44, tone)
		match k:
			0:
				for row in 3:
					c.glyph(x + 26, 18 + row * 13, 11, 10, 40 + row, P.PINK)
			1:
				c.ellipse(x + 32, 35, 11, 8, P.TEAL)
				c.ellipse(x + 32, 35, 9, 6, P.INK)
				c.ellipse(x + 32, 35, 4, 5, P.ACID)
				c.rect(x + 31, 32, 2, 6, P.INK)
				c.glyph(x + 23, 47, 18, 7, 51, P.MINT)
			2:
				c.stamp(x + 25, 18, preload("res://tools/city_art.gd").ANT, P.AMBER)
				c.glyph(x + 24, 39, 7, 13, 61, P.ORANGE)
				c.glyph(x + 34, 39, 7, 13, 62, P.ORANGE)
	return c


## Broken light mirrored in the wet street, one row per colour. 72x26: warm, purple,
## sea green, orange.
func shine() -> Canvas:
	var c := Canvas.new(72, 104)
	_rng.seed = 8
	var tones := [[P.CREAM, P.AMBER, P.WOOD], [P.PINK, P.ORCHID, P.PLUM], [P.ACID, P.MINT, P.MOSS], [P.GOLD, P.ORANGE, P.RUST]]
	for r in 4:
		for y in 26:
			if y > 1 and _rng.randf() < 0.3:
				continue
			var t := y / 26.0
			var half := roundi((8.0 + t * 20.0) * _rng.randf_range(0.4, 1.0))
			var mid := 36 + _rng.randi_range(-2, 2)
			c.rect(mid - half, r * 26 + y, half * 2, 1, tones[r][2])
			if y % 2 == 0:
				c.rect(mid - half / 2, r * 26 + y, half, 1, tones[r][1])
			if y < 14 and y % 3 == 0:
				c.rect(mid - half / 5, r * 26 + y, half / 3 + 1, 1, tones[r][0])
	return c


## Marks where the street ends at a hole: a striped kerb and a warning lamp on a post.
## 48x60 cells, lamp off and on. Top row for the street left of a hole, which ends at
## x 44, bottom row for the street right of it, which begins at x 4. The street surface
## is at y 48.
func hole() -> Canvas:
	var c := Canvas.new(96, 120)
	for row in 2:
		for on in 2:
			var cell := Canvas.new(48, 60)
			var post := 36 if row == 0 else 11
			if on:
				for ring in [[11, P.UMBER], [8, P.BROWN], [6, P.WOOD]]:
					cell.ellipse(post + 1, 17, ring[0], ring[0], ring[1])
			cell.rect(post, 22, 2, 26, P.ASH)
			cell.rect(post + 2, 22, 1, 26, P.INK)
			for y in [28, 36, 44]:
				cell.rect(post, y, 2, 4, P.EMBER)
			cell.box(post - 2, 20, 7, 3, P.DUSK, P.STEEL, P.BLACK)
			cell.box(post - 1, 13, 5, 7, P.AMBER if on else P.RUST, P.CREAM if on else P.BRICK, P.ORANGE if on else P.UMBER)
			if on:
				cell.rect(post, 14, 2, 4, P.CREAM)
			# Slanted stripes, lit along the top.
			var from := 0 if row == 0 else 4
			for x in 44:
				for y in 8:
					var dark := posmod(x + (y if row == 0 else -y), 12) < 5
					var tone := P.GOLD if y == 0 else P.WOOD if y == 7 else P.AMBER
					cell.px(from + x, 48 + y, P.INK if dark else tone)
			cell.rect(from, 56, 44, 1, P.BLACK)
			c.blit(cell.img, on * 48, row * 60)
	return c


## A dark tin fence with old posters, behind the street. 128x64.
func fence() -> Canvas:
	var c := Canvas.new(128, 64)
	c.rect(0, 6, 128, 58, P.INK)
	for x in range(0, 128, 4):
		c.rect(x, 6, 1, 58, P.SHADE)
		c.rect(x + 3, 6, 1, 58, P.BLACK)
	c.rect(0, 5, 128, 1, P.SLATE)
	c.rect(0, 52, 128, 2, P.BLACK)
	for x in [0, 64]:
		c.box(x, 0, 5, 64, P.SHADE, P.SLATE, P.BLACK)
	c.box(20, 18, 20, 26, P.RUST, P.BRICK, P.UMBER)
	c.ellipse(30, 28, 6, 6, P.PEACH)
	c.glyph(24, 37, 12, 5, 71, P.PEACH)
	c.box(84, 14, 22, 30, P.NIGHT, P.COBALT, P.BLACK)
	c.stamp(87, 18, preload("res://tools/city_art.gd").ANT, P.SKY)
	c.glyph(88, 36, 14, 6, 73, P.SKY)
	return c


## A drinks machine that lights its surroundings. 40x62.
func vending() -> Canvas:
	var c := Canvas.new(40, 62)
	c.box(2, 0, 36, 60, P.DEEP, P.SKY, P.INK)
	c.rect(5, 4, 22, 36, P.INK)
	for r in 4:
		c.rect(5, 12 + r * 9, 22, 1, P.ICE)
		for k in 5:
			c.rect(7 + k * 4, 7 + r * 9, 2, 5, [P.RED, P.GOLD, P.LIME, P.PINK, P.SKY][(k + r * 2) % 5])
	c.rect(30, 8, 5, 10, P.CREAM)
	c.rect(31, 22, 3, 2, P.RED)
	c.rect(6, 46, 20, 8, P.BLACK)
	c.rect(4, 60, 6, 2, P.BLACK)
	c.rect(30, 60, 6, 2, P.BLACK)
	return c


## The concert stage: a dark frame with lamps, loudspeakers and a glyph sign. 416x232.
func concert() -> Canvas:
	var c := Canvas.new(416, 232)
	# Curtain with slow folds, kept dark so the band stands out.
	c.rect(40, 30, 336, 202, P.INK)
	for x in range(40, 376, 12):
		c.rect(x, 30, 5, 202, P.WINE)
		c.rect(x + 5, 30, 2, 202, P.BLACK)
	# Beams from the lamps, in flat bands.
	for k in 5:
		c.cone(84 + k * 62, 34, 5, 230, 34, [P.ORCHID, P.AMBER, P.SKY, P.AMBER, P.ORCHID][k], [0.22, 0.4])
	# Truss.
	c.box(24, 18, 368, 14, P.SHADE, P.STEEL, P.BLACK)
	for x in range(28, 388, 14):
		c.line(x, 20, x + 7, 29, P.SLATE)
		c.line(x + 7, 29, x + 14, 20, P.SLATE)
	for k in 5:
		var x := 84 + k * 62
		c.box(x - 6, 30, 12, 8, P.DUSK, P.STEEL, P.BLACK)
		c.rect(x - 4, 37, 8, 3, P.CREAM)
	# Sign above the truss.
	c.glow(208, 16, 90, 26, P.ORCHID, [0.3, 0.5])
	c.box(128, 0, 160, 30, P.BLACK, P.ORCHID, P.PLUM)
	for k in 8:
		c.glyph(138 + k * 18, 7, 13, 15, 80 + k, P.PINK if k % 2 else P.CREAM)
	# Walls of loudspeakers.
	for side in [0, 340]:
		for r in 3:
			var y := 40 + r * 64
			c.box(side, y, 76, 63, P.SHADE, P.STEEL, P.BLACK)
			for q in [[20, 22, 13], [55, 22, 13], [37, 48, 9]]:
				c.ellipse(side + q[0], y + q[1], q[2], q[2], P.BLACK)
				c.ellipse(side + q[0], y + q[1], q[2] - 2, q[2] - 2, P.DUSK)
				c.ellipse(side + q[0] + 1, y + q[1] + 1, q[2] - 4, q[2] - 4, P.SHADE)
				c.ellipse(side + q[0], y + q[1], 3, 3, P.STEEL)
			c.rect(side + 4, y + 57, 5, 2, P.ACID)
	return c


## A flag that marks a checkpoint: a jukebox that lights up. 2 looks of 36x52.
func jukebox() -> Canvas:
	var c := Canvas.new(72, 52)
	for k in 2:
		var x := k * 36
		var on := k == 1
		c.ellipse(x + 18, 17, 15, 16, P.ORANGE if on else P.DUSK)
		c.rect(x + 3, 16, 30, 34, P.ORANGE if on else P.DUSK)
		c.ellipse(x + 18, 18, 12, 13, P.PLUM if on else P.INK)
		c.rect(x + 6, 18, 24, 12, P.PLUM if on else P.INK)
		c.ellipse(x + 18, 18, 8, 8, P.BLACK)
		c.ellipse(x + 18, 18, 3, 3, P.CREAM if on else P.SLATE)
		c.box(x + 6, 32, 24, 14, P.BROWN if on else P.SHADE, P.GOLD if on else P.SLATE, P.BLACK)
		for i in 5:
			c.rect(x + 8 + i * 4, 35, 2, 8, P.AMBER if on else P.INK)
		c.rect(x + 3, 48, 30, 4, P.UMBER)
		c.rect(x + 4, 20, 1, 26, P.CREAM if on else P.SLATE)
	return c


# --- Interface --------------------------------------------------------------

## Touch buttons as thin outlines, so the game stays visible behind them. 5 icons of
## 60x60 with a pressed row: fire, mega, jump, throw, change.
func buttons() -> Canvas:
	var c := Canvas.new(300, 120)
	for row in 2:
		for k in 5:
			var x := k * 60
			var y := row * 60
			var tone: Color = [P.PINK, P.AMBER, P.ICE, P.PINK, P.LIME][k]
			var line := P.WHITE if row else tone
			_ring(c, x + 30, y + 30, 28, line)
			if row:
				_ring(c, x + 30, y + 30, 26, tone)
			match k:
				0:
					c.rect(x + 16, y + 28, 22, 4, line)
					c.rect(x + 41, y + 28, 3, 4, line)
				1:
					for i in 3:
						_arc(c, x + 14 + i * 4, y + 30, 8 + i * 5, line)
				2:
					for i in 9:
						c.rect(x + 30 - i, y + 18 + i, i * 2 + 1, 1, line)
					c.rect(x + 27, y + 27, 7, 13, line)
				3:
					# A guitar.
					c.ellipse(x + 22, y + 37, 7, 6, line)
					c.ellipse(x + 28, y + 32, 5, 4.5, line)
					c.line(x + 29, y + 31, x + 42, y + 18, line)
					c.line(x + 30, y + 31, x + 43, y + 18, line)
					c.rect(x + 41, y + 15, 5, 5, line)
				4:
					c.rect(x + 17, y + 23, 20, 2, line)
					c.rect(x + 23, y + 36, 20, 2, line)
					for i in 6:
						c.rect(x + 37 + i, y + 19 + i, 1, 11 - i * 2, line)
						c.rect(x + 22 - i, y + 32 + i, 1, 11 - i * 2, line)
	return c


## The touch stick: a ring of 88x88 and a knob of 36x36 next to it.
func stick() -> Canvas:
	var c := Canvas.new(124, 88)
	_ring(c, 44, 44, 42, P.STEEL)
	for q in [[44, 8, 0, 1], [44, 79, 0, -1], [8, 44, 1, 0], [79, 44, -1, 0]]:
		for i in 4:
			c.rect(q[0] - (i if q[3] else 0) + (i if q[2] > 0 else -i if q[2] < 0 else 0), q[1] - (i if q[2] else 0) + (i if q[3] > 0 else -i if q[3] < 0 else 0), i * 2 + 1 if q[3] else 1, i * 2 + 1 if q[2] else 1, P.STEEL)
	c.ellipse(106, 18, 17, 17, P.STEEL)
	c.ellipse(106, 18, 15, 15, P.SHADE)
	c.ellipse(104, 16, 9, 9, P.DUSK)
	return c


func _ring(c: Canvas, cx: int, cy: int, r: int, tone: Color) -> void:
	for i in 360:
		var a := i * TAU / 360.0
		c.px(cx + roundi(cos(a) * r), cy + roundi(sin(a) * r), tone)


func _arc(c: Canvas, cx: int, cy: int, r: int, tone: Color) -> void:
	for i in 60:
		var a := lerpf(-1.0, 1.0, i / 59.0)
		c.rect(cx + roundi(cos(a) * r), cy + roundi(sin(a) * r), 2, 1, tone)


## Full heart, empty heart, wing, ant head, small ship, notes. 12x12 each.
func icons() -> Canvas:
	var c := Canvas.new(72, 12)
	c.stamp(1, 2, HEART, P.RED)
	c.rect(3, 3, 2, 1, P.PINK)
	c.stamp(13, 2, HEART, P.DUSK)
	c.stamp(26, 1, ["....####", "...#####", "..######", ".######.", ".#####..", "####....", "##......", "#......."], P.ICE)
	c.stamp(36, 1, [".#.......#.", "..#.....#..", "...#####...", "..#######..", "..#.###.#..", "..#######..", "...#####...", "..#.....#.."], P.LIME)
	c.stamp(49, 2, ["#....##....", "##.#####...", "##.#.#.##..", "###########", ".#########.", "...####...."], P.PEARL)
	c.stamp(62, 2, NOTE, P.GOLD)
	return c

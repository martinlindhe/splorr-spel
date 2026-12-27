extends RefCounted
## Draws the band's SPLORR logo for the title screen: round, fat letters that a bar cuts
## straight through. The bar goes on to both edges of the screen. This is the one picture
## in the game with letters in it, since it is the band's own mark.
##
## Chrome in flat bands, light from the top left, with a shine that sweeps past.

const Canvas := preload("res://tools/canvas.gd")
const P := preload("res://scripts/palette.gd")

const W := 460
const H := 122
const FRAMES := 12
const DEEP := 5
## The letters are laid out in the units of the band's poster, then scaled down.
const SCALE := 0.366
const SHIFT := Vector2(5, -2)
const FAT := 7.6
const BAR_Y := 65
const BAR_H := 10

## Middle lines of the strokes.
const STROKES := [
	# S
	[[183, 82], [75, 82], [67, 88], [68, 97], [158, 178], [181, 197], [183, 250], [170, 266], [80, 266], [66, 250], [66, 212]],
	# P
	[[262, 266], [262, 82], [364, 82], [382, 100], [382, 180]],
	# L
	[[470, 82], [470, 266], [588, 266]],
	# O
	[[690, 84], [634, 164], [634, 192], [682, 266], [698, 266], [746, 192], [746, 164], [690, 84]],
	# R and R
	[[833, 266], [833, 82], [932, 82], [953, 102], [953, 130], [926, 158], [850, 158]],
	[[878, 162], [952, 266]],
	[[1036, 266], [1036, 82], [1135, 82], [1156, 102], [1156, 130], [1129, 158], [1053, 158]],
	[[1081, 162], [1155, 266]],
]

var _face := PackedByteArray()
var _far := PackedFloat32Array()


## All frames below each other. The first is still, the others carry the shine.
func logo() -> Image:
	_shape()
	var still := _still()
	var out := Image.create_empty(W, H * FRAMES, false, Image.FORMAT_RGBA8)
	for f in FRAMES:
		out.blit_rect(still, Rect2i(0, 0, W, H), Vector2i(0, f * H))
		if f == 0:
			continue
		# A slanted band of light, broad and then thin, like on polished metal.
		var x0 := -40 + f * 46
		for y in H:
			for x in range(maxi(0, x0 - 60), mini(W, x0 + 60)):
				if not _solid(x, y):
					continue
				var d := x + y / 2 - x0 - 28
				if (d >= 0 and d < 13) or (d >= 17 and d < 20):
					out.set_pixel(x, f * H + y, P.WHITE)
				elif d >= -3 and d < 23:
					out.set_pixel(x, f * H + y, P.CREAM)
	return out


## One piece of the bar, repeated out to the edges of the screen.
func bar() -> Image:
	var c := Canvas.new(8, H)
	for y in H:
		var d := y - BAR_Y
		if d >= 0 and d < BAR_H:
			c.rect(0, y, 8, 1, _bar_tone(d))
		elif d >= BAR_H and d < BAR_H + DEEP:
			c.rect(0, y, 8, 1, P.PLUM if d < BAR_H + DEEP - 2 else P.WINE)
		elif d == -1 or d == BAR_H + DEEP:
			c.rect(0, y, 8, 1, P.INK)
	return c.img


## The logo in trouble, 9 frames below each other. First out of focus, in blocks of 2, 4, 8
## and 16 pixels, then with the letters white-hot, then what _weak() draws. The further out of focus, the further a blue
## and a pink ghost slide apart. The bar stays sharp in the first five.
func focus() -> Image:
	_shape()
	var still := _still()
	var out := Image.create_empty(W, H * 9, false, Image.FORMAT_RGBA8)
	for f in 4:
		out.blit_rect(_blocks(still, 2 << f, [1, 2, 5, 9][f]), Rect2i(0, 0, W, H), Vector2i(0, f * H))
	var hot := Canvas.new(W, H)
	for y in H:
		for x in W:
			var d := _far[y * W + x] - FAT
			if _solid(x, y):
				hot.px(x, y, P.WHITE if _solid(x - 1, y - 1) and _solid(x + 1, y + 1) else P.CREAM)
			elif d < 4.0:
				hot.px(x, y, P.PINK if d < 2.0 else P.ORCHID)
			elif d < 7.5:
				hot.px(x, y, P.PLUM)
	out.blit_rect(hot.img, Rect2i(0, 0, W, H), Vector2i(0, 4 * H))
	for f in 5:
		out.blit_rect(still, Rect2i(0, BAR_Y - 1, W, BAR_H + 1), Vector2i(0, f * H + BAR_Y - 1))
	for f in 4:
		out.blit_rect(_weak(f), Rect2i(0, 0, W, H), Vector2i(0, (5 + f) * H))
	return out


## Letters without the bar: 0 is a hologram short of power, with every other line missing,
## 1 only the outline, 2 and 3 flat blue and pink shapes for a split of colors.
func _weak(kind: int) -> Image:
	var c := Canvas.new(W, H)
	for y in H:
		if y >= BAR_Y - 1 and y < BAR_Y + BAR_H:
			continue
		for x in W:
			var d := _far[y * W + x] - FAT
			match kind:
				0:
					if y % 2 == 0 and d < 7.5:
						c.px(x, y, P.NIGHT if d > 4.0 else P.DEEP if d > 0.0 else P.ICE if d > -2.0 else P.SKY if y < BAR_Y else P.AZURE)
				1:
					if d <= 0.0 and d > -1.5:
						c.px(x, y, P.COBALT)
				2:
					if d <= 0.0:
						c.px(x, y, P.AZURE)
				3:
					if d <= 0.0:
						c.px(x, y, P.ORCHID)
	return c.img


## The bar when power is short.
func bar_dim() -> Image:
	var c := Canvas.new(8, H)
	for y in range(BAR_Y - 1, BAR_Y + BAR_H, 2):
		c.rect(0, y, 8, 1, P.SKY if y < BAR_Y + 5 else P.COBALT)
	return c.img


## Signs from no human alphabet that stand in for the letters, 8 of them, 64x96 each, in the
## chrome of the logo.
func glyphs() -> Image:
	var out := Canvas.new(64 * 8, 96)
	for g in 8:
		# Drawn on a grid of 6x9 and enlarged ten times, so that the strokes are as fat as letters.
		var small := Canvas.new(6, 9)
		small.glyph(0, 0, 6, 9, 40 + g * 3, P.WHITE)
		small.rect(1 + g % 4, 2 + g % 5, 2, 1, P.WHITE)
		for ring in 2:
			for y in 9:
				for x in 6:
					if small.img.get_pixel(x, y).a == 0.0:
						continue
					var at := Vector2i(g * 64 + 2 + x * 10, 3 + y * 10)
					if ring == 0:
						out.rect(at.x - 2, at.y - 2, 14, 14, P.PLUM)
						continue
					for k in 10:
						# The logo's own colors for that height; the signs start 12 rows down.
						out.rect(at.x, at.y + k, 10, 1, _band_tone(at.y + k + 12))
	return out.img


func _band_tone(y: int) -> Color:
	for band in [[32, P.AZURE], [40, P.SKY], [51, P.ICE], [58, P.PEARL], [82, P.WHITE], [89, P.BLUSH], [96, P.PINK]]:
		if y < band[0]:
			return band[1]
	return P.ORCHID


func _blocks(still: Image, size: int, apart: int) -> Image:
	var c := Canvas.new(W, H)
	var cols := ceili(float(W) / size)
	var rows := ceili(float(H) / size)
	var tones := {}
	for by in rows:
		for bx in cols:
			var sum := Color(0, 0, 0, 0)
			var face := 0
			var rim := 0
			for y in range(by * size, mini(H, (by + 1) * size)):
				for x in range(bx * size, mini(W, (bx + 1) * size)):
					# The bar is no part of the letters here.
					if _far[y * W + x] <= FAT:
						var tone := still.get_pixel(x, y)
						sum += Color(tone.r, tone.g, tone.b, 1.0)
						face += 1
					elif _far[y * W + x] <= FAT + 7.5:
						rim += 1
			if face >= size * size * 0.4:
				tones[Vector2i(bx, by)] = Canvas.nearest(Color(sum.r / face, sum.g / face, sum.b / face))
			elif face + rim >= size * size * 0.5:
				c.rect(bx * size, by * size, size, size, P.WINE)
	for ghost in [[-apart, P.AZURE], [apart, P.ORCHID]]:
		for at: Vector2i in tones:
			c.rect(at.x * size + ghost[0], at.y * size, size, size, ghost[1])
	for at: Vector2i in tones:
		c.rect(at.x * size, at.y * size, size, size, tones[at])
	return c.img


## A star of light that opens and closes, 7 frames of 27x27, ice on row 0 and pink on
## row 1. The arms reach out past the bar.
func glint() -> Image:
	var c := Canvas.new(27 * 7, 54)
	for r in 2:
		var tip: Color = [P.ICE, P.PINK][r]
		var end: Color = [P.SKY, P.ORCHID][r]
		for f in 7:
			var long: int = [3, 7, 11, 13, 9, 6, 2][f]
			var x := f * 27 + 13
			var y := r * 27 + 13
			for k in range(long, -1, -1):
				var tone := P.WHITE if k < long * 0.6 else tip if k < long * 0.85 else end
				for d in [Vector2i(0, k), Vector2i(0, -k), Vector2i(k, 0), Vector2i(-k, 0)]:
					c.px(x + d.x, y + d.y, tone)
			# A fatter heart, and short slanted arms while it is brightest.
			if long > 5:
				c.rect(x - 1, y - 1, 3, 3, P.WHITE)
			if long > 8:
				for d in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
					c.px(x + d.x * 2, y + d.y * 2, tip)
					c.px(x + d.x * 3, y + d.y * 3, end)
	return c.img


## A slanted gleam that runs along the bar, 5 frames of 40x10 that widen and narrow.
func gleam() -> Image:
	var c := Canvas.new(40 * 5, BAR_H)
	for f in 5:
		var wide: int = [3, 8, 14, 8, 3][f]
		for y in BAR_H:
			var x := f * 40 + 20 - wide / 2 + (BAR_H - y) / 2 - 3
			c.rect(x - 2, y, wide + 4, 1, P.ICE)
			c.rect(x, y, wide, 1, P.WHITE)
			if wide > 5:
				c.rect(x + wide + 4, y, 2, 1, P.ICE)
	return c.img


func _shape() -> void:
	var lines: Array[PackedVector2Array] = []
	for stroke in STROKES:
		var line := PackedVector2Array()
		for q in stroke:
			line.append(Vector2(q[0], q[1]) * SCALE + SHIFT)
		lines.append(line)
	_face.resize(W * H)
	_far.resize(W * H)
	_far.fill(99.0)
	for line in lines:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var room := Rect2(a, Vector2.ZERO).expand(b).grow(FAT + 8.0)
			for y in range(maxi(0, int(room.position.y)), mini(H, int(room.end.y))):
				for x in range(maxi(0, int(room.position.x)), mini(W, int(room.end.x))):
					var p := Vector2(x + 0.5, y + 0.5)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
					_far[y * W + x] = minf(_far[y * W + x], d)
	for i in W * H:
		var y := i / W
		_face[i] = 1 if _far[i] <= FAT or (y >= BAR_Y and y < BAR_Y + BAR_H) else 0


func _solid(x: int, y: int) -> bool:
	# The bar goes on past both sides.
	return y >= 0 and y < H and _face[y * W + clampi(x, 0, W - 1)] == 1


func _still() -> Image:
	var c := Canvas.new(W, H)
	# Neon behind the letters: two rings, each darker than the last.
	for y in H:
		for x in W:
			var d := _far[y * W + x] - FAT
			if d < 4.0:
				c.px(x, y, P.PLUM)
			elif d < 7.5:
				c.px(x, y, P.WINE)
	# A dark gap, so that the letters stand free of the glow.
	for y in H:
		for x in range(-4, W + 4):
			if _solid(x, y):
				for k in DEEP + 1:
					c.rect(x + k / 2 - 1, y + k - 1, 3, 3, P.INK)
	# The side of the letters, seen from above.
	for k in range(DEEP, 0, -1):
		for y in H:
			for x in range(-4, W):
				if _solid(x, y):
					c.px(x + k / 2, y + k, P.WINE if k > DEEP - 2 else P.PLUM)
	for y in H:
		for x in W:
			if _solid(x, y):
				c.px(x, y, _tone(x, y))
	return c.img


## Chrome that gets brighter towards the bar: blue sky above it, pink neon below.
func _tone(x: int, y: int) -> Color:
	var d := y - BAR_Y
	if d >= 0 and d < BAR_H:
		return _bar_tone(d)
	var bands := [[32, P.AZURE], [40, P.SKY], [51, P.ICE], [58, P.PEARL], [66, P.WHITE]]
	if d >= BAR_H:
		bands = [[82, P.WHITE], [89, P.BLUSH], [96, P.PINK], [200, P.ORCHID]]
	var tone: Color = bands[-1][1]
	for i in bands.size():
		if y < bands[i][0]:
			tone = bands[i][1]
			# One line of the next band just before it starts, like an old game's sky.
			if i + 1 < bands.size() and y == bands[i][0] - 2:
				tone = bands[i + 1][1]
			break
	if not _solid(x - 1, y - 1) or not _solid(x, y - 1):
		return P.WHITE
	if not _solid(x + 1, y + 1) and not _solid(x, y + 1):
		return P.DARKER[tone]
	return tone


func _bar_tone(d: int) -> Color:
	# Just short of white, so that there is room to glitter.
	return P.WHITE if d < 2 else P.PEARL if d < BAR_H - 2 else P.MIST if d == BAR_H - 2 else P.ASH
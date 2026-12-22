extends RefCounted
## Small hard-edged drawing surface used by the art scripts. Light is painted in flat
## bands, and every lit pixel lands on a palette colour.

const P := preload("res://scripts/palette.gd")

static var _lit := {}
static var _lab: Array[Vector3] = []

var img: Image
var w: int
var h: int


func _init(width: int, height: int) -> void:
	w = width
	h = height
	img = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		img.set_pixel(x, y, c)


func rect(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, rw, rh).intersection(Rect2i(0, 0, w, h)), c)


func clear(x: int, y: int, rw: int, rh: int) -> void:
	rect(x, y, rw, rh, Color(0, 0, 0, 0))


## Box lit from the top left: light top and left edges, dark bottom and right edges.
func box(x: int, y: int, rw: int, rh: int, base: Color, light: Color, dark: Color) -> void:
	rect(x, y, rw, rh, base)
	rect(x, y + rh - 1, rw, 1, dark)
	rect(x + rw - 1, y, 1, rh, dark)
	rect(x, y, rw - 1, 1, light)
	rect(x, y, 1, rh - 1, light)


func frame(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	rect(x, y, rw, 1, c)
	rect(x, y + rh - 1, rw, 1, c)
	rect(x, y, 1, rh, c)
	rect(x + rw - 1, y, 1, rh, c)


func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(x, y, c)


func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	for i in steps + 1:
		var t := 0.0 if steps == 0 else float(i) / steps
		px(roundi(lerpf(x0, x1, t)), roundi(lerpf(y0, y1, t)), c)


## A cable that sags between two points.
func cable(x0: int, y0: int, x1: int, y1: int, sag: int, c: Color) -> void:
	var last := Vector2i(x0, y0)
	for i in range(1, 25):
		var t := i / 24.0
		var p := Vector2i(roundi(lerpf(x0, x1, t)), roundi(lerpf(y0, y1, t) + sag * 4.0 * t * (1.0 - t)))
		line(last.x, last.y, p.x, p.y, c)
		last = p


func blit(src: Image, x: int, y: int) -> void:
	img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x, y))


## Adds a one pixel outline: lit colour on the top and left, dark on the bottom and right.
func outline(lit: Color, dark: Color) -> void:
	var src: Image = img.duplicate()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			var below := y + 1 < h and src.get_pixel(x, y + 1).a > 0.0
			var right := x + 1 < w and src.get_pixel(x + 1, y).a > 0.0
			var above := y > 0 and src.get_pixel(x, y - 1).a > 0.0
			var left := x > 0 and src.get_pixel(x - 1, y).a > 0.0
			if above or left:
				img.set_pixel(x, y, dark)
			elif below or right:
				img.set_pixel(x, y, lit)

# --- Light ----------------------------------------------------------------

## Brightens one pixel towards a light colour and snaps it to the palette. Dark seams
## take less light, so the drawing underneath stays readable.
func light(x: int, y: int, target: Color, amount: float) -> void:
	if x < 0 or y < 0 or x >= w or y >= h or amount <= 0.0:
		return
	var old := img.get_pixel(x, y)
	if old.a == 0.0:
		return
	var key := Vector3i(old.to_rgba32(), target.to_rgba32(), roundi(amount * 100.0))
	if not _lit.has(key):
		var take := amount * (0.4 + 0.6 * minf(1.0, old.get_luminance() * 7.0))
		_lit[key] = nearest(old.lerp(target, take))
	img.set_pixel(x, y, _lit[key])


static func nearest(c: Color) -> Color:
	if _lab.is_empty():
		for p in P.ALL:
			_lab.append(_oklab(p))
	var want := _oklab(c)
	var best := 0
	for i in _lab.size():
		if want.distance_squared_to(_lab[i]) < want.distance_squared_to(_lab[best]):
			best = i
	return P.ALL[best]


static func _oklab(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	var a := pow(0.4122 * l.r + 0.5363 * l.g + 0.0815 * l.b, 1.0 / 3.0)
	var b := pow(0.2119 * l.r + 0.6807 * l.g + 0.1074 * l.b, 1.0 / 3.0)
	var d := pow(0.0883 * l.r + 0.2817 * l.g + 0.63 * l.b, 1.0 / 3.0)
	return Vector3(0.2105 * a + 0.7936 * b - 0.0041 * d, 1.978 * a - 2.4286 * b + 0.4506 * d, 0.0259 * a + 0.7828 * b - 0.8087 * d)


## Halo in flat rings. Levels run from the outer ring to the inner one.
func glow(cx: float, cy: float, rx: float, ry: float, c: Color, levels: Array) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var d := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry).length()
			if d < 1.0:
				light(x, y, c, levels[mini(int((1.0 - d) * levels.size()), levels.size() - 1)])


## Light that widens downwards. The first level is the edge, the last the middle.
func cone(cx: float, y0: int, half0: float, y1: int, half1: float, c: Color, levels: Array) -> void:
	for y in range(y0, y1):
		var half := lerpf(half0, half1, float(y - y0) / maxf(1.0, y1 - y0))
		for x in range(floori(cx - half), ceili(cx + half)):
			var d := absf(x + 0.5 - cx) / half
			if d < 1.0:
				light(x, y, c, levels[mini(int((1.0 - d) * levels.size() * 1.6), levels.size() - 1)])


## Slanted patch of light, as thrown on the floor by a window.
func shaft(x: float, y0: int, y1: int, width: float, lean: float, c: Color, amount: float) -> void:
	for y in range(y0, y1):
		var from := x + (y - y0) * lean
		for i in roundi(width):
			light(roundi(from) + i, y, c, amount)


func light_rect(x: int, y: int, rw: int, rh: int, c: Color, amount: float) -> void:
	for py in range(y, y + rh):
		for px_ in range(x, x + rw):
			light(px_, py, c, amount)


## Light mirrored in a wet floor: broken streaks that spread as they come closer.
func reflect(rng: RandomNumberGenerator, x: int, y0: int, y1: int, width: float, c: Color, amount: float) -> void:
	for y in range(y0, y1):
		var t := float(y - y0) / maxf(1.0, y1 - y0)
		if rng.randf() < 0.18 + t * 0.35:
			continue
		var half := width * (0.45 + t * 0.6) * rng.randf_range(0.55, 1.0)
		var mid := x + rng.randf_range(-1.5, 1.5) * (1.0 + t * 2.0)
		for px_ in range(roundi(mid - half), roundi(mid + half)):
			light(px_, y, c, amount * (1.0 if absf(px_ - mid) < half * 0.5 else 0.6) * (1.0 - t * 0.45))


# --- Marks and shapes -----------------------------------------------------

## A letter from no human alphabet: a few strokes on a small grid.
func glyph(x: int, y: int, gw: int, gh: int, seed_value: int, c: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var rows := [0, gh / 2, gh - 1]
	var cols := [0, gw / 2, gw - 1]
	for i in 2:
		var row: int = rows[(rng.randi() + i) % 3]
		var from := 0 if rng.randf() < 0.7 else gw / 2
		rect(x + from, y + row, gw - from, 1, c)
	for i in 2:
		var col: int = cols[(rng.randi() + i) % 3]
		var from := 0 if rng.randf() < 0.6 else gh / 2
		var to := gh if from > 0 or rng.randf() < 0.6 else gh / 2 + 1
		rect(x + col, y + from, 1, to - from, c)


## Draws rows of text as pixels: any character other than a space or dot is filled.
func stamp(x: int, y: int, rows: Array, c: Color, flip := false) -> void:
	for r in rows.size():
		var line_text: String = rows[r]
		for i in line_text.length():
			if line_text[i] != "." and line_text[i] != " ":
				px(x + (line_text.length() - 1 - i if flip else i), y + r, c)


## A clump of leaves: dark mass, lighter leaves on the upper left.
func leaves(rng: RandomNumberGenerator, cx: int, cy: int, rx: int, ry: int, tones: Array) -> void:
	for i in rx * ry / 3 + 4:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf())
		var lx := cx + roundi(cos(a) * d * rx)
		var ly := cy + roundi(sin(a) * d * ry)
		var lit := clampf(0.5 - (cos(a) * 0.4 + sin(a) * 0.8) * d * 0.6, 0.0, 0.99)
		var tone: Color = tones[int(lit * tones.size())]
		rect(lx, ly, 3, 1, tone)
		rect(lx + 1, ly - 1, 1, 3, tone)
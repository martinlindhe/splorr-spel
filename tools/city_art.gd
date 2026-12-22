extends RefCounted
## Draws everything outside the windows: sky, three rows of towers, fog, traffic
## and billboards. It also lists every light that changes, so the game can switch
## them off and on (see scripts/city_layer.gd). Pictures hold the "on" state.

const Canvas := preload("res://tools/canvas.gd")
const P := preload("res://scripts/palette.gd")

const W := 640
const H := 300
const TRACK_Y := 152
const BOARD_TOWER := 3

const ANT := [
	"..#.........#..",
	"...#.......#...",
	"....#.###.#....",
	".....#####.....",
	"....##.#.##....",
	".....#####.....",
	"#......#......#",
	".##..#####..##.",
	"...#########...",
	"..#..#####..#..",
	".#.....#.....#.",
	"#....#####....#",
	"....#######....",
	"....#######....",
	".....#####.....",
]
const LIZARD := [
	"...........#####....",
	"..........###.###...",
	"..........########..",
	".........######.....",
	".#......#######.....",
	"#..##..####..##.....",
	"#...########........",
	".#.########.........",
	"..#..#...##.........",
	"....##....##........",
]

## Per layer: [x, y, w, h, kind, colour when off (index in Palette.ALL), phase].
var lights := {"far": [], "mid": [], "near": [], "boards": {}}
var _rng := RandomNumberGenerator.new()
var _signs: Array = []


func _light(id: String, x: int, y: int, w: int, h: int, kind: String, off: Color, phase := -1.0) -> void:
	lights[id].append([x, y, w, h, kind, P.ALL.find(off), phase if phase >= 0.0 else snappedf(_rng.randf() * 60.0, 0.1)])


func _pick(colors: Array) -> Color:
	return colors[_rng.randi_range(0, colors.size() - 1)]


# --- Sky ------------------------------------------------------------------

func sky() -> Canvas:
	var c := Canvas.new(1280, 720)
	_rng.seed = 5
	c.rect(0, 0, 1280, 720, P.INK)
	for i in 110:
		c.px(_rng.randi_range(0, 1279), _rng.randi_range(0, 330), P.DUSK if i % 5 else P.STEEL)
	c.rect(0, 400, 1280, 320, P.NIGHT)
	c.rect(0, 452, 1280, 268, P.WINE)
	c.rect(0, 520, 1280, 200, P.PLUM)
	for band in [[400, P.NIGHT, 0], [452, P.WINE, 0], [520, P.PLUM, 0]]:
		for i in 46:
			c.rect(_rng.randi_range(-40, 1260), band[0] - _rng.randi_range(0, 7) * 3, _rng.randi_range(30, 130), 3 if i % 3 else 6, band[1])
	# A big moon low in the smog, left of the middle of the screen, with a halo.
	c.ellipse(590, 462, 52, 50, P.WINE)
	c.ellipse(590, 462, 43, 42, P.PLUM)
	c.ellipse(590, 462, 33, 33, P.PINK)
	c.ellipse(586, 458, 28, 28, P.BLUSH)
	for crater in [[598, 470, 7, 6], [576, 448, 5, 4], [582, 474, 3, 3], [600, 446, 4, 3]]:
		c.ellipse(crater[0], crater[1], crater[2], crater[3], P.PINK)
	for i in 26:
		_cloud(c, _rng.randi_range(-60, 1260), _rng.randi_range(396, 506), _rng.randi_range(50, 170))
	return c


## Torn clouds, lit from below by the city.
func _cloud(c: Canvas, x: int, y: int, width: int) -> void:
	var rows := _rng.randi_range(4, 8)
	for r in rows:
		var t := 1.0 - absf(r - rows * 0.6) / rows
		var len := roundi(width * t * _rng.randf_range(0.6, 1.0))
		var from := x + (width - len) / 2 + _rng.randi_range(-8, 8)
		c.rect(from, y + r * 2, len, 2, P.INK if r < rows - 2 else P.WINE)
		if r == rows - 1:
			c.rect(from + len / 4, y + r * 2 + 1, len / 2, 1, P.PLUM)


# --- Towers ---------------------------------------------------------------

func city(id: String, rng_seed: int, min_h: int, max_h: int) -> Canvas:
	var c := Canvas.new(W, H)
	_rng.seed = rng_seed
	_signs.clear()
	var look: Dictionary = {
		"far": {"base": P.DUSK, "light": P.SLATE, "dark": P.DUSK, "wmin": 20, "wmax": 46,
			"lit": [P.TAN, P.PEACH, P.STEEL, P.TAN, P.SAND], "off": P.SLATE},
		"mid": {"base": P.NIGHT, "light": P.DEEP, "dark": P.INK, "wmin": 34, "wmax": 70,
			"lit": [P.AMBER, P.GOLD, P.GOLD, P.CREAM, P.SKY, P.SAND], "off": P.INK},
		"near": {"base": P.INK, "light": P.SHADE, "dark": P.BLACK, "wmin": 48, "wmax": 92,
			"lit": [P.AMBER, P.GOLD, P.GOLD, P.CREAM, P.EMBER], "off": P.SHADE},
	}[id]
	if id == "near":
		_track(c)
	var x := 0
	var n := 0
	while x < W:
		var bw: int = mini(_rng.randi_range(look.wmin, look.wmax), W - x)
		if W - x - bw < look.wmin:
			bw = W - x
		var bh := _rng.randi_range(min_h, max_h)
		# Low towers between the tall ones let the sky through.
		if n % 3 == 1:
			bh = roundi(lerpf(min_h, bh, 0.4))
		if id == "mid" and n == BOARD_TOWER:
			# This one carries the eye billboard on its roof.
			bw = 62
			bh = H - 140
			lights.boards[id] = [x + 8, H - bh - 48]
			mount(c, x + 8, H - bh - 48, 44, 40)
		_tower(c, id, x, bw, H - bh, look, n)
		x += bw
		n += 1
	# Street haze climbs the towers in three flat bands.
	var haze: Color = {"far": P.PLUM, "mid": P.PLUM, "near": P.COBALT}[id]
	var from: int = {"far": 110, "mid": 180, "near": 226}[id]
	for i in 3:
		c.light_rect(0, from + i * 26, W, 26 if i < 2 else H, haze, 0.18 + i * 0.16)
	for s: Callable in _signs:
		s.call()
	return c


func _tower(c: Canvas, id: String, x: int, bw: int, top: int, look: Dictionary, n: int) -> void:
	_rooftop(c, id, x, bw, top, look, n)
	c.rect(x, top, bw, H - top, look.base)
	var shade := maxi(3, bw / 4)
	c.rect(x + bw - shade, top, shade, H - top, look.dark)
	c.rect(x, top, 1, H - top, look.light)
	c.rect(maxi(0, x - 1), top, bw + 1, 1, look.light)
	c.rect(x, top + 2, bw, 1, look.dark)
	if id != "far":
		# Setback: the upper part is narrower on every other tower.
		if n % 2 == 0 and bw > 40:
			c.clear(x + bw - 7, top, 7, 34)
			c.rect(x + bw - 8, top, 1, 34, look.dark)
			c.rect(x + bw - 9, top + 34, 9, 1, look.light)
		# Ledges with grime below them, and pipes.
		for y in range(top + 30, H, 38):
			var ledge := bw if y > top + 34 else bw - 8
			c.rect(x, y, ledge, 1, look.light)
			c.rect(x, y + 1, ledge, 2, look.dark)
			for k in 3:
				c.rect(x + _rng.randi_range(3, ledge - 4), y + 3, 1, _rng.randi_range(3, 10), look.dark)
		if n % 3 != 1:
			c.rect(x + 3, top + 5, 1, H, look.dark)
			c.rect(x + 5, top + 12, 1, H, look.dark)
	_windows(c, id, x, bw, top, look, n)
	if id == "far":
		if n % 3 == 0:
			var sx := x + bw / 2
			_signs.append(func():
				c.rect(sx, top + 10, 3, 14, P.PLUM)
				c.rect(sx, top + 10, 1, 14, P.ORCHID))
		return
	for k in _rng.randi_range(2, 5):
		var ax := x + _rng.randi_range(4, maxi(5, bw - 18))
		var ay := top + _rng.randi_range(36, 100)
		c.box(ax, ay, 7, 5, look.light, look.light, look.dark)
		c.rect(ax + 2, ay + 2, 3, 2, look.dark)
	if id == "near" and n % 2 == 1:
		c.leaves(_rng, x + bw / 3, top + 1, 9, 4, [P.BLACK, P.INK, P.MOSS, P.FERN])
	_dress(c, id, x, bw, top, n)


func _rooftop(c: Canvas, id: String, x: int, bw: int, top: int, look: Dictionary, n: int) -> void:
	match n % 4:
		0: # stepped crown with a mast
			var inset := bw / 5
			c.box(x + inset, top - 9, bw - inset * 2, 10, look.base, look.light, look.dark)
			c.box(x + inset + 4, top - 14, bw - inset * 2 - 8, 6, look.base, look.light, look.dark)
			var mx := x + bw / 2
			c.rect(mx, top - 40, 1, 27, look.light)
			c.rect(mx - 2, top - 30, 5, 1, look.light)
			c.rect(mx - 1, top - 24, 3, 1, look.light)
			c.rect(mx - 1, top - 42, 2, 2, P.RED)
			_light(id, mx - 1, top - 42, 2, 2, "beacon", P.WINE)
		1: # water tank on legs
			var tx := x + bw / 3
			c.rect(tx, top - 5, 1, 5, look.light)
			c.rect(tx + 10, top - 5, 1, 5, look.dark)
			c.box(tx - 1, top - 16, 13, 11, look.base, look.light, look.dark)
			c.rect(tx + 1, top - 18, 9, 2, look.base)
			c.rect(tx - 1, top - 11, 13, 1, look.dark)
		2: # lattice tower
			var lx := x + bw / 2 - 4
			for k in 5:
				c.line(lx + k / 2, top - 6 * k, lx + 8 - k / 2, top - 6 * k - 6, look.light)
				c.line(lx + 8 - k / 2, top - 6 * k, lx + k / 2, top - 6 * k - 6, look.light)
			c.rect(lx + 3, top - 40, 1, 12, look.light)
			c.rect(lx + 3, top - 42, 2, 2, P.RED)
			_light(id, lx + 3, top - 42, 2, 2, "beacon", P.WINE)
		3: # sloped roof with curled eaves
			for k in 6:
				c.rect(x + k * 2, top - k - 1, bw - k * 4, 1, look.base if k < 5 else look.light)
			c.rect(x - 1, top - 2, 2, 1, look.light)
			c.rect(x + bw - 1, top - 2, 2, 1, look.dark)


func _windows(c: Canvas, id: String, x: int, bw: int, top: int, look: Dictionary, n: int) -> void:
	var right := x + bw - 3
	# Most of a tower shares one light colour; a few rooms differ.
	var main: Color = _pick(look.lit)
	if id == "far":
		for wy in range(top + 6, H, 4):
			for wx in range(x + 3, right, 3):
				if _rng.randf() < 0.4:
					# A few of them can switch off, back to the wall behind.
					var pick := hash(Vector2i(wx, wy))
					if pick % 23 == 0:
						_light(id, wx, wy, 1, 1, "window", _wall(c, wx, wy), pick / 23 % 600 / 10.0)
					c.px(wx, wy, main if _rng.randf() < 0.7 else _pick(look.lit))
		return
	match (n + id.length()) % 4:
		0: # columns of tiny lights
			for wx in range(x + 8, right - 7, 4):
				var busy := _rng.randf_range(0.35, 0.95)
				for wy in range(top + 7, H, 4):
					if _rng.randf() < busy:
						_window(c, id, wx, wy, 2, 2, main, look)
		1: # long lit floors behind mullions
			for wy in range(top + 8, H, 8):
				var on := _rng.randf() < 0.75
				var from := _rng.randi_range(0, 3) * 4
				for wx in range(x + 7, right - 8, 4):
					if on and wx > x + 7 + from and _rng.randf() < 0.92:
						_window(c, id, wx, wy, 3, 3, main, look)
					else:
						c.rect(wx, wy, 3, 3, look.dark)
		2: # flats, each with its own lamp
			for wy in range(top + 8, H, 9):
				for wx in range(x + 8, right - 10, 8):
					if _rng.randf() < 0.6:
						_window(c, id, wx, wy, 5, 5, main if _rng.randf() < 0.6 else _pick(look.lit), look)
						c.rect(wx + 2, wy, 1, 5, look.dark)
						if _rng.randf() < 0.4:
							c.rect(wx, wy, 5, 2, look.dark)
					else:
						c.rect(wx, wy, 5, 5, look.dark)
		3: # slim lift shafts and scattered dots
			for wx in range(x + 9, right - 7, 11):
				var from := top + _rng.randi_range(6, 30)
				for wy in range(from, from + _rng.randi_range(16, 70), 3):
					c.rect(wx, wy, 1, 2, main)
			for i in bw * 4:
				var wx := x + 6 + _rng.randi_range(0, maxi(1, bw - 18)) / 3 * 3
				c.rect(wx, top + 6 + _rng.randi_range(0, 34) * 5, 2, 1, _pick(look.lit))


func _wall(c: Canvas, x: int, y: int) -> Color:
	var here := c.img.get_pixel(x, y).to_rgba32()
	for p in P.ALL:
		if p.to_rgba32() == here:
			return p
	return P.INK


func _window(c: Canvas, id: String, x: int, y: int, w: int, h: int, col: Color, look: Dictionary) -> void:
	c.rect(x, y, w, h, col)
	if _rng.randf() < 0.1:
		_light(id, x, y, w, h, "window", look.off)


# --- Signs ----------------------------------------------------------------

func _dress(c: Canvas, id: String, x: int, bw: int, top: int, n: int) -> void:
	if n == BOARD_TOWER and id == "mid":
		return
	var col: Color = [P.RED, P.MINT, P.ORANGE, P.ORCHID, P.LIME, P.SKY, P.PINK][n % 7]
	var seed_value := n * 17 + id.length()
	var right := x + bw - (9 if n % 2 == 0 and bw > 40 else 1)
	match (n * 3 + id.length()) % 5:
		0:
			_signs.append(func(): _blade(c, id, right - 13, top + 14, 5, col, seed_value))
		1:
			var icon: Array = [ANT, LIZARD][n % 2]
			_signs.append(func(): _icon(c, id, x + bw / 2, top + 22, icon, col))
		2:
			_signs.append(func(): _slab(c, id, x + 6, top + 10, mini(bw - 18, 40), col, seed_value))
		3:
			_signs.append(func(): _coins(c, id, right - 11, top + 16, col, seed_value))
		4:
			# A neon edge that runs down the corner.
			_signs.append(func():
				c.glow(x + 2, top + 34, 8, 36, col, [0.25, 0.5])
				c.rect(x + 1, top + 6, 1, 56, col)
				_light(id, x + 1, top + 6, 1, 56, "neon", P.SHADE))


## Vertical sign: a stack of letters from no human alphabet.
func _blade(c: Canvas, id: String, x: int, y: int, count: int, col: Color, seed_value: int) -> void:
	c.glow(x + 5, y + count * 5, 17, count * 5 + 14, col, [0.25, 0.45, 0.6])
	c.box(x - 1, y - 1, 12, count * 10 + 2, P.BLACK, P.DUSK, P.BLACK)
	for k in count:
		c.rect(x + 1, y + 1 + k * 10, 8, 8, col)
		c.glyph(x + 2, y + 2 + k * 10, 6, 6, seed_value + k, P.INK)
	_light(id, x + 1, y + 1, 8, count * 10 - 2, "neon", P.WINE)


## Three round signs in a column.
func _coins(c: Canvas, id: String, x: int, y: int, col: Color, seed_value: int) -> void:
	for k in 3:
		c.glow(x, y + k * 14, 14, 14, col, [0.25, 0.5])
	for k in 3:
		c.ellipse(x, y + k * 14, 6, 6, col)
		if k % 2:
			c.ellipse(x, y + k * 14, 4.6, 4.6, P.INK)
		c.glyph(x - 2, y - 2 + k * 14, 5, 5, seed_value + k, col if k % 2 else P.INK)
		_light(id, x - 5, y - 6 + k * 14, 10, 12, "chase", P.WINE, k)


## Wide lit panel with a few letters.
func _slab(c: Canvas, id: String, x: int, y: int, w: int, col: Color, seed_value: int) -> void:
	c.glow(x + w / 2, y + 7, w / 2 + 12, 20, col, [0.25, 0.45, 0.6])
	c.rect(x - 1, y - 1, w + 2, 16, P.BLACK)
	c.rect(x, y, w, 14, col)
	c.rect(x, y, w, 1, P.CREAM)
	for k in (w - 6) / 8:
		c.glyph(x + 3 + k * 8, y + 3, 6, 6, seed_value + k, P.INK)
	c.rect(x + 3, y + 11, w * 2 / 3, 1, P.INK)
	_light(id, x, y, w, 14, "neon", P.WINE)


func _icon(c: Canvas, id: String, cx: int, y: int, rows: Array, col: Color) -> void:
	var w: int = rows[0].length()
	var x := cx - w / 2
	c.glow(cx, y + rows.size() / 2, w / 2 + 11, rows.size() / 2 + 11, col, [0.25, 0.45, 0.6])
	c.rect(x - 2, y - 2, w + 4, rows.size() + 4, P.BLACK)
	c.stamp(x, y, rows, col)
	_light(id, x, y, w, rows.size(), "neon", P.BLACK)


## Raised railway in front of the middle towers. The train itself is a sprite.
func _track(c: Canvas) -> void:
	for x in range(30, W, 128):
		c.rect(x, TRACK_Y + 6, 8, H, P.INK)
		c.rect(x, TRACK_Y + 6, 1, H, P.DUSK)
		c.rect(x + 6, TRACK_Y + 6, 2, H, P.BLACK)
		c.rect(x - 6, TRACK_Y + 6, 20, 3, P.INK)
		c.rect(x - 3, TRACK_Y + 9, 14, 3, P.INK)
	c.rect(0, TRACK_Y, W, 6, P.INK)
	c.rect(0, TRACK_Y, W, 1, P.DUSK)
	c.rect(0, TRACK_Y + 5, W, 1, P.BLACK)
	for x in range(0, W, 16):
		c.rect(x, TRACK_Y + 2, 1, 3, P.BLACK)
	# The noodle billboard stands on the track.
	lights.boards["near"] = [430, TRACK_Y - 56]
	mount(c, 430, TRACK_Y - 56, 52, 38)
	c.rect(438, TRACK_Y - 16, 2, 16, P.BLACK)
	c.rect(472, TRACK_Y - 16, 2, 16, P.BLACK)
	for x in range(10, W, 32):
		c.rect(x, TRACK_Y + 3, 2, 1, P.GOLD)
	for x in range(94, W, 128):
		c.rect(x, TRACK_Y + 3, 2, 1, P.RED)
		_light("near", x, TRACK_Y + 3, 2, 1, "beacon", P.RUST)


# --- Fog ------------------------------------------------------------------

## A bank of flat fog that repeats every 640 pixels. Solid at the bottom, with
## stepped puffs along the top and loose wisps above them.
func fog(rng_seed: int, h: int, body: Color, lit: Color) -> Canvas:
	var c := Canvas.new(W, h)
	_rng.seed = rng_seed
	var puffs: Array[Vector3] = []
	var x := 0
	while x < W:
		var r := _rng.randi_range(16, 44)
		puffs.append(Vector3(x, _rng.randi_range(h / 2 - 6, h / 2 + 12), r))
		x += _rng.randi_range(r / 2, r + 14)
	var top := PackedInt32Array()
	for px in W:
		var y := h - 6
		for p in puffs:
			for wrap in [-W, 0, W]:
				var dx := absf(px - p.x - wrap) / p.z
				if dx < 1.0:
					y = mini(y, roundi(p.y - sqrt(1.0 - dx * dx) * p.z * 0.42))
		# Two pixel steps keep the edge chunky.
		top.append(y / 2 * 2)
	for px in W:
		c.rect(px, top[px / 2 * 2], 1, h, body)
	# Lighter streaks inside the bank keep it from reading as a hill.
	for i in 40:
		var sx := _rng.randi_range(0, W - 1)
		var len := _rng.randi_range(18, 90)
		var sy := mini(h - 2, top[sx] + _rng.randi_range(3, h / 2))
		for k in len:
			if top[(sx + k) % W] < sy - 2:
				c.px((sx + k) % W, sy, lit)
	for i in 26:
		var len := _rng.randi_range(14, 70)
		var wx := _rng.randi_range(0, W - 1)
		var wy := _rng.randi_range(2, h / 2 + 2)
		for k in len:
			c.px((wx + k) % W, wy, body)
			if k > 4 and k < len - 8:
				c.px((wx + k) % W, wy + 1, body)
	return c


# --- Traffic and billboards -----------------------------------------------

## A dark train with warm windows and commuters behind the glass.
func train() -> Canvas:
	var c := Canvas.new(212, 14)
	_rng.seed = 8
	for k in 4:
		var x := k * 53
		c.box(x, 1, 52, 11, P.SHADE, P.SLATE, P.BLACK)
		c.rect(x + 1, 9, 50, 2, P.INK)
		for w in 6:
			c.rect(x + 4 + w * 8, 3, 6, 4, P.GOLD if (w + k) % 4 else P.AMBER)
			if _rng.randf() < 0.55:
				var head := x + 5 + w * 8 + _rng.randi_range(0, 2)
				c.rect(head, 5, 2, 2, P.UMBER)
				if w % 3 == 0:
					c.px(head - 1, 4, P.UMBER)
					c.px(head + 2, 4, P.UMBER)
		c.rect(x + 2, 8, 48, 1, P.RED)
		c.rect(x + 6, 12, 10, 2, P.BLACK)
		c.rect(x + 36, 12, 10, 2, P.BLACK)
	c.clear(210, 1, 2, 3)
	c.rect(209, 8, 2, 2, P.CREAM)
	return c


## Flying cars: 2 looks, facing right on row 0 and left on row 1.
func cars() -> Canvas:
	var c := Canvas.new(48, 16)
	for row in 2:
		for k in 2:
			var o := k * 24
			var y := row * 8
			var big := k == 1
			var len := 14 if big else 11
			c.rect(o + 5, y + 3, len, 3, P.INK)
			c.rect(o + 8, y + 1, len - 6, 2, P.INK)
			c.rect(o + 9, y + 1, len - 8, 1, P.STEEL)
			c.rect(o + 6, y + 6, len - 2, 1, P.AZURE if big else P.PLUM)
			var front := o + 5 + len if row == 0 else o + 1
			var back := o + 3 if row == 0 else o + 5 + len
			c.rect(front, y + 4, 4, 1, P.GOLD)
			c.rect(back, y + 4, 2, 1, P.RED)
			if big:
				c.px(o + 11, y, P.AMBER)
	return c


## An eye that looks around, blinks and glitches. 6 frames of 44x40.
func board_eye() -> Canvas:
	var c := Canvas.new(44 * 6, 40)
	for f in 6:
		var o := f * 44
		c.box(o, 0, 44, 40, P.BLACK, P.DUSK, P.BLACK)
		c.rect(o + 2, 2, 40, 36, P.WINE)
		for y in range(3, 38, 3):
			c.rect(o + 2, y, 40, 1, P.PLUM)
		if f == 3:
			c.rect(o + 7, 19, 30, 3, P.PINK)
			for k in 5:
				c.rect(o + 9 + k * 6, 22, 2, 4, P.PINK)
			continue
		c.ellipse(o + 22, 20, 17, 11, P.ORCHID)
		c.ellipse(o + 22, 20, 14, 8, P.BLUSH)
		var look: int = [0, 0, -5, 0, 5, 0][f]
		c.ellipse(o + 22 + look, 20, 7, 7.5, P.FERN)
		c.ellipse(o + 21.5 + look, 19.5, 5.5, 6, P.LIME)
		# A slit pupil: this city is not only for humans.
		c.ellipse(o + 22 + look, 20, 1.6, 6, P.INK)
		c.rect(o + 18 + look, 16, 2, 2, P.WHITE)
		if f == 5:
			for y in [9, 17, 18, 27]:
				var part := c.img.get_region(Rect2i(o + 2, y, 34, 2))
				c.img.blit_rect(part, Rect2i(0, 0, 34, 2), Vector2i(o + 8, y))
				c.rect(o + 2, y, 6, 2, P.ACID)
	return c


## A bowl of noodles with rising steam. 4 frames of 52x38.
func board_noodles() -> Canvas:
	var c := Canvas.new(52 * 4, 38)
	for f in 4:
		var o := f * 52
		c.box(o, 0, 52, 38, P.BLACK, P.DUSK, P.BLACK)
		c.rect(o + 2, 2, 48, 34, P.BRICK)
		c.ellipse(o + 26, 20, 21, 16, P.RED)
		c.ellipse(o + 26, 20, 17, 13, P.ORANGE)
		for s in 3:
			for y in 9:
				var sway: int = [0, 1, 1, 0, 0, -1, -1, 0][(y + f * 2 + s * 3) % 8]
				c.rect(o + 17 + s * 8 + sway, 5 + y, 2, 1, P.CREAM)
		c.rect(o + 11, 17, 30, 3, P.GOLD)
		for k in 7:
			c.rect(o + 12 + k * 4, 17 + (k + f) % 2, 2, 2, P.CREAM)
		c.line(o + 32, 17, o + 45, 6, P.UMBER)
		c.line(o + 35, 17, o + 47, 8, P.UMBER)
		for y in 12:
			c.rect(o + 10 + y / 2, 20 + y, 32 - y / 2 * 2, 1, P.COBALT if y != 4 else P.CREAM)
		c.rect(o + 10, 20, 32, 1, P.ICE)
		c.rect(o + 19, 32, 14, 2, P.NIGHT)
	return c


## Fits a billboard frame onto a tower picture.
func mount(c: Canvas, x: int, y: int, w: int, h: int) -> void:
	c.rect(x + 8, y + h, 2, 8, P.BLACK)
	c.rect(x + w - 10, y + h, 2, 8, P.BLACK)
	c.rect(x - 2, y - 2, w + 4, h + 4, P.BLACK)
	c.rect(x - 2, y + h + 1, w + 4, 2, P.DUSK)


## Leaves, cables and string lights that pass in front of the camera.
func overhead() -> Canvas:
	var c := Canvas.new(W, 48)
	_rng.seed = 21
	c.cable(0, 4, 210, 8, 24, P.BLACK)
	c.cable(0, 4, 210, 8, 23, P.BLACK)
	c.cable(210, 8, 430, 2, 30, P.BLACK)
	c.cable(430, 2, 639, 4, 18, P.BLACK)
	for i in 5:
		var t := (i + 0.5) / 5.0
		var bx := roundi(lerpf(210, 430, t))
		var by := roundi(lerpf(8, 2, t) + 30 * 4.0 * t * (1.0 - t))
		c.ellipse(bx, by + 5, 5, 5, P.BROWN)
		c.ellipse(bx, by + 5, 3.4, 3.4, P.ORANGE)
		c.ellipse(bx, by + 5, 2, 2.4, P.CREAM)
		c.rect(bx - 1, by, 2, 2, P.BLACK)
	for spot in [[30, 4, 44, 12], [92, 0, 30, 8], [560, 2, 52, 13], [620, 6, 30, 10]]:
		c.leaves(_rng, spot[0], spot[1], spot[2], spot[3], [P.BLACK, P.BLACK, P.INK, P.MOSS])
	return c

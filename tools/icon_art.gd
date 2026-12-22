extends RefCounted
## The app icon, and the phone on the "turn your phone" notice.

const Canvas := preload("res://tools/canvas.gd")
const FoeArt := preload("res://tools/foe_art.gd")
const P := preload("res://scripts/palette.gd")

const SCENE := 72
## Icon size to enlargement. Each size shows the middle of the same drawing, so that it is
## always enlarged by a whole number.
const TIMES := {144: 2, 180: 3, 512: 8}

static var _scene: Image


func icon(size: int) -> Image:
	if not _scene:
		_scene = _draw_scene()
	var times: int = TIMES[size]
	var part := size / times
	var from := (SCENE - part) / 2
	var img := _scene.get_region(Rect2i(from, from, part, part))
	img.resize(size, size, Image.INTERPOLATE_NEAREST)
	return img


## The rocket with the whole band aboard, in front of a purple planet.
func _draw_scene() -> Image:
	var c := Canvas.new(SCENE, SCENE)
	c.rect(0, 0, SCENE, SCENE, P.INK)
	for s in [[12, 14, P.ICE], [22, 9, P.STEEL], [9, 30, P.SLATE], [30, 15, P.PINK], [14, 60, P.STEEL], [27, 63, P.ICE], [44, 61, P.SLATE], [61, 58, P.STEEL], [38, 8, P.SLATE]]:
		c.px(s[0], s[1], s[2])
	for s in [[17, 20], [54, 63]]:
		c.rect(s[0] - 1, s[1], 3, 1, P.SKY)
		c.rect(s[0], s[1] - 1, 1, 3, P.SKY)
		c.px(s[0], s[1], P.WHITE)
	c.ellipse(56, 18, 21, 21, P.WINE)
	c.ellipse(54, 16, 18, 18, P.PLUM)
	c.ellipse(48, 9, 6, 4, P.WINE)
	c.ellipse(62, 14, 4, 3, P.WINE)
	# The last cell of the upper row: everybody aboard.
	var ship: Image = FoeArt.new().ship_boarding().get_region(Rect2i(440, 0, 88, 64))
	c.blit(ship, -10, 8)
	return c.img


## Upright, slanted, lying. Three drawings, 56 pixels each.
func turn() -> Image:
	var c := Canvas.new(168, 56)
	_phone(c, 17, 8, 22, 40)
	for y in 56:
		for x in 56:
			# A slanted body, drawn from its four edges.
			var a := (x - 28) + (y - 28)
			var b := (x - 28) - (y - 28)
			if absi(a) <= 27 and absi(b) <= 15:
				var edge := absi(a) >= 26 or absi(b) >= 14
				var lit := a <= -26 or b >= 14 and a < 0 or b <= -14 and a < 0
				var tone := P.SHADE
				if edge:
					tone = P.PINK if lit else P.PLUM
				elif absi(a) <= 19 and absi(b) <= 10:
					tone = P.NIGHT
				c.px(56 + x, y, tone)
	_phone(c, 112 + 8, 17, 40, 22)
	return c.img


func _phone(c, x: int, y: int, w: int, h: int) -> void:
	c.box(x, y, w, h, P.SHADE, P.PINK, P.PLUM)
	for corner in [[x, y], [x + w - 1, y], [x, y + h - 1], [x + w - 1, y + h - 1]]:
		c.clear(corner[0], corner[1], 1, 1)
	if h > w:
		c.rect(x + 3, y + 6, w - 6, h - 12, P.NIGHT)
		c.rect(x + w / 2 - 2, y + 3, 4, 1, P.STEEL)
	else:
		c.rect(x + 6, y + 3, w - 12, h - 6, P.NIGHT)
		c.rect(x + 3, y + h / 2 - 2, 1, 4, P.STEEL)

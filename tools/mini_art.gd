extends RefCounted
## The band in miniature for the start screen, about 22 pixels tall and drawn by hand,
## pixel by pixel: a shrunken copy of the big ones would be mush.
## One row for each, in the order of BandMember.LIST: 6 walking frames, a hop, standing.
## There is a second sheet that faces left, with the light still from the top left.

const Canvas := preload("res://tools/canvas.gd")
const P := preload("res://scripts/palette.gd")

const CW := 24
const CH := 28
const FOOT := 26
const COLUMNS := 8

const TONES := {
	"k": P.BLACK, "i": P.INK, "h": P.SHADE, "d": P.DUSK, "s": P.SLATE, "t": P.STEEL, "a": P.ASH, "m": P.MIST, "p": P.PEARL, "w": P.WHITE,
	"u": P.UMBER, "b": P.BROWN, "n": P.TAN, "y": P.SAND, "r": P.RUST, "e": P.EMBER, "o": P.ORANGE, "A": P.AMBER, "G": P.GOLD,
	"g": P.MOSS, "f": P.FERN, "l": P.LEAF, "L": P.LIME, "Y": P.LEMON, "c": P.ICE, "C": P.SKY,
}

## Head and body, 16 rows of 16, facing right.
const BODIES := [
	[
		"....ssssss......",
		"....ddddAd......",
		"....dddddd......",
		"..ssssssssss....",
		"....bpwwww......",
		"....bpwwkw......",
		".....pwwwww.....",
		".....pkkkk......",
		"......ppw.......",
		"..LGtmmwwlA.....",
		".YLAtmmwmmt.....",
		".YlAAtmmmt......",
		".LlAdsmmwm......",
		".LlAdsddyn......",
		"YLlAdsddd.......",
		"Ll.Adsddd.......",
	],
	[
		".....aaaa.......",
		"....ammmma......",
		"...ammmmaaa.....",
		"...wtwtwtwt.....",
		"...maaannky.....",
		"...maaannyyy....",
		"...maabbbbb.....",
		"...taannyy......",
		"...bb.nnn.......",
		"....tmmmaa......",
		"...tmaamas......",
		"...tmaamas......",
		"...tmtaaas......",
		"...tmtaaas......",
		"....nytaas......",
		"....ttttts......",
	],
	[
		"....f..n.l......",
		"..n.oooooo......",
		"...oooooooo.....",
		".l.ooooennkkk...",
		"..fooooeyky.....",
		"...ooooeyyyy....",
		".n.oooooeyy.....",
		"..loooooee......",
		"...foooooo......",
		"..nflnooeo......",
		".flnfloeeo......",
		".nflnfloott.w...",
		".lfnlfnoytttt...",
		".fnlfnlfntkkt...",
		"flnflfnl.tttt...",
		"l.fn.lfnd.......",
	],
	[
		"....pwwwwp......",
		"...pwwwwwwp.....",
		"...pwwwwwwm.....",
		"...mmmmmmmm.....",
		"....bnnyyy......",
		"....bttccsc.....",
		"....nnyyyyy.....",
		".....nayan......",
		".wpwpwpwpwpw....",
		".mwmwmwmwmwm....",
		"...mpwwpwm......",
		"...mpwpwwm......",
		"...mpmpwpm......",
		"...mpmsppm......",
		"...mppsppm......",
		"....sssss.......",
	],
	[
		"...t.t.t.t......",
		"..tsssssssst....",
		"..sssdsdsdss....",
		"..stststststs...",
		"....bnikkkkk....",
		"....bnikkcck....",
		"....baayyyy.....",
		"....aammmaa.....",
		".....amama......",
		"...tswssdw......",
		"..tsssswddw.....",
		"..tssswddwd.....",
		"..tsswsddwd.....",
		"..tssswddwd.....",
		"...tLLsddd......",
		"...tssddd.......",
	],
]
const PANTS := [[P.DUSK, P.SHADE], [P.STEEL, P.SLATE], [P.DUSK, P.SHADE], [P.SLATE, P.DUSK], [P.DUSK, P.SHADE]]

## Where the near foot is in each walking frame, and how high. The far one is half a
## round behind.
const STEP_X := [4, 2, -1, -4, -2, 2]
const STEP_UP := [0, 0, 0, 0, 2, 2]


## From dark to light, for moving the light to the other side of a mirrored picture.
const RAMPS := ["ihdstampw", "ubny", "reoAG", "gflLY", "Cc"]


func sheet(left := false) -> Image:
	var out := Image.create_empty(CW * COLUMNS, CH * BODIES.size(), false, Image.FORMAT_RGBA8)
	for r in BODIES.size():
		for f in COLUMNS:
			out.blit_rect(_one(r, f, left), Rect2i(0, 0, CW, CH), Vector2i(f * CW, r * CH))
	return out


func _one(who: int, f: int, left: bool) -> Image:
	var c := Canvas.new(CW, CH)
	var bob := 0
	var feet := [Vector2i(1, 0), Vector2i(-2, 0)]
	if f < 6:
		bob = 1 if f in [0, 3] else 0
		feet = [Vector2i(STEP_X[f], STEP_UP[f]), Vector2i(STEP_X[(f + 3) % 6], STEP_UP[(f + 3) % 6])]
	elif f == 6:
		bob = -1
		feet = [Vector2i(3, 4), Vector2i(-3, 2)]
	var top := FOOT - 21 + bob
	# Far leg, near leg, then the body over the hips.
	for k in [1, 0]:
		var foot: Vector2i = feet[k]
		var tone: Color = PANTS[who][k]
		for y in range(top + 15, FOOT - 1 - foot.y):
			var t := float(y - top - 15) / 6.0
			c.rect(10 + roundi(lerpf(0.0, foot.x, t)), y, 3, 1, tone)
		c.rect(10 + foot.x, FOOT - 2 - foot.y, 4 if k == 0 else 3, 2, P.STEEL if k == 0 else P.SLATE)
	var body: Array = BODIES[who]
	for y in body.size():
		var row: String = body[y]
		for x in row.length():
			if row[x] != ".":
				c.px(x + 4, top + y, TONES[row[x]])
	if left:
		c.img.flip_x()
		_relight(c)
	c.outline(P.DUSK, P.BLACK)
	return c.img


## Mirroring puts the light on the wrong side. The left edge of every row gets a step
## lighter again, and the right edge a step darker.
func _relight(c: Canvas) -> void:
	for y in CH:
		var used := range(CW).filter(func(x: int): return c.img.get_pixel(x, y).a > 0.0)
		if used.size() < 4:
			continue
		for edge in [[used[0], 1], [used[-1], -1]]:
			var here := c.img.get_pixel(edge[0], y)
			for ramp: String in RAMPS:
				for i in ramp.length():
					if here.is_equal_approx(TONES[ramp[i]]):
						c.img.set_pixel(edge[0], y, TONES[ramp[clampi(i + edge[1], 0, ramp.length() - 1)]])
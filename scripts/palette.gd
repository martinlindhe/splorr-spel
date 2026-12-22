class_name Palette
## New Worlds 46 (https://lospec.com/palette-list/new-worlds-46), all 46 colours.
## Every colour on screen, interface and effects included, comes from here.

# Neutrals: walls, metal, night.
const BLACK := Color("000000")
const INK := Color("121017")
const SHADE := Color("21212c")
const DUSK := Color("333443")
const SLATE := Color("4c505b")
const STEEL := Color("777e86")
const ASH := Color("9da1a4")
const MIST := Color("cbcbcb")
const PEARL := Color("e2e2e2")
const WHITE := Color("ffffff")

# Wood, skin and rust.
const SOIL := Color("261918")
const UMBER := Color("33211c")
const BROWN := Color("5b3728")
const WOOD := Color("82502e")
const TAN := Color("ab6f3b")
const PEACH := Color("c89050")
const SAND := Color("dbae65")

# Fire and lamp light.
const RUST := Color("6e2727")
const BRICK := Color("962626")
const RED := Color("cd2424")
const EMBER := Color("e25d26")
const ORANGE := Color("e68127")
const AMBER := Color("f4aa41")
const GOLD := Color("f8cd7c")

# Hot white and yellow neon.
const CREAM := Color("f9ffb7")
const LEMON := Color("fdff90")
const YELLOW := Color("f3f647")

# Leaves and scales.
const MOSS := Color("2a5641")
const FERN := Color("35823a")
const LEAF := Color("59b341")
const LIME := Color("9bd24d")

# Sea green neon and old screens.
const PETROL := Color("466573")
const TEAL := Color("40898e")
const MINT := Color("34c5a3")
const ACID := Color("41ee95")

# Blue night and carapace.
const NIGHT := Color("1b254e")
const DEEP := Color("1d355e")
const COBALT := Color("265a86")
const AZURE := Color("3577a3")
const SKY := Color("4f99ba")
const ICE := Color("8fc8d6")

# Purple neon and haze.
const WINE := Color("331a3b")
const PLUM := Color("662a71")
const ORCHID := Color("c756be")
const PINK := Color("e284d0")
const BLUSH := Color("eebed1")

const ALL: Array[Color] = [
	BLACK, INK, SHADE, DUSK, SLATE, STEEL, ASH, MIST, PEARL, WHITE,
	SOIL, UMBER, BROWN, WOOD, TAN, PEACH, SAND,
	RUST, BRICK, RED, EMBER, ORANGE, AMBER, GOLD,
	CREAM, LEMON, YELLOW,
	MOSS, FERN, LEAF, LIME,
	PETROL, TEAL, MINT, ACID,
	NIGHT, DEEP, COBALT, AZURE, SKY, ICE,
	WINE, PLUM, ORCHID, PINK, BLUSH,
]

## One step darker, staying in the same family of colour.
const DARKER := {
	WHITE: MIST, PEARL: MIST, MIST: ASH, ASH: STEEL, STEEL: SLATE, SLATE: DUSK, DUSK: SHADE, SHADE: INK, INK: INK, BLACK: BLACK,
	SAND: PEACH, PEACH: TAN, TAN: WOOD, WOOD: BROWN, BROWN: UMBER, UMBER: SOIL, SOIL: INK,
	CREAM: GOLD, LEMON: GOLD, YELLOW: AMBER, GOLD: SAND, AMBER: ORANGE, ORANGE: EMBER, EMBER: BRICK, RED: BRICK, BRICK: RUST, RUST: UMBER,
	LIME: LEAF, LEAF: FERN, FERN: MOSS, MOSS: DUSK,
	ACID: MINT, MINT: TEAL, TEAL: PETROL, PETROL: DUSK,
	ICE: SKY, SKY: AZURE, AZURE: COBALT, COBALT: DEEP, DEEP: NIGHT, NIGHT: INK,
	BLUSH: PINK, PINK: ORCHID, ORCHID: PLUM, PLUM: WINE, WINE: INK,
}


## Lookup picture for darkening the whole screen by up to so many steps. Each step is a
## 1024x32 block below the last; a colour's top five bits per channel pick the pixel.
static func shades(steps: int) -> Image:
	var img := Image.create_empty(1024, 32 * steps, false, Image.FORMAT_RGBA8)
	for c in ALL:
		var dark := c
		for i in steps:
			dark = DARKER[dark]
			img.set_pixelv(shade_cell(c) + Vector2i(0, 32 * i), dark)
	return img


## Lookup picture that gives the nearest palette colour for any colour, for the pixels
## behind see-through things. Laid out like one block of shades(). Slow, so the art
## build saves it as a file.
static func nearest() -> Image:
	var img := Image.create_empty(1024, 32, false, Image.FORMAT_RGBA8)
	var labs: Array[Vector3] = []
	for c in ALL:
		labs.append(_lab(c))
	for y in 32:
		for x in 1024:
			var at := _lab(Color8(x % 32 * 8 + 4, y * 8 + 4, x / 32 * 8 + 4))
			var best := 0
			var least := INF
			for i in labs.size():
				var d := at.distance_squared_to(labs[i])
				if d < least:
					least = d
					best = i
			img.set_pixel(x, y, ALL[best])
	for c in ALL:
		img.set_pixelv(shade_cell(c), c)
	return img


## Oklab, where distances match what the eye sees.
static func _lab(c: Color) -> Vector3:
	var n := c.srgb_to_linear()
	var l := pow(0.4122 * n.r + 0.5363 * n.g + 0.0514 * n.b, 1.0 / 3.0)
	var m := pow(0.2119 * n.r + 0.6807 * n.g + 0.1074 * n.b, 1.0 / 3.0)
	var s := pow(0.0883 * n.r + 0.2817 * n.g + 0.63 * n.b, 1.0 / 3.0)
	return Vector3(0.2105 * l + 0.7936 * m - 0.0041 * s, 1.978 * l - 2.4286 * m + 0.4506 * s, 0.0259 * l + 0.7828 * m - 0.8087 * s)


static func shade_cell(c: Color) -> Vector2i:
	return Vector2i(c.r8 / 8 + c.b8 / 8 * 32, c.g8 / 8)

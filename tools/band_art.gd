extends "res://tools/figure.gd"
## Draws the four band members and the things they throw. A sheet is a grid of 16
## columns that holds every frame facing right, then every frame facing left:
##
##    0 idle x4, 4 walk x8, 12 attack x5, 17 rise, 18 fall, 19 hurt, 20 knocked out x2,
##   22 play x4, 26 attack in the air x5, 31 attack while running (5 x 8 walk steps)
##
## Drawing coordinates face right, with the feet at y 66 and the body around x 24.

const CW := 96
const CH := 96
const ORIGIN := Vector2i(24, 26)
const FRAMES := 71
const GRID := 16
const FOOT_Y := 66.0
const HIP_Y := 43.0

const WALK_X: Array[float] = [10, 5, 0, -5, -10, -7, 1, 8]
const WALK_LIFT: Array[float] = [0, 0, 0, 0, 1, 5, 6, 3]
const WALK_BOB: Array[float] = [1, 1, 0, 0, 1, 1, 0, 0]

var _leg_len := 11.0
var _col := 0


# --- Who plays in the band --------------------------------------------------

## Ramps run: outline, shadow, base, lit edge. "rim" is the city light that catches
## the back of the head and shoulders.
static func roster() -> Dictionary:
	var pale := [P.WOOD, P.TAN, P.SAND, P.GOLD]
	var black_pants := [P.BLACK, P.INK, P.SHADE, P.DUSK]
	var boots := [P.BLACK, P.INK, P.DUSK, P.STEEL]
	return {
		# The hero is the only one in a glowing sea green coat. One hand is chrome.
		"hacker": {
			"kind": "human", "plays": "guitar", "skin": pale, "hair": [P.WINE, P.PLUM, P.ORCHID, P.PINK],
			"hand": [P.DUSK, P.SLATE, P.ASH, P.WHITE],
			"top": [P.PETROL, P.TEAL, P.MINT, P.ACID], "pants": black_pants, "boots": [P.BLACK, P.WINE, P.PLUM, P.ORCHID],
			"tail": 9.0, "neon": P.PINK, "rim": P.CREAM,
		},
		"ant": {
			"kind": "ant", "plays": "drum", "skin": [P.UMBER, P.RUST, P.BRICK, P.EMBER],
			"top": [P.UMBER, P.WOOD, P.PEACH, P.SAND], "pants": [P.BLACK, P.UMBER, P.BROWN, P.WOOD], "boots": boots,
			"neon": P.YELLOW, "rim": P.AMBER, "eye": P.LIME,
		},
		"lizard": {
			"kind": "lizard", "plays": "mic", "skin": [P.UMBER, P.WOOD, P.TAN, P.SAND], "belly": P.CREAM,
			"hair": [P.RUST, P.RED, P.EMBER, P.AMBER], "top": [P.INK, P.DEEP, P.COBALT, P.AZURE],
			"pants": black_pants, "boots": boots, "neon": P.ICE, "rim": P.AMBER, "eye": P.LEMON,
		},
		"robot": {
			"kind": "robot", "plays": "cymbal", "skin": [P.UMBER, P.WOOD, P.SAND, P.GOLD],
			"top": [P.UMBER, P.WOOD, P.SAND, P.GOLD], "pants": [P.INK, P.DUSK, P.SLATE, P.STEEL],
			"boots": boots, "neon": P.RED, "rim": P.CREAM, "eye": P.ACID, "wide": 2.5,
		},
	}


func sheet(spec: Dictionary) -> Image:
	var rows := ceili(FRAMES * 2.0 / GRID)
	var out := Image.create_empty(CW * GRID, CH * rows, false, Image.FORMAT_RGBA8)
	for i in FRAMES * 2:
		var img := _frame(spec, i % FRAMES, 1 if i < FRAMES else -1)
		out.blit_rect(img, Rect2i(0, 0, CW, CH), Vector2i(i % GRID * CW, i / GRID * CH))
	return out


# --- Poses ------------------------------------------------------------------

func _pose(col: int, plays: String) -> Dictionary:
	var p := {
		"fa": Vector2(26.5, FOOT_Y), "fb": Vector2(21.5, FOOT_Y), "bob": 0.0, "blink": false,
		"ha": Vector2(25, 43), "hb": Vector2(21, 43), "hc": Vector2(32, 38), "sway": 0.0, "twitch": 0.0,
		"lean": 0.0, "jaw": 0.0, "frill": 0.0, "sit": false, "holds": "", "at": Vector2.ZERO, "angle": 0.0,
	}
	if col < 4:
		p.bob = [0.0, 1.0, 1.0, 0.0][col]
		p.blink = col == 3
		p.twitch = [0.0, 1.0, 0.0, -1.0][col]
		p.frill = 1.0 if col in [1, 2] else 0.0
		for k in ["ha", "hb", "hc"]:
			p[k].y += p.bob
	elif col < 12:
		_walk(p, col - 4)
	elif col < 17:
		p.fa = Vector2(30, FOOT_Y)
		p.fb = Vector2(17, FOOT_Y)
		_attack(p, col - 12, plays)
	elif col < 19:
		_air(p, col == 17)
	elif col == 19:
		p.fa = Vector2(31, 64)
		p.fb = Vector2(20, FOOT_Y)
		p.ha = Vector2(37, 24)
		p.hb = Vector2(10, 26)
		p.hc = Vector2(35, 30)
		p.lean = -3.0
		p.blink = true
		p.jaw = 3.0
		p.twitch = 2.0
	elif col < 22:
		# Sitting on the ground, seeing stars.
		p.sit = true
		p.bob = 17.0 + (col - 20)
		p.fa = Vector2(43, 64)
		p.fb = Vector2(40, 65)
		p.ha = Vector2(34, 60)
		p.hb = Vector2(14, 62)
		p.hc = Vector2(34, 55)
		p.lean = 1.0 + (col - 20) * 2.0
		p.blink = true
		p.twitch = -2.0 + (col - 20) * 3.0
	elif col < 26:
		_play(p, col - 22, plays)
	elif col < 31:
		_air(p, false)
		_attack(p, col - 26, plays)
	else:
		_walk(p, (col - 31) % 8)
		_attack(p, (col - 31) / 8, plays)
	return p


func _walk(p: Dictionary, i: int) -> void:
	var j := (i + 4) % 8
	p.fa = Vector2(24 + WALK_X[i], FOOT_Y - WALK_LIFT[i])
	p.fb = Vector2(24 + WALK_X[j], FOOT_Y - WALK_LIFT[j])
	p.bob = WALK_BOB[i]
	p.ha = Vector2(24 + WALK_X[j] * 0.8, 42 - absf(WALK_X[j]) * 0.25 + p.bob)
	p.hb = Vector2(24 + WALK_X[i] * 0.8, 42 - absf(WALK_X[i]) * 0.25 + p.bob)
	p.hc = Vector2(32 + WALK_X[i] * 0.25, 38 + p.bob)
	p.sway = [-1.0, -2.0, -2.0, -1.0, -1.0, -2.0, -2.0, -1.0][i]
	p.twitch = [0.0, 1.0, 1.0, 0.0, 0.0, -1.0, -1.0, 0.0][i]


func _air(p: Dictionary, rising: bool) -> void:
	p.fa = Vector2(31, 57) if rising else Vector2(29, 63)
	p.fb = Vector2(17, 63) if rising else Vector2(18, 59)
	p.ha = Vector2(35, 23) if rising else Vector2(36, 28)
	p.hb = Vector2(13, 34) if rising else Vector2(11, 26)
	p.hc = Vector2(35, 32)
	p.sway = 1.0 if rising else -3.0
	p.twitch = 2.0 if rising else -2.0


## Five steps: pull back, swing, let go, follow through, recover. The thing leaves the
## hands at step 2.
func _attack(p: Dictionary, i: int, plays: String) -> void:
	p.jaw = [0.0, 1.0, 3.0, 2.0, 0.0][i]
	p.twitch = [-2.0, -1.0, 2.0, 1.0, 0.0][i]
	match plays:
		"guitar", "drum":
			p.lean = [-3.0, -1.0, 3.0, 4.0, 1.0][i]
			p.ha = [Vector2(13, 9), Vector2(23, 3), Vector2(41, 20), Vector2(38, 37), Vector2(29, 42)][i]
			p.hb = [Vector2(18, 7), Vector2(29, 4), Vector2(39, 24), Vector2(34, 39), Vector2(23, 42)][i]
			p.hc = [Vector2(33, 28), Vector2(35, 26), Vector2(41, 31), Vector2(38, 38), Vector2(33, 38)][i]
			if i < 2:
				p.holds = plays
				p.at = [Vector2(11, 0), Vector2(26, -6)][i]
				p.angle = [-2.6, -0.5][i]
		"cymbal":
			p.lean = [-3.0, -1.0, 3.0, 3.0, 1.0][i]
			p.ha = [Vector2(9, 31), Vector2(16, 34), Vector2(42, 28), Vector2(41, 31), Vector2(30, 41)][i]
			p.hb = [Vector2(33, 34), Vector2(31, 36), Vector2(15, 38), Vector2(16, 40), Vector2(20, 43)][i]
			if i < 2:
				p.holds = plays
				p.at = p.ha + Vector2(-5, 0)
		"mic":
			p.lean = [-3.0, 2.0, 5.0, 5.0, 1.0][i]
			p.jaw = [1.0, 5.0, 6.0, 5.0, 0.0][i]
			p.frill = [-2.0, 3.0, 5.0, 4.0, 1.0][i]
			p.blink = i in [1, 2, 3]
			p.ha = [Vector2(34, 27), Vector2(38, 28), Vector2(42, 28), Vector2(42, 28), Vector2(32, 38)][i]
			p.hb = [Vector2(18, 41), Vector2(12, 34), Vector2(9, 29), Vector2(10, 31), Vector2(18, 41)][i]
			p.holds = plays
			p.at = p.ha + Vector2(1, -4)


## On stage at the end.
func _play(p: Dictionary, i: int, plays: String) -> void:
	p.bob = [0.0, 1.0, 0.0, 1.0][i]
	p.lean = [0.0, 1.0, 2.0, 1.0][i]
	p.twitch = [1.0, -1.0, 2.0, -2.0][i]
	p.fa = Vector2(30, FOOT_Y)
	p.fb = Vector2(18, FOOT_Y)
	p.holds = plays
	match plays:
		"guitar":
			p.at = Vector2(24, 40 + p.bob)
			p.angle = -0.45
			p.ha = Vector2(22, [36, 40, 44, 40][i] + p.bob)
			p.hb = Vector2(37 + i % 2 * 2, 33 + p.bob)
		"drum":
			p.at = Vector2(41, 48)
			p.ha = Vector2(36, [26, 40, 34, 40][i])
			p.hb = Vector2(39, [40, 30, 40, 26][i])
			p.hc = Vector2(38, [40, 34, 40, 30][i])
		"cymbal":
			p.holds = "keytar"
			p.at = Vector2(28, 39 + p.bob)
			p.ha = Vector2(26 + i % 2 * 5, 37 + p.bob)
			p.hb = Vector2(38, 36 + p.bob)
		"mic":
			p.jaw = [4.0, 1.0, 5.0, 2.0][i]
			p.frill = [3.0, 1.0, 4.0, 2.0][i]
			p.blink = i == 2
			p.ha = Vector2(38, 27 + p.bob)
			p.at = p.ha + Vector2(1, -4)
			p.hb = [Vector2(12, 34), Vector2(10, 28), Vector2(9, 22), Vector2(10, 28)][i]


# --- Body -------------------------------------------------------------------

func _frame(s: Dictionary, col: int, facing: int) -> Image:
	var p := _pose(col, s.plays)
	_col = col
	begin(CW, CH, ORIGIN, facing, s.rim)
	_rim_to = 38
	# Straighter legs when standing, a little longer reach when striding.
	_leg_len = 11.7 if absf(p.fa.x - p.fb.x) > 6.0 else 10.6
	var kind: String = s.kind
	var insect := kind == "ant"
	var b: float = p.bob
	var wide: float = s.get("wide", 0.0)
	# Long coats bunch up on the ground.
	var tail: float = 0.0 if p.sit else s.get("tail", 0.0)
	var thin := 0.7 if insect else (0.5 if kind == "robot" else 0.0)
	var hip := HIP_Y + b
	var sh := 27.0 + b
	var tilt: float = p.lean * 0.4
	var back_pants := _darker(s.pants)
	var back_top := _darker(s.top)

	if kind == "lizard":
		_tail(s, p, hip)
	if insect:
		_abdomen(s, p, hip)

	# Far arm and far leg, one shade down so the near limbs read in front.
	_limb(back_top, _darker(s.skin), Vector2(22 + tilt, sh), p.hb, 2.8 + wide * 0.4 - thin)
	_leg(back_pants, _darker(s.boots), Vector2(22.5, hip), p.fb, 3.2 + wide * 0.3 - thin)
	_leg(s.pants, s.boots, Vector2(25, hip), p.fa, 3.5 + wide * 0.3 - thin)

	# Torso, with a coat tail for the long coat.
	var torso := _part(s.top, true)
	var waist := 1.5 if insect else 0.0
	if tail > 0.0:
		_trap(torso, 40 + b, 43 + tail + b, 16.5, 31.5, 15.5 + p.sway, 32 + p.sway * 0.5)
	_trap(torso, 23 + b, 29 + b, 18.5 - wide + tilt, 28.5 + wide + tilt, 16.5 - wide + tilt, 31 + wide + tilt)
	_trap(torso, 29 + b, 44 + b, 16.5 - wide + tilt, 31 + wide + tilt, 17 - wide * 0.5 + waist, 31 + wide * 0.5 - waist)
	if tail > 0.0:
		_trap(_solid(s.top[1]), 31 + b, 43 + tail + b, 29, 30, 29 + p.sway * 0.5, 30 + p.sway * 0.5)
	else:
		_trap(_part(back_pants, false), 42 + b, 44 + b, 17 + waist, 31 - waist, 17 + waist, 31 - waist)
	# Folds and a small light keep the clothes from looking flat.
	_box(_solid(s.top[1]), 20, 34 + b, 5, 1)
	_trap(_solid(s.top[1]), 37 + b, 41 + b, 18.5, 19.5, 19.5, 20.5)
	if kind == "robot":
		_box(_solid(s.top[0]), 23, 30 + b, 7, 8)
		_box(_solid(s.neon), 24, 32 + b, 2 + _col % 3, 1)
		_box(_solid(s.top[3]), 24, 35 + b, 5, 1)
	else:
		_box(_solid(s.neon), 26 + tilt, 31 + b, 3, 2)

	if insect:
		# The second pair of arms.
		_limb(back_top, s.skin, Vector2(24 + tilt, 34 + b), p.hc, 1.9)
	_shift = p.lean
	match kind:
		"human":
			_human_head(s, b, p.blink)
		"ant":
			_ant_head(s, b, p)
		"lizard":
			_lizard_head(s, b, p)
		"robot":
			_robot_head(s, b, p)
	_shift = 0.0
	match p.holds:
		"guitar":
			_guitar(p.at, p.angle)
		"drum":
			_drum(p.at)
		"cymbal":
			_cymbal(p.at, 11, 3.4)
		"mic":
			_mic(p.at)
		"keytar":
			_keytar(p.at)
	_limb(s.top, s.get("hand", s.skin), Vector2(23.5 + tilt, sh + 1), p.ha, 3.2 + wide * 0.4 - thin)
	if kind == "robot":
		_ellipse(_part(s.skin, false), 23 + tilt, sh, 3.6, 3.4)
	return _shade()


func _leg(ramp: Array, boots: Array, hip: Vector2, foot: Vector2, r: float) -> void:
	var part := _part(ramp, false)
	var ankle := foot + Vector2(0, -2)
	var knee := _joint(hip, ankle, _leg_len + 0.3, _leg_len, 1.0)
	_capsule(part, hip, knee, r + 0.4, r)
	_capsule(part, knee, ankle, r, r - 0.5)
	_box(_solid(ramp[1]), knee.x - 2, knee.y, 3, 1)
	var boot := _part(boots, false)
	_trap(boot, foot.y - 5, foot.y - 1, foot.x - 3.5, foot.x + 3.5, foot.x - 3.5, foot.x + 4.5)
	_trap(boot, foot.y - 1, foot.y + 2, foot.x - 3.5, foot.x + 5.5, foot.x - 3.5, foot.x + 6.5)


func _limb(ramp: Array, skin: Array, a: Vector2, hand: Vector2, r: float) -> void:
	var part := _part(ramp, false)
	var elbow := _joint(a, hand, 8.8, 8.8, -1.0)
	_capsule(part, a, elbow, r, r - 0.3)
	_capsule(part, elbow, hand, r - 0.3, r - 0.6)
	var d := (hand - elbow).normalized()
	_ellipse(_part(skin, false), hand.x + d.x * 1.6, hand.y + d.y * 1.6, 2.4, 2.4)


func _tail(s: Dictionary, p: Dictionary, hip: float) -> void:
	var part := _part(s.skin, true)
	var lift: float = p.twitch * 1.5
	var points := [Vector2(19, hip - 1), Vector2(11, hip + 7), Vector2(3, hip + 13 + lift), Vector2(-5, hip + 14 + lift), Vector2(-10, hip + 9 + lift * 2.0)]
	if p.sit:
		points = [Vector2(19, hip - 1), Vector2(12, 62), Vector2(4, 64), Vector2(-4, 63), Vector2(-10, 59)]
	var sizes := [4.6, 3.8, 2.9, 2.0, 1.1]
	for i in points.size() - 1:
		_capsule(part, points[i], points[i + 1], sizes[i], sizes[i + 1])
	var stripe := _solid(s.hair[1])
	for i in range(1, points.size() - 1):
		_capsule(stripe, points[i] + Vector2(0, -sizes[i] + 1), points[i], 0.8, 0.8)


func _abdomen(s: Dictionary, p: Dictionary, hip: float) -> void:
	var y: float = minf(hip + 3 + p.twitch * 0.5, 59.0)
	_capsule(_part(s.skin, false), Vector2(18, hip), Vector2(14, y - 2), 2, 2)
	var part := _part(s.skin, true)
	_ellipse(part, 8, y, 9, 7.5)
	_ellipse(part, 3, y + 2, 5.5, 5)
	var ring := _solid(s.skin[0])
	for x in [12.0, 7.0, 2.0]:
		_capsule(ring, Vector2(x + 1, y - 6.0 + absf(x - 7) * 0.3), Vector2(x - 1, y + 5.5), 0.55, 0.55)


# --- Heads ------------------------------------------------------------------

func _human_head(s: Dictionary, b: float, blink: bool) -> void:
	var hood := _part(s.top, true)
	_ellipse(hood, 23.5, 15 + b, 9.5, 9.8)
	_trap(hood, 20 + b, 26 + b, 15, 31, 17, 31)
	_ellipse(_solid(P.INK), 28.5, 16.5 + b, 5.5, 6.8)
	_trap(_part(s.skin, false), 18 + b, 22 + b, 25, 33, 27, 32)
	_trap(_part(s.hair, false), 10 + b, 13 + b, 25, 32, 24, 34)
	_trap(_part(s.hair, false), 12 + b, 19 + b, 23.5, 25.5, 24, 25)
	_box(_solid(P.INK), 25, 13 + b, 10, 5)
	_box(_solid(P.PLUM if blink else s.neon), 26, 14 + b, 9, 3)
	if not blink:
		_box(_solid(P.WHITE), 32, 14 + b, 2, 1)
	# A port glows behind the ear, with a cable down to the deck on the hip.
	_ellipse(_solid(P.INK), 19.5, 17 + b, 2.2, 2.2)
	_box(_solid(P.LEMON), 18.5, 16 + b, 2, 2)
	_capsule(_solid(s.top[0]), Vector2(17, 20 + b), Vector2(16, 27 + b), 0.6, 0.6)


func _antennae(s: Dictionary, root: Vector2, twitch: float) -> void:
	var far := _solid(s.skin[1])
	_capsule(far, root + Vector2(3, 0), root + Vector2(6, -8 + twitch * 0.5), 0.7, 0.7)
	_capsule(far, root + Vector2(6, -8 + twitch * 0.5), root + Vector2(15, -9 - twitch), 0.7, 0.9)
	var near := _solid(s.skin[2])
	_capsule(near, root, root + Vector2(0, -9), 0.8, 0.8)
	_capsule(near, root + Vector2(0, -9), root + Vector2(9, -12 + twitch), 0.8, 1.0)


func _ant_head(s: Dictionary, b: float, p: Dictionary) -> void:
	_trap(_part(s.skin, false), 18 + b, 25 + b, 22, 26, 21, 27)
	_antennae(s, Vector2(25, 7 + b), p.twitch)
	var head := _part(s.skin, true)
	_ellipse(head, 23.5, 12.5 + b, 9, 7.2)
	_ellipse(head, 29.5, 16 + b, 6, 5.2)
	var bite: float = p.jaw * 0.6 + (1.0 if _col in [1, 2, 5, 9] else 0.0)
	var jaw := _part([s.skin[0], s.skin[0], s.skin[1], s.skin[3]], false)
	_capsule(jaw, Vector2(33, 18 + b), Vector2(37, 20 + b + bite), 1.3, 1.0)
	_capsule(jaw, Vector2(37, 20 + b + bite), Vector2(34.5, 23 + b + bite), 1.0, 0.6)
	# One huge compound eye with a grid of glints.
	_ellipse(_solid(s.skin[0]), 26.5, 12 + b, 4.4, 5)
	_ellipse(_solid(P.INK if p.blink else s.eye), 26.5, 12 + b, 3.2, 3.9)
	if not p.blink:
		var facet := _solid(P.INK)
		for q in [Vector2(26, 12), Vector2(28, 13), Vector2(26, 14), Vector2(28, 11)]:
			_box(facet, q.x, q.y + b, 1, 1)
		_box(_solid(P.WHITE), 25, 9 + b, 2, 2)
	_trap(_solid(s.skin[1]), 8 + b, 15 + b, 19, 20, 18, 19)


func _lizard_head(s: Dictionary, b: float, p: Dictionary) -> void:
	var hair := _part(s.hair, true)
	var open: float = p.frill
	_ellipse(hair, 18, 16 + b, 11 + open, 14 + open)
	var rib := _solid(s.hair[1])
	for q in [Vector2(-9, -7), Vector2(-12, 1), Vector2(-9, 10), Vector2(-1, -12)]:
		_capsule(rib, Vector2(20, 15 + b), Vector2(18, 16 + b) + q * (1.0 + open * 0.07), 0.6, 0.6)
	var skin := _part(s.skin, true)
	_trap(skin, 17 + b, 27 + b, 18, 28, 16, 29)
	# Lower jaw first, then the skull and snout over it.
	if p.jaw > 0.0:
		_poly(_solid(P.RUST), PackedVector2Array([Vector2(25, 16 + b), Vector2(37, 17 + b), Vector2(35, 20 + p.jaw + b), Vector2(25, 21 + b)]))
	var chin := _part([s.skin[0], s.skin[1], s.belly, s.belly], false)
	_capsule(chin, Vector2(25, 19 + b + p.jaw * 0.3), Vector2(35, 19 + b + p.jaw), 1.9, 1.4)
	_ellipse(skin, 23.5, 12.5 + b, 8.6, 7.6)
	_trap(skin, 10 + b, 18 + b, 26, 34, 26, 38)
	_box(_solid(s.skin[0]), 27, 17 + b, 11, 1)
	_box(_solid(s.skin[0]), 35, 12 + b, 1, 1)
	var dot := _solid(s.skin[1])
	for q in [Vector2(18, 10), Vector2(20, 14), Vector2(17, 15), Vector2(21, 18), Vector2(19, 21), Vector2(23, 22), Vector2(30, 14), Vector2(22, 7)]:
		_box(dot, q.x, q.y + b, 2, 1)
	var eye := Vector2(26.5, 11 + b)
	_ellipse(_solid(s.skin[0]), eye.x, eye.y, 3.7, 3.7)
	if p.blink:
		return
	_ellipse(_solid(s.eye), eye.x, eye.y, 2.8, 2.8)
	_box(_solid(P.INK), eye.x, eye.y - 2.2, 1.2, 4.4)
	_box(_solid(P.WHITE), eye.x - 2, eye.y - 2.2, 1, 1.2)


## An old monitor for a head, with a face that changes.
func _robot_head(s: Dictionary, b: float, p: Dictionary) -> void:
	var metal := _part(s.skin, true)
	var seam := _solid(s.skin[1])
	_box(_solid(P.SHADE), 22, 19 + b, 5, 6)
	_box(_solid(P.STEEL), 22, 21 + b, 5, 1)
	_trap(metal, 2 + b, 21 + b, 13, 35, 14, 35)
	_box(_solid(P.INK), 21, 5 + b, 14, 13)
	_box(_solid(P.MOSS), 22, 6 + b, 12, 11)
	var face := _solid(s.eye)
	for x in [25, 31]:
		_box(face, x, (11 if p.blink else 8) + b, 2, 1 if p.blink else 4)
	if p.jaw > 0.0:
		_box(face, 26, 13 + b, 6, 3)
		_box(_solid(P.INK), 27, 14 + b, 4, 1)
	else:
		_box(face, 25, 14 + b, 8, 1)
		_box(face, 24, 13 + b, 1, 1)
	for k in 3:
		_box(seam, 15, 7 + k * 3 + b, 4, 1)
	_capsule(_solid(P.STEEL), Vector2(18, 3 + b), Vector2(14 + p.twitch, -5 + b), 0.6, 0.6)
	_ellipse(_solid(s.neon), 14 + p.twitch, -5.5 + b, 1.4, 1.4)


# --- Instruments ------------------------------------------------------------

func _guitar(at: Vector2, angle: float) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	var neck := _part([P.UMBER, P.BROWN, P.TAN, P.SAND], false)
	_capsule(neck, at, at + d * 19.0, 1.5, 1.5)
	_capsule(_part([P.RUST, P.BRICK, P.RED, P.ORANGE], false), at + d * 19.0, at + d * 23.0, 2.4, 2.0)
	var body := _part([P.RUST, P.BRICK, P.RED, P.ORANGE], true)
	_capsule(body, at - d * 7.0, at - d * 6.0, 7.4, 7.0)
	_capsule(body, at + d * 1.0 + n * 1.0, at + d * 1.0 - n * 1.0, 5.2, 5.2)
	_capsule(body, at + n * 4.0, at + d * 6.0 + n * 5.0, 2.0, 1.3)
	_capsule(body, at - n * 4.0, at + d * 6.0 - n * 5.0, 2.0, 1.3)
	_capsule(_solid(P.CREAM), at - d * 5.0 - n * 2.5, at + d * 1.5 - n * 2.0, 1.8, 1.4)
	_capsule(_solid(P.INK), at - d * 9.0 - n * 2.0, at - d * 9.0 + n * 2.0, 0.8, 0.8)
	_capsule(_solid(P.INK), at - d * 3.0 - n * 1.5, at - d * 3.0 + n * 1.5, 0.8, 0.8)
	_capsule(_solid(P.PEARL), at - d * 8.0, at + d * 18.0, 0.5, 0.5)


func _drum(at: Vector2) -> void:
	var metal := _part([P.DUSK, P.STEEL, P.ASH, P.WHITE], false)
	var shell := _part([P.WINE, P.PLUM, P.ORCHID, P.PINK], true)
	_ellipse(metal, at.x, at.y + 6, 12, 4)
	_box(shell, at.x - 11, at.y - 5, 22, 11)
	_ellipse(shell, at.x, at.y + 5, 11, 3.4)
	for x in [-8, -1, 6]:
		_box(_solid(P.MIST), at.x + x, at.y - 2, 2, 7)
	_ellipse(metal, at.x, at.y - 5, 12, 4)
	_ellipse(_solid(P.PEARL), at.x, at.y - 5.5, 9.5, 2.6)


func _cymbal(at: Vector2, rx: float, ry: float) -> void:
	_ellipse(_part([P.WOOD, P.ORANGE, P.AMBER, P.CREAM], false), at.x, at.y, rx, ry)
	if ry > 5.0:
		_ellipse(_solid(P.ORANGE), at.x, at.y, rx * 0.62, ry * 0.62)
		_ellipse(_solid(P.GOLD), at.x, at.y, rx * 0.5, ry * 0.5)
	_ellipse(_part([P.WOOD, P.ORANGE, P.GOLD, P.WHITE], false), at.x, at.y - minf(ry, 3.0) * 0.4, rx * 0.28, maxf(1.4, ry * 0.3))


func _mic(at: Vector2) -> void:
	_capsule(_part([P.INK, P.DUSK, P.STEEL, P.PEARL], false), at + Vector2(-2, 6), at, 1.3, 1.3)
	_ellipse(_part([P.DUSK, P.STEEL, P.MIST, P.WHITE], false), at.x + 0.5, at.y - 1, 2.6, 2.6)


func _keytar(at: Vector2) -> void:
	var body := _part([P.WINE, P.PLUM, P.ORCHID, P.PINK], false)
	_poly(body, PackedVector2Array([at + Vector2(-14, 0), at + Vector2(6, -6), at + Vector2(20, -9), at + Vector2(20, -6), at + Vector2(9, 1), at + Vector2(-12, 8)]))
	for k in 5:
		_box(_solid(P.WHITE if k % 2 == 0 else P.INK), at.x - 8 + k * 3, at.y + 1 - k, 2, 4)


# --- Things that fly --------------------------------------------------------

## A guitar turning over in the air, 8 frames of 52x52, each drawn on its own.
func guitar_sheet() -> Image:
	return _turning(8, 52, func(a: float): _guitar(Vector2.from_angle(a) * -4.0, a))


## A drum rolling on its rim, 8 frames of 30x30.
func drum_sheet() -> Image:
	return _turning(8, 30, func(a: float):
		_ellipse(_part([P.WINE, P.PLUM, P.ORCHID, P.PINK], true), 0, 0, 13, 13)
		_ellipse(_solid(P.STEEL), 0, 0, 10, 10)
		_ellipse(_solid(P.PEARL), 0, 0, 9, 9)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		# A painted lightning bolt shows which way it rolls.
		_capsule(_solid(P.RED), d * 7.0 + n * 2.0, -d * 1.0 + n * 2.0, 1.2, 1.2)
		_capsule(_solid(P.RED), -d * 1.0 + n * 2.0, d * 1.0 - n * 2.0, 1.2, 1.2)
		_capsule(_solid(P.RED), d * 1.0 - n * 2.0, -d * 7.0 - n * 2.0, 1.2, 1.2)
		for k in 4:
			var lug := Vector2.from_angle(a + k * TAU / 4.0) * 11.5
			_ellipse(_solid(P.WHITE), lug.x, lug.y, 1.2, 1.2))


## A cymbal spinning like a flying saucer, 6 frames of 38x30.
func cymbal_sheet() -> Image:
	var out := Image.create_empty(38 * 6, 30, false, Image.FORMAT_RGBA8)
	for i in 6:
		begin(38, 30, Vector2i(19, 15), 1, P.WHITE)
		_cymbal(Vector2.ZERO, 16, [2.6, 5.5, 9.5, 12.5, 9.5, 5.5][i])
		out.blit_rect(_shade(), Rect2i(0, 0, 38, 30), Vector2i(i * 38, 0))
	return out


func _turning(count: int, cell: int, paint: Callable) -> Image:
	var out := Image.create_empty(cell * count, cell, false, Image.FORMAT_RGBA8)
	for i in count:
		begin(cell, cell, Vector2i(cell / 2, cell / 2), 1, P.WHITE)
		paint.call(i * TAU / count)
		out.blit_rect(_shade(), Rect2i(0, 0, cell, cell), Vector2i(i * cell, 0))
	return out

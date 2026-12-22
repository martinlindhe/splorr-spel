extends "res://tools/figure.gd"
## Draws the five band members and the things they throw. A sheet is a grid of 16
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


# --- Who plays in the band --------------------------------------------------

## Five stage costumes. Ramps run: outline, shadow, base, lit edge. "rim" is the city
## light that catches the back of the head and shoulders.
static func roster() -> Dictionary:
	var pale := [P.BROWN, P.TAN, P.SAND, P.GOLD]
	var black_pants := [P.BLACK, P.INK, P.DUSK, P.SLATE]
	var boots := [P.BLACK, P.INK, P.DUSK, P.STEEL]
	return {
		# Black hat, white face with a painted moustache, silver shawl and tulle.
		"guitarist": {
			"plays": "guitar", "skin": pale, "top": [P.BLACK, P.SHADE, P.DUSK, P.SLATE],
			"cuff": [P.SLATE, P.STEEL, P.MIST, P.WHITE], "pants": black_pants, "boots": boots, "tail": 9.0, "rim": P.MIST,
		},
		# Silver flying cap, moustache and grey overalls.
		"drummer": {
			"plays": "drum", "skin": pale,
			"top": [P.DUSK, P.SLATE, P.ASH, P.MIST], "pants": [P.DUSK, P.SLATE, P.STEEL, P.ASH], "boots": boots, "rim": P.PEARL,
		},
		# An orange hoodie under a shaggy suit of straw and moss.
		"soundartist": {
			"plays": "box", "skin": pale, "top": HOODIE,
			"pants": black_pants, "boots": boots, "rim": P.SAND,
		},
		# White cap, glasses, a huge ruff and a glove with lights.
		"keyboardist": {
			"plays": "keyboard", "skin": pale, "hand": [P.INK, P.DUSK, P.SLATE, P.STEEL],
			"top": [P.SLATE, P.ASH, P.MIST, P.PEARL], "pants": [P.INK, P.DUSK, P.SLATE, P.STEEL], "boots": boots,
			"tail": 4.0, "wide": 1.5, "rim": P.WHITE,
		},
		# Black fur cap, dark glasses, grey beard, silver lightning and bright gloves.
		"bassist": {
			"plays": "bass", "skin": pale, "hand": [P.FERN, P.LEAF, P.LIME, P.CREAM],
			"top": [P.BLACK, P.SHADE, P.DUSK, P.STEEL], "pants": black_pants, "boots": boots,
			"tail": 6.0, "wide": 2.5, "rim": P.ICE,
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
		"ha": Vector2(25, 43), "hb": Vector2(21, 43), "sway": 0.0, "twitch": 0.0,
		"lean": 0.0, "jaw": 0.0, "frill": 0.0, "sit": false, "holds": "", "at": Vector2.ZERO, "angle": 0.0,
	}
	if col < 4:
		p.bob = [0.0, 1.0, 1.0, 0.0][col]
		p.blink = col == 3
		p.twitch = [0.0, 1.0, 0.0, -1.0][col]
		p.frill = 1.0 if col in [1, 2] else 0.0
		for k in ["ha", "hb"]:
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
	p.sway = [-1.0, -2.0, -2.0, -1.0, -1.0, -2.0, -2.0, -1.0][i]
	p.twitch = [0.0, 1.0, 1.0, 0.0, 0.0, -1.0, -1.0, 0.0][i]


func _air(p: Dictionary, rising: bool) -> void:
	p.fa = Vector2(31, 57) if rising else Vector2(29, 63)
	p.fb = Vector2(17, 63) if rising else Vector2(18, 59)
	p.ha = Vector2(35, 23) if rising else Vector2(36, 28)
	p.hb = Vector2(13, 34) if rising else Vector2(11, 26)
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
			if i < 2:
				p.holds = plays
				p.at = [Vector2(11, 0), Vector2(26, -6)][i]
				p.angle = [-2.6, -0.5][i]
		"bass":
			# Strikes the strings hard; the sound itself flies.
			p.lean = [-3.0, -2.0, 3.0, 3.0, 1.0][i]
			p.ha = [Vector2(17, 27), Vector2(20, 34), Vector2(25, 45), Vector2(25, 46), Vector2(24, 42)][i]
			p.hb = Vector2(40, 32)
			p.holds = plays
			p.at = Vector2(24, 40)
			p.angle = [-0.6, -0.55, -0.3, -0.3, -0.45][i]
		"keyboard":
			p.lean = [-3.0, -1.0, 3.0, 3.0, 1.0][i]
			p.ha = [Vector2(9, 31), Vector2(16, 34), Vector2(42, 28), Vector2(41, 31), Vector2(30, 41)][i]
			p.hb = [Vector2(33, 34), Vector2(31, 36), Vector2(15, 38), Vector2(16, 40), Vector2(20, 43)][i]
			if i < 2:
				p.holds = plays
				p.at = p.ha + Vector2(-2, -3)
				p.angle = -0.25
		"box":
			# Turns a knob, holds the box out, and leans back from the blast.
			p.jaw = 0.0
			p.lean = [2.0, 1.0, -2.0, -3.0, 0.0][i]
			p.frill = [-2.0, 1.0, 5.0, 4.0, 1.0][i]
			p.blink = i in [2, 3]
			p.at = [Vector2(33, 37), Vector2(36, 35), Vector2(42, 32), Vector2(41, 32), Vector2(35, 37)][i]
			p.ha = p.at + [Vector2(1, -5), Vector2(-1, -5), Vector2(-6, 2), Vector2(-6, 2), Vector2(-5, 2)][i]
			p.hb = p.at + Vector2(-4, 4)
			p.holds = plays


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
			# Sings at the same time.
			p.jaw = [5.0, 2.0, 6.0, 3.0][i]
			p.blink = i == 2
			p.at = Vector2(24, 40 + p.bob)
			p.angle = -0.45
			p.ha = Vector2(22, [36, 40, 44, 40][i] + p.bob)
			p.hb = Vector2(37 + i % 2 * 2, 33 + p.bob)
		"bass":
			p.at = Vector2(24, 41 + p.bob)
			p.angle = -0.35
			p.ha = Vector2(23, [44, 41, 38, 41][i] + p.bob)
			p.hb = Vector2(41 - i % 2 * 3, 35 + p.bob)
		"drum":
			p.at = Vector2(41, 48)
			p.ha = Vector2(36, [26, 40, 34, 40][i])
			p.hb = Vector2(39, [40, 30, 40, 26][i])
		"keyboard":
			p.holds = "stand"
			p.at = Vector2(43, 41)
			p.ha = Vector2(36 + i % 2 * 4, 37)
			p.hb = Vector2(41, [37, 34, 37, 35][i])
		"box":
			p.frill = [3.0, 1.0, 4.0, 2.0][i]
			p.at = Vector2(37, 37 + p.bob)
			p.ha = p.at + [Vector2(-3, -5), Vector2(0, -6), Vector2(3, -5), Vector2(0, -8)][i]
			p.hb = p.at + Vector2(-4, 4)


# --- Body -------------------------------------------------------------------

func _frame(s: Dictionary, col: int, facing: int) -> Image:
	var p := _pose(col, s.plays)
	begin(CW, CH, ORIGIN, facing, s.rim)
	_rim_to = 38
	# Straighter legs when standing, a little longer reach when striding.
	_leg_len = 11.7 if absf(p.fa.x - p.fb.x) > 6.0 else 10.6
	var plays: String = s.plays
	var b: float = p.bob
	var wide: float = s.get("wide", 0.0)
	# Long clothes bunch up on the ground.
	var tail: float = 0.0 if p.sit else s.get("tail", 0.0)
	var hip := HIP_Y + b
	var sh := 27.0 + b
	var tilt: float = p.lean * 0.4
	var back_pants := _darker(s.pants)

	match plays:
		"guitar":
			_tulle(p, b, tilt)
		"box":
			_straw_back(p, b, tilt)

	# Far arm and far leg, one shade down so the near limbs read in front.
	_limb(_darker(s.top), _darker(s.get("hand", s.skin)), Vector2(22 + tilt, sh), p.hb, 2.8 + wide * 0.4)
	_leg(back_pants, _darker(s.boots), Vector2(22.5, hip), p.fb, 3.2 + wide * 0.3)
	_leg(s.pants, s.boots, Vector2(25, hip), p.fa, 3.5 + wide * 0.3)

	# Torso, with a skirt for the long robe and shirt.
	var torso := _part(s.top, true)
	if tail > 0.0:
		_trap(torso, 40 + b, 43 + tail + b, 16.5 - wide * 0.5, 31.5 + wide * 0.5, 15.5 + p.sway, 32 + p.sway * 0.5)
	_trap(torso, 23 + b, 29 + b, 18.5 - wide + tilt, 28.5 + wide + tilt, 16.5 - wide + tilt, 31 + wide + tilt)
	_trap(torso, 29 + b, 44 + b, 16.5 - wide + tilt, 31 + wide + tilt, 17 - wide * 0.5, 31 + wide * 0.5)
	if tail > 0.0:
		_trap(_solid(s.top[1]), 38 + b, 43 + tail + b, 25, 26, 25 + p.sway * 0.7, 26 + p.sway * 0.7)
	else:
		_trap(_part(back_pants, false), 42 + b, 44 + b, 17, 31, 17, 31)

	match plays:
		"guitar":
			_shawl(b, tilt)
		"drum":
			_overalls(s, b, tilt)
		"box":
			_straw_front(p, b, tilt)
		"keyboard":
			_ruffles(b, tilt)
		"bass":
			_lightning(b, tilt)
	_shift = p.lean
	match plays:
		"guitar":
			_hat_head(b, p)
		"drum":
			_cap_head(s, b, p)
		"box":
			_straw_head(s, b, p)
		"keyboard":
			_ruff_head(s, b, p)
		"bass":
			_fur_head(s, b, p)
	_shift = 0.0
	match p.holds:
		"guitar":
			if col >= 22 and col < 26:
				_mic_stand()
			_guitar(p.at, p.angle)
		"bass":
			_bass(p.at, p.angle)
		"drum":
			_drum(p.at)
		"keyboard":
			_keyboard(p.at, p.angle)
		"stand":
			_stand(p.at)
		"box":
			_noise_box(p.at)
		"":
			if plays == "guitar" and (col < 12 or col in [17, 18]):
				_horn(p.ha, col)
			elif plays == "box" and col < 19:
				_noise_box(p.ha + Vector2(3, 1))
	if plays == "drum" and col >= 22 and col < 26:
		for hand in [p.hb, p.ha]:
			_capsule(_solid(P.SAND), hand, hand + Vector2(9, -1 if hand.y > 35 else -6), 0.8, 0.7)
	_limb(s.top, s.get("hand", s.skin), Vector2(23.5 + tilt, sh + 1), p.ha, 3.2 + wide * 0.4, s.get("cuff", []))
	match plays:
		"guitar":
			# The shawl lies over the top of the arm.
			_poly(_part(SILVER, false), PackedVector2Array([Vector2(19 + tilt, 24 + b), Vector2(26 + tilt, 24 + b), Vector2(28 + tilt, 30 + b), Vector2(23 + tilt, 33 + b), Vector2(18 + tilt, 30 + b)]))
		"box":
			_tuft(Vector2(23 + tilt, 25 + b), 4, 6.0, 9.0, 1)
		"keyboard":
			# Two small lamps on the glove.
			_box(_solid(P.ICE), p.ha.x + 1, p.ha.y - 1, 1, 1)
			_box(_solid(P.WHITE), p.ha.x + 2, p.ha.y + 1, 1, 1)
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


func _limb(ramp: Array, skin: Array, a: Vector2, hand: Vector2, r: float, cuff := []) -> void:
	var part := _part(ramp, false)
	var elbow := _joint(a, hand, 8.8, 8.8, -1.0)
	_capsule(part, a, elbow, r, r - 0.3)
	_capsule(part, elbow, hand, r - 0.3, r - 0.6)
	var d := (hand - elbow).normalized()
	if cuff:
		_capsule(_part(cuff, false), hand - d * 4.0, hand - d * 0.5, r - 0.2, r - 0.2)
	_ellipse(_part(skin, false), hand.x + d.x * 1.6, hand.y + d.y * 1.6, 2.4, 2.4)


# --- Costumes ---------------------------------------------------------------

const HOODIE := [P.RUST, P.EMBER, P.ORANGE, P.ORANGE]
const SILVER := [P.SLATE, P.STEEL, P.MIST, P.WHITE]
const WHITE_CLOTH := [P.STEEL, P.ASH, P.PEARL, P.WHITE]
const STRAW := [P.SOIL, P.MOSS, P.FERN, P.TAN]


## Two layers of tulle blowing out behind the guitarist.
func _tulle(p: Dictionary, b: float, tilt: float) -> void:
	var blow: float = p.sway * 2.2 + p.twitch * 0.6
	for q in [[[P.MOSS, P.LEAF, P.LIME, P.LEMON], -3.0, 60.0], [[P.WOOD, P.PEACH, P.AMBER, P.GOLD], 1.5, 56.0]]:
		var x: float = q[1]
		var low := minf(q[2] + b, 66.0)
		var cloth := _part(q[0], true)
		_poly(cloth, PackedVector2Array([
			Vector2(25 + tilt, 23 + b), Vector2(14 + x + tilt, 25 + b), Vector2(9 + x + blow * 0.5, 34 + b), Vector2(8 + x + blow, low - 8),
			Vector2(6 + x + blow, low), Vector2(12 + x + blow, low - 2), Vector2(18 + x + blow * 0.6, low - 1), Vector2(23, 42 + b)]))
		_capsule(_solid(q[0][1]), Vector2(14 + x + tilt, 30 + b), Vector2(12 + x + blow * 0.8, low - 4), 0.5, 0.5)


## The pleated silver shawl, tied with a bow of tulle.
func _shawl(b: float, tilt: float) -> void:
	_poly(_part(SILVER, true), PackedVector2Array([
		Vector2(18 + tilt, 22 + b), Vector2(30 + tilt, 22 + b), Vector2(34 + tilt, 30 + b), Vector2(31 + tilt, 37 + b), Vector2(27 + tilt, 40 + b), Vector2(19 + tilt, 34 + b), Vector2(15 + tilt, 30 + b)]))
	for k in 3:
		_capsule(_solid(P.STEEL), Vector2(24 + k * 2.5 + tilt, 25 + b), Vector2(23.5 + k * 3.2 + tilt, 36 - k + b), 0.5, 0.5)
	_ellipse(_part([P.MOSS, P.LEAF, P.LIME, P.LEMON], false), 28 + tilt, 25 + b, 3.4, 2.2)
	_ellipse(_part([P.WOOD, P.PEACH, P.AMBER, P.GOLD], false), 32 + tilt, 26 + b, 3.2, 2.2)


func _overalls(s: Dictionary, b: float, tilt: float) -> void:
	# Zip, collar and a breast pocket.
	_capsule(_solid(P.SLATE), Vector2(29 + tilt, 26 + b), Vector2(28, 42 + b), 0.5, 0.5)
	_poly(_part(s.top, false), PackedVector2Array([Vector2(22 + tilt, 22 + b), Vector2(31 + tilt, 23 + b), Vector2(29 + tilt, 28 + b), Vector2(21 + tilt, 26 + b)]))
	_box(_solid(P.SLATE), 21 + tilt, 32 + b, 5, 1)


func _ruffles(b: float, tilt: float) -> void:
	for k in 4:
		_ellipse(_part(WHITE_CLOTH, false), 28.5 + (k % 2) * 1.6 + tilt, 28 + k * 3 + b, 3.6 - k * 0.4, 2.2)


## Two silver flashes sewn on the shirt.
func _lightning(b: float, tilt: float) -> void:
	for x in [21.0, 30.5]:
		var last := Vector2(x + 1.5 + tilt, 25 + b)
		for q in [Vector2(-2, 33), Vector2(1.5, 34), Vector2(-1, 45)]:
			var next := Vector2(x + q.x + tilt * 0.5, q.y + b)
			_capsule(_solid(P.PEARL), last, next, 0.9, 0.9)
			last = next


## Straws hanging from a point, fanned out over "wide".
func _tuft(from: Vector2, count: int, wide: float, long: float, seed_: int) -> void:
	var tones := [P.TAN, P.FERN, P.WOOD, P.LEAF, P.MOSS]
	for k in count:
		var t := (k + 0.5) / count * 2.0 - 1.0
		var end := from + Vector2(t * wide, long + posmod(k * 5 + seed_ * 3, 4))
		_capsule(_solid(tones[posmod(k * 3 + seed_, 5)]), from + Vector2(t * wide * 0.4, 0), Vector2(end.x, minf(end.y, 66.0)), 1.1, 0.6)


func _straw_back(p: Dictionary, b: float, tilt: float) -> void:
	var cloth := _part(STRAW, true)
	var low := minf(55.0 + b, 65.0)
	_trap(cloth, 23 + b, low - 4, 15 + tilt, 30 + tilt, 9 + p.sway, 30)
	for k in 6:
		_tuft(Vector2(10 + k * 3.6 + p.sway * 0.7, low - 9), 3, 3.0, 9.0, k)


func _straw_front(p: Dictionary, b: float, tilt: float) -> void:
	_trap(_part(STRAW, true), 23 + b, 46 + b, 15 + tilt, 31 + tilt, 14, 33)
	for row in 3:
		for k in 5:
			_tuft(Vector2(15.5 + k * 3.7 + (row % 2) * 1.5 + tilt * (1.0 - row * 0.4), 24 + row * 8 + b), 2, 2.0, 6.0, k + row * 2)
	for k in 5:
		_tuft(Vector2(15.5 + k * 3.8 + p.sway * 0.4, 43 + b), 3, 2.4, 7.0, k + 3)
	# The front of the hoodie shows where the straw parts.
	_poly(_part(HOODIE, true), PackedVector2Array([Vector2(22 + tilt, 24 + b), Vector2(32 + tilt, 24 + b), Vector2(31.5 + tilt * 0.5, 40 + b), Vector2(27 + tilt * 0.5, 40 + b)]))
	for x in [26.5, 29.5]:
		_capsule(_solid(P.PEARL), Vector2(x + tilt, 25 + b), Vector2(x + 0.5 + tilt * 0.6, 32 + b), 0.5, 0.5)


# --- Heads ------------------------------------------------------------------

## Neck, face, nose, ear, eye and mouth, looking right.
func _face(skin: Array, b: float, p: Dictionary) -> void:
	var part := _part(skin, false)
	_trap(part, 19 + b, 26 + b, 21, 27, 20, 28)
	_ellipse(part, 25, 12.5 + b, 7.6, 7.6)
	_ellipse(part, 27, 18 + b, 5.6, 5.0)
	_box(part, 32, 14 + b, 2, 3)
	_ellipse(_solid(skin[1]), 20, 14.5 + b, 1.6, 2.2)
	_box(_solid(skin[2]), 20, 14 + b, 1, 1)
	if p.blink:
		_box(_solid(P.INK), 28, 13 + b, 4, 1)
	else:
		_box(_solid(P.WHITE), 28, 11 + b, 4, 3)
		_box(_solid(P.INK), 30, 11 + b, 2, 3)
	if p.jaw > 0.0:
		_ellipse(_solid(P.RUST), 29.5, 19.8 + p.jaw * 0.2 + b, 2.6, 1.0 + p.jaw * 0.45)
	else:
		_box(_solid(skin[0]), 29, 20 + b, 3, 1)


func _hat_head(b: float, p: Dictionary) -> void:
	_face([P.STEEL, P.MIST, P.PEARL, P.WHITE], b, p)
	_trap(_part([P.BROWN, P.WOOD, P.TAN, P.SAND], false), 8 + b, 16 + b, 17, 21, 18, 20)
	var paint := _solid(P.INK)
	# Painted on: a thick eyebrow, a line under the eye, a curled moustache and a dot.
	_capsule(paint, Vector2(27, 10 + b), Vector2(32.5, 9.5 + b), 0.7, 0.7)
	_box(paint, 27, 14 + b, 4, 1)
	_capsule(paint, Vector2(26, 18 + b), Vector2(32.5, 17.8 + b), 0.8, 1.0)
	_capsule(paint, Vector2(32.5, 17.8 + b), Vector2(35.5, 15.8 + b), 0.9, 0.5)
	_capsule(paint, Vector2(26, 18 + b), Vector2(24.2, 16 + b), 0.8, 0.5)
	_box(paint, 30, 21 + b, 2, 1)
	var felt := [P.BLACK, P.SHADE, P.DUSK, P.STEEL]
	_trap(_part(felt, true), -1 + b, 7 + b, 17, 30, 15.5, 32)
	_box(_solid(P.STEEL), 16, 4 + b, 16, 1)
	_capsule(_part(felt, false), Vector2(11, 7.5 + b), Vector2(38, 7 + b), 1.4, 1.4)
	_box(_solid(P.AMBER), 19, 1 + b, 3, 4)
	_box(_solid(P.CREAM), 19, 1 + b, 2, 2)


func _cap_head(s: Dictionary, b: float, p: Dictionary) -> void:
	_face(s.skin, b, p)
	var hair := _solid(P.UMBER)
	_box(hair, 28, 9 + b, 5, 1)
	_capsule(hair, Vector2(28, 17.5 + b), Vector2(33.5, 18 + b), 1.4, 1.2)
	_box(hair, 33, 18 + b, 2, 2)
	var leather := [P.SLATE, P.STEEL, P.ASH, P.WHITE]
	_ellipse(_part(leather, true), 23.5, 7.5 + b, 9.4, 7.0)
	# Bare skin again under the edge of the cap.
	var flap: float = p.twitch * 0.8 + p.sway * 0.5
	_poly(_part([P.UMBER, P.BROWN, P.WOOD, P.TAN], false), PackedVector2Array([Vector2(16, 9 + b), Vector2(24, 10 + b), Vector2(24, 20 + b), Vector2(20 + flap, 26 + b), Vector2(13 + flap, 24 + b)]))
	_poly(_part(leather, false), PackedVector2Array([Vector2(15, 7 + b), Vector2(24, 9 + b), Vector2(23, 18 + b), Vector2(19 + flap, 23 + b), Vector2(13.5 + flap, 21 + b)]))
	_capsule(_solid(P.INK), Vector2(19 + flap, 24 + b), Vector2(20 + flap * 1.5, 29 + b), 0.6, 0.6)
	_trap(_part([P.DUSK, P.SLATE, P.STEEL, P.PEARL], false), 7 + b, 10 + b, 16, 33, 16, 33)
	for k in 6:
		_box(_solid(P.WHITE), 17 + k * 3, 8 + b, 1, 1)


func _straw_head(s: Dictionary, b: float, p: Dictionary) -> void:
	var open: float = p.frill
	var middle := Vector2(22, 13 + b)
	var tones := [P.TAN, P.FERN, P.LEAF, P.SAND, P.MOSS, P.WOOD]
	# Straws stand out all round, more when the box is loud.
	for k in 22:
		var a := deg_to_rad(65.0 + k * 11.5)
		var long := 13.0 + open * 0.9 + posmod(k * 7, 5)
		_capsule(_solid(tones[k % 6]), middle + Vector2.from_angle(a) * 8.0, middle + Vector2.from_angle(a) * long * Vector2(0.95, 1.05), 1.5, 0.6)
	_ellipse(_part(STRAW, true), middle.x, middle.y, 11, 12)
	var cloth := [P.RUST, P.EMBER, P.ORANGE, P.ORANGE]
	_ellipse(_part(cloth, true), 24, 13 + b, 10.5, 11.5)
	_face(s.skin, b, p)
	_box(_solid(P.RUST), 28, 9 + b, 5, 1)
	# A black cap under the hood: only its peak sticks out.
	_capsule(_part([P.BLACK, P.SHADE, P.DUSK, P.STEEL], false), Vector2(26, 7.5 + b), Vector2(37, 8 + b), 1.3, 1.0)
	# The hood wraps round the face in one piece, with a point at the back of the head.
	var hood := _part(cloth, true)
	_poly(hood, PackedVector2Array([
		Vector2(33, 6 + b), Vector2(31, 1.5 + b), Vector2(26, -1.5 + b), Vector2(19, -2 + b), Vector2(11.5, 1 + b), Vector2(12.5, 9 + b), Vector2(13.5, 17 + b), Vector2(16, 26 + b),
		Vector2(24, 27 + b), Vector2(33, 26 + b), Vector2(32, 23.5 + b), Vector2(27, 22.5 + b), Vector2(24, 18 + b), Vector2(24, 11 + b), Vector2(27, 6.5 + b)]))
	# Its thick hem, and a fold behind it.
	var hem := _solid(P.BRICK)
	for q in [[Vector2(32.5, 5.5), Vector2(27, 6.5)], [Vector2(27, 6.5), Vector2(24, 11)], [Vector2(24, 11), Vector2(24, 18)], [Vector2(24, 18), Vector2(27, 22.5)], [Vector2(27, 22.5), Vector2(32, 23.5)]]:
		_capsule(hem, q[0] + Vector2(0, b), q[1] + Vector2(0, b), 0.8, 0.8)
	_capsule(_solid(P.EMBER), Vector2(19, 5 + b), Vector2(18.5, 20 + b), 0.6, 0.6)

func _ruff_head(s: Dictionary, b: float, p: Dictionary) -> void:
	_face(s.skin, b, p)
	# The ruff lies in front of the neck and bobs a little on its own.
	for k in 8:
		var up := sin(k * 2.4 + p.twitch) * 0.8
		_ellipse(_part(WHITE_CLOTH, false), 11.5 + k * 3.7 - p.lean * 0.5, 25.5 + up + b, 2.7, 3.2)
	# Grey stubble.
	var beard := _solid(P.ASH)
	for q in [Vector2(23, 19), Vector2(25, 20), Vector2(27, 21), Vector2(29, 21), Vector2(26, 18), Vector2(28, 17), Vector2(31, 20), Vector2(24, 21)]:
		_box(beard, q.x, q.y + b, 1, 1)
	# Glasses.
	var wire := _solid(P.SLATE)
	_box(wire, 20, 12 + b, 7, 1)
	_box(wire, 26, 10 + b, 7, 5)
	_box(_solid(P.ICE), 27, 11 + b, 5, 3)
	if p.blink:
		_box(_solid(P.INK), 28, 13 + b, 4, 1)
	else:
		_box(_solid(P.INK), 30, 11 + b, 1, 3)
		_box(_solid(P.WHITE), 27, 11 + b, 2, 1)
	_ellipse(_part(WHITE_CLOTH, true), 24, 5.5 + b, 8.6, 6.0)
	_capsule(_part(WHITE_CLOTH, false), Vector2(16.5, 8 + b), Vector2(32, 7.2 + b), 1.9, 1.7)


func _fur_head(s: Dictionary, b: float, p: Dictionary) -> void:
	_face(s.skin, b, p)
	# A full beard and moustache.
	var grey := _part([P.DUSK, P.STEEL, P.ASH, P.PEARL], true)
	_ellipse(grey, 27, 20 + b, 6.2, 4.6)
	_capsule(grey, Vector2(21.5, 13 + b), Vector2(23, 19 + b), 1.2, 2.0)
	for k in 4:
		_ellipse(grey, 22.5 + k * 3.0, 23.5 + k % 2 + b, 1.9, 2.0)
	for q in [Vector2(23, 19), Vector2(25, 22), Vector2(27, 20), Vector2(28, 23), Vector2(31, 22), Vector2(25, 17)]:
		_box(_solid(P.SLATE), q.x, q.y + b, 1, 2)
	_capsule(grey, Vector2(28, 17.5 + b), Vector2(33, 17.8 + b), 1.0, 1.0)
	if p.jaw > 0.0:
		_ellipse(_solid(P.RUST), 30, 20 + b, 2.2, 0.8 + p.jaw * 0.4)
	else:
		_box(_solid(P.DUSK), 29, 19 + b, 4, 1)
	# Dark glasses with a glint.
	_box(_solid(P.BLACK), 20, 11 + b, 7, 1)
	_box(_solid(P.BLACK), 26, 10 + b, 8, 4)
	_box(_solid(P.SLATE if p.blink else P.ICE), 27, 11 + b, 2, 1)
	# The fur cap has a bumpy edge.
	var fur := _part([P.BLACK, P.SHADE, P.DUSK, P.SLATE], false)
	_ellipse(fur, 23.5, 4.5 + b, 9.6, 5.8)
	for k in 7:
		var a := PI + k * PI / 6.0
		_ellipse(fur, 23.5 + cos(a) * 9.0, 4.5 + sin(a) * 5.4 + b, 2.0, 2.0)
	for k in 6:
		_ellipse(_part([P.BLACK, P.SHADE, P.DUSK, P.STEEL], false), 15.5 + k * 3.3, 8 + b, 2.1, 1.8)


# --- Instruments ------------------------------------------------------------

## A white guitar shaped like a drop.
func _guitar(at: Vector2, angle: float) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	var white := [P.STEEL, P.ASH, P.PEARL, P.WHITE]
	_capsule(_part([P.UMBER, P.BROWN, P.WOOD, P.TAN], false), at, at + d * 19.0, 1.5, 1.5)
	_capsule(_part(white, false), at + d * 19.0, at + d * 24.0, 2.5, 1.0)
	var body := _part(white, true)
	_capsule(body, at - d * 6.0, at + d * 5.0, 8.4, 3.4)
	_capsule(_solid(P.STEEL), at - d * 6.0 + n * 4.5, at + d * 1.0 + n * 3.0, 1.8, 1.0)
	_capsule(_solid(P.INK), at - d * 10.0 - n * 2.0, at - d * 10.0 + n * 2.0, 1.0, 1.0)
	_capsule(_solid(P.INK), at - d * 1.0 - n * 1.8, at - d * 1.0 + n * 1.8, 1.0, 1.0)
	_capsule(_solid(P.SLATE), at - d * 9.0, at + d * 18.0, 0.5, 0.5)


## A long white bass with two horns and a black plate.
func _bass(at: Vector2, angle: float) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	_capsule(_part([P.SOIL, P.UMBER, P.BROWN, P.WOOD], false), at, at + d * 25.0, 1.5, 1.4)
	_capsule(_part(WHITE_CLOTH, false), at + d * 25.0, at + d * 30.0, 2.2, 1.8)
	var body := _part(WHITE_CLOTH, true)
	_capsule(body, at - d * 7.0, at - d * 1.0, 6.6, 5.2)
	_capsule(body, at - n * 4.0, at + d * 8.0 - n * 5.0, 2.2, 1.4)
	_capsule(body, at + n * 4.0, at + d * 6.0 + n * 5.0, 2.2, 1.4)
	_capsule(_solid(P.INK), at - d * 6.0 + n * 2.0, at + d * 3.0 + n * 2.5, 2.4, 1.6)
	_capsule(_solid(P.SLATE), at - d * 9.0, at + d * 24.0, 0.5, 0.5)


const YELLOW_SHELL := [P.WOOD, P.ORANGE, P.AMBER, P.GOLD]


func _drum(at: Vector2) -> void:
	var metal := _part([P.DUSK, P.STEEL, P.ASH, P.WHITE], false)
	var shell := _part(YELLOW_SHELL, true)
	_ellipse(metal, at.x, at.y + 6, 12, 4)
	_box(shell, at.x - 11, at.y - 5, 22, 11)
	_ellipse(shell, at.x, at.y + 5, 11, 3.4)
	for x in [-8, -1, 6]:
		_box(_solid(P.PEARL), at.x + x, at.y - 2, 2, 7)
	_ellipse(metal, at.x, at.y - 5, 12, 4)
	_ellipse(_solid(P.PEARL), at.x, at.y - 5.5, 9.5, 2.6)


## An old white keyboard with orange knobs, seen from above.
func _keyboard(at: Vector2, angle: float) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal() * -1.0
	var case := _part(WHITE_CLOTH, false)
	_poly(case, PackedVector2Array([at - d * 16.0 - n * 6.0, at + d * 16.0 - n * 6.0, at + d * 16.0 + n * 6.0, at - d * 16.0 + n * 6.0]))
	_poly(_solid(P.WHITE), PackedVector2Array([at - d * 14.0, at + d * 14.0, at + d * 14.0 + n * 5.0, at - d * 14.0 + n * 5.0]))
	for k in 8:
		_capsule(_solid(P.INK), at + d * (-12.2 + k * 3.5), at + d * (-12.2 + k * 3.5) + n * 2.6, 0.8, 0.8)
	_capsule(_solid(P.MINT), at - d * 12.0 - n * 3.0, at - d * 9.0 - n * 3.0, 1.0, 1.0)
	for k in 2:
		var knob := at + d * (3.0 + k * 5.0) - n * 3.0
		_ellipse(_solid(P.EMBER), knob.x, knob.y, 1.5, 1.5)


## The same keyboard from behind, on its stand.
func _stand(at: Vector2) -> void:
	var pipe := _part([P.INK, P.DUSK, P.STEEL, P.PEARL], false)
	_capsule(pipe, Vector2(at.x - 8, 66), Vector2(at.x + 8, at.y + 3), 1.1, 1.1)
	_capsule(pipe, Vector2(at.x + 8, 66), Vector2(at.x - 8, at.y + 3), 1.1, 1.1)
	_box(_part(WHITE_CLOTH, false), at.x - 15, at.y - 2, 30, 7)
	_box(_solid(P.MINT), at.x - 13, at.y, 4, 3)
	for k in 2:
		_ellipse(_solid(P.EMBER), at.x + 1 + k * 6, at.y + 1.5, 1.6, 1.6)


## The guitarist sings into a microphone on a stand.
func _mic_stand() -> void:
	var pipe := _part([P.INK, P.DUSK, P.STEEL, P.PEARL], false)
	_capsule(pipe, Vector2(39, 66.5), Vector2(51, 66.5), 1.2, 1.2)
	_capsule(pipe, Vector2(45, 65), Vector2(45, 24), 0.9, 0.9)
	_capsule(pipe, Vector2(45, 24), Vector2(41, 20.5), 1.2, 1.4)
	_ellipse(_part([P.DUSK, P.STEEL, P.MIST, P.WHITE], false), 39.5, 19.5, 2.5, 2.5)


## A home made noise machine: loudspeaker, knobs, a lamp and an aerial.
func _noise_box(at: Vector2) -> void:
	_capsule(_solid(P.PEARL), at + Vector2(-4, -5), at + Vector2(-6, -13), 0.5, 0.5)
	_ellipse(_solid(P.EMBER), at.x - 6, at.y - 13.5, 1.3, 1.3)
	_box(_part([P.INK, P.SLATE, P.STEEL, P.PEARL], false), at.x - 7, at.y - 5, 14, 11)
	_ellipse(_solid(P.INK), at.x + 3, at.y + 1.5, 3.2, 3.2)
	_ellipse(_solid(P.ASH), at.x + 3, at.y + 1.5, 1.2, 1.2)
	_box(_solid(P.MINT), at.x - 5, at.y - 3, 4, 2)
	_box(_solid(P.GOLD), at.x - 5, at.y + 1, 2, 2)
	_box(_solid(P.EMBER), at.x - 2, at.y + 3, 2, 2)


## A pale plastic horn that glows a little, swinging in the hand.
func _horn(hand: Vector2, col: int) -> void:
	var d := Vector2.from_angle(-0.7 if col >= 17 else 0.35)
	var pale := _part([P.TEAL, P.ICE, P.PEARL, P.WHITE], false)
	_capsule(pale, hand - d * 5.0, hand + d * 13.0, 1.0, 3.6)
	_ellipse(_solid(P.TEAL), hand.x + d.x * 14.0, hand.y + d.y * 14.0, 1.8, 2.6)


# --- Things that fly --------------------------------------------------------

## A guitar turning over in the air, 8 frames of 52x52, each drawn on its own.
func guitar_sheet() -> Image:
	return _turning(8, 52, func(a: float): _guitar(Vector2.from_angle(a) * -4.0, a))


## A drum rolling on its rim, 8 frames of 30x30.
func drum_sheet() -> Image:
	return _turning(8, 30, func(a: float):
		_ellipse(_part(YELLOW_SHELL, true), 0, 0, 13, 13)
		_ellipse(_solid(P.STEEL), 0, 0, 10, 10)
		_ellipse(_solid(P.PEARL), 0, 0, 9, 9)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		# A painted lightning bolt shows which way it rolls.
		var bolt := _solid(P.SLATE)
		_capsule(bolt, d * 7.0 + n * 2.0, -d * 1.0 + n * 2.0, 1.2, 1.2)
		_capsule(bolt, -d * 1.0 + n * 2.0, d * 1.0 - n * 2.0, 1.2, 1.2)
		_capsule(bolt, d * 1.0 - n * 2.0, -d * 7.0 - n * 2.0, 1.2, 1.2)
		for k in 4:
			var lug := Vector2.from_angle(a + k * TAU / 4.0) * 11.5
			_ellipse(_solid(P.WHITE), lug.x, lug.y, 1.2, 1.2))


## A keyboard spinning like a boomerang, 8 frames of 40x40.
func keyboard_sheet() -> Image:
	return _turning(8, 40, func(a: float): _keyboard(Vector2.ZERO, a))


func _turning(count: int, cell: int, paint: Callable) -> Image:
	var out := Image.create_empty(cell * count, cell, false, Image.FORMAT_RGBA8)
	for i in count:
		begin(cell, cell, Vector2i(cell / 2, cell / 2), 1, P.WHITE)
		paint.call(i * TAU / count)
		out.blit_rect(_shade(), Rect2i(0, 0, cell, cell), Vector2i(i * cell, 0))
	return out

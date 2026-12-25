class_name StageLevel
extends Level
## Level 2: the band runs through the rainy city, throws its instruments at monsters
## and tries to reach its own concert.

## The band has walked in and the player can take over.
signal arrived

enum Phase { PLAY, ARENA, OPEN, CONCERT, LOST, ARRIVAL }

## Far enough in for the whole band to be on the screen.
const START := Vector2(270, StageMap.FLOOR_Y)
const CAMERA_GRIP := 6.0
## The band walks in at this speed, from this far to the left of START.
const WALK_IN := 130.0
const WALK_FROM := 310.0
## Where each member stands on the stage, from its middle, in the order of BandMember.LIST.
const SPOTS: Array[float] = [-6.0, 118.0, -62.0, 64.0, -118.0]
const CITY_WIDE := 5760
## How long the band plays before the end is shown. It plays on behind that.
const SHOW_SECONDS := 6.0

var phase := Phase.PLAY
var map := StageMap.new()
var band := Band.new()
var monsters: Array[Monster] = []
## Waves of the last fight still to come.
var waves_left := StageMap.WAVES.size()

var _thrown: Array[Thrown] = []
var _globs: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _boxes: Array[Dictionary] = []
var _checkpoint := START
## The audience at the concert.
var _crowd: Array[Monster] = []
var _kills := 0
var _cam := 0.0
## The top of the picture, used only when the screen is lower than the level.
var _cam_top := float(FIELD)
var _look := 0.0
var _playing := 0.0
## The band's ship, on its dock behind the street.
var _arrival := Arrival.new()
## Where everybody stands once they have walked in.
var _places: Array[float] = []
## The attack button has been let go since the level began.
var _let_go := false
var _rng := RandomNumberGenerator.new()

var _sky := Sprite2D.new()
var _cities: Array[Dictionary] = []
var _fogs: Array[Dictionary] = []
var _rain_back := Rain.new()
var _rain_front := Rain.new()
var _drips := Drips.new()
var _water := Node2D.new()
var _gate := Node2D.new()
var _overhead := Sprite2D.new()
var _things := Node2D.new()


func _init() -> void:
	_rng.seed = 7
	_sky.texture = preload("res://assets/world/sky.png")
	_sky.centered = false
	add_child(_sky)
	_city("far", preload("res://assets/world/city_far.png"), 0.12)
	_fog(preload("res://assets/world/fog_far.png"), 0.16, 5.0)
	var mid := _city("mid", preload("res://assets/world/city_mid.png"), 0.28)
	mid.board = preload("res://assets/world/board_eye.png")
	mid.board_columns = 6
	mid.board_frames = PackedInt32Array([0, 0, 0, 1, 2, 2, 2, 0, 3, 0, 4, 4, 4, 0, 0, 5])
	_fog(preload("res://assets/world/fog_mid.png"), 0.36, 8.0)
	var near := _city("near", preload("res://assets/world/city_near.png"), 0.5)
	near.board = preload("res://assets/world/board_noodles.png")
	near.board_columns = 4
	near.board_frames = PackedInt32Array([0, 1, 2, 3])
	add_child(_arrival)
	add_child(_rain_back)
	add_child(_water)
	_water.draw.connect(_draw_water)
	add_child(map)
	add_child(_gate)
	_gate.draw.connect(_draw_gate)
	add_child(_things)
	add_child(band)
	add_child(_drips)
	add_child(effects)
	_rain_front.count = 46
	_rain_front.speed = 560.0
	_rain_front.length = 11
	_rain_front.follow = 1.0
	_rain_front.tone = Palette.STEEL
	add_child(_rain_front)
	_overhead.texture = preload("res://assets/world/overhead.png")
	_overhead.centered = false
	_overhead.region_enabled = true
	_overhead.region_rect = Rect2(0, 0, 9600, 48)
	_overhead.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_overhead)
	_furnish()
	band.setup(map, START)
	band.threw.connect(_on_threw)
	band.fell_in.connect(_on_fell_in)
	band.fainted.connect(_on_fainted)
	band.all_out.connect(_on_all_out)


func _city(id: String, art: Texture2D, follow: float) -> CityLayer:
	var c := CityLayer.new()
	c.layer = id
	c.texture = art
	c.centered = false
	c.region_enabled = true
	c.region_rect = Rect2(0, 0, CITY_WIDE, 300)
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(c)
	_cities.append({"sprite": c, "follow": follow})
	return c


func _fog(art: Texture2D, follow: float, drift: float) -> void:
	var s := Sprite2D.new()
	s.texture = art
	s.centered = false
	s.region_enabled = true
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(s)
	_fogs.append({"sprite": s, "follow": follow, "drift": drift})


## Things that can change: monsters, pickups and jukeboxes.
func _furnish() -> void:
	for x in StageMap.JUKEBOXES:
		var s := Sprite2D.new()
		s.texture = preload("res://assets/stage/jukebox.png")
		s.hframes = 2
		s.position = Vector2(x * 32 + 16, StageMap.FLOOR_Y - 26)
		_things.add_child(s)
		_boxes.append({"sprite": s, "x": x * 32 + 16.0, "on": false})
	for p in StageMap.PICKUPS:
		_put_pickup(p[0], Vector2(p[1] * 32 + 16, p[2] * 32 + 16))
	for m in StageMap.MONSTERS:
		_put_monster(m[0], m[1], m[2])


func _put_monster(kind: String, column: int, row: int) -> Monster:
	var m := Monster.new(kind, map, Vector2(column * 32 + 16, row * 32))
	m.spat.connect(_on_spat)
	monsters.append(m)
	_things.add_child(m)
	return m


func _put_pickup(kind: String, at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://assets/fx/pickups.png")
	s.hframes = 4
	s.vframes = 4
	s.frame_coords = Vector2i(0, 3 if kind == "note" else 0)
	_things.add_child(s)
	_pickups.append({"sprite": s, "at": at, "kind": kind})


# --- Every frame ------------------------------------------------------------

func _step(delta: float, input: Controls) -> void:
	if phase == Phase.ARRIVAL:
		_arrive(delta, input)
	elif phase == Phase.CONCERT:
		_concert(delta)
	elif phase != Phase.LOST:
		band.tick(delta, input)
	var hero := band.body.at
	for m in monsters:
		if phase == Phase.ARRIVAL:
			m.wait(delta)
		else:
			m.tick(delta, hero)
	_move_thrown(delta)
	_move_globs(delta)
	_pick_up()
	_touch_monsters()
	_check_jukeboxes()
	_check_arena()
	_arrival.tick(delta)
	var out: Array[BandMember] = []
	for m in band.members:
		if m.visible_in_scene and absf(m.position.x - _cam - view.x / 2.0) < view.x:
			out.append(m)
	_drips.tick(delta, out)
	map.blink(time)
	_water.queue_redraw()
	_gate.queue_redraw()


# --- The arrival ------------------------------------------------------------

## Begins with the ship landing. Without this, the band is there from the start.
func arrive() -> void:
	phase = Phase.ARRIVAL
	_arrival.clock = 0.0
	for m in band.members:
		_places.append(m.at.x)
		m.visible_in_scene = false
		m.hide()


func _arrive(delta: float, input: Controls) -> void:
	_let_go = _let_go or not input.attack
	if input.jump or input.special or (input.attack and _let_go):
		skip_arrival()
		return
	var left := WALK_FROM - (_arrival.clock + delta - Arrival.BACK) * WALK_IN
	if left <= 0.0:
		_end_arrival()
		return
	if left < WALK_FROM:
		band.walk_in(delta, _places, left)


## For players who have seen it before.
func skip_arrival() -> void:
	# Not by accident, with a finger that was still on the button.
	if phase == Phase.ARRIVAL and time > 0.4:
		_arrival.clock = INF
		_end_arrival()


func _end_arrival() -> void:
	phase = Phase.PLAY
	for m in band.members:
		m.visible_in_scene = true
		m.show()
	band.gather(START)
	arrived.emit()


# --- Fighting ---------------------------------------------------------------

func _on_threw(member: BandMember, from: Vector2) -> void:
	var t := Thrown.new(member.info.throws, from, band.facing(), band.body.vel.x * 0.5)
	_thrown.append(t)
	_things.add_child(t)
	# Whatever is on top of the thrower is hit at once. Otherwise things would fly over it,
	# or into the wall behind it.
	_hit_monsters(t, t.box().merge(_hero_box()))
	Sound.play(t.info.cast)
	if t.kind in ["noise", "bolt"]:
		shake(0.12)


func _move_thrown(delta: float) -> void:
	var hand := band.body.at + Vector2(0, -34)
	for t in _thrown:
		if t.tick(delta, map, hand):
			effects.sparks(t.at, 3, Palette.STEEL, 70.0)
			if t.kind == "drum":
				Sound.play("drum")
			elif t.kind != "noise":
				Sound.play("tink")
		if t.gone or t.spent:
			continue
		_hit_monsters(t, t.box())
	for t in _thrown:
		if t.gone:
			t.queue_free()
	_thrown = _thrown.filter(func(t): return not t.gone)
	monsters = monsters.filter(func(m): return m.hp > 0)


func _hit_monsters(t: Thrown, box: Rect2) -> void:
	for m in monsters:
		if t.met.has(m) or m.hp <= 0 or not box.intersects(m.box()):
			continue
		t.met[m] = true
		_bonk(t, m)
		if t.spent:
			break


func _bonk(t: Thrown, m: Monster) -> void:
	# Something that comes from above lands on the head. At close quarters it can start out
	# higher than the monster is tall, and that is no hit on the head.
	var over := t.box().end.y < m.box().position.y
	var high := t.at.y if t.kind != "noise" and not over else m.middle().y
	var head := m.was_head(high)
	var done := m.strike(t.info.damage, high, t.dir, t.kind == "noise")
	if t.kind == "guitar":
		t.spend()
	if done == 0:
		effects.sparks(t.at, 5, Palette.WHITE, 120.0)
		Sound.play("tink")
		return
	Sound.play(t.info.sound)
	effects.sparks(t.at, 6, m.info.tone, 120.0, 300.0)
	if t.kind == "drum":
		t.vel.y = -240.0
	if head:
		effects.word(m.body.at - Vector2(0, m.info.tall + 6.0), "BONK!", Palette.YELLOW)
		freeze(0.045)
		shake(0.1)
	if m.hp <= 0:
		_kill(m, head)


func _kill(m: Monster, head: bool) -> void:
	var points: int = m.info.score * (2 if head else 1)
	score += points
	_kills += 1
	effects.boom(m.middle())
	effects.sparks(m.middle(), 16, m.info.tone, 190.0, 420.0, Vector2(0, -60))
	effects.word(m.middle() + Vector2(0, -6), str(points))
	Sound.play("pop")
	if _kills % 7 == 0:
		_put_pickup("heart", m.middle())
	m.queue_free()


func _on_spat(from: Vector2, vel: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://assets/fx/acid.png")
	s.hframes = 4
	_things.add_child(s)
	_globs.append({"sprite": s, "at": from, "vel": vel, "age": 0.0})
	Sound.play("spit")


func _move_globs(delta: float) -> void:
	for g in _globs:
		g.age += delta
		g.at += g.vel * delta + Vector2(0, 260.0 * delta * delta)
		g.vel.y += 520.0 * delta
		g.sprite.position = (g.at as Vector2).round()
		g.sprite.frame = int(g.age / 0.08) % 4
		var gone: bool = map.solid(Vector2i((g.at / 32.0).floor())) or g.at.y > StageMap.FLOOR_Y + 60
		for t in _thrown:
			# A blast of noise or anything else in the way bursts the glob.
			gone = gone or (not t.spent and t.box().has_point(g.at))
		if _hero_box().grow(3.0).has_point(g.at):
			gone = true
			_hurt_band(g.at.x)
		if gone:
			effects.sparks(g.at, 8, Palette.LIME, 100.0, 300.0)
			g.sprite.queue_free()
		g["gone"] = gone
	_globs = _globs.filter(func(g): return not g.gone)


func _hero_box() -> Rect2:
	return Rect2(band.body.at + Vector2(-9, -52), Vector2(18, 50))


func _touch_monsters() -> void:
	if phase in [Phase.CONCERT, Phase.LOST, Phase.ARRIVAL]:
		return
	for m in monsters:
		if m.box().grow(-3.0).intersects(_hero_box()):
			_hurt_band(m.body.at.x)
			return


func _hurt_band(from_x: float) -> void:
	if band.safe > 0.0 or phase in [Phase.CONCERT, Phase.LOST]:
		return
	effects.sparks(band.body.at + Vector2(0, -30), 10, Palette.AMBER, 140.0, 200.0)
	shake(0.25)
	freeze(0.05)
	band.hurt(1 if from_x > band.body.at.x else -1)


func _pick_up() -> void:
	for p in _pickups:
		var bob := roundf(sin(time * 3.0 + p.at.x * 0.05) * 2.0)
		p.sprite.position = p.at + Vector2(0, bob)
		p.sprite.frame_coords.x = int(time / 0.15 + p.at.x * 0.03) % 4
		p["gone"] = _hero_box().grow(9.0).has_point(p.at)
		if not p.gone:
			continue
		p.sprite.queue_free()
		Sound.play("pickup")
		if p.kind == "note":
			score += 50
			effects.sparks(p.at, 5, Palette.CREAM, 70.0)
		else:
			band.heal()
			effects.word(p.at, "+1", Palette.PINK)
	_pickups = _pickups.filter(func(p): return not p.gone)


func _check_jukeboxes() -> void:
	for b in _boxes:
		if b.on or absf(band.body.at.x - b.x) > 26.0 or phase == Phase.LOST:
			continue
		b.on = true
		b.sprite.frame = 1
		_checkpoint = Vector2(b.x, StageMap.FLOOR_Y)
		band.wake_all()
		effects.word(Vector2(b.x, StageMap.FLOOR_Y - 62), "ENCORE!", Palette.YELLOW)
		effects.sparks(Vector2(b.x, StageMap.FLOOR_Y - 40), 14, Palette.GOLD, 120.0)
		Sound.play("checkpoint", 0.0)


# --- The last fight and the concert -----------------------------------------

func _check_arena() -> void:
	if phase == Phase.PLAY and band.body.at.x > StageMap.ARENA * 32:
		phase = Phase.ARENA
		map.back_shut = true
		Sound.play("roar", 0.0)
	if phase == Phase.ARENA and fighting() == 0:
		if waves_left > 0:
			for m in StageMap.WAVES[StageMap.WAVES.size() - waves_left]:
				var monster := _put_monster(m[0], m[1], m[2])
				monster.hunts = true
				effects.boom(monster.middle())
			waves_left -= 1
			Sound.play("wing", 0.0)
		else:
			phase = Phase.OPEN
			map.gate_shut = false
			map.back_shut = false
			effects.sparks(Vector2(StageMap.GATE * 32 + 16, 230), 40, Palette.PINK, 200.0, 200.0)
			effects.word(Vector2(StageMap.GATE * 32 + 16, 170), "SHOW TIME!", Palette.YELLOW)
			Sound.play("power", 0.0)
			shake(0.3)
	if phase == Phase.OPEN and band.body.at.x > StageMap.CONCERT * 32 + 90 and band.body.on_floor:
		_start_concert()


## Monsters left of the wave that is on. Strays from the street do not count.
func fighting() -> int:
	return monsters.reduce(func(n: int, m: Monster): return n + int(m.hunts), 0)


func _start_concert() -> void:
	phase = Phase.CONCERT
	band.steered = false
	score += 5000
	# Even monsters like music.
	var left := StageMap.CONCERT * 32
	for q in [["slime", -76], ["crab", -34], ["slime", 446], ["slime", 482]]:
		var m := Monster.new(q[0], map, Vector2(left + q[1], StageMap.FLOOR_Y))
		m.facing = 1 if q[1] < 0 else -1
		m.frame_coords = Vector2i(0, 0 if q[1] < 0 else 1)
		m.position = m.body.at
		_things.add_child(m)
		_crowd.append(m)


func _concert(delta: float) -> void:
	var middle := StageMap.CONCERT * 32 + 208.0
	var spots: Array[float] = []
	for s in SPOTS:
		spots.append(middle + s)
	var before := _playing
	if band.take_places(delta, spots):
		_playing += delta
		if fmod(_playing, 0.394) < delta:
			effects.sparks(Vector2(middle + _rng.randf_range(-170, 170), 120), 5, [Palette.PINK, Palette.GOLD, Palette.ICE][_rng.randi() % 3], 90.0, 160.0)
	for i in _crowd.size():
		var m := _crowd[i]
		var hop := absf(sin(time * 4.0 + i * 1.3))
		m.position = m.body.at + Vector2(0, -roundf(hop * 15.0))
		m.frame_coords.x = (4 if hop > 0.4 else 1) if m.kind == "slime" else int(time / 0.1) % 6
	if before < SHOW_SECONDS and _playing >= SHOW_SECONDS:
		finished.emit()


# --- Trouble ----------------------------------------------------------------

func _on_fell_in(at: Vector2) -> void:
	effects.sparks(at, 18, Palette.ICE, 170.0, 420.0, Vector2(0, -130))
	Sound.play("splash")
	shake(0.2)


func _on_fainted(member: BandMember) -> void:
	effects.word(member.at + Vector2(0, -74), "%s IS OUT!" % member.info.name, Palette.ORANGE)
	shake(0.35)


func _on_all_out() -> void:
	if phase == Phase.LOST:
		return
	phase = Phase.LOST
	failed.emit()


## Tries again from the last jukebox. Beaten monsters stay beaten.
func retry() -> void:
	# A gate that has been opened stays open.
	phase = Phase.PLAY if map.gate_shut else Phase.OPEN
	map.back_shut = false
	waves_left = StageMap.WAVES.size()
	for m in monsters:
		if m.hunts:
			m.queue_free()
			m.hp = 0
	monsters = monsters.filter(func(m): return m.hp > 0)
	for g in _globs:
		g.sprite.queue_free()
	_globs.clear()
	band.wake_all()
	band.gather(_checkpoint)
	band.safe = Band.SAFE_SECONDS
	_cam = _checkpoint.x - view.x / 2.0


# --- Camera and scenery -----------------------------------------------------

func progress() -> float:
	return clampf(band.body.at.x / (StageMap.CONCERT * 32.0), 0.0, 1.0)


func update_camera(delta: float) -> float:
	var hero := band.body.at
	if phase != Phase.ARRIVAL:
		_look = move_toward(_look, band.facing() * 44.0, delta * 70.0)
	var goal := hero.x + _look - view.x / 2.0
	if phase == Phase.ARRIVAL:
		# The edge of the screen is where the street begins, for walking off and on.
		goal = 0.0
	if phase == Phase.CONCERT:
		goal = StageMap.CONCERT * 32 + 208 - view.x / 2.0
	var most := float(StageMap.COLUMNS * 32 - view.x)
	_cam = clampf(goal + (_cam - goal) * exp(-CAMERA_GRIP * delta), 0.0, most)
	# The hero is drawn on whole pixels. Sharing that rounding keeps them still on
	# screen while the camera follows.
	var exact := _cam
	if _cam > 1.0 and _cam < most - 1.0:
		exact += roundf(hero.x) - hero.x
	var left := floorf(exact)
	var top := (view.y - FIELD) / 2
	if top < 0:
		top = -roundi(_follow_height(delta))
	position = Vector2(-left, top) + shake_offset()
	_arrange(left, top)
	return exact - left


## Moves the camera up and down on phones, which show only part of the height.
func _follow_height(delta: float) -> float:
	var low := float(FIELD - view.y)
	var goal := clampf(band.body.at.y - view.y * 0.62, 0.0, low)
	if phase == Phase.CONCERT:
		# Leaves room for the buttons of the end screen below the feet of the band.
		goal = StageMap.FLOOR_Y + 60.0 - view.y
	_cam_top = minf(_cam_top, maxf(low, goal))
	_cam_top = goal + (_cam_top - goal) * exp(-CAMERA_GRIP * delta)
	return _cam_top


func _arrange(left: float, top: int) -> void:
	_sky.position = Vector2(left - (1280 - view.x) / 2.0, -382).floor()
	for c in _cities:
		c.sprite.position = Vector2(left - floorf(left * c.follow), StageMap.FLOOR_Y - 300)
		c.sprite.tick(time, left, view.x)
	for f in _fogs:
		var tall: int = f.sprite.texture.get_height()
		f.sprite.position = Vector2(left, StageMap.FLOOR_Y - tall + 20)
		f.sprite.region_rect = Rect2(floorf(left * f.follow + time * f.drift), 0, view.x, tall)
	_arrival.position.x = left - floorf(left * Arrival.FOLLOW)
	_rain_back.tick(time, left, -top, view)
	_rain_front.tick(time, left, -top, view)
	_overhead.position = Vector2(left - floorf(left * 1.3), -top)


## Moving water in the holes, far enough down not to look like more street. The dark shaft
## above it breaks the line of the street, and the crests catch the light.
func _draw_water() -> void:
	var left := -position.x
	var beat := int(time * 6.0)
	var holes := StageMap.holes()
	for n in holes.size():
		var from := holes[n].x
		var to := holes[n].y
		if from > left + view.x or to < left:
			continue
		var top := StageMap.FLOOR_Y + 14
		_water.draw_rect(Rect2(from, StageMap.FLOOR_Y, to - from, 24), Palette.BLACK)
		_water.draw_rect(Rect2(from, top + 6, to - from, 400), Palette.NIGHT)
		for x in range(from, to, 4):
			# Two waves that run against each other, in whole pixels.
			var up := roundi(sin((x + beat * 4) * 0.13) * 1.6 + sin((x - beat * 2) * 0.31))
			_water.draw_rect(Rect2(x, top - up, 4, 6 + up), Palette.COBALT)
			_water.draw_rect(Rect2(x, top + 6, 4, 6 - up), Palette.DEEP)
			if up != 0:
				_water.draw_rect(Rect2(x, top - up, 4, 1), Palette.ICE if up > 0 else Palette.AZURE)
		for i in 7:
			var long := 5 + posmod(hash(Vector2i(i, beat / 3 + n)), 12)
			var x := from + posmod(hash(Vector2i(i * 7, beat / 4 + n)), to - from - long)
			_water.draw_rect(Rect2(x, top + 6 + i * 6, long, 1), [Palette.SKY, Palette.COBALT, Palette.AZURE][i % 3])
		# The warning lamps, mirrored.
		for side in 2:
			if StageMap.lamp_lit(time, side) == 0:
				continue
			var x := from + 8 if side == 0 else to - 9
			for i in 6:
				var half := 2 + posmod(hash(Vector2i(i, beat / 2 + side)), 3 + i / 2)
				_water.draw_rect(Rect2(x - half, top + 4 + i * 3, half * 2, 1), Palette.GOLD if i < 2 else Palette.ORANGE)

## Neon fences that close the street until the last fight is won.
func _draw_gate() -> void:
	if map.gate_shut:
		_draw_fence(StageMap.GATE * 32)
	if map.back_shut:
		_draw_fence(StageMap.BACK * 32)


func _draw_fence(x: int) -> void:
	_gate.draw_rect(Rect2(x + 2, 84, 6, 236), Palette.SHADE)
	_gate.draw_rect(Rect2(x + 2, 84, 1, 236), Palette.STEEL)
	_gate.draw_rect(Rect2(x + 24, 84, 6, 236), Palette.SHADE)
	_gate.draw_rect(Rect2(x + 24, 84, 1, 236), Palette.STEEL)
	for i in 14:
		var y := 96 + i * 16
		if posmod(int(time * 9.0) + i * 5, 23) == 0:
			continue
		_gate.draw_rect(Rect2(x + 8, y - 1, 16, 4), Palette.PLUM)
		_gate.draw_rect(Rect2(x + 8, y, 16, 2), Palette.PINK)

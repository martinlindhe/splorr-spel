extends Node
## Checks the rules and lets robots play both levels from start to end, without a window:
##   godot --headless --path . res://tests/run_tests.tscn
## Pass one or more of rules, game, space and stage0 to stage4 after "--" to run
## only those. They do not depend on each other, so they can run side by side. The part "game"
## plays in real time unless "--fixed-fps 60" comes before the "--".

const VIEW := Vector2i(640, 360)

var _bad := 0
var _good := 0


func _ready() -> void:
	Settings.saving = false
	Settings.sound = false
	Settings.music = false
	var wanted := OS.get_cmdline_user_args()
	for part in ["rules", "game", "space", "stage0", "stage1", "stage2", "stage3", "stage4"]:
		if wanted.is_empty() or part in wanted:
			if part.begins_with("stage"):
				_stage(part.right(1).to_int())
			else:
				await call("_" + part)
	print("%d checks passed, %d failed" % [_good, _bad])
	get_tree().quit(1 if _bad else 0)


func _check(what: String, ok: bool, seen: Variant = "") -> void:
	if ok:
		_good += 1
	else:
		_bad += 1
		printerr("FAILED: %s %s" % [what, seen])


func _add(level: Level) -> Level:
	level.set_view(VIEW)
	add_child(level)
	return level


# --- Rules ------------------------------------------------------------------

func _rules() -> void:
	_check("phone 2400x1080 shows 800x360", Main.view_for(Vector2i(2400, 1080)) == Vector2i(800, 360))
	_check("iPhone 2556x1179 shows 852x393", Main.view_for(Vector2i(2556, 1179)) == Vector2i(852, 393))
	_check("tablet 2048x1536 shows 682x512", Main.view_for(Vector2i(2048, 1536)) == Vector2i(682, 512))
	_window_rules()
	_phone_rules()
	_same_speed()
	_boss_rules()
	_head_hits()
	_band_rules()
	_fall_rules()
	_arena_rules()
	_hole_rules()
	_glitter_rules()
	_logo_rules()
	_boarding_rules()
	_arrival_rules()
	_drowning_rules()


## Browser windows on a computer are enlarged like the game's own window.
func _window_rules() -> void:
	# Window, enlargement, picture.
	for w in [
		[Vector2i(1280, 720), 2, Vector2i(640, 360)], [Vector2i(1920, 1080), 3, Vector2i(640, 360)], [Vector2i(2560, 1440), 4, Vector2i(640, 360)],
		# Firefox beside other windows, and maximized on three screens.
		[Vector2i(1043, 1262), 2, Vector2i(521, 391)], [Vector2i(2560, 1300), 4, Vector2i(640, 325)], [Vector2i(1920, 950), 3, Vector2i(640, 316)], [Vector2i(1366, 640), 2, Vector2i(683, 320)],
	]:
		_check("a window of %s is enlarged %d times" % [w[0], w[1]], Main.times_for(w[0]) == w[1] and Main.view_for(w[0]) == w[2], [Main.times_for(w[0]), Main.view_for(w[0])])
	var bad := []
	for x in range(960, 3841, 40):
		for y in range(540, 2161, 40):
			var view := Main.view_for(Vector2i(x, y))
			if view.x < 480 or view.y < 270 or view.y > maxi(360, ceili(view.x * 0.75)) or (view.x > 960 and view.y > 540):
				bad.append([x, y, view])
	_check("no window shows far too much or too little", bad.is_empty(), bad.slice(0, 5))


## On phones the hero is at least a sixth of the screen's height, at whole enlargements.
func _phone_rules() -> void:
	for w: Vector2i in [Vector2i(2556, 1179), Vector2i(2556, 993), Vector2i(1334, 650), Vector2i(2796, 1290), Vector2i(2436, 1125), Vector2i(2265, 798), Vector2i(2340, 912), Vector2i(2400, 1080), Vector2i(1600, 720)]:
		var view := Main.view_for(w, true)
		_check("a phone of %s shows it large" % w, view.x >= 600 and view.y >= 264 and 64.0 / view.y > 1.0 / 6.0 and w.x / view.x == w.y / view.y, view)
	_check("tablets look as before", Main.view_for(Vector2i(2048, 1536), true) == Main.view_for(Vector2i(2048, 1536)))
	# The camera keeps the ship and the band in the picture, high up and low down.
	var space := _add(SpaceLevel.new()) as SpaceLevel
	space.set_view(Vector2i(600, 264))
	for y: float in [SpaceLevel.TOP, 190.0, Level.FIELD - SpaceLevel.EDGE.y]:
		space.ship.at.y = y
		space.update_camera(0.0)
		var seen := space._field.position.y + y
		_check("the ship at %d is on a phone's screen" % y, seen > 45.0 and seen < 264.0 - 25.0, seen)
	space.free()
	var stage := _add(StageLevel.new()) as StageLevel
	stage.set_view(Vector2i(600, 264))
	for y: float in [320.0, 256.0, 128.0, 80.0]:
		stage.band.body.at.y = y
		for i in 120:
			stage.update_camera(1.0 / 60.0)
		var feet := stage.position.y + y
		_check("the band at %d is on a phone's screen" % y, feet >= 64.0 and feet < 264.0 - 30.0, feet)
	stage.free()


func _logo_rules() -> void:
	var logo := LogoShow.new()
	add_child(logo)
	var met: Array[int] = []
	logo.whole.connect(func(): met.append(1))
	logo.start()
	_check("the title opens with the lasers", not logo.sharp())
	for i in int((LogoShow.HOLD + LogoShow.BURN) * 60.0) + 2:
		logo.tick(1.0 / 60.0)
	_check("the lasers leave a sharp logo", logo.sharp() and met.size() == 1, met.size())
	var clear := 0
	var begun := {}
	var starts: Array[int] = []
	var most := 0
	var was := logo.act
	for i in 60 * 120:
		logo.tick(1.0 / 60.0)
		clear += int(logo.sharp())
		most = maxi(most, logo.sparks.size())
		if logo.act != was and was == LogoShow.Act.REST:
			begun[logo.act] = true
			starts.append(i)
		was = logo.act
	_check("the logo can be read most of the time", clear > 60 * 120 * 0.58, clear / 7200.0)
	_check("the shine, every glitch and the blur come round", begun.size() == 5, begun.keys())
	_check("the sparks of the lasers go out", most > 5 and most < 120, most)
	# Once it blurs it goes all the way, stays away and teleports back.
	logo._go(LogoShow.Act.LOSE)
	var way: Array[int] = [logo.act]
	var away := 0
	while logo.act != LogoShow.Act.REST and way.size() < 9:
		logo.tick(1.0 / 60.0)
		away += int(logo.act == LogoShow.Act.GONE and logo.bar_reach() == 0.0)
		if logo.act != way[-1]:
			way.append(logo.act)
	_check("a blurred logo disappears before it comes back", way == [LogoShow.Act.LOSE, LogoShow.Act.VANISH, LogoShow.Act.GONE, LogoShow.Act.TELEPORT, LogoShow.Act.REST], way)
	_check("it stays away for a few seconds", away > 60 * 2.5 and away < 60 * 5, away)
	_check("the bar is back too", logo.bar_reach() == 1.0)
	var gaps := {}
	for i in range(1, starts.size()):
		gaps[(starts[i] - starts[i - 1]) / 15] = true
	_check("the logo has no rhythm", gaps.size() >= 5, gaps.keys())
	logo.free()


func _glitter_rules() -> void:
	var g := LogoGlitter.new()
	add_child(g)
	g.size = Vector2(640, 122)
	var busy := 0
	var starts: Array[int] = []
	var inside := true
	var was := false
	for i in 60 * 60:
		g.tick(1.0 / 60.0)
		busy += int(g.busy())
		if g.busy() and not was:
			starts.append(i)
		was = g.busy()
		inside = inside and g.stars.all(func(s): return s.x >= 0.0 and s.x <= 640.0)
	_check("the logo glitters only now and then", starts.size() >= 10 and busy < 60 * 60 * 0.45, [starts.size(), busy])
	_check("the glitter stays on the bar", inside)
	var gaps := {}
	for i in range(1, starts.size()):
		gaps[(starts[i] - starts[i - 1]) / 15] = true
	_check("the glitter has no rhythm", gaps.size() >= 5, gaps.keys())
	g.queue_free()


func _boarding_rules() -> void:
	var seen := []
	for rate in [60, 120]:
		var l := SpaceLevel.new()
		_add(l)
		l.start_screen()
		var b: Boarding = l._boarding
		var idle := Controls.new()
		var steps: Array[int] = []
		var states: Array[int] = [b.state]
		var both := false
		var left := 0.0
		for i in rate * 50:
			l.tick(1.0 / rate, idle)
			if b.state == Boarding.State.DOCKED and states.size() == 1 and (steps.is_empty() or steps[-1] != b.aboard):
				steps.append(b.aboard)
			if b.state != states[-1]:
				states.append(b.state)
				if states.size() == 2:
					left = l.time
			both = both or (l.ship.visible and b._parked.visible)
		_check("the band boards one by one", steps == [0, 1, 2, 3, 4, 5], steps)
		_check("the start screen goes around", states.slice(0, 7) == [0, 1, 2, 3, 4, 0, 1], states)
		_check("there is only one ship", not both)
		seen.append(left)
		l.queue_free()
	_check("60 and 120 Hz board equally fast", absf(seen[0] - seen[1]) < 0.05, seen)


## The ship lands, the small ones leave to the left, the big ones come in from there.
func _arrival_rules() -> void:
	var seen := []
	for rate in [60, 120]:
		var l := _add(StageLevel.new()) as StageLevel
		var places := l.band.members.map(func(m): return m.at)
		l.arrive()
		var monsters := l.monsters.map(func(m): return m.body.at)
		var idle := Controls.new()
		idle.move.x = 1.0
		var a := l._arrival
		var out: Array[int] = []
		var came: Array[int] = []
		var twice := false
		var too_soon := false
		var i := 0
		while l.phase == StageLevel.Phase.ARRIVAL and i < rate * 20:
			l.tick(1.0 / rate, idle)
			l.update_camera(1.0 / rate)
			i += 1
			twice = twice or a._flying.visible == a._parked.visible
			for n in 5:
				if a._walkers[n].visible and not n in out:
					out.append(n)
				if l.phase == StageLevel.Phase.ARRIVAL and l.band.members[n].visible:
					if not n in came:
						came.append(n)
					# Nobody is in two places at once.
					too_soon = too_soon or a._walkers[n].visible or not n in out
			if l.phase == StageLevel.Phase.ARRIVAL and l._cam != 0.0:
				too_soon = true
		_check("there is one ship at a time", not twice)
		_check("the small ones climb out in line", out == [0, 1, 2, 3, 4], out)
		_check("the big ones come in the same order", came == [0, 1, 2, 3, 4], came)
		_check("and only after the small ones have gone", not too_soon)
		_check("the band ends up where the level begins", l.phase == StageLevel.Phase.PLAY and l.band.members.map(func(m): return m.at) == places and l.band.members.all(func(m): return m.visible))
		_check("the monsters wait for the band", l.monsters.map(func(m): return m.body.at) == monsters)
		_check("the ship stays, empty", a._parked.visible and a.empty() and a._parked.frame_coords.x == 5)
		seen.append(float(i) / rate)
		l.free()
	_check("60 and 120 Hz arrive equally fast", absf(seen[0] - seen[1]) < 0.05 and seen[0] < 11.0, seen)
	# A held button does not skip the scene, a new press does.
	var l := _add(StageLevel.new()) as StageLevel
	l.arrive()
	var c := Controls.new()
	c.attack = true
	for i in 60:
		l.tick(1.0 / 60.0, c)
	_check("a held button does not skip the arrival", l.phase == StageLevel.Phase.ARRIVAL)
	c.attack = false
	l.tick(1.0 / 60.0, c)
	c.attack = true
	l.tick(1.0 / 60.0, c)
	_check("a new press does", l.phase == StageLevel.Phase.PLAY and l._arrival._parked.visible and l.band.members.all(func(m): return m.visible))
	l.free()


## Falling into the water on the last heart changes the leader in the middle of a step.
func _drowning_rules() -> void:
	var l := _add(StageLevel.new()) as StageLevel
	for m in l.monsters:
		m.queue_free()
	l.monsters.clear()
	var idle := Controls.new()
	var band := l.band
	var hole: Vector2 = StageMap.holes()[0]
	for i in 5:
		var old := band.leader()
		band.safe = 0.0
		old.hearts = 1
		band.body.at = Vector2((hole.x + hole.y) / 2.0, StageMap.FLOOR_Y + 69.0)
		band.body.vel = Vector2(0, 200)
		l.tick(1.0 / 60.0, idle)
		var place := old.at
		_check("%s is out after falling in on the last heart" % old.info.name, not old.awake())
		_check("and is not left white", old.material == null)
		if i == 4:
			break
		_check("the next one leads and flashes", band.leader() != old and band.leader().material != null)
		for k in 120:
			l.tick(1.0 / 60.0, idle)
		_check("the one who is out stays put on the street", old.at == place and old.at.y == StageMap.FLOOR_Y and old.visible, [old.at, place])
	_check("then the level is lost", l.phase == StageLevel.Phase.LOST)
	l.retry()
	for k in 120:
		l.tick(1.0 / 60.0, idle)
	_check("nobody is white after waking up", band.members.all(func(m): return m.awake() and m.material == null and m.visible))
	l.free()


func _run_and_jump(rate: int) -> Array:
	var l := _add(StageLevel.new()) as StageLevel
	for m in l.monsters:
		m.queue_free()
	l.monsters.clear()
	var c := Controls.new()
	c.move.x = 1.0
	var top := INF
	for i in rate * 2:
		c.jump = i == rate / 2
		c.jump_held = i >= rate / 2
		l.tick(1.0 / rate, c)
		top = minf(top, l.band.body.at.y)
	var out := [l.band.body.at.x, top]
	l.queue_free()
	return out


func _same_speed() -> void:
	var slow := _run_and_jump(60)
	var fast := _run_and_jump(120)
	_check("60 and 120 Hz run equally far", absf(slow[0] - fast[0]) < 4.0, [slow, fast])
	_check("60 and 120 Hz jump equally high", absf(slow[1] - fast[1]) < 2.0, [slow, fast])
	var spots := []
	for rate in [60, 120]:
		var l := _add(SpaceLevel.new()) as SpaceLevel
		var c := Controls.new()
		for i in rate * 4:
			c.move = Vector2(0.4, 1.0) if i > rate * 3 else Vector2.ZERO
			l.tick(1.0 / rate, c)
		spots.append(l.ship.at)
		l.queue_free()
	_check("60 and 120 Hz fly equally far", spots[0].distance_to(spots[1]) < 5.0, spots)


func _boss_rules() -> void:
	var ant := SpaceAnt.new()
	ant.state = SpaceAnt.State.HOVER
	_check("six wings", ant.wings_left() == 6)
	_check("head is safe with six wings", not ant.hit(6, 50) and ant.head_hp == SpaceAnt.HEAD_HP)
	add_child(ant)
	for i in 5:
		ant.hit(i, 99)
	_check("head is safe with one wing", not ant.hit(6, 50) and ant.head_hp == SpaceAnt.HEAD_HP)
	ant.hit(5, 99)
	_check("head is open without wings", ant.exposed() and ant.hit(6, 1) and ant.head_hp == SpaceAnt.HEAD_HP - 1)
	ant.hit(6, 99)
	_check("a hit head kills it", ant.state == SpaceAnt.State.DYING)
	ant.queue_free()


func _head_hits() -> void:
	var map := StageMap.new()
	for kind in Monster.KINDS:
		var m := Monster.new(kind, map, Vector2(200, 320))
		var low := m.strike(1, 318.0, 1)
		var high := m.strike(1, 320.0 - m.info.tall + 2.0, 1)
		_check("%s: head hits hurt twice as much" % kind, high == 2 and low == (0 if kind == "crab" else 1), [low, high])
		m.free()
	map.free()


func _band_rules() -> void:
	var l := _add(StageLevel.new()) as StageLevel
	for m in l.monsters:
		m.queue_free()
	l.monsters.clear()
	var idle := Controls.new()
	var c := Controls.new()
	for number in [1, 2, 3, 4, 0]:
		c.pick = number
		l.tick(1.0 / 60.0, c)
		_check("can switch to number %d" % number, l.band.order[0] == number)
	_check("nobody is lost when switching", l.band.order.size() == 5 and l.band.order.reduce(func(a, b): return a + b, 0) == 10, l.band.order)
	var seen := {}
	c.pick = -1
	for i in 5:
		c.swap = true
		l.tick(1.0 / 60.0, c)
		seen[l.band.order[0]] = true
	_check("the change button goes through all five", seen.size() == 5, seen.keys())
	# Every member throws their own thing.
	for number in 5:
		l.band.pick(number)
		var hit := Controls.new()
		hit.attack = true
		l._thrown.clear()
		for i in 30:
			l.tick(1.0 / 60.0, hit)
			if l._thrown:
				break
		_check("%s throws a %s" % [BandMember.LIST[number].name, BandMember.LIST[number].throws], l._thrown.size() == 1 and l._thrown[0].kind == BandMember.LIST[number].throws)
		for i in 60:
			l.tick(1.0 / 60.0, idle)
	# The others keep up over jumps and stop on solid ground.
	for k in 1500:
		var go := Robots.stage(l)
		l.tick(1.0 / 60.0, go)
		if k % 250 == 249:
			for i in 90:
				l.tick(1.0 / 60.0, idle)
			for m in l.band.members:
				_check("%s stands on something" % m.info.name, m.on_floor and l.map.floor_between(m.at.x, 9.0, m.at.y, m.at.y + 1.0, false) < INF, m.at)
				_check("%s keeps up" % m.info.name, m.at.distance_to(l.band.body.at) < 260.0, [m.at, l.band.body.at])
	l.queue_free()


func _fall_rules() -> void:
	var l := _add(StageLevel.new()) as StageLevel
	var idle := Controls.new()
	l.band.gather(Vector2(26 * 32, 320))
	l.band.body.at = Vector2(26 * 32, 330)
	l.band._last_floor = Vector2(700, 320)
	for i in 60:
		l.tick(1.0 / 60.0, idle)
	_check("falling into the water costs one heart", l.band.leader().hearts == l.band.leader().info.hearts - 1, l.band.leader().hearts)
	_check("and puts the band back on land", l.band.body.on_floor and absf(l.band.body.at.x - 700.0) < 5.0, l.band.body.at)
	var lost := [false]
	l.failed.connect(func(): lost[0] = true)
	for i in 40:
		l.band.safe = 0.0
		l.band.hurt(1)
		l.tick(1.0 / 60.0, idle)
	_check("the level is lost when all five are out", lost[0])
	l.retry()
	_check("trying again wakes everybody", l.band.members.all(func(m): return m.hearts == m.info.hearts))
	l.queue_free()


## The last fight must never leave the band locked out from its own stage.
## Every hole is marked on both sides, on solid street, with one lamp always lit.
func _hole_rules() -> void:
	var map := StageMap.new()
	add_child(map)
	var row := StageMap.STREET
	for n in StageMap.holes().size():
		var h := StageMap.holes()[n]
		var from := h.x / StageMap.TILE
		var to := h.y / StageMap.TILE
		_check("hole %d is open between two edges" % n, to > from and map.solid(Vector2i(from - 1, row)) and not map.solid(Vector2i(from, row)) and not map.solid(Vector2i(to - 1, row)) and map.solid(Vector2i(to, row)), h)
		var left := map._lamps[n * 2]
		var right := map._lamps[n * 2 + 1]
		_check("hole %d has marks up to both edges" % n, left.position.x + 44 == h.x and right.position.x + 4 == h.y, [left.position, right.position])
		_check("the marks at hole %d lie on street" % n, map.solid(Vector2i(from - 2, row)) and map.solid(Vector2i(to + 1, row)))
		var dark := 0
		for i in 120:
			map.blink(i / 60.0)
			dark += int(left.frame_coords.x + right.frame_coords.x == 0)
		_check("a lamp at hole %d is always lit" % n, dark == 0, dark)
	map.queue_free()


func _arena_rules() -> void:
	var idle := Controls.new()
	for number in 5:
		var l := _add(StageLevel.new()) as StageLevel
		var who: String = BandMember.LIST[number].name
		l.band.pick(number)
		l.band.gather(Vector2(165 * 32, 320))
		l.tick(1.0 / 60.0, idle)
		_check("%s: the fight is closed on both sides" % who, l.phase == StageLevel.Phase.ARENA and l.map.solid(Vector2i(StageMap.GATE, 9)) and l.map.solid(Vector2i(StageMap.BACK, 9)))
		# Pressed against the gate with a slime on top.
		var slime: Monster = l.monsters.filter(func(m): return m.hunts)[0]
		l.band.gather(Vector2(StageMap.GATE * 32 - 10, 320))
		var hit := Controls.new()
		hit.move.x = 1.0
		hit.attack = true
		for i in 60:
			slime.body.at = l.band.body.at
			l.band.safe = 1.0
			l.tick(1.0 / 60.0, hit)
			if slime.hp < slime.info.hp:
				break
		_check("%s can hit a monster at the gate" % who, slime.hp < slime.info.hp)
		for i in 600:
			for m in l.monsters:
				m.hp = 0
				m.queue_free()
			l.monsters.clear()
			l.tick(1.0 / 60.0, idle)
			if l.phase == StageLevel.Phase.OPEN:
				break
		_check("%s: both gates open after the last wave" % who, l.phase == StageLevel.Phase.OPEN and not l.map.solid(Vector2i(StageMap.GATE, 9)) and not l.map.solid(Vector2i(StageMap.BACK, 9)))
		l._on_all_out()
		l.retry()
		_check("%s: an opened gate stays open after a new try" % who, l.phase == StageLevel.Phase.OPEN and not l.map.gate_shut)
		l.band.gather(Vector2(StageMap.CONCERT * 32 + 120, 320))
		for i in 5:
			l.tick(1.0 / 60.0, idle)
		_check("%s gets onto the stage" % who, l.phase == StageLevel.Phase.CONCERT)
		l.queue_free()

# --- Whole levels -----------------------------------------------------------

func _space() -> void:
	var l := _add(SpaceLevel.new()) as SpaceLevel
	var done := [false]
	l.finished.connect(func(): done[0] = true)
	var hits := 0
	var ant_at := 0.0
	while not done[0] and l.time < 260.0:
		var before := l.ship.hearts
		l.tick(1.0 / 60.0, Robots.space(l))
		l.update_camera(1.0 / 60.0)
		if l.ship.hearts < before:
			hits += 1
			l.ship.hearts = maxi(l.ship.hearts, 3)
		if l.boss and ant_at == 0.0:
			ant_at = l.time
	_check("a robot can finish level 1", done[0], [l.time, l.phase])
	print("Level 1: ant after %.0f s, done after %.0f s, %d hits taken, %d points" % [ant_at, l.time, hits, l.score])
	l.queue_free()


## 30 frames a second is the slowest the game supports, so this also tests that.
func _stage(first: int) -> void:
	var l := _add(StageLevel.new()) as StageLevel
	var done := [false]
	l.finished.connect(func(): done[0] = true)
	l.band.pick(first)
	var hits := 0
	var far := 0.0
	var stuck := 0.0
	while not done[0] and l.time < 300.0 and stuck < 30.0:
		var hearts := l.band.leader().hearts
		l.tick(1.0 / 30.0, Robots.stage(l))
		l.update_camera(1.0 / 30.0)
		if l.band.leader().hearts < hearts:
			hits += 1
		l.band.leader().hearts = maxi(l.band.leader().hearts, 3)
		stuck += 1.0 / 30.0
		if l.band.body.at.x > far + 20.0 or l.phase != StageLevel.Phase.PLAY:
			far = maxf(far, l.band.body.at.x)
			stuck = 0.0
	var who: String = BandMember.LIST[first].name
	_check("%s can finish level 2" % who, done[0], ["column", l.band.body.at.x / 32.0, "phase", l.phase, "time", l.time, "monsters", l.fighting()])
	print("Level 2 with %s: done after %.0f s, %d hits taken, %d points" % [who, l.time, hits, l.score])
	l.queue_free()


# --- The whole game, played with fingers ------------------------------------

## Sends a real touch to the window, at a spot given in game pixels.
func _finger(at: Vector2, down: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = get_tree().root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _slide(at: Vector2, index := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = get_tree().root.get_final_transform() * at
	Input.parse_input_event(e)


func _tap(at: Vector2, index := 0) -> void:
	_finger(at, true, index)
	await _frames(3)
	_finger(at, false, index)
	await _frames(2)


## With a mouse, which does not bring out the touch buttons.
func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = get_tree().root.get_final_transform() * at
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _until(done: Callable, frames := 600) -> bool:
	for i in frames:
		if done.call():
			return true
		await get_tree().process_frame
	return false


func _button(main: Main, text: String) -> Vector2:
	for b: Button in main.menu.get_node("Buttons").get_children():
		if b.text == text:
			return b.get_global_rect().get_center()
	_check("there is a button %s" % text, false)
	return Vector2.ZERO


func _game() -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	_check("starts on the title", main.number == 0 and main.menu.visible)
	Settings.best = 0
	main.menu.open(Menu.Page.TITLE)
	var tagline: String = main.menu._line.text
	Settings.best = 1234
	main.menu.open(Menu.Page.TITLE)
	_check("the tagline shows with and without a record", tagline == "SPACE FARMER" and main.menu._line.text == "SPACE FARMER\nBEST 001234", main.menu._line.text)
	await _tap(_button(main, "PLAY"))
	_check("PLAY starts level 1", await _until(func(): return main.number == 1 and main._dim == 0.0))
	_check("touch controls are shown", main.touch.visible)
	# Lose the ship, and try again.
	var lost := main.level as SpaceLevel
	await _until(func(): return lost.phase == SpaceLevel.Phase.FLY)
	for i in Ship.MAX_HEARTS:
		lost.ship.safe = 0.0
		lost.ship.hit()
	lost.score += 100
	_check("losing the ship asks for another try", await _until(func(): return main.menu.visible and main.menu.page == Menu.Page.LOST))
	await _frames(5)
	await _tap(_button(main, "TRY AGAIN"))
	_check("TRY AGAIN starts level 1 over", await _until(func(): return not main.menu.visible and main._dim == 0.0) and main.level != lost and main.number == 1)
	_check("without the points from the lost try", main.level.score == 0, main.level.score)
	var space := main.level as SpaceLevel
	_check("the ship flies in", await _until(func(): return space.phase == SpaceLevel.Phase.FLY))
	# Stick with one finger, fire with another at the same time.
	var before := space.ship.at
	_finger(Vector2(100, 250), true, 0)
	_slide(Vector2(130, 290), 0)
	_finger(main.touch.size + Vector2(-48, -56), true, 1)
	await _frames(20)
	_check("the stick steers the ship", space.ship.at.x > before.x + 15.0 and space.ship.at.y > before.y + 15.0, [before, space.ship.at])
	_check("the fire button shoots", space._shots.size() > 1, space._shots.size())
	_finger(Vector2(130, 290), false, 0)
	_finger(main.touch.size + Vector2(-48, -56), false, 1)
	await _frames(80)
	before = space.ship.at
	await _frames(20)
	_check("letting go stops the ship and the shots", before.distance_to(space.ship.at) < 1.0 and space._shots.is_empty(), [before, space.ship.at, space._shots.size()])
	# Pause and continue.
	await _tap(main.hud.global_position + Vector2(main.hud.size.x - 20, 18))
	_check("the pause button pauses", main.menu.visible and main.menu.page == Menu.Page.PAUSE)
	var then := space.time
	await _frames(20)
	_check("nothing moves while paused", space.time == then)
	await _tap(_button(main, "CONTINUE"))
	await _frames(5)
	_check("CONTINUE goes on", not main.menu.visible and space.time > then)
	# In a browser the phone can be held upright.
	var root := get_tree().root
	var flat := root.size
	root.size = Vector2i(1179, 2100)
	await _frames(5)
	_check("an upright phone is asked to turn", main.turn.visible and main.menu.page == Menu.Page.PAUSE and main.menu.visible)
	_check("the notice covers everything", main.turn.size == Vector2(root.content_scale_size) and root.content_scale_size == Vector2i(196, 350), [main.turn.size, root.content_scale_size])
	then = space.time
	await _frames(20)
	_check("nothing moves while upright", space.time == then)
	root.size = flat
	await _frames(5)
	_check("turning back removes the notice", not main.turn.visible and main.menu.visible)
	await _tap(_button(main, "CONTINUE"))
	await _frames(5)
	_check("and the game goes on", not main.menu.visible and space.time > then)
	# A tall window on a computer: large pixels, with the picture in the middle.
	main.touch.wanted = false
	root.size = Vector2i(1043, 1262)
	await _frames(5)
	_check("a tall window is filled in width", root.content_scale_size == Vector2i(521, 631) and main.screen.size == Vector2i(523, 391), [root.content_scale_size, main.screen.size])
	_check("with the picture in the middle", main.picture.position.y == 120.0 and main.hud.global_position == Vector2(0, 120) and main.hud.size == Vector2(521, 391), [main.picture.position, main.hud.global_position, main.hud.size])
	await _click(main.hud.global_position + Vector2(main.hud.size.x - 20, 18))
	_check("the pause button is where it is drawn", main.menu.visible and main.menu.page == Menu.Page.PAUSE and not main.turn.visible)
	await _frames(5)
	await _click(_button(main, "CONTINUE"))
	await _frames(5)
	_check("and so are the menu's", not main.menu.visible)
	main.touch.wanted = true
	root.size = flat
	await _frames(5)
	# Win level 1.
	space.start_at_boss()
	_check("the ant comes", await _until(func(): return space.boss != null))
	for i in 6:
		space.boss.state = SpaceAnt.State.HOVER
		space.boss.hit(i, 99)
	space.boss.hit(6, 99)
	_check("level 2 follows the space ant", await _until(func(): return main.number == 2 and main._dim == 0.0, 1500))
	_check("it begins with the ship landing, without buttons", main.arriving() and not main.touch.visible and main.hud._shown == 0.0)
	var points := main.total
	_check("the score is carried over", points >= 5000 and main.level.score == points, [points, main.level.score])
	# Start over from the pause menu.
	var first := main.level
	first.score += 100
	main.pause()
	await _frames(5)
	await _tap(_button(main, "START OVER"))
	_check("START OVER starts level 2 over", await _until(func(): return not main.menu.visible and main._dim == 0.0) and main.level != first and main.number == 2)
	_check("with the points from level 1", main.level.score == points, main.level.score)
	var stage := main.level as StageLevel
	await _until(func(): return stage.time > 0.5)
	_check("the ship lands again", main.arriving())
	await _tap(main.hud.global_position + Vector2(main.hud.size.x - 20, 18))
	_check("the pause button pauses the landing", main.menu.visible and main.arriving())
	var landing := stage._arrival.clock
	await _frames(20)
	_check("and it stands still", stage._arrival.clock == landing)
	await _tap(_button(main, "CONTINUE"))
	await _frames(5)
	_check("CONTINUE does not skip it", not main.menu.visible and main.arriving() and stage._arrival.clock > landing)
	await _tap(Vector2(300, 200))
	await _frames(2)
	_check("a tap skips the landing", not main.arriving() and main.touch.visible and main.hud._shown > 0.0)
	# The five and their buttons.
	await _tap(main.hud.global_position + Vector2(6 + 2 * 40 + 17, 20))
	_check("tapping a portrait picks that one", stage.band.order[0] == 2, stage.band.order)
	await _tap(main.touch.size + Vector2(-56, -122))
	_check("the change button changes", stage.band.order[0] != 2, stage.band.order)
	await _frames(20)
	_finger(main.touch.size + Vector2(-44, -52), true, 1)
	_check("the jump button jumps", await _until(func(): return not stage.band.body.on_floor, 20))
	_finger(main.touch.size + Vector2(-44, -52), false, 1)
	_check("and it lands again", await _until(func(): return stage.band.body.on_floor, 120))
	_finger(main.touch.size + Vector2(-110, -38), true, 1)
	_check("the attack button throws", await _until(func(): return not stage._thrown.is_empty(), 60))
	_finger(main.touch.size + Vector2(-110, -38), false, 1)
	# Lose, and try again.
	for i in 40:
		stage.band.safe = 0.0
		if stage.phase != StageLevel.Phase.LOST:
			stage.band.hurt(1)
		await _frames(1)
	_check("losing asks for another try", await _until(func(): return main.menu.visible and main.menu.page == Menu.Page.LOST))
	await _frames(5)
	await _tap(_button(main, "TRY AGAIN"))
	_check("TRY AGAIN goes on in the same level", await _until(func(): return not main.menu.visible and main._dim == 0.0) and main.level == stage)
	_check("with everybody awake", stage.band.members.all(func(m): return m.awake()))
	# The last fight is won: on to the concert, and that is the end.
	stage.phase = StageLevel.Phase.OPEN
	stage.map.gate_shut = false
	stage.band.gather(Vector2(StageMap.CONCERT * 32 + 120, StageMap.FLOOR_Y))
	# The end, and back to the title.
	_check("the end is shown", await _until(func(): return main.menu.visible and main.menu.page == Menu.Page.END, 1500))
	_check("without the status bar", not main.hud.visible)
	var played := stage._playing
	await _frames(20)
	_check("the band plays on behind the end", main.level == stage and stage._playing > played)
	await _frames(5)
	await _tap(_button(main, "TITLE"))
	_check("TITLE goes back", await _until(func(): return main.number == 0 and main._dim == 0.0))
	main.queue_free()
	await _frames(2)

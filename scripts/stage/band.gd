class_name Band
extends Node2D
## The five of them. The player steers the one in front; the others run along the same
## path a moment later, so they make every jump the leader made.

signal threw(member: BandMember, from: Vector2)
signal swapped
signal fainted(member: BandMember)
signal all_out
signal fell_in(at: Vector2)

const GRAVITY := 1000.0
## Seconds of path between one member and the next.
const GAP := 0.21
const COYOTE := 0.09
const BUFFER := 0.12
const SAFE_SECONDS := 1.3
const HOVER_SECONDS := 1.0
const HOVER_FALL := 34.0

var members: Array[BandMember] = []
## Who walks where: the first one leads.
var order: Array[int] = [0, 1, 2, 3, 4]
var body: Body
var safe := 0.0
## The level turns this off for the concert.
var steered := true

var _path: Array[Dictionary] = []
## Path time each member has reached.
var _reached: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _facing := 1
var _coyote := 0.0
var _buffer := 0.0
var _stunned := 0.0
var _dropping := 0.0
var _hover := 0.0
var _last_floor := Vector2.ZERO


func setup(map: StageMap, feet: Vector2) -> void:
	body = Body.new(map, feet, 9.0, 54.0)
	for i in BandMember.LIST.size():
		var m := BandMember.new(i)
		members.append(m)
		add_child(m)
	gather(feet)


func leader() -> BandMember:
	return members[order[0]]


func facing() -> int:
	return _facing


## Puts everybody in one place, in line behind the leader.
func gather(feet: Vector2) -> void:
	body.at = feet
	body.vel = Vector2.ZERO
	_last_floor = feet
	_path.clear()
	# As if they had just walked here, as far back as the floor is level.
	var steps := 0
	while steps < 34:
		var back := feet - Vector2((steps + 1) * 4 * _facing, 0)
		if body.map.floor_between(back.x, 9.0, back.y, back.y + 0.5, false) == INF or body.map.blocked(back, 9.0, 54.0):
			break
		steps += 1
	for k in steps + 1:
		_path.append({"t": k * 0.0262, "at": feet - Vector2((steps - k) * 4 * _facing, 0), "floor": true, "up": false, "facing": _facing})
	var line := 0
	for i in members.size():
		var number := order[i]
		if not members[number].awake():
			continue
		_reached[number] = maxf(0.0, _path[-1].t - line * GAP)
		members[number].at = _sample(_reached[number]).at
		members[number].facing = _facing
		members[number].slide = Vector2.ZERO
		line += 1
	_stack()


func wake_all() -> void:
	for m in members:
		m.hearts = m.info.hearts
	for i in members.size():
		if members[i].at.distance_to(body.at) > 200.0:
			members[i].at = body.at
	_catch_up()


## Those who slept join at the end of the path.
func _catch_up() -> void:
	for i in members.size():
		_reached[i] = maxf(_reached[i], _path[0].t)


# --- The one in front -------------------------------------------------------

func tick(delta: float, input: Controls) -> void:
	safe = maxf(0.0, safe - delta)
	_stunned = maxf(0.0, _stunned - delta)
	_dropping = maxf(0.0, _dropping - delta)
	if input.pick >= 0:
		pick(input.pick)
	elif input.swap:
		_next()
	var m := leader()
	var before := body.at
	_steer(delta, input, m)
	_remember(delta, before)
	# Falling in on the last heart has put somebody else in front by now.
	m = leader()
	m.at = body.at
	m.facing = _facing
	m.set_air(body.on_floor, body.vel.y < 0.0)
	if m.awake() and m.can_attack() and input.attack and steered and _stunned <= 0.0:
		m.start_attack()
	if m.animate(delta, body.at.x - before.x):
		threw.emit(m, body.at + Vector2(_facing * 16, -44))
	m.visible = safe <= 0.0 or fmod(safe, 0.16) < 0.1 or _stunned > 0.0
	# For all of them, so that nobody is left white, whoever leads.
	for one in members:
		Level.flash(one, one == m and one.awake() and safe > SAFE_SECONDS - 0.08)
	_follow(delta)


func _steer(delta: float, input: Controls, m: BandMember) -> void:
	var wish := input.move.x if steered else 0.0
	if absf(wish) < 0.25:
		wish = 0.0
	if _stunned <= 0.0:
		var top: float = m.info.speed
		var grip := 1500.0 if body.on_floor else 900.0
		var goal := signf(wish) * top * clampf(absf(wish) * 1.3, 0.0, 1.0)
		body.vel.x = move_toward(body.vel.x, goal, grip * delta)
		if wish != 0.0 and not m.attacking():
			_facing = int(signf(wish))
	_coyote = COYOTE if body.on_floor else maxf(0.0, _coyote - delta)
	_buffer = BUFFER if input.jump and steered else maxf(0.0, _buffer - delta)
	if _buffer > 0.0 and _coyote > 0.0 and _stunned <= 0.0:
		_buffer = 0.0
		_coyote = 0.0
		if input.move.y > 0.6 and body.on_floor and _over_walkway():
			_dropping = 0.2
		else:
			body.vel.y = -m.info.jump
			_hover = HOVER_SECONDS
			Sound.play("jump")
	if input.move.y > 0.85 and absf(wish) < 0.3 and body.on_floor and _over_walkway():
		_dropping = 0.2
	var gravity := GRAVITY
	if body.vel.y < 0.0 and not input.jump_held and _stunned <= 0.0:
		# Let go early for a lower jump.
		gravity *= 2.2
	body.move(delta, gravity, _dropping > 0.0)
	if m.info.id == "keyboardist" and input.jump_held and body.vel.y > HOVER_FALL and _hover > 0.0:
		# The big ruff works like a parachute for a while.
		_hover -= delta
		body.vel.y = HOVER_FALL
	if body.on_floor:
		_hover = HOVER_SECONDS
		if _dropping <= 0.0 and _is_safe(body.at):
			_last_floor = body.at
	if body.at.y > StageMap.FLOOR_Y + 70.0:
		_fall_in()


func hovering() -> bool:
	return leader().info.id == "keyboardist" and not body.on_floor and is_equal_approx(body.vel.y, HOVER_FALL)


func _over_walkway() -> bool:
	return body.map.floor_between(body.at.x, body.half, body.at.y, body.at.y + 0.5, true) == INF


## Solid street under both sides, so nobody returns to the very edge of a hole.
func _is_safe(feet: Vector2) -> bool:
	for side in [-24.0, 24.0]:
		if body.map.floor_between(feet.x + side, 2.0, feet.y, feet.y + 0.5, false) == INF:
			return false
	return true


func _fall_in() -> void:
	fell_in.emit(Vector2(body.at.x, StageMap.FLOOR_Y + 26))
	var back := _last_floor
	safe = 0.0
	hurt(0)
	body.vel = Vector2.ZERO
	gather(back)


# --- Health -----------------------------------------------------------------

## "from" is -1 or 1, the side the hit came from. 0 gives no push.
func hurt(from: int) -> void:
	if safe > 0.0 or not steered:
		return
	var m := leader()
	m.hearts -= 1
	m.stop_attack()
	m.hurt = 0.35
	safe = SAFE_SECONDS
	_stunned = 0.28
	if from != 0:
		body.vel = Vector2(-from * 170.0, -210.0)
	Sound.play("hurt")
	if m.hearts > 0:
		return
	Sound.play("faint", 0.0)
	fainted.emit(m)
	for i in range(1, order.size()):
		if members[order[i]].awake():
			_change(i)
			return
	all_out.emit()


func heal() -> void:
	leader().hearts = mini(leader().info.hearts, leader().hearts + 1)


# --- Changing places --------------------------------------------------------

func pick(number: int) -> void:
	var place := order.find(number)
	if place > 0 and members[number].awake() and steered:
		_change(place)


func _next() -> void:
	for i in range(1, order.size()):
		if members[order[i]].awake() and steered:
			_change(i)
			return


## The new one runs up to the front while the old one drops back into the line. Everyone
## else keeps their place, except that a plain "next" goes around in a circle.
func _change(place: int) -> void:
	var old := order[0]
	var new_one := order[place]
	members[old].stop_attack()
	var from := members[new_one].at
	order.remove_at(place)
	order.remove_at(0)
	order.push_front(new_one)
	order.push_back(old)
	members[new_one].slide = (from - body.at).limit_length(90.0)
	members[new_one].at = body.at
	members[old].visible = true
	Level.flash(members[old], false)
	if members[old].awake():
		var line: int = members.reduce(func(n: int, m: BandMember): return n + int(m.awake()), 0) - 1
		_reached[old] = _resting_place(_path[-1].t - line * GAP, -INF)
		members[old].at = _sample(_reached[old]).at
		members[old].slide = (body.at - members[old].at).limit_length(90.0)
	else:
		# Sits down where the floor is.
		var ground := body.map.floor_between(body.at.x, 9.0, body.at.y, body.at.y + 400.0, false)
		members[old].at = Vector2(body.at.x, ground) if ground < INF else _last_floor
		members[old].set_air(true, false)
	_stack()
	Sound.play("swap", 0.0)
	swapped.emit()


## The leader is drawn in front of the others.
func _stack() -> void:
	for i in range(order.size()):
		move_child(members[order[i]], order.size() - 1 - i)


# --- The ones behind --------------------------------------------------------

## Saves the leader's path, but only while they move.
func _remember(delta: float, before: Vector2) -> void:
	if body.at.distance_squared_to(before) < 0.0025 and body.on_floor:
		return
	_path.append({"t": _path[-1].t + delta, "at": body.at, "floor": body.on_floor, "up": body.vel.y < 0.0, "facing": _facing})
	var oldest: float = _path[-1].t - 3.0
	for i in range(1, order.size()):
		if members[order[i]].awake():
			oldest = minf(oldest, _reached[order[i]])
	while _path.size() > 2 and _path[1].t < oldest:
		_path.pop_front()


func _follow(delta: float) -> void:
	var line := 0
	for i in range(1, order.size()):
		var number := order[i]
		var m := members[number]
		var before := m.at.x
		if not m.awake():
			# Stays behind, sitting on the ground, until the next jukebox.
			m.animate(delta, 0.0)
			continue
		line += 1
		var goal := _resting_place(_path[-1].t - line * GAP, _reached[number])
		var lag := goal - _reached[number]
		if lag > 0.0:
			_reached[number] = minf(goal, _reached[number] + delta * clampf(lag / 0.2, 1.0, 2.2))
		var here := _sample(_reached[number])
		m.at = here.at
		m.facing = here.facing
		m.set_air(here.floor, here.up)
		m.animate(delta, m.at.x - before)


## Nobody stops in the air: wait on the near side of a jump, or finish it once begun.
func _resting_place(wanted: float, reached: float) -> float:
	var i := _index(wanted)
	if _path[i].floor:
		return maxf(wanted, reached)
	var back := i
	while back > 0 and not _path[back].floor:
		back -= 1
	if _path[back].floor and _path[back].t >= reached - 0.0001:
		return _path[back].t
	while i < _path.size() - 1 and not _path[i].floor:
		i += 1
	return maxf(_path[i].t, reached)


func _index(t: float) -> int:
	var low := 0
	var high := _path.size() - 1
	while low < high:
		var mid := (low + high + 1) / 2
		if _path[mid].t <= t:
			low = mid
		else:
			high = mid - 1
	return low


func _sample(t: float) -> Dictionary:
	var i := _index(t)
	var a := _path[i]
	if i == _path.size() - 1 or t <= a.t:
		return a
	var b := _path[i + 1]
	var between: Vector2 = (a.at as Vector2).lerp(b.at, (t - a.t) / maxf(b.t - a.t, 0.0001))
	return {"at": between, "floor": a.floor and b.floor, "up": b.up, "facing": b.facing}


# --- Arrival and concert ----------------------------------------------------

## Everybody walks in line towards their places, which are still "left" pixels away.
func walk_in(delta: float, places: Array[float], left: float) -> void:
	for i in members.size():
		var m := members[i]
		var before := m.at.x
		m.at = Vector2(places[i] - left, body.at.y)
		m.facing = 1
		m.set_air(true, false)
		m.animate(delta, m.at.x - before if m.visible_in_scene else 0.0)
		m.visible_in_scene = m.at.x > -48.0
		m.visible = m.visible_in_scene


## Walks everybody to their own spot on the stage. Returns true once they all play.
func take_places(delta: float, spots: Array[float]) -> bool:
	var ready_ := true
	for i in members.size():
		var m := members[i]
		m.visible = true
		Level.flash(m, false)
		m.hearts = maxi(m.hearts, 1)
		m.at.x = maxf(m.at.x, spots[i] - 420.0)
		var before := m.at.x
		m.at.y = StageMap.FLOOR_Y
		m.set_air(true, false)
		m.at.x = move_toward(m.at.x, spots[i], 130.0 * delta)
		if absf(m.at.x - spots[i]) > 0.5:
			m.facing = int(signf(spots[i] - m.at.x))
			ready_ = false
		else:
			m.facing = 1 if i % 2 == 0 else -1
			m.playing = true
		m.animate(delta, m.at.x - before)
	return ready_

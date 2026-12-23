class_name Boarding
extends Node2D
## The little scene on the start screen: the band walks in along a landing dock, hops into
## the ship one after the other, and flies off. After a while the ship dashes away and the
## next dock drifts in with an empty ship, so the scene starts again.

enum State { DOCKED, LEAVING, FLYING, AWAY, ARRIVING }

const DOCK_ART := preload("res://assets/space/dock.png")
const SHIP_ART := preload("res://assets/space/ship_boarding.png")
const BAND_ART := preload("res://assets/band/mini.png")

## Where the ship stands, and where it flies afterwards.
const PARKED := Vector2(250, 236)
const CRUISE := Vector2(150, 236)
## The deck lies this far below the ship's middle.
const DECK := 24.0
const DOCK_X := -20.0
const DOCK_WIDE := 340.0
const WALK_SPEED := 58.0
const WALK_STEP := 0.09
const GAP := 34.0
const FIRST_X := -16.0
const HOP_X := PARKED.x - 50.0
const HOP_SECONDS := 0.45
const HOP_HIGH := 38.0
## Where the feet end up: on the cabin floor, below the hatch in the roof.
const CABIN := PARKED + Vector2(-2, 6)
## One round takes the sky half a turn, so the far stations never hang behind the dock.
const FLY_SECONDS := 19.0
## The sky moves this slowly while the ship is parked.
const SLOW := 0.4

var state := State.DOCKED
var aboard := 0
## How fast the sky goes by, from SLOW to 1.
var pace := SLOW
var walkers: Array[Sprite2D] = []

var _t := 0.0
var _clock := 0.0
var _dock_x := DOCK_X
var _dock_speed := 0.0
var _dock := Sprite2D.new()
var _parked := Sprite2D.new()


func _init() -> void:
	_dock.texture = DOCK_ART
	_dock.vframes = 2
	_dock.centered = false
	add_child(_dock)
	_parked.texture = SHIP_ART
	_parked.hframes = 6
	_parked.vframes = 2
	_parked.centered = false
	_parked.offset = Vector2(-42, -38)
	_parked.z_index = 1
	add_child(_parked)
	for i in BandMember.LIST.size():
		var s := Sprite2D.new()
		s.texture = BAND_ART
		s.hframes = 8
		s.vframes = BandMember.LIST.size()
		s.centered = false
		s.offset = Vector2(-11, -26)
		add_child(s)
		walkers.append(s)
	_walk()


## Moves everything, the flying ship included.
func tick(delta: float, ship: Ship, wide: float) -> void:
	_t += delta
	_clock += delta
	match state:
		State.DOCKED:
			pace = move_toward(pace, SLOW, delta)
			_walk()
			if aboard == walkers.size() and _t > _all_in() + 0.5:
				_go(State.LEAVING)
				ship.at = PARKED
		State.LEAVING:
			# Up first, then the dock is left behind.
			ship.vel = Vector2(0, -80) if _t < 0.7 else Vector2.ZERO
			ship.at.y = PARKED.y - 22.0 * smoothstep(0.0, 0.9, _t)
			if _t > 0.6:
				pace = move_toward(pace, 1.0, delta * 0.7)
				_dock_speed += 210.0 * delta
				_dock_x -= _dock_speed * delta
			if _dock_x < -DOCK_WIDE - 10.0:
				_go(State.FLYING)
		State.FLYING:
			pace = move_toward(pace, 1.0, delta)
			ship.at.x = move_toward(ship.at.x, CRUISE.x, delta * 32.0)
			ship.at.y = move_toward(ship.at.y, CRUISE.y + sin(_t * 1.3) * 12.0, delta * 30.0)
			if _t > FLY_SECONDS:
				_go(State.AWAY)
		State.AWAY:
			ship.at.x += (30.0 + _t * 420.0) * delta
			if ship.at.x > wide + 60.0:
				_go(State.ARRIVING)
				aboard = 0
		State.ARRIVING:
			pace = move_toward(pace, SLOW, delta * 0.4)
			var left := 1.0 - minf(_t / 2.6, 1.0)
			_dock_x = lerpf(DOCK_X, wide + 10.0, left * left * left)
			if _t >= 2.6:
				_dock_x = DOCK_X
				_dock_speed = 0.0
				_go(State.DOCKED)
				_walk()
	_show(ship)


func _go(next: State) -> void:
	state = next
	_t = 0.0


## When the last one has landed in the ship.
func _all_in() -> float:
	return _hop_time(walkers.size() - 1) + HOP_SECONDS


func _hop_time(i: int) -> float:
	return (HOP_X - FIRST_X + i * GAP) / WALK_SPEED


## Everybody's place follows from the clock alone, so it is the same at any frame rate.
func _walk() -> void:
	aboard = 0
	for i in walkers.size():
		var s := walkers[i]
		var hop := (_t - _hop_time(i)) / HOP_SECONDS
		s.visible = hop < 1.0
		if hop >= 1.0:
			aboard += 1
		elif hop >= 0.0:
			var from := Vector2(HOP_X, PARKED.y + DECK)
			s.position = (from.lerp(CABIN, hop) - Vector2(0, 4.0 * HOP_HIGH * hop * (1.0 - hop))).round()
			s.frame_coords = Vector2i(6, i)
			# On the way down they sink through the roof, behind the hull.
			s.z_index = 0 if hop > 0.55 else 2
		else:
			s.position = Vector2(FIRST_X - i * GAP + _t * WALK_SPEED, PARKED.y + DECK).round()
			s.frame_coords = Vector2i(int(_t / WALK_STEP + i * 2) % 6, i)


func _show(ship: Ship) -> void:
	var docked := state in [State.DOCKED, State.ARRIVING]
	ship.visible = not docked
	ship.position = ship.at.round()
	_parked.visible = docked
	_dock.visible = state not in [State.FLYING, State.AWAY]
	_dock.position = Vector2(roundf(_dock_x), PARKED.y + DECK)
	_dock.frame = int(_clock / 0.4) % 2
	# The ship gives way a little when somebody lands in it.
	var landed := _t - _hop_time(aboard - 1) - HOP_SECONDS if aboard > 0 else 1.0
	_parked.position = Vector2(roundf(PARKED.x + _dock_x - DOCK_X), PARKED.y + (1.0 if landed < 0.12 else 0.0))
	_parked.frame_coords = Vector2i(aboard, 1 if fmod(_clock, 3.1) < 0.14 else 0)
	if state != State.DOCKED:
		for s in walkers:
			s.visible = false
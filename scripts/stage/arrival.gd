class_name Arrival
extends Node2D
## How level 2 begins: the ship lands on a dock behind the street, and the band climbs out
## in miniature and walks off to the left. StageLevel then lets them walk in again in
## front, at full size. Afterwards the ship just stands there.
## Every place follows from the clock alone, so it is the same at any frame rate.

const DOCK_ART := preload("res://assets/space/dock.png")
const FLYING_ART := preload("res://assets/space/ship.png")
const PARKED_ART := preload("res://assets/space/ship_leaving.png")
const BAND_ART := preload("res://assets/band/mini_left.png")

## Low enough for the small ones to pass below the glow of the street lamp.
const DECK := 252.0
## The dock moves by a little slower than the street in front of it.
const FOLLOW := 0.7
const DOCK_X := 20.0
const PARKED := Vector2(290, DECK - 24.0)
const HOVER := PARKED - Vector2(0, 34)
const FROM := Vector2(-60, 112)

const FLY_SECONDS := 2.2
const SINK_SECONDS := 0.8
## The first one hops out a moment after the landing.
const OUT := FLY_SECONDS + SINK_SECONDS + 0.4
const GAP := 0.42
const HOP_SECONDS := 0.45
const HOP_HIGH := 38.0
const CABIN := PARKED + Vector2(-2, 6)
const HOP_X := PARKED.x - 50.0
const WALK_SPEED := 84.0
const WALK_STEP := 0.07
## The guitarist comes back in front at this time.
const BACK := OUT + 4.4

## Seconds since the ship came into view, or INF when it has been there all along.
var clock := INF

var _blink := 0.0
var _dock := Sprite2D.new()
var _dock_end := Sprite2D.new()
var _flying := Sprite2D.new()
var _parked := Sprite2D.new()
var _walkers: Array[Sprite2D] = []
var _effects := Effects.new()
## Those on their way up through the roof are behind the hull, the others in front of it.
var _behind := Node2D.new()
var _front := Node2D.new()


func _init() -> void:
	for d in [_dock, _dock_end]:
		d.texture = DOCK_ART
		d.vframes = 2
		d.centered = false
		add_child(d)
	_dock.position = Vector2(DOCK_X, DECK)
	# The beams repeat every 40 pixels, so one more piece takes the dock past the edge.
	_dock_end.vframes = 1
	_dock_end.region_enabled = true
	_dock_end.position = Vector2(DOCK_X - 40.0, DECK)
	add_child(_behind)
	for s in [_parked, _flying]:
		s.centered = false
		s.offset = Vector2(-42, -38)
		add_child(s)
	add_child(_front)
	_parked.texture = PARKED_ART
	_parked.hframes = 6
	_parked.vframes = 2
	_flying.texture = FLYING_ART
	_flying.hframes = 4
	_flying.vframes = 5
	for i in BandMember.LIST.size():
		var s := Sprite2D.new()
		s.texture = BAND_ART
		s.hframes = 8
		s.vframes = BandMember.LIST.size()
		s.centered = false
		s.offset = Vector2(-13, -26)
		_behind.add_child(s)
		_walkers.append(s)
	add_child(_effects)
	_show()


func tick(delta: float) -> void:
	var before := clock
	clock += delta
	_blink += delta
	if _passed(before, FLY_SECONDS + SINK_SECONDS):
		Sound.play("drum")
		for side in [-1, 1]:
			_effects.sparks(PARKED + Vector2(side * 16, 23), 9, Palette.ASH, 45.0, 0.0, Vector2(side * 55, -12))
	for i in _walkers.size():
		if _passed(before, OUT + i * GAP):
			Sound.play("jump")
	_effects.tick(delta)
	_show()


func _passed(before: float, moment: float) -> bool:
	return before < moment and clock >= moment


## How many have climbed out.
func out() -> int:
	return clampi(floori((clock - OUT) / GAP) + 1, 0, _walkers.size()) if clock < INF else _walkers.size()


## True when the last miniature has left the screen.
func empty() -> bool:
	return _walkers.all(func(s): return not s.visible) and out() == _walkers.size()


func _show() -> void:
	var beat := int(_blink / 0.4) % 2
	_dock.frame = beat
	_dock_end.region_rect = Rect2(0, beat * DOCK_ART.get_height() / 2.0, 40, DOCK_ART.get_height() / 2.0)
	_flying.visible = clock < FLY_SECONDS
	_parked.visible = not _flying.visible
	if _flying.visible:
		# Fast at first, then slower and slower until it hangs above the dock.
		var u := clock / FLY_SECONDS
		var place := Vector2(lerpf(FROM.x, HOVER.x, 1.0 - (1.0 - u) * (1.0 - u)), lerpf(FROM.y, HOVER.y, smoothstep(0.0, 1.0, u)))
		_flying.position = place.round()
		# Nose down on the way in, level, and nose up to brake.
		_flying.frame_coords = Vector2i(int(_blink / 0.06) % 4, 2 if u < 0.45 else 0 if u < 0.7 else 1)
	else:
		var landed := clock - FLY_SECONDS - SINK_SECONDS
		var y := lerpf(HOVER.y, PARKED.y, smoothstep(0.0, 1.0, (clock - FLY_SECONDS) / SINK_SECONDS)) if landed < 0.0 else PARKED.y
		# The legs give way a little.
		_parked.position = Vector2(PARKED.x, y + (1.0 if landed >= 0.0 and landed < 0.12 else 0.0)).round()
		_parked.frame_coords = Vector2i(out(), 1 if fmod(_blink, 3.1) < 0.14 else 0)
	for i in _walkers.size():
		_walk(_walkers[i], i)


func _walk(s: Sprite2D, i: int) -> void:
	var t := clock - OUT - i * GAP
	s.visible = t >= 0.0 and clock < INF
	if not s.visible:
		return
	var hop := t / HOP_SECONDS
	if hop < 1.0:
		s.position = (CABIN.lerp(Vector2(HOP_X, DECK), hop) - Vector2(0, 4.0 * HOP_HIGH * hop * (1.0 - hop))).round()
		s.frame_coords = Vector2i(6, i)
		# On the way up they come through the roof, from behind the hull.
		_put(s, _behind if hop < 0.45 else _front)
		return
	s.position = Vector2(HOP_X - (t - HOP_SECONDS) * WALK_SPEED, DECK).round()
	s.frame_coords = Vector2i(int(t / WALK_STEP + i * 2) % 6, i)
	_put(s, _front)
	s.visible = s.position.x > -14.0


func _put(s: Sprite2D, layer: Node2D) -> void:
	if s.get_parent() != layer:
		s.get_parent().remove_child(s)
		layer.add_child(s)

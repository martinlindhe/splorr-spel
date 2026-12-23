class_name SpaceAnt
extends Node2D
## The boss of the first level: a hovering space ant that spits acid. Its head cannot
## be hurt until all six wings are shot off.

signal spat(from: Vector2, count: int, spread: float)
signal wing_lost(at: Vector2, left: int)
signal beaten

enum State { ENTER, HOVER, CHARGE, SPIT, LUNGE, DYING }

const WING_HP := 11
const HEAD_HP := 36
const ACID_SPEED := 145.0
const WING_RADIUS := 19.0
const HEAD_RADIUS := 25.0
## Head joint and head middle, seen from the chest.
const NECK := Vector2(-46, -4)
const HEAD := Vector2(-66, -2)
const MOUTH := Vector2(-92, 18)
const DEATH_SECONDS := 2.6

var at := Vector2(900, 180)
var wings: Array[int] = []
var head_hp := HEAD_HP
var state := State.ENTER

var _age := 0.0
var _clock := 0.0
var _sway := 0.0
var _spits := 0
var _wing_sprites: Array[Sprite2D] = []
var _wing_white: Array[float] = []
var _head_white := 0.0
var _body := Sprite2D.new()
var _head := Sprite2D.new()
var _falling: Array[Dictionary] = []


func _init() -> void:
	for i in 6:
		var w := Sprite2D.new()
		w.texture = preload("res://assets/foes/ant_wings.png")
		w.hframes = 4
		w.vframes = 6
		add_child(w)
		_wing_sprites.append(w)
		_wing_white.append(0.0)
		wings.append(WING_HP)
	_body.texture = preload("res://assets/foes/ant_body.png")
	_body.hframes = 4
	_body.centered = false
	_body.offset = Vector2(-70, -62)
	add_child(_body)
	_head.texture = preload("res://assets/foes/ant_head.png")
	_head.hframes = 8
	_head.centered = false
	_head.offset = Vector2(-94, -70)
	add_child(_head)


func wings_left() -> int:
	return wings.reduce(func(n: int, hp: int): return n + int(hp > 0), 0)


func exposed() -> bool:
	return wings_left() == 0


func tick(delta: float, width: float) -> void:
	_age += delta
	_clock += delta
	_head_white = maxf(0.0, _head_white - delta)
	var lost := 6 - wings_left()
	var home := Vector2(width - 118.0, 176.0)
	# Fewer wings: it sinks a little and wobbles more.
	_sway += delta * (0.9 + lost * 0.13)
	var hover := home + Vector2(sin(_sway * 1.7) * (6.0 + lost * 2.0), sin(_sway) * (52.0 + lost * 4.0) + lost * 2.0)
	match state:
		State.ENTER:
			at = at.move_toward(hover, 110.0 * delta)
			if at.distance_to(hover) < 4.0:
				_go(State.HOVER)
		State.HOVER:
			at = at.move_toward(hover, 170.0 * delta)
			if _clock > maxf(1.0, 2.2 - lost * 0.2):
				_go(State.LUNGE if lost >= 3 and _spits % 4 == 3 else State.CHARGE)
		State.CHARGE:
			at = at.move_toward(hover, 60.0 * delta)
			if _clock > 0.5:
				_go(State.SPIT)
				_spits += 1
				spat.emit(at + MOUTH, 5 if lost == 6 else 1 + (lost + 1) / 2, 0.2 if lost < 6 else 0.26)
		State.SPIT:
			if _clock > 0.35:
				_go(State.HOVER)
		State.LUNGE:
			# A short charge at the ship, and back again.
			var t := _clock / 1.5
			at = at.move_toward(hover + Vector2(-sin(minf(t, 1.0) * PI) * 210.0, 0), 420.0 * delta)
			if t >= 1.0:
				_spits += 1
				_go(State.HOVER)
		State.DYING:
			at += Vector2(-14.0, 26.0 + _clock * 30.0) * delta
			if _clock > DEATH_SECONDS:
				beaten.emit()
				state = State.ENTER
				set_process(false)
	_show(delta, lost)


func _go(next: State) -> void:
	state = next
	_clock = 0.0


func _show(delta: float, lost: int) -> void:
	position = at.round()
	_body.frame = int(_age / 0.13) % 4
	for i in 6:
		_wing_white[i] = maxf(0.0, _wing_white[i] - delta)
		var s := _wing_sprites[i]
		s.visible = wings[i] > 0
		s.frame_coords = Vector2i((int(_age / 0.035) + i) % 4, i)
		Level.flash(s, _wing_white[i] > 0.0)
	var beat := int(_age / 0.22) % 2
	_head.position = NECK + Vector2(0, beat)
	if state == State.DYING:
		_head.frame = 7
	elif _head_white > 0.0:
		_head.frame = 4
	elif state == State.CHARGE:
		_head.frame = 2
	elif state == State.SPIT or state == State.LUNGE:
		_head.frame = 3
	else:
		_head.frame = (5 if lost == 6 else 0) + beat
	Level.flash(_head, _head_white > 0.04 or (state == State.DYING and fmod(_clock, 0.3) < 0.06))
	for f in _falling:
		f.vel.y += 260.0 * delta
		f.pos += f.vel * delta
		f.sprite.global_position = (f.pos as Vector2).round()
		f.sprite.frame_coords.x = int(_age / 0.12) % 4
	for f in _falling:
		if f.pos.y > 700.0:
			f.sprite.queue_free()
	_falling = _falling.filter(func(f): return f.pos.y <= 700.0)


## What a shot at this point hits: a wing number, 6 for the head, or -1. Front wings
## cover the ones behind them.
func part_at(point: Vector2, reach: float) -> int:
	if state == State.DYING:
		return -1
	var q := point - at
	for i in 6:
		if wings[i] > 0 and q.distance_to(AntShape.target(i)) < WING_RADIUS + reach:
			return i
	if q.distance_to(HEAD) < HEAD_RADIUS + reach:
		return 6
	return -1


## Returns false when the shot bounced off.
func hit(part: int, damage: int) -> bool:
	if part < 6:
		wings[part] -= damage
		_wing_white[part] = 0.07
		if wings[part] <= 0:
			_tear_off(part)
		return true
	if not exposed() or state == State.ENTER:
		return false
	head_hp -= damage
	_head_white = 0.1
	if head_hp <= 0:
		_go(State.DYING)
	return true


func _tear_off(part: int) -> void:
	var loose: Sprite2D = _wing_sprites[part].duplicate()
	loose.top_level = true
	loose.material = null
	loose.visible = true
	add_child(loose)
	var from := global_position
	_falling.append({"sprite": loose, "pos": from, "vel": Vector2(40.0 + part * 12.0, -130.0)})
	wing_lost.emit(at + AntShape.target(part), wings_left())


## Touching the ant hurts: chest, head or a wing.
func touches(point: Vector2, reach: float) -> bool:
	if state == State.DYING:
		return false
	var q := point - at
	return q.distance_to(HEAD) < 24.0 + reach or q.distance_to(Vector2.ZERO) < 22.0 + reach

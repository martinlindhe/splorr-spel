class_name Drips
extends Node2D
## Rain landing on the band: small splashes along the top of their outline, and drops
## that run down and fall from sleeves, hems, instruments and tails.

const SPLASH_GAP := 0.12
const DRIP_GAP := 0.4
const SPLASH_SECONDS := 0.2
const RUN_SPEED := 26.0
const GRAVITY := 420.0
## Drops only fall from places at least this far above the feet.
const HIGH := 9
const SPLASH := Color(Palette.PEARL, 0.65)
const DROP := Color(Palette.ICE, 0.75)

var _rng := RandomNumberGenerator.new()
var _wait := {}
var _running: Array[Dictionary] = []
var _falling: Array[Dictionary] = []
var _splashes: Array[Dictionary] = []
## Outlines by sheet and frame, measured once.
var _outlines := {}
var _sheets := {}


func tick(delta: float, people: Array[BandMember]) -> void:
	for p in people:
		var w: Dictionary = _wait.get_or_add(p, {"splash": 0.0, "drip": 0.3})
		w.splash -= delta
		w.drip -= delta
		if w.splash <= 0.0:
			w.splash = _rng.randf_range(0.5, 1.5) * SPLASH_GAP
			_hit(p)
		if w.drip <= 0.0:
			w.drip = _rng.randf_range(0.5, 1.5) * DRIP_GAP
			_start_drip(p)
	_move(delta)
	queue_redraw()


func _hit(p: BandMember) -> void:
	var o := _outline(p)
	if o.columns.is_empty():
		return
	var x: int = o.columns[_rng.randi_range(0, o.columns.size() - 1)]
	_splashes.append({"pos": _corner(p) + Vector2(x, o.top[x] - 1), "age": 0.0})


func _start_drip(p: BandMember) -> void:
	var o := _outline(p)
	if o.edges.is_empty():
		return
	var x: int = o.edges[_rng.randi_range(0, o.edges.size() - 1)]
	_running.append({"who": p, "x": x, "y": maxf(o.top[x], o.bottom[x] - _rng.randf_range(4.0, 18.0)), "rest": 0.0})


func _move(delta: float) -> void:
	var still: Array[Dictionary] = []
	for d in _running:
		var p: BandMember = d.who
		var bottom: int = _outline(p).bottom[d.x]
		if d.y < bottom:
			d.y += RUN_SPEED * delta
			still.append(d)
		elif bottom >= 0 and d.rest < 0.12:
			# Hangs on the edge for a moment.
			d.y = bottom + 0.01
			d.rest += delta
			still.append(d)
		else:
			_falling.append({"pos": _corner(p) + Vector2(d.x, d.y), "speed": 15.0, "ground": p.at.y + _rng.randi_range(0, 4)})
	_running = still
	for d in _falling:
		d.pos.y += (d.speed + GRAVITY * delta * 0.5) * delta
		d.speed += GRAVITY * delta
		if d.pos.y >= d.ground:
			_splashes.append({"pos": Vector2(d.pos.x, d.ground - 1), "age": 0.06})
	_falling = _falling.filter(func(d): return d.pos.y < d.ground)
	for s in _splashes:
		s.age += delta
	_splashes = _splashes.filter(func(s): return s.age < SPLASH_SECONDS)


func _draw() -> void:
	for d in _running:
		draw_rect(Rect2((_corner(d.who) + Vector2(d.x, d.y - 1.0)).floor(), Vector2(1, 2)), DROP)
	for d in _falling:
		draw_rect(Rect2(d.pos.floor(), Vector2(1, 2)), DROP)
	for s in _splashes:
		var at: Vector2 = s.pos.floor()
		if s.age < 0.06:
			draw_rect(Rect2(at + Vector2(-1, 0), Vector2(3, 1)), SPLASH)
		else:
			var out := 2 if s.age < 0.13 else 3
			draw_rect(Rect2(at + Vector2(-out, -1), Vector2.ONE), SPLASH)
			draw_rect(Rect2(at + Vector2(out, 1 - out), Vector2.ONE), SPLASH)


func _corner(p: BandMember) -> Vector2:
	return p.position + p.offset


## Per column of the frame on show: where the body starts from above, and where that
## first stretch of body ends. -1 where there is nothing.
func _outline(p: BandMember) -> Dictionary:
	var key := Vector2i(p.texture.get_rid().get_id(), p.frame)
	if _outlines.has(key):
		return _outlines[key]
	if not _sheets.has(p.texture):
		_sheets[p.texture] = p.texture.get_image()
	var sheet: Image = _sheets[p.texture]
	var size := Vector2i(sheet.get_width() / p.hframes, sheet.get_height() / p.vframes)
	var from := p.frame_coords * size
	var o := {"top": PackedInt32Array(), "bottom": PackedInt32Array(), "columns": PackedInt32Array(), "edges": PackedInt32Array()}
	for x in size.x:
		var top := -1
		var bottom := -1
		for y in size.y:
			var solid := sheet.get_pixel(from.x + x, from.y + y).a > 0.5
			if solid and top < 0:
				top = y
			elif top >= 0 and not solid:
				bottom = y
				break
		if top >= 0 and bottom < 0:
			bottom = size.y
		o.top.append(top)
		o.bottom.append(bottom)
		if top >= 0:
			o.columns.append(x)
			if bottom <= -int(p.offset.y) - HIGH:
				o.edges.append(x)
	_outlines[key] = o
	return o

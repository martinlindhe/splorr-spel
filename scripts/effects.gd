class_name Effects
extends Node2D
## Sparks, blasts and floating points. Sparks are small squares that move by whole
## pixels and darken one palette step at a time.

const BOOM := preload("res://assets/fx/boom.png")
const FONT := preload("res://assets/font/splorr.fnt")
const BOOM_TIMES: Array[float] = [0.04, 0.05, 0.07, 0.07, 0.07, 0.09, 0.10]
const MAX_SPARKS := 260

var _sparks: Array[Dictionary] = []
var _booms: Array[Dictionary] = []
var _words: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func sparks(at: Vector2, count: int, tone: Color, speed := 120.0, gravity := 0.0, aim := Vector2.ZERO) -> void:
	for i in count:
		if _sparks.size() >= MAX_SPARKS:
			return
		var way := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.0) * speed
		_sparks.append({"pos": at, "vel": way + aim, "tone": tone, "gravity": gravity,
			"size": _rng.randi_range(1, 3), "age": 0.0, "step": _rng.randf_range(0.08, 0.16)})


func boom(at: Vector2, delay := 0.0) -> void:
	_booms.append({"pos": at, "age": -delay})


func word(at: Vector2, text: String, tone := Palette.CREAM) -> void:
	_words.append({"pos": at, "text": text, "tone": tone, "age": 0.0})


func tick(delta: float) -> void:
	for s in _sparks:
		s.pos += s.vel * delta + Vector2(0, 0.5 * s.gravity * delta * delta)
		s.vel.y += s.gravity * delta
		s.age += delta
	_sparks = _sparks.filter(func(s): return s.age < s.step * 5.0)
	for b in _booms:
		b.age += delta
	_booms = _booms.filter(func(b): return b.age < 0.49)
	for w in _words:
		w.age += delta
	_words = _words.filter(func(w): return w.age < 0.8)
	queue_redraw()


func _draw() -> void:
	for b in _booms:
		var left: float = b.age
		var frame := 0
		while frame < BOOM_TIMES.size() - 1 and left >= BOOM_TIMES[frame]:
			left -= BOOM_TIMES[frame]
			frame += 1
		if b.age >= 0.0:
			draw_texture_rect_region(BOOM, Rect2((b.pos - Vector2(32, 32)).round(), Vector2(64, 64)), Rect2(frame * 64, 0, 64, 64))
	for s in _sparks:
		var tone: Color = s.tone
		for i in int(s.age / s.step):
			tone = Palette.DARKER[tone]
		draw_rect(Rect2(s.pos.floor(), Vector2.ONE * s.size), tone)
	for w in _words:
		var tone: Color = w.tone
		if w.age > 0.6:
			tone = Palette.DARKER[tone]
		var wide := FONT.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(w.pos.x - wide / 2.0, w.pos.y - minf(w.age, 0.4) * 50.0).floor()
		for q in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_string(FONT, at + q, w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.INK)
		draw_string(FONT, at, w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, tone)

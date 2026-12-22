class_name LogoGlitter
extends Control
## Makes the bar through the logo glitter now and then: a star or a few that open and
## close, sometimes after a gleam has run along the bar. In between it rests, and never for
## equally long.

const GLINT := preload("res://assets/ui/glint.png")
const GLEAM := preload("res://assets/ui/gleam.png")
const GLINT_FRAMES := 7
const GLINT_STEP := 0.06
const GLEAM_FRAMES := 5
const GLEAM_SPEED := 320.0
## Top and height of the bar.
const BAR_Y := 65
const BAR_H := 10
const REST_MIN := 1.2
const REST_MAX := 4.0

## Each star: x, y, age (below zero while it waits) and color row.
var stars: Array[Dictionary] = []
## The gleam: from, to and age, or empty.
var gleam := {}

var _rest := 0.8
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		tick(delta)


func tick(delta: float) -> void:
	for s in stars:
		s.age += delta
	stars = stars.filter(func(s): return s.age < GLINT_FRAMES * GLINT_STEP)
	if gleam:
		gleam.age += delta
		if gleam.age * GLEAM_SPEED >= absf(gleam.to - gleam.from):
			# The gleam ends in a star.
			_star(gleam.to, 0.0)
			gleam = {}
	if not busy():
		_rest -= delta
		if _rest <= 0.0:
			_rest = _rng.randf_range(REST_MIN, REST_MAX)
			_begin()
	queue_redraw()


func busy() -> bool:
	return not stars.is_empty() or not gleam.is_empty()


func _begin() -> void:
	var x := _rng.randf_range(20.0, size.x - 20.0)
	if _rng.randf() < 0.4:
		var way := 1.0 if x < size.x / 2.0 else -1.0
		gleam = {"from": x, "to": x + way * _rng.randf_range(120.0, 260.0), "age": 0.0}
		return
	for i in _rng.randi_range(1, 3):
		_star(clampf(x + i * _rng.randf_range(-70.0, 70.0), 14.0, size.x - 14.0), -i * _rng.randf_range(0.12, 0.3))


func _star(x: float, age: float) -> void:
	stars.append({"x": roundf(x), "y": BAR_Y + _rng.randi_range(2, BAR_H - 3), "age": age, "row": int(_rng.randf() < 0.35)})


func _draw() -> void:
	if gleam:
		var way := signf(gleam.to - gleam.from)
		var done: float = gleam.age * GLEAM_SPEED / absf(gleam.to - gleam.from)
		var f := clampi(int(done * GLEAM_FRAMES), 0, GLEAM_FRAMES - 1)
		var x := roundf(gleam.from + way * gleam.age * GLEAM_SPEED)
		draw_texture_rect_region(GLEAM, Rect2(x - 20, BAR_Y, 40, BAR_H), Rect2(f * 40, 0, 40, BAR_H))
	for s in stars:
		if s.age >= 0.0:
			var f := mini(int(s.age / GLINT_STEP), GLINT_FRAMES - 1)
			draw_texture_rect_region(GLINT, Rect2(s.x - 13, s.y - 13, 27, 27), Rect2(f * 27, s.row * 27, 27, 27))
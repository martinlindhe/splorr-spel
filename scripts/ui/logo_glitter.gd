class_name LogoGlitter
extends Control
## Makes the bar through the logo glitter now and then: a star or a few that open and
## close, sometimes after a gleam has run along the bar. In between it rests, and never for
## equally long. Small sparks of light twinkle on the edges of the letters meanwhile.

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
## Where the letters catch the light, counted from the top left of the logo.
const EDGES: Array[Vector2i] = [
	Vector2i(28, 23), Vector2i(72, 88), Vector2i(96, 23), Vector2i(143, 26), Vector2i(173, 22), Vector2i(222, 92), Vector2i(256, 21),
	Vector2i(255, 96), Vector2i(305, 23), Vector2i(355, 29), Vector2i(354, 96), Vector2i(379, 23), Vector2i(429, 29), Vector2i(429, 96),
]
## A twinkle uses the small frames of the star.
const TWINKLE: Array[int] = [6, 0, 1, 0, 6]

## Each star: x, y, age (below zero while it waits) and color row.
var stars: Array[Dictionary] = []
## The gleam: from, to and age, or empty.
var gleam := {}
## Edges that twinkle now: which one, age and color row.
var twinkles: Array[Dictionary] = []
## Left edge of the logo, and whether its letters are sharp enough to twinkle.
var logo_x := 0.0
var letters := true
## Whether the bar is there to glitter.
var bar := true

var _rest := 0.8
var _next := 0.5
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
	if not bar:
		gleam = {}
	if gleam:
		gleam.age += delta
		if gleam.age * GLEAM_SPEED >= absf(gleam.to - gleam.from):
			# The gleam ends in a star.
			_star(gleam.to, 0.0)
			gleam = {}
	for t in twinkles:
		t.age += delta
	twinkles = twinkles.filter(func(t): return t.age < TWINKLE.size() * GLINT_STEP)
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(0.15, 0.9)
		if letters:
			twinkles.append({"edge": _rng.randi() % EDGES.size(), "age": 0.0, "row": int(_rng.randf() < 0.35)})
	if bar and not busy():
		_rest -= delta
		if _rest <= 0.0:
			_rest = _rng.randf_range(REST_MIN, REST_MAX)
			_begin()
	queue_redraw()


func busy() -> bool:
	return not stars.is_empty() or not gleam.is_empty()


## Stars all over the letters, one after the other.
func burst() -> void:
	var order := range(EDGES.size())
	for i in 7:
		var edge: Vector2i = EDGES[order.pop_at(_rng.randi() % order.size())]
		stars.append({"x": logo_x + edge.x, "y": edge.y, "age": -i * 0.07, "row": i % 2})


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
	for t in twinkles:
		var f := TWINKLE[mini(int(t.age / GLINT_STEP), TWINKLE.size() - 1)]
		var at := EDGES[t.edge] + Vector2i(roundi(logo_x) - 13, -13)
		draw_texture_rect_region(GLINT, Rect2(at, Vector2(27, 27)), Rect2(f * 27, t.row * 27, 27, 27))
	for s in stars:
		if s.age >= 0.0:
			var f := mini(int(s.age / GLINT_STEP), GLINT_FRAMES - 1)
			draw_texture_rect_region(GLINT, Rect2(s.x - 13, s.y - 13, 27, 27), Rect2(f * 27, s.row * 27, 27, 27))
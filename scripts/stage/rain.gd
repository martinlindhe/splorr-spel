class_name Rain
extends Node2D
## Falling rain in one flat, half see-through colour. Covers the view and follows the
## camera.

@export var count := 80
@export var speed := 420.0
@export var length := 7
@export var follow := 0.4
@export var tone := Palette.SLATE
@export_range(0.0, 1.0) var opacity := 0.55

var _x := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _time := 0.0
var _left := 0.0
var _view := Vector2(640, 360)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = count * 31 + length
	for i in count:
		_x.append(rng.randf())
		_phase.append(rng.randf())


func tick(time: float, left: float, top: float, view: Vector2) -> void:
	_time = time
	_left = left
	_view = view
	position = Vector2(left, top)
	queue_redraw()


func _draw() -> void:
	var color := Color(tone, opacity)
	var fall := StageMap.FLOOR_Y - position.y
	var half := length / 2
	for i in count:
		var t := _time * speed / (fall + 40.0) + _phase[i]
		var y := roundf(fposmod(t, 1.0) * (fall + 40.0)) - 20.0
		# A new column every time a drop starts over.
		var x := fposmod(_x[i] + floorf(t) * 0.618, 1.0) * _view.x
		x = roundf(fposmod(x - _left * follow - y * 0.2, _view.x))
		if y > fall - length:
			# Splash: two pixels hop apart.
			if y < fall:
				draw_rect(Rect2(x - 2, fall - 2, 1, 1), color)
				draw_rect(Rect2(x + 2, fall - 2, 1, 1), color)
			continue
		draw_rect(Rect2(x, y, 1, half), color)
		draw_rect(Rect2(x - 1, y + half, 1, length - half), color)

class_name Level
extends Node2D
## What both levels share: time, score, effects, camera shake and hit flashes.

signal finished
signal failed

## The playing field is 360 pixels tall. Taller screens show more world around it.
const FIELD := 360

static var _white: ShaderMaterial

var view := Vector2i(640, FIELD)
var time := 0.0
var score := 0
var effects := Effects.new()
## Seconds left to stop everything for a heavy hit.
var _freeze := 0.0
var _shake := 0.0


func set_view(size: Vector2i) -> void:
	view = size


## One frame. "delta" is real time, so the game runs equally fast at any frame rate.
func tick(delta: float, input: Controls) -> void:
	_shake = maxf(0.0, _shake - delta)
	if _freeze > 0.0:
		_freeze -= delta
		return
	time += delta
	_step(delta, input)
	effects.tick(delta)


func _step(_delta: float, _input: Controls) -> void:
	pass


## Moves the camera and returns the part smaller than a pixel. The finished picture is
## shifted by it, so scrolling is smooth while every game pixel stays square.
func update_camera(_delta: float) -> float:
	return 0.0


func freeze(seconds: float) -> void:
	_freeze = maxf(_freeze, seconds)


func shake(seconds: float) -> void:
	_shake = maxf(_shake, seconds)


## Whole pixels only, and calmer towards the end.
func shake_offset() -> Vector2:
	if _shake <= 0.0:
		return Vector2.ZERO
	var reach := 3 if _shake > 0.25 else 1
	var beat := int(_shake * 30.0)
	return Vector2([-1, 1, 0, 1, -1, 0][beat % 6], [1, -1, -1, 0, 1, 0][beat % 6]) * reach


## Turns a sprite white while "on" is true.
static func flash(sprite: CanvasItem, on: bool) -> void:
	if _white == null:
		_white = ShaderMaterial.new()
		_white.shader = preload("res://scripts/flash.gdshader")
	sprite.material = _white if on else null

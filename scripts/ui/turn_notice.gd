class_name TurnNotice
extends Control
## Covers the game while a phone is held upright, which only happens in a browser.

const PHONE := preload("res://assets/ui/turn.png")
const CELL := 56
## The upright and the lying phone are held longer than the slanted one between them.
const STEPS := [0, 0, 0, 1, 2, 2, 2, 2]
const STEP := 0.2

var _time := 0.0

@onready var _text: Label = $Text


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_text.reset_size()
	_text.position = (size / 2.0 + Vector2(-_text.size.x / 2.0, CELL / 2.0 + 10.0)).floor()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.BLACK)
	var frame: int = STEPS[int(_time / STEP) % STEPS.size()]
	draw_texture_rect_region(PHONE, Rect2(((size - Vector2(CELL, CELL)) / 2.0).floor(), Vector2(CELL, CELL)), Rect2(frame * CELL, 0, CELL, CELL))

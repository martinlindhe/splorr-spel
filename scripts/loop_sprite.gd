class_name LoopSprite
extends Sprite2D
## Plays a fixed list of drawn frames. Repeat a number to hold that frame longer.

@export var frames := PackedInt32Array([0])
@export var step := 0.2


func tick(time: float) -> void:
	frame = frames[int(time / step) % frames.size()]
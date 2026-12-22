class_name Body
extends RefCounted
## Something that walks, jumps and falls on the stage map. Position is at the feet.

const MAX_FALL := 460.0

var map: StageMap
var at := Vector2.ZERO
var vel := Vector2.ZERO
var half := 9.0
var tall := 54.0
var on_floor := false
## Set when the last move ran into a wall: -1 left, 1 right.
var wall := 0


func _init(where: StageMap, feet: Vector2, half_width: float, height: float) -> void:
	map = where
	at = feet
	half = half_width
	tall = height


func move(delta: float, gravity: float, through := false) -> void:
	wall = 0
	var step := vel.x * delta
	if step != 0.0:
		at.x += step
		if map.blocked(at, half, tall):
			wall = int(signf(step))
			var edge := at.x + half * wall
			var column := floori(edge / StageMap.TILE)
			at.x = (column if wall > 0 else column + 1) * StageMap.TILE - half * wall
			vel.x = 0.0
			if map.blocked(at, half, tall):
				at.x -= step
	# The average of old and new speed gives the same jump at every frame rate.
	var before := vel.y
	vel.y = minf(vel.y + gravity * delta, MAX_FALL)
	var drop := (before + vel.y) * 0.5 * delta
	on_floor = false
	if drop >= 0.0:
		var ground := map.floor_between(at.x, half, at.y, at.y + drop + 0.02, through)
		if ground < INF:
			at.y = ground
			vel.y = 0.0
			on_floor = true
		else:
			at.y += drop
	else:
		at.y += drop
		if map.blocked(at, half, tall):
			at.y = (floori((at.y - tall) / StageMap.TILE) + 1) * StageMap.TILE + tall
			vel.y = 0.0

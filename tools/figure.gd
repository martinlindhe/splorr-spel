extends RefCounted
## Shapes and shading shared by everything alive: the band, monsters, ship and boss.
##
## Shapes are drawn facing right in drawing coordinates. begin() says where drawing
## point 0,0 sits in the cell and which way the figure faces. Facing left mirrors the
## shapes but not the light, which always comes from the top left.

const P := preload("res://scripts/palette.gd")

var _cw := 96
var _ch := 96
var _ox := 24.0
var _oy := 24
var _dir := 1
## Moves the following shapes sideways, for leaning heads and the like.
var _shift := 0.0
var _rim := P.PINK
## The rim light stops at this drawing row, so it only catches heads and shoulders.
var _rim_to := 1000

var _ids := PackedInt32Array()
var _ramps: Array = []
var _flat: Array = []
var _soft: Array = []


func begin(width: int, height: int, origin: Vector2i, facing := 1, rim := P.PINK) -> void:
	_cw = width
	_ch = height
	_ox = origin.x
	_oy = origin.y
	_dir = facing
	_rim = rim
	_shift = 0.0
	_ids.resize(_cw * _ch)
	_ids.fill(-1)
	_ramps.clear()
	_flat.clear()
	_soft.clear()


# --- Shapes ---------------------------------------------------------------

## A material: outline, shadow, base and lit edge. Soft parts get a wider lit edge.
func _part(ramp: Array, soft: bool) -> int:
	_ramps.append(ramp)
	_flat.append(false)
	_soft.append(soft)
	return _ramps.size() - 1


func _solid(c: Color) -> int:
	_ramps.append([c, c, c, c])
	_flat.append(true)
	_soft.append(false)
	return _ramps.size() - 1


func _darker(ramp: Array) -> Array:
	return [ramp[0], ramp[0], ramp[1], ramp[1]]


## i is a cell column, y a drawing row.
func _put(i: int, y: int, part: int) -> void:
	y += _oy
	if i >= 1 and i < _cw - 1 and y >= 1 and y < _ch - 1:
		_ids[y * _cw + i] = part


func _local(i: int) -> float:
	return (i + 0.5 if _dir > 0 else _cw - i - 0.5) - _ox - _shift


## Cell columns that a span of drawing x values can touch.
func _columns(from: float, to: float) -> Array:
	from += _shift
	to += _shift
	var a := from + _ox if _dir > 0 else _cw - _ox - to
	var b := to + _ox if _dir > 0 else _cw - _ox - from
	return range(maxi(0, floori(a) - 1), mini(_cw, ceili(b) + 1))


func _capsule(part: int, a: Vector2, b: Vector2, ra: float, rb: float) -> void:
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.0001)
	var r := maxf(ra, rb)
	var columns := _columns(minf(a.x, b.x) - r, maxf(a.x, b.x) + r)
	for y in range(floori(minf(a.y, b.y) - r), ceili(maxf(a.y, b.y) + r) + 1):
		for i in columns:
			var q := Vector2(_local(i), y + 0.5)
			var t := clampf((q - a).dot(ab) / len2, 0.0, 1.0)
			if q.distance_to(a + ab * t) <= lerpf(ra, rb, t):
				_put(i, y, part)


func _ellipse(part: int, cx: float, cy: float, rx: float, ry: float) -> void:
	var columns := _columns(cx - rx, cx + rx)
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for i in columns:
			var dx := (_local(i) - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_put(i, y, part)


## Flat-topped shape between two rows, with its own left and right edge at each end.
func _trap(part: int, y0: float, y1: float, l0: float, r0: float, l1: float, r1: float) -> void:
	var columns := _columns(minf(l0, l1), maxf(r0, r1))
	for y in range(roundi(y0), roundi(y1)):
		var t := clampf((y + 0.5 - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0)
		var l := lerpf(l0, l1, t)
		var r := lerpf(r0, r1, t)
		for i in columns:
			var x := _local(i)
			if x >= l and x < r:
				_put(i, y, part)


func _box(part: int, x: float, y: float, w: float, h: float) -> void:
	_trap(part, y, y + h, x, x + w, x, x + w)


## Any shape given by its corners.
func _poly(part: int, points: PackedVector2Array) -> void:
	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var columns := _columns(low.x, high.x)
	for y in range(floori(low.y), ceili(high.y) + 1):
		for i in columns:
			if Geometry2D.is_point_in_polygon(Vector2(_local(i), y + 0.5), points):
				_put(i, y, part)


## Two-bone joint position; side picks which way the knee or elbow bends.
func _joint(a: Vector2, b: Vector2, l1: float, l2: float, side: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), 0.01, l1 + l2 - 0.01)
	var along := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var off := sqrt(maxf(0.0, l1 * l1 - along * along))
	var n := d.normalized()
	return a + n * along + Vector2(n.y, -n.x) * off * side


# --- Shading --------------------------------------------------------------

func _id(x: int, y: int) -> int:
	return _ids[y * _cw + x] if x >= 0 and y >= 0 and x < _cw and y < _ch else -1


func _shade() -> Image:
	var img := Image.create_empty(_cw, _ch, false, Image.FORMAT_RGBA8)
	for y in _ch:
		for x in _cw:
			var id := _ids[y * _cw + x]
			if id < 0:
				var c := _outline(x, y)
				if c.a > 0.0:
					img.set_pixel(x, y, c)
				continue
			var ramp: Array = _ramps[id]
			if _flat[id]:
				img.set_pixel(x, y, ramp[2])
				continue
			var tone := 2
			var big: bool = _soft[id]
			# Pixels of parts in front count as "same", so only real edges catch light.
			if _id(x - (2 if big else 1), y - 1) < id:
				tone = 3
			elif _id(x + (5 if big else 2), y + (3 if big else 1)) < id:
				tone = 1
			# Parts in front drop a one pixel shadow down and to the right.
			var caster := _id(x - 1, y - 1)
			if caster > id and not _flat[caster]:
				tone = 1
			var color: Color = ramp[tone]
			# City light: a thin rim where head and shoulders meet the background.
			if tone == 3 and y - _oy < _rim_to and _id(x, y - 1) < 0 and (big or _id(x - 1, y) < 0):
				color = _rim
			img.set_pixel(x, y, color)
	return img


func _outline(x: int, y: int) -> Color:
	if maxi(_id(x - 1, y), _id(x, y - 1)) >= 0:
		return P.BLACK
	var from_lit := maxi(_id(x + 1, y), _id(x, y + 1))
	if from_lit >= 0:
		return P.INK if _flat[from_lit] else _ramps[from_lit][0]
	return Color(0, 0, 0, 0)

class_name CityLayer
extends Sprite2D
## One row of towers. The picture holds every light switched on; this draws the
## "off" colour over the lights that are dark right now.

const DATA: JSON = preload("res://assets/world/city_lights.json")
const TILE := 640
const STEPS := 8.0
## The towers repeat, but each repeat has its own people at home, up to this many.
const COPIES := 4
## Average seconds between two switches of one window. Every room gets its own average
## in this range: some are restless, most hardly change.
const RESTLESS := 360.0
const CALM := 3600.0
## Share of switches that are undone soon after: a quick visit to the kitchen.
const VISITS := 0.15
## Share of switches where the light in a room nearby follows.
const FOLLOWS := 0.2

@export var layer := "mid"
## Optional animated billboard, repeated with the towers.
@export var board: Texture2D
@export var board_columns := 1
@export var board_frames := PackedInt32Array([0])
@export var board_step := 0.25

var _boxes: Array[Rect2] = []
var _kinds := PackedStringArray()
var _off := PackedInt32Array()
var _phase := PackedFloat32Array()
var _boards: Array[LoopSprite] = []
var _step := -1
var _rng := RandomNumberGenerator.new()
## One entry per window and repeat: which light, lit or not, its room's average, and
## when it switches next.
var _rooms: Array[Dictionary] = []
var _room_of: Dictionary = {}
var _soonest := 0.0
var _first := 0
var _count := 2


func _ready() -> void:
	for l: Array in DATA.data[layer]:
		_boxes.append(Rect2(l[0], l[1], l[2], l[3]))
		_kinds.append(l[4])
		_off.append(int(l[5]))
		_phase.append(l[6])
	_rng.randomize()
	_move_in()
	if board:
		var at: Array = DATA.data.boards[layer]
		for i in 4:
			var b := LoopSprite.new()
			b.texture = board
			b.centered = false
			b.hframes = board_columns
			b.frames = board_frames
			b.step = board_step
			b.position = Vector2(at[0] + i * TILE, at[1])
			add_child(b)
			_boards.append(b)


func tick(time: float, left: float, width: float) -> void:
	for b in _boards:
		b.tick(time)
	var step := int(time * STEPS)
	var first := floori((left - position.x) / TILE)
	var count := ceili(width / TILE) + 1
	if step != _step or first != _first or count != _count:
		_live(time)
		_step = step
		_first = first
		_count = count
		queue_redraw()


func _draw() -> void:
	for i in _boxes.size():
		var window := _kinds[i] == "window"
		if not window and _lit(i):
			continue
		for k in _count:
			if window and _rooms[_room_of[Vector2i(i, posmod(_first + k, COPIES))]].lit:
				continue
			var r := _boxes[i]
			r.position.x += (_first + k) * TILE
			draw_rect(r, Palette.ALL[_off[i]])


func _lit(i: int) -> bool:
	var t := _step / STEPS + _phase[i]
	match _kinds[i]:
		"beacon":
			return fposmod(t, 2.5) < 1.25
		"neon":
			# Steady for a while, then a short stutter.
			return fposmod(t, 8.0) < 7.0 or _step % 3 == 0
		"chase":
			return posmod(int(_step / 3.0) - int(_phase[i]), 5) != 0
	return true


# --- People at home -------------------------------------------------------

func _move_in() -> void:
	_rooms.clear()
	_room_of.clear()
	for copy in COPIES:
		for i in _boxes.size():
			if _kinds[i] != "window":
				continue
			var room := {"light": i, "copy": copy, "lit": _rng.randf() < 0.6, "next": 0.0,
				"average": RESTLESS * pow(CALM / RESTLESS, _rng.randf())}
			room.next = _stay(room)
			_room_of[Vector2i(i, copy)] = _rooms.size()
			_rooms.append(room)
	_soonest = 0.0


## Waiting times with no rhythm: the next switch is as likely now as at any other
## moment. Lights stay on a little longer than off.
func _stay(room: Dictionary) -> float:
	return -log(1.0 - _rng.randf()) * room.average * (1.2 if room.lit else 0.8)


func _live(time: float) -> void:
	if time < _soonest:
		return
	for at in _rooms.size():
		var room := _rooms[at]
		if room.next > time:
			continue
		room.lit = not room.lit
		room.next = time + (_rng.randf_range(4.0, 40.0) if _rng.randf() < VISITS else _stay(room))
		if _rng.randf() < FOLLOWS:
			var near := _neighbour(at)
			if near != at:
				_rooms[near].next = minf(_rooms[near].next, time + _rng.randf_range(0.6, 6.0))
	_soonest = INF
	for room in _rooms:
		_soonest = minf(_soonest, room.next)


## A random other window within a few rooms' distance, or the same one if there is none.
func _neighbour(at: int) -> int:
	var here := _boxes[_rooms[at].light].position
	var near: Array[int] = []
	for i in _rooms.size():
		if i != at and _rooms[i].copy == _rooms[at].copy and _boxes[_rooms[i].light].position.distance_to(here) < 30.0:
			near.append(i)
	return at if near.is_empty() else near[_rng.randi_range(0, near.size() - 1)]

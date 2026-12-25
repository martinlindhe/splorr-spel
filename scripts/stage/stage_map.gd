class_name StageMap
extends Node2D
## The street of the second level: what is where, and what you can stand on.
## Everything is counted in tiles of 32 pixels. The street surface is row 10.

## How much the light of a street lamp covers of what is behind it.
const LIGHT := 0.5
const TILE := 32
const COLUMNS := 200
const STREET := 10
const FLOOR_Y := STREET * TILE
## Rows drawn below the street, for tall screens.
const DEEP := 20

# Tiles in tiles.png.
const TOP := 0
const TOP_LEFT := 3
const TOP_RIGHT := 4
const INSIDE := 5
const INSIDE_LEFT := 7
const INSIDE_RIGHT := 8
const WALK := 9
const CRATE := 12
const BOX := 13

## [from column, to column) of paving. Between them is water.
const GROUND := [[0, 25], [27, 48], [50, 63], [66, 93], [95, 119], [122, 200]]
## Raised paving: [from, to, top row].
const RAISED := [[37, 43, 8], [106, 111, 8]]
## Walkways you can jump up through and drop down from: [from, to, row].
const WALKS := [
	[14, 19, 8], [20, 25, 6], [45, 51, 7], [58, 64, 7], [65, 69, 5], [71, 77, 8], [78, 84, 6], [85, 90, 4],
	[97, 102, 7], [103, 108, 5], [116, 123, 7], [126, 131, 8], [132, 138, 6], [139, 143, 5], [147, 153, 6],
]
## Single crates: [column, row].
const CRATES := [[11, 9], [30, 9], [31, 9], [31, 8], [36, 9], [80, 9], [81, 9], [81, 8], [113, 9], [141, 9], [142, 9], [142, 8]]
## Containers: [from, to, row].
const CONTAINERS := [[54, 58, 9], [88, 91, 9], [100, 103, 9], [133, 137, 9]]

## [kind, column, row to stand on or float in].
const MONSTERS := [
	["slime", 17, 10], ["slime", 23, 10], ["floater", 28, 5], ["slime", 34, 10], ["crab", 40, 8],
	["worm", 46, 10], ["floater", 47, 4], ["crab", 56, 9], ["slime", 60, 10], ["floater", 64, 3],
	["slime", 74, 8], ["worm", 78, 10], ["crab", 81, 6], ["slime", 86, 10], ["floater", 87, 2],
	["slime", 98, 10], ["worm", 104, 10], ["crab", 108, 8], ["floater", 106, 3], ["slime", 115, 10],
	["floater", 120, 4], ["slime", 128, 10], ["crab", 129, 8], ["worm", 139, 10], ["floater", 136, 3],
	["slime", 146, 10], ["crab", 150, 10], ["slime", 152, 10],
]
## Notes for points, hearts for health: [kind, column, row].
const PICKUPS := [
	["note", 15, 7], ["note", 16, 7], ["note", 17, 7], ["heart", 22, 5], ["note", 25, 5], ["note", 26, 5],
	["note", 39, 7], ["note", 41, 7], ["note", 47, 6], ["note", 49, 6], ["note", 60, 6], ["note", 61, 6], ["note", 66, 4], ["note", 67, 4],
	["note", 79, 5], ["note", 80, 5], ["heart", 87, 3], ["note", 93, 6], ["note", 94, 6],
	["note", 98, 6], ["note", 100, 6], ["heart", 105, 4], ["note", 118, 6], ["note", 119, 6], ["note", 121, 6],
	["note", 134, 5], ["note", 135, 5], ["heart", 141, 4], ["note", 149, 5], ["note", 150, 5],
]
## Checkpoints.
const JUKEBOXES := [52, 69, 124, 157]
## Scenery on the street: [picture, column].
const PROPS := [
	["lamp", 6], ["fence", 8], ["fence", 12], ["sign0", 14], ["vending", 21], ["lamp", 23], ["fence", 28], ["sign1", 33], ["lamp", 44], ["fence", 50],
	["sign2", 59], ["vending", 61], ["lamp", 67], ["fence", 70], ["fence", 74], ["sign0", 77], ["lamp", 84], ["sign1", 91], ["lamp", 96],
	["fence", 97], ["vending", 104], ["sign2", 112], ["lamp", 117], ["fence", 124], ["sign0", 127], ["lamp", 131], ["fence", 134], ["sign1", 138],
	["vending", 144], ["lamp", 146], ["sign2", 151], ["fence", 153], ["lamp", 156], ["fence", 160], ["fence", 164], ["sign0", 165], ["fence", 168], ["lamp", 172], ["fence", 172], ["sign1", 177],
]
## The last fight: a gate at GATE stays shut until every wave from ARENA on is beaten.
## Another one at BACK closes behind the band, so that nobody gets lost up the street.
const ARENA := 164
const GATE := 180
const BACK := 155
const WAVES := [
	[["slime", 176, 10], ["slime", 178, 10], ["slime", 160, 10]],
	[["floater", 174, 3], ["crab", 178, 10], ["floater", 162, 4]],
	[["slime", 178, 10], ["crab", 176, 10], ["slime", 160, 10], ["floater", 170, 2], ["floater", 176, 3]],
]
const CONCERT := 184
const CONCERT_WIDE := 13

var gate_shut := true
var back_shut := false
var _solid := {}
var _walk := {}
## Warning lamps, two for each hole: left, right, left, right...
var _lamps: Array[Sprite2D] = []


func _init() -> void:
	for g in GROUND:
		_fill(g[0], g[1], STREET, STREET + DEEP)
	for r in RAISED:
		_fill(r[0], r[1], r[2], STREET)
	for c in CRATES:
		_solid[Vector2i(c[0], c[1])] = CRATE
	for b in CONTAINERS:
		for x in range(b[0], b[1]):
			_solid[Vector2i(x, b[2])] = BOX + (0 if x == b[0] else 2 if x == b[1] - 1 else 1)
	for w in WALKS:
		for x in range(w[0], w[1]):
			_walk[Vector2i(x, w[2])] = WALK + (0 if x == w[0] else 2 if x == w[1] - 1 else 1)


func _fill(from: int, to: int, top: int, bottom: int) -> void:
	for x in range(from, to):
		for y in range(top, bottom):
			_solid[Vector2i(x, y)] = -1


func _ready() -> void:
	_scenery()
	var art := TileSet.new()
	art.tile_size = Vector2i(TILE, TILE)
	var source := TileSetAtlasSource.new()
	source.texture = preload("res://assets/stage/tiles.png")
	source.texture_region_size = Vector2i(TILE, TILE)
	for i in 16:
		source.create_tile(Vector2i(i, 0))
	art.add_source(source, 0)
	var layer := TileMapLayer.new()
	layer.tile_set = art
	for cell: Vector2i in _solid:
		layer.set_cell(cell, 0, Vector2i(_look(cell), 0))
	for cell: Vector2i in _walk:
		layer.set_cell(cell, 0, Vector2i(_walk[cell], 0))
	add_child(layer)
	_mirrors()
	_warnings()


## Picks the paving tile that fits its neighbours.
func _look(cell: Vector2i) -> int:
	if _solid[cell] >= 0:
		return _solid[cell]
	var open_left: bool = _solid.get(cell + Vector2i.LEFT, 0) != -1
	var open_right: bool = _solid.get(cell + Vector2i.RIGHT, 0) != -1
	if _solid.get(cell + Vector2i.UP, 0) != -1:
		return TOP_LEFT if open_left else TOP_RIGHT if open_right else TOP + posmod(cell.x * 7 + cell.x / 3, 3)
	return INSIDE_LEFT if open_left else INSIDE_RIGHT if open_right else INSIDE + int(posmod(cell.x * 5 + cell.y * 3, 7) == 0)


func _picture(art: Texture2D, at: Vector2, region := Rect2()) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = art
	s.centered = false
	if region.has_area():
		s.region_enabled = true
		s.region_rect = region
	s.position = at
	add_child(s)
	return s


func _scenery() -> void:
	# Fences first, so lamps and signs stand in front of them.
	for p in PROPS:
		if p[0] == "fence":
			_picture(preload("res://assets/stage/fence.png"), Vector2(p[1] * TILE, FLOOR_Y - 64))
	_picture(preload("res://assets/stage/concert.png"), Vector2(CONCERT * TILE, FLOOR_Y - 232))
	for p in PROPS:
		var x: int = p[1] * TILE + TILE / 2
		match p[0]:
			"lamp":
				_picture(preload("res://assets/stage/lamp_glow.png"), Vector2(x - 36, FLOOR_Y - 150)).self_modulate.a = LIGHT
				_picture(preload("res://assets/stage/lamp.png"), Vector2(x - 36, FLOOR_Y - 150))
			"vending":
				_picture(preload("res://assets/stage/vending.png"), Vector2(x - 20, FLOOR_Y - 62))
			"sign0", "sign1", "sign2":
				_picture(preload("res://assets/stage/signs.png"), Vector2(x - 32, FLOOR_Y - 128), Rect2(p[0].right(1).to_int() * 64, 0, 64, 128))


## Lamps and signs mirrored in the wet street.
func _mirrors() -> void:
	for p in PROPS:
		var row: int = {"lamp": 0, "sign0": 1, "sign1": 2, "sign2": 3}.get(p[0], -1)
		if row >= 0:
			_picture(preload("res://assets/stage/shine.png"), Vector2(p[1] * TILE - 20, FLOOR_Y + 3), Rect2(0, row * 26, 72, 26))


## A striped kerb and a warning lamp on both sides of every hole.
func _warnings() -> void:
	for h in holes():
		for side in 2:
			var s := Sprite2D.new()
			s.texture = preload("res://assets/stage/hole.png")
			s.hframes = 2
			s.vframes = 2
			s.centered = false
			s.position = Vector2(h.x - 44 if side == 0 else h.y - 4, FLOOR_Y - 48)
			s.frame_coords = Vector2i(0, side)
			add_child(s)
			_lamps.append(s)


## The lamps on the two sides take turns, so one of them is always lit.
func blink(time: float) -> void:
	for i in _lamps.size():
		_lamps[i].frame_coords.x = lamp_lit(time, i % 2)


static func lamp_lit(time: float, side: int) -> int:
	return int(fposmod(time + side * 0.5, 1.0) < 0.6)


## Where the street is broken, in pixels: x is where a hole begins, y where it ends.
static func holes() -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	for i in GROUND.size() - 1:
		list.append(Vector2i(GROUND[i][1], GROUND[i + 1][0]) * TILE)
	return list


# --- Standing and bumping ---------------------------------------------------

func solid(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= COLUMNS or (gate_shut and cell.x == GATE) or (back_shut and cell.x == BACK):
		return true
	return _solid.has(cell)


## A floor between two heights for a body this wide, or INF. "through" ignores walkways.
func floor_between(x: float, half: float, from: float, to: float, through: bool) -> float:
	for row in range(ceili((from - 0.01) / TILE), floori(to / TILE) + 1):
		for column in range(floori((x - half) / TILE), floori((x + half - 0.01) / TILE) + 1):
			var cell := Vector2i(column, row)
			if solid(cell) and not solid(cell + Vector2i.UP):
				return row * TILE
			if not through and _walk.has(cell):
				return row * TILE
	return INF


## True if a body standing at "feet" overlaps something solid.
func blocked(feet: Vector2, half: float, tall: float) -> bool:
	for row in range(floori((feet.y - tall) / TILE), floori((feet.y - 0.01) / TILE) + 1):
		for column in range(floori((feet.x - half) / TILE), floori((feet.x + half - 0.01) / TILE) + 1):
			if solid(Vector2i(column, row)):
				return true
	return false

class_name Hud
extends Control
## Status bar: hearts, score, the boss and the band. Stays still when the camera shakes.

signal pause_pressed

const FONT := preload("res://assets/font/splorr.fnt")
const ICONS := preload("res://assets/ui/icons.png")
const PORTRAIT := Vector2(34, 34)
const PAUSE := Vector2(30, 26)

enum Icon { HEART, EMPTY, WING, HEAD, SHIP, NOTE }

## Band member tapped since the last frame, or -1.
var picked := -1

var _level: Level
var _title := ""
var _line := ""
var _shown := 0.0
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_level(level: Level) -> void:
	_level = level
	_shown = 0.0
	visible = level != null


## Big words in the middle of the screen at the start of a level.
func announce(title: String, line: String) -> void:
	_title = title
	_line = line
	_shown = 2.6


func _process(delta: float) -> void:
	_time += delta
	_shown = maxf(0.0, _shown - delta)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or _level == null:
		return
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION) \
		or (event is InputEventScreenTouch and event.pressed)
	if not tap:
		return
	var at: Vector2 = event.position - global_position
	if Rect2(size.x - PAUSE.x - 8, 0, PAUSE.x + 8, PAUSE.y + 12).has_point(at):
		pause_pressed.emit()
		get_viewport().set_input_as_handled()
	elif _level is StageLevel and (_level as StageLevel).phase != StageLevel.Phase.ARRIVAL:
		for i in BandMember.LIST.size():
			if _portrait(i).grow(3.0).has_point(at):
				picked = i


func _portrait(i: int) -> Rect2:
	return Rect2(Vector2(6 + i * (PORTRAIT.x + 6), 6), PORTRAIT)


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	if _level == null:
		return
	if _level is SpaceLevel:
		_draw_space(_level)
	else:
		_draw_stage(_level)
	var score := "%06d" % _level.score
	_text(Vector2(size.x - PAUSE.x - 14 - _wide(score), 21), score, Palette.PEARL)
	_panel(Rect2(size.x - PAUSE.x - 6, 6, PAUSE.x, PAUSE.y), Palette.TEAL)
	draw_rect(Rect2(size.x - 26, 13, 3, 12), Palette.PEARL)
	draw_rect(Rect2(size.x - 19, 13, 3, 12), Palette.PEARL)
	if _shown > 0.0:
		_draw_title()


func _panel(r: Rect2, line: Color) -> void:
	draw_rect(r, Palette.BLACK)
	_frame(r, line)


## Drawn as four filled bars, so the lines land on whole pixels.
func _frame(r: Rect2, line: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), line)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), line)
	draw_rect(Rect2(r.position, Vector2(1, r.size.y)), line)
	draw_rect(Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), line)


func _icon(at: Vector2, which: Icon) -> void:
	draw_texture_rect_region(ICONS, Rect2(at.floor(), Vector2(12, 12)), Rect2(which * 12, 0, 12, 12))


func _wide(text: String, times := 1) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * times


## Text with a dark edge, enlarged by whole numbers only.
func _text(at: Vector2, text: String, tone: Color, times := 1) -> void:
	draw_set_transform(at.floor(), 0.0, Vector2.ONE * times)
	for q in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(FONT, q, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Palette.INK)
	draw_string(FONT, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, tone)
	draw_set_transform(Vector2.ZERO)


func _meter(r: Rect2, share: float, tone: Color, line: Color) -> void:
	_panel(r, line)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(roundf((r.size.x - 4) * clampf(share, 0.0, 1.0)), r.size.y - 4)), tone)


func _draw_space(l: SpaceLevel) -> void:
	_panel(Rect2(6, 6, 134, 26), Palette.TEAL)
	for i in Ship.MAX_HEARTS:
		_icon(Vector2(11 + i * 12, 13), Icon.HEART if i < l.ship.hearts else Icon.EMPTY)
	var full := l.ship.energy >= Ship.MAX_ENERGY
	_meter(Rect2(76, 12, 58, 7), l.ship.energy / Ship.MAX_ENERGY, (Palette.WHITE if fmod(_time, 0.3) < 0.15 else Palette.PINK) if full else Palette.ORCHID, Palette.SLATE)
	for i in Ship.MAX_LASER:
		draw_rect(Rect2(77 + i * 12, 23, 9, 3), [Palette.PINK, Palette.ICE, Palette.YELLOW][l.ship.laser - 1] if i < l.ship.laser else Palette.DUSK)
	if l.boss:
		_draw_boss(l.boss)
	elif not l.beaten:
		# How far it is to the ant.
		var from := size.x / 2.0 - 60.0
		draw_rect(Rect2(from, 18, 120, 1), Palette.STEEL)
		_icon(Vector2(from + 122, 12), Icon.HEAD)
		_icon(Vector2(from - 6 + 116 * l.progress(), 12), Icon.SHIP)


func _draw_boss(boss: SpaceAnt) -> void:
	var r := Rect2(size.x / 2.0 - 92.0, 6, 184, 26)
	_panel(r, Palette.RED)
	_text(r.position + Vector2(7, 15), "SPACE ANT", Palette.ORANGE)
	if boss.exposed():
		_icon(r.position + Vector2(64, 7), Icon.HEAD)
		_meter(Rect2(r.position + Vector2(80, 9), Vector2(97, 8)), float(boss.head_hp) / SpaceAnt.HEAD_HP, Palette.LIME, Palette.SLATE)
		return
	for i in 6:
		var x := r.position.x + 66 + i * 19
		if boss.wings[i] > 0:
			_icon(Vector2(x, 10), Icon.WING)
		_meter(Rect2(x, 22, 14, 5), float(boss.wings[i]) / SpaceAnt.WING_HP, Palette.ICE, Palette.DUSK)


func _draw_stage(l: StageLevel) -> void:
	if l.phase == StageLevel.Phase.ARRIVAL:
		return
	for i in l.band.members.size():
		var m := l.band.members[i]
		var r := _portrait(i)
		var leads := l.band.order[0] == i
		_panel(r, Palette.YELLOW if leads else Palette.SLATE)
		# The face, cut out of the first idle frame.
		draw_texture_rect_region(m.texture, Rect2(r.position + Vector2(1, 1), Vector2(32, 32)), Rect2(32, m.info.face, 32, 32), Color.WHITE if m.awake() else Palette.DUSK)
		var step := floorf(33.0 / m.info.hearts)
		for h in m.info.hearts:
			draw_rect(Rect2(r.position + Vector2(1 + h * step, 37), Vector2(step - 1.0, 4)), Palette.RED if h < m.hearts else Palette.DUSK)
	if l.phase == StageLevel.Phase.ARENA:
		var text := "WAVE %d OF %d, %d LEFT" % [StageMap.WAVES.size() - l.waves_left, StageMap.WAVES.size(), l.fighting()]
		var order := "BEAT THEM ALL TO OPEN THE GATE"
		# Below the portraits when there is no room beside them.
		var y := 21.0 if (size.x - _wide(order)) / 2.0 > _portrait(l.band.members.size()).position.x else 65.0
		_text(Vector2((size.x - _wide(text)) / 2.0, y), text, Palette.ORANGE)
		_text(Vector2((size.x - _wide(order)) / 2.0, y + 12), order, Palette.PEARL)
		for m in l.monsters:
			if m.hunts:
				_point_at(l.position + m.middle() - position)


## An arrow at the edge of the screen towards a monster that is out of sight.
func _point_at(spot: Vector2) -> void:
	var way := -1 if spot.x < -8.0 else 1 if spot.x > size.x + 8.0 else 0
	if way == 0:
		return
	var tip := Vector2(6.0 if way < 0 else size.x - 7.0, clampf(roundf(spot.y), 70.0, 170.0))
	tip.x -= way * (int(_time / 0.25) % 2) * 2
	for i in 8:
		draw_rect(Rect2(tip - Vector2(way * i, i + 1), Vector2(1, i * 2 + 3)), Palette.INK)
	for i in range(1, 7):
		draw_rect(Rect2(tip - Vector2(way * i, i - 1), Vector2(1, i * 2 - 1)), Palette.ORANGE)


func _draw_title() -> void:
	var y := roundf(size.y * 0.36)
	_text(Vector2((size.x - _wide(_title, 4)) / 2.0, y), _title, Palette.YELLOW, 4)
	_text(Vector2((size.x - _wide(_line, 2)) / 2.0, y + 24), _line, Palette.PINK, 2)

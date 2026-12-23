class_name TouchPad
extends Control
## Thumb controls for phones: a stick that appears under the left thumb, and round
## buttons under the right one. They press the same actions as the keyboard does.

const BUTTONS := preload("res://assets/ui/buttons.png")
const STICK := preload("res://assets/ui/stick.png")
const REACH := 30.0
const DEAD := 7.0
## Fingers may land this far outside a button.
const SLACK := 9.0
const RADIUS := 30.0
## Per level: [picture, action, middle measured from the lower right corner].
const SETS := {
	1: [[0, "attack", Vector2(-48, -56)], [1, "special", Vector2(-114, -40)]],
	2: [[2, "jump", Vector2(-44, -52)], [3, "attack", Vector2(-110, -38)], [4, "swap", Vector2(-56, -122)]],
}
## The top of the screen belongs to the status bar.
const TOP := 48.0

## True on phones and tablets, and from the first touch on other devices.
var wanted := false

var _set: Array = []
var _stick_finger := -1
var _stick_home := Vector2.ZERO
var _stick_now := Vector2.ZERO
## Finger to action.
var _held := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# In a browser, "mobile" is missing and the phone is told apart by these two.
	wanted = OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")
	visibility_changed.connect(_let_go)


func show_level(number: int) -> void:
	_let_go()
	_set = SETS.get(number, [])
	queue_redraw()


func _home() -> Vector2:
	return Vector2(66, size.y - 62)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		wanted = true
		if not is_visible_in_tree():
			return
		var at: Vector2 = event.position - global_position
		if event.pressed:
			_press(event.index, at)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_stick_now = event.position - global_position
		_steer()


func _press(finger: int, at: Vector2) -> void:
	for b in _set:
		if at.distance_to(size + b[2]) < RADIUS + SLACK:
			_held[finger] = b[1]
			Input.action_press(b[1])
			queue_redraw()
			return
	if at.x < size.x * 0.5 and at.y > TOP and _stick_finger < 0:
		_stick_finger = finger
		_stick_home = at.clamp(Vector2(44, 44), size - Vector2(44, 44))
		_stick_now = at
		_steer()


func _release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_stick_now = _stick_home
		_steer()
	elif _held.has(finger):
		var action: String = _held[finger]
		_held.erase(finger)
		if not action in _held.values():
			Input.action_release(action)
		queue_redraw()


func _let_go() -> void:
	for finger in _held.keys():
		_release(finger)
	if _stick_finger >= 0:
		_release(_stick_finger)


func _steer() -> void:
	var pull := _stick_now - _stick_home
	if pull.length() > REACH:
		# The stick follows a thumb that wanders off.
		_stick_home = _stick_now - pull.limit_length(REACH)
		pull = pull.limit_length(REACH)
	var push := pull / REACH if pull.length() > DEAD else Vector2.ZERO
	for q in [["move_left", -push.x], ["move_right", push.x], ["move_up", -push.y], ["move_down", push.y]]:
		if q[1] > 0.0:
			Input.action_press(q[0], q[1])
		else:
			Input.action_release(q[0])
	queue_redraw()


func _draw() -> void:
	var home := _stick_home if _stick_finger >= 0 else _home()
	var knob := home + ((_stick_now - _stick_home).limit_length(REACH) if _stick_finger >= 0 else Vector2.ZERO)
	draw_texture_rect_region(STICK, Rect2((home - Vector2(44, 44)).round(), Vector2(88, 88)), Rect2(0, 0, 88, 88))
	draw_texture_rect_region(STICK, Rect2((knob - Vector2(18, 18)).round(), Vector2(36, 36)), Rect2(88, 0, 36, 36))
	for b in _set:
		var row := 60 if b[1] in _held.values() else 0
		draw_texture_rect_region(BUTTONS, Rect2((size + b[2] - Vector2(30, 30)).round(), Vector2(60, 60)), Rect2(b[0] * 60, row, 60, 60))

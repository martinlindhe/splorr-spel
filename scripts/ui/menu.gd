class_name Menu
extends Control
## Title, pause, "try again" and the end. Every page is a short column of buttons that
## works with fingers, mouse, keys and gamepad.

signal chosen(what: String)

enum Page { TITLE, PAUSE, LOST, END }

const PAGES := {
	Page.TITLE: [["PLAY", "level1"], ["LEVEL 2", "level2"], ["", "sound"], ["", "music"]],
	Page.PAUSE: [["CONTINUE", "continue"], ["START OVER", "retry"], ["", "sound"], ["", "music"], ["TITLE", "title"]],
	Page.LOST: [["TRY AGAIN", "retry"], ["TITLE", "title"]],
	Page.END: [["PLAY AGAIN", "level1"], ["TITLE", "title"]],
}

var page := Page.TITLE

var _time := 0.0

@onready var _burst: TextureRect = $Burst
@onready var _name: Label = $Name
@onready var _line: Label = $Line
@onready var _buttons: BoxContainer = $Buttons


func _ready() -> void:
	# A thin bright frame on black, so the line can be read on top of anything.
	var frame := StyleBoxFlat.new()
	frame.bg_color = Palette.BLACK
	frame.border_color = Palette.PLUM
	frame.set_border_width_all(1)
	frame.set_content_margin_all(5)
	frame.anti_aliasing = false
	_line.add_theme_stylebox_override("normal", frame)


func open(which: Page) -> void:
	page = which
	show()
	_burst.visible = page == Page.TITLE
	match page:
		Page.TITLE:
			_name.text = "SPLORR"
			_line.text = "BEST %06d" % Settings.best if Settings.best > 0 else "A BAND. A ROCKET. A VERY LARGE ANT."
		Page.PAUSE:
			_name.text = "PAUSE"
			_line.text = ""
		Page.LOST:
			_name.text = "KAPUT!"
			_line.text = "THE SHOW MUST GO ON"
	_fill()


func show_end(score: int, record: bool) -> void:
	open(Page.END)
	_name.text = "WHAT A SHOW!"
	_line.text = "SCORE %06d%s" % [score, "  NEW BEST!" if record else ""]


func close() -> void:
	hide()


func _fill() -> void:
	for b in _buttons.get_children():
		_buttons.remove_child(b)
		b.queue_free()
	# The title and the end keep the picture in view, so their buttons lie in a row.
	_buttons.vertical = page in [Page.PAUSE, Page.LOST]
	for entry in PAGES[page]:
		var b := Button.new()
		b.text = _label(entry[0], entry[1])
		b.custom_minimum_size = Vector2(118, 34)
		b.pressed.connect(func():
			chosen.emit(entry[1])
			if is_instance_valid(b):
				b.text = _label(entry[0], entry[1]))
		_buttons.add_child(b)
	(_buttons.get_child(0) as Button).theme_type_variation = "PrimaryButton"
	_focus_first.call_deferred()
	_place()


func _focus_first() -> void:
	if is_visible_in_tree() and _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).grab_focus()


func _label(text: String, what: String) -> String:
	match what:
		"sound":
			return "SOUND ON" if Settings.sound else "SOUND OFF"
		"music":
			return "MUSIC ON" if Settings.music else "MUSIC OFF"
	return text


func _process(delta: float) -> void:
	_time += delta
	if visible:
		_place()


## Everything lands on whole pixels, whatever size the screen has.
func _place() -> void:
	var middle := floorf(size.x / 2.0)
	var top := floorf(size.y * {Page.TITLE: 0.27, Page.PAUSE: 0.14, Page.LOST: 0.24, Page.END: 0.11}[page])
	_line.visible = _line.text != ""
	_name.reset_size()
	_line.reset_size()
	_buttons.reset_size()
	_name.scale = Vector2.ONE * (6 if page == Page.TITLE else 4)
	_name.position = Vector2(middle - floorf(_name.size.x * _name.scale.x / 2.0), top - floorf((_name.size.y - 2.5) * _name.scale.y / 2.0) + roundf(sin(_time * 2.0) * 2.0))
	_burst.position = Vector2(middle - 150, top - 55)
	_line.position = Vector2(middle - floorf(_line.size.x / 2.0), top + (42 if page == Page.TITLE else 24))
	var low := size.y - _buttons.size.y - 14.0 if not _buttons.vertical else top + 42.0
	_buttons.position = Vector2(middle - floorf(_buttons.size.x / 2.0), floorf(low))

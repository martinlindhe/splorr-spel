extends SceneTree
## Rebuilds the interface theme from the palette. Run after the font is imported:
##   godot --headless --path . --script res://tools/build_theme.gd

const P := preload("res://scripts/palette.gd")


func _init() -> void:
	var t := Theme.new()
	t.default_font = load("res://assets/font/splorr.fnt")
	t.default_font_size = 8
	t.set_color("font_color", "Label", P.PEARL)
	# Thin bright lines on black, like an old system monitor.
	_button(t, "Button", P.BLACK, P.TEAL, P.SHADE, P.ACID, P.PEARL)
	t.set_type_variation("PrimaryButton", "Button")
	_button(t, "PrimaryButton", P.WINE, P.ORCHID, P.PLUM, P.PINK, P.WHITE)
	t.set_constant("separation", "BoxContainer", 6)
	quit(ResourceSaver.save(t, "res://assets/ui/theme.tres"))


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.anti_aliasing = false
	s.set_content_margin_all(8)
	return s


func _button(t: Theme, type: String, bg: Color, border: Color, hover: Color, hover_border: Color, text: Color) -> void:
	t.set_stylebox("normal", type, _box(bg, border))
	t.set_stylebox("hover", type, _box(hover, hover_border))
	t.set_stylebox("pressed", type, _box(P.DEEP, P.ICE))
	t.set_stylebox("hover_pressed", type, _box(P.DEEP, P.ICE))
	var focus := _box(P.INK, P.LEMON)
	focus.draw_center = false
	t.set_stylebox("focus", type, focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, type, text)

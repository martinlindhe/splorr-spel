class_name Main
extends Node
## Draws the running level on a small screen, enlarges it by a whole number, and moves
## between title, levels and menus.

## The least a phone shows.
const PHONE_VIEW := Vector2i(600, 264)
## What a computer shows when the window fits it exactly.
const DESK_VIEW := Vector2i(640, 360)
## A picture is never taller than this part of its width, or than the field.
const TALLEST := 0.75
const FADE_STEPS := 6
const FADE_SECONDS := 0.07

var level: Level
## 1 for space, 2 for the band, 0 on the title screen.
var number := 0
## Points from the levels before this one.
var total := 0

var _shader := ShaderMaterial.new()
var _dim := 0.0
var _dim_goal := 0.0
var _then := Callable()
## Space on each side that a camera notch or rounded corner takes, in game pixels.
var _safe := Rect2()

var _edges := Vector4.ZERO
var _edges_wait := 0.0

@onready var picture: SubViewportContainer = $Picture
@onready var screen: SubViewport = $Picture/Screen
@onready var hud: Hud = $Interface/Hud
@onready var touch: TouchPad = $Interface/TouchPad
@onready var menu: Menu = $Interface/Menu
@onready var turn: TurnNotice = $Interface/Turn


func _ready() -> void:
	# Deferred, because Godot is still working with the old scale when it sends the signal.
	# Changing the scale right then leaves the picture cut off or with a black border.
	get_window().size_changed.connect(_fit_window, CONNECT_DEFERRED)
	_fit_window()
	_shader.shader = preload("res://scripts/picture.gdshader")
	_shader.set_shader_parameter("shades", ImageTexture.create_from_image(Palette.shades(FADE_STEPS)))
	_shader.set_shader_parameter("nearest", preload("res://assets/ui/palette_lookup.png"))
	picture.material = _shader
	menu.chosen.connect(_on_chosen)
	hud.pause_pressed.connect(pause)
	show_title()


# --- Going from one thing to the next ---------------------------------------

func show_title() -> void:
	_load(SpaceLevel.new(), 0)
	(level as SpaceLevel).start_screen()
	Sound.music("space")
	menu.open(Menu.Page.TITLE)


func start(which: int, keep_score := false) -> void:
	if not keep_score:
		total = 0
	_load(SpaceLevel.new() if which == 1 else StageLevel.new(), which)
	level.score = total
	Sound.music("space" if which == 1 else "stage")
	menu.close()
	if which == 1:
		hud.announce("LEVEL 1", "SPACE. THE LOUD ONE.")
	else:
		var stage := level as StageLevel
		stage.arrived.connect(func(): hud.announce("LEVEL 2", "LATE FOR THE GIG"))
		stage.arrive()


## The opening scene of level 2 is on. Nothing can be steered yet.
func arriving() -> bool:
	return level is StageLevel and (level as StageLevel).phase == StageLevel.Phase.ARRIVAL


func _load(next: Level, which: int) -> void:
	if level:
		level.queue_free()
		screen.remove_child(level)
	level = next
	number = which
	level.finished.connect(_on_finished)
	level.failed.connect(_on_failed)
	screen.add_child(level)
	level.set_view(_view())
	hud.show_level(level if which > 0 else null)
	touch.show_level(which)


## Fades to black, does something, and fades back in.
func fade(then: Callable) -> void:
	_dim_goal = FADE_STEPS
	_then = then


func pause() -> void:
	if number > 0 and not menu.visible and not _then.is_valid():
		menu.open(Menu.Page.PAUSE)
		Sound.play("select")


func _on_finished() -> void:
	total = level.score
	if number == 1:
		fade(func(): start(2, true))
		return
	var record := total > Settings.best
	if record:
		Settings.best = total
		Settings.write()
	# The score is in the middle now, and the band takes a bow without its status bar.
	hud.hide()
	menu.show_end(total, record)


func _on_failed() -> void:
	var here := level
	await get_tree().create_timer(1.3).timeout
	if level == here:
		menu.open(Menu.Page.LOST)


func _on_chosen(what: String) -> void:
	Sound.play("select")
	match what:
		"level1":
			fade(func(): start(1))
		"level2":
			fade(func(): start(2))
		"continue":
			menu.close()
		"retry":
			if level is StageLevel and menu.page == Menu.Page.LOST:
				fade(func():
					(level as StageLevel).retry()
					menu.close())
			else:
				var which := number
				fade(func(): start(which, true))
		"title":
			fade(show_title)
		"sound":
			Settings.sound = not Settings.sound
			Settings.write()
		"music":
			Settings.music = not Settings.music
			Settings.write()
			Sound.refresh()


func _notification(what: int) -> void:
	# A phone call or a switch to another app pauses the game.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_node_ready():
			pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		_back()


func _back() -> void:
	if menu.visible and menu.page == Menu.Page.PAUSE:
		menu.close()
	elif not menu.visible:
		pause()


# --- Screen -----------------------------------------------------------------

## Game pixels to show for a window, at a whole-number enlargement. Remaining room shows
## more of the world, up to a height where the scenery would begin to repeat.
## Phones are small, so there less has to fit and everything gets bigger. The levels are
## taller than that and move their camera up and down.
static func view_for(window: Vector2i, phone := false) -> Vector2i:
	var room := room_for(window, phone)
	return Vector2i(room.x, mini(room.y, maxi(Level.FIELD, ceili(room.x * TALLEST))))


## The whole window in game pixels. In a tall one there is more of it than the picture uses.
static func room_for(window: Vector2i, phone := false) -> Vector2i:
	var times := times_for(window, phone)
	var least := PHONE_VIEW if phone else DESK_VIEW * 3 / 4
	return Vector2i(maxi(least.x, window.x / times), maxi(least.y, window.y / times))


## Every game pixel becomes this many screen pixels wide and high. On a computer it is the
## nearest whole number: a browser's bars take a little of the height, and rounding down
## would make everything a whole step smaller for that.
static func times_for(window: Vector2i, phone := false) -> int:
	if phone:
		return maxi(1, mini(window.x / PHONE_VIEW.x, window.y / PHONE_VIEW.y))
	return maxi(1, roundi(minf(float(window.x) / DESK_VIEW.x, float(window.y) / DESK_VIEW.y)))


func _view() -> Vector2i:
	return _room() if _upright() else view_for(get_window().size, touch.wanted)


func _room() -> Vector2i:
	var window := get_window().size
	if _upright():
		# Only the notice is seen then, and it is shown large.
		return window / maxi(1, mini(window.x / 180, window.y / 320))
	return room_for(window, touch.wanted)


## How far down the picture begins, to be in the middle of a tall window.
func _drop() -> int:
	return (_room().y - _view().y) / 2


## A phone held upright. Apps are locked to landscape, but a web page cannot be.
func _upright() -> bool:
	var window := get_window().size
	return touch.wanted and window.y > window.x


## Godot's own integer scaling would leave black bars instead of filling the window.
func _fit_window() -> void:
	var window := get_window().size
	var room := _room()
	if get_window().content_scale_size != room:
		get_window().content_scale_size = room
	var times := maxf(1.0, float(window.x) / room.x)
	_safe = Rect2(Vector2.ZERO, room)
	if OS.has_feature("mobile"):
		var area := DisplayServer.get_display_safe_area()
		_safe = _safe.intersection(Rect2(Vector2(area.position) / times, Vector2(area.size) / times))
	elif OS.has_feature("web"):
		_safe = _safe.grow_individual(-_edges.x / times, -_edges.y / times, -_edges.z / times, -_edges.w / times)
	_safe = _safe.intersection(Rect2(Vector2(0, _drop()), _view()))
	if is_node_ready():
		_place_interface()


## The notch and the home bar in a browser, in screen pixels: left, top, right, bottom.
## The page measures them, see web/shell.html. They can change without a new window size.
func _check_edges(delta: float) -> void:
	_edges_wait -= delta
	if _edges_wait > 0.0:
		return
	_edges_wait = 0.5
	var seen := str(JavaScriptBridge.eval("window.safeEdges ? safeEdges() : ''")).split_floats(",")
	if seen.size() == 4 and Vector4(seen[0], seen[1], seen[2], seen[3]) != _edges:
		_edges = Vector4(seen[0], seen[1], seen[2], seen[3])
		_fit_window()


func _place_interface() -> void:
	for c: Control in [hud, touch, menu]:
		c.position = _safe.position.ceil()
		c.size = _safe.size.floor()
	turn.size = get_window().content_scale_size


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if OS.has_feature("web"):
		_check_edges(delta)
	var view := _view()
	if get_window().content_scale_size != _room():
		_fit_window()
	turn.visible = _upright()
	if turn.visible:
		pause()
	# Two spare columns cover the sub-pixel shift.
	if screen.size != view + Vector2i(2, 0):
		screen.size = view + Vector2i(2, 0)
		_place_interface()
	level.set_view(view)
	_fade(delta)
	var playing := not menu.visible or menu.page in [Menu.Page.TITLE, Menu.Page.END]
	Sound.hush(not playing)
	touch.visible = touch.wanted and not menu.visible and not arriving()
	if playing:
		var input := Controls.read() if not menu.visible else Controls.new()
		if hud.picked >= 0:
			input.pick = hud.picked
		level.tick(delta, input)
	hud.picked = -1
	picture.position = Vector2(-level.update_camera(delta if playing else 0.0), _drop())


func _fade(delta: float) -> void:
	_dim = move_toward(_dim, _dim_goal, delta / FADE_SECONDS)
	if _dim >= FADE_STEPS and _then.is_valid():
		var then := _then
		_then = Callable()
		_dim_goal = 0.0
		then.call()
	var held := 2.0 if menu.visible and menu.page in [Menu.Page.PAUSE, Menu.Page.LOST] else 0.0
	_shader.set_shader_parameter("dim", int(maxf(_dim, held)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_back()
	elif arriving() and not menu.visible and (event is InputEventScreenTouch or event is InputEventMouseButton) \
			and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		# A touch also sends a click ahead of itself, before the pause button has seen it.
		(level as StageLevel).skip_arrival()

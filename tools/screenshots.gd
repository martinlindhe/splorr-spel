extends Node
## Lets the test robots play for a moment and saves pictures to docs/images:
##   godot --path . res://tools/screenshots.tscn
## Needs a window, so it cannot run with --headless. Never touches the saved record.
## Pass "-- --out=<folder>" to save somewhere else, and "space", "stage" or "screens"
## to take only those.

var out := "res://docs/images"
var main: Main


func _ready() -> void:
	Settings.saving = false
	Settings.sound = false
	Settings.music = false
	# The pictures do not depend on whose computer this is.
	Settings.best = 0
	var parts: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		else:
			parts.append(arg)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	# The pictures are stepped by hand.
	main.set_process(false)
	_run.call_deferred(parts)


func _run(parts: Array[String]) -> void:
	for part in ["screens", "space", "stage"]:
		if parts.is_empty() or part in parts:
			await call("_" + part)
	get_tree().quit()


## Shows the present moment and saves it.
func _shot(file: String, gray := false) -> void:
	# The game pauses by itself when another window takes over.
	if main.menu.page == Menu.Page.PAUSE and file != "pause":
		main.menu.close()
	main._process(0.0)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if gray:
		img.convert(Image.FORMAT_L8)
	img.save_png("%s/%s.png" % [out, file])


func _play(seconds: float, robot: Callable) -> void:
	for i in int(seconds * 60.0):
		main.level.tick(1.0 / 60.0, robot.call(main.level))
		main.level.update_camera(1.0 / 60.0)


func _begin(which: int) -> void:
	main.start(which)
	if which == 2:
		(main.level as StageLevel)._end_arrival()
		(main.level as StageLevel)._arrival.clock = INF
	main.hud._shown = 0.0


func _still(_l: Level) -> Controls:
	return Controls.new()


func _screens() -> void:
	# The logo is stepped by hand too: first the lasers, then at rest.
	var logo := main.menu._logo
	logo.set_process(false)
	for i in 312:
		main._process(1.0 / 60.0)
		logo.tick(1.0 / 60.0)
		if i == 58:
			await _shot("title_lasers")
	logo._go(LogoShow.Act.REST)
	await _shot("title")
	_begin(2)
	_play(1.0, _still)
	main.touch.wanted = true
	main.touch.show()
	main._place_interface()
	await _shot("touch")
	main.pause()
	for i in 10:
		main._process(1.0 / 60.0)
	await _shot("pause")
	main.menu.close()
	main.touch.wanted = false


func _space() -> void:
	_begin(1)
	_play(13.0, Robots.space)
	await _shot("space")
	_play(20.5, Robots.space)
	await _shot("space_later")
	var l := main.level as SpaceLevel
	l.start_at_boss()
	l.ship.hearts = 4
	l.ship.laser = 3
	_play(5.2, Robots.space)
	await _shot("space_ant")
	await _shot("space_ant_gray", true)
	while l.boss and l.boss.wings_left() > 0:
		_play(0.1, Robots.space)
		l.ship.hearts = 4
	_play(1.4, Robots.space)
	await _shot("space_ant_head")
	while l.boss and l.boss.state != SpaceAnt.State.DYING:
		_play(0.1, Robots.space)
		l.ship.hearts = 4
	_play(1.8, Robots.space)
	await _shot("space_ant_beaten")


func _stage() -> void:
	# The band walking off in the back, and in again in front.
	main.start(2)
	_play(5.8, _still)
	await _shot("stage_arrival")
	_play(3.4, _still)
	await _shot("stage_walk_in")
	_begin(2)
	var l := main.level as StageLevel
	_play(0.8, _still)
	await _shot("stage")
	# Each of the five in the middle of an attack.
	for i in 5:
		_at(l, [560.0, 1060.0, 2350.0, 4480.0, 3990.0][i])
		l.band.pick(i)
		_play(0.7, _still)
		var hit := func(_l: Level) -> Controls:
			var c := Controls.new()
			c.attack = true
			return c
		_play(0.30, hit)
		await _shot("stage_%s" % BandMember.LIST[i].id)
	_play(1.0, _still)
	await _shot("stage_gray", true)
	# All five running and jumping in a line.
	l.band.pick(0)
	_at(l, 2280.0)
	for m in l.monsters:
		m.hp = 0
		m.queue_free()
	l.monsters.clear()
	_play(1.25, func(_l: Level) -> Controls:
		var c := Controls.new()
		c.move.x = 1.0
		c.jump = l.band.body.at.x > 2390.0 and l.band.body.on_floor
		c.jump_held = true
		return c)
	await _shot("stage_follow")
	_at(l, StageMap.ARENA * 32 + 60.0)
	_play(3.0, Robots.stage)
	await _shot("stage_arena")
	l.waves_left = 0
	for m in l.monsters:
		m.hp = 0
		m.queue_free()
	l.monsters.clear()
	_play(0.2, _still)
	_at(l, StageMap.CONCERT * 32 + 120.0)
	_play(4.0, _still)
	await _shot("concert")
	while main.menu.page != Menu.Page.END:
		_play(0.1, _still)
	for i in 130:
		main._process(1.0 / 60.0)
	await _shot("the_end")
	# The edge of a hole, without monsters in the way.
	_begin(2)
	l = main.level as StageLevel
	for m in l.monsters:
		m.hp = 0
		m.queue_free()
	l.monsters.clear()
	_at(l, StageMap.holes()[1].x - 90.0)
	_play(1.0, _still)
	await _shot("stage_hole")


func _at(l: StageLevel, x: float) -> void:
	l.band.wake_all()
	l.band.gather(Vector2(x, StageMap.FLOOR_Y))
	l.band.safe = 0.0
	l._cam = x - 280.0
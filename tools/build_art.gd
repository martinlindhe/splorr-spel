extends SceneTree
## Rebuilds every picture in res://assets from code:
##   godot --headless --path . --script res://tools/build_art.gd
## Afterwards each file is checked: palette colours only, no see-through pixels.

const Canvas := preload("res://tools/canvas.gd")
const BandArt := preload("res://tools/band_art.gd")
const FoeArt := preload("res://tools/foe_art.gd")
const WorldArt := preload("res://tools/world_art.gd")
const CityArt := preload("res://tools/city_art.gd")
const FontArt := preload("res://tools/font_art.gd")
const MiniArt := preload("res://tools/mini_art.gd")
const LogoArt := preload("res://tools/logo_art.gd")
const IconArt := preload("res://tools/icon_art.gd")
const P := preload("res://scripts/palette.gd")

const OUT := "res://assets/"

var _saved: Array[String] = []
var _done: Array[Image] = []


func _init() -> void:
	for dir in ["band", "foes", "space", "stage", "world", "fx", "ui", "font", "icon"]:
		DirAccess.make_dir_recursive_absolute(OUT + dir)
	_figures()
	_city()
	var art := WorldArt.new()
	for name in ["space_sky", "nebula", "space_far", "space_near", "space_front", "planet", "dock"]:
		_save(art.call(name), "space/%s.png" % name)
	for name in ["laser", "mega", "eye_shot", "boom", "noise", "bolt", "pickups", "dizzy"]:
		_save(art.call(name), "fx/%s.png" % name)
	for name in ["tiles", "lamp", "lamp_glow", "signs", "shine", "hole", "fence", "vending", "concert", "jukebox"]:
		_save(art.call(name), "stage/%s.png" % name)
	for name in ["buttons", "stick", "icons"]:
		_save(art.call(name), "ui/%s.png" % name)
	var mark := LogoArt.new()
	_save(mark.logo(), "ui/logo.png")
	_save(mark.focus(), "ui/logo_focus.png")
	_save(mark.glyphs(), "ui/logo_glyphs.png")
	_save(mark.bar(), "ui/logo_bar.png")
	_save(mark.bar_dim(), "ui/logo_bar_dim.png")
	_save(mark.glint(), "ui/glint.png")
	_save(mark.gleam(), "ui/gleam.png")
	_save(MiniArt.new().sheet(), "band/mini.png")
	_save(MiniArt.new().sheet(true), "band/mini_left.png")
	var icon := IconArt.new()
	_save(icon.turn(), "ui/turn.png")
	for size in [144, 180, 512]:
		_save(icon.icon(size), "icon/icon_%d.png" % size)
	for i in 3:
		_save(art.stars(i), "space/stars_%d.png" % (i + 1))
	_save(P.nearest(), "ui/palette_lookup.png")
	FontArt.build(OUT + "font/splorr.png", OUT + "font/splorr.fnt")
	quit(_check())


func _save(c, path: String) -> void:
	var img: Image = c if c is Image else c.img
	img.save_png(OUT + path)
	_saved.append(OUT + path)


func _check() -> int:
	var allowed := {}
	for c in P.ALL:
		allowed[c.to_abgr32()] = true
	var bad := 0
	for path in _saved:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		img.convert(Image.FORMAT_RGBA8)
		var wrong := 0
		var last := 0
		for v in img.get_data().to_int32_array():
			if v == last:
				continue
			last = v
			var pixel := v & 0xffffffff
			if pixel >> 24 != 0 and not allowed.has(pixel):
				wrong += 1
		if wrong > 0:
			bad += 1
			printerr("%s: %d pixels off palette or see-through" % [path, wrong])
	print("Built %d pictures, %d failed the palette check." % [_saved.size(), bad])
	return 1 if bad > 0 else 0


## Figures are slow to draw, so each sheet gets its own thread.
func _figures() -> void:
	var jobs := {}
	var roster := BandArt.roster()
	for id in roster:
		jobs["band/%s.png" % id] = func(): return BandArt.new().sheet(roster[id])
	jobs["fx/guitar.png"] = func(): return BandArt.new().guitar_sheet()
	jobs["fx/drum.png"] = func(): return BandArt.new().drum_sheet()
	jobs["fx/keyboard.png"] = func(): return BandArt.new().keyboard_sheet()
	jobs["fx/acid.png"] = func(): return FoeArt.new().acid()
	jobs["space/ship.png"] = func(): return FoeArt.new().ship()
	jobs["space/ship_leaving.png"] = func(): return FoeArt.new().ship_leaving()
	jobs["space/ship_boarding.png"] = func(): return FoeArt.new().ship_boarding()
	jobs["foes/rock_big.png"] = func(): return FoeArt.new().asteroid(52, 4)
	jobs["foes/rock_small.png"] = func(): return FoeArt.new().asteroid(28, 9)
	for name in ["jelly", "bat_eye", "flyling", "slime", "floater", "crab", "worm", "ant_wings", "ant_body", "ant_head"]:
		jobs["foes/%s.png" % name] = func(): return FoeArt.new().call(name)
	var paths := jobs.keys()
	_done.resize(paths.size())
	var task := WorkerThreadPool.add_group_task(func(i: int): _done[i] = jobs[paths[i]].call(), paths.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in paths.size():
		_save(_done[i], paths[i])
	_lineups(paths)


## The characters side by side at game size, for docs/graphics.md.
func _lineups(paths: Array) -> void:
	var count := BandArt.roster().size()
	var band := Canvas.new(count * 80, 100)
	band.rect(0, 0, band.w, band.h, P.SHADE)
	for i in count:
		band.blit(_done[i].get_region(Rect2i(0, 0, 80, 96)), i * 80, 2)
	band.img.save_png("res://docs/images/band.png")
	var foes := Canvas.new(430, 90)
	foes.rect(0, 0, foes.w, foes.h, P.SHADE)
	var x := 6
	for cell in [["foes/slime.png", 60, 48], ["foes/floater.png", 56, 68], ["foes/crab.png", 76, 56], ["foes/worm.png", 64, 76], ["foes/jelly.png", 44, 52], ["foes/bat_eye.png", 64, 48], ["foes/flyling.png", 60, 44]]:
		var img := _done[paths.find(cell[0])]
		foes.blit(img.get_region(Rect2i(0, 0, cell[1], cell[2])), x, 86 - cell[2])
		x += cell[1]
	foes.img.save_png("res://docs/images/monsters.png")
	# The ship flying, waiting on its legs, and with everybody aboard.
	var ships := Canvas.new(3 * 92, 70)
	ships.rect(0, 0, ships.w, ships.h, P.SHADE)
	var look := [["space/ship.png", 0], ["space/ship_boarding.png", 0], ["space/ship_boarding.png", 5]]
	for i in 3:
		ships.blit(_done[paths.find(look[i][0])].get_region(Rect2i(look[i][1] * 88, 0, 88, 64)), i * 92 + 2, 3)
	ships.img.save_png("res://docs/images/ship.png")


## The band and the monsters move in front of these towers, so their lights are turned
## down: the brightest by two steps, the rest by one. Warm windows stay warm instead of
## going towards red.
func _calm(c) -> Image:
	var img: Image = c.img
	var warm := {P.GOLD: P.PEACH, P.AMBER: P.TAN, P.ORANGE: P.WOOD, P.CREAM: P.SAND, P.LEMON: P.SAND, P.SAND: P.TAN, P.PEACH: P.TAN}
	for y in img.get_height():
		for x in img.get_width():
			var here := img.get_pixel(x, y)
			if here.a == 0.0:
				continue
			if warm.has(here):
				img.set_pixel(x, y, warm[here])
				continue
			for limit in [0.3, 0.42]:
				if here.get_luminance() > limit:
					here = P.DARKER[here]
			img.set_pixel(x, y, here)
	return img


func _city() -> void:
	var art := CityArt.new()
	_save(art.sky(), "world/sky.png")
	_save(art.city("far", 11, 150, 256), "world/city_far.png")
	_save(_calm(art.city("mid", 22, 110, 236)), "world/city_mid.png")
	_save(_calm(art.city("near", 33, 40, 124)), "world/city_near.png")
	_save(art.fog(61, 170, P.WINE, P.PLUM), "world/fog_far.png")
	_save(art.fog(62, 150, P.SHADE, P.DUSK), "world/fog_mid.png")
	_save(art.board_eye(), "world/board_eye.png")
	_save(art.board_noodles(), "world/board_noodles.png")
	_save(art.overhead(), "world/overhead.png")
	var file := FileAccess.open(OUT + "world/city_lights.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(art.lights))
	file.close()

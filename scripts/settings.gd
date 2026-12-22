class_name Settings
extends RefCounted
## The few things that are remembered between sessions.

const PATH := "user://splorr.cfg"

static var sound := true
static var music := true
static var best := 0
## Tests and screenshots turn this off.
static var saving := true


static func read() -> void:
	var file := ConfigFile.new()
	if not saving or file.load(PATH) != OK:
		return
	sound = file.get_value("audio", "sound", true)
	music = file.get_value("audio", "music", true)
	best = file.get_value("game", "best", 0)


static func write() -> void:
	if not saving:
		return
	var file := ConfigFile.new()
	file.set_value("audio", "sound", sound)
	file.set_value("audio", "music", music)
	file.set_value("game", "best", best)
	file.save(PATH)

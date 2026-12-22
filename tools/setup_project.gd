extends SceneTree
## Writes the display, phone and input settings to project.godot. Run again after
## changing a key below:
##   godot --headless --path . --script res://tools/setup_project.gd

## Action: [dead zone, keys, gamepad buttons, gamepad axis and direction].
const ACTIONS := {
	"move_left": [0.3, [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [JOY_AXIS_LEFT_X, -1.0]],
	"move_right": [0.3, [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [JOY_AXIS_LEFT_X, 1.0]],
	"move_up": [0.3, [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [JOY_AXIS_LEFT_Y, -1.0]],
	"move_down": [0.3, [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [JOY_AXIS_LEFT_Y, 1.0]],
	"jump": [0.5, [KEY_SPACE, KEY_W, KEY_UP], [JOY_BUTTON_A], []],
	"attack": [0.5, [KEY_J, KEY_X, KEY_CTRL], [JOY_BUTTON_X], []],
	"special": [0.5, [KEY_K, KEY_C, KEY_SPACE], [JOY_BUTTON_B], []],
	"swap": [0.5, [KEY_TAB, KEY_E, KEY_L], [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER], []],
	"pick_1": [0.5, [KEY_1], [], []],
	"pick_2": [0.5, [KEY_2], [], []],
	"pick_3": [0.5, [KEY_3], [], []],
	"pick_4": [0.5, [KEY_4], [], []],
	"pick_5": [0.5, [KEY_5], [], []],
	"pause": [0.5, [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], []],
}


func _init() -> void:
	var ink := Color("121017")
	var values := {
		"application/run/main_scene": "res://scenes/main.tscn",
		"application/boot_splash/bg_color": ink,
		"application/boot_splash/show_image": false,
		"application/config/icon": "res://assets/icon/icon_144.png",
		"display/window/size/viewport_width": 640,
		"display/window/size/viewport_height": 360,
		"display/window/size/window_width_override": 1280,
		"display/window/size/window_height_override": 720,
		"display/window/stretch/scale_mode": "integer",
		# Landscape, whichever way the phone is turned.
		"display/window/handheld/orientation": 4,
		"rendering/textures/canvas_textures/default_texture_filter": 0,
		"rendering/textures/vram_compression/import_etc2_astc": true,
		"rendering/environment/defaults/default_clear_color": ink,
		"autoload/Sound": "*res://scripts/sound.gd",
	}
	for key in values:
		ProjectSettings.set_setting(key, values[key])
	for action in ACTIONS:
		var a: Array = ACTIONS[action]
		var events: Array[InputEvent] = []
		for code in a[1]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			events.append(key)
		for index in a[2]:
			var button := InputEventJoypadButton.new()
			button.button_index = index
			button.device = -1
			events.append(button)
		if a[3]:
			var axis := InputEventJoypadMotion.new()
			axis.axis = a[3][0]
			axis.axis_value = a[3][1]
			axis.device = -1
			events.append(axis)
		ProjectSettings.set_setting("input/" + action, {"deadzone": a[0], "events": events})
	quit(ProjectSettings.save())

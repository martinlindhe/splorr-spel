extends SceneTree
## Composes every sound and both songs from code and saves them in res://assets/audio:
##   godot --headless --path . --script res://tools/build_sound.gd
##
## All waves are simple squares, triangles and noise, like an old games console.

const RATE := 22050
const OUT := "res://assets/audio/"

enum Wave { SQUARE, PULSE, TRIANGLE, SAW, SINE, NOISE }

var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_rng.seed = 99
	var jobs: Array[Callable] = [_shots, _teleport, _hits, _band, _signals, _space_song, _stage_song]
	var task := WorkerThreadPool.add_group_task(func(i: int): jobs[i].call(), jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	quit()


# --- Building blocks --------------------------------------------------------

func _buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## Adds one note that glides from one pitch to another. "curve" shapes how fast it dies.
func _tone(b: PackedFloat32Array, at: float, seconds: float, from: float, to: float, wave: Wave, volume: float, curve := 2.0, wobble := 0.0) -> void:
	var start := int(at * RATE)
	var count := mini(int(seconds * RATE), b.size() - start)
	var phase := 0.0
	var noise := 0.0
	var last := -1.0
	var seed_value := start * 7 + int(from)
	for i in count:
		var t := float(i) / count
		var freq := from * pow(to / from, t)
		if wobble > 0.0:
			freq *= 1.0 + sin(i * TAU * 7.0 / RATE) * wobble
		phase += freq / RATE
		var p := phase - floorf(phase)
		var v := 0.0
		match wave:
			Wave.SQUARE:
				v = 1.0 if p < 0.5 else -1.0
			Wave.PULSE:
				v = 1.0 if p < 0.22 else -0.6
			Wave.TRIANGLE:
				v = 4.0 * absf(p - 0.5) - 1.0
			Wave.SAW:
				v = 2.0 * p - 1.0
			Wave.SINE:
				v = sin(p * TAU)
			Wave.NOISE:
				# A new random level every cycle, so pitch sets how rough it sounds.
				if p < last:
					seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
					noise = float(seed_value >> 8 & 0xffff) / 32768.0 - 1.0
				last = p
				v = noise
		# Two milliseconds of attack keep the start free from clicks.
		b[start + i] += v * volume * pow(1.0 - t, curve) * minf(1.0, i / 44.0)


## A plucked string: noise that runs around in a loop and softens.
func _pluck(b: PackedFloat32Array, at: float, seconds: float, freq: float, volume: float, dirt := 1.0) -> void:
	var start := int(at * RATE)
	var count := mini(int(seconds * RATE), b.size() - start)
	var size := maxi(2, int(RATE / freq))
	var loop := PackedFloat32Array()
	var seed_value := int(freq * 91.0) + start
	for i in size:
		seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
		loop.append(float(seed_value >> 8 & 0xffff) / 32768.0 - 1.0)
	for i in count:
		var k := i % size
		var v := loop[k]
		loop[k] = (v + loop[(k + 1) % size]) * 0.498
		b[start + i] += clampf(v * dirt, -0.7, 0.7) * volume * minf(1.0, (count - i) / 400.0)


func _save(name: String, b: PackedFloat32Array, level := 0.8) -> void:
	var top := 0.001
	for v in b:
		top = maxf(top, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		bytes.encode_s16(i * 2, int(b[i] / top * level * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.save_to_wav(OUT + name + ".wav")


func _hz(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


# --- Sounds -----------------------------------------------------------------

func _shots() -> void:
	# Pew! Three of them, so a long burst never sounds the same twice.
	for i in 3:
		var b := _buffer(0.17)
		_tone(b, 0.0, 0.16, 1900.0 + i * 260.0, 210.0 + i * 30.0, Wave.PULSE, 0.8, 1.2)
		_tone(b, 0.0, 0.10, 3200.0 + i * 200.0, 500.0, Wave.SINE, 0.4, 1.0)
		_save("pew%d" % (i + 1), b, 0.55)
	var m := _buffer(0.9)
	_tone(m, 0.0, 0.25, 110.0, 1400.0, Wave.SAW, 0.4, 0.3)
	_tone(m, 0.2, 0.7, 1600.0, 60.0, Wave.SQUARE, 0.7, 1.2, 0.06)
	_tone(m, 0.2, 0.7, 5000.0, 300.0, Wave.NOISE, 0.4, 1.6)
	_save("mega", m, 0.8)
	var s := _buffer(0.28)
	_tone(s, 0.0, 0.12, 900.0, 2600.0, Wave.NOISE, 0.7, 0.8)
	_tone(s, 0.05, 0.22, 420.0, 130.0, Wave.SINE, 0.8, 1.4, 0.12)
	_save("spit", s, 0.6)


func _teleport() -> void:
	# Blirp! Two quick chirps upwards and a shimmer that dies away.
	var b := _buffer(1.0)
	_tone(b, 0.0, 0.08, 380.0, 1500.0, Wave.SINE, 0.9, 0.6)
	_tone(b, 0.09, 0.11, 700.0, 2900.0, Wave.SINE, 0.9, 0.7)
	_tone(b, 0.09, 0.09, 350.0, 1450.0, Wave.PULSE, 0.25, 1.0)
	for k in 9:
		_tone(b, 0.26 + k * 0.07, 0.10, _hz(84 + [0, 7, 3, 10, 5, 12, 7, 15, 12][k]), _hz(86 + [0, 7, 3, 10, 5, 12, 7, 15, 12][k]), Wave.TRIANGLE, 0.28 - k * 0.022, 1.6)
	_save("blirp", b, 0.4)


func _hits() -> void:
	var t := _buffer(0.16)
	_tone(t, 0.0, 0.15, 2400.0, 2250.0, Wave.TRIANGLE, 0.7, 3.0)
	_tone(t, 0.0, 0.12, 3710.0, 3650.0, Wave.SINE, 0.5, 3.0)
	_save("tink", t, 0.4)
	var h := _buffer(0.12)
	_tone(h, 0.0, 0.11, 700.0, 160.0, Wave.SQUARE, 0.6, 2.0)
	_tone(h, 0.0, 0.07, 5000.0, 1500.0, Wave.NOISE, 0.6, 2.0)
	_save("hit", h, 0.5)
	var p := _buffer(0.3)
	_tone(p, 0.0, 0.10, 240.0, 900.0, Wave.SINE, 0.8, 0.8)
	_tone(p, 0.07, 0.22, 4000.0, 300.0, Wave.NOISE, 0.7, 2.0)
	_save("pop", p, 0.6)
	var b := _buffer(0.8)
	_tone(b, 0.0, 0.8, 3000.0, 90.0, Wave.NOISE, 0.9, 2.0)
	_tone(b, 0.0, 0.5, 140.0, 34.0, Wave.SINE, 0.9, 1.5)
	_save("boom", b, 0.75)
	var big := _buffer(2.6)
	for k in 5:
		_tone(big, k * 0.28, 0.9, 2600.0 - k * 300.0, 70.0, Wave.NOISE, 0.7, 2.0)
	_tone(big, 1.2, 1.4, 2000.0, 40.0, Wave.NOISE, 1.0, 1.4)
	_tone(big, 1.2, 1.3, 120.0, 24.0, Wave.SINE, 1.2, 1.2)
	_save("bigboom", big, 0.95)
	var u := _buffer(0.35)
	_tone(u, 0.0, 0.16, 520.0, 260.0, Wave.SQUARE, 0.7, 0.8)
	_tone(u, 0.14, 0.2, 300.0, 110.0, Wave.SQUARE, 0.7, 1.2)
	_save("hurt", u, 0.6)
	# A wing tears off: a rip, then a falling whistle.
	var w := _buffer(0.9)
	_tone(w, 0.0, 0.18, 6000.0, 1200.0, Wave.NOISE, 0.8, 1.0)
	_tone(w, 0.12, 0.75, 1500.0, 260.0, Wave.TRIANGLE, 0.6, 1.0, 0.03)
	_save("wing", w, 0.7)
	var r := _buffer(1.3)
	_tone(r, 0.0, 1.3, 95.0, 58.0, Wave.SAW, 0.8, 0.8, 0.10)
	_tone(r, 0.0, 1.2, 142.0, 80.0, Wave.SQUARE, 0.4, 0.9, 0.07)
	_tone(r, 0.0, 1.0, 1400.0, 500.0, Wave.NOISE, 0.35, 1.0)
	_save("roar", r, 0.8)


func _band() -> void:
	# A power chord for a guitar in the head.
	var g := _buffer(0.8)
	for n in [40, 47, 52]:
		_pluck(g, 0.0, 0.8, _hz(n), 0.7, 3.0)
	_tone(g, 0.0, 0.07, 900.0, 120.0, Wave.SQUARE, 0.5, 1.5)
	_save("guitar", g, 0.75)
	var d := _buffer(0.35)
	_tone(d, 0.0, 0.3, 210.0, 60.0, Wave.SINE, 1.0, 2.0)
	_tone(d, 0.0, 0.14, 6000.0, 2000.0, Wave.NOISE, 0.4, 2.5)
	_save("drum", d, 0.8)
	# An old tape keyboard, a little out of tune.
	var c := _buffer(0.7)
	for n in [60, 63, 67, 72]:
		_tone(c, 0.0, 0.7, _hz(n), _hz(n) * 0.985, Wave.SAW, 0.3, 1.6, 0.012)
	_tone(c, 0.0, 0.05, 3000.0, 900.0, Wave.NOISE, 0.5, 1.5)
	_save("keys", c, 0.55)
	# One low string and a crack of lightning.
	var z := _buffer(0.6)
	_pluck(z, 0.0, 0.6, _hz(28), 0.9, 2.5)
	_tone(z, 0.0, 0.45, 82.0, 41.0, Wave.SAW, 0.5, 1.5)
	_tone(z, 0.0, 0.18, 7000.0, 900.0, Wave.NOISE, 0.5, 1.6)
	_save("bass", z, 0.7)
	# The guitarist sings a high note while the guitar flies off.
	var y := _buffer(0.5)
	_tone(y, 0.0, 0.12, 392.0, 587.0, Wave.SAW, 0.5, 0.3)
	_tone(y, 0.09, 0.4, 587.0, 587.0, Wave.SAW, 0.5, 0.9, 0.03)
	_tone(y, 0.09, 0.4, 1174.0, 1174.0, Wave.SINE, 0.35, 1.0, 0.03)
	_tone(y, 0.0, 0.19, 500.0, 1700.0, Wave.NOISE, 0.3, 1.2)
	_save("sing", y, 0.5)
	# The noise box: bleeps tumbling over a buzz.
	var q := _buffer(0.5)
	for k in 6:
		var f: float = [880.0, 330.0, 1320.0, 220.0, 1760.0, 440.0][k]
		_tone(q, k * 0.055, 0.09, f, f * (1.8 if k % 2 else 0.5), Wave.SQUARE, 0.5, 0.8)
	_tone(q, 0.0, 0.48, 70.0, 140.0, Wave.SAW, 0.5, 1.0, 0.08)
	_tone(q, 0.0, 0.4, 900.0, 4000.0, Wave.NOISE, 0.25, 1.0)
	_save("noise", q, 0.6)
	var t := _buffer(0.2)
	_tone(t, 0.0, 0.19, 500.0, 1700.0, Wave.NOISE, 0.6, 1.2)
	_save("throw", t, 0.35)


func _signals() -> void:
	var j := _buffer(0.18)
	_tone(j, 0.0, 0.17, 230.0, 620.0, Wave.SQUARE, 0.5, 1.2)
	_save("jump", j, 0.35)
	var p := _buffer(0.3)
	for k in 3:
		_tone(p, k * 0.06, 0.16, _hz(76 + [0, 4, 7][k]), _hz(76 + [0, 4, 7][k]), Wave.PULSE, 0.5, 1.5)
	_save("pickup", p, 0.45)
	var w := _buffer(0.6)
	for k in 6:
		_tone(w, k * 0.07, 0.2, _hz(64 + [0, 4, 7, 12, 16, 19][k]), _hz(64 + [0, 4, 7, 12, 16, 19][k]), Wave.SQUARE, 0.5, 1.4)
	_save("power", w, 0.5)
	var s := _buffer(0.16)
	_tone(s, 0.0, 0.07, 520.0, 780.0, Wave.TRIANGLE, 0.8, 0.8)
	_tone(s, 0.06, 0.09, 780.0, 1180.0, Wave.TRIANGLE, 0.8, 1.0)
	_save("swap", s, 0.5)
	var f := _buffer(0.8)
	for k in 4:
		_tone(f, k * 0.15, 0.3, _hz(60 - k * 3), _hz(58 - k * 3), Wave.SQUARE, 0.5, 1.0, 0.02)
	_save("faint", f, 0.6)
	var c := _buffer(1.0)
	for k in 5:
		_tone(c, k * 0.11, 0.4, _hz([67, 71, 74, 79, 83][k]), _hz([67, 71, 74, 79, 83][k]), Wave.TRIANGLE, 0.6, 1.5)
	_save("checkpoint", c, 0.6)
	var l := _buffer(0.5)
	_tone(l, 0.0, 0.5, 5000.0, 400.0, Wave.NOISE, 0.7, 1.6)
	_tone(l, 0.05, 0.3, 300.0, 700.0, Wave.SINE, 0.5, 1.2)
	_save("splash", l, 0.55)
	var e := _buffer(0.1)
	_tone(e, 0.0, 0.09, 880.0, 1320.0, Wave.PULSE, 0.6, 1.0)
	_save("select", e, 0.4)


# --- Songs ------------------------------------------------------------------

func _kick(b: PackedFloat32Array, at: float, volume: float) -> void:
	_tone(b, at, 0.16, 150.0, 42.0, Wave.SINE, volume, 1.6)


func _snare(b: PackedFloat32Array, at: float, volume: float) -> void:
	_tone(b, at, 0.13, 7000.0, 4000.0, Wave.NOISE, volume * 0.8, 1.8)
	_tone(b, at, 0.07, 240.0, 160.0, Wave.TRIANGLE, volume, 1.6)


func _hat(b: PackedFloat32Array, at: float, volume: float) -> void:
	_tone(b, at, 0.035, 10500.0, 9500.0, Wave.NOISE, volume, 1.5)


## Plays a line of notes, one per step. 0 is a rest.
func _line(b: PackedFloat32Array, at: float, step: float, notes: Array, wave: Wave, volume: float, length := 0.9, curve := 0.9) -> void:
	for i in notes.size():
		if notes[i] > 0:
			_tone(b, at + i * step, step * length, _hz(notes[i]), _hz(notes[i]), wave, volume, curve)


## Silly bouncing space march: 8 bars at 126 beats a minute.
func _space_song() -> void:
	var beat := 60.0 / 126.0
	var half := beat / 2.0
	var bar := beat * 4.0
	var b := _buffer(bar * 8.0)
	var roots := [40, 40, 45, 45, 43, 43, 38, 47]
	var tune := [
		[76, 0, 79, 0, 76, 0, 71, 0], [74, 74, 0, 71, 67, 0, 0, 0],
		[72, 0, 76, 0, 81, 0, 79, 0], [76, 0, 72, 0, 69, 0, 0, 0],
		[74, 0, 79, 0, 83, 0, 79, 0], [81, 79, 78, 76, 74, 0, 71, 0],
		[69, 0, 74, 0, 78, 0, 81, 0], [83, 0, 82, 0, 81, 0, 79, 78],
	]
	for i in 8:
		var at := i * bar
		var r: int = roots[i]
		# Oompah bass, a chord on the off-beats, and a wobbly lead.
		_line(b, at, half, [r, 0, r + 7, 0, r, 0, r + 7, r + 12], Wave.TRIANGLE, 0.55, 0.8, 0.6)
		var third := 4 if i >= 2 and i != 7 and r != 45 else 3
		for k in [1, 3, 5, 7]:
			for n in [r + 24, r + 24 + third, r + 31]:
				_tone(b, at + k * half, 0.07, _hz(n), _hz(n), Wave.PULSE, 0.07, 1.0)
		for k in 8:
			if tune[i][k] > 0:
				_tone(b, at + k * half, half * 1.3, _hz(tune[i][k]), _hz(tune[i][k]), Wave.SQUARE, 0.15, 1.1, 0.012)
		for k in 16:
			_tone(b, at + k * half * 0.5, 0.05, _hz(r + 36 + [0, 7, 12, 7][k % 4]), _hz(r + 36 + [0, 7, 12, 7][k % 4]), Wave.SINE, 0.05, 1.0)
		for k in 4:
			_kick(b, at + k * beat, 0.6)
			_hat(b, at + k * beat + half, 0.16)
		_snare(b, at + beat, 0.3)
		_snare(b, at + beat * 3.0, 0.3)
	_save("space", b, 0.7)


## Garage rock for the band: 8 bars at 152 beats a minute.
func _stage_song() -> void:
	var beat := 60.0 / 152.0
	var half := beat / 2.0
	var bar := beat * 4.0
	var b := _buffer(bar * 8.0)
	var roots := [40, 40, 43, 45, 40, 40, 47, 45]
	var tune := [
		[64, 0, 67, 69, 0, 67, 64, 0], [0, 0, 64, 67, 69, 70, 69, 67],
		[71, 0, 71, 69, 67, 0, 69, 0], [69, 0, 0, 0, 72, 71, 69, 67],
		[76, 0, 74, 71, 0, 69, 71, 0], [0, 0, 64, 67, 69, 70, 71, 74],
		[78, 0, 76, 74, 71, 0, 74, 0], [76, 74, 72, 69, 67, 69, 67, 62],
	]
	for i in 8:
		var at := i * bar
		var r: int = roots[i]
		_line(b, at, half, [r, r, r, r + 12, r, r, r + 10, r + 7], Wave.TRIANGLE, 0.5, 0.85, 0.6)
		for k in [0, 1, 3, 4, 6, 7]:
			var ring := half * (1.6 if k in [1, 4] else 0.8)
			for n in [r + 12, r + 19]:
				_pluck(b, at + k * half, ring, _hz(n), 0.17, 3.0)
		for k in 8:
			if tune[i][k] > 0:
				_tone(b, at + k * half, half * 1.2, _hz(tune[i][k]), _hz(tune[i][k]), Wave.PULSE, 0.15, 0.9, 0.01)
		for k in 8:
			_hat(b, at + k * half, 0.2 if k % 2 == 0 else 0.12)
		for k in [0, 3, 4]:
			_kick(b, at + k * half * 1.0 + (beat * 2.0 - half * 4.0), 0.65)
		for k in [2, 6]:
			_snare(b, at + k * half, 0.45)
		if i == 7:
			for k in 4:
				_snare(b, at + beat * 3.0 + k * half * 0.5, 0.35)
	_save("stage", b, 0.75)

class_name SpaceFoe
extends Sprite2D
## One monster or rock in the second level.

const KINDS := {
	"jelly": {"art": preload("res://assets/foes/jelly.png"), "frames": 6, "step": 0.11, "radius": 16.0, "hp": 2, "score": 100, "speed": 62.0},
	"bat_eye": {"art": preload("res://assets/foes/bat_eye.png"), "frames": 6, "step": 0.07, "radius": 14.0, "hp": 4, "score": 200, "speed": 130.0},
	"flyling": {"art": preload("res://assets/foes/flyling.png"), "frames": 4, "step": 0.04, "radius": 13.0, "hp": 1, "score": 150, "speed": 175.0},
	"rock_big": {"art": preload("res://assets/foes/rock_big.png"), "frames": 8, "step": 0.16, "radius": 21.0, "hp": 6, "score": 150, "speed": 58.0},
	"rock_small": {"art": preload("res://assets/foes/rock_small.png"), "frames": 8, "step": 0.09, "radius": 10.0, "hp": 1, "score": 50, "speed": 95.0},
}
const TONES := {
	"jelly": Palette.PINK, "bat_eye": Palette.PEARL, "flyling": Palette.ORANGE,
	"rock_big": Palette.MIST, "rock_small": Palette.MIST,
}

var kind := ""
var at := Vector2.ZERO
var vel := Vector2.ZERO
var hp := 1
var radius := 10.0
## Pickup it leaves behind, or -1.
var drop := -1
## Set for one frame when a bat eye wants to shoot.
var wants_shot := false

var _age := 0.0
var _white := 0.0
var _home := 0.0
var _reload := 1.0


func _init(what: String, where: Vector2) -> void:
	kind = what
	at = where
	_home = where.y
	var k: Dictionary = KINDS[kind]
	texture = k.art
	hframes = k.frames
	hp = k.hp
	radius = k.radius
	vel = Vector2(-k.speed, 0)


func tick(delta: float, hero: Vector2, width: float) -> void:
	_age += delta
	_white = maxf(0.0, _white - delta)
	wants_shot = false
	match kind:
		"jelly":
			at.y = _home + sin(_age * 2.2) * 34.0
		"flyling":
			# Leans towards the ship, but cannot turn around.
			vel.y = move_toward(vel.y, clampf((hero.y - at.y) * 2.0, -75.0, 75.0), 190.0 * delta)
		"bat_eye":
			# Flies in, hovers and stares for a while, then leaves.
			var stay := _age < 7.0
			var goal := width * 0.76 if stay else -80.0
			vel.x = clampf((goal - at.x) * 1.6, -130.0, 130.0)
			at.y = _home + sin(_age * 1.5) * 48.0
			if stay and absf(at.x - goal) < 60.0:
				_reload -= delta
				if _reload <= 0.0:
					_reload = 1.7
					wants_shot = true
	at += vel * delta
	var k: Dictionary = KINDS[kind]
	frame = int(_age / k.step) % int(k.frames)
	position = at.round()
	Level.flash(self, _white > 0.0)


## Returns true when this was the last hit it could take.
func hit(damage: int) -> bool:
	hp -= damage
	_white = 0.07
	return hp <= 0


func points() -> int:
	return KINDS[kind].score

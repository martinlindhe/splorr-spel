class_name Controls
extends RefCounted
## What the player wants right now. The levels only read this, so keys, gamepad, touch
## and the test robots all steer them in the same way.

var move := Vector2.ZERO
var attack := false
var special := false
var jump := false
var jump_held := false
var swap := false
## Band member to switch to, or -1.
var pick := -1


static func read() -> Controls:
	var c := Controls.new()
	c.move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	c.attack = Input.is_action_pressed("attack")
	c.special = Input.is_action_just_pressed("special")
	c.jump = Input.is_action_just_pressed("jump")
	c.jump_held = Input.is_action_pressed("jump")
	c.swap = Input.is_action_just_pressed("swap")
	for i in BandMember.LIST.size():
		if Input.is_action_just_pressed("pick_%d" % (i + 1)):
			c.pick = i
	return c

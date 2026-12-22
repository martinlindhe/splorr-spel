class_name AntShape
extends RefCounted
## Where the space ant's six wings sit, shared by the art and the game. Seen facing
## right, measured from the middle of the chest: 0 to 2 point up and 3 to 5 down, each
## from the front one to the back one.

const ROOTS: Array[Vector2] = [
	Vector2(14, -16), Vector2(6, -19), Vector2(-3, -17),
	Vector2(14, 14), Vector2(6, 17), Vector2(-3, 15),
]
const ANGLES: Array[float] = [-0.95, -1.55, -2.2, 0.95, 1.55, 2.2]
const REACH := 66.0


## Middle of the broad part of a wing, for an ant that faces left.
static func target(wing: int) -> Vector2:
	var at := ROOTS[wing] + Vector2.from_angle(ANGLES[wing]) * REACH * 0.66
	return Vector2(-at.x, at.y)

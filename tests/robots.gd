class_name Robots
extends RefCounted
## Simple players that steer the levels in tests and screenshots.


## Lines up with the nearest target, keeps shooting and steers away from acid.
static func space(l: SpaceLevel) -> Controls:
	var c := Controls.new()
	c.attack = true
	c.special = l.ship.energy >= Ship.MAX_ENERGY and (l.boss != null or l.foes.size() > 2)
	var at := l.ship.at + Ship.MUZZLE
	var goal := Vector2(130, l.ship.at.y)
	var best := INF
	for f in l.foes:
		if f.at.x > at.x + 10.0 and f.at.x < best:
			best = f.at.x
			goal.y = f.at.y - Ship.MUZZLE.y
	if l.boss:
		var target := l.boss.at + SpaceAnt.HEAD
		for i in 6:
			if l.boss.wings[i] > 0:
				target = l.boss.at + AntShape.target(i)
				break
		goal.y = target.y - Ship.MUZZLE.y
	for p in l._pickups:
		if p.at.x < 330.0 and p.at.x > 40.0:
			goal = p.at
	var push := (goal - l.ship.at) / 22.0
	for a in l._acid:
		var gap: Vector2 = l.ship.at - a.at
		if gap.length() < 74.0 and a.at.x > l.ship.at.x - 20.0:
			push += Vector2(0, 2.4 if gap.y >= 0.0 else -2.4)
	for f in l.foes:
		var gap := l.ship.at - f.at
		if gap.length() < f.radius + 52.0:
			push += gap.normalized() * 2.0
	c.move = push.limit_length()
	return c


## Runs to the right, jumps over holes and walls, and throws at whatever is ahead. Now
## and then it stops fighting and just runs on, so one monster cannot hold it up.
static func stage(l: StageLevel) -> Controls:
	var c := Controls.new()
	var b := l.band.body
	var arena := l.phase == StageLevel.Phase.ARENA
	var brave := not arena and fmod(l.time, 7.0) > 4.5
	c.move.x = 1.0
	var near: Monster = null
	for m in l.monsters:
		var gap := m.body.at.x - b.at.x
		if arena or (absf(gap) < 210.0 and absf(m.body.at.y - b.at.y) < 130.0):
			if near == null or absf(gap) < absf(near.body.at.x - b.at.x):
				near = m
	if near:
		var gap := near.body.at.x - b.at.x
		var toward := 1.0 if gap >= 0.0 else -1.0
		c.attack = l.band.facing() == int(toward)
		if arena or not brave:
			# Keep some distance, but turn towards it before throwing.
			if absf(gap) < 60.0:
				c.move.x = -toward if fmod(l.time, 1.2) < 0.7 else toward
			else:
				c.move.x = toward if absf(gap) > 130.0 or not c.attack else 0.0
			c.jump = b.on_floor and fmod(l.time, 1.6) < 0.1
	var ahead := signf(c.move.x)
	if ahead != 0.0 and b.on_floor:
		var hole := l.map.floor_between(b.at.x + ahead * 22.0, 4.0, b.at.y, b.at.y + 200.0, false) == INF
		var wall := l.map.blocked(b.at + Vector2(ahead * 14.0, -1), 9.0, 54.0)
		if (hole or wall) and ahead < 0.0:
			c.move.x = 0.0
		elif hole or wall:
			c.jump = true
	elif not b.on_floor and b.vel.x > 60.0 and not arena:
		# Finish the jump.
		c.move.x = 1.0
	c.jump_held = c.jump or b.vel.y < 0.0
	return c
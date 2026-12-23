# Level 1: space

A side scroller. The band is on its way to its concert in a flying saucer, which flies to the right by
itself. The player steers it around the screen and shoots.

![Level 1](images/space_later.png)

## The ship

| Thing | How it works |
| --- | --- |
| Hearts | 5. After a hit the ship blinks and is safe for 1.6 seconds |
| Laser | Hold the attack button. Three strengths: one, two or three beams |
| Mega beam | Fill the power bar by shooting monsters, then press special. It goes through everything and wipes out acid |

A hit also takes away one laser strength.

Pickups: a **heart** gives one heart back, **laser** ("MORE PEW!") adds a beam, a
**battery** fills almost half the power bar. The last monster of some groups carries one.

## Monsters

| Monster | Hits | What it does |
| --- | --- | --- |
| Jelly | 2 | Bobs along |
| Bat eye | 4 | Flies in and shoots at the ship |
| Flyling | 1 | Fast, in swarms |
| Big rock | 6 | Splits into three small ones |
| Small rock | 1 | Just in the way |

The groups are listed in `WAVES` in `scripts/space/space_level.gd`: when, what, how high,
how many.

## The space ant

![The space ant](images/space_ant.png)

It arrives after 66 seconds (`BOSS_TIME`), hovers on the right and spits fans of acid
(145 pixels a second, `ACID_SPEED`).

1. **Shoot off all six wings.** Each takes 11 hits and has its own bar at the top.
2. While any wing is left, shots bounce off the head with a "tink".
3. With half of the wings gone it starts to lunge at the ship.
4. With no wings left it can be **shot in the head** (36 hits), and then it dies.

The third wing shot off leaves a heart, the fifth a battery. Numbers are at
the top of `scripts/space/space_ant.gd`; where the wings sit is in `ant_shape.gd`.

If the ship is lost, "TRY AGAIN" starts the level over. With the ant beaten the
ship flies on, and lands in the city of [level 2](level-2-band.md).

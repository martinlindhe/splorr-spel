# Splorr

A silly pixel game for phones, made in Godot 4.8. A band flies
through space, shoots down a very large ant, lands in a rainy city and has to fight its way
to its own concert.

![Title](images/title.png)

| Page | What it covers |
| --- | --- |
| [level-1-space.md](level-1-space.md) | The spaceship, its lasers, the monsters and the space ant |
| [level-2-band.md](level-2-band.md) | The five band members, switching, attacks, monsters, the concert |
| [controls.md](controls.md) | Touch, keyboard and gamepad |
| [graphics.md](graphics.md) | Palette, screen, layers, animation and how pictures are made |
| [audio.md](audio.md) | Sound effects and music |
| [web.md](web.md) | The version for browsers, and how to get it onto an iPhone |
| [development.md](development.md) | Running, testing, rebuilding, and exporting to iPhone and Android |

## How the game hangs together

- `scenes/main.tscn` with `scripts/main.gd` draws the running level on a small screen,
  enlarges it, and moves between title, levels and menus.
- Each level is a `Level` (`scripts/level.gd`). It is moved on by hand with
  `tick(delta, controls)`, so tests can play it without a window.
- `scripts/controls.gd` holds what the player wants this frame. Fingers, keys, gamepad and
  the test robots all end up there.
- `scripts/settings.gd` saves sound, music and the best score in `user://splorr.cfg`.

The score from level 1 is carried over to level 2, and is kept when level 2 is
started over. Level 2 can also be started directly from the title.

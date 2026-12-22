# Graphics

## Palette

Everything on screen uses the 46 colors of
[New Worlds 46](https://lospec.com/palette-list/new-worlds-46) by Count Moriarty, in
`scripts/palette.gd`. `DARKER` says which color is one step darker, and is used for fades
and dying sparks.

## Characters at game size

![The band](images/band.png)
![Monsters](images/monsters.png)

The five are drawn after the stage costumes of a real band. Each has a silhouette of its own:
wide hat and tulle, ear flaps, straw, ruff, fur cap.

## Screen

- The game is drawn on a small screen and enlarged by a whole number. A 2400×1080 phone
  shows 800×360 pixels at 3×, an iPhone with 2556×1179 shows 852×393 at 3×.
- Room beyond 640×360 shows more of the world. Nothing is stretched. (`Main.view_for`)
- The camera moves by parts of a pixel without jitter: the picture is two columns too wide
  and is shifted inside the window.
- `scripts/picture.gdshader` snaps see-through rain back to the palette and does the fades.

## Layers

Level 1: sky (still), three rows of towers with fog between them, rain, the street, the
band, rain, and dark cables and leaves at the top. The lights of the two nearer rows are
turned down when the art is built, so that the band and the monsters stand out.

Level 2: planet (still), haze, far rocks and stations, near rocks, the game, dark wreckage
at the very top.

Grayscale pictures for checking the contrast: [level 1](images/stage_gray.png),
[level 2](images/space_ant_gray.png).

## Animation

Every frame is drawn; nothing is rotated or stretched while the game runs. Each band member
has 71 frames in each direction: 8 for running, separate throws for standing, running and
jumping, and more for idling, being hurt, sitting out and playing at the concert.

## How the pictures are made

There are no hand-painted files. Scripts in `tools/` draw every picture from shapes:

| Script | Draws |
| --- | --- |
| `figure.gd` | Shared shapes and shading, light from the top left |
| `band_art.gd` | The band and what it throws |
| `foe_art.gd` | Ship, monsters, rocks, the space ant |
| `world_art.gd` | Space, street, concert, effects, buttons |
| `city_art.gd` | Sky and towers |
| `font_art.gd` | The pixel font (English letters only) |

`build_art.gd` runs them all and fails if a single pixel is off the palette or see-through.

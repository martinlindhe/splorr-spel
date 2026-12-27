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

## The ship

![The ship](images/ship.png)

Drawn in the spirit of the saucers and submarines of sixties television, with details of its own: a
flat disc with a sharp nose, a raked band of windows with one of the band in each, an amber bubble
on the roof, a swept fin, and a ring of running lights below. Drawn poses: level, climbing, diving,
bubble flashing, and hit, when cabin and bubble turn red. Parked, it stands on two legs with
its lights off. (`FoeArt.ship` in `tools/foe_art.gd`)

## The logo

![Title](images/title.png)

The title screen shows the band's own SPLORR logo, redrawn as pixels after their poster:
round, fat letters cut by a bar that runs to both edges of the screen, however wide it is.
Chrome in flat bands and a purple neon ring give it an eighties look. The bar glitters a little now and then, never in a rhythm: small
stars open and close on it, and sometimes a gleam runs along it first
(`scripts/ui/logo_glitter.gd`). Small lights also twinkle on the edges of the letters. It is the only picture with letters in it; all other text uses the
pixel font.

![The lasers](images/title_lasers.png)

When the title opens, two lasers from the upper corners of the screen burn the logo out of
blocks of 16 pixels, from both ends to the O. The letters are white-hot where the beams just
were, sparks fly, and it ends with stars all over. Then the logo rests. Every few seconds,
never in a rhythm, one of its tricks comes round (`scripts/ui/logo_show.gd`):

- **Shine:** a band of light sweeps past.
- **Short of power:** the logo is a hologram that sags to blue lines, then to an outline, and
  goes out for a moment. It never blinks more than three times a second, which is hard on
  the eyes.
- **Bad cable:** blue and pink slide apart, pieces land in the wrong place or are lost, and
  columns smear sideways.
- **Scramble:** the letters turn into invented signs and are put right one by one.
- **Blur and teleport:** the logo blurs into ever bigger blocks, the blocks go out one by one
  and the bar closes towards the middle. Nothing is left for three to four seconds. Then, with
  a "blirp", a star flashes, the bar shoots out and the letters arrive in columns of light.

![The hologram short of power, the bad cable, the scramble and the teleport](images/title_glitches.png)

All frames are drawn beforehand in the game's colors (`focus()` and `glyphs()` in
`tools/logo_art.gd`); the code only picks pieces of them and moves them by whole pixels.
## The start screen

- The tagline is "SPACE FARMER". The best score is shown under it once there is one.
- Three layers of stars drift by behind the planet, the dimmest slowest. They are on the
  start screen only. (`SpaceLevel.start_screen`)
- The band walks in along a landing dock, 22 pixels tall, and hops into the ship one after
  the other. They drop in through the roof, and each head shows up in a window of its own. Then the ship takes off and flies for a
  while, dashes away, and the next dock drifts in with an empty ship.
  (`scripts/space/boarding.gd`)
- The miniatures are drawn pixel by pixel in `tools/mini_art.gd`, not shrunk.

## Screen

- The game is drawn on a small screen and enlarged by a whole number. A 1920×1080 screen
  shows 640×360 pixels at 3×. Nothing is stretched. (`Main.view_for`)
- Other windows on a computer, also in a browser, get the whole number nearest to an exact
  fit (`Main.times_for`). A maximized browser on a 2560×1440 screen shows 640×325 at 4×,
  as large as the game's own full screen. Room to spare shows more of the world, and when
  there is less than 360 pixels of height the camera moves up and down.
- In a tall window the picture is at most three quarters as high as it is wide, and sits in
  the middle. More than that would only repeat the scenery.
- Phones are small, so there only 600×264 pixels have to fit (`Main.PHONE_VIEW`) and
  everything gets larger: a 2400×1080 phone shows 600×270 at 4×, an iPhone with 2556×1179
  shows 639×294 at 4×. The levels are 360 pixels tall, so on phones their camera also moves
  up and down, with the ship or with the band. Menus and texts move closer together.
- The camera moves by parts of a pixel without jitter: the picture is two columns too wide
  and is shifted inside the window.
- `scripts/picture.gdshader` snaps see-through rain back to the palette and does the fades.
- The rings of light around the street lamps (`lamp_glow.png`) are drawn half see-through, so the
  city, the ship and the small band stay visible behind them. The same shader snaps the mix to
  the palette. How much they cover is `LIGHT` in `scripts/stage/stage_map.gd`.

## Layers

Level 1: planet (still), haze, far rocks and stations, near rocks, the game, dark wreckage
at the very top.

Level 2: sky (still), three rows of towers with fog between them, rain, the street, the
band, rain, and dark cables and leaves at the top. The lights of the two nearer rows are
turned down when the art is built, so that the band and the monsters stand out.

Grayscale pictures for checking the contrast: [level 1](images/space_ant_gray.png),
[level 2](images/stage_gray.png).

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
| `logo_art.gd` | The SPLORR logo on the title screen and its glitter |
| `mini_art.gd` | The band in miniature on the start screen |
| `icon_art.gd` | The app icon in three sizes, and the phone on the "turn your phone" notice |

`build_art.gd` runs them all and fails if a single pixel is off the palette or see-through.

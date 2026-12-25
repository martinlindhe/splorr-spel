# Level 2: the band

A side-scrolling platformer. The player steers one of five band members and the other four
follow.

## The arrival

![The small ones walk off](images/stage_arrival.png)
![The big ones walk in](images/stage_walk_in.png)

The level begins with a scene of about ten seconds:

1. The ship flies in from the left and lands on a dock behind the street.
2. The five climb out through the roof, one by one, as miniatures, and walk off to the left.
   Their windows go empty as they leave.
3. When the last one is nearly out of sight they walk in again from the left, in front and at
   full size. At their places the level is announced and the player takes over.

The monsters stand still until then, and the touch buttons and portraits stay hidden. Jump,
attack, the special attack or a tap anywhere skips the scene, but a button held down since
before does not. It can be paused. "START OVER" plays it again; "TRY AGAIN" from a jukebox does not.

The ship and the miniatures are in `scripts/stage/arrival.gd`, where every place follows from
the clock alone. `StageLevel.arrive()` starts the scene and `Band.walk_in()` moves the big ones.
Afterwards the ship stays on its dock, which slides by a little slower than the street.
The miniatures have a sheet of their own for walking left (`assets/band/mini_left.png`), so
that the light still comes from the top left.

## The band

![The band](images/band.png)

| Member | Attack | Good at |
| --- | --- | --- |
| Guitarist and singer: black hat, painted face, silver shawl, tulle and a horn | Sings and throws a **guitar** in an arc, 3 damage | The hardest hit |
| Drummer: silver flying cap, moustache, grey overalls | Throws a **drum** that bounces on, 2 damage | The highest jump |
| Sound artist: orange hoodie under a shaggy suit of straw and moss, carries a noise box | A **blast of noise** from the box, short range, hits everything in front, 1 damage | The fastest runner, bursts acid |
| Keyboardist: white cap, glasses, big ruff | Throws a **keyboard** that comes back, 2 damage | Hovers on the ruff while jump is held |
| Bassist: black fur cap, dark glasses, beard, silver lightning | Sends **lightning** from the bass, straight through everything in its way, 2 damage | Takes the most hits: 6 hearts |

Speeds and jumps are in `LIST` in `scripts/stage/band_member.gd`, the thrown things in
`scripts/stage/thrown.gd`.

## Switching and following

- The change button goes to the next one. Tapping a portrait, or 1 to 5, picks that one.
- The followers run along the leader's own path a moment later, so they make every jump the
  leader made. They never stop in the air. (`scripts/stage/band.gd`)
- Followers cannot be hurt.
- Each member has 4 hearts, the bassist 6. Whoever runs out sits down, and the next one takes over.
- Falling into the water costs one heart.
- Every hole in the street is marked on both sides with a striped yellow edge and a blinking
  warning lamp on a post. The two lamps take turns, so one is always lit. The posts are only
  scenery; nobody bumps into them. The water lies a little below the street, moves and catches
  the light. New holes in `GROUND` get their marks by themselves.
- When all five are out, "TRY AGAIN" continues from the last jukebox.

![The edge of a hole](images/stage_hole.png)

**Jukeboxes** are checkpoints and wake everybody up with full hearts.

## Monsters from outer space

![Monsters of both levels](images/monsters.png)

| Monster | Hits | What it does |
| --- | --- | --- |
| Slime | 5 | Hops towards the band |
| Floater | 4 | Hovers, then dives |
| Crab | 6 | Has a shell: only its eyes can be hurt |
| Worm | 6 | Spits acid in an arc |

**Hits on the head hurt twice as much and give double points.** That is the "BONK!".
Every seventh beaten monster leaves a heart.

An attack also hits whatever is right on top of the band, even with a wall in front.

## The end

A neon gate closes the street in front of the stage, and another one shuts behind the band
when the fight begins. Both open once three waves of monsters are beaten. The top of the
screen shows the wave and how many are left, and an arrow at the edge points to any that are
out of sight. An opened gate stays open, also after "TRY AGAIN".

![The last fight](images/stage_arena.png)

After that the
band walks up on its stage and plays, and even the monsters dance. After six seconds of
music the score is shown. The band plays on behind it.

![The concert](images/concert.png)

The whole level (ground, walkways, crates, monsters, jukeboxes and waves) is laid out as
lists in `scripts/stage/stage_map.gd`, counted in tiles of 32 pixels.

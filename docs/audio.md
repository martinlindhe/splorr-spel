# Audio

All sounds are made from code by `tools/build_sound.gd` and saved in `assets/audio`: 27
effects and two songs that loop, `stage` for level 1, `space` for the title and level 2.

`scripts/sound.gd` is loaded with the game under the name `Sound`:

```gdscript
Sound.play("boom")      # an effect, at a slightly different pitch each time
Sound.pew()             # one of three laser sounds
Sound.music("stage")    # starts a song
```

Up to 14 effects play at once. The same effect cannot start twice within 35 ms, so a crowd
does not get too loud. The music is turned down while the game is paused.

Sound and music are switched on and off on the title and in the pause menu. The choice is
saved.

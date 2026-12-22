# Development

Made with Godot 4.8, Mobile renderer. Open the project in Godot and press F5 to play. In
the commands below, `godot` is the Godot program.

## Tests

```
godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn
```

Add `-- rules`, `-- game`, `-- space` or `-- stage0` to `-- stage4` to run one part. The
parts do not depend on each other and can run side by side.

| Part | Checks |
| --- | --- |
| `rules` | Screen sizes, same speed at 60 and 120 Hz, the boss, head hits, switching, following, falling, trying again |
| `game` | The real game played with touches: title, both levels, stick, buttons, pause, losing, the end |
| `space` | A robot plays level 2 from start to end |
| `stage0`–`stage4` | A robot plays level 1, starting with each member |

The robots get their hearts topped up. They show that the levels can be finished, not that
they are as hard as they should be.

## Rebuilding

| Command (after `godot --headless --path . --script`) | Makes |
| --- | --- |
| `res://tools/build_art.gd` | All pictures |
| `res://tools/build_sound.gd` | All sounds |
| `res://tools/build_theme.gd` | The look of the buttons |
| `res://tools/setup_project.gd` | Display, phone and input settings |

Run `godot --headless --path . --import` afterwards. New pictures for these pages, which
needs a window:

```
godot --path . res://tools/screenshots.tscn
```

## Phones

The project is set to landscape either way up, the Mobile renderer and phone texture formats. There
are no presets for Android and iPhone apps yet, and the game has not been run on a phone. The
quickest way to try it on one is the [web version](web.md).

**Android:** install the export templates (Editor > Manage Export Templates), the Android
SDK and a Java JDK, and point Godot to them in the editor settings. Then add an Android
preset in Project > Export and give it a package name.

**iPhone:** needs a Mac with Xcode and an Apple developer account. Add an iOS preset with
your team ID and bundle identifier, export, and open the result in Xcode.

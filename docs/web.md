# Web version

The game runs in a browser, so it can be tried on an iPhone without a Mac. The preset is
called "Web" in `export_presets.cfg`.

## Building

Install the export templates once: Editor > Manage Export Templates in Godot. Then:

```
godot --headless --path . --export-release Web
```

The files end up in `build/`, which is not kept in git.

## Trying it

```
godot --headless --path . --script res://tools/serve_web.gd
```

Then open http://localhost:8060. With `-- --lan` at the end, phones on the same network can
open it too; the command prints the address. Windows may ask to let Godot through the
firewall. Anyone on that network can then open the game, and nothing else on the computer.

## Putting it online

Upload everything in `build/` to a web host with https. No special server settings are
needed, because the game is built without threads.

## On an iPhone

- Open the address in Safari. Share > Add to Home Screen gives it an icon and removes the
  address bar.
- Sound starts with the first tap. The silent switch on the side of the phone can mute it.
- A web page cannot lock the phone to landscape. Held upright, the game pauses and asks the
  player to turn the phone. (`scripts/ui/turn_notice.gd`)
- After an update, close the game completely and open it again. The browser keeps a copy so
  that the game also starts without a connection.

## Differences from the app

Browsers use the Compatibility renderer instead of Mobile. The pictures come out the same.
The best score is saved in the browser and disappears if its website data is cleared.

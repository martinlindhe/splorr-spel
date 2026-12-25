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

The game is at https://martinlindhe.github.io/splorr-spel/. GitHub Pages serves it from the
branch `gh-pages`, which holds only the finished files, not the code. To publish a new
build, from the project folder in PowerShell:

```
git worktree add ../splorr-pages gh-pages
Copy-Item build/index.* ../splorr-pages
git -C ../splorr-pages add -A
git -C ../splorr-pages commit -m "Publish the web version"
git -C ../splorr-pages push origin gh-pages
git worktree remove ../splorr-pages
```

The page is updated after about a minute. Keep the empty file `.nojekyll` on the branch; it
makes GitHub serve the files as they are.

Any other web host with https works too: upload everything in `build/`. No special server
settings are needed, because the game is built without threads.

## New versions and playing offline

`web/worker.js` runs in the browser beside the game. Every start asks the server for the
newest files, so a new version shows as soon as the page is opened or reloaded. Unchanged
files are not downloaded again. The browser also saves a copy, used only when there is no
connection or the server takes more than five seconds to answer. The copy is complete after
the second visit.

Godot's own worker does the opposite: it shows the saved copy first and keeps an old version
until every tab with the game is closed. The plugin `addons/web_worker` therefore writes ours
over it at every web export. Browsers that still have Godot's worker switch by themselves:
the page reloads once.

## On an iPhone

- Open the address in Safari, then Share > Add to Home Screen. Started from that icon the
  game fills the whole screen like an app, also beside the notch. Safari itself always
  keeps its bars; the notice for upright phones tells iPhone players about the icon.
- The page is `web/shell.html`, Godot's own page with the settings for this. It also
  measures the notch and the home bar, and `Main` keeps the status bar, the buttons and the
  menus clear of them. After an update of Godot, compare it with the new `godot.html` in
  the export templates.
- Sound starts with the first tap. The silent switch on the side of the phone can mute it.
- A web page cannot lock the phone to landscape. Held upright, the game pauses and asks the
  player to turn the phone. (`scripts/ui/turn_notice.gd`)
- After an update, close the game completely and open it again to get the new version.

## Differences from the app

Browsers use the Compatibility renderer instead of Mobile. The pictures come out the same.
The best score is saved in the browser and disappears if its website data is cleared.

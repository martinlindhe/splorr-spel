# Controls

## Touch

![Touch controls](images/touch.png)

- **Left thumb:** a stick that appears where the thumb lands, anywhere on the left half.
- **Right thumb:** round buttons. Level 1 has fire and mega beam. Level 2 has
  jump, attack and change.
- **Portraits** at the top left in level 2: tap one to steer that member.
- **Pause** is at the top right.

The controls are always shown on phones and tablets, also in a browser. On a computer they
appear after the first touch. They keep clear of camera notches and rounded corners.

## Keyboard and gamepad

| Action | Keys | Gamepad |
| --- | --- | --- |
| Move | Arrows or WASD | Left stick or cross |
| Jump (level 2) | Space, W or up | A |
| Attack | J, X or Ctrl | X |
| Mega beam (level 1) | K, C or Space | B |
| Change member (level 2) | Tab, E or L | Y or right shoulder |
| Pick member (level 2) | 1, 2, 3, 4, 5 | |
| Pause | Esc or P | Start |

Let go of jump early for a lower jump. Pull down to drop through a walkway.

The game pauses by itself when a call comes in or another app is opened. The Android back
button pauses and continues.

The keys are listed in `tools/setup_project.gd`, which writes them to `project.godot`. The
touch buttons are in `scripts/ui/touch_pad.gd`.

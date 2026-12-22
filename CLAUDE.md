# Rules

* Document all general features as they are implemented in markdown, store in docs folder in the project root.


# Graphics

The game uses pixel art graphics.

Draw the game at 640×360: every character, tile, effect and piece of text is made for that size. Ground tiles are 32×32 and the hero is about 64 pixels tall. Only ever enlarge by whole numbers (2×, 3×), never 1.5×. Use one pixel font for all text. No text inside generated pictures.

Keep the picture sharp, never blurry: draw the whole game on a small 640×360 screen, then enlarge it by a whole number to fill the display, and use any extra room to show more of the world instead of stretching. The camera should follow the hero smoothly, without jittering from pixel to pixel. The game should play at the same speed on 60 Hz and 120 Hz phones.

Use one palette for the whole game, interface and effects included: New Worlds 46 by Count Moriarty (https://lospec.com/palette-list/new-worlds-46), 46 colors, in `scripts/palette.gd`. Give each material 3 to 6 colors from dark to light. Keep the glowing sea green coat for the hero only. Hit flashes, fades and tints use only colors from this palette.

The look is a dark, rainy cyberpunk night. Surfaces are near-black with little contrast; color comes from light. Small warm pools (lamps, windows, noodle stall) sit against cold blue and purple. Towers are full of tiny lit windows; now and then one switches on or off, irregularly like people at home, never in a rhythm or many at once. Neon signs carry a ringed halo and are mirrored in the wet ground. Signs use invented glyphs and icons, never real letters. Panels are thin bright lines on black, like an old system monitor. Keep large areas dark: no big flat patches of bright neon.

The city is home to humans, ant people, several species of lizard people, ant lizards and robots. Each must be recognizable by silhouette alone: antennae, four arms and an abdomen for ants; snout, crest or frill and a tail for lizards; both mixed for ant lizards. The hero is a human hacker with a chrome hand; every implant fitted in the cyber chair must show on the hero's body.
Light comes from the top left in every asset. Shade with a few clean, flat patches of color: no gradients, and no "pillow" that darkens in rings from the middle. Don't trace characters in solid black: make the outline lighter on the lit side and darker on the shadow side. Draw the glow of torches and lamps as two or three rings of color, each darker than the last, not a see-through yellow circle. Then look at a grayscale screenshot: the hero, enemies and dangers must stand out by lightness alone.

Split the scene into layers. The sky stays still. Distant mountains move slowest and are the palest; the nearer forest moves a little faster; the hero's layer is the clearest, with the strongest contrast. In front, a few dark leaves or pillars can drift past, but never over a platform, a ladder or an enemy. The health bar and score stay fixed on screen and don't shake with the camera.

Animate with frames drawn one by one, never by rotating or stretching a picture in code. Walks and runs get 6 to 8 frames, and key poses hold a little longer, like the end of a sword swing. Flash white when hit. Sparks and particles are small squares that move a pixel at a time and darken a step at a time, never fading out with transparency. The exceptions are rain, splashes, drips and steam: these are half see-through, and the finished picture is snapped back to the palette. Rain splashes on everyone outside and drips off them; indoors the drops leave wet spots on the floor that slowly dry up. Shoes track a little dirt in, which stays until the cleaning robot removes it. Both stay subtle. Characters and plants standing still still move a little: breathing, blinking, swaying in the wind.

Generate every picture with the same style sentence and the same reference image, lit from the same direction. Before a picture goes into the game, turn it into real pixel art: snap it to the grid with one color per cell, reduce it to the game's palette, and give it hard edges with no see-through pixels. When the characters are done, show them to me side by side at game size.

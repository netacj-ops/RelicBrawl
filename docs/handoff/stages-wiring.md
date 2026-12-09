# Stages: wiring proposal for the view and stage select (from the art session, 2026-12-09)

Files: art/stages/swamp/stage.json and its PNGs. All sizes and positions are art px on the 960x540 view
(2 a world px), so draw them unscaled, before `draw_set_transform(..., VIEW_SCALE)` or on an unscaled node.

Draw order (the manifest's order), everything behind the fighters, the shield bubbles and the effects:
1. far.png at (0,0), opaque: replaces the clear colour.
2. mid.png at (-48, y): a row of misty trees.
3. mist.png at (0,330): scrolls `scroll` art px a game frame sideways and wraps (draw it twice, offset by its width).
4. near.png at (-48, y): the two framing trees. Behind the fighters on purpose: a fighter near a blast line must
   not be hidden.
5. fireflies0.png, fireflies1.png: alpha from `pulse`.
6. main.png at (180,400) = world (90,200): replaces the two draw_rect calls for the main platform. Its body fills
   the solid box; roots hang below it (to about art y 500) with no collision.
7. main_glow.png at the same place, additive blend (CanvasItemMaterial BLEND_MODE_ADD), alpha from `pulse`.

`pulse`: alpha = min + (max - min) * (0.5 + 0.5 * sin(TAU * (frame / period + phase))), frame = sim.frame.
`parallax`: no camera exists today, so every layer sits at its `at`. If a camera comes, a layer moves by
camera offset x parallax; mid and near are 1056 wide (48 px spare each side).

The thin platforms: the art has none (the owner: "also no more platforms"); drop their draw_rect loop once
core/stage.gd has none.
Keep the respawn plate and the player-colour mark under the feet as they are.
Preview: swamp_fight.gif here (staged by hand from the frames and effect sheets, not the sim).

## Added 2026-12-09: all six stages, for stage select and loading

Folders: art/stages/{swamp,colosseum,fjord,temple,castle,pyramid}/, each with stage.json in one format.
New keys in every stage.json (the swamp's too):
- `name`: the title for stage select. `thumb`: "thumb.png", 160x90.
- `geometry`: {"main": [90,200,390,240], "ledges": [[90,200],[390,200]], "platforms": []} in world px, the same
  for all six today (core/stage.gd's layout).
- `scroll_y` beside `scroll` on a layer: art px a game frame down (negative = up). A layer with either is a
  960x540 tile that wraps both ways: draw it at (dx mod 960, dy mod 540) and again one tile left and one tile up
  (four draws).
The five new stages' layers, in draw order, all behind fighters and effects: far.png, near.png (at (-48,-54),
1056 wide), the particle tile (embers, snow, sand, petals or rain), main.png at (180,400).
Only the swamp has pulse and additive layers.

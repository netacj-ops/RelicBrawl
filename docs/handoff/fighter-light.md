# Stage lighting on the fighters: files and wiring (fable-refine, 2026-12-10)

The owner: "these characters should have lighting effect them"; on the sample (unlit vs lit on the six weather maps):
"Yes, wire it". Then "2" on the strength, then "not brighter just better lighting effects": a clear tint in the map's light (0.42, less where the red shield would shift 5.5 degrees), a 2 px rim of the sky's light on the lit side; earlier notes ("the colors on gladiator are weird with the lighting") kept in check: exposure per map and never above 1, the side away from the light in shade, a contact shadow under the
feet while he stands, slightly darker toward the feet, the shield's red checked on every map (at most 5.5
degrees of hue). Effects stay unlit.

## Files

- `art/shaders/fighter_light.gdshader` (mine, new). Two Godot 4 points, both verified in a real render: the colour uniforms have
  no `source_color` (that turns them linear and the tint far too strong), and the input is `COLOR` (texture already times
  modulate, so the invincibility blink's alpha still works). It matches `tools/art/light/light_sample.py` (the owner's
  sample) to 1 colour step a pixel on Compatibility (opengl3).
- `docs/handoff/fighter-light.patch` (yours to apply): `view/frame_player.gd` gets `set_light(light)`, `view/main.gd` calls it
  on a stage change and on every new FramePlayer, and a new `tests/view/test_fighter_light.gd`. `git apply --check` passes on
  master as of a686a34 plus the main checkout's edits at the time of writing.
- The values: each stage.json gets a "light" key (ui-tempest's files; the six values are in
  `art/previews/light/lights.json` and the shared notes' fighter_lights.json). No "light" key = unlit, so the patch is safe
  to land before them.

## Not covered

- The paper doll (the fallback when a drawn animation is missing) is not lit.
- The swamp has no values yet.

Tests with the patch and the values on a scratch copy: all pass but test_effects' sheet count (the effects hand-off's item 1).

## Second step (after 5131e89)

`docs/handoff/fighter-light.patch` now holds only what 5131e89 lacks: FramePlayer passes its `cell` and `anchor` to the
shader and gets `set_grounded()`, main.gd's `_place` calls it with `f.ground >= 0` every frame, and the test checks both and
that no map's exposure goes above 1. Values: ui-tempest's `tools/art/stages/fighter_lights.json` (its build writes the six
weather stages; new keys `shade` 0.2 and `contact` 0.45), and `art/stages/swamp/stage.json` by hand (its tint 0.4: the
shield check). Without the patch the shader's shade and shadow stay off (cell 0), so nothing breaks in between.

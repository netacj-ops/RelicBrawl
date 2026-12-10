# Effects redone with pixelfx: files and wiring (fable-refine, 2026-12-10)

The owner: "use pixle fx on all fx", then "those look great do that for the whole game". Every sheet in `art/fx/` is now
code-drawn by pixelfx (MIT, `art/fx/CREDITS_pixelfx.txt`), built by `tools/art/fx/build_pfx.py`. The Ronin's slash arcs are
code-drawn by `tools/art/fx/ronin_slash.py`, fitted to his drawn blade. Review GIF: `art/previews/fx/fx_set.gif` (staged).

## Files

- `art/fx/fx.json`: 12 sheets (was 9), same format; `ticks` is now 2 (pixelfx's 30 fps); new `source` key per sheet.
- Changed sheets: hit_weak, hit_medium, hit_strong, shield_ring, clank, ko_burst, land_dust, dash_dust, ledge_catch (.png).
- New sheets: hit_meteor, shield_break, fastfall_glint (.png and their .import).
- `art/fx/CREDITS_pixelfx.txt`: pixelfx's LICENSE and NOTICE; must ship with the sheets.
- `art/fx/ronin/`: 16 slash sheets (one per katana attack) and `slash.json`.
- Tools: `tools/art/fx/build_pfx.py`, `ronin_slash.py`, `ronin_blades.json` (copy of ronin-pipeline's blade data),
  `ember.json` (the UI's palette), `fx_sample.py`, `fx_set_gif.py`.
- `docs/ai_assets.md`: the samples and the pixelfx credit.

## Wiring (view/, tests/: Game's)

1. `tests/view/test_effects.gd:26`: expect 12 sheets.
2. Meteor hit: `_sheet("hit_meteor", at)` in place of `_spawn("meteor", ...)`; keep the code one as the fallback.
3. Shield break: `_sheet("shield_break", at, colours[int(e.target)].lightened(0.5))` (greyscale, tinted like shield_ring), before
   the code flash; keep the screen flash if you like it.
4. Fast-fall twinkle: `_sheet("fastfall_glint", <the same point>)` (pale violet, untinted) in place of `_spawn("glint", ...)`.
   It is not named "glint": a sheet named like a code kind makes `_draw` read the code entry as a sheet (no `flip`).
5. Hit sparks are drawn with their long ray pointing right, along the blow: if the hit event carries the attacker's facing,
   pass it as `flip` (optional; they read fine either way).
6. Ronin slash: when a Ronin attack is on, draw `art/fx/ronin/<move>.png` cell `state_frame - start` (one a game frame), in his
   cell with his anchor, flipped with facing, over his sprite and under the hit effects. Every active-frame hitbox centre is
   within 4 art px of the arc or the blade (checked by the script; dair's centre 25 px under his feet is taken at the cell
   edge).
7. With 6 in, ronin-pipeline rebuilds his strips without the baked trails (`python tools/art/model3d/strips.py ronin`, no
   moves file); commit both together so there is never a double smear or a missing one.

Tests: 417 of 418 pass with the new sheets; the one failure is item 1.

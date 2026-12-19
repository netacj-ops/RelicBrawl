# The shield bubble: files and wiring (SH, 2026-12-18; replaces fable-refine's bubble of 2026-12-10)

The owner: "Also the bubble shield needs to to be redone I want a translucent shimmering animated shield bubble that
looks cool and on theme". Of the two samples (`overhaul/samples/SH/`) he picked "A", the clean glass.

## The look

One quad per player, one shader (`art/shaders/shield_bubble.gdshader`), worked out per art pixel and per tick (2 sim
frames, 30 a second). Nothing blends between pixels or between drawings.

- Translucent: the player's colour as a 4x4 Bayer dither, nearly clear over the fighter, denser toward the edge.
- Rim: 1 px of bronze (`#be863a`, the arena style's trim) outside, 1 px of the lightened player colour inside it.
- Sheen: a gilt glint runs round the rim once every 3.2 s; a small fixed highlight sits on the upper left.
- Twinkles: up to three, each the real wink of a pixelfx twinkle (18 drawings), at a new spot each time, on uneven
  periods (53, 71, 97 ticks). Three at full, two at half, one when low.
- Breath: the dither's density steps through 4 held levels every 2.4 s. The size never pulses: the size is the health.
- Health: it shrinks as before (`Fighter.shield_circle()`), turns a dull ember red, the dither thickens, and a dark
  1 px outline comes in two held steps (below about 66% and 37% health), so the weak bubble reads on bright sand.
- A hit: a pixelfx water ripple spreads on the surface from the side that was struck, 8 drawings (16 frames), clipped
  to the bubble. It is the whole hit effect: the `shield_ring` spark that used to cover it is gone (its sheet stays in
  `art/fx/`, unused). In his freeze it rests on its third drawing, as the hit sparks rest on theirs.
- The break: the `shield_break` sheet as before, tinted bronze (`Effects.BREAK_TINT`) in place of the player's colour.
- Going up: the first drawing is a half dither, the second is whole. Letting go is a cut.

## Files

- `art/shaders/shield_bubble.gdshader`: uniforms `colour`, `health`, `px` (as before), `tick`, `age`, `hit_age`,
  `hit_dir`, `twinkle`, `ripple`. The timings are the constants at its top (`SHEEN_LAP`, `BREATH`).
- `art/fx/shield_twinkle.png` (18 cells of 9x9) and `art/fx/shield_ripple.png` (8 cells of 73x21): real pixelfx frames
  (`pickups/collect-burst`, `water/ripples`), cut only, by `tools/art/fx/shield_fx.py`, which also writes their
  `fx.json` entries. `art/fx/CREDITS_pixelfx.txt` covers them. The shader counts cells itself, so a test holds the
  sheets to those sizes.
- `view/effects.gd`: `shield_hits` (target -> the point, age and key of his last `shield_hit`), dropped with his bubble,
  by `clear()` and, while young, by `withdraw()`; `shimmer` (each fighter's frames outside a freeze); `BREAK_TINT`.
- `view/main.gd`, `_draw_over`: sets `tick` (from `effects.shimmer`), `age` (from `_shield_off`, the frame he last had no
  bubble) and the ripple's `hit_age` and `hit_dir` from `effects.shield_hits`.
- `tests/view/test_shield_bubble.gd`.

## Determinism

View only; nothing in core/. The shader has no clock: `tick`, `age` and `hit_age` count the sim's steps, so a paused
fight, his hitlag and the finish hold stop them. A withdrawn hit's ripple goes with it. Online the shimmer's phase may
differ between two screens; nothing reads it.

## Not covered

- `tools/art/fx/shield_bubble.py` and `art/previews/fx/shield_sample.gif` still draw the 2026-12-10 look; they are
  history, not the shader's maths any more.
- Reduced motion, if the game gets such a setting: hold `tick` at 0; keep the ripple and the break.
- Variant B (an engraved Greek key turning in the rim) was not picked; it is in `overhaul/samples/SH/proto/`.

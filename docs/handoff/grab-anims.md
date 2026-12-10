# Grab, throw and footstool animations (ronin-pipeline -> Game), 2026-12-10

The owner: "make animations for the grab and make sure it is just like smash ult", "If you can do the footstool also",
then "Yes to the grab and footstool" (cap 80 credits). Sample approved first (Gladiator grab, pummel, shield-shove
forward throw). Owner GIF of everything: `art/previews/grab_footstool_all.gif`.

## What is in the art (no code changed)

15 new animations per fighter in `art/frames/{gladiator,ronin}/`, entries added to `<fighter>.json` only (no other
strip or entry touched). Packed by `tools/art/model3d/grabstrips.py` from `art/reference/<f>/grab_b/` (and the
Gladiator's sample, `grab_a/`). Timing comes from the moves files' `grab` block, so the strips match the engine:

| Anim | Drawings (first frame) | len | For state |
|---|---|---|---|
| `grab` | wind-up 0, reach 4, miss 12 | stand len 34 | `S.GRAB`, grab_kind 0 (stand) |
| `grab_dash` | wind-up 0, lunge 6, miss 16 | dash len 42 | `S.GRAB`, grab_kind 1 |
| `grab_pivot` | same png as `grab`; reach 7, miss 17 | pivot len 37 | `S.GRAB`, grab_kind 2: keep the view's flip (`-face`) |
| `grab_hold` | hold | 1, loop | `S.GRAB_HOLD` |
| `grab_pummel` | hold 0, hilt strike 1, hold 4 | 6 | `S.GRAB_PUMMEL` |
| `throw_f` / `throw_b` / `throw_u` / `throw_d` | 2-3 each; the key drawing starts on the throw's `release` frame | the throw's len | `S.THROW` by grab_kind... see below |
| `held` | grabbed, doubled over | 1, loop | `S.HELD` (today: idle) |
| `held_hit` | hit while held | 6 | `S.HELD` while the holder is in `GRAB_PUMMEL` and its hit landed |
| `thrown` | flung, limbs flailing | 1, loop | `S.HELD` while the holder is in `S.THROW` |
| `stooled` | crumpled crouch | 20 (`STOOL_GROUND`) | `S.STOOLED` (today: crouch) |
| `tread_fall` | falling stiff, arm up | 36 (`TREAD_FALL_FRAMES`) | `S.TREAD_FALL` (today: tumble) |
| `footstool_jump` | springing off a head | 10 | the jumper's footstool jump, first 10 frames |

Grab release keeps `hit` (as now). Throws: the view today picks the throw anim by `grab_kind` (0..3 = f, b, u, d per
`["ftilt","ftilt","utilt","dtilt"]`), so use `["throw_f","throw_b","throw_u","throw_d"][...]` with the same index you
use for `_moves.grab.throws`, and play it at `t` directly (it is already the throw's own len; no rescale). The back
throw no longer needs the flip: the drawings turn him round themselves. **Check that**: if it looks backwards, keep
the flip.

## The reads (Ultimate sword fighters as the yardstick)

- Grab startup and boxes are unchanged (Marth's 6/9/10). The reach drawing is up when the box comes out.
- Pummel: a hilt strike, blade pointing back. Not a swing (the owner's Grok note).
- Gladiator: the shield stays on his arm in front in grab, hold and pummel (the owner's Grok note). Throws use the
  shield: forward = shield shove, back = hauls him over his shoulder, up = shield thrust overhead, down = shield slam
  and pin. The sword hangs low throughout.
- Ronin: the free hand does every throw (palm shove, over-the-shoulder toss, overhead launch, slam and pin); the katana
  stays low behind.

## Checks

- Tests: 573/573 pass with these files (master had 570; the count did not go down).
- Not checked in the running game: the view mapping above is Game's to write; I could not watch them in play.
- The victim and footstool drawings are single poses (1 drawing each), like Ultimate's held/stepped-on states.

## Credits

Sample 5 drawings (6.25) + batch 42 drawings (52.5) = 58.75, cap 80. Logged per drawing in `docs/ai_assets.md` and
both `art/models/<f>/assets.json`. One sample drawing (hold, `grab_a/draw_01`) was not used: the model drew the held
fighter into it; the batch's hold replaced it.

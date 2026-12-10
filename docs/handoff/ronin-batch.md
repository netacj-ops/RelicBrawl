# Dense redraw batch: hand-off to Game (ronin-pipeline, 2026-12-10)

Both fighters redrawn by an image model from rig poses, one drawing per 2 game frames, built into 256x160 strips.
Gladiator: 50 strips, 598 drawings. Ronin: 50 strips, 729 drawings. New for both: `teeter`, `shield_break`; redesigned
smashes (Gladiator fsmash overhead slam), the Ronin's spike bair, a 103-frame air dodge.

## 1. Files to commit

`docs/handoff/ronin-batch-files.txt`: 3,650 lines `sha256  path`, every file I made or changed since 2026-12-09 00:00 local,
hashed at the time of this note. If a file's hash differs now, someone else touched it after me: ask before committing it.
120 are outside `art/` (all listed with hashes in that file):

- `content/moves/katana.json` (see 2)
- `docs/ai_assets.md`, `docs/fighters/ronin_moveset.md`
- `tools/art/model3d/strips.py` (reads `art/reference/<fighter>/dense/<move>/action.json` when present; adds teeter and
  shield_break; jab1 may borrow the idle's first drawing), `refine.py`, `redraw.py`, `hitfit.py`, `fighters/ronin_anims.py`
- `tools/art/model3d/anims_refine/`, `anims_gladiator/`, `anims_ronin/` (generated timing files; `anims_ronin/lab.json` is a
  leftover test, safe to drop)
- `tools/art/fighter_check/check.py` (skips patches core/ already has), `tools/art/fx/ronin_slash.py` (optional moves-file
  argument), `tools/art/fx/ronin_blades.json`

Inside `art/`: `art/reference/gladiator/**`, `art/reference/ronin/dense/**`, `art/frames/gladiator/**`,
`art/frames/ronin/**`, `art/fx/ronin/**` (fable-refine first made these; I regenerated them today for the new swings),
`art/models/{gladiator,ronin}/assets.json`, `art/anims/timings.json`, `art/previews/image2d/smashes_drawn.gif`.
Not mine: `art/fx/gladiator/**` (fable-refine's pfx trails, still 192 cells; see 5).

## 2. katana.json and the failing core test

My error, not another session's: at 2026-12-09 23:47 local I scaled every katana hitbox (x, y, r, x2, y2) by 1.15 to
match the Ronin's drawing scale (he is drawn 1.15x the rig; his idle stands 85 art px, was 74). That moved the jab tip
from x 30 to 35, so `tests/core/test_fighters.gd:44` (`hitboxes[1].x == 30`, "katana.json's jab tip") fails.
Either keep the scaled data and change the test's 30 to 35, or restore the file (the pre-scale copy is
`C:/Users/netac/AppData/Local/Temp/claude/s/686995043085/scratchpad/dense/katana_1x.json`).
The strips and slash arcs are built for the scaled data.

The **proposed** smash/bair data (not applied) is in the shared notes `smash_sample/katana.json` and `short_sword.json`, with
fighter_check reports beside them. It builds on the scaled file. Its usmash coordinates were corrected today (they had
been written in art px). If you apply it: the bair meteor needs the test angle band to allow 280; the Gladiator dsmash is
-8 on shield; then rerun `python -B tools/art/fx/ronin_slash.py` with no arguments.

## 3. The two view tests that need the 256 cell

Both fighters now: **cell 256x160, anchor 112,144** (the Ronin already was; the Gladiator was 192x160, anchor 96,144).

- `tests/view/test_frame_player.gd:38`: `int(e.frames) * 192` → `* 256` (strip width per drawing).
- `tests/view/test_fighter_light.gd:15-16`: the Gladiator's cell `Vector2(192, 160)` → `Vector2(256, 160)`, anchor
  `Vector2(96, 144)` → `Vector2(112, 144)`.

The view already reads cell and anchor from each `<fighter>.json`. Suite on my last run: 491 tests, 488 pass; the 3 fails
are these two and the jab tip.

## 4. AI credit log

Already in `docs/ai_assets.md`, section "Dense redraw, both fighters (2026-12-10)": all 1,126 jobs, one row each (job id,
model, 1.25 credits, file, note), 1,407.5 credits, and in `art/models/{gladiator,ronin}/assets.json`. Balance after: 131.

## 5. Other things to know

- `art/anims/timings.json` was reformatted by json.dumps earlier: restore its layout and keep only the katana bair change
  (len 40, active 8-10).
- Remove `STAND_FOR = {"teeter": "idle", "shield_break": "tumble"}`: both fighters have their own strips now.
- AIR_DODGE stays one anim (len 103); no directional variants.
- Gladiator trails (`art/fx/gladiator/`, fable-refine's `pfx_trail.py`) are still 192-cell sheets for the old strips, and
  that tool rewrites `art/frames/gladiator/` itself; fable-refine has been asked to rebuild on the 256 strips. Until then his
  trails show the old swings' shape.

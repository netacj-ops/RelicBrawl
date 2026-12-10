# Hand-off: the Ronin's full animation set and the new-fighter pipeline

Written 2026-12-10 by the ronin-pipeline session. This replaces the sample-gate version of 2026-12-09. That version's
file-by-file list of edits to shared tools still holds: see "Earlier changes" below.

The task, from the owner through the supervisor: "start the production on the next character do the samurai next
use the photos we use earlier from higsfeild also i want you to make sure the same quality as the first setup a
pipleine to help make new players", "he should have his own fighting style that is balenced but fits in the game
well", and for the set: "Yes, build the set", "ok do what you were doing but you need to reveiw every pose to look
right", "reference how a samurai might attack for  the directional poses", "make sure the moves have there own style".

## What is ready

- **All 48 animations** of the Gladiator's manifest, drawn for the Ronin:
  - **Strips:** `art/frames/ronin/<anim>.png`. There are 48 strips with 318 drawings. Each cell is 256x160, and no strip is wider than 8192 px.
  - **Manifest:** `art/frames/ronin/ronin.json`. Its top level has `warrior`, `cell: [256, 160]`, `anchor: [112, 144]` and `anims`.
  - **Per-animation keys:** each anim has `png, frames, at, len, loop`, plus `active, roles, charge, ground, art_source` where they apply. These are the same keys as the Gladiator's.
  - `view/frame_player.gd` already reads `cell` and `anchor`.
- **Hitboxes:** `content/moves/katana.json` is unchanged. It keeps the balanced values that pass the check.
  - Instead of moving the hitboxes, the strips draw a slash trail from the sword out to every hitbox the drawing does not reach. This follows the audit (ANIM-7): "Lengthen the blade's trail; do not shorten the hitboxes".
  - `hitfit.py` finds 2 hitbox centres off the drawing. Both belong to dair's meteor hitbox (4, 13), which sits below the bottom of the cell where nothing can be drawn.
- **Ledge climb and ledge roll end on the floor** (audit ANIM-6). `strips.py` lowers their last drawings onto the
  floor line and checks that it did.
- **Pipeline:**
  - `docs/pipeline/NEW_FIGHTER.md`: steps 0 to 11, the drawing prompt, pose review and traps.
  - The move template `content/moves/_template.json`.
  - The tools in the file table below.
- **Sample of finished moves:** `art/previews/image2d/ronin/ronin_moves.gif`. It shows run, ftilt, fsmash, usmash, dsmash,
  fair, bair and the getup attack.

## Checks

- `python tools/art/fighter_check/check.py ronin gladiator --matches 40`: **CHECK OK**.
  - CPU matches: plain, the Ronin wins 11 and loses 29; spaced, he wins 19 and loses 21. These are the numbers with today's hitboxes.
  - The earlier 20 to 20 came before the Game session's changes to the CPU and the Gladiator.
- `python tools/art/model3d/hitfit.py ronin content/moves/katana.json --sheet <out>`: 2 centres off the drawing (the dair meteor, see above).
- Visual review:
  - I looked at contact sheets of all 48 strips at game size, and at the hitbox sheet.
  - Every drawing was reviewed beside its rig pose before it was cut (sheets r1 to r8).
- Tests: `run_tests.ps1` passed 418 of 418. I added and edited no test.

## Files, for the coordinator (git is yours)

| File | New or changed | What |
|---|---|---|
| `art/frames/ronin/*.png`, `art/frames/ronin/ronin.json` | new | the 48 strips and the manifest |
| `art/reference/ronin/<move>_a/` (48 folders) | new | each move's `pose_NN.png` (rig pose), `draw_NN.png` (the image model's drawing) and `cell_NN.png` (cut cell); kept so any frame can be redone |
| `art/previews/image2d/ronin/ronin_moves.gif` | new | the sample above |
| `tools/art/model3d/strips.py` | new | cells to strips and manifest, the ledge-floor fix, slash trails, self-checks |
| `tools/art/model3d/hitfit.py` | new | checks hitbox centres against the drawings; `--sheet` writes a picture to look at. `--fit` moves hitboxes onto the drawings; it stays for the record only. Do not use it: see the traps in NEW_FIGHTER.md |
| `tools/art/model3d/big.py` | new | the 12x render wrapper for `render_hf.py` |
| `content/moves/_template.json` | new | one example move per kind. Nothing scans `content/moves/`, so it is never loaded as a fighter |
| `tools/art/model3d/redraw.py` | changed | `sword()` split out of `lengthen()`; a cell whose sword cannot be lengthened now stays as drawn instead of stopping the move |
| `tools/art/model3d/fighters/ronin_anims.py`, `tools/art/model3d/anims_ronin/*.json` | changed | the reviewed poses of the full set |
| `art/models/ronin/assets.json` | changed | 309 new jobs (367 entries) |
| `docs/ai_assets.md` | changed | section "Ronin full animation set", with every job id in a table |
| `docs/pipeline/NEW_FIGHTER.md` | changed | the image-redraw route written up |
| `docs/pipeline/multi_fighter_proposal.md` | changed | added "the Ronin's frames are ready" |
| `tools/art/model3d/RECIPE.md` | changed | a pointer from the old 3D recipe to the new route |
| `docs/handoff/ronin-pipeline.md` | rewritten | this file |

Not touched:
- `core/`, `view/` and every test
- `content/moves/katana.json`, and `art/anims/timings.json` since the sample gate
- Every `.blend` file. `ronin_hf.blend` is git-ignored and `fighter.py ronin build` remakes it.

### Earlier changes (sample gate, 2026-12-09, unchanged)

- `build_hf.py`, `render_hf.py`, `pixelize_hf.py`, `refine_frames.py` and `refine.py` take a fighter's settings (`--fighter`).
  Without it they behave as before; I checked that the Gladiator's 48 action files and his jab1 frames come out identical.
- `art/anims/timings.json`: class `katana` only.
- New then: `content/fighters/`, `content/moves/katana.json`, `docs/fighters/`, `tools/art/fighter_check/`, `tools/art/model3d/fighter.py`, `tools/art/model3d/fighters/`.

## Credits

- Full set: 386.25 credits, for 309 jobs at 1.25 each: 276 drawings kept and 33 retakes or failed first tries.
- The Ronin in all: 653.5 credits. Balance left: 1,613.25.
- Every job is logged in `assets.json` and `docs/ai_assets.md`.

## Known limits and follow-ups (not fixed here)

1. The dair meteor hitbox (4, 13) sits below the cell, so the trail stops at the cell's edge.
2. Seven cells keep their drawn sword length because no clear sword could be found to lengthen: usmash 2, dair 3, roll_f 1, roll_b 3,
   hit 2, hit 3 and getup_roll_b 2. All are swings, rolls or hit poses with no hitbox.
3. Other open points:
   - On the ledge hang he holds the ledge with his sword hand.
   - The CPU's attack ranges and `make_mvp.reach()` still use the Gladiator's arm lengths.
   - His height (80, against the Gladiator's 74) is my choice.
4. Audit items that belong to the Gladiator, not the Ronin:
   - TEETER and SHIELD_BREAK have no strip for either fighter (ANIM-3).
   - His ledge moves end above the floor (ANIM-6).
   - His attacks hit past his drawings (ANIM-7).
   - Two of his strips are wider than 8192 px (ANIM-8).

   `strips.py` makes the Ronin's set meet ANIM-6, 7 and 8.
5. The game cannot show the Ronin until fighter select lands (on the fighter-select session's branch).

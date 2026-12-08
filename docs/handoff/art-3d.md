# Hand-off: 3D art route (the Gladiator's MVP frames)

Written 2026-12-08, about 05:45, by the session that ran the Higgsfield runs. Replaces the 02:35 version. The task,
relayed by the supervisor from the owner: "yes finish the mvp but use the complete 3d higsfeild ones for it".

## Where things stand

- **Done: the MVP fighter's frames come from the 3D Gladiator, gear set A** (short sword and tall shield, the
  `short_sword` class). All 37 moves of MVP.md §8.6 are game strips in `art/frames/gladiator/<move>.png`, with
  `art/frames/gladiator/gladiator.json` in the existing format (PLAN §12.4: 192 x 160 cells, ground point
  (96, 144); each move has png, frames, at, len, loop, plus active, charge and roles where timings.json has them).
  Every entry's `art_source` starts with "3D:".
- **Replaced:** the drawn run and forward smash. Copies of their strips and manifest entries are in
  `art/frames/_drawn_backup/`. The paper doll (`art/parts/gladiator/`) stays only as the fallback.
- **To look at:** `art/previews/model3d/gladiator_mvp.png` shows every drawing of every move, with the game frames
  each one is on and a red bar under the hit drawings. `art/previews/model3d/gladiator_mvp_attacks.gif` plays the 15
  attacks side by side at game speed, with a red bar while each one is active.
- **Credits:** none spent on this. No Higgsfield job has started since 02:10. Balance 2293.

## Timing

Every move is timed from `art/anims/timings.json`: the attacks from `classes.short_sword`, using
`tools/art/frames.py` `timing()`, so the hit drawings sit on the active frames.

| Attack | len | active | charge | drawings |
|---|---|---|---|---|
| jab1, jab2, jab3 | 18, 20, 30 | 4-5, 4-5, 5-7 | | 6, 5, 7 |
| ftilt, utilt, dtilt | 30, 28, 24 | 8-10, 6-10, 6-8 | | 7, 7, 5 |
| dash_attack | 36 | 8-11 | | 7 |
| fsmash, usmash, dsmash | 46, 44, 46 | 14-17; 11-15; 8-10 and 16-18 | 6, 5, 4 | 11, 8, 9 |
| nair, fair, bair, uair, dair | 40, 36, 36, 34, 46 | 5-20, 7-10, 8-11, 6-10, 12-16 | | 7, 6, 6, 5, 7 |

The charge frame of each smash shows a wind-up drawing. dsmash sweeps the ground in front (8-10) and then the ground
behind him (16-18), as `art/frames/moves/short_sword.json` describes.

## Checks (all passed, about 05:50, on the final files)

- **Tests:** 46 of 46 (the baseline), `tests/view/test_frame_player.gd` included. `run_tests.ps1` imported the new
  strips first.
- **Move viewer:** `view/move_viewer.tscn` was run headless with the gladiator selected. Each of the 37 moves played
  for its full length, and every drawing was shown, inside its strip, with the doll hidden. 0 problems.
- **Feet:** `python -B tools/art/model3d/mvp_frames.py check` covers the 24 standing moves. In every drawing with a
  foot down, the lowest sole is on row 143 (the row above the ground point) with nothing below it. A planted heel,
  ball or toe moves at most 1 px between drawings (walk and run measured against the moving ground). Only a real
  step is let off: a pair of drawings moving a foot more than 4 px, as when a roll's foot touches down.
  - The check used to let a whole foot off if any one pair was a step. It now lets off only that pair. Two kinds
    of foot-skating were found and fixed (the second showed only under the stricter rule):
    - a heel slide of 1 to 1.5 px from a deep crouch straight to the guard, in both rolls and the down smash;
    - the front foot dragged home along the ground over two drawings, 1.2 to 4 px, in jab2, dash_attack and fsmash.

    The rolls and the down smash now pass through a half-crouch drawing. In those three attacks the front foot is
    lifted 3 px in the recovery drawing, so it steps home. The full check passes under the stricter rule.
- **No drawing is clipped** by its cell's edge.
- **The manifest** was checked as the test checks it: strip width = frames x 192, hit on every active frame, a
  wind-up on the charge frame.

## Known limits (test art)

- The forward roll's last three drawings are flipped left to right, because MVP.md has ROLL_F end in IDLE "facing
  turned around". If the sim turns him at the end of the roll as specified, he faces the same way before and after
  the flip.
- Ledge hang, climb and roll are posed against the corner where the sim puts it: 16 px ahead and 64 px up at the
  start, then a straight line. His sword hand lands within about 1.5 px of the corner. The shield pressed to the
  wall overlaps the wall's face (the camera is at 32 degrees). He slides along the sim's straight line.
- In dsmash's back hit and its follow-through, the shield turns edge-on. That is the price of showing the blade at
  full length behind him.
- The near leg is his back leg in the guard: the free test's stance, kept. The class notes say near leg in front.
- The sample run's fixer changed the forward smash's swing drawing, although the plan had said to leave the forward
  smash alone. It is kept: it keeps his head in view. Say if you want the old one.
- A few numbers were measured on this model's renders. If the model or the camera changes, they need measuring
  again. The list is in `tools/art/model3d/README.md` ("The MVP set").

## How to make them again

    python -B tools/art/model3d/make_mvp.py              # 33 action files; walk, run, jab1, fsmash come from make_anims.py
    python -B tools/art/model3d/mvp_frames.py            # render all 37, write art/frames/gladiator, sheet and GIF (~4 min)
    python -B tools/art/model3d/mvp_frames.py check      # the feet, ground and clip checks
    python -B tools/art/model3d/mvp_frames.py render dsmash && python -B tools/art/model3d/mvp_frames.py game sheet

## What changed (since 02:35)

- New: `tools/art/model3d/make_mvp.py`, `tools/art/model3d/mvp_frames.py`, and 33 action files in
  `tools/art/model3d/anims/`.
- Changed: `tools/art/model3d/check_hf.py` (`--dir`, `--gears`, and the step rule above),
  `tools/art/model3d/README.md`, `make_anims.py` (walk and run are now his own files; in fsmash's `recover2` the
  front foot is lifted 3 px, the only change to the forward smash's motion besides the swing drawing).
- Written: `art/frames/gladiator/` (37 strips and `gladiator.json`), `art/frames/_drawn_backup/`,
  `art/previews/model3d/mvp/`, `gladiator_mvp.png`, `gladiator_mvp_attacks.gif`.
- `docs/ai_assets.md`: the game frames are logged under "In the build". There are no new AI assets: the frames are
  rendered from the logged 3D sample.
- Nothing in `core/`, `content/`, `view/` or `tests/` was touched. No git was run.

## Questions for the owner (still open)

1. **How to store the 3D files?** 46 GLB models, 106.3 MB in all (largest 6.2 MB), plus 78 MB of their input
   pictures in `art/reference/*/3d/`. The choices:
   - Git LFS: versioned with the code but kept out of the normal history.
   - A separate backup folder outside the repo.
   - Not stored at all: every job id is in `docs/ai_assets.md`, and Higgsfield keeps the results for download while
     the account has them.

   31 of the 46 GLBs are already in the GitHub backup as plain files. The coordinator acts on your choice.
2. **The other warriors stay stopped** (11 have models, unchecked, 647.5 credits). They resume only when you say
   which warriors are next and set a credit cap for that batch.

# Hand-off: 3D art route (the Gladiator's MVP frames)

Written 2026-12-08, about 05:45, by the session that ran the Higgsfield runs. Replaces the 02:35 version.
Updated about 06:20: walk and run were re-made at the game's speeds, with `"ground"` (the coordinator's request). The task,
relayed by the supervisor from the owner: "yes finish the mvp but use the complete 3d higsfeild ones for it".
Updated about 14:00: a new walk for the slower walk speed (the owner: "Slow it to fit", then "yes" to the sample).
Updated that evening, by the coordinator: the owner said "bring the old speed back". `walk_speed` is 618 again, and
`walk.png` and its manifest entry are fa66403's again (`"ground"` 4.828125). The slow walk is in git at 7e0db45;
`tools/art/model3d/make_mvp.py` and `anims/walk.json` still make it until the refine session remakes the walk.
Updated about 08:15: a quality pass on all 37 moves was tried as a sample and turned down by the owner; the frames
stay as they are (decision 3 below).

> **Read first.** Everything from "Where things stand" down describes the set before the refine pass and is kept
> as history. It is out of date on these points: the walk is now 24 drawings made for walk_speed 618 (a light jog:
> at 4.83 px a frame a foot cannot stay down through a step), not the 20-drawing or the 2 px walk; `mvp_frames.py
> game` would write the pre-refine set, with make_mvp.py's 2 px gait stretched to 4.83, so use `refine_frames.py
> game`; `art/previews/model3d/mvp/` is the pre-refine set (its walk is 7e0db45's 2 px walk), the current previews
> are in `art/previews/model3d/refine/`; and the cycles' `ground` is read by view/main.gd, which steps a cycle by
> speed over ground (MVP §8.6).

## The refine pass (2026-12-08, evening): all 37 re-animated, blade x1.2

The owner: "use fable to refine the movment and animations looking and working at a high quality. also make his
sword a little longer", then on the four-move sample "Yes, do all 37", and "look at smash ult to add better motion
animations where they are lacking like falling and others".

- `art/frames/gladiator/` now comes from `tools/art/model3d/refine.py` (action files in `anims_refine/`) and
  `refine_frames.py` (render, pixel step, checks, game frames), not from `make_mvp.py` + `anims/`. `anims/` and
  `mvp_frames.py` still make the set as it was before this pass (and `refine_frames.py reach` reads it as "old").
- Make them again: `python -B tools/art/model3d/refine.py`, then `refine_frames.py render`, `check`, `game`, `sheet`,
  `reach` (same script, one step each). About 15 minutes for the render.
- Animated on tracks in refine.py (each part has its own keys): walk (24 drawings, ground 4.828125 = walk_speed 618),
  run (20, ground 7.3671875), fsmash, hit, fall (a 24-frame loop on twos, was 30), jump, tumble.
- The other 30 keep the game's key poses and are re-timed by `refine.retime`: the torso gets to a pose 1 frame after
  the hips, the sword arm 1, the blade and the shield arm 2; a hit pose is reached in 2 frames and passed by 12% the
  frame after; a drawing is made on every frame where something moved more than 2 degrees. Attacks get a swoosh under
  the blade on the frames round the hit (not the two shield bashes).
- The blade is 1.2x long from the guard, stretched at render time (`render_hf.py --blade`, set by
  `refine_frames.BLADE`); the bought model and `gladiator_hf.blend` are unchanged.
- len, active and charge are unchanged; every active frame shows a hit drawing; cells 192x160, ground point (96,144),
  same manifest format. Checks: `refine_frames.py check` 0 failing on all standing moves, no clipped cell; the
  game's tests 266 of 266.
- Two pixel-step fixes (refine_frames.trail): a blade tip or swoosh under the ground line is cut at the line (land,
  skid, dizzy, dsmash: 1 to 5 px of tip); the in-between drawings of roll_f and roll_b are moved so the ball stays
  on the ground.
- Reach: `art/previews/model3d/refine/reach.md` has the tip per attack, old and new, and a per-hitbox proposal
  (the far hitbox of each sword move 2 sim px further out, nair's radius +2, shield bashes the same). The
  coordinator applies it to content/.
- Four more animations (the owner: "Yes to both"), 41 in the manifest: `turn` (8 frames), `dash` (10, the run's last
  10 drawings out of a low launch, so the run follows on), `turn_run` (12), `landing_lag` (16). The view already
  played these names. A turn's first drawings are drawn mirrored (him still facing the old way), since the sim
  turns him at once. `land` is re-animated: the squat is held on the drawings the game shows in a 2- or 4-frame
  landing. `refine.EXTRA` lists the four.
- check_hf.py's 1 px planted-foot rule fails on turn (3.5 px), turn_run (3.6 px) and dash (2.5 px): his feet pivot
  or slide in these on purpose. The other 38 pass. Tests 278 of 278.
- Previews: `art/previews/model3d/refine/gladiator_all37.gif`, `gladiator_mvp.png`, `<move>_sheet.png`;
  `refine/before/` is the set as it was.

## Where things stand

- **Done: the MVP fighter's frames come from the 3D Gladiator, gear set A** (short sword and tall shield, the
  `short_sword` class). All 37 moves of MVP.md §8.6 are game strips in `art/frames/gladiator/<move>.png`, with
  `art/frames/gladiator/gladiator.json` in the existing format (PLAN §12.4: 192 x 160 cells, ground point
  (96, 144); each move has png, frames, at, len, loop, plus active, charge and roles where timings.json has them).
  Every entry's `art_source` starts with "3D:".
- **Walk and run play at the game's speeds.** They are cycles of 20 and 14 drawings, one per game frame at full
  speed. Their manifest entries carry `"ground": 4.828125` and `"ground": 7.3671875`: how far the planted foot moves
  back per animation frame, in the frame's own px, which are the game's full walk and run speeds (walk_speed 618
  again since the owner's "bring the old speed back"; it was 256 from "Slow it to fit" until then). A game that steps a
  cycle by ground speed plays them at the rate they were drawn. `view/frame_player.gd` does not read `ground` yet; at
  full speed, one drawing per frame, it plays them right anyway.
- **Replaced:** the drawn run and forward smash. Copies of their strips and manifest entries are in
  `art/frames/_drawn_backup/`. The paper doll (`art/parts/gladiator/`) stays only as the fallback.
- **To look at:** `art/previews/model3d/gladiator_mvp.png` shows every drawing of every move, with the game frames
  each one is on and a red bar under the hit drawings. `art/previews/model3d/gladiator_mvp_attacks.gif` plays the 15
  attacks side by side at game speed, with a red bar while each one is active. `gladiator_mvp_cycles.gif` plays the
  walk and run over ground ticks that move back their `ground` each frame, so a planted foot keeps still on the ticks.
  Its frames are 20 ms, the fastest a GIF plays, which is 5/6 of game speed.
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

Walk and run: 20 and 14 frames, looping, one drawing per frame, `ground` 4.828125 and 7.3671875 (the walk is fa66403's again).

## Checks (all passed again at about 06:15, after the new walk and run)

- **Again at about 14:00, after the 2 px walk:**
  - Only `walk.png` and the walk entry's `ground` changed; the other 36 strips and entries are byte for byte as in
    fa66403.
  - Walk feet: a sole on row 143 in all 20 drawings; slide at most 0.45 px. On the render, planted feet move back
    2.02 px a frame on average.
  - The full foot check passes (24 moves, 0 failing, nothing clipped).
  - The move viewer plays all 37 moves (walk 20 of 20, 0 problems).
  - Tests: 214 of 215. The suite has grown since the 46. The one failure, `tests/view/test_bot.gd`
    `test_the_bot_does_not_walk_off_the_stage` ("the CPU lost no Life", 2 against 3), only runs the sim and loads
    no art. It came after the build's change to core/fighter.gd (WALK_SPEED 256), not after the new walk files.

- **Tests:** 46 of 46 (the baseline), `tests/view/test_frame_player.gd` included. `run_tests.ps1` imported the new
  strips first.
- **Move viewer:** `view/move_viewer.tscn` was run headless with the gladiator selected. Each of the 37 moves played
  for its full length, and every drawing was shown, inside its strip, with the doll hidden (walk 20 of 20, run 14 of
  14). 0 problems.
- **Feet:** `python -B tools/art/model3d/mvp_frames.py check` covers the 24 standing moves. In every drawing with a
  foot down, the lowest sole is on row 143 (the row above the ground point) with nothing below it. A planted heel,
  ball or toe moves at most 1 px between drawings (walk and run measured against ground moving back their own `ground` each drawing: at most 0.42 px in the walk and
  0.58 px in the run). Only a real
  step is let off: a pair of drawings moving a foot more than 4 px, as when a roll's foot touches down.
  - The check used to let a whole foot off if any one pair was a step. It now lets off only that pair. Two kinds
    of foot-skating were found and fixed (the second showed only under the stricter rule):
    - a heel slide of 1 to 1.5 px from a deep crouch straight to the guard, in both rolls and the down smash;
    - the front foot dragged home along the ground over two drawings, 1.2 to 4 px, in jab2, dash_attack and fsmash.

    The rolls and the down smash now pass through a half-crouch drawing. In those three attacks the front foot is
    lifted 3 px in the recovery drawing, so it steps home. The full check passes under the stricter rule.
- **No drawing is clipped** by its cell's edge.
- **The manifest** was checked as the test checks it: strip width = frames x 192, hit on every active frame, a
  wind-up on the charge frame. Walk and run carry `ground`; run and fsmash are still in it.

## Known limits (test art)

- **The walk's steps are quick.** At 2 px a frame he takes about 6 steps a second (a 20-drawing cycle), because
  his legs reach only about 26 px of planted travel. Slower steps would need a longer cycle and a slower walk still.
  (At the old 4.83 px a frame a foot could stay down only about 5 of 20 drawings: a jog.)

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

    python -B tools/art/model3d/make_mvp.py              # 35 action files; jab1 and fsmash come from make_anims.py
    python -B tools/art/model3d/mvp_frames.py            # render all 37, write art/frames/gladiator, sheet and GIFs (~4 min)
    python -B tools/art/model3d/mvp_frames.py check      # the feet, ground and clip checks
    python -B tools/art/model3d/mvp_frames.py render dsmash && python -B tools/art/model3d/mvp_frames.py game sheet

## What changed (since 02:35)

- Since 08:15, the walk at 2 px a frame (make_mvp.py `GAIT` and `step()`, only `anims/walk.json` changed):
  - A foot is down 13 of 20 drawings and both are down at each change of step. The body is highest over the planted
    leg, with a 2 px bob.
  - The sole is held level on screen: toe up 2.7 degrees, against the camera's tilt. Before, the ground snap dropped
    the heel half a pixel when the foot flattened.
  - The hips are held square and their swing goes to the chest, so a planted foot no longer turns with them.
- Since 05:45:
  - make_mvp.py now makes walk and run, at the game's speeds (`GAIT`), with `ground`.
  - make_anims.py writes only jab1 and fsmash.
  - mvp_frames.py puts `ground` in the manifest and makes `gladiator_mvp_cycles.gif`.
  - check_hf.py measures a cycle against its own `ground`.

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

## The owner's decisions and open questions

1. **Storing the 3D files: decided at about 06:10, plain git** (the owner: "git"). The coordinator committed the
   models (4f49ed7), the game frames with `_drawn_backup/` (fa66403), and the tools and notes (ab1a5c1).
2. **Still open: the other warriors stay stopped** (11 have models, unchecked, 647.5 credits). They resume only when
   you say which warriors are next and set a credit cap for that batch.
3. **Quality pass: tried, then turned down at about 08:15. The 37 moves stay as committed (fa66403).** The owner:
   "no just use the old ones". The task, relayed by the supervisor: refine all of his cycles and animations, sample
   first. Two samples were shown at game speed, next to the shipped versions:
   - First: the walk as a low guarded advance, keeping a foot on the ground; dash_attack as a running thrust; nair
     with the blade in view through the whole sweep; a stronger hit reaction. The owner: "still not as fluid as i
     would like".
   - Second: the same three attacks with a drawing on every game frame, eased between the key poses (dash_attack
     7 to 33 drawings, nair 7 to 31, hit 3 to 10). Timing, active frames and the feet checks all held. This is the
     one the owner turned down.

   Nothing reached `art/frames/`. The previews in `art/previews/model3d/mvp/` match the game strips again, byte for
   byte. The first sample's code is in git history (7420559). The coordinator restored make_mvp.py and `anims/`
   from ab1a5c1, the code behind the game's frames, in fdc6edc. The second sample's make_mvp.py, its four action
   files and both GIFs are kept outside the repo, in the coordinator's shared session notes (`rejected_refine/`). Do not offer frame-by-frame in-betweens of these moves
   again unless the owner asks. Before another motion pass, ask what "fluid" should look like, for example with a
   reference clip.

# Paid sample: the Gladiator as a textured Higgsfield 3D model, rendered to pixels

The same job as the free trial (`tools/art/trial3d/`, plain shapes on a skeleton), with his body as a textured,
auto-rigged Higgsfield model (Meshy 7) and his two gear sets as Higgsfield models (SAM 3), so the owner can put the two
side by side. Everything the trial fixed stays fixed: the same skeleton, the trial's action file for rest
(`tools/art/trial3d/anims`, unchanged; walk, run, jab1 and fsmash are his own, see below), the same
camera, cell, ground point and pixel step (`tools/art/trial3d/pixelize.py`, called through `pixelize_hf.py`, not
copied). Both gear sets play the same action file for every move. Nothing in `tools/art/trial3d/` or
`art/previews/trial3d/` is written.

## Run it

Everything, from scratch (about 5 min: build 20 s, then 15 to 30 s per move and gear set, then 20 s of GIFs):

    sh tools/art/model3d/run_hf.sh               # build, rest walk run jab1 fsmash with gear A and B, compare files
    sh tools/art/model3d/run_hf.sh walk jab1     # build, only these moves, compare files (all moves rendered once)
    python -B tools/art/model3d/sheet_ab.py      # then the owner's A/B overview (run_hf.sh does not run it)
    python tools/art/model3d/check_hf.py         # the checks below (needs the renders; 75 s)

The steps it runs (from the project root; `B` is Blender 5.3):

    "$B" -b --factory-startup --python tools/art/model3d/build_hf.py -- [tools/art/model3d/gladiator_hf.blend]
    "$B" -b tools/art/model3d/gladiator_hf.blend --factory-startup --python tools/art/model3d/render_hf.py -- \
        --anim tools/art/trial3d/anims/walk.json --gear A --out art/previews/model3d/raw [--only 0 3]
    python -B tools/art/model3d/pixelize_hf.py --raw art/previews/model3d/raw --anim walk --gear A --out art/previews/model3d
    python -B tools/art/model3d/compare_hf.py

walk, run, jab1 and fsmash are rendered with `--anim tools/art/model3d/anims/<move>.json` (run_hf.sh `OWN`).
`make_anims.py` writes jab1 and fsmash from the trial's, and `make_mvp.py` writes the walk and run the game plays. The
A/B previews here show the earlier walk and run until run_hf.sh is run again.

**The MVP set** (gear A only, every move the game plays, in the game's own frame format; about 4 min):

    python -B tools/art/model3d/make_mvp.py              # the other 35 action files (anims/<move>.json)
    python -B tools/art/model3d/mvp_frames.py            # render all 37 (4 at a time) -> art/previews/model3d/mvp,
                                                         # then art/frames/gladiator, the sheet and the GIFs
    python -B tools/art/model3d/mvp_frames.py check      # check_hf.py on the standing moves + no clipped drawing
    python -B tools/art/model3d/mvp_frames.py render jab2 nair && python -B tools/art/model3d/mvp_frames.py game
                                                         # after changing some moves: re-render them, re-write the game files

`-B` (and `sys.dont_write_bytecode` in the scripts) keeps `__pycache__` out of the trial's folder when its modules
are imported.

| File | Does |
|---|---|
| `build_hf.py` | Makes `gladiator_hf.blend` from `art/models/gladiator/*.glb`: poses his A-pose skeleton into the trial rest pose and makes that the mesh's rest shape, turns and scales him into trial space (1 unit = 1 px, facing +X, up +Z, his right -Y, soles on z = 0, 74 px to the top of the head, origin under his hip joints), builds the trial armature with its joints on his, merges his vertex groups into its bones, binds him with an Armature modifier, keeps his texture, and puts each gear model where the trial's scripted piece is (`obj["gear"]` = "A" or "B"). Stores his foot measures on the rig (`rig["foot.R"]`, `rig["foot.L"]`: ankle height, heel and ball x from the ankle). |
| `gladiator_hf.blend` | Its output (13 MB, textures packed). |
| `render_hf.py` | `tools/art/trial3d/render.py` for a textured model: imports render.py and apply.py (camera, settings, depth pass, action files, so nothing can drift) and adds the textured toon shader, his foot in the leg IK and the helmet on whole pixels (below). Same raw file names and timing json as the trial, plus `"action"`: the action file it played. |
| `pixelize_hf.py` | `tools/art/trial3d/pixelize.py` (imported and run) with one more step after its despeckle, `calm`: a pixel more than 30 (summed RGB) from all 8 neighbours, with at least 5 opaque ones, takes their most common colour. Same arguments and files. |
| `make_anims.py`, `anims/` | His own action files, made from the trial's: `jab1.json` (a short forward cut, for the sword and the axe alike) and `fsmash.json` (the swing drawing changed, and the front foot lifted in `recover2` so it steps home), played by run_hf.sh (`OWN`) and by mvp_frames.py. Its `walk()` and `run()` (a looser upper body and a real run, after the owner's "Fix motion first") are no longer written to files. make_mvp.py's walk and run take their upper body from them. |
| `make_mvp.py` | The other 35 MVP action files in `anims/` (idle to dair): poses built from a few helpers (sword and shield by their angle in the picture, planted feet kept in place when the root moves, the head held level, an arm reach for the ledge), attack drawings timed by `tools/art/frames.py` `timing()` from `art/anims/timings.json` (`short_sword`) so the hit drawings sit on the active frames. Each file also carries `roles`. walk and run are cycles at the game's full speeds (`GAIT`, see "The MVP set") and carry `ground`. |
| `mvp_frames.py` | Renders every MVP move with gear A (render_hf, pixelize_hf) into `art/previews/model3d/mvp`, writes `art/frames/gladiator/<move>.png` and `gladiator.json` in the format `tools/art/frames.py` writes (checks the hit and charge drawings as `tests/view/test_frame_player.gd` does), keeps the drawn frames it replaced in `art/frames/_drawn_backup/`, and makes `gladiator_mvp.png`, `gladiator_mvp_attacks.gif` and `gladiator_mvp_cycles.gif` (walk and run over ground ticks moving back their `ground` a frame). An action file's `ground` goes into its manifest entry. `check` runs check_hf.py on it. |
| `check_hf.py` | The step-3 checks: planted feet against the moving ground, lowest row of every pixel drawing, palms and head against the bones the gear rides on. Runs itself inside Blender once per move and gear set on the action file the render played, then reads the pixel frames. A pair of drawings that moves a foot more than 4 px is a step (a lunge, a roll's foot touching down) and only that pair is let off. The ground moves back the action file's `ground` per drawing, or the trial's 1.442 and 3.684 px a frame for a walk or run file without one. `--dir` (default `art/previews/model3d`) and `--gears` (default `AB`) pick the renders. Exit 1 if anything fails. |
| `compare_hf.py` | The owner's side by side: `compare_<move>.gif` and `compare_rest.png`. Reuses `tools/art/trial3d/compare.py` (cells, labels, 20 ms GIF timing). |
| `sheet_ab.py` | The owner's overview from the pixel frames: `gladiator_AB.gif` (walk, run, jab 1 and forward smash, gear A above gear B, 3x, game speed) and `gladiator_AB.png` (every drawing at 2x, hit drawings underlined in red); while `art/previews/model3d/before/` (the first renders' frames and timing) exists, also `before_after_<walk|run|jab1>.gif`. Run it after run_hf.sh. |
| `run_hf.sh` | build_hf, render_hf, pixelize_hf and compare_hf, in order (not make_anims.py, not sheet_ab.py, not the checks); stops at the first step that does not print its OK line. |
| `.gdignore` | Keeps Godot from importing the .blend. |

Not part of this pipeline (from the buy step and the batch after it): `RECIPE.md` (the Higgsfield recipe),
`sample_workflow.js`, `all_warriors_workflow.js`, `inspect_glb.py` and `still.py` (GLB views).

Output in `art/previews/model3d/`, as the trial's: `<move>_<gear>.png` (strip, 192 px a drawing),
`<move>_<gear>_x3.gif` (60 fps game timing, 3x), `<move>_<gear>_sheet.png` (4x, labelled), `frames/`, `raw/` (4x
renders, depth passes, timing json, `*_probe_hf.json` from check_hf.py), for rest, walk, run, jab1 and fsmash, gear A
and B. From compare_hf.py: `compare_walk.gif`, `compare_run.gif`, `compare_jab1.gif`, `compare_fsmash.gif` (columns
"free test" and "Higgsfield model", both gear A, 3x, real game speed) and `compare_rest.png` (native reference, free
test, his rest with gear A and with gear B, feet on one row, heights in the labels). From sheet_ab.py:
`gladiator_AB.gif` and `gladiator_AB.png`. `VERDICT.md`: the owner's summary, written by hand. `warriors/` is not
from here.

## What was done differently from the plan, and why

- **render.py is imported, not copied.** render_hf.py only adds what a textured model needs; the camera, cell,
  scale, ground row and depth pass are the trial's own objects, so the two can never disagree.
- **build.py is run without its last line.** It has no `if __name__` guard, so build_hf.py executes its source minus
  the final `main()` (asserted) to get `new_scene`, `armature` and `gear`. It builds the trial's scripted gear once
  in a scratch scene to measure where each piece sits on its bone, then deletes it. No unbought piece needed it:
  all six were bought.
- **Bands without lamps.** Instead of a lamp + Shader to RGB, the light band is picked from the surface normal against
  `render.LIGHT` at the trial's cuts `render.BANDS`, as the trial's own toon shader does: the same bands, no shadows,
  no lamp to keep in step. Band levels `BAND` = 0.8 / 1 / 1.45 times the texture colour.
- **Colour grade per model (`GRADE`, `CAP`).** pixelize.py votes each 4x4 block onto the Gladiator's palette by
  RGB distance. Raw texture colours landed on the wrong tones: bronze gear has almost no blue and fell to dark
  red-brown; cream quilt and light skin in the light band fell to steel grey and khaki. So each model gets a
  saturation and gain (`GRADE`), and the light band brightens a colour only until its brightest channel is 215
  (`CAP`). A Lab-distance vote was tried and dropped: it turned the shield red into skin. Helmet A, shield A and
  helmet B are graded dark (gain 0.72, 0.6 and 0.75): brighter, helmet A's bronze voted onto the light skin and light
  bronze (one tone) and he read bare-headed, shield A's face split into three browns and read as striped wood, and
  helmet B's dark steel came out light grey and tan, the tone of his quilted sleeve.
- **His foot in the leg IK** (`render_hf.solve_leg`). The action files place the trial's ankle 4 px above a boxy
  sole; his ankle is 6.2 px up, 5.7 px in front of his heel and 3.7 px behind his ball. Three steps, all in
  render_hf.py, the action files untouched:
  1. Pivot match: the ankle target moves so his heel's bottom end (toe up) or his ball joint (heel up, as the
     action files were written, so toes bent back flat stay put) lands where the trial's does, a fixed offset along
     the ground. Planted feet then keep their spot as the trial's do.
  2. Ground snap: a planted foot (lowest point under 1 px) is moved up or down until its lowest point on screen is
     where every planted trial sole's is (`GROUND_Y`, 4x row 571.6, which the trial's ik heights were set to by
     hand). His rounded sandal sat up to 1.4 px higher on screen than the trial's box, and in three run drawings
     missed the ground row.
  3. Reach: his ball joint is 3.3 px nearer his ankle than the trial's, so with the heel up 45 to 55 degrees and
     the toes where the trial's are, his ankle comes out up to 1.35 px lower than the trial's: past his reach in
     the deepest push-offs (back leg straight). The thigh is stretched along its length that much (at most 4 %,
     walk and run back leg only); the foot does not inherit the stretch. `render_hf.build_action` keys the thigh
     scale, which apply.py does not key.
- **Heel skin.** Meshy gave his heel up to a third of the shin's weight, so a planted heel slid up to 1 px whenever
  the shin turned over it. build_hf.py fades the shin's share out toward the sole (none below 1 px, all of it at the
  ankle), so the sole moves with the foot alone, as the trial's rigid foot does.
- **Helmet fit.** Each helmet is measured inside by ray casts at its rim (`RIM`), scaled to his head x 1.14 (as
  the trial's `HELM`, which draws helmets big for a heroic read) and set so its rim sits 0.42 of his head height
  below the top of the head (`BROW`), then grown about his neck (the head bone's base) x1.5 (A) and x1.3 (B)
  (`HELM_MORE`), so they grow up and out, not down over his face. At x1.14 alone helmet A was 18 px wide and 21 tall
  (the free test's 28 x 36) and read as a cap.
- **Helmet on whole pixels** (`render_hf.snap_head_gear`). Each drawing, the helmet is moved by minus the sub-pixel
  remainder of its box centre on screen (0.5 px at most), so it lands on the pixel grid the same way every time. Its
  fine texture had aliased under the head's sub-pixel moves: up to 17 % of helmet A's pixels changed colour per walk
  drawing, against 3 % on the free test's flat banded helmet.
- **Specks** (`pixelize_hf.calm`). His textures left about twice the free test's lone pixels, new in every drawing,
  so the body shimmered in motion. Texture blur, median filters and band changes did not help or made him muddy.
- **Weapons and shields.** Sword and axe lie along the weapon bone over the trial piece's length, the grip end
  where the trial's is; shields stand on the offhand bone as tall as the trial's, the face as far from the fist. The
  round shield (B) was stretched from 0.87 to 1 wide. Shield A gets the trial scutum's width, 22 px (build.py
  `scutum` W), and 0.9 of its height (`SLIM`): with the model's own shape it was 26 px wide and hid his belt, chest
  and lead arm.
- **His own jab1 and fsmash** (`make_anims.py`). The trial's jab1 is a thrust, which with the axe was a straight
  poke; his is a short downward cut ending forward, the same for the sword and the axe (the trial's guard, recover
  and timing, hit on frame 4). In the trial's fsmash swing drawing (#4, frame 13) his straight-up sword arm crossed
  his face and he looked headless: his shoulder joint is 8.3 px from his midline (the free test's 13) and 4.2 px below
  his head joint (7.0), and his quilted arm is thick. His swing turns the chest toward the camera (twist +10, not
  -10) and raises the arm 14 degrees more with the hand 14 back, so the blade keeps its angle.
- **Vertex groups** (`MAP`): Hips -> hips, Spine02 -> spine, Spine01 and Spine and both Shoulder (clavicle) groups
  -> chest, neck -> neck, Head, head_end and headfront -> head; per side Arm, ForeArm, Hand, UpLeg, Leg, Foot,
  ToeBase -> upperarm, forearm, hand, thigh, shin, foot, toe. The Meshy rig has no finger or twist bones. His right
  is the sword arm and the back leg, as the trial's.

## Checks (check_hf.py, after the fixes above)

All pass (exit 0), gear A and B alike, re-run after the review fixes (jab1 and fsmash on his own action files; only
the jab1 numbers changed, as it is now a cut). The free test's numbers in brackets were measured the same way on
`tools/art/trial3d/gladiator.blend` (the heel and toe ends of its soles), with a one-off script. The walk and run here are the sample's. The game's walk and run (make_mvp.py) are checked by
`mvp_frames.py check`.

| | walk | run | jab1 | fsmash |
|---|---|---|---|---|
| lowest row of each pixel drawing | 143 in all 8 (same) | 143 with a foot down; 137 and 138 in the two flight drawings (138, 138) | 143 in all 6 (same) | 143 in all 11 (same) |
| planted foot: worst move between two drawings once the ground's own move (1.442 and 3.684 px a frame) is taken off, game px | heel 0.54, ball 0.45, toe 0.23 (heel 0.71, toe 0.15) | heel 0.64, ball 0.69, toe 0.28 (heel 0.84, toe 0.12) | 0.54 (the free test's thrust: 0.30) | back foot 0.77 (0.54); the lead foot's lunge step of 5 to 9 px is the move's own (same) |
| palm against the weapon or shield bone, head against the helmet's, game px | 0.13 at most | 0.12 | 0.15 | 0.15 |

The heels move most where the foot rolls from heel strike to flat, as the free test's do. Tearing, collapse and
candy-wrapper twists were looked for by eye on the 4x renders of every drawing (shoulders with the sword or axe
overhead in the fsmash wind-up, elbows in jab1, hips and knees in the run and the lunge, ankles in push-offs): none.

## Pixel measures after the review fixes (2026-12-08)

Measured with one-off scripts on the pixel frames and on part-ID renders (body, helmet, shield, weapon in flat
colours, posed as render_hf.py poses them), the free test's measured the same way. Before = the renders the review
saw.

| | before | now | free test |
|---|---|---|---|
| standing height, gear A / B (compare_rest.png) | 77 / 76 px | 86 / 81 | 89 / 76 |
| helmet A at rest: size, share in light skin + light bronze (they read as bare skin) | 18 x 21 px, 189 px, 57 % | 27 x 32, 424 px, 5 % (mostly #a26b39, #70442b, #906536) | 28 x 36, 583 px |
| helmet B at rest | 12 x 18 px (review) | 15 x 22, 181 px, 55 % steel greys | 19 x 23 (review) |
| shield A: width; share of his pixels, walk / run | 24 to 31 px; 32 to 39 % / - | 20 to 27 and 16 to 21; 23 to 30 % / 23 to 29 % | 20 to 28 and 15 to 19; 20 to 25 % / 20 to 24 % |
| shield A face at rest | #43211e, #492620, #643b27 almost even | #43211e 341 px of 664 (the rest: rim and boss) | |
| helmet pixels that change colour per walk drawing (best whole-pixel shift), A | up to 17 % | 2 to 7 % (2 to 4 % where the helmet shows in both drawings; the rest is shield A's edge crossing it) | 2 to 3 % |
| the same, run A / walk B / run B | up to 12 % / 11 to 12 % / 11 to 12 % (review) | 1 to 4 % / 0 to 1 % / 0 to 2 % | B: 3 to 5 % (review) |
| lone pixels per drawing (more than 30 from all 8 neighbours), walk / run / fsmash, gear A | 88-113 / 79-101 / 93-122 | 38-55 / 48-67 / 49-71 | 50-75 / 46-70 / 45-85 |
| helmet seen in the fsmash swing drawing (#4), 4x, A / B | 44 % / 37 % | 77 % / 75 % | A: 67 % (review) |

Helmet B shows less of itself in the swing than with the new pose on the old helmet (88 %): grown x1.3 about his
neck, it reaches up behind the raised arm. More of it shows in pixels all the same (138 game px).

## Limits left

- **Slimmer than the free test.** Standing he is 86 px to the top of helmet A and 81 with helmet B (free test 89
  and 76, reference 90), with about a sixth fewer pixels: his body is leaner. His height is set by `HEIGHT` = 74
  (soles to the top of his head, as the trial's head bone); making him bigger is one number, but it changes his size
  against the other fighters.
- **Open hands.** The Meshy rig has no finger bones, so his fingers stay straight around the sword, axe and shield
  grips. Plain in the 4x renders, about a pixel at game size.
- **Invented backs.** SAM 3 made each gear model from one picture: the backs of the shields (seen in jab1 and
  fsmash) and the insides of the helmets are its guess.
- **Changed body.** His back leg is stretched up to 3.8 % in five walk and run drawings (`reach`), and the skin at
  his heels now follows the foot only.
- **Colours.** pixelize.py votes his colours onto the free test's palette, which has no bright cream and no
  saturated bronze: the quilt and the bronze come out a step darker and browner than his texture. `GRADE` and `CAP`
  are tuned by hand for this palette.
- **Not run on him:** the trial's attack checks (`check_attack.py`: swing speed, arcs, pixel flicker on planted soles
  and the helmet). Rest, walk and run are the trial's own files; jab1 keeps the trial's timing but is a cut, not a
  thrust, and fsmash has its own swing drawing, so `compare_jab1.gif` and `compare_fsmash.gif` set slightly different
  moves side by side. The helmet's flicker and the lone pixels were measured (above); the soles' were not.
- **Helmet off his head by up to half a pixel** (`snap_head_gear`), on purpose: it lands on whole pixels.
- In the run's first flight drawing his lowest pixel is one row higher than the free test's (137 against 138).

### The MVP set (make_mvp.py, mvp_frames.py)

- **Walk and run at the game's speeds.** At full speed the game moves him 2.0 px a frame walking and 7.37 running
  (`tools/art/gait.py` `game_speed()`, from core/fighter.gd and view/main.gd). make_mvp.py draws the walk (20
  drawings) and run (14) at those speeds, one drawing per game frame. Their files carry `"ground"`: how far a planted
  foot moves back per animation frame, in frame px. The game uses it to play a cycle at the rate it was drawn at any
  speed. The legs follow `GAIT`, the step path of gait.py: heel strike, flat, up on the ball, fold, swing, reach. The
  upper body is make_anims.py's walk and run, sampled at the same point of the cycle.
- **A leg's x is foreshortened on screen.** It shows at 0.848 at hips twist 0 and at less as the hips twist. So each
  planted foot moves back `P / fac` in the action file to move P px on screen (`fac` from the frame's hips twist).
- **The walk keeps a foot down.** At 2.0 px a frame (WALK_SPEED 256, the owner's "Slow it to fit") a foot is down
  13 of the 20 drawings, both at each change of step. The body is highest over the planted leg (2 px bob), the hips
  are held square (their swing goes to the chest), and the sole lies level on screen (`level`: toe up 2.7 degrees
  against the camera's 5-degree tilt). Another walk speed needs `strike_x` and `off_x` fitted again: about 26 px of
  planted travel is all his legs reach. At the old 4.83 px a frame the walk was a jog.

- **Fitted numbers.** `BALL_O` (where the tucked ball's middle sits), the roll heights (`ROLL_F_DZ`, `ROLL_B_DZ`,
  `LEDGE_ROLL_DZ`), `REACH_FIX` and `PALM` (the sword palm on the ledge corner) were measured on this model's
  renders. Measure them again if the body, the rig or the camera changes.
- **Mirrored drawings.** The forward roll's last three drawings (up, rise, end) are flipped left to right by
  mvp_frames.py (`"mirror": true` in the action file): he comes up facing back, because MVP.md has ROLL_F end in
  IDLE "facing turned around". Turning his hips 180 in 3D does not work: the leg IK bends the knees towards +x. The
  `_x3.gif` and 4x sheet in `mvp/` show those drawings unflipped; the strips and the contact sheet show them flipped.
- **Heel crease.** In a deep crouch his skinned heel creases back about 0.2 px for every px of depth. So going
  between the crouch and the guard takes a half-crouch drawing (`HALF`, also used in the rolls and the down smash's
  recovery), or the planted heel moves more than 1 px.
- **Ledge moves.** Posed against the corner where the sim puts it (16 px ahead and 64 px up at the start, then a
  straight line). The sword palm lands within about 1.5 px of the corner. The shield pressed to the wall overlaps
  the wall's face (the camera is at 32 degrees), and he slides along the sim's straight line.
- **Blade turned by the wrist.** To point the blade backwards low (the down smash's back hit), the hand's twist is
  180. Bending the hand round instead tips the blade into the depth, where it shows at half its length.
- **Chest twist and the shield.** A chest twist towards the camera shows a blade pointing back at full length, but
  turns the shield edge-on (the down smash's back hit and follow).

### The refine pass (refine.py, refine_frames.py)

The game's frames now come from these two, not from make_mvp.py and mvp_frames.py (which still make the set before
the pass). `python -B tools/art/model3d/refine.py` writes `anims_refine/<move>.json` for all 37; then
`refine_frames.py render | check | game | sheet | reach`. The blade is 1.2x (`refine_frames.BLADE`). What each does
and what changed: docs/handoff/art-3d.md, "The refine pass".
The walk described above (2.0 px a frame at WALK_SPEED 256, a foot always down) is make_mvp.py's old walk, not
the game's: WALK_SPEED is 618 again and the game's walk is refine.py's 24 drawings.

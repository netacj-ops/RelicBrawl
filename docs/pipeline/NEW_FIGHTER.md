# Making a new fighter

**Status: second version (2026-12-10), written after the Ronin's full set.** Every step below was run for the Ronin.

How a fighter is made: **a 3D rig gives the poses and the timing, an image model draws each pose in the owner's
reference sprite's style, and tools cut the drawings to game cells.** The owner picked this route for the Ronin
("this one looks the best") after turning down the pixelized 3D model ("his model doesnt look like the original
render and is fuzzy looking"). The Gladiator was made the older way (pixelized 3D, `tools/art/model3d/RECIPE.md`).

One fighter = one move file, one settings file, one animation file and one reference sprite.
Run the commands from the repo's root. Blender 5.3 is expected at
`C:/Program Files/Blender Foundation/Blender 5.3/blender.exe`. `S` below is any scratch folder.

| # | Step | Command or file | Who decides | Quality gate |
|---|---|---|---|---|
| 0 | Note the test count | `.\run_tests.ps1` | | The same count or higher at the end |
| 1 | **The look, one still** | The owner's reference sprite in `art/reference/raw/` and `native/`. Draw ONE idle frame by step 7's method | **The owner** | **Hard gate: the still beside the reference must read as the same character before any animation is made.** |
| 2 | Moveset | `content/moves/<weapon>.json` (start from `content/moves/_template.json`), `content/fighters/<name>.json`, a class in `art/anims/timings.json`, `docs/fighters/<name>_moveset.md` | Design by hand; the owner reads the one-pager | `python tools/art/fighter_check/check.py <name> gladiator --matches 40` ends with `CHECK OK` |
| 3 | Rig | A whole-body 3D model (`tools/art/model3d/RECIPE.md`), settings in `tools/art/model3d/fighters/<name>.json`, `python -B tools/art/model3d/fighter.py <name> build` | **The owner approves the credits first** | Prints `BUILD OK`. One whole model: the owner turned down separately fitted helmets ("just make a whole samuri so it look right"). The rig only has to pose well; nobody sees its surface |
| 4 | Animations | `tools/art/model3d/fighters/<name>_anims.py` (copy `ronin_anims.py`), `fighter.py <name> anims <move> ...` | By hand | See "The motion" below |
| 5 | Pose renders | `blender -b <name>_hf.blend --factory-startup --python big.py -- 12 --anim tools/art/model3d/anims_<name>/<move>.json --gear A --out S/big --fighter <name>`; then `python tools/art/model3d/redraw.py poses S/big <move> art/reference/<name>/<move>_a` | | **Look at every pose picture before paying for a drawing** (the owner: "you need to reveiw every pose to look right"). See "Pose review" |
| 6 | **Sample gate** | Idle, run, one jab, the forward smash: steps 7 and 8, then a GIF beside the Gladiator at game speed | **The owner says yes before anything more is drawn** | |
| 7 | Drawings | Upload the pose pictures, one image job per pose. See "The drawing prompt" | **The owner approves the credits** (1.25 a drawing; the Ronin's 48 animations use 318 drawings: 276 for the full set plus the sample's, 309 full-set jobs with 33 retakes). Log every job in `art/models/<name>/assets.json` and `docs/ai_assets.md` | Each drawing beside its pose: same stance, same sword direction, same hands |
| 8 | Cells | `python tools/art/model3d/redraw.py cells S/big <move> art/reference/<name>/<move>_a art/reference/native/<ref>.png [height] [blade=1.15]` | | Loops (walk, run) use `height` so the size does not pop |
| 9 | Strips and manifest | `python tools/art/model3d/strips.py <name> content/moves/<weapon>.json` writes `art/frames/<name>/*.png` and `<name>.json`; with the move file it draws a slash trail from the sword out to every hitbox the drawing does not reach, except on a move that has its own slash-effect sheet in `art/fx/<name>/` (hitfit.py lays those sheets over the frames when it measures) | | It refuses a strip wider than 8192 px, an empty cell, a missing first drawing, or a ledge climb/roll that does not end on the floor |
| 10 | Hitboxes against the drawings | `python tools/art/model3d/hitfit.py <name> content/moves/<weapon>.json --sheet S/hit.png` | Look at the sheet: the trails must read as swings | No hitbox centre off the drawing (a hitbox below the cell, like a meteor under the feet, cannot be drawn: say so in the hand-off); step 2's check still passes |
| 11 | Finish | Tests, `docs/handoff/<task>.md`, tell the Game session the files | | Test count as in step 0 or higher |

## The motion (step 4)

- Every part has its own keys on its own frames (`Tracks`): hips first, chest after, hands last. No pose-to-pose
  blending of the whole body (the owner turned that down twice).
- Lengths, hit frames and charge frames come from `art/anims/timings.json`, the same numbers as the move file.
- **Give the fighter his own style** (the owner: "make sure the moves have there own style", "reference how a samurai
  might attack for the directional poses"). Look up how the weapon is really used and build each direction from it.
  The Ronin: forward = a diagonal cut from the shoulder; up = a rising cut that ends overhead; down = a kneeling low
  sweep (in the air: a two-handed plunge); back = a two-handed thrust past the hip without turning round; one-handed
  cuts keep the free hand as a fist at the hip; the dash attack is a draw cut into a lunge.
- Moves that are not attacks (rolls, get-ups, ledge) can borrow the Gladiator's body motion (`borrowed()`), with the
  new fighter's own arms and weapon. Their last drawings must ease into his own stance.
- Walk and run cycles: `refine.cycle()` with his own gait numbers and his full speeds from his fighter file.

## Pose review (step 5)

The drawing copies the pose, faults included. Faults found on the Ronin's rig and fixed before drawing:

- an arm held straight out with an open hand (reads as a T-pose): put the hand on the weapon or a fist at the hip;
- a move that ends with the weapon low and snaps to the stance on the next frame;
- a hand floating up while he lies on his back (a wrist angle meant for a shield);
- a move that silently was not regenerated after an error: check the file dates of `anims_<name>/*.json`.

## The drawing prompt (step 7)

Three reference pictures per job, in this order: the pose picture, the owner's reference sprite, the approved idle
drawing. Model `gpt_image_2_6`, quality high, 1k, 1:1.

**The image model follows the words over the pose picture.** A prompt that describes the move ("a low kneeling sword
cut") gives the same stock stance for every frame of that move; that cost the Ronin 46 credits. So:

- name the move in three or four neutral words ("a sword attack on the ground");
- then state **this frame's** sword direction (16 directions, from the blade's two end points in the render's
  `<move>_A.json`), whether one or both hands hold it, and, for attacks, the stance (upright, knees bent, on one knee);
- say the legs stay separate and a free hand is a fist;
- the background comes back black with a glow whatever the prompt says; `redraw.py cells` cuts it away.

Draw one move first, look at it beside its poses, then send the rest (12 jobs a batch). Frames that are the same
pose (a move's first frame is the stance; several rolls end standing) need one drawing, not one each.

## Traps

- Do not move the hitboxes to the drawings. On the Ronin, putting them on the drawn blade (or even pulling each just onto the
  drawing, `hitfit.py --fit`) cut his reach and his CPU wins from 11 of 40 to 4 to 6; the jab chain and short-hop aerials
  failed the check. The balanced hitboxes stay, and the strips get trails (step 9), as the audit asked (ANIM-7).
- `art/anims/timings.json`: never find a class by searching for its name (the name also appears in the notes at
  the top). Edit the exact line, then run `check.py <name> gladiator --only file`.
- The `.blend` is never committed (`.gitignore` has `*.blend`); `fighter.py <name> build` remakes it in seconds.
- An uploaded picture must be confirmed (`media_confirm`) before a job uses it.
- The Ronin's cells are 256 x 160 with the ground point at x 112 (the Gladiator: 192 x 160, x 96), so a lunge fits.
  The manifest says so in `cell` and `anchor`; the view must read them (`docs/pipeline/multi_fighter_proposal.md`).
- The game's CPU only attacks from 34 px or nearer. A long-reach fighter looks weaker in CPU matches than he is;
  `check.py` has a "spaced" row for that.

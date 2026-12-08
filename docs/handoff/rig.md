# Hand-off: the Gladiator rig run

Workflow `wf_53bece62-1c8` (base-fighter-rig), run by the coordinator session. It finished on 2026-12-08 at about 04:00. It used 11 agents: the leg rebuild ran on Fable, and the reviews, the gait step and the final check ran on Opus 5.5 at max effort after Fable hit its limit. The backups are 3987e55 (the leg rebuild, part of the first backup) and 4e8d519 (everything after it).

**Since then, 2026-12-08 at about 04:16:** the owner decided "yes finish the mvp but use the complete 3d higsfeild ones for it". The MVP shows the 3D Higgsfield Gladiator from `art/frames/gladiator/`, and the paper doll below is a fallback only, with no new doll work. The art items under "Unfinished" therefore wait unless the owner asks for them.

## What it did

- **Feet.** It rebuilt the Gladiator's legs with separate feet (`tools/art/legs.py`; the foot bones and `"sole"` are in `art/rig.json`). `view/doll.gd` and `view/doll_anim.gd` use the same maths as the tools. A foot hangs from the ankle and turns with the pelvis, not the shin. Keys `foot_f` and `foot_b` add a pitch: positive raises the heel, negative raises the toe.
- **Attacks.** It animated the 15 short-sword attacks and the missing reactions. Four reviewers then re-posed the shield and strike frames in `art/anims/gladiator/jabs_tilts.json`, `smashes.json`, `aerials.json` and `art/anims/shared/mvp.json`: the shield now stands upright at the chest or hip instead of lying across the body. The lengths and active frames match `art/anims/timings.json` and `docs/MVP.md` §3.2.
- **Walk and run.** It remade `walk` (20 frames) and `run` (14 frames) in `art/anims/gladiator/stance.json` to cover the game's full speed: 4.83 and 7.37 px a frame (`WALK_SPEED` 618 and `RUN_SPEED` 943, × 2 / 256). `tools/art/gait.py` works the stance out from `core/fighter.gd`. If those constants change, run `python tools/art/gait.py gladiator --out art/previews/rig --game` again.
- **Lengths.** It set four shared lengths to the spec: `roll_f` 29, `roll_b` 34, `spot_dodge` 25 and `air_dodge` 52 (`art/anims/shared/movement.json`).
- **Victory.** It replaced `victory`, which was the idle held still.
- **Guide.** It added a "Playback speed" section to `docs/art/animation_guide.md`.

## Tests

- **Godot tests:** 46 of 46 passed before the run and 46 of 46 after. The coordinator ran them again at 04:05.
- **`anim_preview.py`:**

  | Library | Animations | Problems |
  |---|---|---|
  | gladiator | 20 | 0 |
  | shared, on the Gladiator | 25 | 0 |
  | grab | 6 | 0 |
  | abilities | 7 | 0 |

## Checked by hand

- **The final check agent:** it looked at all 45 Gladiator and shared animations enlarged. It recorded walk, jab1, fair and victory in the move viewer and matched them against the Python renders. The viewer shows drawn frames for run, so the doll's run was not checked in the engine.
- **The coordinator:** the walk strip at game speed and `art/previews/rig/gladiator_moveset.png`.
- **The owner:** was sent `walk_game_speed.gif`, `run_game_speed.gif`, `fsmash.gif` and the moveset sheet.

## For the view (MVP build, Track D, `view/main.gd`)

1. **Playback rate.** The view still plays `walk` and `run` one frame per game frame (`state_frame`). It must use the playback rule instead. The frames to advance each game frame are `abs(vx) / 618` for `walk` and `abs(vx) / 943` for `run` and DASH. The frame is a float kept per fighter: it starts at 0, carries on from DASH into RUN, and wraps at `len`. The divisors are the `Fighter` constants, not the tuned values. Until the view does this, the feet slide.
2. **Drawn frames.** The view and the move viewer show the drawn frames in `art/frames/gladiator`, not the doll, and after the owner's 3D decision that is what players see. A drawn cycle needs its own ground speed for the rule: the 3D session records it as a `"ground"` field (px a frame, in the frame's own px) for `walk` and `run` in `art/frames/gladiator/gladiator.json`. A drawn cycle without it plays one frame per game frame, as today.
3. **Victory.** The view never switches to `victory`. When it does, it should start the animation at frame 0.
4. **Shared animations.** `art/anims/shared/mvp.json` has `knockdown`, `getup`, `shield_break` and `landing_lag`, but the view still plays `crouch`, `land` and `tumble` for those states (MVP.md §8.6).

## Unfinished (art, after the MVP)

- **The walk is a jog.** At full speed it has to be: 26 px legs cannot keep a foot down at 4.83 px a frame. Below full tilt it plays in slow motion. Slower cycles are wanted; the spec fix names them `walk_slow` and `walk_middle` in §8.6.
- **Only the Gladiator has feet.** The other 14 bodies still have the foot inside the shin, and `legs.py` and `GAITS` hold the Gladiator's numbers only. This is why the Huscarl shows 10 to 12 below-ground problems in the shared animations.
- **Weak spots:**
  - The middle frames of the rolls, `ledge_roll` and `double_jump` are a jumble of parts.
  - The `dair` stab is hard to read.
  - `jab3` is small.
  - The `dtilt` tip only reaches shin height.
  - The shield hides the blade on `fair` f7, `nair` f5 and `fsmash` f14.
  - `taunt` is the stance held for 96 frames.
  - `roll_f` ends facing the other way, so the doll flips on the first idle frame.
- **Old pictures.** `art/previews/rig/walk_before_after.png` and `run_before_after.png` are out of date (December 7).

## Questions

None that block the MVP. The slower walk cycles are owner decision 2 in the spec fix's `movement-ledge` part.

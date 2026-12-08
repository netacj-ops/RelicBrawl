# Movement, ledges and respawn: corrections to docs/MVP.md (proposal)

Part: **movement-ledge**. It owns §3.4 and the movement, ledge and respawn rules of §4: a new §4.7, plus their rows in §4.2, §4.3 and §4.4 and their lines in §4.6, which the hits part merges. It also owns the check of the built code against Ultimate (`core/fighter.gd`, `core/stage.gd`, `tests/core/test_movement.gd`, COMBAT.md §4.1, §4.2, §4.10) and the walk and run rule of §8.6. The controls part owns the stick table, the flick rule and the buffer. This file uses their numbers and does not repeat their table.

**Sources.** 06 = `docs/research/parity/06_ledge.md`, 07 = `07_movement_specials.md`, 08 = `08_match_camera.md`, 01 = `01_controls_input.md`. Inside them: W = SmashWiki, P = Ultimate's parameter tables, R = vanilla code rebuilt in mods, C = mod changelogs. UFD = ultimateframedata.com's stats, as quoted in 06, 07 and the test file (the sword fighters' band and the reference fighter's frames). **Confidence:** SURE, LIKELY, UNSURE, as in those files. **In §3.3's `src` column:**
- E = today's constant.
- U = Ultimate's value, the same for every sword fighter.
- P = our pick inside Ultimate's sword-fighter band (PLAN §3).
- `unverified` = Ultimate's value or rule was not found, so the number is a tunable starting value (listed in §4.7.11).
- I = invented.

**Words.** u = Ultimate unit = 2.092 px = 535.55 sub-px. Stick values are out of 127, and y is positive downward. "Forward ≥ 95" means `_sx * facing >= 95`, "back ≥ 25" means `_sx * facing <= -25`, and "down ≥ 84" means `_sy >= 84`. `state_frame` 0 is Ultimate's frame 1 (§4.1).

**Every number below was recomputed** with a separate integer model of today's code and of the proposed rules (division cuts toward zero). The model covers today's `_air_physics`, `_ground_control` and the test helper `_jump_arc`. It gives:
- the arcs and air times;
- the take-off speeds;
- the skid's length;
- the regrab timing;
- where the ledge jump lands.

**What changes, in one paragraph.**
- **The ground** gets Ultimate's rules:
  - the walk's speed follows the stick;
  - the standing turn;
  - the dash stands still for 1 frame, and a dash back for 3, with its windows;
  - the skid out of a run;
  - the run turnaround, which turns the fighter at once;
  - teeter, and edges that stop most ground states.
- **The air** gets Ultimate's rules:
  - the jump's sideways speed;
  - drift above the stick's target is slowed only by air friction;
  - the fast fall works only while falling;
  - holding down falls through thin platforms;
  - heavy landings.
- **Heights and fall speeds** move into the sword fighters' band. Gravity is kept.
- **Ledges** get:
  - the grab only while falling, and the 84 veto;
  - the 2-frame snap;
  - slower regrabs, and the getup decay;
  - a tumble when the hang time runs out;
  - the ledge jump's own rise and push, and a tap up as a ledge jump;
  - climb and drop that are not buffered;
  - the 44-frame trump lockout.
- **Respawn** gets the 120-frame arrival, and invincibility in place of intangibility.
- **Totals:**
  - 4 new states and 2 new fields;
  - 18 new tunables, and 1 removed;
  - 9 existing tests edited, all in one file;
  - 36 new tests: 32 in a new file, 4 in `test_attacks.gd`.

---

## A. The subsections this part owns

### A.1 §3.4: replace the whole subsection with this

````markdown
### 3.4 How today's constants become tunable, then Ultimate's

Two steps, in this order. Run the suite after each.

**Step 1: the swap. It changes nothing.**

1. `core/tuning.gd` is a new class, `Tuning`. It has one typed `int` variable per key. Each default is written as a literal number.
2. In `core/fighter.gd`, every **use** of a constant that is in the table changes from `WALK_SPEED` to `_t.walk_speed`. `_t` is the fighter's `Tuning`.
3. The **constants stay declared** in `fighter.gd`. The tests and the view read `Fighter.WALK_SPEED`, `Fighter.JUMPSQUAT_FRAMES`, `Fighter.LANDING_FRAMES`, `Fighter.BUFFER`, `Fighter.AIR_JUMPS`, `Fighter.FAST_FALL` and more. They mean "the default".
4. `Sim.new(players, seed, lives)` with no tuning makes `Tuning.new()`: the defaults in code. It never reads the file. So the 34 old core tests run on the defaults, whatever the owner has put in `tuning.json`.
5. The game (the view) loads `content/tuning.json` and passes it in.
6. The blast zones stay in `Stage`. `Sim.apply_tuning()` copies the four `blast_*` values into the stage (× 256). The Sim calls it once when it is made; the panel calls it after a change.
7. Two tests lock this (§10): every tunable default equals its `Fighter` or `Stage` constant, and every `default` in `tuning.json` equals `Tuning.new()`.

In step 1, `Tuning` holds today's value for each of today's 23 swapped constants (`walk_accel` 51 included). The keys that are new in §3.3 come in step 2. The 34 old core tests pass unedited after step 1.

**Step 2: Ultimate's movement, ledges and respawn (§4.7).** This step changes built behaviour on purpose (§1.3). It does three things, then the suite is green again.

1. **Constants** in `fighter.gd`:
   - New values: `SHORT_HOP` 928, `FULL_HOP_BOOST` 2479, `FULL_HOP_RISE` 897, `AIR_JUMP` 1325, `FALL_MAX` 846, `FAST_FALL` 1354, `RESPAWN_WAIT` 120, `RESPAWN_MAX` 360.
   - Removed: `WALK_ACCEL`, `FULL_TILT`, `PUSH`. (`HARD` and `FLICK` go with the stick table of §2.3.)
   - New, one per new key of §3.3, named as the key in capitals, holding the table's default:
     - `WALK_ACCEL_BASE`, `WALK_ACCEL_ADD`, `RUN_ACCEL_BASE`, `RUN_ACCEL_ADD`;
     - `TURN_FRAMES`, `RUN_TURN_BRAKE`, `SKID_ACT_FRAME`, `SKID_DASH_FRAME`, `TEETER_STICK`;
     - `HEAVY_LANDING_FRAMES`, `HEAVY_LANDING_AFTER`;
     - `JUMP_SPEED_X`, `JUMP_SPEED_X_MUL`, `JUMP_SPEED_X_MAX`, `AIR_JUMP_X`;
     - `FALL_THROUGH_STICK`, `LEDGE_STICK`, `LEDGE_JUMP_LOCKOUT`.
   - New, not tunable (§4.7):
     - `TURN_DASH_FRAMES` 2, `GROUND_SPEED_MAX` 1607, `AIR_SPEED_MAX` 1339;
     - `LEDGE_WAITS` `[19, 19, 20, 22, 23, 25]`, `GETUP_DECAY` `[10, 8, 5, 0]`;
     - `LEDGE_JUMP_RISE` 1410, `LEDGE_JUMP_X` 321, `RESPAWN_GONE` 60.
   - Kept: `LEDGE_WAIT` 19 (the first grab). `LEDGE_REGRAB` 44 is now also the trump's lockout. `TRUMP_FRAMES` 28 stays. `RESPAWN_INVULN` 120 is now the most invincibility.
2. **Code:** the rules of §4.7, and `Stage.surface_end()`.
3. **Nine existing tests change, all in `tests/core/test_movement.gd`.**
   - No other line of that file changes, and no other existing test changes.
   - The comments that quote Ultimate's numbers are updated with them.
   - Line 2 names the reference fighter's "jump and run timings". It becomes "sword-fighter numbers, our pick (MVP §3.3)".
   - Line 64 quotes the reference fighter's "FH 56, SH 40, SHFF 28, FHFF 39". It becomes "our pick inside the sword fighters' band (§3.3): in the air FH 53, SH 39, SHFF 27, FHFF 38 frames".
   - The getup comment on line 225 stays: those frames do not change.

| Test | Change | Why (measured in the integer model) |
|---|---|---|
| `test_full_hop_is_about_two_body_heights` | `assert_between(arc.x, 74, 78, …)` → `69, 72`; `assert_between(arc.y, 54, 59, …)` → `52, 57` | The full hop rises 33.66 u (70 px) in 53 frames |
| `test_short_hop_when_jump_is_let_go_during_jumpsquat` | `assert_between(arc.x, 35, 38, …)` → `33, 35` | It rises 16.26 u (33 px). Its 39 frames still fit 38 to 43 |
| `test_one_air_jump_as_high_as_a_full_hop_then_no_more` | `assert_between(…, 74, 78, "air jump rise in px")` → `69, 72` | The double jump rises 33.66 u (70 px) |
| `test_dash_dance` | After `_hold(_in(0, -127))`: `assert_eq(f.state, S.TURN_DASH, "a dash back stands still first")`, `assert_eq(f.facing, -1)`, `assert_eq(f.vx, 0)`. Then add `_hold(_in(0, -127), 2)`, `assert_eq(f.state, S.DASH)`, `assert_eq(f.vx, 0)`, `_hold(_in(0, -127))`, `assert_lt(f.vx, 0)` | A dash back stands still 3 frames (§4.7.3). The first half, a forward dash moving by frame 4, still passes |
| `test_run_turn_skids_then_runs_the_other_way` | `assert_eq(f.facing, 1, "still facing forward while skidding")` → `assert_eq(f.facing, -1, "the facing turns on the first frame")` | Ultimate turns at once (§4.7.4). The rest passes: RUN again after 10 frames |
| `test_walk_speed_follows_the_stick` | `Fighter.WALK_SPEED * 45 / Fighter.FULL_TILT` → `Fighter.WALK_SPEED * 45 / 127` | Full walk speed only at 127 (218 here). The slow push to 127 still ends in WALK at `WALK_SPEED` |
| `test_jump_pressed_just_before_landing_comes_out_after_landing_lag` | Both `Fighter.LANDING_FRAMES` → `Fighter.HEAVY_LANDING_FRAMES` | Its 80 px fall ends 16 frames at top speed, so the landing is heavy (§4.7.7) |
| `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit` | The body below | The ledge jump now lands on the stage (§4.7.8). So each regrab is a drop, then a double jump straight up. Measured: back on the ledge 54 frames after the drop, after the 44-frame lockout, feet 19 px below the ledge |
| `test_lives_respawn_and_out` | `assert_eq(f.invuln, Fighter.respawn_intangibility(waited))` → `assert_eq(f.invincible, Fighter.respawn_invincibility(waited))` and `assert_eq(f.invuln, 0, "invincible, not intangible")`. `respawn_intangibility(0)` → `respawn_invincibility(Fighter.RESPAWN_WAIT)` (120, "leave at once: 2 s"). `respawn_intangibility(Fighter.RESPAWN_MAX)` → `respawn_invincibility(Fighter.RESPAWN_MAX)` (60, "stay the full 4 s: 1 s") | §4.7.9. Its waits still fit: it pushes the stick at about `state_frame` 160 |

```gdscript
func test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit() -> void:
	_hang_left()
	for grab in range(2, Fighter.LEDGE_GRABS_MAX + 1):
		_hold(_in(0, -127))  # drop
		_hold(_in(J))  # double jump straight up, fall back onto the same ledge
		assert_true(_wait_for(S.LEDGE_HANG, 120), "regrab %d" % grab)
		assert_eq(f.invuln, 0, "no intangibility on regrab %d" % grab)
		_hold(N, 25)  # the slowest grab animation (§4.7.8)
	_hold(_in(0, -127))
	_hold(_in(J))
	assert_false(_wait_for(S.LEDGE_HANG, 120), "a 7th grab without landing doesn't catch")
```

After step 2, `Tuning`'s defaults are the §3.3 table, and `test_default_tuning_equals_todays_constants` compares them with the new constants.

One trap: `tests/core/test_sim.gd` compares every `Fighter` variable that does not start with `_`. So **every new variable on `Fighter` is either in `FIELDS` or starts with `_`**. The tuning and moves references are `_t` and `_moves`.

More traps:
- The Sim sets `f._t` and `f._moves` **before** it calls `f.spawn()`, because `spawn()` now reads `_t` (`air_jumps`, `shield_max`, `landing_frames`). A `Fighter` made by hand gets `_t = Tuning.new()` in `_init()`, so it never holds null.
- After each step, every swapped `Fighter` constant appears in `core/fighter.gd` only on its own `const` line (and `AIR_JUMPS` once more, in `var jumps_left := AIR_JUMPS`). That is 23 constants after step 1, and 40 after step 2 before the other parts' changes. Search for each name as a whole word to prove it: `AIR_JUMP` is not `AIR_JUMPS`, `BUFFER` is not `BUFFER_EMPTY`, `LEDGE_WAIT` is not `LEDGE_WAITS`. A use left behind is a number the panel cannot move.
- The static functions (`ledge_intangibility`, `respawn_invincibility`, `ledge_wait`, `getup_decay`) use only constants that are not tunable. They stay static.
- `state_frame >= LANDING_FRAMES` becomes `state_frame >= land_lag`. Every landing sets `land_lag` (§4.3, §4.7.7).
- Keep each formula's order and its divisions. In step 1, `clampi(_sx, -FULL_TILT, FULL_TILT) * _t.walk_speed / FULL_TILT` stays one multiplication, then one division. §4.7 writes out step 2's formulas in the order to use.
````

### A.2 New §4.7 (insert after §4.6)

````markdown
### 4.7 Movement, ledges and respawn

These are Ultimate's rules (PLAN §3) for the states wave 1 has, with the sword-fighter numbers of §3.3. The stick thresholds and windows come from the §2.3 table: 23, 25, 76, 84, 87 within 6, 89 within 3, 95, and 108 within 2. A rule that uses a window spends the flick (§2.3). "Forward ≥ 95" means `_sx * facing >= 95`, "back ≥ 25" means `_sx * facing <= -25`, and "down ≥ 84" means `_sy >= 84`. A rule marked *unverified* uses a tunable starting value (§3.3, §4.7.11).

#### 4.7.1 Helpers and the ground order

- `_drive(t, a, b)` (new). If `t != 0` and (`vx * t <= 0` or `absi(vx) < absi(t)`): `vx = _approach(vx, t, a)`. Otherwise: `vx = _approach(vx, t, b)`. So the fighter speeds up by `a` toward a target he has not reached. He slows by `b` when the stick is at rest or he is faster than the target. This is Ultimate's control energy, on the ground and in the air (07 §1.2, N7; LIKELY).
- `walk_t = _sx * walk_speed / 127`, `walk_a = walk_accel_base + walk_accel_add * absi(_sx) / 127`.
- `run_t = facing * run_speed * maxi(_sx * facing, 0) / 127`, `run_a = run_accel_base + run_accel_add * maxi(_sx * facing, 0) / 127`.
- `Stage.surface_end(g, dir)` (new, `core/stage.gd`): the x of surface `g`'s left end (`dir` < 0) or right end (`dir` > 0), in sub-pixels.
- The ground order of §4.4 runs first: jump, attacks, shield, dodges, then the platform drop. This section is its last slot, **movement**, state by state. A change "acts on that step" when the new state's movement runs in the same step (§4.1).
- `_landed_now` is a scratch flag. It is false at the start of every step, and true on the step a LANDING ends.

#### 4.7.2 Standing, walking and turning (IDLE, WALK, CROUCH, TEETER, TURN)

Movement in IDLE, WALK, CROUCH and TEETER. The first rule that fits wins:
1. A dash flick (108 within 2) forward: DASH (§4.7.3). A dash flick back: TURN_DASH. Neither in CROUCH while down ≥ 84.
2. Down ≥ 84: CROUCH, `vx = _approach(vx, 0, traction)`. The stick does not turn a crouching fighter (07 §1.5; the value SURE, its use LIKELY).
3. Back ≥ 25: TURN. It acts on that step.
4. Forward (any `_sx` past the dead zone, so 24 or more; Ultimate's walk starts at 23): WALK, `_drive(walk_t, walk_a, traction)`. In TEETER, forward under `teeter_stick` keeps TEETER with `vx = 0`.
5. Otherwise IDLE (TEETER stays TEETER), `vx = _approach(vx, 0, traction)`.

- **Walk** (07 §1.2; LIKELY). Full walk speed comes only at 127. At stick 64 the walk speeds up by 96 a frame, to 311. Shift (86) walks at 418. The facing never changes in WALK.
- **TURN** (07 §1.2, N5; R, LIKELY).
  - On entry `facing = -facing`. Ultimate flips the facing after the turn's first frame, and a jump before the flip still flips it, so the result is the same.
  - Each step, the entry step included: `_drive(walk_t, walk_a * 3 / 10, traction)` (`turn_speed_mul` 0.3).
  - Until `state_frame >= turn_frames` (8, *unverified*), walking, dashing, turning again and rolls are locked. Attacks, shield, spot dodge and jump are open (§4.4).
  - A dash flick toward the new facing during TURN gives DASH.
  - At `turn_frames`: IDLE, acting on that step.
  - Example: walking right at stick 64 (`vx` 311), the player pushes to −64. TURN, facing −1, `vx` 283, 255, … 87. On the 9th step: WALK, `vx` −9.

#### 4.7.3 Dash and dash back (DASH, TURN_DASH)

- **DASH** is entered with `state_frame` 0 and `vx = 0`: a forward dash stands still for 1 frame (07 §1.3; C, W; LIKELY). Its speed by `state_frame`:
  - 0: `vx = 0`.
  - 1 to 5: `vx = facing * dash_speed`, whatever the stick (`dash_speed_keep_frame` 6; LIKELY).
  - From 6: `_drive(run_t, run_a, traction)`.
  - Always `vx = clampi(vx, -1607, 1607)` (3 u, `ground_speed_limit`; SURE).
- **Dash back** (07 §1.3; that the windows exist is SURE, the frames LIKELY). First that fits, before the speed:
  1. `state_frame` 0 to 4: a back dash flick gives TURN_DASH.
  2. `state_frame >= 12` (`retry_turn_dash_frame` 13): a back dash flick gives TURN_DASH. Back ≥ 25 gives TURN.
  3. `state_frame >= 14` (`re_dash_frame` 15): a forward dash flick starts a new DASH at `state_frame` 0.
  4. `state_frame >= dash_frames`, first that fits:
     - Back ≥ 108 with `x_age <= dash_frames - 4`: TURN_DASH. This is the buffered dash back: the push was made at `state_frame` 5 or later.
     - Forward ≥ 95: RUN.
     - Otherwise IDLE.

     Each acts on that step. There is no skid out of a dash (R; LIKELY).

  With `dash_frames` 10, rules 2 and 3 never fire. They matter only if the dash is tuned to 13 frames or more.
- **TURN_DASH.**
  - On entry `facing = -facing` and `vx = 0`.
  - `vx = 0` on each of its `TURN_DASH_FRAMES` (2) steps. On the step its `state_frame` reaches 2 it becomes DASH at `state_frame` 0, acting on that step.
  - So a dash back stands still for 3 frames in all, 2 more than a forward dash. C and W: SURE that it is longer; LIKELY that it is 3.
  - It allows what DASH allows (§4.4).
- **Out of a landing.** A dash started on the step a LANDING ends (`_landed_now`) begins at `state_frame` 5. It has no still frame and no early dash back, and it ends 5 frames sooner (07 §1.3; R; LIKELY).
- There is no crouch and no platform drop in DASH or TURN_DASH (R; LIKELY).
- Example: from standing, the player flicks the stick back and holds it. TURN_DASH on frames 1 and 2. DASH with `vx` 0 on frame 3, `vx` −1037 on frame 4, RUN on frame 13.

#### 4.7.4 Run, skid and run turnaround (RUN, SKID, RUN_TURN)

- **RUN** movement (07 §1.4, N2; LIKELY). First that fits:
  - Back ≥ 76: RUN_TURN.
  - Forward under 95: SKID.
  - Otherwise `_drive(run_t, run_a, traction)`, capped at 1607.

  There is no crouch from a run (LIKELY).
- **SKID**, Ultimate's run brake (07 N3; LIKELY). Each step, the entry step included, first that fits:
  - Back ≥ 76: RUN_TURN.
  - A forward dash flick with `state_frame >= skid_dash_frame`: DASH. The value 6 is Ultimate's frame 7 (*unverified*; a mod changelog says 5).
  - Otherwise `vx = _approach(vx, 0, traction)`.

  On the step `vx` reaches 0, the state becomes TEETER if `x == surface_end(ground, facing)`, else IDLE, at the end of that step. It acts in that state from the next step.
  - Jump, `usmash` and `dash_attack` are open at once.
  - The other ground attacks, shield and dodges open at `state_frame >= skid_act_frame`. The value 3 is Ultimate's frame 4 (*unverified*) (§4.4).
  - There is no crouch and no platform drop in a skid.
  - From the run speed (943) a skid lasts 17 frames, and the fighter is in IDLE on the 18th.
- **RUN_TURN** (07 N4).
  - On entry `facing = -facing` (SURE: a jump straight out goes backward, the reverse aerial rush).
  - On entry `vx = -facing * dash_speed`, the old direction (W; LIKELY).
  - Each step, the entry step included: `vx = _approach(vx, 0, traction * run_turn_brake / 100)`. The value 200 is `turn_run_stop_brake_mul` 2; when it applies is *unverified*.
  - On the step `vx` reaches 0, the state becomes RUN if forward ≥ 95, else IDLE, at the end of that step. It acts in that state from the next step.
  - Jump and `usmash` are open. Shield is ignored. The other ground attacks are off (R; LIKELY) (§4.4).
  - Example: from a run, the player pushes back, then presses Jump with the stick at rest. Take-off `vx` is +609 while the fighter faces −1.

#### 4.7.5 Edges and teeter

Ground physics is `x += vx + ldx` (§4.6). If the fighter is then off his surface, his state's class decides:

| Class | States | What happens | Conf. |
|---|---|---|---|
| Stop | IDLE, CROUCH, TURN, TURN_DASH, DASH, SKID, TEETER, JUMPSQUAT, LANDING | `x = surface_end(ground, signi(vx + ldx))`, `vx = 0`. He stays in his state. A SKID then ends in TEETER | LANDING LIKELY (no edge cancel: 06, 07 §1.8). SKID LIKELY (R). The rest UNSURE: our pick |
| Teeter | WALK | Forward under `teeter_stick` (95, *unverified*): stop as above, and TEETER. Otherwise off | LIKELY (W, all games) |
| Off | RUN, RUN_TURN | AIR, keeping `vx`, as today | RUN LIKELY (W). RUN_TURN UNSURE |
| The other parts' states | ATTACK, SHIELD, SHIELD_STUN, the dodges, DIZZY, HITSTUN, KNOCKDOWN, GETUP and so on | As their rows say (§4.3) | |

**TEETER** (W, R; LIKELY) acts as IDLE in everything: attacks, shield, dodges, jump, drop, crouch, turn and dash. There are two exceptions:
- Forward under `teeter_stick` keeps the fighter standing at the edge.
- Forward ≥ `teeter_stick` starts WALK, which walks off.

A landing next to an edge never starts a teeter.

#### 4.7.6 Jumps, air drift, fast fall, thin platforms

- **Take-off.** JUMPSQUAT works as today: `jumpsquat_frames` 3, the short hop on release, and the full hop's boost. At take-off: `vx = clampi(vx * jump_speed_x_mul / 100 + _sx * jump_speed_x / 127, -jump_speed_x_max, jump_speed_x_max)`.
  - `vx` here is what JUMPSQUAT left; it slows by traction, as today.
  - This replaces `_jump_vx`.
  - The values are P: the cast median 0.95 u, 0.8 for 47 of 83 fighters, and the cap 1.3 u. The formula is *unverified* (07 §1.6).
  - Examples: from a run, 622 with the stick at rest and 696 with it held forward. From standing with the stick held, 509.
- **Double jump.** `air_jump` works as today, except: `vx = _sx * air_speed * air_jump_x / 12700`.
  - 0.9 is `jump_aerial_speed_x_mul` for 48 of 83 fighters. The formula is *unverified*.
  - It never turns the fighter (LIKELY).
  - The drift then runs on the same step, as today.
- **Drift** (07 N7; LIKELY): `_drive(_sx * air_speed / 127, air_accel_base + air_accel_add * absi(_sx) / 127, air_friction)`, then `vx = clampi(vx, -1339, 1339)` (2.5 u, `air_speed_x_limit`). A speed above the stick's target now slows only by `air_friction`: for example a run off an edge, or a jump out of a run.
- **Fast fall** (07 N6; LIKELY), in AIR and AIR_ATTACK. All of these must hold:
  - `fast_fall == 0`;
  - the fighter moved down last step, `vy > 0` (`vy == 0` at the peak is not enough);
  - `vy < _t.fast_fall`;
  - §2.3's fast-fall stick: down ≥ 84 with `y_age <= 4`.

  While `ledge_cooldown > 0`, he needs §2.3's "just after a ledge drop" stick instead: down ≥ 108 with `y_age <= 2` (06; LIKELY). Using the lockout to mean "just after a drop" is *unverified*.

  There is never a fast fall in TUMBLE or HITSTUN (07 §1.7; LIKELY). Starting an aerial ends a fast fall: `fast_fall = 0`, `vy = mini(vy, fall_max)`. A new fast fall can follow (W; SURE).
- **Thin platforms.** In AIR, a fighter holding down ≥ `fall_through_stick` passes through thin platforms; the landing test sees only the main platform (W; LIKELY). The value 87 is *unverified*. This does not apply in AIR_ATTACK (W) or in TUMBLE.
- **`top_fall`** (new field, §7). In air physics, after `vy` is set: if `vy >= fall_max`, `top_fall = mini(top_fall + 1, AGE_CAP)`; otherwise 0. A fast fall counts. It is set to 0 on a landing, a ledge grab and in `spawn()`.

#### 4.7.7 Landing

- **A plain landing** (from AIR, TRUMPED or LEDGE_JUMP). If `top_fall >= heavy_landing_after` (4), `land_lag = heavy_landing_frames` (4). Otherwise `land_lag = landing_frames` (2) (07 §1.8; W; LIKELY).
  - The light 2 is every sword fighter's (`landing_frame_light` 1, 82 of 83 fighters).
  - The heavy 4 is our pick inside the sword fighters' 4 to 5 (UFD).
  - The 4 frames at top speed are `landing_heavy_frame` 4 (43 of 83 fighters), whose meaning is *unverified*.
  - A short hop lands light. A full hop, a fall from a platform's height and every fast fall land heavy.
- **An auto-cancelled aerial** lands heavy: `heavy_landing_frames` (W; LIKELY).
- **`airtime`** counts only while `ground == -1` (§4.6). Today it also counts on the ground. So a fighter who stood still, walked off and grabbed the ledge got the full air bonus.

#### 4.7.8 Ledges

**The grab** (06 §1.1, N3). It is tested in air physics (§4.6). All of these must hold:
- One of:
  - the state is AIR, or TUMBLE with `stun == 0`, and the fighter moved down this step: `y - py > 0` (LIKELY; today `vy >= 0`);
  - the state is AIR_DODGE with a direction, from `state_frame` 23, moving any way (SURE).

  Never in TRUMPED, AIR_ATTACK, LEDGE_JUMP, a neutral AIR_DODGE or SHIELD_BREAK.
- The stick is down under 84 (`cliff_catch_cancel_stick_y`; SURE; today 64).
- `ledge_cooldown == 0`, `ledge_grabs < 6`, and the ledge is inside today's grab box.
- `ldy <= 0` (hits part), except in that air dodge.

**The snap** (`cliff_catch_move_frame` 2; LIKELY). On the grab step, `x = hx + (x - hx) / 2` and `y = hy + (y - hy) / 2`: halfway to the hang point. The hang point is `hx = ledge_x - side * HANG_X`, `hy = floor_y + HANG_Y`. On the next step `x = hx` and `y = hy`. Both frames can be hit, as today.

**The grab animation.** The options open at `state_frame >= ledge_wait(ledge_grabs)`, where `LEDGE_WAITS = [19, 19, 20, 22, 23, 25]` for grabs 1 to 6. Ultimate plays the animation at rates 1, 1, 0.9375, 0.875, 0.8125 and 0.75: the values are SURE, their meaning LIKELY.

**Ledge intangibility** (the first grab only, as today):

`ledge_intangibility(percent, a) = LEDGE_WAIT + maxi(4, (120000 * mini(a, 300) + 26400000 - 220 * mini(percent, 120000)) / 600000)`

- `percent` is in the sim's unit, thousandths of a %, and `a = airtime`.
- If % stays in tenths, use `(1200 * mini(a, 300) + 264000 - 220 * mini(percent, 1200)) / 6000`.
- One division: Ultimate sums in floats and truncates once.
- The result is 23 to 123 frames. 150 frames in the air at 60 % gives 71 (06 §1.6; the formula is SURE).

**Each step on the ledge** (06 N2; the order is LIKELY):
1. At `state_frame == 1`: the snap's second frame.
2. At `state_frame >= LEDGE_MAX` (390): TUMBLE with `stun = 0` and no launch. `ledge = -1`, `ledge_cooldown = 44`, `invuln = 0`. That he tumbles is SURE.
3. Before `ledge_wait`: nothing.
4. Then, first that fits:
   1. A Jump press (buffered), or a tap up: up ≥ 89 with `y_age <= 3`, with stick jump on or off. The tap spends the flick. LEDGE_JUMP (06; LIKELY).
   2. (The ledge attack: wave 2.)
   3. A Shield press (buffered): LEDGE_ROLL.
   4. LEDGE_CLIMB. The stick is toward the stage ≥ `ledge_stick`, or up ≥ `ledge_stick` without being a tap. The value 64 is *unverified*. It must have been pushed at or after the first option frame: `x_age` (or `y_age`) `<= state_frame - ledge_wait + 1`. A climb is not buffered (SURE). It spends the flick (*unverified*).
   5. A drop. The stick is away from the stage or down ≥ `ledge_stick`, pushed in the same way. It spends the flick, so a drop by down does not also fast fall (*unverified*). `_let_go()` works as today: AIR, `ledge_cooldown = 44`, `invuln = 0` (SURE). Where the drop sits in this order is UNSURE; one rebuild checks it last, as here.

**Getup intangibility on regrabs** (SURE).
- `getup_decay(frames, ledge_grabs) = frames * GETUP_DECAY[mini(ledge_grabs, 4) - 1] / 10`, with `GETUP_DECAY = [10, 8, 5, 0]`.
- Climb: 33, 26, 16, 0. Roll: 25, 20, 12, 0. Ledge jump: 12, 9, 6, 0.

**The ledge jump** (06 §1.3).
- `vy = -LEDGE_JUMP_RISE`. 1410 rises 38.165 u (79.9 px) with gravity 47. That is inside the cast's 29.9 to 42 u; our pick.
- `boost = 0`, `invuln = getup_decay(12, ledge_grabs)`.
- `ledge_cooldown = ledge_jump_lockout`. The value 0 is *unverified*: one rebuild has 0, another 44.
- On each of its 14 frames, `vx = facing * LEDGE_JUMP_X`, with no drift, no fast fall and no grab. 321 = 0.6 u, the same for every fighter: the value is SURE, its meaning LIKELY.
- For its first 6 frames his feet are below the floor, so today's `_push_out_of_main_platform` holds him against the stage's side and sets `vx` to 0 after the move. Then he crosses over the stage.
- Then AIR, as today. With the stick at rest he lands on the stage, about 37 px in.

**Lockouts** (`ledge_cooldown`; 06 §1.4):
- A drop or the timeout: 44 (SURE).
- A trump: 44, counted from the trump (LIKELY). Today it is 28; now `trumped()` sets `LEDGE_REGRAB`.
- Every hit with hitstun: 30, on or off the ledge (§5; LIKELY).
- A ledge jump: `ledge_jump_lockout`.

The trump itself is unchanged: 28 frames of TRUMPED, a push of 0.9 u, and no grab.

#### 4.7.9 Respawn (08 N1)

- On the KO the fighter is put on his respawn point in RESPAWN, intangible, as today.
- Timing (LIKELY: 60, 60 and 240 frames in the parameter tables):
  - `state_frame` 0 to 59: he is gone; the view hides him.
  - 60 to 119: the platform comes down. The view draws it; the sim does not move him.
  - From `RESPAWN_WAIT` (120): any stick or new press drops him into AIR.
  - At `RESPAWN_MAX` (360) he drops anyway.
- **Leaving:** `invincible = respawn_invincibility(state_frame)` and `invuln = 0`.
  - `respawn_invincibility(f) = 120 - 60 * mini(maxi(f - 120, 0), 240) / 240`. The 120s are `RESPAWN_INVULN` and `RESPAWN_WAIT`; 240 is `RESPAWN_MAX - RESPAWN_WAIT`.
  - He gets 120 frames when he leaves at once, and 60 when he is forced off. The range is SURE. The straight line between them is *unverified*, and so is counting from the platform's arrival.
- **Invincible is not intangible** (SURE). A hit on him connects and the attacker gets hitlag, but he takes no damage, launch or hitstun (§5). `intangible()` is false once he has left. The view makes him blink (§8.6).

#### 4.7.10 The built code against Ultimate

| Where | Built today | Ultimate (source, conf.) | Wave 1 | Existing tests |
|---|---|---|---|---|
| `FALL_MAX` 803, `FAST_FALL` 1285 (COMBAT §4.1: 1.5 and 2.4) | The reference fighter's | Sword fighters 1.57–1.87 and 2.512–3.04 (UFD) | 846 and 1354: 1.58 u and 2.528 u (P) | None: the fast-fall air times stay inside the old windows (27 and 38) |
| `SHORT_HOP` 963, `FULL_HOP_*`, `AIR_JUMP` 1376 (17.54 u and 36.33 u) | The reference fighter's | Sword fighters: SH 13–17, FH 27.8–33.66, DJ 28–33.66 (UFD) | 928, 2479 + 897, 1325: 16.26 u, 33.66 u, 33.66 u (P). Gravity kept | Full hop, short hop, air jump |
| `_stand` walk | `clampi(_sx, ±90) × 618 / 90`; accel 51 at any tilt | Target × stick / 127; accel 0.105 + 0.15 × stick (07 §1.2; LIKELY) | §4.7.2 | `test_walk_speed…` |
| `_stand` turning | `facing = signi(_sx)` at once | A Turn: 0.3× accel, the walk, the dash and rolls locked (07 §1.2, N5; LIKELY) | TURN | None |
| `_start_dash`, `_dash` | Moves on frame 1. Held while forward. At 10, jumps to run speed. A back flick at any frame is a new dash that moves at once | 1 still frame. Speed held on frames 2 to 6, then eased to run speed. A dash back stands still 3 frames, in windows 1–5 (buffered to the end), 13, 15 (07 §1.3, UFD; SURE / LIKELY) | §4.7.3, TURN_DASH | `test_dash_dance` |
| `_run` | Full speed for any forward push. Neutral gives IDLE. Crouch from a run at 64 | Target × stick. Under 95 a skid, with gates. No crouch from a run (07 §1.4; LIKELY) | SKID | None (`test_run_turn…` still reaches RUN) |
| `_run_turn` | Brakes 2× traction from the run's speed; turns at the end | Turns on frame 1 (SURE). Speed set to the dash speed in the old direction, then brakes (LIKELY) | §4.7.4 | `test_run_turn…` (facing) |
| Crouch | `_sy >= 64` (PUSH) | 84 (SURE) | §4.7.2 | None |
| `_ground_physics` | Every ground state slides off every edge | A slow walk teeters, a skid ends teetering, no edge cancel on landings (W, R; LIKELY) | §4.7.5 | None |
| `_jump_vx` | Ground `vx` capped at the air speed, replaced by the stick | `jump_speed_x`, `_mul`, `_max` (07 §1.6; UNSURE formula) | §4.7.6 | None |
| `_air` double jump | `vx` = stick × air speed | × 0.9 (07 §1.6; UNSURE formula) | §4.7.6 | None |
| `_air` drift | Above the target, pulled back at the full accel | Above the target, only the air brake; cap 2.5 u (07 N7; LIKELY) | §4.7.6 | None |
| `_air` fast fall | A down flick while `vy >= 0` (the peak counts) | Only while falling, and not if already faster. Just off a ledge, 108 within 2 (07 N6, 06; LIKELY) | §4.7.6 | None |
| Thin platforms | Holding down while falling lands | Holding down passes through (07 §1.9; LIKELY) | §4.7.6 | None |
| Landing | Always `LANDING_FRAMES` 2 | Light 2, heavy 4 to 5 after top fall speed (07 §1.8, UFD; LIKELY) | §4.7.7 | `test_jump_pressed…` |
| `step()` `airtime` | Counts on the ground too | Counts in the air (the counter's rules were not found: 06) | §4.7.7 (a bug fix) | None |
| `_air_physics` grab | `vy >= 0`; veto at 64 | Moving down only (LIKELY); veto at 84 (SURE) | §4.7.8 | None |
| `_try_grab` | Teleports to the hang point | Moves there over 2 frames (LIKELY) | Snap | None |
| `_hang` | Options from 19 on every grab | 19, 19, 20, 22, 23, 25 by grab number (SURE values) | §4.7.8 | Regrab test (rewritten) |
| `_hang` timeout | `_let_go()`: a plain AIR fall | TUMBLE (SURE) | §4.7.8 | None |
| `_hang` jump | `vy = -AIR_JUMP`, `vx` from the stick | Own rise 38.165 u; 0.6 u toward the stage (06; SURE values) | §4.7.8 | Regrab test (the ledge jump no longer falls back on the ledge) |
| `_hang` stick up | Climbs | A tap up is a ledge jump (06; LIKELY) | §4.7.8 | None |
| `_hang` climb and drop | Buffered from the grab (`x_age <= state_frame + 1`) | Not buffered (06; SURE) | §4.7.8 | None |
| Getups on regrabs | Full intangibility | × 1, 0.8, 0.5, 0 (06; SURE) | `getup_decay` | None |
| `trumped()` | `ledge_cooldown = 28` | 44 from the trump (06; LIKELY) | `LEDGE_REGRAB` | None (`> 0` still holds) |
| `ledge_intangibility` | Three truncations | One float sum (06 §1.6) | One division | None |
| MVP §5 step 5.5 | The 30-frame hit lockout only if the fighter was on a ledge | Every hit (06; LIKELY) | Hits part | n/a |
| `RESPAWN_WAIT` 30, `RESPAWN_MAX` 300 | Leave from 30, forced at 300 | 60 gone + 60 descent: leave from 120, forced at 360 (08; LIKELY) | §4.7.9 | `test_lives_respawn_and_out` |
| `respawn_intangibility` | Intangible, 120 shrinking to 60 by frames since the KO | Invincible (SURE), 120 to 60 (SURE range; UNSURE curve) | `invincible`, `respawn_invincibility` | `test_lives_respawn_and_out` |
| COMBAT §4.1 "Fast fall: at or after the peak" | — | After the peak only (LIKELY) | §4.7.6 | — |
| COMBAT §4.1 "Initial dash 10 to 15 frames" | — | Sword fighters 7 to 12 (UFD); ours 10 (P) | — | — |
| COMBAT §4.1 "Light landing 2" | — | And heavy 4 to 5 for the sword fighters (UFD) | §4.7.7 | — |
| COMBAT §4.1 "Teeter, edge cancel, footstool, wall jump: M2" | — | Teeter and no-edge-cancel are tied to WALK and LANDING | Teeter and edges in wave 1; footstool and wall jump wave 2 | — |
| COMBAT §4.2 "Hang time 6.5 s, then you drop"; "Options: climb, roll, jump, attack" | — | Tumble on timeout (SURE); tap up = ledge jump (LIKELY) | §4.7.8 | — |
| COMBAT §4.10 "leaving needs 30 frames first"; "intangible" | — | 120 frames; invincible | §4.7.9 | — |
| `core/stage.gd` | No `surface_end`; `landing()` always catches thin platforms | — | `surface_end(g, dir)`; `landing(x, from_y, to_y, thin := true)` | None |

The other 13 movement tests, and the 12 in `test_sim.gd` and `test_rng.gd`, pass with step 2 unchanged. The movement ones were each checked against the integer model:
- the run across the stage takes 82 frames (78 to 86);
- the fast-fall times are 27 and 38;
- the drop test lands heavy before its crouch check;
- the ledge tests grab while falling, with fresh pushes after the wait;
- the trump test asserts `ledge_cooldown > 0`.

#### 4.7.11 Still unverified

Each is a tunable starting value, or our pick, until Ultimate's rule is found:
- `turn_frames` 8: the turn's length.
- `run_turn_brake` 200: when Ultimate doubles the turnaround brake.
- `skid_act_frame` 3 and `skid_dash_frame` 6: the skid's gates (a mod changelog says 5 for the dash).
- `teeter_stick` 95: the stick needed to walk off an edge.
- Which ground states stop at an edge. Ours: IDLE, CROUCH, TURN, TURN_DASH, DASH and JUMPSQUAT stop; RUN_TURN goes off.
- `heavy_landing_after` 4: what `landing_heavy_frame` means.
- `jump_speed_x`, `jump_speed_x_mul`, `jump_speed_x_max` and `air_jump_x`: the formulas they go in.
- `fall_through_stick` 87.
- `ledge_stick` 64: the climb and drop sectors (`cliff_climb_stick` 50° and an unnamed 75° are not decoded).
- `ledge_jump_lockout` 0: the two rebuilds disagree, 0 and 44.
- "Just after a ledge drop" for the fast fall. Ours: while `ledge_cooldown > 0`.
- Where the ledge drop sits in the options order. Ours: last.
- Whether a ledge climb or drop spends the stick's flick. Ours: yes.
- Whether `airtime` counts while hanging. Ours: yes, as today.
- The respawn invincibility's curve, and whether it counts from the platform's arrival.
- The sword fighters' walk and run acceleration. Ours: the cast medians.
- The sword fighters' ledge-jump rise. Ours: 38.165 u.
- No aerial for 2 frames after a ledge jump (`cliff_jump_disable_attack_frame`). Not modelled: LEDGE_JUMP allows nothing for its 14 frames, as today.
- The walk cycles' switch points, 1/3 and 3/4 of walk speed (view only, §8.6).
````

### A.3 §4.1 and §4.5: no change from this part

§4.1 is the hits part's and §4.5 the controls part's. This part needs nothing in them beyond the §4.6 lines of B.6.

---

## B. Additions to shared parts

### B.1 §1.1, §1.2, §1.3

**§1.1, add after the Shield line:**
- Movement, ledges and respawn by Ultimate's rules, with sword-fighter numbers (§4.7). This covers:
  - the walk by the stick, the standing turn, the dash back, the skid and the run turnaround;
  - teeter and edges;
  - the jump's sideways speed, and heavy landings;
  - the ledge's own timings;
  - the respawn platform.

**§1.2:** remove "teeter" from the row "Ledge attack, getup attack, getup roll, up smash out of shield, footstool, teeter". Add these rows:

| Left out | PLAN milestone |
|---|---|
| Ledge attack (Attack or Special on the ledge: 55 frames, intangible to the end of its hitbox, 9 %, 45°, BKB 90, KBG 20, does not clank) | wave 2, docs/PARITY.md |
| Footstool jump | wave 2, docs/PARITY.md |
| The 2 frames after a platform drop that still allow a down smash and a jump | wave 2, docs/PARITY.md |
| Double traction (braking ×2 above some speed, in some states) | wave 2, docs/PARITY.md |
| Crawl (22 of 83 fighters; no sword class so far) | wave 2, docs/PARITY.md |
| Wall jump and wall cling (per fighter) | wave 2, docs/PARITY.md |
| Dash grab, pivot grab, the run-turnaround grab | wave 2, docs/PARITY.md (with grabs) |
| Specials' movement: special fall with its landing lag and drift cap, turnaround and reverse specials, edge cancel on the few specials that have it | wave 2, docs/PARITY.md |
| The back-jump animation (stick back past 16 at take-off) | wave 2, docs/PARITY.md |
| A run's minimum time before a run turnaround | wave 2, docs/PARITY.md |

**§1.3, add these rows:**

| Decision | Why |
|---|---|
| The built movement changes to Ultimate's (§4.7). This covers the walk by the stick, the standing turn, the still dash start and the 3-frame dash back, the skid, the run turnaround turning at once, teeter and edges, the jump's sideways speed, drift, the fast fall only while falling, falling through thin platforms and heavy landings | Ultimate is the rulebook (PLAN §3). Tests changed: `test_dash_dance`, `test_run_turn_skids_then_runs_the_other_way`, `test_walk_speed_follows_the_stick`, `test_jump_pressed_just_before_landing_comes_out_after_landing_lag`, as §3.4 step 2 says |
| Heights and fall speeds move into the sword fighters' band. Fall 1.58 u, fast fall 2.528 u, short hop 16.26 u, full hop and double jump 33.66 u. Gravity stays 0.087 u | PLAN §3: per-fighter numbers inside the sword fighters' band. Today's fall, fast fall and heights are outside it. Gravity is kept so the KO numbers of §3.2 stay. Tests changed: `test_full_hop_is_about_two_body_heights`, `test_short_hop_when_jump_is_let_go_during_jumpsquat`, `test_one_air_jump_as_high_as_a_full_hop_then_no_more` |
| Ledges follow 06. Ledge changes:<ul><li>grab only while falling, with the veto at 84;</li><li>the 2-frame snap;</li><li>slower regrabs and the getup decay;</li><li>a tumble on timeout;</li><li>the ledge jump's own rise and push, and a tap up as a ledge jump;</li><li>climb and drop not buffered;</li><li>the trump lockout of 44.</li></ul>`airtime` now counts only in the air | Ultimate's ledge (06). Test changed: `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit`. The ledge jump now carries the fighter onto the stage, so a regrab is a drop and a double jump |
| Respawn: 60 frames gone, 60 coming down, leave from 120, forced at 360. Invincible (not intangible) for 120 to 60 frames after | 08. Test changed: `test_lives_respawn_and_out` |

### B.2 §3.3

**Legend**, replacing "Source: E = … I = invented starting value.":

Source:
- E = today's constant in `core/fighter.gd` or `core/stage.gd`.
- U = Ultimate's value, the same for every sword fighter.
- P = our pick inside Ultimate's sword-fighter band (PLAN §3).
- unverified = Ultimate's value or rule was not found, so the number is a tunable starting value (§4.7.11 and the other parts' lists).
- I = invented starting value.

**Replace the Ground, Jump and Air rows with these, and add the new Ledge group after Air.** That is 18 rows added and `walk_accel` removed, before the other parts' changes. The `src` letters of unchanged numbers change too.

| group | key | default | min | max | step | unit | label | src |
|---|---|---|---|---|---|---|---|---|
| Ground | walk_speed | 618 | 200 | 1500 | 8 | subpx | Walk speed (at full stick) | P |
| Ground | walk_accel_base | 56 | 0 | 300 | 1 | subpx | Walk acceleration: base | P |
| Ground | walk_accel_add | 80 | 0 | 300 | 1 | subpx | Walk acceleration: extra at full stick | P |
| Ground | dash_speed | 1037 | 300 | 2500 | 8 | subpx | Dash speed (the first burst; never above 1607) | P |
| Ground | run_speed | 943 | 300 | 2500 | 8 | subpx | Run speed (at full stick) | P |
| Ground | run_accel_base | 24 | 0 | 200 | 1 | subpx | Run acceleration: base | P |
| Ground | run_accel_add | 59 | 0 | 200 | 1 | subpx | Run acceleration: extra at full stick | P |
| Ground | traction | 55 | 5 | 300 | 1 | subpx | Grip: how fast you stop | P |
| Ground | dash_frames | 10 | 4 | 20 | 1 | frames | Dash length before it becomes a run | P |
| Ground | turn_frames | 8 | 1 | 20 | 1 | frames | Standing turn length | unverified |
| Ground | run_turn_brake | 200 | 100 | 400 | 10 | x100 | Run turnaround braking (× grip) | unverified |
| Ground | skid_act_frame | 3 | 0 | 20 | 1 | frames | Skid: frame attacks, shield and dodges open | unverified |
| Ground | skid_dash_frame | 6 | 0 | 20 | 1 | frames | Skid: frame a new dash opens | unverified |
| Ground | teeter_stick | 95 | 24 | 127 | 1 | stick | Walking into an edge: stick needed to walk off | unverified |
| Jump | jumpsquat_frames | 3 | 1 | 10 | 1 | frames | Crouch before a jump | U |
| Jump | short_hop | 928 | 300 | 2500 | 8 | subpx | Short hop strength | P |
| Jump | full_hop_boost | 2479 | 500 | 5000 | 8 | subpx | Full hop: speed of its fast start | P |
| Jump | boost_frames | 4 | 0 | 10 | 1 | frames | Full hop: length of its fast start | U |
| Jump | full_hop_rise | 897 | 300 | 2500 | 8 | subpx | Full hop: speed after the fast start | P |
| Jump | air_jump | 1325 | 300 | 3000 | 8 | subpx | Double jump strength | P |
| Jump | air_jumps | 1 | 0 | 5 | 1 | count | Jumps in the air | P |
| Jump | landing_frames | 2 | 1 | 12 | 1 | frames | Light landing lag | U |
| Jump | heavy_landing_frames | 4 | 1 | 12 | 1 | frames | Heavy landing lag (after falling at top speed) | P |
| Jump | heavy_landing_after | 4 | 0 | 30 | 1 | frames | Frames at top fall speed that make a landing heavy | unverified |
| Jump | jump_speed_x | 509 | 0 | 1500 | 8 | subpx | Jump: sideways speed from the stick | unverified |
| Jump | jump_speed_x_mul | 80 | 0 | 100 | 5 | percent | Jump: share of the ground speed kept | unverified |
| Jump | jump_speed_x_max | 696 | 100 | 2000 | 8 | subpx | Jump: top sideways speed at take-off | unverified |
| Jump | air_jump_x | 90 | 0 | 100 | 5 | percent | Double jump: sideways speed (share of air speed) | unverified |
| Air | gravity | 47 | 10 | 200 | 1 | subpx | Gravity | P |
| Air | fall_max | 846 | 200 | 2500 | 8 | subpx | Top falling speed | P |
| Air | fast_fall | 1354 | 300 | 4000 | 8 | subpx | Fast-fall speed | P |
| Air | air_speed | 647 | 100 | 2000 | 8 | subpx | Top sideways speed in the air | P |
| Air | air_accel_base | 5 | 0 | 60 | 1 | subpx | Air control: base | P |
| Air | air_accel_add | 37 | 0 | 200 | 1 | subpx | Air control: extra at full stick | P |
| Air | air_friction | 5 | 0 | 60 | 1 | subpx | Air slowdown with the stick at rest, or above the stick's speed | P |
| Air | fall_through_stick | 87 | 24 | 127 | 1 | stick | Holding down this far falls through thin platforms | unverified |
| Ledge | ledge_stick | 64 | 24 | 127 | 1 | stick | Ledge: stick needed to climb or drop | unverified |
| Ledge | ledge_jump_lockout | 0 | 0 | 60 | 1 | frames | Ledge: no regrab for this long after a ledge jump | unverified |

`stick` is the controls part's new unit, a stick value out of 127.

**Notes on invented values, add:**
- The `unverified` movement rows are on the panel for that reason only. When movement feels wrong, try these first: `turn_frames`, `skid_act_frame`, `heavy_landing_after`, `jump_speed_x_mul`.
- `fall_max`, `fast_fall`, `short_hop`, `full_hop_*` and `air_jump` are the top of the sword fighters' band for heights, and its bottom for fall speeds. Gravity stays where it was, so the KO numbers of §3.2 do not move.

**Hard limits, add:** `heavy_landing_frames` and `turn_frames` are 1 or more.

**"Not tunable", replace with:** Ultimate's fixed rules, constants in `core/`:
- the Sakurai angle's 60, 88 and 38;
- the hitlag formula's numbers;
- the shieldstun factors 0.725 and 0.33;
- roll and spot dodge frames;
- shield minimum 3 and drop 11;
- every ledge and respawn number except `ledge_stick` and `ledge_jump_lockout`;
- the stick thresholds of §2.3 (`teeter_stick`, `fall_through_stick` and `ledge_stick` are tunable only because Ultimate's are not known);
- the dash's hold, dash-back and re-dash frames;
- the turn dash's 2 frames;
- the speed caps 1607 and 1339;
- the body size.

### B.3 §4.2 New states

Add `TURN, TURN_DASH, SKID, TEETER` to the end of `Fighter.State`, after the hits and defence parts' states. Do not reorder the others.

"Free ground states", add: TURN and TEETER (as standing), and SKID and TURN_DASH where noted.

| State | Entered | Lasts | Leaves to | Safe frames |
|---|---|---|---|---|
| TURN | Back ≥ 25 in IDLE, WALK, TEETER (§4.7.2) | `turn_frames` | IDLE, acting that step. DASH on a dash flick toward the new facing. Anything §4.4 allows | none |
| TURN_DASH | A back dash flick in IDLE, WALK, TEETER, or in DASH's windows (§4.7.3) | 2 | DASH at `state_frame` 0 | none |
| SKID | RUN with forward under 95 (§4.7.4) | Until `vx` is 0 | IDLE, or TEETER at a facing edge. RUN_TURN on back ≥ 76. DASH from `skid_dash_frame`. Anything §4.4 allows | none |
| TEETER | WALK under `teeter_stick`, or a SKID, stopped at an edge it faces (§4.7.5) | Until the fighter acts | As IDLE. WALK (walks off) at forward ≥ `teeter_stick` | none |

### B.4 §4.3 What each state does each frame

Add these rows to the movement table:

| State | Movement |
|---|---|
| TURN, TURN_DASH, SKID, TEETER | §4.7.2 to §4.7.5. Ground physics, then the edge rule of §4.7.5 |

Change these rows:
- **AIR_ATTACK:** add "Starting it ends a fast fall: `fast_fall = 0`, `vy = mini(vy, fall_max)`. A new fast fall can follow. It does not fall through thin platforms."
- **TUMBLE with `stun` 0:** add "No fast fall, and no falling through thin platforms (§4.7.6)."

**Landing table, replace the first row:**

| Landing in | Result |
|---|---|
| AIR, TRUMPED, LEDGE_JUMP | LANDING. `land_lag = heavy_landing_frames` if `top_fall >= heavy_landing_after`, else `landing_frames` (§4.7.7) |

In the AIR_ATTACK row, "or `landing_frames` inside an auto-cancel window" becomes "or `heavy_landing_frames` inside an auto-cancel window".

"Every landing also does…": add `top_fall = 0`.

**Other rules:**
- Replace "Sliding off an edge in HITSTUN keeps HITSTUN… Only a roll stops at the edge." with: "Edges: the classes of §4.7.5. Sliding off in HITSTUN keeps HITSTUN, now in the air. The other parts' states do as their rows say."
- The ledge grab line becomes: "The ledge grab test is §4.7.8: AIR, or TUMBLE with `stun == 0`, moving down (`y - py > 0`); or a directional AIR_DODGE from `state_frame` 23, moving any way. Down under 84. The launch not carrying him upward (`ldy <= 0`) except in that air dodge."
- "`ledge_intangibility()` now gets the real %: `percent / 10`" becomes "now gets the real %, in the sim's unit, with one division (§4.7.8)."
- Add: "A ledge grab sets `top_fall = 0`."

### B.5 §4.4 Who can do what

The controls part writes the input cells. These are the rows this part needs, for the controls and defence parts to merge:

| State | Attack | Shield | Dodge | Jump |
|---|---|---|---|---|
| TURN | yes (ground table) | yes | spot dodge only (rolls locked until `turn_frames`) | yes |
| TURN_DASH | as DASH | no | as DASH | yes |
| SKID | `usmash` and `dash_attack` at once; the rest of the ground table from `skid_act_frame` | from `skid_act_frame` | from `skid_act_frame` | yes |
| TEETER | as IDLE | as IDLE | as IDLE | as IDLE |
| RUN_TURN | `usmash` only. The other ground attacks are off (07 N4) | no (ignored) | no | yes |
| LEDGE_HANG | no (ledge attack: wave 2) | roll | | a Jump press, or a tap up (§4.7.8) |

Order notes:
- **TURN and TEETER:** the standing order. TURN locks walk, dash, turn and rolls, except the dash flick toward the new facing.
- **TURN_DASH:** the DASH order.
- **SKID** (07 N3; LIKELY), in this order:
  1. Jump and attack together.
  2. Shield and dodges (gated).
  3. Ground attacks (`usmash` and `dash_attack` open; the rest gated).
  4. Jump.
  5. Run turnaround.
  6. A new dash (gated).
  7. At `vx == 0`: TEETER or IDLE.
- **RUN:** "with the stick let go, the slide into IDLE" becomes "under 95, SKID".

### B.6 §4.6 One fighter's step (lines for the hits part to merge)

- **C1:** `state_frame += 1`; `invuln`, `invincible` and `ledge_cooldown` count down; `airtime` counts up only while `ground == -1`. (Today's "as today" counts it on the ground too.)
- **B (frozen):** `invincible` stands still with every other timer.
- **Air physics 1:** after `vy` is set, `top_fall` per §4.7.6. The fast-fall test is §4.7.6's.
- **Air physics 5:** a fighter in AIR holding down ≥ `fall_through_stick` lands only on the main platform (`Stage.landing(…, thin = false)`). A plain landing's `land_lag` follows §4.7.7.
- **Air physics 7:** the grab test of §4.7.8.
- **Ground physics:** `x += vx + ldx`, then the edge classes of §4.7.5, in place of "the edge test, as today".
- **No physics:** LEDGE_HANG sets `x` and `y` in its own logic on the grab step and the next (the snap, §4.7.8).

### B.7 §5 (for the hits part)

Step 5.5:
- Every hit with hitstun sets `ledge_cooldown = 30`, on or off a ledge (06 §1.4; LIKELY). It also sets `ledge_grabs = 0` (SURE) and `top_fall = 0`.
- A hit on a target with `invincible > 0` connects: the attacker gets hitlag, and the target takes no damage, launch or hitstun (08 #19, N2; SURE). Whether the hitbox is then used up on him is UNSURE.

### B.8 §7 New state fields

Append:

| Field | Start | Holds |
|---|---|---|
| `top_fall` | 0 | Frames in a row the fighter has fallen at `fall_max` or faster (a fast fall counts). 0 on the ground, on a ledge and after a hit. Decides a heavy landing (§4.7.7) |
| `invincible` | 0 | Frames left of respawn invincibility: hits connect but do nothing (§4.7.9, §5). Counts down like `invuln` |

`spawn()` resets both to 0. So "resets all 11" becomes "resets all 13", plus the other parts' fields.

### B.9 §8 What the view reads

**§8.1**, add:

| Name | Type | Meaning |
|---|---|---|
| `invincible` | int | Frames of respawn invincibility left. The view makes the fighter blink while it is above 0 |
| `Fighter.RESPAWN_GONE`, `Fighter.RESPAWN_WAIT` | const | 60 and 120: when the view shows the respawning fighter, and when the platform has arrived |

The `State` row: "the 15 new ones after `OUT`" also covers TURN, TURN_DASH, SKID, TEETER.

**§8.6**, replace these rows and add the new ones:

| State | Animation | Note |
|---|---|---|
| WALK | `walk_slow` and `walk_middle` (wanted), and `walk`, the fast walk (drawn). Until the slower two exist: `walk` at every speed | Frame by distance (rule below), not `state_frame` |
| DASH | `dash` (wanted). Until then: `run` | `state_frame` |
| RUN | `run` | Frame by distance |
| TURN | `turn` (wanted). Until then: `idle` | Frame = `state_frame × frames / turn_frames` |
| TURN_DASH | `turn_dash` (wanted). Until then: `run`, frame 0 | |
| SKID | `skid` | |
| RUN_TURN | `turn_run` (wanted). Until then: `skid`, drawn facing `-facing` while `vx × facing < 0` | |
| TEETER | `teeter` | |
| LANDING | `land` | Frame = `state_frame × frames / land_lag`, so it lasts exactly the lag (07 N8; LIKELY) |
| LEDGE_JUMP | `ledge_jump` (wanted). Until then: `jump` | |
| RESPAWN | Hidden while `state_frame < Fighter.RESPAWN_GONE`. From then: `idle`, on a drawn platform. Until `Fighter.RESPAWN_WAIT` he is drawn `(RESPAWN_WAIT − state_frame) × 2` px higher | The platform coming down |
| Any state | | While `invincible > 0`: drawn at half alpha when `(invincible / 4) % 2 == 1` |

"frames" is the animation's frame count. A wanted name is not in `timings.json`, which nobody edits in the MVP, so the view uses the fallback until Track C delivers it.

**Walk and run cycles.** Add after the table.

- **How Ultimate does it.** This is from memory of its motion lists and is not in the research files (LIKELY).
  - The walk has three cycles: slow, middle and fast. The fighter's speed picks one.
  - Each cycle plays at a rate that follows the speed, so the planted foot does not slide.
  - The run is one cycle, played the same way.
  - The dash, the turn, the dash back, the run turnaround, the skid and the teeter each have their own animation.
  - The landing plays at the rate that makes it last the lag (07 N8).
- **The rule (Track D, view only).**
  - Each walk or run cycle has a planted speed `P`: the art px its planted foot moves back per drawn frame at 1×.
  - The view keeps a float `phase` per fighter. It is view state: never saved, never read by the sim.
  - Each sim step: if `vx × facing > 0`, `phase += absf(vx) × 2.0 / 256.0 / P`, because the view draws the world at 2× and the art at 1×. Otherwise `phase` holds.
  - The frame shown is `int(phase) % frames`.
  - WALK picks `walk_slow` while `absi(vx) × 3 < walk_speed`, `walk_middle` while `absi(vx) × 4 < walk_speed × 3`, else `walk`. These switch points are ours (UNSURE).
  - On a switch the view keeps `phase / old frames` as the fraction of the new cycle.
- **The rig check.** (Updated 2026-12-08 04:10 by the coordinator: the rig run `wf_53bece62-1c8` finished after this proposal was written, and it changed the facts below.)
  - At full speed the game moves the walker 618 × 2 / 256 = 4.83 art px a frame, and the runner 943 × 2 / 256 = 7.37.
  - The rig run has redrawn the Gladiator's `walk` (20 frames, `P` = 4.83) and `run` (14 frames, `P` = 7.37) in `art/anims/gladiator/stance.json`, so both stay planted at full speed with this rule. `tools/art/gait.py` works the cycles out from `core/fighter.gd`; after a speed change, running it again keeps them planted. With 26 px legs the full-speed walk is a jog: both feet leave the ground between steps.
  - `docs/art/animation_guide.md` ("Playback speed") already gives this rule for today's cycles: advance `abs(vx) / 618` frames a game frame for `walk` and `abs(vx) / 943` for `run` (also DASH, 1.10 at 1037), a float frame per fighter that starts at 0 when the cycle begins, carries on from DASH into RUN, and wraps at `len`. The divisor is the `Fighter` constant, not the tuned value.
  - (Before the rig run, the drawn walk was planted for 0.83 and the run for 3.33. The 3D trial's are planted for 1.44 and 3.68.)
  - **Owner decision, 2026-12-08** (relayed by the supervisor session at about 04:16): "yes finish the mvp but use the complete 3d higsfeild ones for it". The MVP's Gladiator is the 3D Higgsfield model. The 3D session renders the §8.6 set into `art/frames/gladiator/` in the existing frames format, the view shows those frames first, and the paper doll is only a fallback. So the cycles players see are the 3D session's `walk` and `run`, played by this rule with their own `P`, which that session records as a `"ground"` field (px a frame, in the frame's own px; the view draws frames 1:1) in `art/frames/gladiator/gladiator.json`. The doll's `walk` and `run` above are the fallback. A drawn cycle without `"ground"` plays one frame per game frame, as today.
  - So today's `walk` is the fast walk (for the doll; the 3D cycles are being made), and Track C owes only the slower two:

    | Cycle | Planted speed (art px a frame) | Covers | Status |
    |---|---|---|---|
    | `walk_slow` | about 1.0 | 0 to 1.6 | wanted |
    | `walk_middle` | about 2.6 | 1.6 to 3.6 | wanted |
    | `walk` (fast) | 4.83 | 3.6 to 4.83 | drawn, 20 frames |
    | `run` | 7.37 | | drawn, 14 frames |

  - `P` is not stored in the art files yet: for `walk` and `run` it is the `Fighter` constant × 2 / 256, as the guide says. Track C records `P` for each new cycle. A cycle played between 0.75× and 1.25× of its drawn rate reads as planted.

### B.10 §9 The CPU

- **Rule 10:** "Held, it is a full hop (76 px)" becomes 70 px. "A tapped Jump is a short hop (37 px)" becomes 33 px. The rule still holds: 70 px plus rule 12's 34 px is 104 px, enough for the top platform 96 px up; 33 + 34 is not.
- **"To run":** in SKID a fresh push toward the target dashes from `skid_dash_frame`, and a push away gives the run turnaround. A fresh push toward a target behind the CPU gives the 3-frame dash back. A push at 80 toward a target behind it turns it (TURN, 8 frames), then walks.
- **Rule 3 (LEDGE_HANG):** the fresh push must come at or after the first option frame (§4.7.8). The CPU's 4-in-8 fresh pushes find one within 8 frames.
- **Rule 13:** a walk at 80 stops at the edge by itself now (teeter), and the rule stays.

### B.11 §10 Tests

**Wording:**
- "The 46 existing tests are not edited." becomes "The 46 existing tests are not edited, except the nine of §3.4 step 2 (all in `tests/core/test_movement.gd`), changed exactly as listed there."
- `test_default_tuning_equals_todays_constants`: "Each of the 27 E keys equals its `Fighter` or `Stage` constant" becomes "Each key that has a `Fighter` or `Stage` constant equals it (after §3.4 step 2, the new values)".
- `test_movement_tests_still_pass_with_default_tuning`: "run unchanged" becomes "run with the nine edits of §3.4 step 2 and nothing else".

**New file `tests/core/test_movement_parity.gd` (Track A).**
- It uses the same `before_each` and helpers as `test_movement.gd`: `Sim.new(1, 1, 99)`, then `_hold(N, 10)`, so the fighter stands at x 150 facing 1.
- Copy the helpers `_in`, `_hold`, `_wait_for`, `_jump_arc` and `_hang_left`.
- `(sx, sy)` below means `_in(0, sx, sy)` held for one frame unless a count is given.

| Test | Setup | Exact assertion |
|---|---|---|
| `test_walk_speeds_up_by_how_far_the_stick_is_pushed` | (64, 0) held 4 frames | `vx` after frames 1 to 4: 96, 192, 288, 311. State WALK, `facing` 1 |
| `test_standing_turn_takes_8_frames_at_30_percent_accel` | (64, 0) 6 frames, then (−64, 0) held | Frames 1 to 8 of the turn: TURN, `facing` −1, `vx` 283, 255, 227, 199, 171, 143, 115, 87. Frame 9: WALK, `vx` −9 |
| `test_a_dash_flick_during_a_turn_dashes` | (−50, 0), then (−127, 0) twice | After the first: TURN, `facing` −1. After the second: DASH, `vx` 0. After the third: `vx` −1037 |
| `test_dash_back_stands_still_three_frames` | (−127, 0) held 13 frames | Frames 1 and 2: TURN_DASH, `vx` 0, `facing` −1. Frame 3: DASH, `vx` 0. Frame 4: `vx` −1037. Frame 12: DASH. Frame 13: RUN |
| `test_dash_back_windows` | (a) (127, 0) 4 frames, then (−127, 0): the back flick lands on the dash's `state_frame` 4. (b) (127, 0) 5 frames, then (−127, 0) held 6 frames: pushed on `state_frame` 5. (c) (127, 0) 5 frames, (−127, 0) 3 frames, neutral 3 | (a) TURN_DASH. (b) DASH on the dash's `state_frame` 5 to 9; TURN_DASH on its `state_frame` 10. (c) IDLE on the dash's `state_frame` 10 |
| `test_dash_holds_its_speed_then_eases_to_the_run` | (127, 0) held 11 frames | `vx` by the dash's `state_frame`: 0 → 0; 1 to 5 → 1037; 6 → 982; 7 to 9 → 943. Frame 11: RUN, `vx` 943 |
| `test_a_dash_out_of_a_landing_skips_five_frames` | `f.spawn(150, 150)`. Neutral until LANDING. Neutral `f.land_lag - 1` frames, then (127, 0) | That frame: DASH, `state_frame` 5, `vx` 1037. 5 frames later: RUN (stick held) |
| `test_letting_go_of_a_run_skids_17_frames` | (127, 0) 15 frames (RUN). (a) (95, 0) once. (b) Again from a fresh run: neutral 18 frames | (a) RUN. (b) After 17: SKID, `vx` 8. After 18: IDLE, `vx` 0 |
| `test_a_skid_allows_a_new_dash_from_its_7th_frame` | Run, neutral 5 frames (SKID `state_frame` 0 to 4), then (127, 0) held | `state_frame` 5: SKID. `state_frame` 6 (`x_age` 2, still a flick): DASH |
| `test_run_turnaround_turns_at_once_and_jumps_backward` | Run; (−127, 0); `_in(J)`; neutral 3 | After (−127, 0): RUN_TURN, `facing` −1, `vx` 927. After J: JUMPSQUAT. After 3: AIR, `facing` −1, `vx` 609 |
| `test_run_turnaround_brakes_to_zero_then_runs` | Run; (−127, 0) held 11 frames | Frame 9: RUN_TURN, `vx` 47. Frame 10: RUN, `vx` 0. Frame 11: `vx` −83 |
| `test_a_jump_keeps_part_of_the_run` | Run; then (a) `_in(J)`, neutral 3. (b) `_in(J, 127, 0)`, (127, 0) 3 | (a) AIR, `vx` 622. (b) AIR, `vx` 696 |
| `test_double_jump_takes_90_percent_of_the_air_speed` | J 4 frames, neutral 10, then `_in(J, -127, 0)` | That frame: `vx` −624 (−582 from the jump, then one frame of drift), `facing` 1, `jumps_left` 0 |
| `test_drift_above_the_target_slows_only_by_air_friction` | `f.spawn(250, 200)`, neutral 10, (127, 0) held until AIR, then neutral 3 | `vx` after the neutral frames: 938, 933, 928 |
| `test_a_slow_walk_teeters_at_the_edge` | `f.spawn(370, 200)`, neutral 10, (64, 0) 30 frames; then (94, 0) 10 frames; then (95, 0) | After the 30: TEETER, `x == sim.stage.floor_right`, `vx` 0. After the 10: TEETER. After (95, 0): AIR |
| `test_a_dash_and_a_landing_stop_at_the_edge` | (a) `f.spawn(370, 200)`, neutral 10, (127, 0) held. (b) `f.spawn(350, 196)`, `f.vx = 1000`, neutral 40 | (a) On the dash's `state_frame` 9: DASH, `x == floor_right`, `vx` 0. On its `state_frame` 10: AIR (the run goes off). (b) `ground` 0, `x == floor_right`, `vx` 0, IDLE |
| `test_crouch_needs_84_and_never_comes_from_a_run` | (0, 83); (0, 84). Then run, and (127, 127) | (0, 83): IDLE. (0, 84): CROUCH. (127, 127) in RUN: RUN |
| `test_platform_drop_needs_87_within_6_frames` | `f.spawn(160, 140)`, neutral 20: standing on the left platform (`ground` 1). (a) (0, 86), then neutral, then (0, 87). (b) The same spawn, then (0, 40) 5 frames, (0, 127). (c) The same spawn, then (0, 40) 6 frames, (0, 127) | (a) CROUCH with `ground` 1; then AIR. (b) AIR (`y_age` 6). (c) CROUCH (`y_age` 7) |
| `test_holding_down_falls_through_thin_platforms` | `f.spawn(160, 120)`: (a) (0, 127) held 40 frames. (b) (0, 86) held 40 frames | (a) `ground` 0. (b) `ground` 1 |
| `test_light_and_heavy_landings` | `_jump_arc(Fighter.JUMPSQUAT_FRAMES)`; `_jump_arc(10)`; `_jump_arc(Fighter.JUMPSQUAT_FRAMES, true)`. Each returns on the landing step | After each: LANDING, `land_lag` 2, 4, 4 (`top_fall` was 2, 12, 7) |
| `test_airtime_counts_only_in_the_air` | Neutral 200 frames | `airtime` 0 |
| `test_a_fast_fall_needs_a_fall` | (a) `f.spawn(240, 100)` (`vy` 0), then (0, 127) held 2 frames. (b) `_hang_left()`, drop with (0, 127) held 3 frames, neutral, (0, 100), neutral, (0, 108) | (a) After 1: `fast_fall` 0. After 2: 1. (b) `fast_fall` stays 0 through (0, 100) (the drop's flick was spent, and 100 < 108); 1 after (0, 108) |
| `test_grab_only_while_moving_down` | `f.spawn(82, 230)`, `f.vy = -470`, neutral | After 10 frames (the 10th has `vy` 0 and no movement): AIR. After 11: LEDGE_HANG |
| `test_the_grab_snaps_over_two_frames` | `f.spawn(80, 205)`, neutral until LEDGE_HANG | That frame: `f.y < sim.stage.floor_y + Fighter.HANG_Y`. Next frame: `f.y == floor_y + HANG_Y`, `f.x == ledge_x(0) - HANG_X` |
| `test_holding_down_past_84_refuses_the_grab` | `f.spawn(80, 205)`: (a) (0, 83) held until LEDGE_HANG or 30 frames. (b) (0, 84) held 15 frames (longer reaches the blast zone at 330 px) | (a) LEDGE_HANG. (b) AIR |
| `test_regrabs_wait_longer_and_their_getups_decay` | `Fighter.ledge_wait(n)` for n = 1 to 7; `Fighter.getup_decay(33, n)` for n = 1 to 5. Then `_hang_left()`; (−127, 0), `_in(J)`, `_wait_for(S.LEDGE_HANG, 120)` (grab 2); neutral 25; (−127, 0), `_in(J)`, `_wait_for(S.LEDGE_HANG, 120)` (grab 3); neutral 18, (127, 0), neutral, (127, 0) | 19, 19, 20, 22, 23, 25, 25. 33, 26, 16, 0, 0. After the first push: LEDGE_HANG. After the second: LEDGE_CLIMB, `invuln` 16 |
| `test_hang_timeout_tumbles` | `_hang_left()`, neutral 370, then neutral 1 | After 370: LEDGE_HANG. Then: TUMBLE, `stun` 0, `ledge_cooldown` 44, `invuln` 0, `ledge` −1 |
| `test_climb_is_not_buffered_but_jump_is` | (a) `f.spawn(80, 205)`, `_wait_for(LEDGE_HANG, 30)`, neutral 10, (127, 0) held 30, neutral, (127, 0). (b) The same grab, neutral 15, `_in(J)`, neutral 3 | (a) LEDGE_HANG after the 30; LEDGE_CLIMB after the last push. (b) LEDGE_JUMP on `state_frame` 19 |
| `test_tap_up_is_a_ledge_jump_and_a_slow_push_climbs` | (a) `_hang_left()`, (0, −127). (b) `_hang_left()`, (0, −40) 3 frames, (0, −127) | (a) LEDGE_JUMP. (b) LEDGE_CLIMB |
| `test_ledge_jump_rises_its_own_height_and_lands_on_the_stage` | `_hang_left()`, `_in(J)`, neutral 60 | The lowest `f.y` seen is `sim.stage.floor_y + Fighter.HANG_Y - 20445` exactly. After each LEDGE_JUMP frame with `f.y <= floor_y`, `vx` is 321 (lower, the stage's side holds him: §4.7.8). `ground` 0 at the end |
| `test_trump_lockout_is_44_frames` | `_hang_left()`, `f.trumped(sim.stage)` | `ledge_cooldown == Fighter.LEDGE_REGRAB` (44) |
| `test_respawn_waits_for_the_platform_and_gives_invincibility` | `Sim.new(1, 1, 3)`, `f.spawn(240, 290)`, neutral until RESPAWN. (a) Then (0, 127) held. (b) Again, neutral throughout | (a) RESPAWN at `state_frame` 119; AIR at 120 with `invincible` 120, `invuln` 0, `intangible()` false. (b) RESPAWN at 359; AIR at 360 with `invincible` 60 |

**In `tests/core/test_attacks.gd`** (fixture moves; Track A):

| Test | Setup | Exact assertion |
|---|---|---|
| `test_a_skid_allows_ground_attacks_from_its_4th_frame` | Run, then neutral (SKID). Attack at SKID `state_frame` 2; again from a fresh skid at 3; Attack with (0, −127) at 0 | `state_frame` 2: still SKID. 3: `move == jab1`. 0 with up: `usmash` |
| `test_run_turnaround_allows_only_up_smash` | Run, (−127, 0), then Attack; again with (0, −127) + Attack | First: still RUN_TURN. Second: `usmash` |
| `test_an_aerial_ends_a_fast_fall` | Full hop, fast fall, then Attack | `fast_fall == 0`, `vy == Fighter.FALL_MAX` after that frame |
| `test_an_auto_cancelled_aerial_lands_heavy` | A fixture aerial landing inside its auto-cancel window | `land_lag == Fighter.HEAVY_LANDING_FRAMES` |

Track A also runs a mirrored copy of the dash-back, skid, run-turnaround and teeter tests facing left, as part of `test_facing_left_mirrors_everything`.

### B.12 §11 Who owns which files

- **"Files that nobody edits":** "the tests that exist today" becomes "the tests that exist today, except the nine edits of §3.4 step 2 (Track A)".
- **Track A files, add:** `tests/core/test_movement_parity.gd`; `tests/core/test_movement.gd` (the nine edits of §3.4 step 2 only).
- **Track A delivers**, item 2 becomes:
  - "`Tuning` and the swap (§3.4 step 1). The 34 old core tests pass after this step alone."
  - "Then Ultimate's movement, ledges and respawn (§3.4 step 2, §4.7) with the nine test edits. The 34 pass again."
- **Track C, add:** the wanted animations of §8.6 (`walk_slow`, `walk_middle`, `dash`, `turn`, `turn_dash`, `turn_run`, `ledge_jump`), drawn for the planted speeds of §8.6, with `P` recorded for each cycle.
- **Track D, add:** the §8.6 rows, the walk and run rule, the respawn drawing and the blink, in `view/main.gd`.

### B.13 §12 Risks and order

**§12.1, add:**

| Risk | What we do |
|---|---|
| The movement rewrite changes how the game feels from one day to the next | §3.4 step 2 is Track A's own step, right after the swap, with its nine test edits listed. The owner plays that build before attacks land |
| A run off an edge now flies far: above the stick's speed only `air_friction` (5 a frame) slows it | Ultimate's rule (07 N7). `air_friction` is on the panel. Owner decision (D) |
| Slow walks look wrong until the slower cycles are drawn | The §8.6 rule plants the feet. Full-speed `walk` and `run` are already drawn for it; below full tilt the view plays the fast walk (a jog) in slow motion until `walk_slow` and `walk_middle` exist. Track C has the numbers |
| Holding S to fast fall now also falls through thin platforms | Ultimate's rule. `fall_through_stick` is on the panel. Owner decision (D) |
| The `unverified` movement numbers feel wrong | All on the panel, listed in §4.7.11 |
| Some edge classes are our guess | One table (§4.7.5) to change |

**§12.2 step 1, add:** "then §3.4 step 2 (Ultimate's movement), with the 34 old core tests green again after its nine edits".

### B.14 §13 Determinism checklist, add

**State**
- [ ] `top_fall` and `invincible` are in `FIELDS`, and `spawn()` resets them.
- [ ] `_landed_now` is set to false at the top of every step before anything reads it.
- [ ] The view's walk `phase` (§8.6) lives in `view/` and is never read by `core/`.

**Numbers**
- [ ] Step 2's new formulas divide only by literals (2, 10, 100, 127, 240, 12700, 600000), never by a tunable.
- [ ] `ledge_intangibility()` and `respawn_invincibility()` do one division each.
- [ ] The snap's halfway point is `hx + (x - hx) / 2`: an offset halved, so the two ledges mirror to the sub-pixel.
- [ ] `_drive()` compares with `vx * t <= 0` and `absi()`, so it mirrors.

**Order**
- [ ] On the ground, movement is the last slot of §4.4's order, and the edge classes of §4.7.5 run inside ground physics, after the move.
- [ ] A stopped fighter's `x` is exactly `Stage.surface_end()`. TEETER and the skid's end compare `x` with it by `==`.

**Nothing old changed**
- [ ] After §3.4 step 1 the 34 old core tests pass unedited. After step 2 they pass with exactly the nine edits listed there.

**Left and right**
- [ ] The mirrored dash-back, skid, run-turnaround and teeter tests pass to the sub-pixel.

### B.15 Still unverified

This part's list is §4.7.11. If the editor keeps one shared list, move it there.

---

## C. Change log

One line each: old → new | source | confidence.

1. §3.4: one step that changes nothing → two steps, the swap, then Ultimate's movement with nine test edits | task rules 1, 6 | n/a
2. `fall_max` 803 (1.5 u) → 846 (1.58 u) | UFD sword band 1.57–1.87 | P
3. `fast_fall` 1285 (2.4 u) → 1354 (2.528 u, 1.6 × fall) | UFD 2.512–3.04; 07 §1.7 | P
4. `short_hop` 963 (17.54 u) → 928 (16.26 u) | UFD 13–17 | P
5. `full_hop_boost` 2675, `full_hop_rise` 930 (36.33 u) → 2479, 897 (33.66 u, still 4 boosted frames) | UFD 27.8–33.66 | P
6. `air_jump` 1376 (36.33 u) → 1325 (33.66 u) | UFD 28–33.66 | P
7. `gravity` 47: src E → P (kept: inside 0.075–0.137, and the KO numbers depend on it) | UFD | P
8. `walk_speed`, `dash_speed`, `run_speed`, `traction`, `air_speed`, `air_accel_*`, `air_friction`, `dash_frames`, `air_jumps`: src E → P; `jumpsquat_frames`, `boost_frames`, `landing_frames`: E → U | UFD, 07 §1.6, §1.8 | P / U
9. `walk_accel` 51 at any tilt, full walk at 90 (`FULL_TILT`) → `walk_accel_base` 56 + `walk_accel_add` 80 × stick / 127, full walk only at 127 | 07 §1.2 (P medians, R) | LIKELY
10. Standing: facing turns at once → TURN, 8 frames, 0.3× accel, walk, dash and rolls locked | 07 §1.2, N5 | LIKELY (8 unverified)
11. Dash moves on its first frame → 1 still frame | 07 §1.3 (C, W) | LIKELY
12. Dash speed held while forward, jumping to run speed at 10 → held frames 2–6, then eased by run accel; cap 1607 | 07 §1.3 (R, P, W) | LIKELY / SURE (cap)
13. Dash back: a new moving dash at any frame → TURN_DASH, 3 still frames; windows `state_frame` 0–4, buffered 5 on, 12, re-dash 14 | 07 §1.3; UFD | SURE (windows) / LIKELY
14. Dash out of a landing: — → starts at frame 6 | 07 §1.3 (R) | LIKELY
15. Run at full speed for any push → target × stick, `run_accel_base` 24 + `run_accel_add` 59 | 07 §1.4 (P medians) | LIKELY
16. Run, stick let go: IDLE → SKID (gates `skid_act_frame` 3, `skid_dash_frame` 6; ends in TEETER at an edge) | 07 §1.4, N3 | LIKELY (gates unverified)
17. Crouch from RUN → never | 07 §1.4 | LIKELY
18. RUN_TURN facing flips at the end → on entry | 07 §1.4 (W, RAR) | SURE
19. RUN_TURN speed: braked from the run speed → set to the dash speed in the old direction, braked at 2× traction | 07 §1.4, N4 | LIKELY (×2 condition unverified)
20. RUN_TURN attacks: ground table → `usmash` and jump only | 07 N4 (R) | LIKELY
21. Crouch at 64, from RUN too → 84, from standing, walking, turning, teetering and a skid's end | 07 §1.1, §1.5 | SURE / LIKELY
22. Every ground state slides off edges → stop, teeter or off by state | 07 §1.5, §1.8; 06 | LIKELY / UNSURE
23. Teeter: M2 → wave 1 (a WALK under 95, a SKID's end) | W /Teeter, R; task rule 3 | LIKELY (95 unverified)
24. `_jump_vx` → ground `vx` × 0.8 + stick × 509 / 127, cap 696 | 07 §1.6 | UNSURE formula
25. Double jump `vx` = stick × air speed → × 0.9 | 07 §1.6 | UNSURE formula
26. Drift above the target pulled at the full accel → only `air_friction`; cap 1339 | 07 N7 | LIKELY
27. Fast fall when `vy >= 0` → `vy > 0` and `vy < fast_fall` | 07 N6 | LIKELY
28. Fast fall just off a ledge: the normal flick → 108 within 2 while `ledge_cooldown > 0` | 06 §1.4; 07 §1.1 | LIKELY (trigger unverified)
29. Starting an aerial: fast fall kept → ended, `vy` back to `fall_max` | 07 §1.7 (W) | SURE
30. Holding down while falling lands on thin platforms → falls through at 87 | 07 §1.9 (W) | LIKELY (87 unverified)
31. Landing always 2 → light 2, heavy 4 after 4 frames at top fall speed | 07 §1.8; UFD | LIKELY (the 4 frames unverified)
32. Auto-cancel landing `landing_frames` → `heavy_landing_frames` | 07 §1.8 (W) | LIKELY
33. `airtime` counts on the ground → only in the air | 06 §1.7 (today's code) | n/a (bug fix)
34. Ledge grab at `vy >= 0` → moving down only | 06 §1.1 (C4) | LIKELY
35. Ledge grab veto 64 → 84 | 06 §1.1 (P1) | SURE
36. Snap: teleport → halfway, then the hang point (2 hittable frames, as today) | 06 §1.2 (P1) | LIKELY
37. Grab animation 19 every grab → 19, 19, 20, 22, 23, 25 | 06 §1.2 (P2, P3) | SURE values / LIKELY meaning
38. `ledge_intangibility` three truncations → one division | 06 §1.6 | SURE formula
39. Hang timeout → AIR → TUMBLE, `stun` 0, lockout 44 | 06 §1.2, N2 | SURE
40. Stick up at the ledge climbs → a tap up is a ledge jump; a slow push up climbs | 06 §1.3 | LIKELY
41. Climb and drop buffered from the grab → only pushes from the first option frame | 06 §1.3 (W2) | SURE
42. Options order: jump, roll, climb, drop → jump, [attack: wave 2], roll, climb, drop | 06 N2 | LIKELY (drop UNSURE)
43. Getups on regrabs at full intangibility → × 1, 0.8, 0.5, 0 | 06 §1.3 | SURE
44. Ledge jump = the double jump with stick `vx` → rise 1410 (38.165 u), `vx` 321 toward the stage for 14 frames, no drift | 06 §1.3 (P5) | SURE values / LIKELY meaning
45. Ledge jump lockout: none → `ledge_jump_lockout` 0, tunable | 06 §1.4 | UNSURE
46. Trump lockout 28 → 44 from the trump | 06 §1.4, N5 | LIKELY
47. The 30-frame hit lockout only on a ledge → every hit (hits part, §5) | 06 §1.4 | LIKELY
48. Respawn: leave from 30, forced at 300 → 120 and 360 | 08 N1 | LIKELY
49. Respawn protection: intangibility → invincibility | 08 #19, N2 | SURE
50. Respawn protection curve 120 − 60 × min(frames since the KO, 300) / 300 → 120 − 60 × min(max(f − 120, 0), 240) / 240 | 08 #18 | SURE range / UNSURE curve
51. §3.3: `walk_accel` → removed; 18 new keys, new group Ledge, legend with P and `unverified` | task rule 1 | n/a
52. §3.3 "Not tunable": every ledge and respawn number, the stick thresholds → except `ledge_stick`, `ledge_jump_lockout`, `teeter_stick`, `fall_through_stick` | task rule 1 | n/a
53. §4.2: — → TURN, TURN_DASH, SKID, TEETER | follows 10, 13, 16, 23 | n/a
54. §7: — → `top_fall`, `invincible` | follows 31, 49 | n/a
55. §8.6 WALK `walk` by `state_frame` → three walk cycles by distance; DASH, TURN, TURN_DASH, RUN_TURN, LEDGE_JUMP wanted names; LANDING over `land_lag` | 07 N8; VERDICT (art/previews/trial3d) | LIKELY / ours
56. §8.6 RESPAWN `idle` → hidden, then on a descending platform; blink while invincible | 08 N1 | LIKELY
57. §10: "46 existing tests are not edited" → nine edits in `test_movement.gd`; new `test_movement_parity.gd` (32 tests) and 4 in `test_attacks.gd` | task rule 6 | n/a
58. §1.2: teeter M2 → wave 1; ten movement lines → wave 2, docs/PARITY.md | task rules 3, 4 | n/a

---

## D. Questions for other parts, and owner decisions

**Controls part (answers to your D, then questions)**
1. Your 1: applied. §4.7 uses your table's values and spends the flick for the dash, the dash back, the drop, the fast fall and the tap-up ledge jump. The table stays only in §2.3.
2. Your 2: Shift (86) walks at 618 × 86 / 127 = 418, 68 % of full. `test_walk_speed_follows_the_stick` changes to `/ 127` (218).
3. Your 3: taken. A tap up (89 within 3) is a ledge jump with stick jump on or off, and it spends the flick. Climb and drop are not buffered.
4. Your 4: taken (§4.7.3).
5. Your 5: yes, RUN gets SKID. Please change "with the stick let go, the slide into IDLE" to "under 95, SKID" in your RUN table note and in the §4.4 RUN order. The jab and the tilts come from SKID at `skid_act_frame`, and `usmash` and `dash_attack` at once.
6. Your 6: keep the dead zone at 24. The walk starts at the first value past it, and nothing else uses 23.
7. Your 7: I do not rewrite JUMPSQUAT's take-off condition. I only change the take-off `vx` (§4.7.6).
8. Your §4.4 RUN_TURN row gives Attack "yes (ground table)". 07 N4 has only up smash and jump at once, with the ground attacks off (R, LIKELY; W says every ground move can cancel it, frames UNSURE). Mine: `usmash` only. Please align, or tell me why not.
9. Please add TURN and TEETER to your standing tables, TURN_DASH to the DASH table (by its own `state_frame`), and SKID with its gates.
10. Your `test_hold_buffer_keeps_an_unused_press_while_held` copies the landing test with `LANDING_FRAMES`. Its 80 px fall lands heavy now: use `HEAVY_LANDING_FRAMES`.

**Hits part**
1. §4.6 C1: `airtime` counts only while `ground == -1`, and `invincible` counts down with `invuln` (B.6). Please take the B.6 lines into your §4.6.
2. §5 step 5.5: every hit with hitstun sets `ledge_cooldown = 30`, `ledge_grabs = 0` and `top_fall = 0` (B.7).
3. Invincible targets: the hit connects and the attacker gets hitlag; the target takes nothing (08, SURE). Does the hit use up the hitbox on him (`hit_mask`)? 08 says UNSURE. Your call.
4. TUMBLE: no fast fall, and no falling through thin platforms. The ledge timeout enters TUMBLE with `stun = 0` and no launch. Please confirm your TUMBLE accepts that entry.
5. Whoever owns AIR_ATTACK: starting an aerial ends a fast fall (`vy = mini(vy, fall_max)`); no fall-through; an auto-cancelled landing is heavy.
6. `ledge_intangibility()` takes % in your thousandths unit (§4.7.8 gives the tenths version too). Please confirm the unit.
7. `fall_max` moves 803 → 846 and `fast_fall` 1285 → 1354; `gravity` stays 47. Do any KO columns of §3.2 use `fall_max`? Your vertical-launch values (40, 964) are separate.

**Defence part**
1. Edge classes for your states (§4.7.5, last row). I read in your file: SHIELD and SHIELD_STUN stop (pushback never pushes off since Smash 4, SURE), rolls stop, the waveland stops, DIZZY slides off into AIR, DOWN_DAMAGE into TUMBLE. Please give SPOT_DODGE, SHIELD_DROP, SHIELD_BREAK's landing, BREAK_DOWN, KNOCKDOWN, GETUP and DIZZY_END.
2. That also settles the 03-against-06 conflict. MVP §4.3's SHIELD_STUN row ("Sliding off an edge = you fall") is the older games' rule (06's "edge slip"). Please make SHIELD_STUN stop.
3. Shield and dodges in SKID from `skid_act_frame` (Ultimate's frame 4). TURN allows spot dodge, not rolls (07 §1.2). TURN_DASH uses DASH's roll rules. 07 N4 says a back roll is open in RUN_TURN while Shield is ignored there: what input gives it?
4. The directional air dodge's ledge grab from `state_frame` 23, moving any way: matches mine.

**Boxes-data part**
1. Grab box and hang point (`GRAB_FRONT` 20, `GRAB_BACK` 12, `GRAB_TOP` 16, `GRAB_BOTTOM` 48, `HANG_X` 8, `HANG_Y` 32 px). Ultimate's per-fighter `cliff_hang_data` is not decoded (06 §3). Keep ours, or do you have sword-fighter values?
2. Climb and roll end points (`CLIMB_X` 12, `ROLL_X` 48 px): sword-fighter values?
3. If the owner takes the ledge attack into wave 1 (owner 8), it needs a 16th move: its hitbox's place (radius 5 u, out on the last 3 intangible frames; Ultimate's place not found) and "does not clank".
4. §3.3: my rows replace the Ground, Jump and Air blocks and add a Ledge group (B.2). The `stick` unit is the controls part's.

**Scope-rest part**
1. §1.2: remove "teeter" from the M2 row; add the ten wave-2 lines (B.1).
2. Where should "Still unverified" live: one shared subsection, or one per part (mine is §4.7.11)?
3. After the editor applies MVP, these other docs quote the old movement:
   - COMBAT.md §4.1, §4.2 and §4.10;
   - PLAN §3.2 ("movement converted from the reference fighter": dash 4.05, run 3.68, short 3.76, full 10.45 then 3.63 px a frame; now short 3.63, full 9.68 then 3.50);
   - the PLAN M1 row.

   Who updates them?
4. §12.2: step 2 goes right after the swap (B.13).
5. 08's camera: a respawning fighter's camera box points at the platform's spot. That is yours.

**Only the owner can decide**
1. **Heights and fall speeds.** One of:
   - (A, proposed) the sword band's top heights and bottom fall speeds, with today's gravity. The full hop takes 53 frames, the KO numbers stay, and three test ranges change.
   - (B) one sword fighter's whole set, gravity 40 included (fall 846, fast fall 1354, short hop 855, boost 2488 then 824, double jump 1221). The full hop takes 56 frames and every air-time test keeps its range, but the hits part must recompute every KO number.
2. **The slow walks.** The fast walk and the run are already redrawn for 4.83 and 7.37 art px a frame (the full-speed walk is a jog). Draw `walk_slow` and `walk_middle`, or accept the jog played in slow motion at part tilt for now.
3. **Feel values marked unverified.** Turn 8 frames, skid gates 3 and 6, heavy landing after 4 frames, jump momentum 0.8. Keep them as starting values?
4. **Ledge-jump lockout:** 0 (one rebuild) or 44 (the other).
5. **Keyboard walk speed:** Shift walks at 68 % of full (418). Accept, or ask the controls part for another modifier.
6. **Falling through thin platforms:** holding S while falling now goes through them. A keyboard player who holds S to fast fall will miss platforms. Accept (Ultimate), or raise `fall_through_stick` above 127 to turn it off?
7. **Run-off momentum:** a run off an edge keeps 943 and loses 5 a frame, as in Ultimate. That is far more drift off stage than today. Accept?
8. **The ledge attack:** wave 2 (proposed, with the controls part), or wave 1? Task rule 3 could put it in wave 1, because it is an attack from a wave-1 state. But it needs a 16th move, an animation name, and a `timings.json` entry the MVP freezes.

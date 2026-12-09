# Fable audit: combat and the main systems

2026-12-08, read-only. Code as of commit `d96f076` (the walk speed back at 618, `c5a6e41`, is in).
Nothing in `core/`, `content/`, `view/`, `tests/`, `art/` or `docs/MVP.md` was edited. The probe folder `probe_fable/` is deleted.

## Result

**No blocker and no high finding.** The combat core does what `docs/MVP.md` says, to the sub-pixel, and it is deterministic.

| Severity | Count |
|---|---|
| Blocker | 0 |
| High | 0 |
| Medium | 3 |
| Low | 6 |

Evidence base:

- The project's suite: 266 of 266 tests pass on the current code (25 s).
- A fuzz probe I wrote (random inputs biased toward the other fighter, fixture moves, default tuning):
  - 24 matches (12 seeds × 2 and 4 players), 5000 random frames + 1600 neutral frames each. 20 invariants checked on every fighter on every frame: 0 broken at walk speed 618.
  - After the neutral frames every fighter stood in IDLE or TEETER at rest. No soft-lock. The longest stay in any state matched its timer (KNOCKDOWN 219, RESPAWN 359, AIR_DODGE 89, GETUP 28).
  - Rollback: 12 matches of 2500 frames, loaded at every 37th frame into a fresh sim and into the used sim, 90 frames re-run each time: 0 checksum mismatches.
  - Mirror: 20 two-player matches of 3000 frames against their left-right mirror with the players swapped: 0 differences in x, y, vx, state, facing or %.
- Eight single-scenario probes (A to H below).

## Findings

### M1. Medium: a hit can do damage and no flinch at all (3 and 4 players)

- **Where:** `core/fighter_physics.gd:20` (the stacking branch of `take_hit`). The spec says the same (MVP §5 step 5, "Stacking"), so this is a spec question first.
- **In play:** P1 launches T. T's hitstun ends and he acts, but `kb_speed` is still above 0 for about 50 more frames (it only decays). P3 now hits T with a move whose launch is under half of that leftover speed. T takes the damage and the freeze, and nothing else: no hitstun, no launch, his action goes on.
- **Evidence (probe A):** T in AIR, free, `kb_speed` 2600 from player 1; player 3's `ftilt` connects. Result: `percent` 9450, `hitlag` 11, `stun` 0, state AIR. T started an aerial 14 frames later, straight through the hit.
- **Why it departs:** the stacking rule tests "still flying" by `kb_speed > 0`. The research line (02, "compare with the victim's current launch speed") does not say what happens once hitstun is over; I could not confirm Ultimate's rule here.
- **Fix:** add "and he is in HITSTUN or TUMBLE with `stun > 0`" to the stacking test, or clear `kb_from` when hitstun ends. One line, plus one test.

### M2. Medium: on the keyboard a held direction often gives a walk, not a run

- **Where:** `core/fighter_move.gd:227` (`_skid`), `:167` (`_dash`), `:106` (`_stand`). Built as the spec says (§4.7, a run needs a fresh flick of 108 within 2 frames).
- **In play:**
  - Run right, let go of D for 2 frames, press D again and hold. The press lands in the skid's dead frames, the flick is spent, and he walks at 618 for as long as D is held (run is 943). He must let go and press again.
  - Dash right, press A on dash frame 7 and hold: TURN, then a walk left at 618. No dash back.
- **Evidence (probes B and C):** B: `SKID 778, SKID 448, SKID 118, WALK 408, WALK 618 …`. C: `DASH 888, TURN 713, TURN 553, WALK 105, WALK -439, WALK -618 …`.
- **Why it matters:** a stick drifts back through neutral by itself; a key does not. The owner plays on keys, so "I held the key and he only walked" will read as a bug.
- **Fix:** an owner decision. Smallest option: when a skid or a TURN ends with the stick at 108 or more toward the facing, start a DASH (a held full push counts as a flick at that moment). Otherwise write it into §1.3 as a known keyboard difference.

### M3. Medium: the walk-off test depends on the tuning numbers

- **Where:** `tests/view/test_bot.gd:71` (`test_the_bot_does_not_walk_off_the_stage`).
- **In play:** none. It is a 3600-frame end-to-end run with the default tuning; it failed at `walk_speed` 256 and passes at 618. Any later tuning default can break it again without a rule being broken, and when it fails it does not say which bot rule let him off the stage.
- **Evidence:** the failure at 256 reported by the build; 266 of 266 pass at 618.
- **Fix:** keep it, and add a direct test of §9 rules 14 and 16: bot placed 10 px from the edge, target off stage, assert the input is neutral, for a few walk and run speeds.

### L1. Low: for 30 frames after any hit the fast fall needs the harder flick

- **Where:** `core/fighter_air.gd:159`. `ledge_cooldown` means two things: "no ledge grab" and "just dropped from a ledge". Every hit sets it to 30 (`fighter_physics.gd:52`).
- **In play:** pad only. After a hit, a normal down flick (84 within 4 frames) does not fast-fall; it needs 108 within 2. Keys are not affected.
- **Evidence (probe H):** a 3-frame push to 100 fast-falls normally (`fast_fall` 1) and not with the cooldown running (0). MVP §4.7.6 already calls this "built as written" and unverified.
- **Fix:** a saved field of its own for "just dropped" (set only in `_let_go`), or drop the harder flick.

### L2. Low: a voided hit leaves the stale queue one move behind

- **Where:** `core/sim.gd:104` and `:207-216`.
- **In play:** two fighters `fsmash` one shield on the same frame and the first breaks it. The second attacker's record is void, as the spec picks: no hitlag, no stale entry. But his `hit_mask` bit is set. If that same swing then hits someone else, the damage is worked out with "skip the newest queue entry", and the newest entry is a different move.
- **Evidence (probe D):** after the break: stale queues P0 `40`, P2 `0`; hit masks `2` and `2`; hitlag 10 and 0.
- **Fix:** in `_find_hits` pass "this move is already in the queue this swing" instead of `hit_mask != 0`, or do not set the mask bit for a void record.

### L3. Low: the `hit` event says `tumble` for a ground slide

- **Where:** `core/sim.gd:197`. The flag comes from the hitstun alone; `take_hit` keeps a flat or downward hit on a grounded fighter in HITSTUN.
- **In play:** view only. A strong flat hit on a standing fighter can get the tumble spark or sound while he slides on his feet.
- **Evidence:** reading; `take_hit` lines 29 to 31 against the event line.
- **Fix:** read the flag from the target's state after `take_hit` (`state == TUMBLE`).

### L4. Low: twelve animations have no drawn frames

- **Where:** `art/frames/gladiator/gladiator.json` against the names `view/main.gd` asks for (lines 26 to 29 and 260 to 289).
- **In play:** `dash`, `turn`, `turn_dash`, `turn_run`, `teeter`, `shield_break`, `knockdown`, `getup` (and `walk_slow`, `walk_middle`, `landing_lag`, `ledge_jump` if the view asks for them) are not in the manifest, so those states show the fallback. The knockdown lasts 220 frames, so it is the one players will see most.
- **Evidence:** a script compared the manifest with the move file: all 15 moves match in length, charge frame and active frames; the 37 drawn animations are well formed (frame starts rising, inside the length).
- **Fix:** art work, not code: draw `knockdown` and `getup` first.

### L5. Low: the knockdown has no way out (spec, wave 1)

- **Where:** MVP §1.2 lists it: no tech, no getup attack or roll, no wiggle out of tumble.
- **In play:** every tumble landing is 220 frames on the floor. Of the ground moves only `dtilt`, `dsmash` and `dash_attack` reach a lying fighter (probe E), and a `dsmash` every time he lands took an idle victim from 20 % to a KO in 317 frames (probe F). It is not a lock (he can still DI and jump out of tumble), but it will feel unlike Ultimate before anything else does.
- **Fix:** none now; put tech and getup options first in wave 2.

### L6. Low: `spawn()` leaves four fields from the last life

- **Where:** `core/fighter.gd:289`: `ledge_cooldown`, `buffer`, `x_age`/`y_age` and `facing` are not reset on a KO.
- **In play:** nothing today: RESPAWN lasts 120 frames or more, the cooldown and the buffer run out, and the ages are rewritten each step. The fuzz and rollback probes saw no effect.
- **Fix:** reset `ledge_cooldown` and `buffer` in `spawn()` for tidiness. Optional.

## Tests: do they test the rules?

Yes, mostly. The core tests take their expected numbers from the spec's worked examples (§6.8, §3.2) as literals; `test_hits.gd` calls `Combat.` only 4 times, so it does not echo the code. They run on a frozen copy of the moves (`tests/core/combat_fixture.gd`), so the owner's tweaks cannot break them, and `test_content.gd` checks the real file separately.

Missing:

- A random-input test. The rollback tests replay one written fight of 600 frames. A fuzz like the probe (invariants, settle to IDLE, rollback, mirror) finds whole classes of bug the written fight cannot; 2 seeds of it would run in about 10 s.
- Stacking on a fighter who is past his hitstun (M1). The stacking cases in `test_hits.gd` all hit a frozen target.
- The keyboard: `InputReader` is tested only for merging devices, not for what a key press becomes, and no test holds a key through a skid or a turn (M2).
- Direct tests of single bot rules (M3).

## Checked and sound

- **Hit maths** (`core/combat.gd` against §6): charge, stale factor and fresh bonus, 1v1 ×1.2, short-hop ×0.85, rage, knockback and its cap, the Sakurai angle, launch speed, hitstun, the tumble speed-up, hitlag with the player factor, shieldstun, pushback, rebound, DI, LSI, SDI.
- **Hit detection** (`core/sim.gd`): sweeps and their 128 px limit, shield bubble before body, body-legs-head order, lowest hitbox id, the glancing blow, one hit per target per swing, two hits on one target in one frame (all damage, one P, largest KB, lower number on a tie), hitlag set once.
- **Shield:** damage, the largest shieldstun kept, the break and its chain to DIZZY and back, void records after a break, drop in 11, out-of-shield options, shield SDI.
- **Dodges:** roll, spot dodge and air dodge timing, staling and its recovery, the directional air dodge's pull, brake, waveland and ledge grab.
- **Ledges:** snap, intangibility, wait and getup decay, the 6-grab limit, timeout, trump, the 30-frame lockout after a hit. A hit during a ledge roll leaves the fighter inside the platform for the freeze; the first free step puts him on top (traced, harmless).
- **Respawn and match flow:** timing, invincibility, the KO check and the top-line rule, `winner()` worked out each call, neutral input after a win, Enter restarts with a new `Sim`.
- **State machine:** every state has an exit; the fuzz found no ground state in the air, no air state on the ground and no stuck fighter.
- **Determinism (§13):** no float in `core/`; all 52 saved fields cover every public variable; scratch `_` variables are written before they are read; no `static var`, no dictionary order, no `sort()`; one match leaks nothing into the next (same checksum fresh and after 7 other matches); save, load and re-run agree; left and right mirror.
- **Input:** the flick windows and spending, the 7-button hold buffer, the right stick, stick jump, `InputFrame` packing, the key and pad mapping of §2.2.
- **CPU** (`view/bot.gd` against §9): a pure function of the sim state, taps on even frames, the 17 rules in order. The SHIELD dummy holds until the shield breaks by itself (every ~800 frames, probe G); §9 rule 8 says so.
- **Tuning:** the loader refuses bad and missing values with plain messages, the hard limits guard every divisor, F5 keeps the old values on an error.
- **HUD:** % text and colour, lives, arrows, the winner banner. Its shake uses `randf`, in the view only.

## Not checked

- The game was not played by hand or looked at on screen: no judgement of feel, art or sound.
- `view/tuning_panel.gd` and `view/effects.gd` were not read; the panel's own 8 tests pass.
- The real move file was read only by the manifest script; the probes used the fixture moves.
- Ultimate's own behaviour was taken from `docs/research/parity/` and the spec, not measured again.

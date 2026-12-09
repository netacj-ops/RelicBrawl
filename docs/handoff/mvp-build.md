# MVP build: the integrator's hand-off (2026-12-08)

The MVP of `docs/MVP.md` is built and playable. Start it with `play.cmd`; `docs/HOW_TO_TWEAK.md` says how to play and tune it. This file says what changed, how it was checked, what is weak or missing, and what the owner still has to decide.

The combat core (`core/`) was built and reviewed on Opus 5.5 at max effort, because Fable was at its limit. The owner allowed it; PLAN §14.1 names Fable for this work. A Fable re-review of `core/` is offered once Fable is back.

## 1. Tests

| When | Result |
|---|---|
| Before the build | 46 tests: 34 in `tests/core/`, 12 in `tests/view/` (MVP §1.4) |
| After the review fix (my first run) | Scripts 17, Tests 265, Passing 265, Asserts 76368 |
| Final, after my changes | **Scripts 17, Tests 266, Passing 266, Asserts 76370, 24.6 s, "All tests passed!"** |

One sim step for 4 fighters takes 180 µs, and 267 µs while they fight (budget 1,000 µs; from the final run).

My one new test is `test_the_bot_starts_no_aerial_toward_a_near_edge` in `tests/view/test_bot.gd` (section 4). I edited no existing test. On my first run the KO band test, the §14 target tests in `tests/core/test_content.gd` and the bot tests all passed, so I changed no number in `content/`. No test failed because of someone else's work in progress.

## 2. What changed

There is no git in this step. The lists come from the tracks' reports and the file dates (every file below changed on 2026-12-08).

**By the tracks** (their reports have the detail):

- **Track A, the simulation:** `core/`, every file except `rng.gd`. That is `fighter.gd` and the files its code is split into (`fighter_air.gd`, `fighter_attack.gd`, `fighter_input.gd`, `fighter_ledge.gd`, `fighter_move.gd`, `fighter_physics.gd`, `fighter_shield.gd`, `fighter_step.gd`), plus `sim.gd`, `stage.gd`, `tuning.gd`, `moves.gd`, `combat.gd`, `fixed.gd` and `input_frame.gd`. Also `tests/core/`, except `test_rng.gd` and `test_sim.gd` (unchanged) and Track B's `test_content.gd`. Its test changes include the nine edits MVP §1.3 allows in `test_movement.gd`.
- **Track B, the numbers:** `content/moves/short_sword.json` (the 15 moves), `content/tuning.json` (94 entries) and `tests/core/test_content.gd`.
- **Track D, the game view:** `view/bot.gd`, `view/input_reader.gd`, `view/effects.gd`, `view/hud.gd`, `view/main.gd` and `tests/view/test_bot.gd`.
- **Track E, tuning:** `view/tuning_panel.gd`, `tests/view/test_tuning_panel.gd`, `play.cmd` and `docs/HOW_TO_TWEAK.md`.
- **The review fixer:**
  - Code in `core/fighter_input.gd`, `fighter_attack.gd`, `fighter_ledge.gd`, `fighter_move.gd`, `fighter_physics.gd`, `fighter_shield.gd`, `input_frame.gd` and `sim.gd`.
  - 9 new tests: 6 in `test_defence.gd`, and one each in `test_hits.gd`, `test_attacks.gd` and `test_input.gd`.
  - 17 edits to `docs/MVP.md` (section 7).
- **Not part of this build:** Track C (the rig and the animations) and the 3D models session that makes `art/frames/gladiator/`. Both are separate sessions, and I changed none of their files.

**By me, the integrator:**

- `view/bot.gd`: the CPU starts no aerial toward an edge nearer than 64 px (`AERIAL_ROOM`; rules 13 and 16 of MVP §9). Before this, it short-hopped or air-attacked off the edge, fell under the main platform and died. In my first recordings, 5 of 15 KOs were CPUs falling off the bottom like that.
- `tests/view/test_bot.gd`: one new test for that rule.
- `core/tuning.gd` line 220 and `core/moves.gd` line 63: a broken JSON file now names the line number Notepad shows. Godot counts lines from 0; I checked this with a broken file. Track E reported it.
- `docs/MVP.md`: 43 edits, all listed in section 7.
- `docs/HOW_TO_TWEAK.md`: the keyboard rows and tips now match MVP §2.3 after the review fix: hold or mash J, Shift first, Space and J on the same frame for a short-hop aerial, and the air dodge's direction first.
- `docs/PLAN.md`: one sentence in the §14 status line, and one row in §20.
- New files: this one, and `art/previews/mvp/` (the hitbox sheet, four stills and a KO GIF; sections 4 and 5).

## 3. The owner's list (MVP §1.4), point by point

"Test" means an automatic test that passes. "Recording" means the two CPU matches I recorded from the real game (section 4). "Code" means I read the code.

| # | Point | Works? | How I know |
|---|---|---|---|
| 1 | Start the game and fight a CPU with the keyboard or a gamepad | Yes; keys and pads by code only | I started the game through `play.cmd` (`--headless --quit-after 120 -- cpu=1,2 players=4`). It ran and closed with no error. Player 2 is a fighting CPU from the start (code, recording). Keys and pads: I read `view/input_reader.gd` against §2.1 and §2.2, and `test_input` passes, as does `test_bot`'s merge test. Nobody pressed a key by hand, and no gamepad was plugged in |
| 2 | 2 to 4 players with gamepads | Yes, by code and with CPUs | The 4-player recording ran to a winner. Pads 3 and 4: code only (no hardware here) |
| 3 | Every attack, shield, roll, dodge and jump; % and Lives; KO; a winner; restart | Yes | Tests (`test_attacks`, `test_defence`, `test_hits`, `test_movement`). Recording: 12 of the 15 attacks landed in the 2-player match. `dash_attack`, `dsmash` and `dair` never did, because the CPU's rules never pick them; all 15 are tested. The recordings also show shields, shield hits, ledge hangs and climbs, getups, KOs, the Lives icons going down, "OUT" and the winner banner. Restart (Enter once someone has won, and F7): code |
| 4 | F4, move a slider, feel it at once, Save | Yes | `test_tuning_panel`, 8 of 8, including `test_a_change_sets_the_tuning_at_once_and_emits_value_changed` and `test_save_writes_only_the_values_and_keeps_everything_else`. In the real game, Track E opened the panel (94 rows) and moved the gravity slider, which set the game's gravity to 23 at once. Save, close and reopen: Track E did it on a copy of the file, not the real one. I did not open the panel by hand |
| 5 | Edit a data file, press F5, see it | Yes, by code | `_reload()` in `view/main.gd` reads both files and restarts. A file with errors keeps the old data, and its errors stay on screen. The panel's `test_a_broken_file_shows_the_error_and_no_rows` passes. Nobody pressed F5 with a broken file in the running game |
| 6 | F1 shows every hitbox and hurtbox (blue intangible, green invincible); F2 pauses, "." steps | Yes | My 16 hitbox renders are the real game view with F1 on, and the 2-player recording ran with F1 on. Blue and green: code (`_draw_over`). F2 and ".": code |
| 7 | `docs/HOW_TO_TWEAK.md` says what each number does | Yes | I checked it against the code: keys, command-line words, files, units, error messages and the fsmash example. I fixed the keyboard section (section 2) |
| 8 | The key hint on screen at the start and while paused | Yes | Recording: the hint shows for the first 10 s, then goes. Code: `hud.hint = paused or _ticks < HINT_FRAMES` (600) |
| 9 | Three Js land all three jabs; Jump + J hits a standing fighter; hold U for a charged smash | Yes, by test | `test_jab_combo_connects_at_every_range` (J held) and `test_even_jab_taps_and_the_hitlag` (three taps work 11 to 25 frames apart; question 11). Also `test_short_hop_aerials_hit_a_standing_fighter` and `test_smash_charge_holds_120_more_frames_then_releases` |
| 10 | An arrow at the screen edge while a fighter is off screen | Yes | Recording: a red arrow at the right edge just before the first KO, and a blue one at the top before Player 2's last KO. Code: `_arrow()` in `view/hud.gd` |
| 11 | CPU stand and shield modes (F6); a 3-Life match against the fighting CPU in 2 to 4 minutes | At walk 618: yes for 4 CPUs, no for 2 | F6 cycling: code. Stand mode: `test_stand_mode_does_nothing_on_stage`. Shield mode: code only. At walk 256 the 3-Life CPU matches ended at 2 min 14 s (2 players) and 2 min 28 s (4 players); replayed at 618 with the same seed, at 1 min 21 s (4 KOs) and 2 min 16 s (11 KOs). Nobody timed a human against the CPU |
| 12 | Right stick smashes; tap up jumps; F9 turns it off | Yes, by test and code | `test_right_stick_smash_comes_out_one_frame_later`, `test_the_bot_smashes_with_the_right_stick` and the stick-jump tests. F9 and its message: code. No pad here |
| 13 | Side by side with Ultimate | Not checked | Only the owner can do this |
| - | All tests pass, including the 46 | Yes | Section 1 |

**Track E's check list (MVP §11):**

| Check | Works? | How we know |
|---|---|---|
| Open the panel with F4 during a match | Yes | Track E, in the real game |
| Halve Gravity and see floaty jumps at once | Yes | Track E saw `gravity` 23 in the game at once; the panel's change test |
| Reset | Yes | `test_reset_all_puts_every_value_back_to_its_default` |
| Save, close, reopen: the value is kept | Only on a copy | Track E did it on a copy of the file. `test_save_writes_only_the_values_and_keeps_everything_else` also checks what Save writes. Not done on the real file |
| Play with the panel open, and no key moves a slider | Yes | Track E pressed 80 frames of game keys (WASD, arrows, Space, Tab, J, L, U, Numpad 0); `test_every_control_is_mouse_only` |

`play.cmd` starts the game (checked above). If Godot is missing, it says how to install it.

## 4. The play-test recordings

I recorded two CPU matches from the real game (`--write-movie`, 60 fps): 3 Lives, seed 12345, every CPU fighting. Then I replayed each one headless with the same seed and logged every hit, KO and state change, so the numbers below are exact.

These recordings are from `walk_speed` 256, before the owner took the slow walk back. Replayed headless at 618 with the same seed and Lives: 2 players, Player 1 wins at frame 4,857 (1 min 21 s) after 4 KOs; 4 players, Player 4 wins at frame 8,149 (2 min 16 s) after 11 KOs (the walk-618 check, about 20:00). The KO lists and hit counts below are the 256 matches'.

- **2 players, F1 on** (8,400 frames). Player 2 wins at frame 8,033 (2 min 14 s). The banner says "PLAYER 2 WINS - press Enter", and Player 1's meter says OUT. There were 5 KOs, each after a launch:
  - Player 1 off the right (P2's fsmash at 110 %);
  - Player 2 off the top (P1's usmash at 167 %);
  - Player 1 off the top (usmash, 144 %);
  - Player 2 off the top (usmash, 163 %);
  - Player 1 off the left (fsmash, 166 %).

  Attacks that landed, with hit counts: jab1 27, jab2 18, jab3 18, fair 17, bair 10, ftilt 5, nair 5, usmash 4, utilt 3, fsmash 3, dtilt 2, uair 1.
- **4 players, F1 off** (9,200 frames). Player 3 wins at frame 8,874 (2 min 28 s). There were 11 KOs:
  - 6 off the top, all by usmash, at 124 to 172 %;
  - 2 off the left, by bair, at 171 and 185 %;
  - 3 off the bottom. I traced all three. Each time the fighter had already used his double jump near the edge, then a hit sent him off the stage and he fell short of the ledge. These are real edge-guards, not bugs; there are no recovery specials until wave 2.

  Attacks that landed: jab1 59, fair 54, jab2 41, jab3 38, bair 24, nair 16, ftilt 15, usmash 11, utilt 8, dtilt 7, uair 2.
- **Seen in both:** attacks and hit sparks, launches and tumbles, lying and getting up, and shield bubbles in the player's colour, with rings on shield hits. Also ledge hangs and climbs, respawn platforms coming down, % meters going red, Lives icons counting down, off-screen arrows, and the white flash on launches of 160 or more.
- **Nothing stuck or jittering.** No fighter stayed in one state for over 600 frames, except OUT. Lying lasts 220 frames by design. No fighter changed state more than 8 times in any 30 frames.
- **Fixed:** the CPU killing itself at the edges (section 2). After the fix, no KO in either match is a self-destruct.

**Files in `art/previews/mvp/`:**

| File | What it shows |
|---|---|
| `still_hit.png` | 4 players: P1's back air launches P3 at 185 % |
| `still_shield.png` | 4 players: P1's shield, in his red, takes a hit (the ring) |
| `still_overlay.png` | 2 players with F1 on: P2's up smash (red hitboxes) has just launched P1 at 144 % |
| `still_winner.png` | "PLAYER 3 WINS - press Enter", with the other three meters showing OUT |
| `ko.gif` | That back air sends P3 off the left: the KO burst, then the fight going on. It uses the top-left quarter of the screen and every second frame, scaled 2x with nearest neighbour, about 1 s |
| `hitboxes.png` | The sheet from section 5 |

## 5. Hitboxes against the 3D art

All 15 attacks have 3D frames in `art/frames/gladiator/`. For each one I ran the real game view with F1 on, put a fighter into the attack at its first active frame and saved the screen. dsmash got two shots: the front hit on frame 8 and the back hit on frame 16. The result is `art/previews/mvp/hitboxes.png`.

Then I found the blade's pixels in each frame by the palette's steel colours. For each hitbox I measured, in world px, how far its circle's edge is from the nearest blade pixel. Positions are world px from the feet, with x forward and y up as negative (1 world px = 2 screen px). I moved no hitbox: the data wins and the art follows it (MVP §12.1, PLAN §2.4).

| Move (frame) | Where the blade is | Hitboxes | Verdict | D.6 item 3 said (the old drawn art) |
|---|---|---|---|---|
| jab1 (4) | Forward at chest height, tip near (22, −20) | (12, −24), (22, −24) | On | |
| jab2 (4) | Low in front, x −2 to 6, y −27 to −8 | (9, −24) on it; (20, −24) r 8 | Outer box misses by 7 px; it sits on the shield | Sword behind the body. Now in front, but too low for the outer box |
| jab3 (5) | Forward and up, x 14 to 22, y −32 to −29 | (10, −24), (25, −24) | On | Sword rose to 32 to 44 up: now fine |
| ftilt (8) | Forward, from the waist down, tip near (25, −13) | (27, −22) r 8, (13, −22) | Sweetspot misses by 0.1 px: the tip is drawn about 9 px below the boxes | |
| utilt (6) | Up and forward over the head, x −4 to 11, y −43 to −32 | (4, −46) on it; (14, −32) r 8 | Second box misses by 2 px | Arc, boxes still |
| dtilt (6) | Low and forward, tip near (17.5, −8) | (13, −6) on it; (26, −5) r 7 | Outer box 2 px past the tip | 14 px past the tip: much better now |
| dash_attack (8) | Behind him, x −4.5 to −2: the frame is a shield charge | (18, −20) r 10 | Misses by 11 px; the box is on the shield | Sword at x 24 to 35: now wrong the other way |
| fsmash (14) | Forward and down, tip near (26, −13.5) | (30, −22) r 9, (15, −22) | On; the tip is just inside the sweetspot | Chop down to 3 up, tip short of the sweetspot: on now |
| usmash (11) | Straight up, x −7 to 3, y −49 to −34.5 | (5, −46) on it; (16, −28) r 9 | Second box misses by 14 px; it sits on the shield | Sword behind him: the sweetspot is on now |
| dsmash front (8) | Low and forward, tip near (14, −6.5) | (22, −6) r 9 | On (the tip is inside the circle) | |
| dsmash back (16) | Low behind, x −21.5 to −15 | (−22, −6) r 9 | On | Sword 6 px further back: now fine |
| nair (5) | Close to the body, x 0 to 12, y −31.5 to −18.5 | (0, −20) r 16 | On | Arc, box still |
| fair (7) | Forward at mid body, tip near (12, −20) | (11, −22) on it; (24, −16) r 12 | Outer box 0.6 px past the tip | |
| bair (8) | Straight back at head height, x −19 to −1.5, y −36.5 to −31 | (−24, −15) r 12, (−11, −22) r 9 | Sweetspot misses by 9 px, the inner box by 1 px: the blade is 10 to 20 px higher | 12 to 15 px higher: still wrong |
| uair (6) | Up and forward over the head | (2, −48) r 11 | On | |
| dair (12) | Pointing down, just behind the centre line (x −5 to −2.5), lowest point 11 px up | Spike (4, 6) r 9; (4, −2) r 9 | Spike misses by 10 px, the other box by 3 px | Tip 2 px up: now worse |

## 6. Questions for the owner

**The eight decisions that are yours.** They are open, and I changed no number for any of them:

1. **fsmash is punishable on hit at 0 to 5 %.** Accept it, or raise its `bkb`. `test_no_ground_attack_is_punishable_on_hit` skips fsmash at 0 and 5 % until you decide.
2. **The grounded dair's spike (id 0)** leaves the victim 0 to 4 free frames at 45 to 65 %. No test is waiting on it.
3. **jab1's length: 18 or 20 frames.** Its FAF 19 is not Ultimate's, on purpose, until you pick. `test_every_move_agrees_with_timings_json` pins 18.
4. **Option A or B for per-fighter numbers** (MVP §1.3). No test is waiting on it.
5. **Neutral getup, or a shorter lying state.** Today a fighter lies 220 frames, then gets up by himself (`test_lying_lasts_220_frames_then_gets_up`).
6. **Parry in wave 1, or not.** No test is waiting on it.
7. **The pad layout.** No test is waiting on it.
8. **Ledge KOs at about 71 %.** The levers are `launch_rate` and the blast lines; decide after playing. `test_forward_smash_kos_between_90_and_140_at_centre_stage` checks centre stage only.

**The art against the hitboxes** (section 5). The art should follow the data, unless you move a box:

9. These are clear misses:
   - **dash_attack:** the art is a shield charge; the box is where a sword thrust would be.
   - **bair:** the blade is drawn 10 to 20 px higher than both boxes.
   - **dair:** the blade points down beside the body; the spike is under the feet, 10 px from it.
   - **jab2:** the blade is low; the outer box sits on the shield.
   - **usmash's second box:** it sits on the shield.

   Redraw these frames, or move the boxes within §10's bands?
10. Near misses of 2 px or less (ftilt's tip, utilt, dtilt, fair): leave them?

**From the review fix and the tracks:**

11. **Three even J taps** land the combo only 11 to 25 frames apart on a hit (#9). The options:
    - keep Ultimate's plain buffer;
    - keep an early press until `next_from`;
    - stop presses ageing in the fighter's own hitlag.

    `test_even_jab_taps_and_the_hitlag` pins today's rule.
12. **The up smash out of jumpsquat** (#11). With W held, J a frame or two after Space gives a grounded up smash, not a short-hop up air. Keep Ultimate's rule, or add the `y_age` gate?
13. **#7's open case.** A stick held from the air into a landing, with Shield held, still rolls. It was left because §10's test (b) wants a held flick to dodge.
14. **The fast fall after any hit.** Every hit sets the ledge lockout (`ledge_cooldown`). The fast-fall rule reads that lockout as "just after a ledge drop", so for 30 frames after any hit a fast fall needs the harder flick (MVP §4.7.6). Keep it, or give the ledge drop its own timer? **Answered 2026-12-08:** its own timer, `ledge_drop` (the Fable audit's L1; the owner's "Yes, fix them", relayed by the supervisor session).
15. **No jab lock.** jab1 to jab3, ftilt, utilt, fsmash and usmash pass over a lying fighter: the Lie hurtbox's top is 12 px up, and the jabs' lowest point is 16 px up. Ultimate has jab locks. Lower the jabs' boxes, raise the Lie capsule, or accept it (MVP §12.1)?
16. **Telling four players apart.** All four are the same Gladiator; only a thin bar under the feet and the shield bubble show the player's colour. Add a tint or an outline per player?
17. **A Fable re-review of `core/`** once Fable is back? This is question 2 in `docs/handoff/coordination.md`.

## 7. Every edit to `docs/MVP.md` during the build

**By the review fixer (17), as he reported them.** The line numbers are from his file; his backup is `MVP.before.md` in the session's scratchpad.

1. §2.3, line 254: spending an axis also empties that axis's dodge-flick slots (§4.5). (#7/#4)
2. §2.3 jab paragraph, line 314: replaces "J, J, J and holding J both give the whole combo". Holding or mashing gives the combo. Three even taps give it when they are 11 to 25 frames apart on a hit, or 9 to 18 on a whiff, with the reason. It is Ultimate's plain buffer; see §12.1. (#9)
3. §2.3 keyboard table, five rows (#9, #15, #13, #11, #12, #14):
   - jab combo (line 347);
   - side tilt (line 348): Shift first;
   - aerials (line 352): U only after take-off;
   - short hop (line 353): Space and J on the same frame; with W held, J after Space gives the up smash;
   - air dodge (line 358): the direction first.
4. §2.3 "What a keyboard player should know", lines 367 to 369: three new bullets (Shift first; short hops; air dodge, direction first). (#15, #11, #12, #14)
5. §2.4 dodge flick, line 376: the flick waits unless another rule spends that axis first, so the dash's own flick never rolls out of the run's shield. (#7/#4)
6. §4.3 "Other rules", line 1055: a fighter already inside the main platform goes up onto its top and keeps his launch (our pick). (#8)
7. §4.4 Standing, line 1087: TURN locks walk, dash, turn and the rolls until the step it ends on. (#5)
8. §4.5, line 1105: `_use_flick` spends the axis (`AGE_CAP`, plus `NO_PRESS` in its slots), so one flick gives one action. (#7/#4)
9. §4.6 step 6, line 1142: a fighter who started the step inside goes up onto the top and keeps `kb_speed`. (#8)
10. §6.6 hitlag bullet, line 1739: the break's freeze has no SDI; `break_shield()` sets `sdi_wait = −1` (our pick). (#10)
11. §6.6 rebound, line 1745: ties go by record order. The lower target gets the rebound and the lower attacker the push; the record before a break gives a rebound, and the breaking record gives none. (#1)
12. §8.7, line 2252: the `c_dir` comment says values 5 to 7 read as `C_NONE`. (#3)
13. §12.1, new row at line 2714: the even J taps, with the owner's three options and the test that pins today's rule. (#9)
14. §12.1 keyboard row, line 2759: adds the Shift-first and air-dodge order cases. (#14, #15)
15. §12.1, new row at line 2760: with W held, J after Space gives a grounded up smash; the owner chooses. (#11)
16. §13, line 2829: a flick is spent by `AGE_CAP` plus `NO_PRESS` in that axis's slots. (#7/#4)
17. §13 mirror list, line 2851: adds the shield-record ties, and says why the push-out's centre-line test now mirrors. (#1, #8)

**By me (43).** These settle every spec problem the tracks reported. The line numbers are from today's file; my backup is `MVP.before_integrator.md` in my scratchpad. Each item says whose report it answers. "A movement", "A attacks" and "A shield" are Track A's steps 2, 3 and 4, with the number of the item in that report.

18. §2.3, line 256 (A attacks #6): the diagonal rule holds for every up and down smash flick, including the up smash out of DASH, RUN, SKID and RUN_TURN.
19. §2.3, line 285, DASH row 2 (A attacks #7): "the press waits" adds "and the flick is not spent".
20. §2.3, line 299, RUN row 3 (A attacks #7): the same.
21. §2.4, line 379 (A shield #5): while shielding, the left stick only tilts the shield (no dodge flick, no tap jump). The right stick's dodges and the up-smash flick still work. The lock holds only while shielding.
22. §2.4, line 380 (A shield #11): on the shield's first step only the holding runs (tilt, traction, drain, the break test). The out-of-shield options start on the next step.
23. §2.4, line 382 (A shield #6): the right stick's dodges need Shield held too, and, like every Smash press, `moves`.
24. §2.4, line 384 (A shield #12): out-of-shield rule 4 (another Attack press) wins its step: no jump or drop that step, but the shield still tilts and drains.
25. §2.4, line 388 (A shield #3, #4, #15): the dash's forward roll uses up the waiting dash flick. In `state_frame` 0 to 4, with Shield held and a back flick waiting, the back roll wins. Shield on the dash's first step gives the standing rule's roll.
26. §2.5, line 422 (Track E #7): the command-line words `cpu=`, `players=`, `lives=`, `seed=` and `overlay=`, with an example.
27. §3.3, line 622 (Track B; Track E #2): a value need not sit on the slider's step grid; 15 defaults and 10 maxima are Ultimate's exact numbers between steps. Says how the panel shows, steps and resets them.
28. §4.2, line 1011 (A attacks #10): the step on which a hitstun cancel starts an aerial also drifts.
29. §4.4, line 1075 (A shield #2): in RUN_TURN, "back" is against the new facing.
30. §4.7.1, line 1163 (A movement #2): the ground order is each state's own list in §4.4.
31. §4.7.2, line 1179 (A movement #6): crouch is not open during TURN; IDLE's rule crouches on the step the turn ends.
32. §4.7.3, line 1206 (A shield #16): TURN_DASH allows the dash rolls, by its own `state_frame`.
33. §4.7.5, line 1244 (A movement #3): a walk stopped at an edge teeters only if it was moving the way it faces; otherwise it stays in WALK with `vx` 0.
34. §4.7.6, line 1272 (A attacks #12): every hit also sets `ledge_cooldown`, so for 30 frames after any hit a fast fall needs the harder flick. Built as written; this is question 14, now answered (the drop has its own timer).
35. §4.7.8, line 1324 (A movement #11): `getup_decay` and `ledge_wait` clamp the grab count with `clampi(ledge_grabs, 1, 4) - 1`, not `mini(...) - 1`, which would read index −1.
36. §4.7.9, line 1352 (A movement #12): the 60 in the respawn formula has no name; the code writes it as a number.
37. §6.6, line 1766 (A shield #10, #13): records applied before a break stay. A break from holding starts its flight on the same step, so its SHIELD_BREAK is one frame shorter.
38. §6.6, line 1798 (A shield #9): a neutral air dodge keeps a fast fall, or a full hop's boost, that is already running. What it stops is a new fast fall.
39. §6.6, line 1820 (A attacks #4): the lock rule says "when it does not tumble" (§6.5's formula), as §6.3 does.
40. §6.6, line 1820 (A attacks #5): `kb_angle = 0 if c > 0 else 18000`; at `c` = 0 the angle is never read.
41. §6.7, line 1854 (A attacks #9): the SDI push's 89 line uses the raw stick, before the dead zone.
42. §6.7, line 1854 (A attacks #9): "points a way" uses the stick after the dead zone.
43. §7, line 1942 (A shield #7): every blocked record counts in `guard_hits`.
44. §7, line 1965 (A attacks #8): `fly_f` is not one of the fields that may keep an old value; it is set to 0 when a TUMBLE lands.
45. §8.2, line 2021 (A attacks #3): the hit event's `angle` is from before §6.3's ground cases, so a grounded tumbling spike shows 27000, not 9000. Its `hitlag` is the victim's freeze for this record.
46. §8.2, line 2023 (A shield #8): where a `shield_break` event's `x` and `y` are: for a break by a hit, the touch point; for a break by holding, the centre of `shield_circle()`.
47. §8.6, line 2145 (Track D): AIR's animations are timed from when each began, because a double jump does not restart `state_frame`.
48. §8.6, line 2173 (Track D): BREAK_DOWN shows the knockdown's whole strip stretched over its first 25 frames, then holds it.
49. §9, line 2302 (Track D): the CPU starts in OFF only with a second gamepad and no `cpu=` word. F6 cycles every CPU at once. In OFF, fighters 3 and 4 without a gamepad stand still.
50. §9, line 2331, rule 13 (mine, from the recordings): an aerial needs 64 px of room to the main platform's edge on the target's side (`AERIAL_ROOM`).
51. §9, line 2334, rule 16 (mine): the same for the short-hop `fair`.
52. §10, line 2477 (A shield #1): the roll test starts at least 100 px from both edges, at 240 px. Exactly 100 from both is impossible on the 300 px floor.
53. §10, line 2482 (A shield #14): the neutral air dodge's ledge case has its own spot, (80, 93) px.
54. §10, line 2496 (A attacks, the Lie hurtbox): the jab-lock test uses a fixture copy with the jab hitboxes at y −6.
55. §10, line 2497 (A attacks, the Lie hurtbox): the flat fsmash test does the same.
56. §11, line 2674 (Track D): the shake sizes are world px.
57. §11, line 2680 (Track E #8): Track E's files include the new `play.cmd`.
58. §11, line 2688 (Track E #3): the panel's Reload re-reads the labels, ranges and groups, and shows the game's current values. Only F5 reads the file's values.
59. §12.1, line 2766 (mine, from Track A's attacks step): new row, "No jab lock with the shipped moves" (question 15).
60. §12.1, line 2767 (mine): new row, the CPU's aerials near an edge, and the fix.

**Reports that needed no edit:**

- Track A's other notes (movement #1, #4, #5, #7 to #10 and #13; attacks #1, #2, #11, #13 and #14): what they asked for is built, or the text already says it.
- Track D's `RESPAWN_WAIT` note is fixed in the code (120). The match end of §5 step 1 is built, so the view's neutral inputs after a win are harmless.
- Track E's loader line numbers were a code fix (section 2). Its other notes needed no edit.

## 8. What is weak or missing

- **Not checked by hand:** real gamepads, the keyboard played by a person, the number pad, F5 with a broken file in the running game, the panel's Save on the real file, a human against the CPU, and the side-by-side with Ultimate.
- **The 3D set is not complete.** It has 37 animations, and `knockdown`, `getup`, `shield_break` and `teeter` are missing. So are `turn`, `dash`, `turn_dash`, `turn_run`, `ledge_jump` and the slower walks. For these the view shows the paper doll, or a stand-in such as `run` for `dash`. The redrawn 3D walk (20 drawings, "ground" 2.0) landed during the build, so at full walk speed it shows one drawing a game frame with planted feet; nothing in the view had to change for it. After the build the owner took the slow walk back ("bring the old speed back"): `walk_speed` is 618 again and the walk strip is fa66403's ("ground" 4.83), again one drawing a game frame at full speed.
- **The art misses five hitboxes clearly** (section 5).
- **The CPU is a sparring partner.** It never DIs, rolls or air-dodges, and it shields little. It never uses `dash_attack`, `dsmash` or `dair`, and it spends its double jump near edges. Its KOs come late: up smashes at 124 to 172 %, back airs at 171 and 185 %. The §14 KO bands are checked at centre stage by the tests.
- **The four players look the same,** apart from a thin colour bar and the shield's colour.
- **The tuning panel covers the right 300 px** of the screen when open, including part of the HUD.

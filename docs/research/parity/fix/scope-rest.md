# Fix: scope and the rest (MVP §1, §9, §11, §12, §13, §14; match flow: KO, respawn, winner, HUD, shake)

Proposer: scope-rest. Written 2026-12-08 for the editor who applies every part's file to `docs/MVP.md`.

**Sources.** Research files in `docs/research/parity/`, written [01] to [09] (01 controls, 02 hit maths, 03 shield and dodges, 04 grabs, 05 knockdown and tech, 06 ledge, 07 movement, 08 match and camera, 09 boxes and clanks), [MH] `melee_hits.md`, [ME] `melee_engine.md`. The other parts' files in `docs/research/parity/fix/`: controls, hits, defence, boxes-data, movement-ledge. **Confidence** as in the research: SURE, LIKELY, UNSURE. **unverified** = no Ultimate value or rule found: a tunable starting value or our pick, listed under "Still unverified". **ours** = a project rule, not Ultimate's.

**One merge point.** The other parts each sent lines for §1, §9, §11, §12, §13 and §14 (their B sections). Part A below already holds all of them, merged and made consistent. **Apply those sections from this file only.** Where two parts disagree, part D says so and says which one A follows.

**What changes, in one paragraph.** Wave 1 becomes Ultimate's game for every state it has: all of the hit maths, a missed tech with its forced getup, the full shield and dodge rules, Ultimate's controls, movement, ledges and respawn, the hitbox sweep and three hurtbox capsules, invincibility, the top blast line and the end of the match. Everything else is one line in §1.2, "wave 2, docs/PARITY.md". The match now ends at the last KO: `step()` only counts frames after it, and a KO always takes a Life. Nine old tests change, all in `tests/core/test_movement.gd`, all for the movement part's rules; nothing in the match flow changes an old test. The CPU walks at 80, smashes with the right stick, and never DIs, SDIs or mashes. Several §14 numbers move. The biggest worries: a fighter can lie 220 frames after a missed tech, and a low-% `fsmash` may be punishable on hit.

---

## A. The subsections I own

Each block replaces the old subsection whole. The four-backtick fences are only for this file; paste what is inside them.

### A.1 §1.1 In (new text)

````markdown
### 1.1 In

Wave 1 is Ultimate's game, rule for rule, for everything listed here (PLAN §3; the research is in `docs/research/parity/`). What waits for wave 2 is in §1.2. What changes in the code that is already built is in §1.3.

- One fighter for every player: the Gladiator, weapon class `short_sword`, with numbers inside Ultimate's sword fighters' band (§3.2, §3.3).
- All 15 normal attacks, from data: `jab1`, `jab2`, `jab3`, `ftilt`, `utilt`, `dtilt`, `dash_attack`, `fsmash`, `usmash`, `dsmash` (with charge), `nair`, `fair`, `bair`, `uair`, `dair` (with landing lag and auto-cancel).
- Ultimate's controls (§2): its gamepad layout (shield on the triggers, grab on the bumpers; grab does nothing until wave 2). Smash attacks by Ultimate's flick rule and Ultimate's right stick; on a keyboard the Smash key works as the right stick (§2.3). Stick jump on for gamepads (F9 turns it off), the short hop by two jump buttons, every stick action at Ultimate's threshold and window, and the hold buffer.
- Movement, ledges and respawn by Ultimate's rules (§4.7): the walk by the stick, the standing turn, the dash and the dash back, the run, the skid and the run turnaround; crouch, teeter, and which states stop at an edge; the jump's sideways speed, drift, the fast fall, falling through thin platforms, light and heavy landings; the ledge grab, the regrab timings and the getup decay, the lockouts, the hang timeout and the tap-up ledge jump; the respawn platform and the invincibility after it.
- All of Ultimate's hit maths (§5, §6): damage with stale moves and the fresh bonus, the 1v1 ×1.2 and the short-hop ×0.85; knockback with rage, crouch cancel and the cap; the launch with its decay, the tumble speed-up (balloon knockback), the gravity boost and the caps; knockback stacking; hitlag for both fighters with the player-count factor; hitstun, tumble and the hitstun cancel; floor, wall and ceiling bounces, grounded meteors and ground slides; DI, LSI and SDI; the Sakurai angle, angle 0 at high knockback, and the angle flipper.
- Hit detection (§5): the hitbox sweep between frames, glancing blows, intangible and invincible targets, the shield bubble tested before the body, and three hurtbox capsules (body, legs, head) in three postures, the stand-in for Ultimate's per-part hurtboxes (§5 says why).
- A missed tech (§6.6): the 25-frame bound, lying (he can be hit, at most 2 locks), and the neutral getup that comes by itself after 220 frames.
- Shield (§2.4, §6.6): hold, 50 HP, drain, regrowth after a 10-frame wait, a bubble that shrinks and can be poked through, tilt and lock, shield damage, shieldstun and its cancel after 10 blocked hits, pushback on both fighters, the 11-frame drop, jump and up smash out of shield (both also cut the drop short), and the whole break chain (flight, knockdown, dizzy with mashing, wake-up).
- Dodges: forward and back roll, the spot dodge and its attack cancel, the neutral and the directional air dodge with its waveland and its ledge grab, and dodge staling.
- KO at the blast lines (the top one only for a fast upward launch), 3 Lives, the match ending at the last KO, a draw, restart.
- A simple CPU opponent that is also the training dummy (stand still, hold shield, or fight: §9).
- HUD: each player's % with one decimal (to 999.0), turning from white through red to maroon as in Ultimate; the Lives (one icon and ×N above 5); an arrow at the screen edge for a fighter who is off screen but not yet KO'd; and a key hint (§2.5). Hit sparks, and screen shake and flash at Ultimate's thresholds, drawn by code.
- Tuning from two data files with a reload key, and an in-game tuning panel.
- A debug overlay that shows hitboxes and hurtboxes (blue = intangible, green = invincible: Ultimate's training colours).
````

### A.2 §1.2 Out (new text)

````markdown
### 1.2 Out (later)

**Wave 2** is the next parity pass. Each "wave 2" line below is also a line in `docs/PARITY.md`, which tracks it until it is built. The number in brackets is the research file that holds the rule.

| Left out | PLAN milestone |
|---|---|
| Grabs: standing, dash, pivot and boost grabs, the shield grab (4 frames later after shieldstun), and the attacker who cannot grab the shield he just hit [04] | wave 2, docs/PARITY.md |
| Pummel, throws (the thrower is invincible), grab release, the mash, the 60-frame grab immunity, grab against grab (1 % each), the extra 3 %, the held victim's 10 % of armour [04] | wave 2, docs/PARITY.md (M4: the Gladiator's own) |
| The grab inputs: Grab = Shield + Attack together, Attack in the shield = shield grab, a grab press that continues a jab, the run-turnaround grab as a 1-frame attack [01] | wave 2, docs/PARITY.md |
| Parry: its pushback, hitlag and drop cancel, and its longer buffer (`just_shield_precede_extension` 20, UNSURE) [03, 01] | wave 2, docs/PARITY.md |
| Up special out of shield and out of the shield drop [03] | wave 2, docs/PARITY.md |
| Projectile shieldstun (×0.29), extra shield damage, unblockable hitboxes, and hits that leave the target dizzy [03, 09] | wave 2, docs/PARITY.md |
| A shield-break flight that is not intangible in the last 5 s of a timed match [03] | wave 2, docs/PARITY.md |
| Teching: in place, tech rolls, wall and ceiling techs, the wall-jump tech, an air dodge that becomes a tech [05] | wave 2, docs/PARITY.md |
| Getup options while lying: the neutral getup by input, getup rolls, getup attacks; lying face up or face down [05]. Wave 1 has only the forced getup after 220 frames | wave 2, docs/PARITY.md |
| Reeling: a looks-only tumble, 30 % of the time from 100 % (needs `sim.rng`) [02] | wave 2, docs/PARITY.md |
| Ledge attack (Attack or Special on the ledge: 55 frames, intangible to the end of its hitbox, 9 %, 45°, BKB 90, KBG 20, does not clank) [06] | wave 2, docs/PARITY.md |
| Footstool jump; wall jump and wall cling [06, 07] | wave 2, docs/PARITY.md |
| Crawl (22 of 83 fighters; no sword class so far) [07] | wave 2, docs/PARITY.md |
| Double traction (braking ×2 above some speed, in some states) [07] | wave 2, docs/PARITY.md |
| The 2 frames after a platform drop that still allow a down smash and a jump [07] | wave 2, docs/PARITY.md |
| The back-jump animation (stick back past 16 at take-off) [07] | wave 2, docs/PARITY.md |
| A run's minimum time before a run turnaround [07] | wave 2, docs/PARITY.md |
| Specials (neutral, side, up, down) and their inputs; up special out of the dash, the shield and the jumpsquat; smash-input side specials (7, 8 or 9 frames by stick sensitivity) [01, 07] | wave 2, docs/PARITY.md (M4: the default Leap, M6: the 4 ability slots) |
| Specials' movement: special fall with its landing lag and drift cap, turnaround and reverse specials, the edge cancel that a few specials have [07] | wave 2, docs/PARITY.md |
| Projectiles, reflectors, absorbers, counters; the projectile hit rules (no player-count hitlag factor, ASDI) and the projectile flags on hitboxes [02, 07, 09] | wave 2, docs/PARITY.md |
| Up smash out of jumpsquat (Attack with the stick up, no flick needed) [01] | wave 2, docs/PARITY.md |
| Three taunts by D-pad direction (up, side, down) [01] | wave 2, docs/PARITY.md |
| The A+B smash option; the right stick in tilt mode or special mode, and its 10-frame lockout [01] | wave 2, docs/PARITY.md |
| Angled side tilt and side smash (stick past ±36, 0.28) [01] | wave 2, docs/PARITY.md |
| A short-hop aerial with Attack a frame before Jump (`attack_jump_mini_attack_enable_frame` 1; meaning unverified) [01] | wave 2, docs/PARITY.md |
| Per-player control layouts: remapping, stick jump and stick sensitivity per player, saved per profile (PLAN §3.6, §8.5) [01] | wave 2, docs/PARITY.md |
| Set knockback and set weight [02, 09] | wave 2, docs/PARITY.md |
| Autolink angles 362 to 368 (multi-hit moves that carry the target) [02, 09] | wave 2, docs/PARITY.md |
| Electric hits (hitlag ×1.5), flinchless hits (windboxes), trip chance, and ASDI with the hits that have it (electric, paralyze, crumple, autoshift) [02, 09] | wave 2, docs/PARITY.md |
| Armour and heavy armour, with Ultimate's damage and knockback thresholds [02, 09] | wave 2, docs/PARITY.md |
| Multi-hit moves: rehit rates, part groups, per-hitbox hitstun, SDI and shieldstun multipliers, SDI ×1.15 after every 5 hits in a row [02, 09] | wave 2, docs/PARITY.md |
| Ground and air masks on hitboxes (and the bit that lets a hitbox miss a lying fighter); hurtbox-part masks [09] | wave 2, docs/PARITY.md |
| Attack height, and the flinch animation it picks [09] | wave 2, docs/PARITY.md |
| Intangibility or invincibility on single parts inside a move (an intangible head in an up tilt) [09] | wave 2, docs/PARITY.md |
| Exact hurtbox sizes per warrior, hurtboxes that follow the animation, and hitboxes that follow the weapon frame by frame (bone positions, PLAN §12.4) [09] | wave 2, docs/PARITY.md |
| Glancing-blow sparks and sound [09] | wave 2, docs/PARITY.md |
| Clanks and rebounds: ground attacks whose hitboxes meet, aerials against projectiles, transcendent and trample hitboxes [09]. Until then they trade (§1.3) | wave 2, docs/PARITY.md |
| The 20-frame stop against a wall or ceiling for a slow tumble, and the real rule for the 2 to 20 frame bounce hold [02, 05] | wave 2, docs/PARITY.md |
| `jab1` `len` 20, so its first free frame reaches the sword fighters' 20 (the owner decides: `timings.json` is frozen in the MVP) [boxes-data part] | wave 2, docs/PARITY.md |
| The match timer, time-out (most Lives wins, then Sudden Death), Time matches and their scoring [08] | wave 2, docs/PARITY.md |
| Sudden Death: only the tied players, 1 Life each at 300 %, the camera closing in [08]. Wave 1 calls a same-frame last KO a draw (§1.3) | wave 2, docs/PARITY.md |
| The camera that follows the fight (and points at a respawning fighter's platform), the magnifying glass and its damage (1 % a second, up to 150 %), the radar, the pause camera [08] | wave 2, docs/PARITY.md (M8: real stages). Wave 1: a fixed screen and edge arrows |
| The meteor blast line (a spike at 3 u a frame or more KOs about 25 u under the camera's edge) [02, 08] | wave 2, docs/PARITY.md |
| Finish Zoom on a game-winning hit, Special Zoom, star and screen KOs [08] | wave 2, docs/PARITY.md |
| KO credit and self-destructs (the last fighter to hit or grab you, cleared 3 minutes after you land) [08] | wave 2, docs/PARITY.md (Gold: M5) |
| The start countdown (3, 2, 1, GO!) and entrances; "GAME!"; the pause menu [08]. Wave 1 starts at once, as Training mode does | wave 2, docs/PARITY.md |
| HUD extras: the % smokes from 120 %, a KO'd fighter's meter bursts, the scorer's meter flares, the 1-on-1 stock pop-up [08] | wave 2, docs/PARITY.md |
| CPU levels and Ultimate's training-dummy behaviours (walk, jump, evade; DI and SDI none, a little, a lot) [08] | wave 2, docs/PARITY.md (a real bot: M5) |
| Hit zones that change damage (head ×1.2, legs ×0.85; PLAN §3.4) and armour plating. Ours, not Ultimate's: wave 1 records the part hit but changes no damage | M6 |
| Rollback netcode, online play, SyncTest | M3 |
| Gold, results screen, lobby, a real bot | M5 |
| Loot, relics, more weapon classes, the Armoury | M5 (thin loop), M6, M7 |
| More warriors, real stages, hazards | M5, M8, M9 |
| Move editor, replay files, training speeds | M2, M5, M10 |
| Sound and music. The MVP is silent: hits are carried by the freeze, the sparks and the shake | M4 (feel checklist, PLAN §3.7) |
| A key to set a fighter's % for testing | M2 (training mode). Until then: hit the standing dummy up to the % you want |

**Wave 1 must not block wave 2.**
- New states are only appended to `Fighter.State`.
- KNOCKDOWN keeps its down timer in `stun`, so the getup options plug into it.
- `invincible()` and §5's invincible-target branch will also protect a thrower.
- A clank pass will sit between "find hits" and "apply hits" (§5; [09]). Nothing in wave 1 depends on hits being applied straight after they are found.
- The `GRAB` and `SPECIAL` bits exist and are buffered.
- Every hit already records the hurtbox part it touched.
- `winner()` −2 is where Sudden Death will start.
- The `ko` event carries the player, so KO credit can be added to it.
````

### A.3 §1.3 Decisions (new text)

````markdown
### 1.3 Decisions that differ from the other docs

**(a) Decisions**

| Decision | Why |
|---|---|
| Wave 1 takes all of Ultimate's rules for the states it has. Everything else is wave 2: one line each in §1.2 and in `docs/PARITY.md` | The owner's rule (PLAN §3): combat parallels Ultimate, with no stand-ins |
| A value Ultimate's sources give (SURE or LIKELY in the research) is used as it is. A value or rule nobody found is a tunable starting value or our pick, marked `unverified` in §3.3 and listed under "Still unverified" | So every number is Ultimate's, or visibly waiting for Ultimate's |
| Per-fighter numbers sit inside Ultimate's sword fighters' band, marked P (our pick) in §3.3. Fall 1.58 u, fast fall 2.528 u, short hop 16.26 u, full hop and double jump 33.66 u. Gravity stays 0.087 u | PLAN §3. Today's fall, fast fall and heights are the reference fighter's (Mario), outside the band. Gravity is kept so the KO numbers of §3.2 stay. This is the movement-ledge part's option A; the owner picks A, or B (one sword fighter's whole set, gravity included) |
| Knockback in thousandths, % and damage in thousandths of a %, angles in hundredths of a degree, trig as the 91-entry ×10000 table read with straight steps between whole degrees (PLAN §12.2 says 16 fractional bits) | Exact, and Ultimate's 9.74° DI, the ×1.05 fresh bonus and the five-decimal stale factors fit |
| Move data is a flat list of hitboxes with `from` and `to` frames (PLAN §12.4 says windows) | The animations are already timed by `art/anims/timings.json`; windows add nothing yet |
| Hitlag is a counter on the fighter, not a state (COMBAT §3 lists it as a state) | The attacker must come back to the same frame of his attack |
| Input bits `SMASH` (right stick or Smash key), `JUMP_BOTH`, `TAP_JUMP` and a 3-bit right-stick direction (§8.7) | Ultimate's right stick, its two-jump-button short hop and its per-device stick jump. A keyboard maps onto them (§2.2) |
| The stick uses Ultimate's threshold and window per action, and a used flick is spent (COMBAT §4 and today's code: one flick, HARD 100 within 3, first frame at HARD) | Ultimate's own values ([01] §1.3). Built behaviour changes in `_read()`, the dash, the drop and the fast fall. No existing test changes for the thresholds: they push sticks from 0 to ±127 in one frame, past every threshold inside every window, and the slow push of `test_walk_speed_follows_the_stick` (40, 70, 95, 127) reaches 108 on its 4th frame, outside the dash's 2 |
| The buffer keeps a held button's press (COMBAT §0 and PLAN §3.6 said presses only; PLAN §3 asks for the hold buffer) | Ultimate's hold buffer ([01] §1.4). Built behaviour changes in `_read()`. No existing test changes: every held Jump in them is a press a jump has already used, and a used press is never pressed again |
| Button ages grow during hitlag | Ultimate ([01] §1.4, LIKELY). Nothing has hitlag today, so no test changes |
| Gamepad: Ultimate's Pro Controller layout (shield on the triggers, grab on the bumpers, Attack on the right face button), the right stick, stick jump on (today: shield on the bumpers, grab on the triggers, Attack on the bottom button) | Ultimate ([01] §1.1, §1.2). View only. No test reads `input_reader.gd` |
| No chord rule | Ultimate has none ([01] Part 2). PLAN §3 rules out stand-ins |
| Hurtboxes are three capsules per fighter (body, legs, head) in three postures (stand, crouch, lie). PLAN's art table says the hurtbox stays 14 × 40 | Ultimate gives every fighter several hurtboxes, each with a part and a status ([09]). Standing, ours fill the old 14 × 40 box with rounded corners. Their sizes are our pick: Ultimate's were not found |
| A hit's part is the first touched hurtbox in the order body, legs, head. PLAN §3.4 says the highest multiplier wins, head first | The capsules overlap, so head first would make most chest hits head hits. In wave 1 the part changes no damage |
| Tuning is not part of the saved state | It is fixed during a match online; live changes are a local debug tool |
| `dodged` holds 0, 1 or 2 (2 = an air dodge with a direction) | The sim must know which kind of air dodge is running, and nothing else stored it |
| `hitlag_scale` multiplies the finished hitlag (§6.5) | So 0 on the slider really means no freeze |
| The match ends at the last KO. Once `winner()` is not −1, `step()` only counts `frame` (§5 step 1). A KO always takes a Life (the first draft played on after the win and stopped taking Lives) | Ultimate: the last KO ends the match ([08] #35, SURE). The time from that KO to "GAME!" was not found, so the fight stops at once (unverified). `winner()` can never change after the banner is up, and no saved field is needed |
| When the last fighters lose their last Lives on the same frame, it is a draw: `winner()` −2 | Ultimate plays Sudden Death ([08] #11, SURE). It needs the camera closing in (wave 2, §1.2); −2 is where it will start |
| After a respawn the fighter is invincible, not intangible: a new field `invincibility` and `invincible()` (today the respawn uses intangibility, `invuln`) | Ultimate ([08] #18, #19; [09]; SURE). A hit on him connects and freezes the attacker, but does nothing to him (§5) |
| The top blast line KOs only a fighter launched upward faster than 2.4 u a frame (§5 step 8) | Ultimate's rule ([08] #20: the rule SURE, the number LIKELY). Anyone else may go above it and come back |
| Several hits on one target in one frame, and whether a new hit sets or keeps the hitlag, follow Melee | Ultimate's rules were not found ([MH], [ME]; unverified). Each is one place in §5 |

**(b) Built behaviour that changes.** Wave 1 changes the code that exists today wherever Ultimate does it differently. §4.7 gives the exact rules and §3.4 step 2 the exact test edits.

| Area | Built today | Wave 1 (Ultimate) | Source, confidence | Existing tests that change |
|---|---|---|---|---|
| Ground movement | Walk at full speed from a push of 90; instant turns; a dash that moves on frame 1 and restarts on any back flick; full run speed at any push; a run let go stops at once; the run turnaround turns at its end; crouch at 64, also out of a run; every ground state slides off every edge | The walk by the stick; the standing turn; a dash that stands still 1 frame, a dash back that stands still 3, in its windows; the skid; the run turnaround turning at once; crouch at 84, never out of a dash or run; teeter, and edges that stop most ground states | [07], [06] §1.5: SURE / LIKELY; turn and skid gates unverified | `test_dash_dance`, `test_run_turn_skids_then_runs_the_other_way`, `test_walk_speed_follows_the_stick` |
| Air movement and landings | The jump keeps the ground speed capped at air speed; drift above the stick's target is pulled back at full acceleration; a fast fall from the peak; holding down lands on thin platforms; every landing 2 frames | The jump's sideways speed formula; above the target only air friction slows; the fast fall only while falling, never in tumble, ended by an aerial; holding down falls through thin platforms; light 2 and heavy 4 landings | [07]: LIKELY; the jump formulas unverified | `test_jump_pressed_just_before_landing_comes_out_after_landing_lag` |
| Heights and fall speeds | Mario's: fall 1.5 u, fast fall 2.4 u, short hop 17.54 u, full hop 36.33 u | The sword fighters' band: 1.58 u, 2.528 u, 16.26 u, 33.66 u. Gravity kept | UFD, P (our pick) | `test_full_hop_is_about_two_body_heights`, `test_short_hop_when_jump_is_let_go_during_jumpsquat`, `test_one_air_jump_as_high_as_a_full_hop_then_no_more` |
| Ledges | Grab also at zero vertical speed, veto at 64; options from frame 19 on every grab; a hang timeout drops into AIR; the ledge jump is the double jump's; stick up climbs; climb and drop buffered from the grab; 28 frames after a trump | Grab only while moving down, veto at 84, a 2-frame snap; regrab timings 19 to 25 and the getup decay; a timeout tumbles; the ledge jump's own rise and push toward the stage, and a tap up as a ledge jump; climb and drop not buffered; 44 after a trump; 30 after every hit | [06]: SURE / LIKELY | `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit` |
| Respawn | Leave from frame 30, forced off at 300; then 120 to 60 frames of intangibility | 60 frames gone, the platform comes down for 60; leave from 120, forced off at 360; then 120 to 60 frames of invincibility | [08] #14 to #19: LIKELY (frames), SURE (invincible, the range); the curve unverified | `test_lives_respawn_and_out` |
| Top blast line | Anyone above it is KO'd | Only a fighter launched upward faster than 2.4 u a frame | [08] #20: SURE / LIKELY | none: nothing reaches it today, and no test tries |
| Stick, buffer, gamepad | One flick definition; presses only; today's pad layout | The rows of (a) above | [01] | none |

**Existing tests that change: these nine, all in `tests/core/test_movement.gd`, exactly as §3.4 step 2 lists them, and nothing else.** `test_full_hop_is_about_two_body_heights`, `test_short_hop_when_jump_is_let_go_during_jumpsquat`, `test_one_air_jump_as_high_as_a_full_hop_then_no_more`, `test_dash_dance`, `test_run_turn_skids_then_runs_the_other_way`, `test_walk_speed_follows_the_stick`, `test_jump_pressed_just_before_landing_comes_out_after_landing_lag`, `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit`, `test_lives_respawn_and_out`. Track A makes them in its movement step (§12.2 step 2). Every other existing test passes unedited. The hits, defence, controls and boxes-data rules change none of them, and nor does the match end: `test_rollback_load_and_resimulate_matches` still ends on `frame == 300`, because `frame` keeps counting after a match is over.

**(c) Where wave 1 stops short of Ultimate, and why**

- A fixed screen with edge arrows instead of the camera, the magnifying glass and the radar. So no magnifier damage, no Finish Zoom and no meteor blast line yet (wave 2).
- A same-frame double KO on the last Lives is a draw, not Sudden Death (wave 2).
- The fight stops on the frame of the last KO. Ultimate's time to "GAME!" was not found.
- The respawn descent is drawn by the view; the sim keeps the fighter on his respawn point.
- Lying ends only by the forced getup after 220 frames. Teching and the getup options are wave 2 (§12.1 calls this the biggest feel risk).
- Ground attacks that meet trade where Ultimate clanks. Clanks and rebounds are wave 2.
- Three capsules sized by us where Ultimate has hurtboxes on the skeleton. Their sizes are not published and our poses are not final (§5).
- Shields without grabs. The grab is Ultimate's answer to a shield; grabs are wave 2.
````

### A.4 §1.4 Done means (new text)

````markdown
### 1.4 Done means

The owner can do all of this without reading code:

1. Start the game and fight a CPU with the keyboard or a gamepad.
2. Plug in gamepads and play 2 to 4 players on one PC.
3. Use every attack, shield, roll, dodge and jump. See % and Lives. KO and be KO'd. See a winner. Restart.
4. Press F4, move a slider, and feel the change at once. Save it.
5. Edit a number in `content/moves/short_sword.json` or `content/tuning.json`, press F5, and see it in the game.
6. Press F1 and see every hitbox and hurtbox (blue = intangible, green = invincible). Press F2 and step frame by frame.
7. Read `docs/HOW_TO_TWEAK.md` and know what each number does.
8. Know the keys without opening a file: the key hint is on screen when the game starts and whenever it is paused (§2.5).
9. Press J three times next to the CPU and see all three jabs land. Press Jump and J together and see the aerial hit a standing fighter. Hold U, let go, and see a charged smash.
10. Always know where his fighter is: an arrow in the player's colour sits at the screen edge while that fighter is off screen.
11. Set the CPU to stand still or to hold its shield (F6) and practise on it; set it to fight and finish a 3-Life match in about 2 to 4 minutes.
12. On a gamepad, push the right stick and see a smash; tap up on the left stick and see a jump (F9 turns it off).
13. Play side by side with Ultimate (Mario or Marth, same controller, as COMBAT §7 describes): every difference he notices is either fixed or a line in §1.2.

The playtest numbers that say whether it is **fun** are in §14.

All tests pass, including the 46 that exist today (34 in `tests/core/`, which Track A keeps green at every step, and 12 in `tests/view/`, which are Track C's). Of those 46, only the nine §1.3 names are edited, and only as §3.4 step 2 says.
````

### A.5 §9 The CPU (new text)

````markdown
## 9. The CPU

It lives in `view/bot.gd`. It reads the sim and returns one packed input. It never writes to the sim and never uses the sim's `rng`.

```gdscript
class_name Bot
enum Mode { OFF, STAND, SHIELD, FIGHT }
static func think(sim: Sim, me: int, mode: int) -> int
```

- It is a **pure function**: the same sim state gives the same input. It keeps no memory.
- For "random" choices it uses a dice from the frame number. It changes every 16 frames:

  ```gdscript
  var h: int = (sim.frame / 16) * 73856093 + me * 19349663
  h = (h ^ (h >> 13)) & 0xFFFFF
  h = (h * 1274126177) & 0x7FFFFFFF
  var dice: int = (h ^ (h >> 16)) % 100
  ```

  The two mixing lines matter. Without them the dice only steps by 7 from one window to the next (63, 56, 49, 42, ...), and the CPU does the same thing five windows in a row, in the same order, for ever: shield for 80 frames, then jab, then tilt. With them a choice lasts 1.5 windows on average and the order does not repeat.
- It presses buttons only on **even** frames (`sim.frame % 2 == 0`) and lets go on odd ones, so every press is a tap and the hold buffer (§4.5) never keeps one alive. "Push the stick fresh" means: push only when `sim.frame % 8 < 4`. "Hold" means every frame.
- **Its smashes use the right stick:** `InputFrame.pack(InputFrame.SMASH, 0, 0, c)` with `c` = `C_LEFT`, `C_RIGHT` or `C_UP`, the left stick neutral. The smash comes out one frame after the press (§2.3). It never sets `TAP_JUMP` or `JUMP_BOTH`.
- **To run** the stick must go from neutral past 108 within 2 frames (§2.3). So "run toward" means: in DASH or RUN, hold the stick fully toward. In any other state, push it fresh (neutral on 4 frames of every 8). Holding a full stick out of a walk never starts a dash. In SKID a fresh push toward the target dashes again from `skid_dash_frame`, and a push away gives the run turnaround. A fresh push toward a target behind the CPU gives the 3-frame dash back; a walk push toward a target behind it turns it first (TURN, 8 frames), then walks.
- **Its stick values stay clear of Ultimate's thresholds** (§2.3): tilts at 60 or 80 (past 32, under the smashes' 91 and 102, under the crouch's 84); the walk at 80 (under the dash's 108 and under `teeter_stick` 95, so a walk never dashes and stops at an edge by itself); a drop as a fresh full push down (87 within 6).

Who the CPU plays: fighter 2 unless the mode is OFF; fighters 3 and 4 when they have no gamepad. It starts in FIGHT, or in OFF when a second gamepad is plugged in. F6 cycles OFF, STAND, SHIELD, FIGHT.

What each mode is for:

| Mode | Does | The owner uses it to |
|---|---|---|
| OFF | Nothing: a human plays that fighter | Play with a friend |
| STAND | Stands still, and comes back to the stage when launched | Practise combos, look at hitboxes, find the % a move KOs at |
| SHIELD | Holds its shield whenever it stands on the ground | Tune shield damage, pushback, the break and the dizzy time |
| FIGHT | Walks in, pokes, shields about a third of the attacks it sees, smashes from 80 %, punishes a broken shield, and pauses now and then | Play a match alone |

FIGHT is a sparring partner, not an opponent to beat the owner. It never rolls, spot dodges or air dodges, never charges a smash, never uses DI, SDI or LSI, never mashes, and never chases off stage. Ultimate's CPU levels and training-dummy behaviours are wave 2 (§1.2); a real bot is M5.

`target` = the nearest other fighter that is not OUT (sideways distance; a tie goes to the lower number). `dx`, `dy` = target minus me, in pixels. "Toward" = the sign of `dx`. Rules, first that fits:

| # | When | Input |
|---|---|---|
| 1 | Mode OFF, or I am OUT, or there is no target | Neutral |
| 2 | I am frozen (`hitlag > 0`), in HITSTUN or TUMBLE with `stun > 0`, or DIZZY | Neutral. So it never DIs or SDIs, never mashes out of the dizzy, and nothing it holds fires the moment it can act |
| 3 | RESPAWN | Stick toward centre stage (x 240; no respawn point is at 240). It leaves on the first frame it may (§4.7.9) |
| 4 | LEDGE_HANG | A fresh push toward the stage (climb). A push during the grab animation is not buffered (§4.7.8); the 4-in-8 fresh pushes find a frame after it within 8 frames |
| 5 | In the air, and off the main platform sideways or below its top | Stick fully toward centre stage, never down. Jump when falling with a jump left |
| 6 | TUMBLE with `stun` 0 | Jump if one is left, else stick fully toward centre stage. (Ultimate has no sideways-flick exit from tumble) |
| 7 | Mode STAND | Neutral. (So the dummy stands still but comes back when launched) |
| 8 | Mode SHIELD | On the ground: hold Shield, stick neutral. In the air: neutral. (After a break it goes through the whole break chain, then shields again) |
| 9 | On the ground, target is DIZZY, `abs(dx) <= 40`, `abs(dy) <= 30` | Smash with the right stick toward the target (`C_LEFT` or `C_RIGHT`), left stick neutral: `fsmash`, one frame after the press. A broken shield is punished |
| 10 | In IDLE, WALK, CROUCH, TURN, TEETER or RUN, target is attacking, `abs(dx) < 60`, `abs(dy) < 40`, dice < 35 | Hold Shield. (Not in DASH, where Shield rolls, nor in RUN_TURN, where it does nothing) |
| 11 | On the ground, target is above (`dy < −30`) and `abs(dx) < 30` | dice < 50: Smash with the right stick up (`C_UP`, `usmash`) if the target's % is 90.0 or more, else stick up at 80 + Attack (`utilt`). dice 50 or more: Jump, and while in JUMPSQUAT hold Jump on every frame. Held, it is a full hop (about 70 px): with an aerial's reach (about 34 px, rule 13) it reaches a fighter on any platform, the top one 96 px up included. A tapped Jump is a short hop (about 33 px): the CPU would hop under the platform for ever |
| 12 | On the ground, `abs(dx) <= 34`, `abs(dy) <= 30` | dice 0 to 34: Attack, stick neutral (jab; keeps pressing for the combo). 35 to 54: stick toward at 60 + Attack (`ftilt`). 55 to 64: stick down at 80 + Attack (`dtilt`). 65 to 84: if the target's % is 80.0 or more, Smash with the right stick toward the target (`fsmash`); else jab. **85 to 99: neutral. It waits.** This pause is the opening a new player needs; without it the CPU jabs on the first possible frame, for ever. If I face away from the target, the three attack bands all give the `ftilt` |
| 13 | In the air over the stage, `abs(dx) <= 34`, `abs(dy) <= 34` | Attack with the stick fully toward the target (`fair` or `bair`; `nair` when `dx` is 0) |
| 14 | On the ground, target is off the stage, and I am within 16 px of that edge | Neutral (wait at the edge; never walk off) |
| 15 | In IDLE, WALK, CROUCH or TEETER on a thin platform (`ground > 0`), target is lower (`dy > 30`) | A fresh push fully down: it drops through the platform (Ultimate drops only from standing, walking or crouching). Without this rule a CPU on a platform stands over a target under it for ever, and two CPUs can stall a match |
| 16 | On the ground and not in JUMPSQUAT, `40 <= abs(dx) <= 80`, `abs(dy) <= 30`, dice 75 or more | Jump + Attack on the same frame, stick fully toward: a short-hop `fair`. It gives the player something to shield or to hit out of the air |
| 17 | Otherwise | Toward the target: run (see above) when `abs(dx) > 120`, stick at 80 (walk) when nearer |

Ranges, so the numbers above make sense: a jab reaches 35 px, `ftilt` 41, `dtilt` 39, `fsmash` 45, a short-hop `fair` 40 plus its drift (§3.2, with the capsules and the glancing blow of §5; if the data's reaches change, change these bands with them).
````

### A.6 §11 Who owns which files (new text)

````markdown
## 11. Who owns which files

Nobody edits a file outside his list. Everybody codes against §8 and nothing else.

Files that **nobody** edits in the MVP: `art/anims/timings.json`, `project.godot`, `.gutconfig.json` (it already runs every `test_*.gd` under `tests/`, sub-folders too), `run_tests.ps1`, the tests that exist today (except the nine edits of §3.4 step 2, which Track A makes), and this file. Track C's files are `view/doll.gd`, `view/doll_anim.gd`, `view/doll_player.gd`, `view/frame_player.gd`, `view/move_viewer.*` and everything under `art/`. Track D calls `DollPlayer.show(anim, t, charging)` and `FramePlayer.play(anim, t, charging)` as they are today and does not edit them. `tests/core/combat_fixture.gd` is Track A's; Track D only reads it.

### Track A: the simulation

**Files:** `core/fighter.gd`, `core/sim.gd`, `core/stage.gd`, `core/input_frame.gd`, new `core/tuning.gd`, `core/moves.gd`, `core/fixed.gd`, `core/combat.gd`; `tests/core/test_tuning.gd`, `test_combat_math.gd`, `test_attacks.gd`, `test_hits.gd`, `test_defence.gd`, `test_match.gd`, `test_input.gd`, `test_movement_parity.gd`, `combat_fixture.gd`; and in `tests/core/test_movement.gd`, only the nine edits of §3.4 step 2. Not `tests/core/test_content.gd`.

**Delivers:**
1. `InputFrame`'s new bits and `pack()`'s two new arguments (§8.7); the 7-button hold buffer, `_waiting()` and `smash_dir` (§4.5, §7).
2. `Tuning` and the swap (§3.4 step 1). The 34 old core tests pass after this step alone, unedited.
3. Ultimate's movement, ledges and respawn (§3.4 step 2, §4.7), with the nine test edits and nothing else. The 34 pass again. `core/stage.gd` gains `surface_end()` and `landing(…, thin)`.
4. `Moves`, `Fixed` (`isin`, `icos`, `iatan2`, `isqrt`, `iangle`), `Combat` (§6, §8.5: `touches()`, `shieldstun()`, `shield_push()`, `shield_rebound()`, `dodge_frames()` included).
5. The new fields and states (§4, §7), the input rules (§2.3, §2.4), and hit resolution (§5): the three hurtboxes, the sweep and the glancing blow, the flips (§6.3), the shield bubble before the body, invincible targets, the stale queue, stacking, the speed-up, bounces, SDI. The shield with its tilt, the attacker's rebound and the break chain; dodge staling; lying and locks (§6.6). Events (the `hit` event with `part`), `hitboxes()`, `hurtboxes()`, `shield_circle()`, `winner()` and the end of the match, the top blast line, `apply_tuning()` (§8.1, §8.2).
6. Every Track A test of §10. `combat_fixture.gd`'s frozen copy of §3.2 carries `id`, `flip` and `next_from_whiff` on every move that has them.

**Rules:** the hard rules at the top of §6. `fighter.gd` may be split into more files in `core/` if that keeps it readable; the names in §8 must not change.

### Track B: the data

**Files:** `content/moves/short_sword.json`, `content/tuning.json`, `tests/core/test_content.gd`.

**Delivers:** both files exactly as §3 says (the 15 moves of §3.2 in the format of §3.1, every hitbox with its `id` and `flip`; every entry of §3.3, in table order), and the Track B tests. The loader tests pass as soon as Track A's step 4 exists. The KO test passes once Track A is finished.

### Track C: the rig and the animations

Handled separately. The view needs only the animation names of §8.6. Track C also draws the wanted animations of §8.6 (`walk_slow`, `walk_middle`, `walk_fast`, `dash`, `turn`, `turn_dash`, `turn_run`, `ledge_jump`) for the planted speeds of §8.6, and records `P` for each cycle. Until they exist the view uses the fallbacks.

### Track D: the game view

**Files:** `view/main.gd`, `view/main.tscn`, new `view/hud.gd`, `view/effects.gd`, `view/bot.gd`; `view/input_reader.gd`; `tests/view/test_bot.gd`.

**Delivers:**

| Part | What |
|---|---|
| `input_reader.gd` | §2.1 and §2.2: the merged devices, keyboard 2, Ultimate's gamepad layout (shield on the triggers, grab on the bumpers, Attack on the right face button), the right stick, U and Numpad 4 as the keyboard's right stick, Shift and Ctrl at 86 on both axes, `JUMP_BOTH`, `TAP_JUMP` (gamepads on, keyboards off). `InputReader.read(player, pad_stick_jump := true)` and `device_name(player)` keep their names |
| `main.gd`: start | Load `Tuning.from_file()` and `Moves.from_file()` once. Make `Sim.new(count, 12345, tuning.lives, tuning, moves)`. Keep the same `Tuning` object for every restart, so the panel stays bound |
| `main.gd`: keys | §2.5, F9 included, with its 2-second "Stick jump on/off" text. F5: `tuning.load_file()`, a fresh `Moves.from_file()`, `panel.refresh()`, then restart. If either has errors: keep the old data and show the errors on screen until the next F5 |
| `main.gd`: loop | Each physics frame, unless paused: read inputs (CPU via `Bot.think` for its fighters), `sim.step()`, give `sim.events` to the effects, place the fighters. Once `sim.winner()` is not −1 the fight has stopped (§5 step 1): keep calling `step()` (it only counts frames) and show the banner |
| `main.gd`: animation | The table of §8.6, the walk and run rule under it, the respawn drawing (hidden, then the platform coming down) and the blink while `invincible()` |
| `main.gd`: overlay (F1) | Hurtboxes from `hurtboxes()` as capsules: outlined in the player's colour, blue when intangible, green when invincible (Ultimate's training colours). Hitboxes from `sim.hitboxes(i)` as red capsules, so a sweep shows as a band. The shield state and the bubble's outline. Per fighter: device, state, frame, %, move name, hitlag, stun, shield HP, launch speed, `guard_hits`, `dodge_stale`, `locks` |
| Shield bubble | A circle from `shield_circle()` in the player's colour, while `shielding()`. It moves with the stick and shrinks as the shield wears down, exactly where hits are blocked |
| `hud.gd` | Per fighter, bottom of the screen, on its own CanvasLayer so it does not shake: the player's colour, "P1" or "CPU", the % with one decimal from `percent` in thousandths (`percent / 100` tenths, cut: `78.9%`; never above `999.0%`). Its colour goes from white through red to maroon, darkest at 300 % (Ultimate's meter), and the number shakes for a moment when its fighter is hit. The Lives as icons; above 5, one icon and "×N". A banner "PLAYER 2 WINS - press Enter" from `sim.winner()`, or "DRAW - press Enter" for −2 |
| `effects.gd` | From events, drawn in code only: a spark burst at each `hit` (bigger with `kb`, which is in whole points; a small one for `damage` 0, a hit on an invincible fighter; a different shape for `meteor`), a ring at each `shield_hit`, a flash at `shield_break`, a puff of dust at each `bounce`, a burst in the player's colour at each `ko`. Screen shake only on hits that tumble: medium (2 px for 6 frames) from 125 KB, large (5 px for 12 frames) from 175 KB, Ultimate's 50 and 70 frames of hitstun. A 2-frame white flash on any hit of 160 KB or more. A KO shakes 6 px for 18 frames. The thresholds are Ultimate's (LIKELY); the sizes and lengths are ours (Ultimate's not found). The view may use floats and `randf()` |
| `bot.gd` | §9 |
| Panel hook | Make a `TuningPanel`, call `bind(tuning)`, toggle it with F4, and on `value_changed` call `sim.apply_tuning()` |

### Track E: tweaking

**Files:** new `view/tuning_panel.gd`, new `docs/HOW_TO_TWEAK.md`.

**Delivers the panel:**

```gdscript
class_name TuningPanel
extends CanvasLayer
signal value_changed(key: StringName, value: int)
func bind(tuning: Tuning, path: String = Tuning.PATH) -> void   # reads labels, ranges and groups from the file; builds the rows
func refresh() -> void                                          # reads the file again and shows the tuning object's values
```

- Built in code, no scene file. A column on the right, about 300 px wide, that scrolls. Hidden at the start.
- One foldable section per `group`, in file order. One row per entry: the `label`, a slider (`min`, `max`, `step`), "−" and "+" buttons, the value, a reset button.
- Show the value in the owner's terms by `unit`: `subpx` also as px per frame (value / 256, two decimals); `x1000` and `hp` divided by 1000; `x100` divided by 100; the rest as they are.
- A change calls `tuning.set_value()` at once and emits `value_changed`. The game keeps running.
- Buttons at the top: **Save** (writes every `value` back to the file, keeping all other fields and the order), **Reset all** (every value to its `default`), **Reload** (same as `refresh()`).
- Every control has `focus_mode = FOCUS_NONE`: mouse only. Game keys must never move a slider.
- If the file is missing or broken: show the error text in the panel and no rows.

**Check list** (by hand): open with F4 during a match; halve Gravity and see floaty jumps at once; Reset; Save, close the game, open it, the value is kept; play with the panel open and no key moves a slider.

**Delivers `docs/HOW_TO_TWEAK.md`**, for a reader who does not program:
- how to start the game;
- the controls of §2 as one table, with the gamepad layout, the right stick, stick jump and F9;
- the debug keys;
- what changed from M1 for anyone used to it: the walk turns, the dash back, the skid, crouch and platform drops, teeter, the tap-up ledge jump, the longer respawn (§1.3);
- the two ways to tweak: the panel, and a text editor plus F5;
- what every tuning group does, in a sentence;
- how to read one move in `short_sword.json`, with a picture in words of `x`, `y`, `r`, `x2`, `y2` (a stretched hitbox). What `damage`, `angle`, `bkb`, `kbg` do ("bkb moves every launch, kbg moves launches at high %"). Also `id` (the lowest wins; repeat it for a late hit), `flip` (F, B, POS) and `next_from_whiff`. Every number should stay inside the sword bands: `test_moves_sit_in_the_sword_bands` names the one that left;
- the rule that `len`, hitbox frames and `charge` must match `timings.json`;
- what the on-screen error means;
- six recipes: KOs come too early or too late, the fight feels floaty or heavy, hits feel weak, shields are too strong, a move is too good, combos drop.
````

### A.7 §12 Risks and order (new text)

````markdown
## 12. Risks, and the order to put it together

### 12.1 Risks

| Risk | What we do |
|---|---|
| **A missed tech leaves a fighter lying up to 220 frames (3.7 s) with nothing to do.** Teching and the getup options are wave 2, and he can be hit all that time | The biggest feel risk of wave 1: Ultimate's missed tech without its answers. The owner decides: keep 220, bring Ultimate's neutral getup by input into wave 1 (recommended), or lower `down_frames` (on the panel) for playtests |
| The movement rewrite changes how the game feels from one day to the next | §3.4 step 2 is Track A's own step, right after the swap, with its nine test edits listed. The owner plays that build before attacks land |
| The tuning swap changes movement by accident | It is Track A's first step, alone. The 34 old core tests run unedited before anything else is added, and again after every new state (with the nine edits from the movement step on) |
| A float slips into `core/` | `test_core_uses_no_floats` |
| A new fighter variable is not saved, so rollback breaks later | The `_` rule of §3.4, and the round-trip test |
| A hidden variable carries state from one frame to the next, so rollback breaks in M3 | §4.6's rule for `_` variables, `test_a_fresh_sim_loaded_mid_fight_stays_in_step`, and the checklist of §13 |
| The sweep reads last frame's place from `_` scratch fields; one read before it is written breaks rollback | §4.6 step 0 writes them first, before the OUT and frozen branches. `load_state()` sets `_move0 = −1`. `test_a_fresh_sim_loaded_mid_fight_stays_in_step` catches a leak |
| `fighter.gd` grows past what one person can hold | Track A may split it. Each state keeps one function with all its exits |
| Every unit changes at once (% and damage in thousandths, angles in hundredths). One function left in the old unit is a silent bug | §6's scales line, the units in §8.5, and an exact-number test for every `Combat` function (§10) |
| The straight steps between whole degrees are not the true sine | They stay within 2 ten-thousandths of it; `test_trig_table` checks every hundredth, and DI bends by any amount up to 9.74° |
| The capsule maths overflows 64 bits and wraps silently | A box cull first, then units of 8 sub-pixels. The loader's limits and `SWEEP_MAX` keep every product under 10^18 (§5) |
| KOs at the ledge come early (about 72 % for `fsmash` with no DI) | Explained in §3.2. The levers are `launch_rate` and the blast zones. The owner decides after playing |
| Ground slides at low % are about half as long (they slow by traction), so `fsmash` at 0 and 5 % is punishable on hit (§14 target 4) | The owner decides: accept it as Ultimate's (the target then reads "from 10 %"), or raise `fsmash`'s bkb in the data. Never a rule |
| Floor bounces replace many low-% knockdowns (§14 target 9's bands) | That is Ultimate's missed tech |
| Hitlag is longer: 16 frames on `fsmash`, 20 on a full charge (the squeeze above 15 was a Spirits rule) | That is Ultimate. `hitlag_scale` is on the panel; the blind A/B of §14 target 10 decides |
| Shields are too strong with no grabs to beat them | Ultimate's shield numbers, the 10-frame regrowth wait, the staling of blocked moves and the long break chain (§14 target 8). `shield_damage`, `shield_regen` and `shield_drain` are on the panel. Grabs are wave 2 |
| A weak shield lets low and high hits through (the bubble is a circle, the body is not) | That is Ultimate's shield poke. `shield_size` is on the panel |
| The bubble's height is tied to the body | `SHIELD_Y` is the middle of the standing body. If the hurtboxes change, it moves with them |
| Ground attacks trade where Ultimate clanks | Listed in §1.2. A trade is a fair result: both are hit |
| Several hits on one target in one frame, and the hitlag rule, follow Melee | Rare in play. Listed under "Still unverified"; each is one place in §5 |
| The speed-up routine's exact form is LIKELY, not SURE | It meets Ultimate's known examples (§6.5); it is two small functions |
| Respawns take 2 to 6 s instead of 0.5 to 5, so matches run longer | Ultimate's frames ([08]). `lives` is on the panel |
| The match stops dead on the last KO, with no "GAME!" pause | The banner and Enter. Ultimate's timing was not found |
| A same-frame double KO on the last Lives is a draw, not Sudden Death | −2 is where Sudden Death will start (wave 2). Rare in 1v1 |
| An invincible fighter freezes his attacker, so a fighter just back from a respawn can punish a hit on him | That is Ultimate ([09]). The overlay shows him green and the view makes him blink |
| An upward air dodge from the top platform can pass the top line at 2249 sub-px a frame, and it shares `kb_speed` with a launch | §5's KO step skips a directional air dodge |
| A run off an edge now flies far: above the stick's speed only `air_friction` (5 a frame) slows it | Ultimate's rule ([07] N7). `air_friction` is on the panel. Owner decision (movement-ledge part) |
| Holding down to fast fall now also falls through thin platforms | Ultimate's rule. `fall_through_stick` is on the panel. Owner decision (movement-ledge part) |
| The walk and run skate until the art is redrawn | The §8.6 rule plants the feet; until the new cycles exist the walk plays fast. Track C has the numbers |
| Some edge classes are our guess | One table (§4.7.5) to change |
| Our hurtbox sizes are not Ultimate's (its data was not found) | Standing, their union is the old box. Exact sizes are wave 2 |
| The drawn sword does not follow several hitboxes | The data follows Ultimate's bands; the art follows the data after the art rework (PLAN §3: boxes never come from the drawing). The list is in `docs/research/parity/fix/boxes-data.md`, D.6 |
| Numbers marked unverified are wrong | Each is on the panel or named in "Still unverified" (§3.3, §4.7.11), with a starting value inside what is known. Try first: `turn_frames`, `skid_act_frame`, `heavy_landing_after`, `jump_speed_x_mul`, `bounce_hold`, `ground_bounce`, `di_max`. The side-by-side test (§1.4 item 13) finds the ones that matter |
| The research disagrees with itself (shield pushback at an edge: [03] against [06]; `d` with staling: [02] against [MH]; a hitlag minimum of 5) | Ultimate's own sources win: the shield stays on the edge ([03], "no edge slip since Smash 4"), `d` as [02] gives it, no minimum ([02]) |
| Muscle memory from M1: instant walk turns, crouching out of a run, drops from a run, 30-frame respawns | `HOW_TO_TWEAK.md` lists what changed (§11, Track E); the side-by-side test |
| The §14 numbers come from two integer models (the hits part's on today's data, the boxes-data part's on the new data) | Rerun every §14 number with one model on the merged rules and data (§12.2 step 7) |
| A replay or an online match runs with different tuning or moves on each side | Not a problem yet (no replays, no netcode). For M3: both peers compare a hash of the tuning and the moves before frame 0, and a replay file stores both |
| The owner breaks a JSON file | The error is shown on screen with the move and field; the game keeps the last good data |
| The owner's tweaks make tests fail | Core tests never read `content/`. Only the KO band test can fail, and it should: it is the alarm |
| Two players on one keyboard lose key presses (a hardware limit) | Said in `HOW_TO_TWEAK.md`: use gamepads for more than one human |
| The four tracks disagree on a name | §8 is the only interface. Nothing outside it may be used across tracks |
| Events fire twice when rollback re-runs frames | Not a problem yet. Written here for M3: the view must skip events of re-run frames |
| The hold buffer fires a held button long after it was pressed: a shield held through hitstun air-dodges the frame it ends, a held Attack fires off a ledge | That is Ultimate ([01] §1.4, a known complaint). Not capped: the 24-frame cap is a mod's. Two tests lock it (§10) |
| Keyboard: J a frame before the direction gives a jab (the chord rule is gone) | U is the keyboard's sure smash; it takes its direction a frame late. `HOW_TO_TWEAK.md` says "direction first" |
| Ultimate's pad layout moves Attack to the right face button | The owner decides (controls part, D). It is one line in `input_reader.gd` |
| Stick jump on by default surprises a pad player | F9 turns it off; the screen says which |
| The forward-smash threshold is not Ultimate's confirmed value | `fsmash_stick` is on the panel (Input), marked unverified |

### 12.2 Order

1. **Track A, step "contract":** `InputFrame`'s new bits (§8.7), `Tuning` with the swap (§3.4 step 1), `Moves`, `Fixed`, `Combat`, the new fields and state names, `Sim`'s new signature, `events`, `hitboxes()`, `hurtboxes()`, `shield_circle()`, `winner()`, `apply_tuning()`. Behaviour may still be missing. Check: the 34 old core tests pass unedited; `test_tuning.gd` and `test_combat_math.gd` pass.
2. **Track A, step "Ultimate's movement":** §3.4 step 2 and §4.7, with its nine test edits and nothing else. Check: the 34 old core tests pass again; `test_movement_parity.gd` passes. The owner plays this build before attacks land.
3. **Track B** on top: both data files and `test_content.gd`. Check: every Track B test passes except the KO band.
4. **Track A, step "behaviour"**, in this order, tests green after each: attacks and charge; hits (the sweep, staling, the 1v1 rule, rage, crouch cancel), launch (the flipper, the start, the speed-up, the caps), hitstun and its cancel, bounces, DI, LSI, SDI; stacking; knockdown, lying and locks; the shield, its bubble and its break chain; dodges and dodge staling; invincible targets; KO, the top line and the end of the match; the replay and save tests. Check: every Track A test, and now Track B's KO band.
5. **Track D** on top. Check: `test_bot.gd`; then by hand, a match against the CPU from start to "PLAYER 1 WINS" and a restart.
6. **Track E** last (it only needs `Tuning` from step 1, so it can be written any time). Check: its list in §11.
7. **Everything together:** the whole test suite; one integer model rerun for every number in §14; then the owner's list in §1.4.

Tracks B, D and E can all be written while Track A works, because they only use §8. They can only be **run** in the order above.
````

### A.8 §13 Determinism checklist (new text)

````markdown
## 13. Determinism checklist (Track A ticks every line before handing over)

Rollback and replays (PLAN §8.3, M3) only work if the same state and the same inputs always give the same next state, on every machine. Each line below is a way this has broken in other games.

**Numbers**
- [ ] No `float` anywhere in `core/`: no decimal literal, no `sin`, `cos`, `sqrt`, `pow`, `lerp`, `randf`, no `Vector2`, `Vector3` or `Rect2` (the `i` forms are fine). `test_core_uses_no_floats` passes.
- [ ] Every division is `int / int`, written in the order §6 gives. No `>>` used as a division: today's two uses (the button buffer and `checksum()`) are bit work and stay, and `stale` is only read and written with `<<`, `>>` and `&` on 6-bit slots.
- [ ] Every angle is in hundredths of a degree and goes through `posmod(…, 36000)`. Every % and damage is in thousandths. No function takes tenths or whole degrees.
- [ ] `mini`, `maxi`, `clampi`, `absi`, `signi` only. Never the untyped `min`, `max`, `clamp`, `abs`, `sign`.
- [ ] Trig only through `Fixed.isin()`, `Fixed.icos()`, `Fixed.iatan2()` and `Fixed.iangle()`, roots only through `Fixed.isqrt()`. The table in `core/fixed.gd` is the 91 literals of §6.4, read with its straight steps. `test_trig_table`, `test_iatan2_and_isqrt` and `test_iangle` pass.
- [ ] Every fractional factor of Ultimate's (the fresh ×1.05, the 1v1 ×1.2, the short-hop ×0.85, the stale table, rage, LSI, the player factor, the crouch ×0.85 and ×0.67) is an integer multiply and then a divide, in the order §6 writes it.
- [ ] The balloon routine (§6.5) is plain `int` and gives the values of `test_balloon_knockback`.
- [ ] Products and squares are done in plain `int`, never inside a `Vector2i`, `Vector3i` or `Rect2i` (32 bits, silent wrap); also the bubble test and `Fixed.iangle()`'s dot products.
- [ ] The touch test (§5) uses integers only: a box cull in sub-pixels, then differences divided by 8 toward zero, and squared distances compared without division or square root. Every product is in plain `int` and under 10^18.
- [ ] The sim divides by these tunables only: `charge_max`, `weight + 100`, `shield_max` and the directional air dodge's length. `Tuning` refuses 0 for each (§3.3, hard limits).
- [ ] The movement formulas of §4.7 divide only by literals (2, 10, 100, 127, 240, 12700, 600000), never by a tunable.
- [ ] `ledge_intangibility()` and `respawn_invincibility()` do one division each.
- [ ] The move loader enforces the limits of §8.3.
- [ ] Every formula of §6 gives the numbers of §6.8. The examples, the trig table, the knockback columns and the KO % columns of §3.2 were recomputed in separate integer models (the hits and boxes-data parts): all agree (the "ledge" column is a hit 5 px in from the edge).

**State**
- [ ] Every `Fighter` variable is in `FIELDS` or starts with `_`. `test_every_public_fighter_variable_is_a_saved_field` passes.
- [ ] Every `_` variable is written in a step before it is read in that step, and none carries anything to the next step. The sweep's `_x0`, `_y0`, `_f0`, `_move0`, `_facing0` are written in §4.6 step 0, before the OUT and frozen branches, and read only by `hitboxes()` later in the same `Sim.step()` (and by the view after it); `_init()` and `load_state()` set `_move0 = −1`. `_landed_now` is set to false at the top of every step before anything reads it. `_stunned` is written in C4 before C7 reads it.
- [ ] No sweep when the two centres are more than `SWEEP_MAX` (128 px) apart on either axis.
- [ ] Every value a rule must remember from one frame to the next is a saved field of §7: the stale queue, dodge staling, `invincibility`, `top_fall`, the down timer and `locks`, the launch's source and speed-up, `smash_dir`. None lives in a `_` variable or on the Sim.
- [ ] `Sim` has no variables beyond `frame`, `rng`, `stage`, `fighters`, `events`, `tuning`, `moves`. No `static var` in `core/`. (Two shield records on one target in one frame use a local variable of `step()`.)
- [ ] `winner()` is worked out from the fighters' Lives each time it is called. It is never stored.
- [ ] Nothing in `core/` reads `events`. `load_state()` empties them.
- [ ] `step()` reads `Tuning` and `Moves` and never writes to them.
- [ ] `spawn()` resets every new field of §7: `invincibility`, `top_fall`, `smash_dir`, `kb_from`, `fly_f0`, `fly_f`, `sdi_wait` (to −1), `sdi_buf`, `short_hop` and `stale` included. `_enter()` sets `move = -1` for every state but ATTACK and AIR_ATTACK.
- [ ] A ledge grab, a landing (except in HITSTUN), a shield break and a push out of the platform each set `kb_speed = 0`. The only exceptions: a TUMBLE fighter's floor bounce and his wall or ceiling bounce at 536 or more. A lock keeps only the launch's sideways part. A landing in a directional air dodge reads `kb_speed` for the waveland before clearing it. A shield break and a ledge grab also set `rebound = 0`.
- [ ] `dodged` is 1 or 2 during an air dodge, and nothing else says which kind it is.
- [ ] Stacking reads only the target's saved fields (`kb_speed`, `kb_angle`, `kb_from`).
- [ ] The view's walk `phase` (§8.6) lives in `view/` and is never read by `core/`.
- [ ] `test_rollback_on_every_frame` and `test_a_fresh_sim_loaded_mid_fight_stays_in_step` pass, and their script really fights (the hit, shield and KO counts are asserted).

**Order**
- [ ] `Fighter.step()` follows §4.6 line by line: step 0, then frozen or not; then timers, regrowth, input, state logic, launch, physics, decay.
- [ ] On the ground, movement is the last slot of §4.4's order, and the edge classes of §4.7.5 run inside ground physics, after the move. A stopped fighter's `x` is exactly `Stage.surface_end()`; TEETER and the skid's end compare `x` with it by `==`.
- [ ] `Sim.step()` follows §5: clear events; if `winner()` is not −1, `frame += 1` and nothing else; step fighters; ledges; find **all** hits; apply them target by target (shield hits first); set hitlag; push the stale queues; KO check; `frame += 1`.
- [ ] Every loop over fighters runs by index, 0 first. No loop over a `Dictionary` decides anything. No `sort()` (Godot's is not stable). Hitboxes are tried in file order (ids ascending), hurtboxes in the order body, legs, head.
- [ ] Finding hits changes nothing. Applying a hit reads the attacker's side from the record, never from the attacker (he may have been hit a moment before).
- [ ] Two hits on one target in one frame: all their damage first, one P, the largest KB launches, the lower attacker on a tie. Each fighter's hitlag is set once, after every hit is applied. Nothing depends on which target is applied first.
- [ ] Two shield records on one target in one frame: each takes its shield damage; `stun` and `vx` come from the larger shieldstun, the earlier record on a tie.
- [ ] A hit on an invincible fighter changes nothing on him: only the attacker's hitlag and mask bit, and the event.
- [ ] The launch starts on the last frozen step, or at the hit when there is no hitlag, and never on any other step.
- [ ] The top-line test reads `kb_speed` and `kb_angle` as the fighters' step left them (after this frame's decay).
- [ ] DIZZY's mashing reads only this step's input, `prev_input`, `x_age` and `y_age`.
- [ ] `_use()` is called only where the action then certainly happens.
- [ ] The hold rule runs inside `_read()`, after the ages grow and before any `_use()` of the step, on frozen steps too.
- [ ] A flick is spent only by writing `AGE_CAP` into `x_age` or `y_age`, which are saved. Nothing else remembers it.

**Outside world**
- [ ] `core/` never touches `Input`, `Time`, `OS`, `Engine`, the scene tree, a `Node`, a signal, `await`, a file (except the two loaders, at load time), an animation or anything in `view/`.
- [ ] Stick jump and the two-button short hop read only `TAP_JUMP` and `JUMP_BOTH` from the input. Nothing in `core/` reads a device or a setting.
- [ ] A packed input never sets bits 28 to 31: `pack()` builds every frame, so it stays a positive int in a `PackedInt32Array` and `>> 24` reads the right-stick direction right.
- [ ] No `randi()` or `randf()`. Combat uses no randomness at all. If it ever needs some: `sim.rng` only.
- [ ] No Godot physics: no `move_and_slide`, no `Area2D`, no collision shapes.
- [ ] The bot and the tuning panel live in `view/`. They change the sim only through inputs, and through `Tuning` between steps.

**Nothing old changed**
- [ ] Before the first edit, run the suite and write down how many tests pass. The same tests pass unedited after the tuning swap alone; after the movement step, edited only by the nine edits of §3.4 step 2; after every new state; and at the end.
- [ ] `Sim.new(n, seed, lives)` with no tuning and no moves never reads a file, and an Attack or Smash press does nothing in it.
- [ ] Each swapped `Fighter` constant appears in `fighter.gd` only on its own `const` line (and `AIR_JUMPS` once more, in `var jumps_left := AIR_JUMPS`): 23 after step 1, 40 after step 2 before the other parts' changes. Search each name as a whole word.
- [ ] With `kb_speed == 0`, the new landing test (`y - py >= 0`) decides exactly as today's code does. The ledge grab test differs from today's only where §4.7.8 says (the fighter must be moving down).

**Left and right**
- [ ] `test_facing_left_mirrors_everything` passes to the sub-pixel, and covers a blocked hit, a roll and an air dodge. Division cuts toward zero everywhere; `isin`, `icos`, `iatan2` and `iangle` are exact mirrors, and so are DI (`test_di_bends_at_most_di_max`) and the flipper (`test_flipper`).
- [ ] The pushback, the rebound, the roll, the pull and the waveland are signed and divide toward zero, so they mirror. The ledge snap's halfway point is `hx + (x - hx) / 2`. `_drive()` compares with `vx * t <= 0` and `absi()`.
- [ ] Every hitbox and hurtbox point is `x + facing × dx`. The POS flip uses the attacker's facing when both fighters stand at the same `x`.
- [ ] The right-stick direction is left or right in world terms. Forward and back come from `facing`, as for the left stick, so a mirrored input gives the mirrored move.
- [ ] Track A runs mirrored copies of the dash-back, skid, run-turnaround and teeter tests, facing left.
- [ ] The only things that do not mirror are the tie-breaks by player number (equal KB on one target in §5, and today's ledge trump) and the one centre-line case in `_push_out_of_main_platform` that exists today.
````

### A.9 §14 Feel targets (new text)

````markdown
## 14. Feel targets

The tests of §10 prove the rules are built right. These ten targets say whether the fight is **fun and readable in its first minute**. Each has a number, a way to check it, and what the reference models give (weight 100, default tuning, no DI unless said). The rules are Ultimate's, so if a target fails, change the data (§3.2, §3.3), never a rule.

"The model gives" comes from two integer models of the parity rules: the boxes-data part's, on the new data of §3.2 (used wherever it has a number), and the hits part's, on today's data. "Not rerun" marks a number nobody has recomputed. Every number is rerun with one model on the merged rules and data (§12.2 step 7).

How each is checked:
- **A** = automated. Track B adds it to `tests/core/test_content.gd`, next to the KO test. Like the KO test it reads `content/`, so it is also the alarm when the owner's tweaks break a target.
- **P** = playtest, by the owner, with the standing dummy (F6) and the overlay (F1). Ten tries each unless said.

| # | Target | Check | The model gives |
|---|---|---|---|
| 1 | **The jab combo is reliable.** J, J, J lands all three hits on a standing fighter from every distance at which the first jab touches, at 0, 60, 120 and 180 % | A: `test_jab_combo_connects_at_every_range` (distances 0 to 32 px in steps of 4, and 35). P: 10 of 10 | All three hit from 0 to 35 px at every %. DI does nothing to a jab (DI works on tumble only); SDI can still move the victim out, as in Ultimate |
| 2 | **Jump + Attack hits.** A rising short-hop `nair`, `fair` and `bair` (Jump and Attack pressed on the same frame) hit a fighter standing in front (behind for `bair`) on at least 2 of their active frames | A: `test_short_hop_aerials_hit_a_standing_fighter` (`nair` at 0 and 20 px, `fair` at 10, 25 and 40 px, `bair` at 10, 25 and 40 px behind). P: 9 of 10 | `nair` within 21 px either side, `fair` 0 to 40 px, `bair` 10 to 40 px behind, each on 2 or more frames, with no drift (a rough model of the short hop: the rounded top of the hurtbox trims reach near the top of the hop). Not rerun with the lower short hop of §4.7 (33 px, was 37) |
| 3 | **The keyboard gives the move you meant.** On a keyboard the owner gets the right move 9 times in 10 for each of: the jab combo (J J J, or hold J); Shift + direction + J (side tilt); a direction then J (smash); U with a direction (smash); hold W, then J (up tilt); Space and J together (short-hop aerial); L then a direction (roll) | P, reading the move name on the overlay | By the rules of §2.3: J may follow the direction by up to 5 frames (3 up or down); U takes its direction up to 1 frame late. If tilts turn into smashes, use Shift, or the smash windows' low setting (5 and 3) |
| 4 | **No hit is punishable on hit.** After any ground attack hits a fresh fighter (0 %) at the closest distance that hitbox reaches, the fighter who was hit cannot land an attack before the attacker is free again. Counted as: from where he is on his first free frame, the victim dashes in at once (4 px a frame) and jabs (5th frame, 36 px reach), or uses his fastest aerial (6th frame) if he is in the air. That is a stand-in for his real fastest answers (a dash into a short-hop `fair`, or the dash attack once the smash window has passed), which are no quicker | A: `test_no_ground_attack_is_punishable_on_hit` | The corrected slide of §6 makes `fsmash` punishable on hit at low %: the sweetspot at 0 and 5 % (free 10 and 9 frames late, 40 and 43 px apart, needs 7 and 8), the sourspot at 0 % (7 late, 33 px, needs 6). Safe from 10 %. Everything else holds: the `usmash` sweetspot and sourspot 5 late with the target in the air beside the attacker (needs 6); the late hit of `dash_attack` 4 late at 24 px; `dsmash` front 8 late at 68 px; `jab3` 1 late at 65 px. Checked at 0, 30, 60, 100 and 150 %, and `fsmash` every 5 % up to 30. **The owner decides**: accept it (the target then reads "from 10 %"), or raise `fsmash`'s bkb |
| 5 | **Low % has combos.** At 0 to 60 % `dtilt` and `utilt` leave the attacker free at least 6 frames before the target, and by then the hit has carried the target less than 20 px sideways (so a tilt landed from close up leaves him in reach). `dtilt` → jab, `dtilt` → `utilt` and `utilt` → `utilt` work at 0 to 30 %; `utilt` → jump → `uair` works at 30 to 80 % | A: `test_tilts_start_combos` (the frame advantage, and how far the hit has carried the target when the attacker is free, at 0, 30 and 60 %). P: 8 of 10 for each of the four combos | `dtilt` +8, +12, +16 frames at 0, 30, 60 % (target 12 to 18 px further, 16 to 32 px up). `utilt` +6, +11, +16 (target straight above, 23 to 58 px up) |
| 6 | **KOs come around 100 to 130 %.** With no DI, from centre stage: `fsmash` 125 to 140, `usmash` 115 to 130, `dsmash` and `bair` 135 to 155. Nothing but a charged smash or a spike KOs under 60 % anywhere. Over 10 matches the middle KO is between 90 and 130 %, at least 4 different moves take a Life, and a 3-Life match of two lasts 2 to 4 minutes | A: the KO test of §10, and the same test for `usmash`, `dsmash` and `bair`. P: note the % and the move of every KO for 10 matches | Centre / 5 px from the ledge: `fsmash` 130 / 72, `usmash` 122 / 122, `dsmash` 148 / 68 and 142 / 65, `bair` 138 / 78. With the best DI 3 to 14 higher. Full-charge `fsmash` 86 / 43. Spike off stage from about 40 (not rerun). (The hits part's model, on today's data: 128 / 71, 130, 145 / 66 and 140 / 63, 136 / 76, 84 / 42.) Matches run longer than before: the respawn takes 120 to 360 frames |
| 7 | **A missed or blocked smash is punished.** Every smash leaves at least 20 frames between its last hitbox frame and `iasa`. On a shield, a defender who lets go of his shield is free at least 5 frames before the attacker (what a jab needs) for every uncharged smash, `dash_attack` and `jab3`. Tilts, and aerials that hit just before landing, are safe on shield | A: `test_a_missed_smash_can_be_punished` (§10) and `test_a_blocked_smash_can_be_punished` (from the data, for each hitbox of each smash, of `dash_attack` and of `jab3`: `iasa` − its first frame − its shieldstun − 12 ≥ 5. The 12 is the frame after shieldstun plus the 11 frames of the drop: a safe lower bound, since Ultimate's jump and up smash cut the drop short) | Missed: `fsmash` 27, `usmash` 27, `dsmash` 23 frames. Blocked, with §6.6's shieldstun: `fsmash` 8, `usmash` 10, `dsmash` 13 (front) and 5 (back), `dash_attack` 5, `jab3` 7. A full-charge `fsmash` leaves 4: more damage is more shieldstun, as in Ultimate, and a jump into an aerial still punishes it. Tilts leave the attacker free 0 to 5 frames before a defender who drops his shield (`utilt` 0, `ftilt` 3, `dtilt` 5); `nair`, `fair`, `bair` and `uair` that hit on their last frame in the air, 5 to 8 (not rerun). The fresh ×1.05 moves the blocked numbers: rerun them |
| 8 | **Shields are honest without grabs.** A fighter who only holds his shield against steady attacks loses it in under 3 seconds, and the break is long enough for a full-charge `fsmash`. Shielding everything is never the best plan | P: CPU on SHIELD (F6); attack it with `ftilt` only, then jab combos only, then landing `fair` only, and time the break. A: `test_a_held_shield_breaks_under_pressure` (9.0 % on the shield every 32 frames breaks it within 150 frames) | Untouched, a held shield breaks on its 334th frame (5.6 s). The break times under attack are not rerun: a fresh move does ×1.05, a blocked hit stales the move, and regrowth waits 10 frames. After a break: a 63-frame flight, 56 frames down and standing up, 400 − % dizzy with no minimum (mashing shortens it), then a 33-frame wake-up: 552 frames at 0 % with no mashing. A full charge needs 75 |
| 9 | **Getting hit is not the end.** A fighter with his air jump gets back to the stage or the ledge from anywhere inside the side blast zones that is no lower than 40 px under the ledge. After a launch steeper than 50° he can always act (jump, aerial, air dodge) before he comes back down to the floor. A fighter who lies after a missed tech gets up by himself within 220 frames, safe for 22 of his 29 getup frames | A: `test_the_bot_comes_back_from_off_stage` (§10), run from two more starts: 5 px inside the side blast zone at ledge height, and 100 px out and 40 px under the ledge. A: `test_lying_lasts_220_frames_then_gets_up`. P: the owner, launched by the CPU's `fsmash` at 60 to 100 %, gets back 8 times in 10 | Back from 149 px out at ledge height and from 140 px out at 80 px under it (a rough model of drift and the air jump, from before the new fall speeds and heights: trust the test). Every launch steeper than 50° that tumbles leaves at least 9 free frames before the floor (the fewest: `dash_attack` at 19 %; `utilt` and `uair` 15, `usmash` 14, `dtilt` and `dair` id 1 12, the late `dash_attack` 11). Flat launches that reach the floor in hitstun now bounce off it, as in Ultimate when the tech is missed: `fsmash` at 41 to 52 %, its sourspot 50 to 67 %, `ftilt` 61 to 79 %, `fair` 63 to 77 %, `nair` 84 to 102 %, `jab3` 87 to 116 %, `dsmash` front 32 to 74 % and back 30 to 70 %, `bair` 45 to 56 %. After the bounce he is always free before he lands for good. Platforms were left out of this count. A fighter who does land in tumble lies up to 220 frames, open to hits: a bigger reward for a knockdown than before (§12.1) |
| 10 | **Hits are heavy and readable.** Both fighters freeze 7 frames on a jab, 12 on `ftilt`, 16 on `fsmash`, 20 on a full charge (fresh moves, 2 fighters). In a blind test with `hitlag_scale` at 100 and then at 0, the tester prefers 100 and says why. In 9 of 10 KOs the player who lost the Life can name the move that did it. No fighter is ever both alive and invisible (the off-screen arrows), except the 60 frames after a KO, when Ultimate hides him too | A: `test_hitlag_matches_ultimate` (§10). P: the blind A/B; "what hit you?" after each KO for 10 matches | 7, 12, 16, 20. With 4 fighters: 7, 11, 15, 18. `jab3` about 13 (its hitlag ×1.5) |

What to do when a target fails, in order (COMBAT §9): compare with Ultimate first; then one number at a time on the panel: movement, `hitlag_scale` and the shake, landing lags, `launch_rate` against the blast zones, the shield numbers. Write the playtest up in `docs/playtests/`, as COMBAT §7 asks.
````

---

## B. Additions to shared parts (mergeable)

The respawn rules themselves (§4.7.9, the constants, `respawn_invincibility()`, the §8.6 RESPAWN row and its tests) are the movement-ledge part's. This part adds only the match flow around them, and one rename.

### B.1 §3.3 `content/tuning.json`

**Row**, change `src` only:

| group | key | default | min | max | step | unit | label | src |
|---|---|---|---|---|---|---|---|---|
| Match | lives | 3 | 1 | 99 | 1 | count | Lives per player | U |

**Notes**, add: "`lives` 3 is Ultimate's default stock count, 1 to 99 ([08] #1, SURE). `Sim.new()`'s own default stays 2: it is only for tests."

The top line's 2.4 u (1285) is not a tunable: it is in the hits part's "Not tunable" list. The number is Ultimate's (LIKELY); only which speed it is compared with is unverified.

**Still unverified**, add these lines (the match group):
- Which speed the top line compares. We use the launch's upward part (`kb_speed × sin`), as Melee does ([08] N6).
- The respawn invincibility between 120 and 60 frames: a straight line over the 240 frames on the platform, counted from its arrival (the curve was not found).
- No leaving during the 60-frame descent: the first chance is frame 120 after the KO.
- The fight stops on the frame of the last KO (the time to "GAME!" was not found).
- Screen shake: Ultimate's 50 and 70 read as frames of hitstun (125 and 175 KB). The sizes and lengths are ours: 2 px for 6 frames, 5 px for 12, a KO 6 px for 18. The 160 KB flash is drawn as 2 white frames.
- The HUD cuts the % to one decimal (Ultimate's rounding not checked).
- Whether a hit on an invincible fighter enters the attacker's stale queue (the hits part decides).

**One list.** "Still unverified" stays one list under §3.3, in groups by part. The movement part's §4.7.11 and the hits part's list become its groups (or stay where they are, with §3.3 pointing to them).

### B.2 §5 Hit resolution (to the hits part's text)

- **Step 1** becomes: "**Clear** `events`. If `winner()` is not −1, do `frame += 1` and stop: the match is over and nothing else changes. (Ultimate ends the match at the last KO, [08] #35, SURE. The time to "GAME!" was not found, so the fight stops at once: unverified.)"
- **Step 8, KO check:** drop the `decided` sentences: with step 1 it is always false there. New text: "Player 1 first, a fighter who is not OUT and not in RESPAWN is KO'd if he is past the left, right or bottom blast line, or above the top line while his launch carries him up faster than 2.4 u: `kb_speed * isin(kb_angle) / 10000 > 1285` ([08]: the rule SURE, the number LIKELY), and he is not in an air dodge with a direction (`state == AIR_DODGE and dodged == 2`: that slide uses `kb_speed` but is not a launch). Anyone else may go above the top line and come back. He loses a Life. A `ko` event is added with his position before the respawn. Two fighters KO'd on the same frame both lose a Life, so the last two can both reach 0: `winner()` −2." The values are read as the fighters' step left them, after this frame's decay.

### B.3 The respawn field: one name (to the movement-ledge, hits and boxes-data parts)

GDScript refuses a variable and a function with the same name in one class. Godot 4.7.2 gives: `Parse Error: Function "invincible" has the same name as a previously declared variable.` (checked with a two-line script). The movement-ledge part names the **field** `invincible`; the hits and boxes-data parts call the **function** `invincible()`. One must change. Proposed, like today's `invuln` beside `intangible()`:

| Name | Kind | Meaning |
|---|---|---|
| `invincibility` | field (§7), int, start 0 | Frames of respawn invincibility left. Counts down like `invuln` (§4.6 C1), stands still while frozen, `spawn()` resets it |
| `invincible()` | function (§8.1), bool | `invincibility > 0`. Hits connect on him and do nothing (§5). The overlay draws him green; the view makes him blink |

So in the movement-ledge part, `invincible` becomes `invincibility` in §4.7.9, B.6 (C1 and B), B.7, B.8, B.9 (the §8.1 row and the blink rule), its two test rows (`test_lives_respawn_and_out`'s edit and `test_respawn_waits_for_the_platform_and_gives_invincibility`) and its §13 line. The hits and boxes-data texts stay as they are.

### B.4 §8 What the view reads

**§8.2 `Sim`**, `winner()` row, new text: "−1 = still fighting (always −1 with one fighter). 0 to 3 = the last fighter with Lives. −2 = the last fighters lost their last Lives on the same frame: a draw for now (Ultimate plays Sudden Death: wave 2). Worked out from the fighters' Lives, not stored. Once it is not −1 the match is over: `step()` only counts `frame` (§5 step 1), so it never changes again."

`Sim.new(... lives := 2 ...)` stays: the game passes `tuning.lives` (3).

**§8.2 events**, add a row (the hits part asked, its D to scope-rest, 4): `bounce` | `player`, `x`, `y`, `surface` (0 floor, 1 wall, 2 ceiling) | A tumbling fighter bounced off a surface (§6.3). The view draws a puff of dust, as Ultimate does.

**§8.6**, the IDLE row (the boxes-data part's A.6): "`victory` instead when `sim.winner()` is this fighter" becomes a line under the table: "Once `sim.winner()` is not −1 the fight has stopped wherever the winner is: he shows `victory` in any state."

### B.5 §10 Tests

**Changed:**

| File | Test | New text |
|---|---|---|
| test_match.gd | `test_a_ko_takes_a_life_and_clears_percent` | Also a `ko` event with the old position. `hitlag`, `kb_speed`, `stun` and `invincibility` are 0 after it (plus the hits part's `stale`, `kb_from`, `fly_f`, `short_hop`, `sdi_buf` at 0 and `sdi_wait` at −1) |
| test_match.gd | `test_last_fighter_standing_wins` | `winner()` is −1, then the survivor; −2 on a double KO (the stand-in for Sudden Death, §1.3); −1 for ever with one fighter |
| test_match.gd | `test_the_winner_stays_the_winner` | Replaced by `test_the_match_ends_at_the_last_ko` (below) |
| tests/view/test_bot.gd | `test_a_bot_match_ends_with_a_winner` | Two FIGHT bots, Lives 1: `winner()` is not −1 within 3 minutes of frames (0, 1, or −2 for a same-frame double KO) |

**New:**

| File | Test | Setup | Exact assertion |
|---|---|---|---|
| test_match.gd | `test_the_match_ends_at_the_last_ko` | `Sim.new(2, 1, 1)`, no moves, 10 neutral steps. `fighters[0].spawn(560, 100)` (past the right line), one neutral step | A `ko` event for player 0, and `winner() == 1`. Then `s = save_state()`, and 60 steps of random inputs (every button bit, both sticks): on every step `events` is empty and `winner() == 1`; at the end `save_state()` equals `s` except index 0, which is `s[0] + 60` |
| tests/view/test_bot.gd | `test_the_bot_is_neutral_while_frozen_stunned_or_dizzy` | FIGHT, fighter 2 next to a standing target | `think()` returns `InputFrame.NEUTRAL` with `hitlag` 5 set on fighter 2; in HITSTUN with `stun` 10; in TUMBLE with `stun` 10; in DIZZY |
| tests/view/test_bot.gd | `test_the_bot_smashes_with_the_right_stick` | FIGHT, fighter 2 on the ground, its target DIZZY 20 px to its right, an even frame | `think()` has `SMASH` set, `c_dir == C_RIGHT`, the left stick at 0, 0 |

**To the hits part's `test_top_blast_line_needs_an_upward_launch`**, add a fourth run: the same place, AIR_DODGE with `dodged` 2, `kb_angle` 9000, `kb_speed` 2249: no KO.

**Dropped:** §14 target 9's `test_getup_gives_no_free_hit`. Ultimate's getup can be hit on its last 7 frames; the defence part's `test_lying_lasts_220_frames_then_gets_up` takes its place.

**Lives in other parts' tests.** Any test that KOs a fighter and then plays on needs that fighter to keep a Life, or step 1 stops the sim: for example the hits part's `test_stale_moves_weaken_and_a_ko_clears_them` needs `lives` 2 or more.

---

## C. Change log

| # | Old → new | Source | Conf. |
|---|---|---|---|
| 1 | §1.1: "a smash key", chord rule → Ultimate's flick rule and right stick; the pad layout; stick jump; two-button short hop; the hold buffer | [01]; controls part | SURE / LIKELY |
| 2 | §1.1: — → movement, ledges and respawn by Ultimate's rules, with sword-band numbers | [06], [07], [08]; movement-ledge part | SURE / LIKELY |
| 3 | §1.1: "Damage %, knockback formula, launch, hitlag, hitstun, tumble, DI, Sakurai angle" → all of Ultimate's hit maths, staling to the flipper | [02]; hits part | SURE |
| 4 | §1.1: — → the sweep, glancing blows, invincible targets, the bubble before the body, three hurtbox capsules | [09]; boxes-data part | SURE (rules), our pick (sizes) |
| 5 | §1.1: "knockdown and getup" → missed tech: 25-frame bound, lying, 2 locks, forced getup at 220 | [05]; defence part | SURE (220; the bound inside it unverified) |
| 6 | §1.1: shield and dodge lines → + regrowth wait, poke, tilt and lock, shieldstun cancel, both pushbacks, out-of-shield jump and up smash, the break chain, the directional air dodge, waveland, spot-dodge cancel, dodge staling | [03]; defence part | SURE / LIKELY |
| 7 | §1.1: "KO at the blast zones, Lives, a winner" → the top-line rule, 3 Lives, the match ends at the last KO, a draw | [08] | SURE / LIKELY |
| 8 | §1.1: HUD → % to 999.0 in Ultimate's colours, ×N above 5 Lives; shake and flash at Ultimate's thresholds; overlay green for invincible | [08] #27, #28, #37 to #39; [09] | SURE / LIKELY |
| 9 | §1.2: stale moves, rage, SDI, LSI, jab lock, crouch cancel, balloon, gravity boost, bounces, sweep, capsules, short-hop ×0.85, 1v1 ×1.2, 4-player hitlag, hitstun cancel, dodge staling, up smash out of shield, teeter "M2" → wave 1 | task rule 3; [02], [03], [05], [07], [09] | SURE |
| 10 | §1.2: parry, clanks, teching, getup options, ledge attack, footstools, specials, set knockback, multi-hits, per-part hurtboxes on the rig and more → "wave 2, docs/PARITY.md", one line each (48 lines from all parts) | task rule 4; every part | n/a |
| 11 | §1.2: match timer, KO credit "M5"; camera and magnifier "M8" → wave 2, with Sudden Death, magnifier damage, radar, Finish Zoom, star KOs, the countdown, HUD extras, CPU levels | [08] | SURE |
| 12 | §1.2: "per-player control layouts, right-stick smash" → right stick in wave 1; layouts wave 2 | [01] | SURE |
| 13 | §1.2: crawl → wave 2 (no sword class has one so far) | [07]; movement-ledge part | SURE |
| 14 | §1.2: — → the "wave 1 must not block wave 2" list | task rule 4 | n/a |
| 15 | §1.3: whole-degree angles → hundredths; % in thousandths | hits part | n/a |
| 16 | §1.3: — → per-fighter numbers in the sword band; heights and fall speeds move (the owner picks option A or B) | PLAN §3; movement-ledge part | P |
| 17 | §1.3: "A new input bit, SMASH" → the controls part's 6 rows | [01] | SURE / LIKELY |
| 18 | §1.3: — → three hurtbox capsules; the part order body, legs, head | [09]; boxes-data part | SURE (rule), our pick |
| 19 | §1.3: "Once the match is decided, a KO no longer takes a Life" → the match ends at the last KO; a KO always takes a Life | [08] #35 | SURE (ends); stopping at once unverified |
| 20 | §1.3: — → a same-frame double KO is a draw (−2) until Sudden Death | [08] #11 | SURE (Ultimate's rule) |
| 21 | §1.3: — → respawn protection is invincibility (`invincibility`, `invincible()`) | [08] #18, #19; [09] | SURE |
| 22 | §1.3: — → the top line needs a fast upward launch | [08] #20 | SURE (rule), LIKELY (number) |
| 23 | §1.3: — → Melee's same-frame hit order and hitlag rule, marked unverified | [MH], [ME]; hits part | unverified |
| 24 | §1.3: — → table of built behaviour that changes, with its nine old tests named | [06], [07], [08]; movement-ledge part | per row |
| 25 | §1.3: — → where wave 1 stops short, and why | task | n/a |
| 26 | §1.4 item 6 → + blue intangible, green invincible | [09] | SURE |
| 27 | §1.4: — → item 12 (right stick, stick jump, F9), item 13 (side by side with Ultimate) | [01]; PLAN §3 | n/a |
| 28 | §1.4: "46 tests pass" → + only the nine named in §1.3 are edited | task rule 6 | n/a |
| 29 | §9: "Because only presses count" → the hold-buffer reason | [01] §1.4 | SURE |
| 30 | §9 old rules 8, 10, 11: Smash + left stick → right-stick smash (`C_*`), one frame later | [01] §1.2 | SURE |
| 31 | §9: — → rule 2, neutral while frozen, in hitstun or dizzy (no DI, SDI or mashing) | ours | n/a |
| 32 | §9 old rule 5: a fresh sideways push out of tumble → stick toward centre (no flick exit) | [02], [07] §1.7 | UNSURE that Ultimate has one, so not built |
| 33 | §9 old rule 9: Shield on the ground → only in IDLE, WALK, CROUCH, TURN, TEETER, RUN | [01] §1.7; [07] | LIKELY / SURE |
| 34 | §9 old rule 14: drop from any ground state → IDLE, WALK, CROUCH, TEETER | [07] §1.9 | LIKELY |
| 35 | §9: full hop 76 px, short hop 37 px → about 70 and 33 px | movement-ledge part | P |
| 36 | §9: ranges 36, 42, 40, 46, 41 → 35, 41, 39, 45, 40 | boxes-data part | model |
| 37 | §9: "never rolls, dodges, charges, DIs, chases" → + never SDIs, LSIs or mashes; CPU levels wave 2 | [08] | n/a |
| 38 | §9: — → running notes for SKID, the dash back and TURN; the ledge push after the grab animation | [06], [07]; movement-ledge part | LIKELY / SURE |
| 39 | §10: `test_the_winner_stays_the_winner` → `test_the_match_ends_at_the_last_ko` | [08] #35 | SURE |
| 40 | §10: `test_a_ko_takes_a_life_and_clears_percent` → + `invincibility` 0 | follows 21 | n/a |
| 41 | §10: `test_last_fighter_standing_wins` → −2 named as the Sudden Death stand-in | [08] #11 | SURE |
| 42 | §10: — → two bot tests; a fourth run in the top-line test (directional air dodge) | follows 30, 31, 22 | n/a |
| 43 | §10: `test_a_bot_match_ends_with_a_winner`: "0 or 1" → "not −1" (a draw is a result) | follows 20 | n/a |
| 44 | §10 / §14: `test_getup_gives_no_free_hit` → dropped | [05] §1.4 | SURE |
| 45 | §11: nobody edits today's tests → except the nine edits, by Track A | task rule 6 | n/a |
| 46 | §11 Track A: 5 deliverables → 6 (the movement step; the new `Fixed` and `Combat` functions; hurtboxes, sweep, shield, dodges, lying, invincible targets, the match end) | all parts | n/a |
| 47 | §11 Track B: "the 64 entries" → every entry of §3.3; every hitbox with `id` and `flip` | boxes-data part | n/a |
| 48 | §11 Track C: — → the wanted animations of §8.6 | movement-ledge part | n/a |
| 49 | §11 Track D: input_reader → the controls part's text and F9 | [01] | SURE |
| 50 | §11 Track D: overlay → hurtbox capsules, blue and green, hitbox capsules, the bubble, `guard_hits`, `dodge_stale`, `locks` | [09]; boxes-data and defence parts | SURE |
| 51 | §11 Track D: the 26 px bubble → `shield_circle()` | [03]; defence part | SURE |
| 52 | §11 Track D: HUD "white to red, Lives as dots, DRAW" → one decimal from thousandths, cap 999.0, white through red to maroon (darkest at 300 %), a shake on hit, icons with ×N above 5, "DRAW - press Enter" | [08] #37 to #39 | SURE |
| 53 | §11 Track D: shake "none under 60, 2 px from 60, 5 px from 120, flash from 150" → only on tumbling hits, medium from 125 KB, large from 175 KB, flash from 160 KB; sizes ours | [08] #27 to #29, N3 | LIKELY (values), UNSURE (units), sizes not found |
| 54 | §11 Track D: — → dust at each `bounce`; the loop keeps stepping after the match ends; the respawn drawing and the blink | [05]; [08] N1 | SURE / LIKELY |
| 55 | §11 Track E: HOW_TO_TWEAK → + pad layout, right stick, stick jump, F9; what changed from M1; `id`, `flip`, `x2`, `y2`, `next_from_whiff`, the bands | controls, movement-ledge, boxes-data parts | n/a |
| 56 | §12.1: "Knockdown with no tech feels harsh (20 frames, safe 23)" → the 220-frame lying risk, at the top | [05]; defence part | SURE |
| 57 | §12.1: "The air dodge frame counts are from memory" → removed (Ultimate's found); "Numbers marked unverified" row | [03] §1.10 | SURE |
| 58 | §12.1: "angles in whole degrees, DI has 21 steps" → the straight-step trig row | hits part | n/a |
| 59 | §12.1: ledge KO "75 %" → about 72 %; shields row: "Grabs come next (M2)" → wave 2, with the regrowth wait and the break chain | boxes-data model; [03] | model / SURE |
| 60 | §12.1: — → 31 new rows from all parts (the movement step, scratch fields, units, overflow, slides, bounces, hitlag, shield poke, bubble height, trades, Melee's order, speed-up, respawn length, the stop, the draw, invincible freezes, the air dodge above the top line, run-off drift, falling through, skating, edge classes, hurtbox sizes, art, research conflicts, M1 habits, two models, five controls rows) | all parts | n/a |
| 61 | §12.2: 6 steps → 7 (the movement step right after the swap; one model rerun at the end) | task rule 6; movement-ledge part | n/a |
| 62 | §13: `Sim.step()` order → + stop when `winner()` is not −1, shield hits first, hitlag and stale-queue steps | [08] #35; hits part | SURE |
| 63 | §13: "'Is the match decided' is worked out once per frame" → `winner()` never stored | follows 19 | n/a |
| 64 | §13: — → about 30 lines from all parts (units, trig, integer factors, balloon, touch maths, tunable divisors, movement literals, scratch fields, resets, `kb_speed` exceptions, shield records, invincible targets, the top line after the decay, mashing, edge stops, mirrors) | all parts | n/a |
| 65 | §13: "Nothing old changed" → the nine edits only; 23 then 40 swapped constants; the ledge test differs as §4.7.8 says | movement-ledge part | n/a |
| 66 | §14 lead-in → two integer models, "not rerun" marked | hits, boxes-data parts | n/a |
| 67 | §14 #1: 0 to 36 px, "DI escapes only at the last 3 px" → 0 to 35 px; DI does nothing to a jab; SDI may | [02]; boxes-data part | SURE / model |
| 68 | §14 #2: `nair` 22, `fair` 0 to 41, `bair` 7 to 41 → 21, 0 to 40, 10 to 40; not rerun with the 33 px short hop | boxes-data part | model |
| 69 | §14 #3: chord rule, windows to 0 → the controls part's text | [01] | SURE |
| 70 | §14 #4: "nothing punishable" → `fsmash` punishable at 0 and 5 %; owner decides | [02]; boxes-data part | model |
| 71 | §14 #5: `utilt` 20 to 45 px up → 23 to 58 px | boxes-data part | model |
| 72 | §14 #6: 133 / 75, 124 / 124, 150 / 69 and 144 / 66, 141 / 79, 88 / 45 → 130 / 72, 122 / 122, 148 / 68 and 142 / 65, 138 / 78, 86 / 43 | boxes-data part's model | model (±1) |
| 73 | §14 #7: `usmash` missed 25 → 27; blocked 8, 8, 13 / 5, 5, 5 → 8, 10, 13 / 5, 5, 7; tilts 3 to 5 → 0 to 5; the 12 kept as a lower bound | boxes-data, defence parts | model |
| 74 | §14 #8: "Dizzy 400 − %, at least 60" → no minimum; the whole break chain, 552 frames at 0 % | [03] §1.7; defence part | SURE (chain), LIKELY (63, 56) |
| 75 | §14 #9: "cannot be hit from the frame he starts to get up" → gets up within 220 frames, safe for 22 of 29 | [05] §1.3, §1.4 | SURE |
| 76 | §14 #9: free frames ≥ 10 → ≥ 9; knockdown bands → bounce bands | [02], [05]; hits part | model |
| 77 | §14 #10: 7, 11, 15, 16 → 7, 12, 16, 20; 4 fighters 7, 11, 15, 18; `jab3` about 13 | [02] §1.4; hits, boxes-data parts | SURE |
| 78 | §14 #10: "never alive and invisible" → except the 60 frames after a KO | [08] #14 | LIKELY |
| 79 | §3.3: `lives` src I → U | [08] #1 | SURE |
| 80 | §3.3 Still unverified: — → 7 match lines; one list, in groups by part | [08] | unverified |
| 81 | §5 step 1: — → stop once `winner()` is not −1 | [08] #35 | SURE / unverified timing |
| 82 | §5 step 8: `decided` → removed; the top line skips a directional air dodge | [08] #20; defence part's slide | SURE / LIKELY |
| 83 | §7 / §8.1: the movement-ledge part's field `invincible` → `invincibility`, beside the function `invincible()` | Godot 4.7.2 parse error, checked | SURE |
| 84 | §8.2 `winner()`: "the sim keeps stepping, the winner can still move" → `step()` only counts frames | [08] #35 | SURE |
| 85 | §8.2 events: — → `bounce` | [05]; hits part's question | n/a |
| 86 | §8.6: `victory` only in IDLE → in any state once the match is over | follows 19 | n/a |
| 87 | COMBAT.md: intro, §0, §1, §3, §4 intro, §4.1 to §4.11, §6 corrected from the parity files ("MVP:" notes where wave 1 differs; the hold buffer replaces "presses only") | [01] to [09] | per row |
| 88 | smash_ultimate.md §11: the gaps that round 8 found struck, with pointers; new gaps listed; corrections to §2 to §9 listed by line | [01] to [09] | per item |

---

## D. Questions

**To the editor (who applies every part)**
1. §1.1 to §1.4, §9, §11, §12, §13 and §14 here already merge every part's lines for them: controls B.1, B.6, B.8 to B.11; hits B.1, B.8 to B.11; defence B.11 to B.16; boxes-data B.1, B.2, B.8 to B.11; movement-ledge B.1, B.10, B.12 to B.14. Apply those sections from here only, so nothing is applied twice.
2. **The field-name clash** (B.3) breaks the build as written: Godot refuses a field `invincible` beside a function `invincible()`. Proposed: field `invincibility`, function `invincible()`. If you prefer the movement-ledge part's field name, drop the function and make §5 and the overlay read `invincible > 0` instead.
3. **Hurtboxes:** the hits part's §1.3 row and §1.2 line say one 14 × 40 box in wave 1; the boxes-data part gives three capsules and wrote the §5 text for them. A follows boxes-data (closer to Ultimate, and it owns the boxes). If you pick the hits part's box, change one §1.1 line, two §1.3 rows, the §1.2 line on hurtboxes, the §11 overlay and the §12 hurtbox rows. The hits part's `test_sweep_hits` and the boxes-data part's `test_touch_is_capsule_distance_less_the_glance` test the two designs: keep one.
4. **§14 and the KO test** have two models' numbers. A uses the boxes-data part's (its data is what Track B writes). The KO test's text is the boxes-data part's (130); the hits part's 128 used today's data.
5. `docs/PARITY.md` does not exist yet. Proposed: you create it from §1.2's wave-2 lines when you apply this file (the owner may say otherwise, item 9 below).

**Hits part**
1. §5 step 8: please drop `decided`. With step 1 the sim stops once `winner()` is not −1, so `decided` is always false there and a KO always takes a Life. Your §1.3 row "(changed) Once the match is decided…" goes; mine replaces it.
2. The top line: the defence part's directional air dodge puts its slide in `kb_speed`. From the top platform a full hop and a double jump (70 + 70 px) and an upward air dodge (about 42 px) pass the top line by about 8 px at 2249 upward: the rule would KO him. Add `and not (state == AIR_DODGE and dodged == 2)` (B.2), and the fourth run in your test (B.5).
3. Your question 1: keep the top-line rule inside §5 step 8. The view never calls `outside_blast_zone()`, so §8 needs no change.
4. Your question 4: yes to a `bounce` event (B.4). The view cannot tell a bounce from the state alone (TUMBLE stays TUMBLE).
5. Your question 5: taken. The HUD shows `percent / 100` tenths, cut; the flash is at 160 KB (§11, Track D).
6. A hit on an invincible fighter: does it enter the attacker's stale queue? Not found; please say which (it is on the B.1 list until then).
7. Tests that KO a fighter and play on need him to keep a Life (B.5), for example `test_stale_moves_weaken_and_a_ko_clears_them`.

**Movement-ledge part**
1. The field rename `invincible` → `invincibility` (B.3), in the places listed there.
2. Your scope-rest 1 (teeter and the ten lines): done in §1.2, with crawl as a wave-2 line.
3. Your scope-rest 2: one "Still unverified" list under §3.3, in groups by part; your §4.7.11 is its movement group, or stays with §3.3 pointing to it (B.1).
4. Your scope-rest 3: COMBAT.md §4.1, §4.2 and §4.10 are corrected in this pass (Ultimate's values, and "MVP:" notes where wave 1 changes ours). PLAN §3.2 and its M1 row are outside my brief: the owner, or whoever edits PLAN.
5. Your scope-rest 4 and 5: §12.2 step 2 comes right after the swap; the camera that points at the respawn platform is in §1.2's camera line.
6. Your B.10 (§9): taken, with the walk at 80 (so it teeters at an edge) and the hop heights. Rule numbers moved by one: your "Rule 3" is my 4, "Rule 10" my 11, "Rule 13" my 14.
7. The respawn rules are yours (§4.7.9); I dropped my own copy. My only additions are the match end, the field name and the §8.6 `victory` line.

**Defence part**
1. Your B.11 to B.16 are in A (§1.2, §11, §12, §13, §14).
2. §14 target 7 keeps the 12-frame lower bound, as you asked. Please rerun its "Blocked" numbers with the fresh ×1.05.
3. `test_getup_gives_no_free_hit` is dropped; your `test_lying_lasts_220_frames_then_gets_up` checks target 9.

**Controls part**
1. Your B.1, B.6, B.8 to B.11 are in A. Two of your §1.2 rows left: up smash out of shield, and shield lock and tilt (the defence part builds them in wave 1). Your ledge row is now only the ledge attack: the movement-ledge part took the tap-up ledge jump into wave 1.
2. The CPU's smash is `InputFrame.pack(InputFrame.SMASH, 0, 0, c)` on one even frame, then let go. Please confirm it gives `fsmash` or `usmash` one frame later with the left stick neutral.

**Boxes-data part**
1. Your B.1, B.2, B.8 to B.11 are in A; §9's ranges use your 35, 41, 39, 45 and 40 px, and rule 12's `abs(dx) <= 34` stays.
2. Your A.6 (§8.6): the winner shows `victory` in any state once the match is over (B.4), not only in IDLE.
3. §3.3: `lives` src I → U (B.1).

**Only the owner can decide**
1. A missed tech leaves a fighter lying up to 220 frames (3.7 s), open to hits, because the getup options are wave 2. (a) Keep it; (b) bring Ultimate's neutral getup by input into wave 1 (stick up or a Shield press after the 25-frame bound: the same 29-frame getup); (c) lower `down_frames` for playtests. Recommended: (b), with the defence part.
2. A same-frame double KO on the last Lives: a draw until wave 2 (recommended: Sudden Death needs the closing camera), or Sudden Death now?
3. The fight freezes on the last KO (Ultimate's time to "GAME!" was not found). Acceptable?
4. Magnifier damage (1 % a second off screen, up to 150 %) belongs to Ultimate's camera bubble, so it is wave 2. Want it now, counting "off screen" as "the arrow shows"?
5. PLAN §3.1 differs from Ultimate: 2 Lives with a 3-minute timer (Ultimate: 3 stocks, no limit); a % tie-break on time-out (Ultimate has none); KO credit within 300 frames (Ultimate: 3 minutes, grabs count); "2 s of invincibility" (Ultimate: 1 to 2 s, shrinking). Which wins for the run's rounds?
6. Shields without grabs in wave 1. Accept, or bring grabs forward?
7. COMBAT §0: I removed "Only presses buffer" (Ultimate's hold buffer is adopted) and wrote that KO credit should follow Ultimate, with PLAN's 300 frames as your call. Veto either?
8. The respawn invincibility runs in a straight line from 120 to 60 over the 240 frames on the platform (Ultimate's curve not found). Acceptable?
9. Who creates `docs/PARITY.md` from §1.2's wave-2 lines? Proposed: the editor who merges the parts.
10. The start countdown (3, 2, 1, GO!) is wave 2, so a match starts at once, as Training mode does. Acceptable?

The other parts list their own owner decisions (heights A or B, `fsmash` at low %, the 1v1 rule, the walk art, the ledge-jump lockout and more); none of them changes this file's rules.

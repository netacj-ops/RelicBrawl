# MVP: the first playable fight

Corrected to Smash Ultimate on 2026-12-08 from docs/research/parity/; the changes are in docs/research/parity/fix/.

This is the building specification for the minimum viable product. Five developers build it in parallel and cannot talk to each other, so this file is the contract. Where it gives a name, a number or an order, use exactly that. Where it differs from `docs/PLAN.md` or `docs/COMBAT.md`, this file wins for the MVP and the difference is listed in §1.3.

Words used: **sim** = the simulation in `core/`. **view** = everything in `view/`. **sub-pixel** = 1/256 of a pixel. **frame** = 1/60 of a second.

---

## 1. Scope

### 1.1 In

Wave 1 is Ultimate's game, rule for rule, for everything listed here (PLAN §3; the research is in `docs/research/parity/`). What waits for wave 2 is in §1.2. What changes in the code that is already built is in §1.3.

- One fighter for every player: the Gladiator, weapon class `short_sword`, with numbers inside Ultimate's sword fighters' band (§3.2, §3.3), except what §1.3 names: `jab1`'s FAF and the longer sword's reach.
- All 15 normal attacks and the getup attack (§6.6), from data: `jab1`, `jab2`, `jab3`, `ftilt`, `utilt`, `dtilt`, `dash_attack`, `fsmash`, `usmash`, `dsmash` (with charge), `nair`, `fair`, `bair`, `uair`, `dair` (with landing lag and auto-cancel).
- Ultimate's controls (§2): its gamepad layout (shield on the triggers, grab on the bumpers; grab grabs (§2.4a)). Smash attacks by Ultimate's flick rule and Ultimate's right stick; on a keyboard the Smash key works as the right stick (§2.3). Stick jump on for gamepads (F9 turns it off), the short hop by two jump buttons, every stick action at Ultimate's threshold and window, and the hold buffer.
- Movement, ledges and respawn by Ultimate's rules (§4.7): the walk by the stick, the standing turn, the dash and the dash back, the run, the skid and the run turnaround; crouch, teeter, and which states stop at an edge; the jump's sideways speed, drift, the fast fall, falling through thin platforms, light and heavy landings; the ledge grab, the regrab timings and the getup decay, the lockouts, the hang timeout and the tap-up ledge jump; the respawn platform and the invincibility after it.
- All of Ultimate's hit maths (§5, §6): damage with stale moves and the fresh bonus, the 1v1 ×1.2 and the short-hop ×0.85; knockback with rage, crouch cancel and the cap; the launch with its decay, the tumble speed-up (balloon knockback), the gravity boost and the caps; knockback stacking; hitlag for both fighters with the player-count factor; hitstun, tumble and the hitstun cancel; floor, wall and ceiling bounces, grounded meteors and ground slides; DI, LSI and SDI; the Sakurai angle, angle 0 at high knockback, and the angle flipper.
- Hit detection (§5): the hitbox sweep between frames, glancing blows, intangible and invincible targets, the shield bubble tested before the body, and three hurtbox capsules (body, legs, head) in three postures, the stand-in for Ultimate's per-part hurtboxes (§5 says why).
- A missed tech (§6.6): the 25-frame bound, lying (he can be hit, at most 2 locks), Ultimate's four getup options from the bound's end (the getup, a getup roll either way, the getup attack), and the getup that comes by itself 220 frames after the bound (245 after the landing).
- Shield (§2.4, §6.6): hold, 50 HP, drain, regrowth after a 10-frame wait, a bubble that shrinks and can be poked through, tilt and lock, shield damage, shieldstun and its cancel after 10 blocked hits, pushback on both fighters, the 11-frame drop, jump and up smash out of shield (both also cut the drop short), and the whole break chain (flight, knockdown, dizzy with mashing, wake-up).
- Dodges: forward and back roll, the spot dodge and its attack cancel, the neutral and the directional air dodge with its waveland and its ledge grab, and dodge staling.
- KO at the blast lines (the top one only for a fast upward launch), 3 Lives, the match ending at the last KO, a draw, restart.
- Seven stages, each its own picture over its layout in `core/stage.gd` (`fable-refine`'s art in `art/stages/`): the usual main platform with two ledges, and the Drowned Causeway's walk-off floor from screen edge to screen edge (§1.3), and Ultimate's stage select before a fight, local or hosted online, with a Random tile; after a win, a rematch on the same stage or back to the stage select (§2.5, §11 Track D). The owner (2026-12-08, relayed by the supervisor): "also make 5 more maps with higs and b4 the game starts i want you to be able to select one linke in smash".
- Ultimate's camera (§1.3): it pans and zooms, from 528 to 384 world px wide, to keep every fighter on screen with room round him, eases there, frames a respawning fighter's platform, and never shows past its widest view, a tenth over the 480 × 270 the maps are painted for. The stage's layers follow it by their parallax. View only: online, each screen runs its own.
- A simple CPU opponent that is also the training dummy (stand still, hold shield, or fight: §9).
- HUD: each player's % with one decimal (to 999.0), turning from white through red to maroon as in Ultimate; the Lives (one icon and ×N above 5); an arrow at the screen edge for a fighter who is off screen but not yet KO'd; and a key hint (§2.5). Hit sparks, shield rings, dust and KO bursts from drawn sheets (`art/fx/`), and screen shake and flash at Ultimate's thresholds.
- Tuning from two data files with a reload key, and an in-game tuning panel.
- A debug overlay that shows hitboxes and hurtboxes (blue = intangible, green = invincible: Ultimate's training colours).

### 1.2 Out (later)

**Wave 2** is the next parity pass. Each "wave 2" line below is also a line in `docs/PARITY.md`, which tracks it until it is built. The number in brackets is the research file that holds the rule.

| Left out | PLAN milestone |
|---|---|
| The grab, built (§2.4a, `core/fighter_grab.gd`, `tests/core/test_grab.gd`): standing, dash, pivot and boost grabs, the shield grab 4 frames after shieldstun, the blocked attacker's lock. Left for later: the run-to-shield dash grab, grab boxes that need a hurtbox the grab may take (all three are taken), several targets in one box (the nearest wins) [04] | wave 2, docs/PARITY.md |
| Pummel, throws (the thrower invincible), grab release (ground and air), the mash, the 60-frame immunity, grab against grab (1 % each), the 3 %, the held fighter's 10 % of armour: built. Pummels and throws go stale, each with an id of its own after his last move (`Moves.grab_id`). Left for later: throws' own bystander hitboxes, the air release's exact arc (`capture_cut_y`, UNSURE) [04] | wave 2, docs/PARITY.md |
| The grab inputs, built: the Grab button, Shield + Attack together, Attack or Grab in the shield (the shield grab), Grab continuing a jab, the pivot grab in a run turnaround's first 4 frames. The shield lock is now Special held only (Grab in the shield grabs) [01, 04] | wave 2, docs/PARITY.md |
| Parry: its longer buffer (`just_shield_precede_extension` 20, UNSURE) [03, 01]. The parry itself is in (§2.4, `tests/core/test_parry.gd`): the first 5 frames of the drop, no shield damage, intangible, hitlag +14 attacker / +11 defender (a thrown weapon: -1 defender, its thrower none), push ×0.15, acts at once after its shieldstun, none within 3 frames of a block | wave 2, docs/PARITY.md |
| Up special out of shield and out of the shield drop [03] | wave 2, docs/PARITY.md |
| The shield lock by holding both shield buttons (the stick then only tilts the shield). Both triggers are Shield, and `InputFrame` has no free button bit for a second one [03, 01]. Wave 1 locks only with Special or Grab (§2.4) | wave 2, docs/PARITY.md |
| Edge slip, built (EDGE_SLIP): grounded hitstun that carries a fighter off an edge with his back to it is a 26-frame slip with drift from frame 8; facing out, his hitstun goes on in the air (what Ultimate does there: UNSURE) [06]. Left: per-fighter lengths (24 to 30) | wave 2, docs/PARITY.md |
| Extra shield damage, unblockable hitboxes, and hits that leave the target dizzy [03, 09] | wave 2, docs/PARITY.md |
| A shield-break flight that is not intangible in the last 5 s of a timed match [03] | wave 2, docs/PARITY.md |
| Teching on the floor (in place, tech rolls) is built: Shield up to 11 frames before a tumble lands, 28-frame lock (`Fighter.TECH_WINDOW`, `TECH_LOCK`), 26 frames in place and 40 rolling, safe on 1 to 20 (`TECH_FRAMES`, `TECH_ROLL_FRAMES`). Wall and ceiling techs, the wall-jump tech, the tech after a footstool fall and the wall jump are built too (`Fighter.TECH_WALL_INTANGIBLE`, `TECH_CEIL_INTANGIBLE`, `WALL_JUMP`). An air dodge out of a tumble that meets the floor in its first 15 frames is a tech too (`DODGE_TECH_FRAMES`) with Shield still held; after a tap up to frame 11, as any tech; on a wall or under the stage it is not yet [05] | wave 2, docs/PARITY.md |
| Lying face down. Wave 1 lies face up only: one pose, with Mario's face-up getup numbers [05] | wave 2, docs/PARITY.md |
| Reeling: a looks-only tumble, 30 % of the time from 100 % (needs `sim.rng`) [02] | wave 2, docs/PARITY.md |
| Ledge attack (Attack or Special on the ledge: 55 frames, intangible to the end of its hitbox, 9 %, 45°, BKB 90, KBG 20, does not clank) [06] | wave 2, docs/PARITY.md |
| Footstool, built: Jump in the air with his feet just over another fighter's head (12 px either side, 10 px above) is a full jump that keeps the air jump, 8 frames before the next; a grounded victim is frozen 20 frames (STOOLED; the length was not found), one in the air falls (TREAD_FALL), acting from frame 36 and lying down if he lands first; a move in progress carries on. Left: the short footstool, the 16-frame lock after an attack, the ledge-hanging victim, the shrinking repeats, the tech on TREAD_FALL landing. Wall jump and wall cling [06, 07] | wave 2, docs/PARITY.md |
| Crawl (22 of 83 fighters; no sword class so far) [07] | wave 2, docs/PARITY.md |
| Double traction (braking ×2 above some speed, in some states) [07] | wave 2, docs/PARITY.md |
| The 2 frames after a platform drop that still allow a down smash and a jump [07]. It needs a ground-attack window in the air, back on the platform; wave 1 drops at once (§4.7.6) | wave 2, docs/PARITY.md |
| The back-jump animation (stick back past 16 at take-off) [07] | wave 2, docs/PARITY.md |
| Specials (neutral, side, up, down) and their inputs; up special out of the dash, the shield and the jumpsquat; smash-input side specials (7, 8 or 9 frames by stick sensitivity) [01, 07] | wave 2, docs/PARITY.md (M4: the default Leap, M6: the 4 ability slots) |
| Specials' movement: special fall with its landing lag and drift cap, turnaround and reverse specials, the edge cancel that a few specials have [07] | wave 2, docs/PARITY.md |
| Projectiles, reflectors, absorbers, counters; the projectile hit rules (no player-count hitlag factor, ASDI) and the projectile flags on hitboxes [02, 07, 09] | wave 2, docs/PARITY.md |
| Three taunts by D-pad direction (up, side, down) [01] | wave 2, docs/PARITY.md |
| The A+B smash option and its switch; the 10-frame lockout of the right stick's Tilt and Special modes [01]. The modes themselves are built (decision 159, §2.2). The A+B smash waits because the reader would need a delay or a memory so that A a frame before B is not a jab, and Special does nothing yet | wave 2, docs/PARITY.md |
| Angled side tilt and side smash (stick past ±36, 0.28) [01] | wave 2, docs/PARITY.md |
| Per-move jab types: the held jab loop (some jabs repeat their first hit while Attack is held, until it connects) and the rapid jab (pressing Attack again during the early hits starts it, holding keeps it going, letting go plays the finisher) [01] §1.6. Wave 1's sword has only the three-hit combo (§2.3) | wave 2, docs/PARITY.md |
| A short-hop aerial with Attack a frame before Jump (`attack_jump_mini_attack_enable_frame` 1; meaning unverified) [01] | wave 2, docs/PARITY.md |
| Stick sensitivity per player, and named control profiles that go with a player rather than a seat (PLAN §3.6, §8.5) [01]. Remapping and stick jump per device are in (§2.2), saved for the machine in `user://controls_2.json` | wave 2, docs/PARITY.md |
| Set knockback and set weight [02, 09] | wave 2, docs/PARITY.md |
| Autolink angles 362 to 368 (multi-hit moves that carry the target) [02, 09] | wave 2, docs/PARITY.md |
| Electric hits (hitlag ×1.5), flinchless hits (windboxes), trip chance, and ASDI with the hits that have it (electric, paralyze, crumple, autoshift) [02, 09] | wave 2, docs/PARITY.md |
| Armour on the moves, with Ultimate's damage and knockback thresholds [02, 09]. The heavy armour rule itself is built (the `armour` field, §3.1; decision 81), and the slow ground moves have it by weight (ours: Knight and Jarl the most, Shaolin and Shinobi none; tests/core/test_armour.gd has the table) | wave 2, docs/PARITY.md |
| Multi-hit moves: rehit rates, part groups, per-hitbox hitstun, SDI and shieldstun multipliers, SDI ×1.15 after every 5 hits in a row [02, 09] | wave 2, docs/PARITY.md |
| Ground and air masks on hitboxes (and the bit that lets a hitbox miss a lying fighter); hurtbox-part masks [09] | wave 2, docs/PARITY.md |
| Attack height, and the flinch animation it picks [09] | wave 2, docs/PARITY.md |
| Intangibility or invincibility on single parts inside a move (an intangible head in an up tilt) [09] | wave 2, docs/PARITY.md |
| Exact hurtbox sizes per warrior, hurtboxes that follow the animation, and hitboxes that follow the weapon frame by frame (bone positions, PLAN §12.4) [09] | wave 2, docs/PARITY.md |
| Glancing-blow sparks and sound [09] | wave 2, docs/PARITY.md |
| Clanks and rebounds, built for grounded attacks (`Sim._resolve_clanks`): hitboxes that touch clank, within 9 % both rebound, else the weaker; both freeze for the stronger hit's hitlag and can't hit each other that frame; rebound floor((d + 4) x 15/8) frames, at most 58. Aerials never clank. Left: projectiles, transcendent and trample hitboxes [09] | wave 2, docs/PARITY.md |
| The 20-frame stop against a wall or ceiling for a slow tumble, and the real rule for the 2 to 20 frame bounce hold [02, 05]. The stop needs its own state; wave 1 just stops him against it (§6.3) | wave 2, docs/PARITY.md |
| The match timer, time-out (most Lives wins, then Sudden Death), Time matches and their scoring [08] | wave 2, docs/PARITY.md |
| Sudden Death: only the tied players, 1 Life each at 300 %, the camera closing in [08]. Wave 1 calls a same-frame last KO a draw (§1.3) | wave 2, docs/PARITY.md |
| The magnifying glass and its damage (1 % a second, up to 150 %), the radar, the pause camera [08]. The camera that follows the fight, and frames a respawning fighter's platform, is built (§1.3) | wave 2, docs/PARITY.md (M8: real stages). Wave 1: edge arrows |
| The meteor blast line (a spike at 3 u a frame or more KOs about 25 u under the camera's edge) [02, 08] | wave 2, docs/PARITY.md |
| Finish Zoom on a game-winning hit, Special Zoom, star and screen KOs [08] | wave 2, docs/PARITY.md |
| KO credit and self-destructs (the last fighter to hit or grab you, cleared 3 minutes after you land) [08] | wave 2, docs/PARITY.md (Gold: M5) |
| The start countdown (3, 2, 1, GO!) and entrances; "GAME!"; Ultimate's pause (its camera, quitting with L + R + A) [08]. Wave 1 starts at once, as Training mode does, and its pause is a panel: Resume, Controls, Menu (§2.5) | wave 2, docs/PARITY.md |
| HUD extras: the % smokes from 120 %, a KO'd fighter's meter bursts, the scorer's meter flares, the 1-on-1 stock pop-up [08] | wave 2, docs/PARITY.md |
| CPU levels and Ultimate's training-dummy behaviours (walk, jump, evade; DI and SDI none, a little, a lot) [08] | wave 2, docs/PARITY.md (a real bot: M5) |
| Hit zones that change damage (head ×1.2, legs ×0.85; PLAN §3.4) and armour plating. Ours, not Ultimate's: wave 1 records the part hit but changes no damage | M6 |
| Rollback netcode, online play, SyncTest | M3. Online play has since been built: `docs/net/DESIGN.md` |
| Gold, results screen, lobby, a real bot | M5 |
| Loot, relics, more weapon classes, the Armoury | M5 (thin loop), M6, M7 |
| More warriors, stage layouts beyond the two (six stages share the usual one, the causeway has its walk-off, §1.3), hazards | M5, M8, M9 |
| Move editor, replay files, training speeds | M2, M5, M10 |
| Sound and music. The MVP is silent: hits are carried by the freeze, the sparks and the shake | M4 (feel checklist, PLAN §3.7) |
| A key to set a fighter's % for testing | M2 (training mode). Until then: hit the standing dummy up to the % you want |

**Wave 1 must not block wave 2.**
- New states are only appended to `Fighter.State`.
- KNOCKDOWN keeps its down timer in `stun`, so teching and the face-down getups plug into it.
- `invincible()` and §5's invincible-target branch will also protect a thrower.
- The clank pass sits between "find grabs" and "find hits" (§5; [09]).
- The `GRAB` and `SPECIAL` bits exist and are buffered.
- Every hit already records the hurtbox part it touched.
- `winner()` −2 is where Sudden Death will start.
- The `ko` event carries the player, so KO credit can be added to it.

### 1.3 Decisions that differ from the other docs

**(a) Decisions**

| Decision | Why |
|---|---|
| Wave 1 takes all of Ultimate's rules for the states it has. Everything else is wave 2: one line each in §1.2 and in `docs/PARITY.md`. Two rules of wave-1 states wait for wave 2 by name, as the wave split for this spec sets them: the parry (the first 5 frames of SHIELD_DROP) and teching. (The getup options while lying were the third; the owner brought them into wave 1, row below.) Four more wait because each needs a new state or a new input bit, and their §1.2 lines say so: the 2 frames after a platform drop, a slow tumble's stop against a wall, the edge slip and the both-shields lock | The owner's rule (PLAN §3): combat parallels Ultimate, with no stand-ins. The two named rules are owner questions (§12.1): each can move into wave 1, as [03] §1.6 and [05] §1.3 give them |
| A value Ultimate's sources give (SURE or LIKELY in the research) is used as it is. A value or rule nobody found is a tunable starting value or our pick, marked `unverified` in §3.3 and listed under "Still unverified" | So every number is Ultimate's, or visibly waiting for Ultimate's |
| Per-fighter numbers sit inside Ultimate's sword fighters' band, marked P (our pick) in §3.3. Fall 1.68 u, fast fall 2.689 u (1.6 × fall, Ultimate's ratio), short hop 16.23 u, full hop 33.64 u, double jump 33.64 u. Gravity 0.097 u, the owner's pick | PLAN §3. Fall, fast fall and heights were the reference fighter's (Mario), outside the band, and gravity stayed Mario's 0.087 u so the KO numbers of §3.2 stayed. Then the owner found him floaty (2026-12-08, relayed by the supervisor session: "also he feels a little to floaty in his jump and air time", then "not by much"). So gravity +10 % (47 → 52), the fall speeds +6 % (846 → 900, 1354 → 1440), and every take-off speed rises so its height stays (`short_hop` 928 → 977, `full_hop_rise` 897 → 944, `air_jump` 1325 → 1395, `LEDGE_JUMP_RISE` 1410 → 1484, `shield_break_pop` 1400 → 1474). Air time, before → after: full hop 53 → 51 frames, short hop 39 → 37, with a fast fall 38 → 36 and 27 → 26, full hop and double jump 75 → 71. A launch's gravity boost grows with gravity (§5, 34 → 59), so the KO % move a little. The air-time windows of `test_full_hop_is_about_two_body_heights`, `test_short_hop_when_jump_is_let_go_during_jumpsquat` and `test_fast_fall_times_match_ultimate` move with the times. The tests that pin a fall or a flight take the new numbers (`test_ledge_jump_rises_its_own_height_and_lands_on_the_stage`, `test_grab_only_while_moving_down`, `test_a_floor_bounce_keeps_a_launch_that_points_up`, `test_shield_breaks_into_dizzy`, `test_directional_air_dodge_moves_and_has_more_landing_lag`, `test_directional_air_dodge_grabs_a_ledge_from_frame_25`, §10). Example 1's tests keep its gravity 47 and fall 846 (§6) |
| `walk_speed` is 618 again, its value before the change (src P, §3.3). The owner picked 256 on the morning of 2026-12-08 ("Slow it to fit", relayed by the supervisor session at about 08:30) and took it back that evening ("bring the old speed back", relayed by the supervisor session). Full stick walks 1.15 u (4.83 art px) a frame, 66 % of the run (943) | The owner's choice. The 3D `walk` is again the one drawn for 618 (`"ground"` 4.83, §8.6) until a refine pass remakes it. It is a tuning value: the panel (§8.8) changes it. **2026-12-22:** on clips of the walks the owner said "Yes, slower": Warchief 288, Knight 280, Gladiator 264, Ronin 288 (content/fighters); runs and dashes stay |
| The Gladiator's sword gets a little longer, and so does its reach. The owner (2026-12-08, relayed by the supervisor session): "make his sword a little longer so it look better" (about 19:15), then "Reach farther too" over "Look only" (about 19:25). `fable-refine` makes the longer blade and proposes the matching hitbox changes as a table. Once the owner OKs its sample, the coordinator writes the new reach into the move data (§3.2 and `content/moves/short_sword.json`), and the art follows the data (§12.1) | The owner's choice, made knowing it is a gameplay change: more range than §3.2's numbers, which may leave Ultimate's sword fighters' band. The owner OK'd the sample ("Yes, do all 37"), and the reach landed with `fable-refine`'s strips: 15 hitboxes of 13 moves in §3.2, each sword move's far hitbox about 2 game px further out along the blade (`dtilt`'s and `dsmash`'s also 1 px lower) and `nair`'s radius 2 larger. The near hitboxes, and `jab2` and `dash_attack` (shield bashes), are unchanged |
| No thin platforms: the stage is the main platform alone, as on Ultimate's Final Destination. The owner (2026-12-08, relayed by the supervisor session): "also no more platforms" | The owner's pick. The thin-platform rules stay (§4.7.6, and the CPU's rule 15 in §9) for the stages that will have platforms. Their tests put the three old platforms back (`tests/core/stage_fixture.gd`, §10) |
| The Drowned Causeway is a walk-off stage, and the only one: its floor runs from screen edge to screen edge (main platform [0, 200, 480, 240] px, no thin platforms) and its ends are no ledges. The owner (2026-12-09, relayed by the supervisor): "also no the map should look lie the tittle card u made and like elden it should go all the way to the edge of the screen", then, picking for the other stages: "a walk-off map for variety, and the others keep their ledges". The rest is Game's pick (2026-12-10). A walk at any push and a run go off either end (§4.7.5): no teeter there, nothing holds him on. A skid, an attack and the other Stop states still stop at an end, standing (IDLE, never TEETER). No ledge grab at the ends (§4.7.8). The side blast lines sit 240 px past the ends, −240 and 720 px: the tuning's −150 and 630 moved out by the 90 px the floor runs past the usual ledges, so `blast_left` and `blast_right` (Stage, §3.3) move them on every stage alike. The top and bottom lines are every stage's (−150, 410). The spawns (150, 210, 270, 330 px) and respawn points are the usual ones, on the floor and on the screen; the floor's centre is 240 px on both. With no ledge to catch him, a fighter with his air jump gets back from about 135 px out at the floor's height and 110 px out 40 px under it (measured with the CPU, which drifts home and jumps as it starts to fall; §14 target 9 holds to 145 px on the ledged stages) | Ultimate's walk-off stages (Bridge of Eldin: "normally completely flat, reaching both side blast lines", SmashWiki) run the floor into the side blast lines, so walking off an end is a KO in itself, and they are banned in competitive play for it (https://www.ssbwiki.com/Bridge_of_Eldin, https://www.ssbwiki.com/Blast_line). The owner's floor ends at the screen over a drop. So the walk-off is kept: nothing holds a walker on, as nothing does on Ultimate's floor. But the side lines stay as far past the ends as they are past our ledges, so a walk off the end, or a launch near it, is never a free KO. Ultimate teeters at every edge, a grabbable one or not (https://www.ssbwiki.com/Teeter). A walk-off floor there has no edge before the line, so there is no teeter; ours follows the walk-off |
| The standing turn lasts 4 frames (`turn_frames`; it was 8). The owner (2026-12-08, relayed by the supervisor session): "also starting to walk from complete stop feels delayed" | The owner's pick, and it leaves Ultimate's turn: its sword fighters turn for at least 10 to 15 frames (sound cues in their turn scripts; the exact lengths were not found), walking locked as here. Measured from standing, a walk forward already moved on its first frame (the first whole pixel on frame 2) and reached full speed on frame 4, where Ultimate's walk takes 9 frames or more; a dash moves from frame 2, as on Ultimate. Only a walk the other way waited, for the turn: its walk drawing came on frame 9 and full speed on frame 10, now on 5 and 7. A dash back also shows the turn drawing while it stands still (§11) |
| Lying has Ultimate's getup options (§6.6): from the bound's end, Attack, Special or a Smash press is the getup attack, a sideways push a getup roll that way, up the getup. The owner (2026-12-08, relayed by the supervisor session): "also the nocked out resting thing when you get hit hard is kind aclunky and your rested for to long" | The owner's pick, out of wave 2. `down_frames` stays Ultimate's 220, counted from the bound's end (245 frames from the landing, as in Ultimate): his fighter who presses nothing lies as long, and any option gets him up on Ultimate's frame 26. Departures: one lying pose (face up, Mario's numbers), and the getup attack's +8 shield damage per hit is wave 2 with the other extra shield damage (§1.2). New drawings: `knockdown`, `down_wait`, `getup`, `getup_roll_f`, `getup_roll_b`, `getup_attack` (`fable-refine`) |
| The ledge grab box reaches as far as Ultimate's: 16 u (33.47 px) in front of his centre and 9.6 u (20.08 px) behind it, Mario's and Marth's `cliff_hang_data` (the 20 sword fighters reach 15 to 18 u in front). Its height, 16 to 48 px above the feet, stays our pick inside the sword band | The owner: "the ledge grab and snap doesnt feel like it grabs well enough". Our old reach, 20 px in front and 12 behind, was Ultimate's back reach, so falls 21 to 33 px out slid past the corner. Measured before and after over a 60 × 80 px grid of starts: grabs went from 271 to 475 facing the stage and from 135 to 271 facing away; nothing grabs while rising, and every frame number stays. The snap stays Ultimate's 2 frames (halfway, then exact). Ultimate covers it with a catch animation, an effect on the hand on its frame 2 and a sound on frame 3. The owner said "yes to both" (2026-12-09, relayed by the supervisor session) to a catch drawing and a hand effect, then "Yes, finish it" to `fable-refine`'s sample: the `ledge_catch` drawing (12 frames from the grab, §8.6) and the `ledge_catch` effect on the corner (§11). No sound yet |
| A Smash press new on a getup roll's `state_frame` 0 to 2 (`GETUP_ROLL_SMASH_FRAMES`) is used up, so RMB a step or two after A or D, while lying, rolls without a forward smash as the roll ends (§6.6 rule 1). Asked whether to keep the written rules or add this one, the owner (2026-12-09, relayed by the supervisor session): "Do what you think" | Our rule. Before it, both halves followed the written rules (the first option that fits; the hold buffer, §4.5), but a human's RMB and D pressed together are often a step apart (the review of the controls branch found it). A Smash press later in the roll waits as any press does |
| The air dodge with a direction carries its speed out of its slide, as Ultimate's does: the slide hands its end speed (`airdodge_end_speed`, 1.3 u) on to his own speed, its sideways part to air friction and its up or down part to gravity; he drifts again from its frame 25, and a landing in it slides on. Its pull is Ultimate's 7 u (`airdodge_pull` 15 px, was 2), its lengths are Cloud's, a neutral air dodge drifts from its frame 20, the rolls start fast and ease out, and stale intangible frames round as Ultimate's do (§6.6). The owner (2026-12-09, relayed by the supervisor session): "also the dodge is not like smash ult reference the internet for examples", then "ours is to short and you fall and you dont carry any momentum" | Ultimate's rules (the dodge research, research 03). Before, the slide stopped dead and he fell from a standstill: sideways he was 39.8 px out when free again, and straight up he rose 39.8 px at most. Now sideways 26.8 px when the slide ends and 167 px when free (Ultimate's model on our air physics: about 164), straight up 43.7 px (about 43). The slide itself (4.2 u a frame, 20 u, no gravity) and the landing lag are unchanged. The lengths follow §3.3's rule: Cloud's gravity and fall are ours (47 neutral, 79 sideways, 103 up, 64 down; they were Mario's 52, 86, 115 and 71). Ours, not known to be Ultimate's ("Still unverified"): the pull's and the rolls' exact curves, the stale hand-on speed (scaled with the slide; Ultimate's may stay 1.3 u), the waveland after the hand-on, and 91 frames at 45° up where Cloud's is 94. The tests that pinned the old numbers take the new ones (`test_rolls_take_ultimates_frames`, `test_dodges_go_stale_and_recover`, `test_directional_air_dodge_moves_and_has_more_landing_lag`, and `test_directional_air_dodge_grabs_a_ledge_from_frame_25`, which was `_24`; §10) |
| Keyboard 1 is the owner's mouse and keyboard layout: A and D move, W jumps and is up, S is down, Space shields and dodges, the left mouse button (LMB) attacks and the right one (RMB) smashes. The owner (2026-12-08, relayed by the supervisor session): "Mouse and Keyboard: A - Left, D - Right, W - Jump, S - Down, Space - Dodge/Block, Left Mouse Button - Jab/Light Attack, Right Mouse Button - Smash Attack" (his lines joined with commas), then "and i want you to be able to re map my own moves". So every player's keys and buttons can be remapped on the controls screen, and are saved (§2.2) | The owner's pick: Ultimate has no keyboard. Two departures follow from his words. W is both up and Jump, so keyboard 1 has stick jump on (Ultimate's tap jump, `TAP_JUMP`) and no Jump key: a tap of W is a short hop, W held through the jumpsquat a full hop. And LMB is a light attack (`light_attack`): while it is held, and as long as the sim may still use its press (a click made during lag waits up to `buffer` frames), the move keys give 86, the modifier's push, so LMB never makes a smash (91, 102), a dash (108) or a stick jump (89). The cost: while LMB is held W does not jump, Space + A or D does not roll, S does not drop through a platform, and the walk and the drift are about two thirds (§2.2). W + LMB is an up tilt (an up air in the air), S + LMB a down tilt, A or D + LMB a side tilt; the smashes are RMB's, aimed with W A S D. One Ultimate rule still makes a smash of LMB: A or D alone starts a dash, and Attack in a dash's first 6 frames is a forward smash (DASH rule 3). Keyboard 1's Special, Grab and Taunt stay K, I and T; J, U and L are free. Keyboard 2 and the gamepads keep their layouts. Remapping is local: the `InputFrame` (§8.7) and online play do not change |
| Knockback in thousandths, % and damage in thousandths of a %, angles in hundredths of a degree, trig as the 91-entry ×10000 table read with straight steps between whole degrees (PLAN §12.2 says 16 fractional bits) | Exact, and Ultimate's 9.74° DI, the ×1.05 fresh bonus and the five-decimal stale factors fit |
| `jab1`'s FAF stays 19, one frame under the sword fighters' lowest (20): a named exception to PLAN §3 | `timings.json` fixes its `len` at 18, nobody edits that file in the MVP, and `iasa` cannot pass `len`. The owner decides: allow `len` 20 (two more animation frames), or keep 19 (§12.1) |
| Move data is a flat list of hitboxes with `from` and `to` frames (PLAN §12.4 says windows) | The animations are already timed by `art/anims/timings.json`; windows add nothing yet |
| Hitlag is a counter on the fighter, not a state (COMBAT §3 lists it as a state) | The attacker must come back to the same frame of his attack |
| Input bits `SMASH` (right stick or Smash key), `JUMP_BOTH`, `TAP_JUMP` and a 3-bit right-stick direction (§8.7) | Ultimate's right stick, its two-jump-button short hop and its per-device stick jump. A keyboard maps onto them (§2.2) |
| The stick uses Ultimate's threshold and window per action, and a used flick is spent (COMBAT §4 and today's code: one flick, HARD 100 within 3, first frame at HARD) | Ultimate's own values ([01] §1.3). Built behaviour changes in `_read()`, the dash, the drop and the fast fall. No existing test changes for the thresholds: they push sticks from 0 to ±127 in one frame, past every threshold inside every window, and the slow push of `test_walk_speed_follows_the_stick` (40, 70, 95, 127) reaches 108 on its 4th frame, outside the dash's 2 |
| The buffer keeps a held button's press (COMBAT §0 and PLAN §3.6 said presses only; PLAN §3 asks for the hold buffer) | Ultimate's hold buffer ([01] §1.4). Built behaviour changes in `_read()`. No existing test changes: every held Jump in them is a press a jump has already used, and a used press is never pressed again |
| Button ages and waiting flicks do not grow in his own hitlag, so a tap made in a freeze comes out after it (§4.5). The owner approved it (decision 76, 2026-12) | Ours, as in traditional fighters: Ultimate's rule here was not found (nuance 19, LIKELY that its ages grow). Jab taps become even (§3.2) |
| Gamepad: Ultimate's Pro Controller layout (shield on the triggers, grab on the bumpers, Attack on the right face button), the right stick, stick jump on (today: shield on the bumpers, grab on the triggers, Attack on the bottom button) | Ultimate ([01] §1.1, §1.2). View only (`tests/view/test_controls.gd` reads it) |
| No chord rule | Ultimate has none ([01] Part 2). PLAN §3 rules out stand-ins |
| Hurtboxes are three capsules per fighter (body, legs, head) in three postures (stand, crouch, lie). PLAN's art table says the hurtbox stays 14 × 40 | Ultimate gives every fighter several hurtboxes, each with a part and a status ([09]). Standing, ours fill the old 14 × 40 box with rounded corners. Their sizes are our pick: Ultimate's were not found |
| A hit's part is the first touched hurtbox in the order body, legs, head. PLAN §3.4 says the highest multiplier wins, head first | The capsules overlap, so head first would make most chest hits head hits. In wave 1 the part changes no damage |
| Tuning is not part of the saved state | It is fixed during a match online; live changes are a local debug tool |
| `dodged` holds 0, 1 or 2 (2 = an air dodge with a direction) | The sim must know which kind of air dodge is running, and nothing else stored it |
| `hitlag_scale` multiplies the finished hitlag (§6.5) | So 0 on the slider really means no freeze |
| The match ends at the last KO. Once `winner()` is not −1, `step()` only counts `frame` (§5 step 1). A KO always takes a Life (the first draft played on after the win and stopped taking Lives) | Ultimate: the last KO ends the match ([08] #35, SURE). The time from that KO to "GAME!" was not found, so the fight stops at once (unverified). `winner()` can never change after the banner is up, and no saved field is needed |
| When the last fighters lose their last Lives on the same frame, it is a draw: `winner()` −2 | Ultimate plays Sudden Death ([08] #11, SURE). It needs the camera closing in (wave 2, §1.2); −2 is where it will start |
| After a respawn the fighter is invincible, not intangible: a new field `invincibility` and `invincible()` (today the respawn uses intangibility, `invuln`) | Ultimate ([08] #18, #19; [09]; SURE). A hit on him connects and freezes the attacker, but does nothing to him (§5) |
| A jump off the respawn platform spends no air jump: the Jump press, or tap up, that takes him off is a jump of its own at the double jump's speed, and he keeps his air jump (§4.7.9). The full audit's MOVE-2 offered (a) the press only drops him, or (b) this free jump, its pick. Asked about the audit's two picks, the owner (2026-12-09, relayed by the supervisor session): "yes to both" | The owner's pick. Ultimate jumps from the platform at once (its respawn status checks the air actions there), but whether that jump spends the midair jump was not found (*unverified*). Melee's code spends it: its respawn marks one jump used, and the jump from the platform is the midair jump. Before, the press took him off and was his air jump a step later |
| The top blast line KOs only a fighter launched upward faster than 2.4 u a frame (§5 step 8) | Ultimate's rule ([08] #20: the rule SURE, the number LIKELY). Anyone else may go above it and come back |
| Several hits on one target in one frame, and whether a new hit sets or keeps the hitlag, follow Melee | Ultimate's rules were not found ([MH], [ME]; unverified). Each is one place in §5 |
| The full audit's BOT-6 (the CPU attacks from its moves' reach) and BOT-7 (matches toward 2 to 4 minutes) are dropped: the CPU keeps the rules of §9 as they are | The owner, 2026-12-09: "drop this job". Branch `picks-bot` (one commit, BOT-6) stays on GitHub unmerged |
| Every screen is laid out at 960 × 540 and drawn at the window's own size (`display/window/stretch/mode` is `canvas_items`; it was `viewport`, drawn at 960 × 540 and stretched) | The owner (2026-12-21, on a still of the Warchief and the note that his detail needs it): "Yes approved". A strip drawn one px a game px looks as before; his sheets hold 2.26 px a game px |
| In a browser the game is scaled by fractions to fill the window (`display/window/stretch/scale_mode.web` is `fractional` in `project.godot`), black bars only where the window's shape is not 16:9; a window that is a whole multiple of 960 × 540 (1920 × 1080, say) still gets that whole number. Decision 169 (2026-12-18): the desktop build fills the window by fractions too (`scale_mode` is `fractional` for both), drawn with the Compatibility renderer like the browser. The owner (2026-12-09), asked whether the web build should fill the window with fractional scaling and keep whole-number scaling when the window fits it exactly: "yes to both" | The owner's pick (the full audit's WEB-7). A browser window is seldom a whole multiple of 960 × 540, so whole-number scaling left wide black borders round a small game. On the desktop F11's full screen on a 1080p or 4K monitor is a whole multiple, and every art pixel stays the same size |
| Ultimate's camera, out of wave 2 (§1.2), in `view/fight_camera.gd`. **Since 22 December 2026** (the owner: "a little too zoomed in", "with a better border", "more room for aerial off-map shenanigans"): nearest 384 × 216, widest 528 × 297 world px (`FRAME`: 24 px more at each side, 27 at the top), `ROOM` 80 / 76 / 64, the pictures' outer bands and a band of sky stretched that far (`StageView.stretch()`), the KO lines at −150, 630, −150 and 410 (since 28 December 2026). The numbers after this are the first version's. It frames every fighter with room round him (`ROOM`: 64 world px either side of his centre and above it, 56 below, so 36 under his feet), zooms in as they come together, up to 1.5 × (`MAX_ZOOM`: the nearest view is 320 × 180 world px), and eases toward that framing, 8 % of the way a frame (`FOLLOW`). Where a fighter's `BODY` (48 × 64 round his centre) would leave the view, the view widens fast, each edge up to 12 world px a frame (`CATCH_UP`), so it never cuts; a launch faster than that (a strong launch's first frames reach 56 px a frame) leaves the view, with his arrow. Its range is today's fixed screen, 480 × 270, its widest view: the blast lines' tuning ranges keep them off that screen, so it never shows past the stages' art or the blast area. A fighter past the range is framed at its edge, as Melee clamps him. A KO'd fighter leaves the framing until his platform shows (`RESPAWN_GONE`, frame 60); then his respawn point, where the platform comes down, joins it, eased (Melee's `ftCo_Rebirth_Cam`); the platform, his body and his tag with a margin over it (`Hud.RESPAWN_HEADROOM`) are kept in view like a BODY, up to `CATCH_UP` a frame (the visual audit, 2026-12-10). The respawn points are 76 px under the top, so his tag fits. An arrow shows as soon as any part of a fighter's BODY leaves the view, and his tag goes The stage's layers take their `parallax` share of its move and of its zoom; the HUD stays put; the arrows (§2.5) and the KO bursts take the view's edges. The owner (relayed on 2026-12-09 by the web-release session, then the supervisor session): "it should be like the smash ultimate camera" | The owner's pick, and Ultimate's behaviour ([08] #25 and N5: SURE). Its numbers were not found, so `MAX_ZOOM`, `ROOM`, `BODY`, `FOLLOW` and `CATCH_UP` are ours, on Melee's model (a box round each fighter, an eased look-at point; N5). Departures, each ours: Ultimate's camera is 3D, with per-stage distances, field of view and tilt; ours is 2D with one range for all six stages, and its layers are flat pictures scaled by 1 + (zoom − 1) × parallax. A body about to leave the view widens it fast, up to `CATCH_UP` a frame, never in one jump (Ultimate's rule for that was not found). No arrow for a respawning fighter: he is gone, or on a platform the camera brings in. The shake stays in screen px. The stage's art and the drawn fighters draw sharp bilinear (`view/sharp_pixels.gdshader`): each art px stays an even square and only its edges blend, over about one screen px. Nearest filtering under a zoom of 1.25 draws every fourth art px two screen px wide and the rest one, and shimmers as the view moves, PLAN §12.5's reason for a fixed screen. At the widest view the shader is nearest, so the fixed framing looks as before; only the far plate, drawn 5 % larger, has soft seams now. The paper doll and the effects stay nearest. The world node takes the camera's exact place, unrounded, and the project no longer snaps 2D drawing to whole px (`snap_2d_transforms_to_pixel` off): snapping rounds each layer's place in the zoomed world's units, so as the view panned the far plate stepped a screen px back and forth (`test_the_layers_glide_as_the_view_pans`). At the widest view the frames are the same as with it. View only: `main.gd` calls `follow()` once a sim frame, from this screen's sim, so online each screen has its own camera and a rollback's correction is eased like any move; nothing the sim, the inputs or the online code read comes from it (`test_the_sim_is_the_same_with_and_without_the_camera`). Still wave 2 (§1.2): the magnifying glass, the radar, the pause camera, Finish and Special Zoom, Sudden Death's closing in, the entrances. Ultimate's meteor blast line hangs under the camera's edge, so building it needs an edge the sim knows |
| Shield and Jump pressed on one frame give a plain jump: entering JUMPSQUAT drops a waiting Shield press (decision 95, §4.7). A Shield press made after the jump began still air-dodges at take-off, so wavedash-style inputs work | Ours, from Rivals 2 (nuance 19 R4): no surprise air dodge. Ultimate, as remembered and unsourced, gives a buffered air dodge at take-off for that input. A known departure: do not "fix" it back without the owner |
| Holding Attack stops the jab string after jab 2: the finisher takes a fresh Attack or Smash press (decision 77, §2.3) | Ours: jab 2 into a grab or tilt. Ultimate plays the whole combo while Attack is held once a hit connects. A known departure: do not "fix" it back without the owner |
| A buffered ground attack is dropped when the fighter slides off an edge (decision 97, `_drop_ground_presses`) | Ours: no jab turns into an aerial by accident. The cost: an attack pressed for a run-off aerial just before the edge is lost. A known departure: do not "fix" it back without the owner |

**(b) Built behaviour that changes.** Wave 1 changes the code that exists today wherever Ultimate does it differently. §4.7 gives the exact rules and §3.4 step 2 the exact test edits.

| Area | Built today | Wave 1 (Ultimate) | Source, confidence | Existing tests that change |
|---|---|---|---|---|
| Ground movement | Walk at full speed from a push of 90; instant turns; a dash that moves on frame 1 and restarts on any back flick; full run speed at any push; a run let go stops at once; the run turnaround turns at its end; crouch at 64, also out of a run; every ground state slides off every edge | The walk by the stick; the standing turn; a dash that stands still 1 frame, a dash back that stands still 3, in its windows; the skid; the run turnaround turning at once; crouch at 84, never out of a dash or run; teeter, and edges that stop most ground states | [07], [06] §1.5: SURE / LIKELY; turn and skid gates unverified | `test_dash_dance`, `test_run_turn_skids_then_runs_the_other_way`, `test_walk_speed_follows_the_stick` |
| Air movement and landings | The jump keeps the ground speed capped at air speed; drift above the stick's target is pulled back at full acceleration; a fast fall from the peak; holding down lands on thin platforms; every landing 2 frames | The jump's sideways speed formula; above the target only air friction slows; the fast fall only while falling, never in tumble, ended by an aerial; holding down falls through thin platforms; light 2 and heavy 4 landings | [07]: LIKELY; the jump formulas unverified | `test_jump_pressed_just_before_landing_comes_out_after_landing_lag` |
| Heights and fall speeds | Mario's: fall 1.5 u, fast fall 2.4 u, short hop 17.54 u, full hop 36.33 u | The sword fighters' band: 1.58 u, 2.528 u, 16.25 u, 33.66 u (double jump 33.64 u). Gravity kept. Since the owner's "less floaty" (§1.3): 1.68 u, 2.689 u, 16.23 u, 33.64 u, gravity 0.097 u | UFD, P (our pick) | `test_full_hop_is_about_two_body_heights`, `test_short_hop_when_jump_is_let_go_during_jumpsquat`, `test_one_air_jump_as_high_as_a_full_hop_then_no_more` |
| Ledges | Grab also at zero vertical speed, veto at 64; options from frame 19 on every grab; a hang timeout drops into AIR; the ledge jump is the double jump's; stick up climbs; climb and drop buffered from the grab; 28 frames after a trump | Grab only while moving down, veto at 84, a 2-frame snap; regrab timings 19 to 25 and the getup decay; a timeout tumbles; the ledge jump's own rise and push toward the stage, and a tap up as a ledge jump; climb and drop not buffered; 44 after a trump; 30 after every hit | [06]: SURE / LIKELY | `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit` |
| Respawn | Leave from frame 30, forced off at 300; then 120 to 60 frames of intangibility | 60 frames gone, the platform comes down for 60; leave from 120, forced off at 360; then 120 to 60 frames of invincibility | [08] #14 to #19: LIKELY (frames), SURE (invincible, the range); the curve LIKELY (§4.7.9) | `test_lives_respawn_and_out` |
| Top blast line | Anyone above it is KO'd | Only a fighter launched upward faster than 2.4 u a frame | [08] #20: SURE / LIKELY | none: nothing reaches it today, and no test tries |
| Stick, buffer, gamepad | One flick definition; presses only; today's pad layout | The rows of (a) above | [01] | none |

**Existing tests that change: these nine, all in `tests/core/test_movement.gd`, exactly as §3.4 step 2 lists them, and nothing else.** `test_full_hop_is_about_two_body_heights`, `test_short_hop_when_jump_is_let_go_during_jumpsquat`, `test_one_air_jump_as_high_as_a_full_hop_then_no_more`, `test_dash_dance`, `test_run_turn_skids_then_runs_the_other_way`, `test_walk_speed_follows_the_stick`, `test_jump_pressed_just_before_landing_comes_out_after_landing_lag`, `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit`, `test_lives_respawn_and_out`. Track A makes them in its movement step (§12.2 step 2). Every other existing test passes unedited. The hit, shield, input and hitbox rules change none of them, and nor does the match end: `test_rollback_load_and_resimulate_matches` still ends on `frame == 300`, because `frame` keeps counting after a match is over.

**(c) Where wave 1 stops short of Ultimate, and why**

- Edge arrows instead of the magnifying glass and the radar, and a 2D camera with ranges and numbers of its own, no pause camera and no zooms on hits (§1.3 (a)). So no magnifier damage, no Finish Zoom and no meteor blast line yet (wave 2).
- A same-frame double KO on the last Lives is a draw, not Sudden Death (wave 2).
- The fight stops on the frame of the last KO. Ultimate's time to "GAME!" was not found.
- The respawn descent is drawn by the view; the sim keeps the fighter on his respawn point.
- Teching on the floor only: a tumble landing with no Shield press in the 11 frames before it is a missed tech. Lying has Ultimate's getup options, face up only (§6.6).
- The parry (perfect shield, [03] 1.6): a hit in the first 5 frames of a shield drop is parried; the CPU lets go to parry on a low roll (`view/bot.gd`). Its longer input buffer is still wave 2.
- Ground attacks that meet clank, as in Ultimate ([09]).
- Three capsules sized by us where Ultimate has hurtboxes on the skeleton. Their sizes are not published and our poses are not final (§5).
- Shields without grabs. The grab is Ultimate's answer to a shield; grabs are wave 2.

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
9. Click the left mouse button three times next to the CPU and see all three jabs land. Tap W, then click, and see the short-hop aerial hit a standing fighter. Hold the right mouse button, let go, and see a charged smash.
10. Always know where his fighter is: the camera follows every fighter (§1.3), and an arrow in the player's colour sits at the screen edge while that fighter is off screen.
11. Set the CPU to stand still or to hold its shield (F6) and practise on it; set it to fight and finish a 3-Life match in about 2 to 4 minutes.
12. On a gamepad, push the right stick and see a smash; tap up on the left stick and see a jump (F9 turns it off).
13. Play side by side with Ultimate (Mario or Marth, same controller, as COMBAT §7 describes): every difference he notices is either fixed, a line in §1.2, or a decision of §1.3.
14. Change his own keys and buttons on the Controls screen (the menu, or Esc during a fight) and find them still there the next time the game starts (§2.2).

The playtest numbers that say whether it is **fun** are in §14.

All tests pass, including the 46 that exist today (34 in `tests/core/`, which Track A keeps green at every step, and 12 in `tests/view/`, which are Track C's). Of those 46, only the nine §1.3 names are edited, and only as §3.4 step 2 says.

---

## 2. Controls

### 2.1 Who plays whom

| Player | Driven by |
|---|---|
| 1 | Keyboard 1 and the gamepad in seat 1, both at once (either works) |
| 2 | Keyboard 2 and the gamepad in seat 2, both at once. The CPU plays fighter 2 while seat 2 has no gamepad (F6 sets its mode, or OFF for keyboard 2) |
| 3, 4 | The gamepads in seats 3 and 4. Without one the CPU plays them |

A gamepad takes the lowest free seat with its first button press, any button (`InputReader.join`), but skips a seat whose keyboard gave input in the last 600 drawn frames, 10 s (decision 156: `InputReader.keys_used` holds the frame of each keyboard's last input; a stray click expires), unless no other seat is free; the HUD says "Gamepad joined: P2", and a seat past the fighters on screen adds fighters, which restarts the match. An unplugged gamepad frees its seat; plugged in again, a button press seats it again. After an online session the gamepads keep their seats, each with its fighter, and F6's CPU mode stays. In a browser a gamepad shows up only once a button is pressed on it, so that press is its join. The HUD's hint line names who holds which gamepad, or says how to join.

The game opens on a menu (`view/menu.gd`): Local play, which leads to the stage select (§11 Track D), Host online, which leads to the stage select too (the room then fights on the host's pick), Join with a friend's code, or the invite link he sent pasted whole (`docs/net/DESIGN.md`), and Controls (§2.2). A code the room server would refuse (it takes 3 to 8 letters or digits) is not tried: the menu stays and a line under it says what is wrong; a link whose `?join=` code is refused opens the menu the same way. Any command-line word except `rooms=` skips it (§2.5).

This replaces today's rule in `view/input_reader.gd` ("pads first, then the keyboard"). Reason: the owner is player 1, whatever he holds, unless keyboard 1 was played first: then a lone pad is player 2 (decision 156), so two players can share one pad and the keyboard. Online every local device is this one player's: keyboard 1 and every seated gamepad are merged (`InputReader.read_online`). When both devices give input, buttons are OR-ed and the left stick with the larger push wins: the larger `sx × sx + sy × sy`, and the gamepad on a tie. The right stick works the same way: the gamepad's right stick if it is pushed, otherwise the keyboard's Smash key. `TAP_JUMP` is set when the device whose left stick won has stick jump on (a tie goes to the gamepad). `JUMP_BOTH` is set when one gamepad holds both of its jump buttons.

A match has 2 fighters by default. F7 changes it to 3 or 4.

### 2.2 Keys and buttons

The gamepad follows Ultimate's default Pro Controller layout, by button position (SURE). Godot names face buttons by position: `JOY_BUTTON_B` is the right one (Switch A, Xbox B), `JOY_BUTTON_A` the bottom one (Switch B, Xbox A), `JOY_BUTTON_X` the left one, `JOY_BUTTON_Y` the top one. So a Switch Pro Controller gives exactly Ultimate's layout, and an Xbox pad gives the same positions.

| Action | Keyboard 1 | Keyboard 2 | Gamepad |
|---|---|---|---|
| Move | A, D | Left, Right | Left stick |
| Up, down (aim, crouch, fast fall, drop through) | W, S | Up, Down | Left stick |
| Modifier: the stick at 86 of 127 on both axes (walk, tilts, crouch without dropping) | Shift | Numpad Add | Push the stick part-way |
| Jump | W (stick jump); no Jump key | Numpad 0 | The top and left face buttons (`JOY_BUTTON_Y`, `JOY_BUTTON_X`). Both together = a short hop. Up on the left stick too (stick jump) |
| Attack | The left mouse button (LMB), a light attack | Numpad 1 | The right face button (`JOY_BUTTON_B`) |
| Smash (the right stick) | The right mouse button (RMB), aimed with W A S D | Numpad 4, aimed with the arrows | Right stick |
| Shield | Space | Numpad 3 | The triggers, past half (`JOY_AXIS_TRIGGER_LEFT`, `JOY_AXIS_TRIGGER_RIGHT`) |
| Special (his specials, §3.1, if he has them; the getup attack while lying) | E, the middle mouse button (MMB) or K | Numpad 2 | The bottom face button (`JOY_BUTTON_A`) |
| Grab | Q or I | Numpad 5 | The bumpers (`JOY_BUTTON_LEFT_SHOULDER`, `JOY_BUTTON_RIGHT_SHOULDER`) |
| Taunt (does nothing yet) | T | none | D-pad, any direction |
| Stick jump | On (the owner's W) | Off | On. F9 turns it off or on for every gamepad |
| Light attack: Attack holds the stick at 86 | On (the owner's "Jab/Light Attack") | Off | Off |

These are the defaults (`view/bindings.gd`). Keyboard 1's are the owner's layout (§1.3); every one can be remapped (the last note).

Notes for Track D:
- **Modifier.** Shift (Numpad Add on keyboard 2) sets **both** axes to 86 instead of 127. Today Shift gives 90, and only on x. 86 is past Ultimate's crouch and fast fall (84) and under its platform drop (87), roll, spot dodge and stick jump (89), up and down smash (91), run (95) and dash (108) (§2.3). So Shift + S crouches without dropping, and Shift + a direction + Attack is always a tilt.
- **The Smash key is the keyboard's right stick.** While it is held (RMB on keyboard 1), `SMASH` is on and its direction comes from the move keys: up, down, otherwise left, right, otherwise none. Up and down then only aim: while Smash is held the left stick's y reads 0, so Smash + S on a thin platform is a down smash, not a drop. Left and right still move the fighter as well. Keyboard 2 does the same with Numpad 4 and the arrows. A pad button bound to Smash does the same with the left stick (past 64).
- **The right stick** counts as pushed past 64 (0.5; Ultimate's own value is unverified). Its direction is its larger axis; a tie is up or down. `SMASH` is on while it is pushed. Each pad has a mode (`right_stick` in `view/bindings.gd`, decision 159, Ultimate's C-stick setting): Smash (the default) as above; Tilt or Special hold Attack or Special instead, with the direction in the same bits and no `SMASH`. The sim aims the move as by a push of `AIM_STICK` (64) that way: past a tilt (32), under crouch (84), every flick, dash and smash. The left stick stays its own for air drift, DI, its ages and its flicks; the aim stays in `smash_dir` (4 + `C_*`) until the press is used, so letting the right stick go arms no jump, fast fall, drop or dodge.
- **Last key pressed wins** (decision 157). While two opposite keys of one keyboard are both held, the one that went down later counts; both pressed on the same frame, neither (`InputReader._last_wins`).
- **Stick jump.** Each device has its own switch (`tap_jump`): keyboard 1 on, keyboard 2 off, gamepads on (Ultimate's own default is unverified; remembered as on). Set `TAP_JUMP` on every frame for a player whose left stick came from a device with it on. On a keyboard the up key is the stick up at 127, so a tap of it is a stick jump: let go before take-off it is a short hop, held through take-off a full hop (§2.3). F9 flips every gamepad's at once and saves it; the controls screen sets each device's.
- **Light attack** (`light_attack`; keyboard 1 on, §1.3). While Attack is held each axis of the left stick reads at most 86, so a key's 127 becomes the modifier's 86. It stays on after Attack is let go for as long as the sim may still use the press (§4.5): the reader counts the press's age as the buffer does (`buffer` frames, a held press `HOLD_LIFE` short of running out), so a click made during lag is still a tilt when it comes out. Online it counts only the reads the session takes, with the match's own `buffer` (the files' value, as the online sim's, never the F4 panel's): `view/main.gd` puts the memory back when `net.tick` drops a read (the lobby, a stall). Every new sim starts it again with its fresh fighters: a local restart from the next read; an online match or rematch from the read it took first, which `_net_tick` knows (a held Attack is then a fresh press, age 0, as the sim sees it). So Attack never starts a smash, a dash or a stick jump (a forward smash only if `fsmash_stick` is tuned to 86 or less; its default is 102): a direction + Attack is a tilt, in the air that direction's aerial. The smashes are the Smash key's. A dash already running still gives a forward smash in its first 6 frames with the stick still along it, past `DASH_FSMASH_STICK` (80): light attack's 86 does, the Tilt stick's 64 or a let-go stick does not (DASH rule 3). The other stick actions read 86 meanwhile: while Attack is held, and up to 8 frames after a short click, the up key does not jump (keyboard 1 has no Jump key: let go of LMB to jump or double jump), Shield with A or D does not roll (89), A or D walks instead of starting a dash (108), S does not drop through a platform (87), and the walk and the drift are about two thirds. One exception: in an aerial (`AIR_ATTACK`) the push down is whole, so a new S falls fast there (`DIVE_STICK`, 100). Online the reader sees the aerial only after the input delay: at a delay of 3 the S must come 2 or more frames after the click, at 4, 3 or more. Known limit, left so on purpose: at a delay of 4 only, S + click in the 4 frames before an autocancelled landing can give a down smash instead of a down tilt.
- **The mouse counts on the fight only.** A mouse button is held for keyboard 1 from a press that no control took (`view/main.gd` keeps it in `InputReader.mouse_down`) until its release. A click on the tuning panel (F4) or a menu is the panel's or the menu's, and a button held while a screen opens needs a new click once it closes.
- **A tap counts.** The devices are read once a tick, after the drawn frame's events, so a key or a click let go in the frame it went down in (a quick tap, more often while the frame rate dips) would never reach the sim. `view/main.gd` keeps each key and fight click pressed since the last tick in `InputReader.taps`, and the next tick reads it as held, that tick only. Online it is part of that tick's one read (`docs/net/DESIGN.md`): a read the session drops takes it along. A press that went to a screen is no tap. Gamepad buttons are only polled.
- **Two jump buttons.** Set `JUMP_BOTH` while both jump buttons of one gamepad are held.
- Keyboard 2 has a second input beside each number pad key, for a laptop without one (`Bindings.KEYS2_LETTERS`): N attacks, M is Special, J smashes, H shields, L grabs, and the up arrow jumps (tap jump on). The walk modifier has none. A controls file saved before keeps what it has. Its modifier is Numpad Add, no longer Ctrl: a browser keeps Ctrl + W and Ctrl + T for itself, so player 2 walking while player 1 pressed W closed the tab (and T opened one). A controls file saved with Ctrl keeps it (the file's version is the same).
- **Remapping** (`view/controls_screen.gd`, from the menu's Controls and the pause panel, §2.5), like Ultimate's controls screen. Per player and device (the keyboard and mouse of players 1 and 2, every player's gamepad): pick an action, then press its new input, which replaces the action's inputs: a key (by its place, `physical_keycode`, so the same on any keyboard layout), a mouse button, a pad button or a trigger past half. An input another action of that device had swaps: that action keeps its other inputs and takes the old ones. A key the other keyboard player uses is kept, with a warning. Esc, Enter, Numpad Enter, ".", F1 to F12 and the pad's Start, Back and Guide run the game (§2.5) and are refused. The gamepad's left stick always moves; its right stick smashes, tilts or does specials (its mode, above). The switches (stick jump, light attack, and a pad's right stick mode) are per device. Reset to defaults puts back the player's two devices. Every change is saved at once to `user://controls_2.json` (a browser keeps it in IndexedDB). At start, a file that cannot be used whole (not JSON, another version, a wrong shape, an unknown action, a bad or reserved input) gives the defaults and a 5-second message. Only the view reads it: the `InputFrame` (§8.7) is the same whatever the keys, so online play does not change.
- **In a browser** the mouse and the gamepads reach the game only once the page has been clicked: the hint says so (§2.5).

### 2.3 How each move is entered

The sim decides the move on the frame an Attack or Smash press is used (§4.5). "Stick" means the left stick after the dead zone (24). Stick values are out of 127 (a raw input frame's stick byte 0 reads as −127, never −128: the full audit's MOVE-7), y is positive downward, and "past N" means N or more. `x_age` and `y_age` are the frames since that axis left neutral (1 on the first pushed frame; they exist today).

**How the stick is read.** Each action has Ultimate's own threshold. An action that needs a flick also has a window: the stick must be past the threshold while that axis's age is at most the window. Each number is Ultimate's value (out of 1) × 127, rounded. This is the one table for every part: §2.4 and the movement code take their rows from here.

| Action | Stick | Within (frames) | Ultimate's name | Conf. |
|---|---|---|---|---|
| Walk | sideways past 23 (0.18) | | `walk_stick_x` | LIKELY |
| Dash | sideways past 108 (0.85) | 2 | `dash_stick_x`, `dash_flick_x` | LIKELY |
| Keep running | sideways past 95 (0.75) | | `run_stick_x` | LIKELY |
| Turn while standing | back past 25 (0.2) | | `turn_stick_x` | LIKELY |
| Turn a run around | back past 76 (0.6) | | `turn_run_stick_x` | LIKELY |
| Crouch | down past 84 (0.66) | | `squat_stick_y` | SURE |
| Stick jump (only with `TAP_JUMP`) | up past 89 (0.7) | 3 | `jump_stick_y`, `jump_flick_y` | SURE |
| A stick jump stays a full hop | up past 95 (0.75) at take-off | | `jump_neutral_y` | LIKELY |
| Fast fall (falling, the stick moving down) | down past 100 (0.79); Ultimate's 84 within 4 came by accident (the owner, 29 Dec 2026) | 3 | `dive_cont_value`, `dive_flick_frame_value` | P |
| Fast fall just after a ledge drop | down past 108 (0.85) | 2 | `cliff_dive_cont_value`, `cliff_dive_flick_frame_value` | LIKELY |
| Drop through a thin platform | down past 87 (0.6875) | 6 | `pass_stick_y`, `pass_flick_y` | SURE |
| Ledge grab refused | down past 84 (0.66) | | `cliff_catch_cancel_stick_y` | SURE |
| Roll | sideways past 89 (0.7) | 4 | `escape_fb_stick_x`, `escape_fb_flick_x` | SURE |
| Spot dodge | down past 89 (0.7) | 4 | `escape_stick_y`, `escape_flick_y` | SURE |
| Air dodge with a direction | past 84 (0.66), any angle | | `escape_air_slide_stick` | LIKELY |
| Tilts (side, up, down) | past 32 (0.25) | | `attack_s3_stick_x`, `attack_hi3_stick_y`, `attack_lw3_stick_y` | SURE |
| Up and down smash | up or down past 91 (0.72) | `smash_window_updown` (4) | `attack_hi4_stick_y`, `attack_hi4_flick_y`, and the same for `lw4` | SURE |
| Forward smash | sideways past `fsmash_stick` (102) | `smash_window_side` (6) | `dash_s4_frame` (the window) | window SURE, threshold unverified |
| Neutral air | inside 51 (0.4) on both axes | | `attack_air_neutral_x`, `attack_air_neutral_y` | LIKELY |

- **A flick is spent when it is used.** When a rule with a window fires, set that axis's age to `AGE_CAP` (`x_age` for sideways, `y_age` for up and down) and empty that axis's dodge and dash flick slots (§4.5). It stays spent until the axis goes back to neutral or crosses to the other side (`_stick_age()` already does this). So one flick never gives two actions: a drop through a platform is not also a fast fall. This is Ultimate's `reset_flick_x` and `reset_flick_y` (LIKELY). It replaces today's "first frame at HARD" test. `HARD` and `FLICK` are no longer used by any rule.
- The window counts the frame the axis left neutral as 1. So "within 6" means the action may come on that frame or up to 5 frames later. (Ultimate's own compare, < or ≤, is unverified.)
- **Diagonals:** up or down wins when it is at least as far as sideways (|y| ≥ |x|). Ultimate's split is unverified. This holds for every up and down smash flick, also the up smash out of DASH, RUN, SKID and RUN_TURN.

**The right stick** (Ultimate's default mode: smash attacks). On a gamepad the right stick, and on a keyboard the Smash key, hold the `SMASH` bit on while pushed and give a direction: up, down, left, right, or none (the Smash key alone). A **Smash press** is the frame `SMASH` comes on. It:
- is never used on its own frame: a right-stick smash comes out 1 frame later than flick + Attack (SURE);
- gives the smash of its direction on the ground and the aerial of its direction in the air. The aerial does not turn the fighter and does not change his drift (SURE);
- charges while `SMASH` stays held, as Attack does (SURE);
- keeps its direction in `smash_dir` (§7): set on the frame of the press, and again on every later frame `SMASH` is still held with a direction. So a tap let go before it is used keeps its direction, and the keyboard's Smash key may get its direction a frame after the key;
- "No direction" means forward.

**On the ground**: IDLE, WALK, CROUCH, TEETER, TURN, the step a landing ends, ATTACK from `iasa`, SKID from `skid_act_frame` (the SKID table below) and SPOT_DODGE from its attack frame (§6.6). RUN_TURN takes only the up smash of rules 1 and 4 (§4.4). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press, up or down | `usmash` / `dsmash` |
| 2 | Smash press, left or right | `fsmash`, facing that side |
| 3 | Smash press, no direction | `fsmash`, forward |
| 4 | Attack press, stick up or down past 91, `y_age` ≤ `smash_window_updown` | `usmash` / `dsmash` |
| 5 | Attack press, stick sideways past `fsmash_stick`, `x_age` ≤ `smash_window_side` | `fsmash`, facing the stick |
| 6 | Attack press, stick up or down past 32 | `utilt` / `dtilt` |
| 7 | Attack press, stick sideways past 32 | `ftilt`, facing the stick |
| 8 | Attack press, anything else | `jab1` |

Rules 4 and 6 need |y| ≥ |x|. Rules 4 and 5 spend their axis.

**In DASH** (Ultimate's initial dash, 07 N1). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press up, or Attack with the stick up past 91 and `y_age` ≤ `smash_window_updown` | `usmash`, on any dash frame |
| 2 | Smash press down, or Attack with the stick down past 91 and `y_age` ≤ `smash_window_updown` | Nothing yet: the press waits (§4.5) and the flick is not spent. No down smash in the initial dash (LIKELY) |
| 3 | `state_frame` 0 to 5: Attack with the stick along the dash past `DASH_FSMASH_STICK` (80), or a Smash press left, right or with no direction | `fsmash`, facing the dash (a Smash press: facing its side). The dash stops (`vx = 0`) |
| 4 | `state_frame` 6 on: Attack with the stick toward the dash past 23, or a Smash press toward the dash or with no direction | `dash_attack`, facing the dash |
| 5 | `state_frame` 12 on: the ground table | |
| 6 | Anything else (a tilt, Attack with the stick at rest after frame 5) | Nothing yet: the press waits |

Ultimate: forward smash only in the dash's first 6 frames (`dash_s4_frame` 6; SURE that it exists, LIKELY for the exact gate); no tilts in the initial dash (SURE); every ground attack from its 13th frame (`dash_enable_attack_frame` 13, LIKELY); no dash attack once the stick drops under the walk threshold (LIKELY). With `dash_frames` 10 the dash ends first, so rule 5 only matters if the dash is tuned longer.

**In RUN** (07 N2). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press up, or Attack with the stick up past 91 and `y_age` ≤ `smash_window_updown` | `usmash` |
| 2 | Smash press down, toward the run or away from it (that one turns him round) | `dsmash`, `fsmash` |
| 3 | Attack with the stick up or down | the tilt |
| 4 | Attack with the stick at rest | the jab |
| 5 | Attack with the stick toward the run | `dash_attack` |

His run speed goes into the move. Ultimate: any ground attack can come out of a run (SURE).

**In SKID** (07 N3). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press up, or Attack with the stick up past 91 and `y_age` ≤ `smash_window_updown` | `usmash`, on any skid frame |
| 2 | `state_frame` ≥ `skid_act_frame`: the ground table | |
| 3 | Attack with the stick toward the facing past 23, or a Smash press toward the facing or with no direction | `dash_attack` |
| 4 | Anything else (Attack with the stick at rest, a tilt or a Smash press down or back before `skid_act_frame`) | Nothing yet: the press waits |

Ultimate: up smash and dash attack at once, the other ground attacks behind a gate; once they open they come before the dash attack (07 N3; LIKELY, the gate's frame unverified).

**Jab combo:** during `jab1`, from move frame `next_from` (8), or from `next_from_whiff` (13) while `jab1` has hit nothing (`hit_mask == 0`, §3.1), a waiting Attack, Smash or Grab press (§4.5), or Attack held, starts `jab2`. During `jab2` only a waiting Attack or Smash press starts `jab3`: the finisher (a jab whose `next` has no `next`) takes a fresh press, not a held Attack nor Grab (decision 77; a departure, §1.3). So holding Attack gives jab 1 and 2, mashing it gives the whole combo, and so do three taps that each wait in their window (Ultimate: a press in the window or holding attack plays it all, SURE; a smash press also continues a jab, LIKELY). Three even taps give it when they are 9 to 18 frames apart on a whiff, and over a wider range on a hit (before decision 76 it was 11 to 25; the new range was not measured): a third press made before `jab2` starts is the same waiting press as the second (a button has one age), and one made early in `jab2` waits through its hitlag without ageing (§4.5, decision 76), so on a hit it still counts at `next_from`. Whether Ultimate's jab keeps an early press was not found (§12.1). Starting the next jab uses up the waiting press. After `jab3`, a held Attack starts nothing: its press was used.

**Charge:** hold Attack, or keep `SMASH` held. A smash waits on its charge frame while either is held, for at most `charge_max` + `charge_hold` frames (60 + 120). Full charge (×1.4 damage) comes at `charge_max`; the frames after it add nothing. Then the smash goes off by itself. (Ultimate: full at 60, then 2 s more for no gain, SURE; the release at the end, LIKELY.)

**In the air** (AIR, and TUMBLE once hitstun is over). First rule that fits wins:

| Input | Move |
|---|---|
| Smash press up / down | `uair` / `dair` |
| Smash press toward the facing, or no direction | `fair` |
| Smash press away from the facing | `bair` |
| Attack, stick inside 51 on both axes | `nair` |
| Attack, stick up or down (`absi(y) >= absi(x)`) | `uair` / `dair` |
| Attack, stick toward the facing | `fair` |
| Attack, stick away from the facing | `bair` |

A Smash press never turns the fighter and never changes the drift or the fast fall: those read only the left stick, as today.

**Jumps.**
- A Jump press starts JUMPSQUAT (3 frames), as today.
- **Stick jump.** With `TAP_JUMP` set in the input, the stick up past 89 with `y_age` ≤ 3 is a jump too: JUMPSQUAT on the ground, the double jump in the air. It spends the flick. It sits in the order where a Jump press does (§4.4), so up + Attack on one frame is still an up smash. It waits `buffer` frames like a press (the `flicks` slot up, §4.5; decision 94), but holding the stick up does not keep it, or a held W would jump again on every landing (ours; Ultimate's rule is unverified). A waiting one is an action at `iasa` (§4.4).
- **Take-off** (the step `state_frame` reaches `jumpsquat_frames`): a full hop if `JUMP_BOTH` was held on none of the jumpsquat's steps (the press step included; the bit `HOP_BOTH` of `buffer` keeps it) and either Jump is held or (`TAP_JUMP` is set and the stick is up past 95); otherwise a short hop. In code: `_take_off((buffer & HOP_BOTH) == 0 and (held(JUMP) or (held(TAP_JUMP) and _sy <= -95)))`. So letting go during jumpsquat gives a short hop (SURE), and both jump buttons give a short hop (Ultimate 2.0.0, SURE; its window `jump_mini_button_frame` 2 is unverified, so we look at the whole jumpsquat, decision 96). Entering JUMPSQUAT drops a waiting Shield press, so a jump does not turn into an air dodge at take-off; a Shield press made after it began still air-dodges (decision 95, Rivals 2's rule). The take-off spends a Jump press and a stick jump still waiting from the jumpsquat: one jump never leaves another waiting to fire as the air jump.

**Short-hop aerial:** press Jump and Attack together (Ultimate's "short hop attack", SURE). Exactly: when a Jump press and an Attack press (or a usable Smash press) both wait on a free ground frame, use the Jump and start JUMPSQUAT; the attack press stays (§4.4, order 1). On the take-off step, look at the buffer **before** `_take_off()`. If an Attack press or a usable Smash press waits, call `_take_off(false)` (always a short hop, even with Jump held: SURE), use the press, and enter AIR_ATTACK with `state_frame` 0 on that same step. The aerial is chosen by the **left** stick (the Attack rows of the air table), also for a Smash press: in Ultimate a right-stick aerial pressed in jumpsquat takes the left stick's direction (SURE). An Attack pressed during jumpsquat does the same, except the up smash below. Without moves (`moves` is null) this check is skipped, so today's jumps do not change.

**Up smash out of jumpsquat** (01 §1.7; LIKELY). On a JUMPSQUAT step before take-off (`state_frame < jumpsquat_frames`), an Attack press made after the jump began (its age is below `state_frame`) with the left stick up past 91 starts `usmash` at once, on the ground. No flick is needed: `y_age` does not matter. A Smash press, the Attack press of Jump + Attack on one frame (its age equals `state_frame`) and every other Attack press wait for take-off and give the short-hop aerial above. So a jump cancelled into an up smash works, and so does a stick jump with Attack a frame later. Without moves this check is skipped.

**Several buttons on one frame** (Ultimate, SURE): Jump + Attack = short-hop aerial. Both jump buttons = short hop. Shield + Attack = grab (wave 2; in wave 1 the order of §4.4 gives the attack). Attack + Special = a smash only with Ultimate's A+B option (wave 2).

**So, on keyboard 1** (its defaults: light attack and stick jump on, §2.2; `tests/view/test_controls.gd` plays these in the sim):

| Want | Do |
|---|---|
| Jab combo | Hold LMB, or click it again and again. Three single clicks: 11 to 25 frames apart on a hit |
| Side tilt | A or D and LMB on one frame, or LMB during a walk (Shift + A or D). A or D alone starts a dash, and LMB in its first 6 frames is a forward smash (DASH rule 3); later, the dash attack |
| Up or down tilt | W or S and LMB on one frame: with LMB held the stick reads 86, under the stick jump's 89 and the up and down smash's 91. S held first crouches, then LMB is the down tilt. W first jumps (LMB a frame later is a short-hop up air) and LMB first is a jab, so the up tilt needs the one frame. At any timing: Shift + W, then LMB |
| Smash | RMB with a direction (RMB alone = forward smash). Hold to charge. The up smash: RMB on W's frame or a frame before it. W first starts a jump, and RMB in the jumpsquat is a short-hop neutral air (while RMB is held W reads 0); RMB two frames or more before W is a forward smash |
| Dash attack | Run (hold A or D), then LMB |
| Aerials | Jump (W), then LMB alone or with a direction (W + LMB = up air, never a double jump). Or RMB with a direction: it does not turn you. RMB alone keeps your drift |
| Short-hop aerial | Tap W, then LMB a frame or more later, in the jumpsquat or after take-off |
| Full hop | Hold W through the jumpsquat (3 frames) |
| Fast fall | Tap S while falling |
| Shield | Hold Space |
| Roll, spot dodge | Space with A or D (a roll) or with S (a spot dodge), on one frame or Space first |
| Air dodge | In the air, a direction then Space, or both on one frame |

While LMB is held (and up to 8 frames after a short click, §2.2) W does not jump, Space + A or D does not roll, A or D does not dash, S does not drop through a platform, and the walk and the drift are about two thirds: let go of LMB to jump.

**Without light attack** (keyboard 2, or keyboard 1 with it off). Below, J is the Attack key, U the Smash key, Space the Jump key, L the Shield key and Shift the modifier, as keyboard 1 had them before the owner's layout; keyboard 2's are Numpad 1, Numpad 4, Numpad 0, Numpad 3 and Numpad Add, with the arrows for W A S D:

| Want | Do |
|---|---|
| Jab combo | Hold J, or mash it. Three single taps: 11 to 25 frames apart on a hit (§2.3) |
| Side tilt | Hold Shift first, then A or D (or both on one frame), then press J. A or D before Shift starts a dash, so a J soon after is a forward smash (DASH rule 3) |
| Up or down tilt | Hold W or S for 4 frames or more, then J. Or Shift + W or S + J |
| Smash | U with a direction (U alone = forward smash). Or a direction, then J within 5 frames (3 for up or down). Hold to charge |
| Dash attack | Run (hold A or D), press J |
| Aerials | Jump, then J alone or with a direction. Or, after take-off, U with a direction: it does not turn you. U alone keeps your drift; U with A or D drifts that way, as A or D does (§2.2) |
| Short-hop aerial (the main way in) | Space and J on the same frame, with a direction if you want one. For an up air with W: Space, J and W on one frame, or J after take-off. W held with J a frame or two after Space is the up smash out of jumpsquat |
| Fast fall | Tap S while falling |
| Shield | Hold L |
| Roll | Hold L, tap A or D |
| Spot dodge | Hold L, tap S |
| Air dodge | In the air, a direction then L, or both on one frame. L a frame before the direction is a dodge in place |

**On a gamepad:** Ultimate's layout (§2.2). Tilt the left stick part-way + Attack = tilt. Flick it + Attack = smash. The right stick = smash on the ground, aerial in the air; hold it to charge. Up on the left stick jumps (stick jump; F9 turns it off for every gamepad).

**What a keyboard player without light attack should know** (the names above; `HOW_TO_TWEAK.md` has keyboard 1's own list):
- A key is all or nothing, so A or D alone always starts a dash. That gives three things without Shift: **J alone = jab, a direction then J = smash, J while running = dash attack.** The side tilt is the only move that needs Shift.
- The direction must come first: it may lead J by up to 5 frames (3 for up or down). J and then a direction is a jab, as in Ultimate. U is the sure smash: it takes its direction up to a frame after U.
- On a thin platform a tap of S drops you through it (Ultimate). For a down tilt up there, hold Shift first: Shift + S is a crouch, not a drop. For a down smash up there, press U + S.
- If smashes come out when a tilt was meant, set `smash_window_side` to 5 and `smash_window_updown` to 3 (Ultimate's "low" stick sensitivity) on the tuning panel (F4, group Input). Or use Shift.
- **Shift first.** Shift, then A or D (or both on one frame), is a walk push, so J gives the side tilt. A or D a frame before Shift has already started a dash, and J in its first 6 frames is a forward smash.
- **Short hops.** Space and J on one frame. With W held, J a frame or two after Space is Ultimate's up smash out of jumpsquat, on the ground: for a short-hop up air press Space, J and W together, or J after take-off. The take-off aerial reads the move keys, but W and S read as no direction while U is held (§2.2): U + W or U + S in jumpsquat gives a neutral air. U aims aerials after take-off.
- **Air dodge: the direction first,** or on the same frame as L. The dodge's first frame decides (§2.4), so L a frame early is a dodge in place.

### 2.4 Shield and dodge inputs

These are Ultimate's rules (research 03; the stick values are from 01). Stick values are out of 127, after the dead zone: 0.7 of a full push is 89, and 0.66 is 84.

- **Shield** is held, not pressed. It comes up on the first frame you are free and holding Shield (§4.4 lists the states). It stays up at least 3 frames.
- **The dodge flick.** The stick reaches 89 sideways, or 89 down, within 4 frames of leaving neutral on that axis (`x_age` or `y_age` ≤ 4 on the frame it reaches 89). The flick is recorded on that frame. Then it waits like a button press (§4.5): for `buffer` frames, and after that for as long as the stick stays past 89 on that side, unless another rule spends that axis's flick first (§2.3). So the dash's own flick never rolls out of the run's shield.
- **Roll** = Shield held while a sideways dodge flick waits. It is a forward roll if the flick points the way you face, a back roll if not. **Spot dodge** = Shield held while a down dodge flick waits. If both wait, the roll wins. Shield and the flick may come in either order. A dodge needs Shield held, not a waiting Shield press: it uses up the flick, and also the Shield press if one waits (§4.5).
- **Where they start.** Straight out of IDLE, WALK and CROUCH, with no frame of shield first, and out of SHIELD. RUN gives the shield first (it slides), and the roll or spot dodge can follow from the shield. DASH and RUN_TURN: see **Dash** below.
- **A slower push only tilts the shield.** The bubble moves toward the stick (§6.6). Holding Special while shielding locks the shield (Grab in the shield is the shield grab, §2.4a): the left stick then only tilts it (no dodge flick, no tap jump). No dodge flick waits under the lock either (in SHIELD and in shieldstun every waiting dodge flick is dropped on each step the lock is held), so letting go of Special with Shield and the stick still held gives no roll (the full audit's DEFENCE-3). The right stick's dodges and the up-smash flick still work. The lock applies only while shielding. (Ultimate also locks it while both shield buttons are held: wave 2, §1.2.)
- **Out of shield.** In SHIELD from its second step (on its first step only the holding runs: tilt, traction, drain, the break test), and on the frame shieldstun ends, in this order:
  1. Jump and Attack together: the short-hop aerial of §2.3, through JUMPSQUAT.
  2. A roll or spot dodge. The right stick (the Smash key on a keyboard) also does them: sideways = roll, down = spot dodge. The Smash key with no direction = a forward roll. These need Shield held too, and, like every Smash press, moves (with `moves` null a Smash press never waits, §8.2).
  3. Up smash: Attack with the up-smash flick of §2.3, or the right stick (Smash key) up. There is no drop.
  4. Attack or Grab: the shield grab (§2.4a), not in the 4 frames after shieldstun; a press made in them waits in the buffer and is the shield grab when they end, as Ultimate's (attack audit #51).
  5. Jump (the button, or a tap-jump flick when tap jump is on): JUMPSQUAT. No drop lag.
  6. Shield let go (once the 3 frames are over): the 11-frame drop. Jump and up smash cut the drop at any frame. Shield and dodges stay locked until it ends.
- **In shieldstun** nothing comes out, and the bubble's tilt stays where it was. Presses and flicks made during it wait in the buffer and come out on the frame it ends. After 10 blocked hits in a row without the shield going down, a roll or spot dodge cuts the shieldstun at once. That dodge is intangible from its first frame.
- **Dash.** No shield in DASH. Shield held in its first `dash_roll_frames` frames (5: `state_frame` 0 to 4) gives a forward roll in the dash direction. Shield with a back dodge flick gives a back roll while DASH still allows a dash back (`state_frame` 0 to 5, and from 12: §4.7.3). RUN_TURN ignores Shield alone; Shield with a back dodge flick gives a back roll there too. The forward roll uses up the waiting dash flick, so he does not roll again when it ends. In `state_frame` 0 to 4 with Shield held and a back flick waiting, the back roll wins. Shield on the dash's first step (`state_frame` 0, the flick's own step) gives the standing rule's roll.
- **Air dodge.** Shield through the buffer (§4.5) in AIR, in TUMBLE once hitstun is over or cancelled (§6.5), and in AIR_ATTACK from `iasa`. Once per airtime. The stick on the frame it starts decides: 84 or more from the centre (`sx × sx + sy × sy ≥ 84 × 84`) gives an air dodge in exactly that direction; less gives a neutral air dodge.
- **Dodges go stale.** Each roll, spot dodge or air dodge makes the next ones slower or safe for fewer frames, for a few seconds (§6.6). Ledge rolls do not count.
- Forward and back are relative to your facing.

**Why a shield is not unbeatable without grabs.** Grabs are out (§1.2), and in Ultimate the grab is what beats a shield. The MVP keeps Ultimate's shield numbers and stays honest through the six things below. §14 turns them into targets.

| What | Numbers |
|---|---|
| Every blocked hit eats the shield | Damage × 1.19, after charge, staling and the short-hop ×0.85. The 1v1 ×1.2 does not count on a shield. Of 50 HP, with each move's listed damage (a fresh move does ×1.05 of it, a stale one less): a jab 3.0, the jab combo 11.9, `ftilt` 10.7, `fair` 11.3, `bair` 13.1, `dsmash` 13.1 or 14.3, `usmash` 15.5, `fsmash` 17.9, a full-charge `fsmash` 25.0 |
| Holding it eats it too | 0.15 a frame: a full shield held untouched breaks on its 334th frame (5.6 s). It does not drain during shieldstun |
| It comes back slowly | 0.08 a frame, starting 10 frames after the shield goes down: 10.6 s from empty to full. Pressure adds up over a whole Life |
| A break is a disaster | Thrown straight up (intangible, about 63 frames), knocked down on landing and slowly up again (56 frames), dizzy for 400 − % frames (mashing takes off 3 frames per stick push and 5.4 per button), then 33 more frames before he can act: a free full-charge smash |
| Blocking gives little back | The attacker is pushed back too (0.04 u a frame per % blocked, plus 0.025). Out of shield there is jump (3 frames of jumpsquat, so a short-hop `nair` hits 9 frames after shieldstun ends), up smash (it hits on its 12th frame), roll, spot dodge, or the 11-frame drop, which jump and up smash cut. Grab and up special, the usual punishes, come in wave 2. Tilts, and aerials that hit just before landing, are safe on shield. Smashes, `dash_attack` and `jab3` are not (§14, target 7) |
| Dodges have a tail, and go stale | A fresh roll can be hit on its last 14 (forward) or 18 (back) frames, a spot dodge on its last 8, a neutral air dodge on its last 23. Each dodge in a row is slower or safe for fewer frames (§6.6) |

So the answer to a turtle is to keep hitting the shield with safe moves. The levers, if playtests still find shields too strong: `shield_damage` up (119 to 150), `shield_regen` down, `shield_drain` up. All three are on the panel.

### 2.4a The grab (research [04]; the owner: "add perfect shield blocks and the grab to both players")

- **Inputs.** Grab, or Shield and Attack both pressed (still waiting in the buffer, with Shield held, so the pair buffers through lag like Grab, attack audit #15), grabs from standing or walking, from a skid once it can act (attack audit #16) (the standing grab), from a dash or run (the dash grab), in a run turnaround's first 4 frames (the pivot grab, reaching behind the run's way), in a dash attack's first 3 frames (the boost grab, which keeps its speed). In the shield, Attack or Grab is the shield grab, not before 4 frames after shieldstun. Grab continues a jab like Attack, and counts as an action at a move's `iasa`. In the air Grab is the air dodge (attack audit #16). A fighter caught in the air gets what a landing gives back; one held past his grabber's floor is held in the air; none is caught from under the grabber's floor (attack audit #1). An older hitstun is grabbable; only a fighter launched by this frame's hits is not (attack audit #10). Each pummel's press is its own: presses in its freeze are dropped (research [04] 1.6). A throw that tumbles him starts its launch with DI and LSI from his stick (attack audit #13).
- **The catch.** Each grab has its box on its frames (the moves file's `grab` section; the defaults are Marth's). Half its radius against an airborne target. Shields do not stop it. It skips a fighter who lies, is intangible or invincible, is in a grab, was let go or thrown in the last 60 frames, or blocked this attacker's hit in the last 0.8 x (shieldstun + 11) frames (0.8 x shieldstun after a parry), and anyone behind the box. A hit on the grabber that frame beats the grab (the one he reached takes 3 %); two grabs that catch each other clash: 1 % each, both stuck 15 frames.
- **The hold.** 90 + 1.7 x his % frames; each new button press takes 14.4 off, each new stick push 8, at most one a frame, and it lasts at least 19. Attack or Grab pummels (1.3 %, hitlag x2.1 on both). A stick push or a Smash press throws that way: invincible until the release frame, then the launch by the throw's angle from his facing, the victim's weight, no hitlag. When the hold runs out both are stuck 29 frames, the victim sliding back, or hopping back if he holds Jump or up (not after a pummel). Hits from others on the held fighter: up to 10 % unmoved, then he is launched with 3 % more and his grabber lets go; a launched grabber lets go too (3 % to the victim). After a release or a throw nobody can grab him for 60 frames.

### 2.5 Debug keys

| Key | Does | Clash check |
|---|---|---|
| F1 | Debug overlay on or off (exists today; now also draws hitboxes and hurtboxes) | Already F1 |
| F2 | Freeze or resume, with no panel: the debug pause, for stepping with . A rematch (Enter's, or the restart a new gamepad's Start makes after a win), a fight on a newly picked stage and going online start unfrozen | Free |
| . (period) | Step one frame (pauses first if running) | Free in the game. `view/move_viewer.tscn` uses it too, but that is another scene |
| F3 | Drawn frames or the paper doll. The developer's: an exported release has none (as F2, the period, F4 and F5) | Free |
| F4 | Tuning panel on or off | Free |
| F5 | Reload both data files and restart the match. In a browser F5 refreshes the page instead: the page (`export_presets.cfg`'s `html/head_include`) keeps the key from the game, whose files there cannot change anyway | Free. (In the Godot editor F5 starts the game; inside the game window it is ours) |
| F6 | CPU mode: off, stand, shield, fight (§9). The HUD shows the mode next to "CPU" | Free |
| F7 | Number of fighters: 2, 3, 4 (restarts). In an exported release only after a win: mid-fight it would throw the fight away | Free |
| F9 | Stick jump on or off for every gamepad (starts on, §2.2), saved with the controls. The HUD shows "Stick jump on" or "Stick jump off" for 2 seconds | Free |
| Enter | After a win: a rematch on the same stage (the pad's Start too). Online: the same, and the menu once the session has ended | Free |
| Esc | In a running local fight: the pause panel (the pad's Start too): Resume, Controls (§2.2), Menu. Esc or Start again resumes. The fight takes no step and reads no input while the panel or the controls screen is open. After a local win: the stage select (the pad's Back too). Online, the pad's Back too: the first press asks ("Press Esc or Back again to leave") and a second within 2 s leaves; once the session has ended, the first leaves | Free |
| F11 | Full screen on or off, on every screen: the menu, the stage select and the pause panel too | Already F11 |

Keyboard 1's defaults: W A S D, Space, Shift, K I T and both mouse buttons. The controls screen refuses the keys of this table that run the game (Esc, Enter, ., F1 to F12) and the pad's Start, Back and Guide, so no remap can clash with them.

**Command-line words** (after `--`, read by `view/main.gd`): `cpu=1,2` (these players, counted from 1, are CPUs), `players=N` (2 to 4), `lives=N` (instead of the tuning's `lives`), `seed=N` (the sim's seed; without it each local match draws its own, shown on the F1 overlay, and a headless or `--write-movie` run uses 12345), `overlay=1` (start with F1 on), `stage=ID` (fight on that stage: `swamp`, the first, `colosseum`, `fjord`, `temple`, `pyramid` or `castle`). Example: `play.cmd -- cpu=1,2 lives=3 overlay=1`.

**Key hint** (Track D, drawn with the HUD, no key of its own). Lines of small text at the top of the screen, shown through the countdown and the first 10 seconds of fighting (the menu and the stage select, which cover it, do not count) and whenever the game is paused (F2 or the pause panel). The first is player 1's controls as bound (`Bindings.hint(0)`: keyboard 1's, or his gamepad's once he holds one), so a remap changes it; the second the debug keys; a third the gamepads (who holds which, or how to join). A line too long for the screen (four long gamepad names) is drawn smaller, down to size 8. With the defaults:

```
Move A D   Jump W (tap: short hop)   Attack LMB   Smash RMB + direction   Special E/MMB/K   Shield/dodge Space   Grab Q/I   Walk: hold Shift   Fast fall: tap S
F1 boxes   F2 freeze   . step   F4 tuning   F5 reload   F7 players   F6 CPU   F9 pad stick jump   F11 full screen   Esc pause   Enter restart
```

In a browser the first line ends with "(click the game first)" while a mouse button is bound and the line has room. Online the second line is `F1 boxes   F9 pad stick jump   F11 full screen   Esc leave`: there F2, the period and F4 to F7 do nothing and Esc, pressed twice, leaves the room. A match that has stood still for 30 frames (the other players are silent) says so in the middle of the screen, "Waiting for the other players..." over "Esc or Back: leave", until it runs again.

**Off-screen arrows** (Track D, with the HUD). The blast zones are 76 px at the sides, 73 at the top and 90 at the bottom beyond the camera's widest view (§1.3), so a launched fighter is often off screen and still alive. While the centre of a fighter who is neither OUT nor respawning is outside the camera's view, draw a small triangle in his colour at the nearest point of the screen edge, pointing at him. Without it a player cannot steer his way back.

---

## 3. Data formats

Rules for both files:
- Every number is a whole number. A fraction is an error.
- A key starting with `_` is a note and is ignored.
- If a file is missing or wrong, the loader reports what is wrong and where. The game shows the message on screen and keeps the last good data.

### 3.1 `content/moves/short_sword.json`

| Field | Where | Meaning |
|---|---|---|
| `class` | top | `"short_sword"` |
| `version` | top | `1` |
| `moves` | top | One entry per move name. Exactly the 16 names of §8.3's `NAMES`: §1.1's 15 attacks and `getup_attack` |
| `kind` | move | `"jab"`, `"tilt"`, `"dash"`, `"smash"`, `"aerial"` or `"getup"`. Decides ground or air, and the shieldstun factor |
| `len` | move | Total frames. The move shows frames 0 to `len − 1` |
| `iasa` | move | The first frame on which you can act instead. After the last hitbox frame, at most `len`. Ultimate's first actionable frame (FAF) is `iasa + 1` |
| `close_in` | move, optional | `{from, to}`: on those frames his push body draws back, so the move's own step takes him to 4 px from a fighter in front instead of stopping at his chest; nobody passes through him (§4.7) |
| `armour` | move, optional | `{from, to, kb}`: heavy armour on those frames (decision 81). A hit whose knockback is at most `kb` gives its damage, its hitlag and its KO credit but no launch, no hitstun and no interruption; `kb` 2500 is super armour. An armoured attacker whose own move hits on that frame keeps the larger of the two freezes |
| `iasa_hit` | move | Optional, at most `iasa`: a move that hit a body ends here (and `len` as much earlier); a whiff or a hit only on a shield plays the whole `iasa`. The owner's hitbox-audit pick 4 (2026-12-10): whiffs got the sword fighters' longer endings, hits kept the old ones |
| `hitboxes` | move | A list, in `id` order, and by `from` within one `id` |
| `charge` | smash only | The frame the move waits on while charging. Before the first hitbox frame |
| `next`, `next_from` | jab1, jab2 | The move that a waiting Attack, Smash or Grab press, or Attack held, starts (for the finisher, only a waiting Attack or Smash press: decision 77), and from which frame, once this jab has hit a fighter or a shield |
| `next_from_whiff` | jab1, jab2, optional | The same frame for a jab that has hit nothing yet (`hit_mask == 0`). Ultimate opens the combo later after a miss. Missing: `next_from` |
| `landing_lag` | aerial only | Landing lag in frames when you land during the move |
| `autocancel_before`, `autocancel_from` | aerial only | Landing on a frame below the first, or at or above the second, gives `heavy_landing_frames` (§4.3) instead of the move's `landing_lag` |
| `specials` | top, optional | His special moves: any of `nspecial`, `sspecial`, `uspecial`, `dspecial` (move ids 16 to 19), and up to 11 follow-ups with names of his own (ids 20 to 30, in the file's order). Same fields as a move, `kind` `"special"`, `hitboxes` may be empty. Without the list the Special button does nothing new |
| `taunt` | top, optional | The taunt's frames (state TAUNT). Without it the Taunt button does nothing |
| `aim_frame` | optional | The stick is read once on this frame: up, straight or down (`Fighter.aim`). A hitbox or a movement entry with `"aim": "up"`, `"straight"` or `"down"` counts only for that one. The view shows `<move>_up` or `<move>_down` when he has it |
| `rehit` | optional | A list of frames on which the move may hit everyone again |
| `no_body`, `low`, `safe` | optional | `{from, to}`: no push body, so he passes through fighters (unlike `close_in`); the crouch's hurtboxes, or with `"flat": true` those of a slide, lower still; intangible |
| `aim_turn` | optional | A back stick on `aim_frame` turns him round, and a sideways one counts as straight |
| `in`, `held` | on a special's movement entry (`in`) or any hitbox | `"in": "ground"` or `"air"`: it counts only there. `"held": {from, to}`: the hitbox is out only if the move was held that many frames (`to` may be left out). Two hitboxes with one `id` may share a frame when they can never be out together |
| `floor` | on any hitbox | It is out only while the floor he stands on reaches this many px before him: for a fire that runs along it |
| `steer` | on a special's movement entry | The speed a full stick adds to `vx`, either way |
| `full_vx`, `full_vy` | on a movement entry with a `vy`, of a special with a `hold` | `vx` and `vy` at the longest hold; a shorter one goes evenly between |
| `air_len`, `helpless_drift`, `on_land` | special only | It ends on this frame in the air; the % of his air speed in the helpless fall; the special that landing in it starts |
| `on_hit`, `on_block` | special only | The special it goes on to after its freeze: once it has struck a body; once a shield or a counter stopped it |
| `drop`, `bounce`, `air_wait` | special only | The wind ball (the Warchief). `drop {first, from, to, near, pull, fall}`: in the air over a floor its frames `from` to `to` go round until he lands, and from `first` on he drops by `pull` more each frame, `fall` at most; a landing from `first` to `to` starts `on_land`, any other lets the move go on; falling at half of `fall` or more within `near` px of the floor his aim is `down`, so hitboxes with that `aim` strike, and one struck then does not start `on_hit`: he bounces on. `bounce {up, hold, turn, open}`, on the special that landing starts: held `hold` frames on the floor, then up at that speed, turning on from the drawing he landed in (the ball's round is `turn` frames) until it opens on frame `open`; whom the fall struck, the bounce does not, and the roll stays spent until his next landing. `air_wait`: over in the air, he holds the last frame until he lands and may only call his up special |
| `next_attack`, `ledge_front_from` | special only | Attack goes on to `next` too; as `ledge_from`, but only a ledge he faces |
| `hold` | special only | `{at, max}`: it waits on frame `at` while Special is held, `max` frames at most. Nothing may move, hit, aim or be safe on that frame |
| `next`, `next_from`, `next_from_whiff` | special only | The special a fresh Special press goes on to, as in the jabs |
| `helpless`, `landing_lag`, `air_once` | special only | Ending in the air it leaves him HELPLESS (drift and fast fall only) until he lands, with `landing_lag`; a landing during the move takes that lag too, and without one the move goes on. `air_once`: once until he lands, takes a ledge or is hit |
| `ledge_from`, `drift` | special only | From this frame he takes a ledge whichever way he moves; the % of the air control he has between its movement entries |
| `branch` | special only | `{from, attack, shield, grab, end}`: from frame `from` a fresh press of that button, or the move's own end (`end`), goes on to that special |
| `counter` | special only | `{from, to, answer, share, least, most}`: a blow from the front in that window is caught, and the special `answer` gives back `share` % of it, from `least` to `most` tenths of a % (its hitboxes marked `"answer": true`). `stop`: the catcher and the striker both freeze that long, the striker is marked, and what is given back is the damage of the answer's `slam` |
| `shot` | special only | `{at, move, x, y, life}`: on frame `at` the special `move` leaves his hand at (`x`, `y`) and flies by its own hitboxes and movement, `life` frames and as many more as the hold lasted. One a fighter at a time; it clanks, and a shield stops it |
| `throw`, `climb` | special only | `throw {angle, steer, low, high}`: every movement entry with `along` flies this one way, `angle` degrees up (the vulture throws the Warchief); with `steer` true the stick picks it on the first of them, from `low` to `high`. Until then landing does not end the move. `climb`: over the edge on this frame |
| `seize` | special only | `{from, to, x, y, x2, y2, r, go}`: a catch that is not the grab (the Jarl). `air`: `[x, y, x2, y2, r]` while he is off the ground. `go`: the special he goes on to, holding who he caught. `damage`: tenths of a %. `shield`: it opens a raised shield. `marked`: it takes only the striker his `counter` marked, up to 70 px ahead and 60 px over or under him. A plain grab on the same frame beats a hand that leads to a `slam`; two such hands let go. `blows` (the Jarl's leap, without x to r): it catches whom the move's own hitboxes would strike, ahead of him and while he is over the main floor's height; the others are struck. In a `go` with an `on_land` he takes the foe down: set on the floor before the landing's first hitbox, or let go with the `carry`'s `damage` once he is past the floor's height |
| `carry` | special only | `{from, to, lag, damage, lift_to}`: the frames that bring in who he holds; he is let go on the last, free `lag` frames after his catcher. With `lift_to` it is the Stepping Stone: the foe is a step, and the boot lifts the Jarl until that frame. With `at`, `[[frame, x, y], ...]`, he is carried from point to point (px from the Jarl's ground point, x the way he faced at the start), the last on `to`; then `slam {damage, angle, bkb, kbg, lag}` throws him there, both frozen `lag` frames on a floor. No mashing gets out of it |
| `along`, `slow_fall`, `air`, `turn`, `turns`, `ledge_up`, `edge` | special only | `along`: beside a movement entry, a speed the way the stick points on its first frame. `slow_fall`: the fastest he falls in it, the first time in the air. `air`: the special it is instead when it starts in the air. `turn`: the frame he turns round on. `turns`: `{from, to}`, all before it strikes: the stick the other way turns him at once, as often as he likes, `Fighter.TURN_HELD` (4) frames apart; his flight and his hold go on. A counter catches on the same frames, and only what comes from the side he faces on that frame. `ledge_up`: px higher than usual a ledge may be. `edge`: at the end of a floor without ledges, the climb a ledge would have been. |
| `sun` | special with a `hold` | The Medjay's sun charge: holding it fills his bar (`Fighter.SUN_FULL` frames in all, in as many goes as he likes); damage that lands on him empties it. With the bar full the press starts the special named here instead, and he has the sun's power for `Fighter.SUN_POWER` frames: half his speed, twice the knockback on his blows, twice the damage to him and no knockback, no throw either |
| `steer_y` | on a special's movement entry with a `vy` | As `steer`, up and down |
| `cooldown` | special only | From its start on, as long as the move lasts and so many frames more, no special of his with a `cooldown` can be started (`Fighter.cooling()`) |
| `stands` | a `shot` move only | It stays where it rose. Its frames count from 0 on the frame it leaves, and once it cannot strike any more he may throw the next |
| `balls` | a `shot` move with `stands` | A list of `[frame, x, y, vx, vy]` (px, and sub-px a frame): the balls he throws on those frames if he is still in the move, each on its own straight way until a floor or a body stops it. The move has two hitboxes: a ball in flight, and its burst, which strikes on one frame. `Sim.rain_balls()` tells where they are |
| `delay` | smash only | `{at, max}`: held Attack holds the next blow back on frame `at`, `max` frames at most |
| `movement` | optional | In a special an entry may also have `vy` (up is negative): it sets his rise or fall outright, with no gravity, and one that rises lifts him off the ground. A list of `{from, to, vx}`. On those frames the fighter's ground speed is set to `vx` forward, in sub-pixels per frame (256 = 1 px per frame). After the last of them the fighter slows by traction, as in any attack |

| Hitbox field | Meaning |
|---|---|
| `gain`, `ghost`, `echo` | The coup (the Warchief): landing a hitbox marked `"gain": true` on a body earns it; his next smash is then repeated by the ancestor: hitboxes marked `"ghost": true` are out only then, and `echo` adds that many tenths of a % to the main blow (its freeze with the ancestor's is at most 30 frames). A shield takes only the fighter's own blow, and the ancestor can still hit who blocked it. The Warchief's down smash has a ghost box on each side, so it follows whichever blow landed. A coup is earned after every launch of the frame: knocked off his feet by a trade, he has none |
| `id` | 0 to 7. When several of the move's hitboxes touch one fighter on the same frame, the lowest `id` wins. Two entries may share an `id` if their frames do not overlap: the later one is the same hitbox, changed (a late hit, written the way Ultimate writes it). It sweeps on from the earlier one |
| `from`, `to` | First and last frame it is out, counting from 0 |
| `x`, `y`, `r` | Centre and radius in whole pixels, from the fighter's feet. `x` is forward (mirrored when facing left). `y` is negative upward |
| `x2`, `y2` | Optional, both or neither. A second centre: the hitbox is then a capsule, every point within `r` of the line from (`x`, `y`) to (`x2`, `y2`). Ultimate's stretched hitbox. For its sweep see §5 |
| `damage` | Tenths of a percent. 150 = 15.0 % |
| `angle` | Degrees, relative to the direction that `flip` picks: 0 forward, 90 up, 180 backward, 270 down. 361 = the Sakurai angle |
| `bkb`, `kbg` | Base knockback and knockback growth, as in Ultimate |
| `hitlag` | Hitlag multiplier in hundredths. 100 = ×1 |
| `set_kb` | Optional, 1 to 300: set knockback (decision 74). The knockback is §6.2's formula with the target at 10 % and `d` = this value, no rage: the same at any percent. Weight and crouch cancel still count |
| `sdi` | Optional, 0 to 300, default 100: the hit's SDI strength in hundredths (decision 74, §6.7) |
| `push` | Optional, 1 to 1600: the speed, in sub-pixels per frame, at which it pushes a raised shield away, in place of the one its damage gives. A parry and a shield break do not read it |
| `over` | Optional, 1 to 100: % more damage on a fighter who already has more than 100 % before the blow; not on a shield |
| `on`, `sticks`, `apart` | Optional. `on`: `"ground"` or `"air"`, where a fighter must be to be hit by it. `sticks` (with `on` ground): one on the main floor is driven into it (STUCK) in place of the launch. `apart`: it meets no other blow, so it neither clanks nor is stopped by one |
| `flip` | Which way is forward for `angle` (Ultimate's flipper). `"F"`: the way the attacker faces. `"B"`: the other way. `"POS"`: away from the attacker, by where the two fighters stand; the way he faces when both stand at the same `x` |
| `tags` | Words for the view only (`sweetspot`, `sourspot`, `late`, `meteor`, `back`). The sim ignores them |

**Shape and sweep.** A hitbox is a circle, or a capsule when it has `x2` and `y2`. On each frame it also covers the line from where it was on the attacker's previous frame of the same move to where it is now. This is Ultimate's hitbox interpolation: a fast hitbox cannot jump past a fighter between two frames. A hitbox does not sweep on its first frame. A stretched one that changed covers the ways of its two ends, if neither went more than 40 px, his own run or fall not counted. Hurtboxes never sweep. §5 gives the exact rules.

**The file must agree with `art/anims/timings.json`** for `classes.short_sword`, because the animations were made to those numbers:
- `len` is the same.
- The frames covered by the hitboxes, joined together, are exactly the `active` windows.
- `charge` is the same.

`tests/core/test_content.gd` checks this for every move (§10). To change a timing, change `timings.json` first, then this file, then the animation.

Frame numbers count from 0. Ultimate counts from 1. So `"from": 14` is "frame 15" in Ultimate's words, and `"iasa": 44` is Ultimate's FAF 45.

**Full example** (four moves written out; they show every field except `x2` and `y2`, which only `getup_attack` uses):

```json
{
  "class": "short_sword",
  "version": 1,
  "_note": "Frames count from 0. Damage in tenths of a percent. x forward, y up is negative, whole pixels from the feet. Hitboxes in id order; the lowest id wins. Must agree with art/anims/timings.json.",
  "moves": {
    "jab1": {
      "kind": "jab", "len": 18, "iasa": 18, "next": "jab2", "next_from": 8, "next_from_whiff": 13,
      "hitboxes": [
        {"id": 0, "from": 4, "to": 5, "x": 12, "y": -24, "r": 8, "damage": 25, "angle": 361, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []},
        {"id": 1, "from": 4, "to": 5, "x": 24, "y": -24, "r": 7, "damage": 25, "angle": 180, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []}
      ]
    },
    "dash_attack": {
      "kind": "dash", "len": 36, "iasa": 34,
      "movement": [{"from": 0, "to": 9, "vx": 900}],
      "hitboxes": [
        {"id": 0, "from": 8, "to": 9, "x": 18, "y": -20, "r": 10, "damage": 90, "angle": 55, "bkb": 60, "kbg": 50, "hitlag": 100, "flip": "F", "tags": []},
        {"id": 0, "from": 10, "to": 11, "x": 18, "y": -20, "r": 9, "damage": 60, "angle": 60, "bkb": 40, "kbg": 50, "hitlag": 100, "flip": "F", "tags": ["late"]}
      ]
    },
    "fsmash": {
      "kind": "smash", "len": 46, "iasa": 44, "charge": 6,
      "hitboxes": [
        {"id": 0, "from": 14, "to": 17, "x": 32, "y": -22, "r": 9, "damage": 150, "angle": 361, "bkb": 30, "kbg": 58, "hitlag": 100, "flip": "F", "tags": ["sweetspot"]},
        {"id": 1, "from": 14, "to": 17, "x": 15, "y": -22, "r": 9, "damage": 120, "angle": 361, "bkb": 45, "kbg": 44, "hitlag": 100, "flip": "F", "tags": ["sourspot"]}
      ]
    },
    "nair": {
      "kind": "aerial", "len": 40, "iasa": 38, "landing_lag": 7, "autocancel_before": 4, "autocancel_from": 30,
      "hitboxes": [
        {"id": 0, "from": 5, "to": 8, "x": 0, "y": -20, "r": 18, "damage": 80, "angle": 361, "bkb": 30, "kbg": 60, "hitlag": 100, "flip": "POS", "tags": []},
        {"id": 0, "from": 9, "to": 20, "x": 0, "y": -20, "r": 16, "damage": 50, "angle": 361, "bkb": 20, "kbg": 50, "hitlag": 100, "flip": "POS", "tags": ["late"]}
      ]
    }
  }
}
```

### 3.2 The short sword's numbers (Track B writes exactly these)

Every number sits inside the band of Ultimate's 20 sword fighters for that move. §10 (`test_moves_sit_in_the_sword_bands`) lists the bands and their source. Where a value sits inside its band is our pick, never one fighter's set. The class is fast, short and light-hitting (PLAN §5.2).

| Move | kind | len | iasa | FAF (Ultimate) | charge | next / next_from / next_from_whiff | landing_lag | autocancel before / from | Hits on (Ultimate's count) |
|---|---|---|---|---|---|---|---|---|---|
| jab1 | jab | 18 | 18 | 19 | | jab2 / 8 / 13 | | | 5 |
| jab2 | jab | 20 | 18 | 19 | | jab3 / 8 / 13 | | | 5 |
| jab3 | jab | 30 | 30 | 31 | | | | | 6 |
| ftilt | tilt | 30 | 26 | 27 | | | | | 9 |
| utilt | tilt | 28 | 25 | 26 | | | | | 7 |
| dtilt | tilt | 24 | 19 | 20 | | | | | 7 |
| dash_attack | dash | 36 | 34 | 35 | | | | | 9 |
| fsmash | smash | 46 | 44 | 45 | 6 | | | | 15 |
| usmash | smash | 44 | 42 | 43 | 5 | | | | 12 |
| dsmash | smash | 46 | 42 | 43 | 4 | | | | 9 |
| nair | aerial | 40 | 38 | 39 | | | 7 | 4 / 30 | 6 |
| fair | aerial | 36 | 34 | 35 | | | 9 | 5 / 28 | 8 |
| bair | aerial | 36 | 34 | 35 | | | 10 | 6 / 28 | 9 |
| uair | aerial | 34 | 30 | 31 | | | 8 | 4 / 26 | 7 |
| dair | aerial | 46 | 44 | 45 | | | 14 | 6 / 36 | 13 |
| getup_attack | getup | 45 | 45 | 46 | | | | | 19 behind, 24 in front |

`jab1`'s FAF is 19, one frame under the sword fighters' lowest (20): a named exception (§1.3). Its `len` of 18 is fixed by `timings.json`, and `iasa` cannot pass `len`. A `len` of 20 is the owner's call (§12.1): it means two more animation frames.

`movement`, three moves:
- `dash_attack`: `[{"from": 0, "to": 9, "vx": 900}]` (the slide).
- `jab2`: `[{"from": 0, "to": 2, "vx": 256}]` and `jab3`: `[{"from": 0, "to": 3, "vx": 256}]` (a small step in, 3 and 4 px, so the combo follows the target).

`fsmash`'s `iasa` is 44, `usmash`'s 42 (FAF 43, the sword fighters' lowest) and `dsmash`'s 42 (FAF 43: at 41 its back hit, blocked, would leave the defender free only 4 frames first; §14, target 7). A missed smash leaves 27, 27 and 24 frames after its last hitbox frame, so it stays punishable. `usmash`'s sweetspot has `bkb` 40 and its sourspot `kbg` 75, so a landed `usmash` still leaves the attacker free before the fighter he hit can answer (§14, target 4). `utilt` has `bkb` 48 for the same reason: with its `iasa` of 25 it keeps the 6 free frames of §14, target 5.

Hitboxes, in file order. `hitlag` is 100 for all but `jab3` (150). The last two columns are for information, from one integer model of the rules of §4 to §6 (the one behind §6.8): knockback on a weight-100 fighter at 0, 50 and 100 % before the hit (KB / 1000, rounded to the nearest whole: the `hit` event's `kb` cuts, so it can be 1 lower), and the lowest % that KOs with no input from the victim (hit at centre stage / hit 5 px in from the ledge, toward the near blast zone).

| Move | id | from-to | x | y | r | damage | angle | bkb | kbg | hitlag | flip | tags | KB at 0 / 50 / 100 % (rounded) | KO % centre / ledge |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| jab1 | 0 | 4-5 | 12 | -24 | 8 | 25 | 361 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab1 | 1 | 4-5 | 24 | -24 | 7 | 25 | 180 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab2 | 0 | 4-5 | 9 | -24 | 9 | 25 | 361 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab2 | 1 | 4-5 | 20 | -24 | 8 | 25 | 180 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab3 | 0 | 5-7 | 10 | -24 | 10 | 50 | 361 | 50 | 55 | 150 | F | | 61 / 75 / 89 | 292 / 146 |
| jab3 | 1 | 5-7 | 27 | -24 | 8 | 50 | 361 | 50 | 55 | 150 | F | | 61 / 75 / 89 | 292 / 146 |
| ftilt | 0 | 8-10 | 29 | -22 | 8 | 90 | 361 | 40 | 55 | 100 | F | | 54 / 75 / 97 | 203 / 110 |
| ftilt | 1 | 8-10 | 13 | -22 | 8 | 90 | 361 | 40 | 55 | 100 | F | | 54 / 75 / 97 | 203 / 110 |
| utilt | 0 | 6-10 | 4 | -48 | 10 | 65 | 88 | 48 | 70 | 100 | POS | | 63 / 85 / 106 | 257 (top) |
| utilt | 1 | 6-8 | 14 | -32 | 8 | 65 | 88 | 48 | 70 | 100 | POS | | 63 / 85 / 106 | 257 (top) |
| dtilt | 0 | 6-8 | 13 | -6 | 7 | 60 | 70 | 40 | 60 | 100 | POS | | 53 / 70 / 87 | 371 (top) / 298 |
| dtilt | 1 | 6-8 | 28 | -4 | 7 | 60 | 70 | 40 | 60 | 100 | POS | | 53 / 70 / 87 | 371 (top) / 298 |
| dash_attack | 0 | 8-9 | 18 | -20 | 10 | 90 | 55 | 60 | 50 | 100 | F | | 73 / 92 / 112 | 237 / 117 |
| dash_attack | 0 | 10-11 | 18 | -20 | 9 | 60 | 60 | 40 | 50 | 100 | F | late | 51 / 65 / 79 | 445 / 269 |
| fsmash | 0 | 14-17 | 32 | -22 | 9 | 150 | 361 | 30 | 58 | 100 | F | sweetspot | 51 / 86 / 121 | **128 / 71** |
| fsmash | 1 | 14-17 | 15 | -22 | 9 | 120 | 361 | 45 | 44 | 100 | F | sourspot | 58 / 80 / 102 | 189 / 98 |
| usmash | 0 | 11-15 | 5 | -48 | 13 | 130 | 88 | 40 | 80 | 100 | POS | sweetspot | 66 / 109 / 151 | **125 (top, anywhere)** |
| usmash | 1 | 11-13 | 16 | -28 | 9 | 110 | 80 | 45 | 75 | 100 | POS | sourspot | 66 / 101 / 136 | 155 (top) |
| dsmash | 0 | 8-10 | 24 | -5 | 9 | 110 | 30 | 50 | 52 | 100 | POS | | 65 / 89 / 113 | 145 / 66 |
| dsmash | 1 | 16-18 | -24 | -5 | 9 | 120 | 30 | 50 | 50 | 100 | POS | back | 65 / 90 / 115 | 140 / 63 |
| nair | 0 | 5-8 | 0 | -20 | 18 | 80 | 361 | 30 | 60 | 100 | POS | | 44 / 66 / 87 | 227 / 134 |
| nair | 0 | 9-20 | 0 | -20 | 16 | 50 | 361 | 20 | 50 | 100 | POS | late | 30 / 43 / 55 | 447 / 286 |
| fair | 0 | 7-10 | 26 | -16 | 12 | 95 | 361 | 30 | 65 | 100 | F | | 47 / 73 / 100 | 178 / 103 |
| fair | 1 | 7-10 | 11 | -22 | 9 | 95 | 361 | 30 | 65 | 100 | F | | 47 / 73 / 100 | 178 / 103 |
| bair | 0 | 8-11 | -26 | -15 | 12 | 110 | 38 | 30 | 72 | 100 | B | | 51 / 84 / 117 | 136 / 76 |
| bair | 1 | 8-11 | -11 | -22 | 9 | 110 | 38 | 30 | 72 | 100 | B | | 51 / 84 / 117 | 136 / 76 |
| uair | 0 | 6-10 | 2 | -50 | 11 | 80 | 85 | 30 | 75 | 100 | POS | | 48 / 75 / 101 | 234 (top) |
| dair | 0 | 12-13 | 4 | 8 | 9 | 120 | 270 | 20 | 80 | 100 | POS | meteor | 44 / 84 / 124 | spikes off stage from about 40 (not rerun); a standing fighter is bounced up, top KO at 214 |
| dair | 1 | 12-16 | 4 | -2 | 9 | 90 | 60 | 30 | 70 | 100 | POS | | 48 / 75 / 102 | 237 / 145 |
| getup_attack | 0 | 18-19 | -25, x2 -8 | -10, y2 -10 | 10 | 70 | 48 | 80 | 48 | 100 | POS | back, capsule | not modelled | |
| getup_attack | 1 | 23-24 | 8, x2 25 | -10, y2 -10 | 10 | 70 | 48 | 80 | 48 | 100 | POS | capsule | not modelled | |

What this gives in play (every figure is from the reference model; §14 lists the ones a playtest checks):
- **Jabs.** The near hitbox of `jab1` and `jab2` uses the Sakurai angle. On the ground at this knockback that is 0, so the target slides 8 to 13 px away. The tip (id 1) uses 180 and pulls him in by as much, as many of Ultimate's sword jabs do. `jab2` and `jab3` step in. So Attack, Attack, Attack lands all three hits from every distance at which the first jab touches (0 to 37 px), at 0 to 180 %. A jab leaves 10 to 13 frames of hitstun, and the next jab hits 8 or 9 frames later. After a jab that hit nothing, the next one starts only from frame 13 (`next_from_whiff`).
- **Tilts** pop the target up a little. `dtilt` leaves you free 8 frames before the target at 0 %, 12 at 30 %, 16 at 60 %; `utilt` 6, 11 and 15; and by then the hit has carried the target less than 20 px sideways. So `dtilt` → jab or `utilt`, `utilt` → `utilt`, and from 30 % `utilt` → jump → `uair` are real combos. `utilt` and `usmash` reach a fighter standing on a low platform.
- **Aerials** are the main way in. `nair` is out on frame 6 and lasts, `fair` reaches furthest, `bair` is the strong one, `uair` juggles, `dair` spikes on its first two frames. `fair` and `bair` sit low (centre 15 or 16 px above the feet, radius 12), so a rising short-hop aerial, the thing Jump + Attack gives, hits a standing fighter (§14, target 2).
- **Smashes** are the KO moves and cost 24 or more frames if they miss. `usmash`'s sweetspot catches a standing fighter up to 19 px in front; further out the sourspot hits.
- **Low %.** Almost no hit leaves the attacker open to the fighter he just hit. The exception is `fsmash` at 0 to 5 %: the slide of §6 carries the target only 26 to 35 px, so he can dash back and jab before the attacker is free. That is an owner decision (§14, target 4). The next worst cases on a fresh fighter: the `usmash` sweetspot and sourspot (free 5 frames after the target, who is in the air beside him and needs 6 for his fastest aerial), the late hit of `dash_attack` (4 frames, the target 29 px away) and `dsmash` front (9 frames, 63 px).

**About KO %.** With no input from the victim:

| Move | Centre stage | 5 px from the ledge | With the best DI |
|---|---|---|---|
| `fsmash` sweetspot | 128 | 71 | 139 / 79 |
| `fsmash` sweetspot, full charge | 84 | 42 | |
| `usmash` sweetspot (off the top) | 125 from the floor, 110 from a low platform, 94 from the top platform | same | 127 |
| `dsmash` front / back | 145 / 140 | 66 / 63 | 161 / 155 and 77 / 74 |
| `bair` | 136 | 76 | 148 / 85 |
| `dair` spike on a fighter off stage | from about 40 (under 20 he can still jump back). Not rerun with the merged rules | | |

"The best DI" is the DI and LSI of §6 (the stick tried every 10°), which work on tumble launches only. The CPU and a new player do not DI, so the first columns are what the owner will see: a Life usually ends between 63 and 145 %. `docs/COMBAT.md` §7 asks for 100 to 150 % "sideways from the ledge" too. On this stage that cannot hold together with the centre: the ledge is half as far from the blast zone as the centre, so a ledge KO always comes at a bit over half of the centre's %. The centre is the one this spec meets (and what the test of §10 checks). To make every KO later, lower `launch_rate` or move the blast zones out, both on the panel; the off-screen arrows (§2.5) keep a fighter readable out there.

**Example 2 of §6.8** uses a hitbox with angle 361, bkb 25, kbg 20. It is a correct example of a weak Sakurai-angle hit that slides, but it is **not a shipped hitbox** (`jab1`'s near hitbox has kbg 15). A test that needs it (`test_jab_slide_matches_example_2`) builds it in the test: copy the fixture's dictionary and give `jab1`'s hitboxes those numbers. Examples 1 and 3 use `fsmash` id 0 as shipped. Example 4 uses `usmash` id 0 as shipped (bkb 40).

### 3.3 `content/tuning.json`

Every number the owner may tweak. One entry per number:

| Field | Meaning |
|---|---|
| `key` | The name the sim uses. Lower case |
| `value` | What the game uses. The owner changes this |
| `default` | The value this spec ships. The panel's Reset uses it. Never edited by hand |
| `min`, `max`, `step` | The slider's range and step. `min ≤ value ≤ max`. A value need not sit on the step grid: 16 defaults and 10 maxima are Ultimate's exact numbers between steps (for example `run_speed` 943 with `min` 300 and `step` 8). The panel shows the exact number with the knob on the nearest step; dragging gives step values, − and + move one step from the exact value, and Reset gives the exact default back |
| `label` | Plain English, shown on the panel |
| `group` | The panel's section |
| `unit` | `subpx` (sub-pixels per frame, 256 = 1 px per frame), `frames`, `px`, `percent`, `x1000` (thousandths), `x100` (hundredths), `count`, `hp` (thousandths of a shield point), `stick` (a stick value out of 127) |

**Example** (three entries; the rest follow the table below, in that order):

```json
{
  "version": 1,
  "_note": "value is what the game uses. default is the shipped value. Whole numbers only. F5 in the game reloads this file.",
  "entries": [
    {"key": "walk_speed", "value": 618, "default": 618, "min": 200, "max": 1500, "step": 8, "unit": "subpx", "group": "Ground", "label": "Walk speed (at full stick)"},
    {"key": "launch_rate", "value": 100, "default": 100, "min": 50, "max": 200, "step": 5, "unit": "percent", "group": "Launch", "label": "How far every hit launches (100 = normal)"},
    {"key": "blast_right", "value": 630, "default": 630, "min": 510, "max": 900, "step": 5, "unit": "px", "group": "Stage", "label": "Right KO line"}
  ]
}
```

**All 101 entries.** Source (`src`):
- U = Ultimate's value, the same for every sword fighter. "U (LIKELY)" when the research is only LIKELY.
- P = our pick: Ultimate's value differs per fighter, and this one sits inside the sword fighters' band (PLAN §3). The notes say where it comes from.
- unverified = Ultimate's value or rule was not found, so the number is a tunable starting value. Each one is in "Still unverified" below.
- E = today's constant in `core/stage.gd`. Only the blast lines: they belong to our stage, not to Ultimate. They are the usual stage's; the causeway moves its side lines out with its floor's ends (§1.3).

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
| Ground | turn_frames | 4 | 1 | 20 | 1 | frames | Standing turn length | the owner's pick (§1.3) |
| Ground | run_turn_brake | 200 | 100 | 400 | 10 | x100 | Run turnaround braking (× grip) | unverified |
| Ground | skid_act_frame | 3 | 0 | 20 | 1 | frames | Skid: frame attacks, shield and dodges open | unverified |
| Ground | skid_dash_frame | 6 | 0 | 20 | 1 | frames | Skid: frame a new dash opens | unverified |
| Ground | teeter_stick | 95 | 24 | 127 | 1 | stick | Walking into an edge: stick needed to walk off | unverified |
| Jump | jumpsquat_frames | 3 | 1 | 10 | 1 | frames | Crouch before a jump | U |
| Jump | short_hop | 977 | 300 | 2500 | 8 | subpx | Short hop strength | P |
| Jump | full_hop_boost | 2479 | 500 | 5000 | 8 | subpx | Full hop: speed of its fast start | P |
| Jump | boost_frames | 4 | 1 | 10 | 1 | frames | Full hop: length of its fast start (at 0 the full hop's own rise never started and it was a short hop: the full audit's MOVE-4) | U |
| Jump | full_hop_rise | 944 | 300 | 2500 | 8 | subpx | Full hop: speed after the fast start | P |
| Jump | air_jump | 1395 | 300 | 3000 | 8 | subpx | Double jump strength | P |
| Jump | air_jumps | 1 | 0 | 5 | 1 | count | Jumps in the air | P |
| Jump | landing_frames | 2 | 1 | 12 | 1 | frames | Light landing lag | U (LIKELY) |
| Jump | heavy_landing_frames | 4 | 1 | 12 | 1 | frames | Heavy landing lag (after falling at top speed) | P |
| Jump | heavy_landing_after | 4 | 0 | 30 | 1 | frames | Frames at top fall speed that make a landing heavy | unverified |
| Jump | jump_speed_x | 509 | 0 | 1500 | 8 | subpx | Jump: sideways speed from the stick | unverified |
| Jump | jump_speed_x_mul | 80 | 0 | 100 | 5 | percent | Jump: share of the ground speed kept | unverified |
| Jump | jump_speed_x_max | 696 | 100 | 2000 | 8 | subpx | Jump: top sideways speed at take-off | unverified |
| Jump | air_jump_x | 90 | 0 | 100 | 5 | percent | Double jump: sideways speed (share of air speed) | unverified |
| Air | gravity | 52 | 10 | 200 | 1 | subpx | Gravity | P |
| Air | fall_max | 900 | 200 | 2500 | 8 | subpx | Top falling speed | P |
| Air | fast_fall | 1440 | 300 | 4000 | 8 | subpx | Fast-fall speed | P |
| Air | air_speed | 647 | 100 | 2000 | 8 | subpx | Top sideways speed in the air | P |
| Air | air_accel_base | 5 | 0 | 60 | 1 | subpx | Air control: base | P |
| Air | air_accel_add | 37 | 0 | 200 | 1 | subpx | Air control: extra at full stick | P |
| Air | air_friction | 5 | 0 | 60 | 1 | subpx | Air slowdown with the stick at rest, or above the stick's speed | P |
| Air | fall_through_stick | 87 | 24 | 127 | 1 | stick | Holding down this far falls through thin platforms | unverified |
| Ledge | ledge_stick | 64 | 24 | 127 | 1 | stick | Ledge: stick needed to climb or drop | unverified |
| Ledge | ledge_jump_lockout | 0 | 0 | 60 | 1 | frames | Ledge: no regrab for this long after a ledge jump | unverified |
| Body | weight | 100 | 50 | 150 | 1 | count | Weight (heavier = launched less) | P |
| Body | aura_from | 0 | 0 | 999 | 10 | percent | Aura: the damage it starts at (0 = no aura) | the owner (the Shaolin: 170) |
| Body | aura_launch | 200 | 100 | 300 | 5 | percent | Aura: knockback dealt and taken while it lasts | the owner |
| Body | push_speed | 375 | 0 | 1500 | 15 | subpx | Body push: how fast overlapping fighters slide apart (0 = fighters pass through each other) | U (0.7 u) |
| Body | push_front | 8 | 0 | 60 | 1 | px | Body push: how far his body blocks in front of his feet | P: Ultimate's 1.8 u is 4 px on our scale, *unverified* whether that is the whole area; at 8 px apart our bodies still hide each other |
| Body | push_back | 8 | 0 | 60 | 1 | px | Body push: how far his body blocks behind his feet | P, as push_front |
| Body | push_weight | 55 | 1 | 250 | 1 | count | Body push: how hard he shoves and resists (Ultimate's jostle weight x 10) | U: Roy 5.5; the Ronin 50 (Marth), the Knight 73 (Ganondorf) |
| Body | push_off_edge | 1 | 0 | 1 | 1 | count | Body push: 1 = lying, dizzy or hit fighters can be shoved off an edge | U |
| Body | push_air | 1 | 0 | 1 | 1 | count | Body push: 1 = airborne fighters push softly, 0 = only on the ground | U |
| Input | buffer | 9 | 1 | 14 | 1 | frames | How early a press still counts (a held button keeps it longer) | U |
| Input | smash_window_side | 6 | 5 | 7 | 1 | frames | Direction then Attack within this many frames = forward smash (stick sensitivity: 5 low, 6 medium, 7 high) | U |
| Input | smash_window_updown | 4 | 3 | 5 | 1 | frames | Up or down then Attack within this many frames = up or down smash (3 low, 4 medium, 5 high) | U |
| Input | fsmash_stick | 102 | 64 | 127 | 1 | stick | How far sideways the stick must be for a forward smash | unverified |
| Launch | launch_rate | 100 | 50 | 200 | 5 | percent | How far every hit launches (100 = normal) | U |
| Launch | launch_speed | 16067 | 5000 | 40000 | 100 | x1000 | Launch speed per point of knockback | U |
| Launch | launch_decay | 27 | 5 | 100 | 1 | subpx | How fast a launch slows down | U |
| Launch | hitstun_factor | 400 | 100 | 800 | 10 | x1000 | Hitstun per point of knockback | U |
| Launch | tumble_frames | 32 | 10 | 80 | 1 | frames | Hitstun needed to tumble | U (LIKELY) |
| Launch | hitlag_scale | 100 | 0 | 300 | 5 | percent | Freeze on hit (100 = normal) | U |
| Launch | di_max | 974 | 0 | 3000 | 10 | x100 | How much the victim can bend a launch (974 = 9.74°) | U |
| Launch | ground_bounce | 800 | 0 | 1000 | 50 | x1000 | Speed kept when a tumbling hit drives a standing fighter into the floor | unverified |
| Launch | bounce_hold | 2 | 0 | 20 | 1 | frames | Freeze when bounced off a wall or ceiling | unverified |
| Smash | charge_max | 60 | 10 | 180 | 1 | frames | Longest smash charge | U |
| Smash | charge_hold | 120 | 0 | 300 | 1 | frames | How long a full charge can still be held before it goes off | U |
| Smash | charge_mult | 1400 | 1000 | 2500 | 50 | x1000 | Damage at full charge | U |
| Shield | shield_max | 50000 | 10000 | 150000 | 1000 | hp | Shield strength | U |
| Shield | shield_drain | 150 | 0 | 1000 | 10 | hp | Shield lost per frame held | U |
| Shield | shield_regen | 80 | 0 | 1000 | 10 | hp | Shield regained per frame | U |
| Shield | shield_regen_delay | 10 | 0 | 60 | 1 | frames | Wait after the shield goes down before it regrows | U (LIKELY) |
| Shield | shield_damage | 119 | 0 | 400 | 1 | x100 | Damage attacks do to a shield | U |
| Shield | shield_reset | 37500 | 1000 | 150000 | 500 | hp | Shield strength after a break | U |
| Shield | shield_size | 25 | 5 | 60 | 1 | px | Shield bubble radius when full | P |
| Shield | shield_tilt | 8 | 0 | 30 | 1 | px | How far the stick moves the shield bubble | unverified |
| Shield | shieldstun_factor | 800 | 0 | 2000 | 50 | x1000 | Shieldstun per % of damage | U |
| Shield | shield_push | 48 | 0 | 200 | 1 | subpx | Pushback per frame of shieldstun | U |
| Shield | shield_push_max | 696 | 0 | 2000 | 8 | subpx | Largest pushback | U |
| Shield | shield_rebound | 214 | 0 | 1000 | 2 | subpx | Attacker's pushback per 10 % blocked | U |
| Shield | parry_frames | 3 | 1 | 10 | 1 | frames | Parry window: the shield drop's first frames (Ultimate 5) | owner: "just make it harder to get" |
| Shield | shield_rebound_add | 13 | 0 | 200 | 1 | subpx | Attacker's pushback, fixed part | U |
| Shield | shield_rebound_air_brake | 27 | 0 | 200 | 1 | subpx | How fast the attacker's pushback slows in the air | unverified |
| Shield | shield_break_pop | 1474 | 300 | 3000 | 8 | subpx | How high a shield break throws you | P |
| Shield | break_stand_frames | 31 | 1 | 120 | 1 | frames | Standing up after a shield break, before the dizziness | unverified |
| Shield | dizzy_frames | 400 | 30 | 600 | 10 | frames | Stun after a shield break (minus your %) | U |
| Dodge | dash_roll_frames | 5 | 0 | 10 | 1 | frames | Shield this early in a dash gives a forward roll | U (LIKELY) |
| Dodge | roll_distance | 66 | 20 | 150 | 1 | px | How far a roll goes | P |
| Dodge | airdodge_frames | 47 | 20 | 119 | 1 | frames | Air dodge length (no direction) | P |
| Dodge | airdodge_dir_frames | 79 | 20 | 119 | 1 | frames | Air dodge length, sideways | P |
| Dodge | airdodge_up_frames | 103 | 20 | 119 | 1 | frames | Air dodge length, straight up | P |
| Dodge | airdodge_down_frames | 64 | 20 | 119 | 1 | frames | Air dodge length, straight down | P |
| Dodge | airdodge_speed | 2249 | 0 | 5000 | 8 | subpx | Air dodge with a direction: start speed | P |
| Dodge | airdodge_brake | 240 | 8 | 1000 | 8 | subpx | Air dodge with a direction: slowdown per frame | unverified |
| Dodge | airdodge_end_speed | 696 | 0 | 2500 | 8 | subpx | Air dodge with a direction: the slide ends at this speed and he carries it on | U |
| Dodge | airdodge_pull | 15 | 0 | 20 | 1 | px | Air dodge with a direction: the short pull the other way first | U (LIKELY) |
| Dodge | airdodge_land_lag | 10 | 2 | 40 | 1 | frames | Landing lag after an air dodge (no direction) | U |
| Dodge | airdodge_dir_land_lag | 10 | 2 | 40 | 1 | frames | Landing lag after an air dodge with a direction, landing at its end | U |
| Dodge | airdodge_dir_land_lag_max | 20 | 2 | 40 | 1 | frames | Landing lag after an air dodge with a direction, landing at once | U |
| Knockdown | down_frames | 220 | 25 | 600 | 5 | frames | Lying down before getting up by itself | U |
| Knockdown | lock_frames | 20 | 1 | 60 | 1 | frames | Hit while down: how long the bounce on the floor lasts | unverified |
| Knockdown | getup_frames | 29 | 10 | 90 | 1 | frames | Getup length | U |
| Knockdown | getup_invuln | 22 | 0 | 90 | 1 | frames | Getup safe frames | U |
| Match | lives | 3 | 1 | 99 | 1 | count | Lives per player | U |
| Stage | blast_left | -150 | -400 | -30 | 5 | px | Left KO line; Smugglers' Cave: -210, the nearest at which no plain throw from the picture's edge kills under 30 % (`Stage.OPEN_LEFT`) | E |
| Stage | blast_right | 630 | 510 | 900 | 5 | px | Right KO line | E |
| Stage | blast_top | -150 | -500 | -50 | 5 | px | Top KO line | E |
| Stage | blast_bottom | 410 | 270 | 700 | 5 | px | Bottom KO line | E |

Notes:
- `launch_speed` 16067 = 0.03 units × 2.092 px × 256 × 1000. `launch_decay` 27 = 0.051 × 2.092 × 256, rounded.
- `buffer` cannot pass 14: button ages are stored in 4 bits. It cannot be 0 either: a press counts while its age is **below** `buffer`. A held press is kept at age `buffer` − 2 (§4.5). Ultimate's 9 frames are SURE (01 §1.4).
- `smash_window_side` and `smash_window_updown` are Ultimate's stick sensitivity setting: 5 and 3 (low), 6 and 4 (medium, the default), 7 and 5 (high). Low makes a smash harder to get by accident. Ultimate has no setting that turns flick smashes off, so neither do we.
- `di_max` 974 is Ultimate's 9.74° exactly: angles are in hundredths of a degree (§6).
- `ground_bounce` 800 is the ×0.8 that SSBU-Calculator and HDR's changelog give as Ultimate's; SmashWiki says the bounce costs 5 %, and the in-flight floor bounce is ×0.9.
- `bounce_hold` 2: Ultimate holds a fighter against a wall or ceiling for 2 to 20 frames by a rule that is not known; 2 is its minimum.
- `weight` 100 is our pick inside the sword fighters' band.
- The `unverified` movement rows are on the panel for that reason only. When movement feels wrong, try these first: `turn_frames`, `skid_act_frame`, `heavy_landing_after`, `jump_speed_x_mul`.
- `fall_max`, `fast_fall`, `short_hop`, `full_hop_*` and `air_jump` are the top of the sword fighters' band for heights, and its bottom for fall speeds. Gravity stays where it was.
- `shield_size` 25 px is Marth's 11.9 u. The cast's median is 11.55 u (24 px) and Mario's is 9.7 u (20 px). The bubble shrinks to 15 % of it as the shield empties (§6.6).
- `shield_rebound` 214 = 0.04 u per % × 10 % × 535.552 sub-pixels; `shield_rebound_add` 13 = 0.025 u. On the ground the rebound slows by the attacker's traction × 1.1, a constant. `shield_rebound_air_brake` 27 is Ultimate's 0.05 u, from a parameter whose use is not known.
- `shield_regen_delay` 10 is LIKELY: a parameter and a mod's copy of the game's code agree.
- `shield_break_pop` 1474 throws a fighter 78.7 px (37.6 u) up with our gravity 52, in a 59-frame flight (1400 did with gravity 47, in 63 frames). Ultimate sets a height per fighter: 33 to 58 u for most, 40 u in the middle, Mario 44.1 u. How Ultimate turns the height into a speed is not known.
- `dash_roll_frames` 5 is Ultimate's `dash_escape_frame`.
- `roll_distance` 66 px = 31.6 u, the middle of the cast (Mario: 67 px forward, 64 back).
- The air dodge lengths are per fighter in Ultimate (no direction: cast 38 to 63, median 49), set so that everyone falls about the same distance in one. Ours are Cloud's (47; 79 sideways, 103 up, 64 down), because our gravity and fall speed are his: our pick (P), derived from that rule. They were Mario's (52; 86, 115, 71) while our gravity and fall were close to his. They stop at 119 so that dodge staling cannot change during a dodge (§6.6).
- `airdodge_speed` 2249 = 4.2 u is Mario's, the top of the cast's 4.0 to 4.2: our pick. `airdodge_end_speed` 696 = 1.3 u is Ultimate's (the research gives no spread), and so is the 20 u slide (every fighter but Ness, Lucas and Little Mac). `airdodge_brake` 240 is ours, chosen so the slide is 10 703 sub-pixels, Ultimate's 20 u. The slide then hands `airdodge_end_speed` on to his own speed, its sideways part not capped at `air_speed` (research 03, LIKELY; §6.6). `airdodge_pull` 15 px (7.2 u) is Ultimate's 7 u (LIKELY), to the whole pixel.
- `airdodge_dir_land_lag` 10 and `airdodge_dir_land_lag_max` 20 are Ultimate's two ends. The straight line between them (§6.6) is ours.
- `down_frames` 220 is Ultimate's `down_frame`: how long a fighter who presses nothing lies after the bound (245 frames from the landing). Any getup option (§6.6) gets him up from the bound's end, `state_frame` 25.
- `getup_frames` 29 and `getup_invuln` 22 are Ultimate's neutral getup: he acts on its frame 30, and frames 23 to 29 can be hit.
- `lives` 3 is Ultimate's default stock count, 1 to 99 ([08] #1, SURE). `Sim.new()`'s own default stays 2: it is only for tests.
- The first numbers to reach for when the fight feels wrong, in this order (COMBAT §9): `launch_rate` (KOs too early or too late), `hitlag_scale` (hits feel weak or sticky), `gravity` and `fall_max` (floaty or heavy), `shield_damage` and `shield_regen` (shields too strong), `down_frames` (lying down too long), `lives` (matches too long).
- **Hard limits.** `Tuning` keeps these in code, whatever `min` and `max` the file says, because breaking them breaks the sim and not just the feel: every value is 0 or more except `blast_left` and `blast_top`; `buffer` is 1 to 14; `charge_max`, `weight`, `shield_max`, `jumpsquat_frames`, `landing_frames`, `heavy_landing_frames`, `dash_frames`, `turn_frames`, `getup_frames`, `down_frames`, `lock_frames`, `airdodge_frames`, `airdodge_dir_frames`, `airdodge_up_frames`, `airdodge_down_frames`, `airdodge_land_lag`, `airdodge_dir_land_lag` and `airdodge_dir_land_lag_max` are 1 or more; the four air dodge lengths are at most 119 (so dodge staling cannot change during a dodge, §6.6). `set_value()` and the loader refuse a value outside them (the old value stays, an error is pushed). The sim divides by `charge_max`, `weight + 100`, `shield_max` (the bubble, §6.6) and the length of an air dodge with a direction (made from `airdodge_dir_frames`, `airdodge_up_frames` and `airdodge_down_frames`, so never under the smallest of them), and by no other tunable. The view divides by `turn_frames`, `getup_frames` and `land_lag` (§8.6).

**Not tunable** (Ultimate's fixed rules, constants in `core/`):
- the Sakurai angle's 60, 88 and 38; angle 0 becoming 32° from 120 KB;
- the 1v1 ×1.2; the fresh ×1.05 and the stale table; the short-hop ×0.85;
- the knockback formula's numbers (1.4, 18, the 0.3 share of staling); rage (×1 at 35 %, ×1.1 at 150 %); crouch cancel (KB ×0.85, hitlag ×0.67, hitlag cap 20); the KB cap 2500;
- the slide cap 4445; the gravity boost; the vertical cap 8033; the vertical-launch gravity (0.042 + 0.000336 × weight) and fall 964; the speed-up;
- the hitlag formula's numbers, its cap 30 and the player factors;
- the DI stick values 24 and 120; LSI's ×1.095 and ×0.92 and its bands; SDI's 1071, its wait of 4 and its line of 89;
- the bounce speeds 428 and 536 and factors 0.9, 0.95 and 0.8; the hitstun cancel frames 39 and 44 and speeds 1339 and 1071; the stacking limits 0.5 and 0.9; the top line speed 1285; the ledge lockout of 30 after a hit;
- the shieldstun factors 0.725 and 0.33 and its cap of 60; the attacker's ground brake × 1.1; shield minimum 3, drop 11, and the 10 blocked hits that open the shieldstun cancel;
- the dodge staling numbers (the 5 levels, the slower rates, the 120 and 60 frames of recovery);
- the shield-break flight's 300 intangible frames, the 33-frame wake-up and the dizzy mash values;
- the directional air dodge's 4 pull frames, its drift and ledge grab from frame 25 and the waveland's × 0.85 and 2.0 u cap; the neutral air dodge's drift from frame 20; the lock limit of 2;
- every ledge and respawn number except `ledge_stick`, `ledge_jump_lockout` and the picks below;
- the stick table of §2.3 (`teeter_stick`, `fall_through_stick`, `ledge_stick` and `fsmash_stick` are tunable only because Ultimate's are not known);
- the dash's hold, dash-back and re-dash frames; the turn dash's 2 frames; the speed caps 1607 and 1339.

**Constants we picked** (not tunable, and not Ultimate's confirmed values; each is in "Still unverified"):
- the bubble's height (20 px up, the middle of our body);
- the hurtbox sizes and the body size;
- the roll and spot dodge lengths, their intangible frames and the spot dodge's attack frame: Mario's, which are the cast's usual values (the attack frame spreads 19 to 24 across the cast); the rolls' speed curves and the air dodge pull's (§6.6, shaped on Ultimate's);
- the 25-frame knockdown after a shield break (the missed tech's bound; Ultimate's length was not found);
- the ledge jump's rise (`LEDGE_JUMP_RISE`, Mario's 38.165 u) and the ledge grab box's height (`GRAB_TOP`, `GRAB_BOTTOM`: our pick inside the sword band, 06 §3);
- `HOLD_LIFE` 2 (vanilla's held-command lifetime, LIKELY; what happens after the release is not known).
- `DASH_BUFFER` 9, the dash buffer (§4.5): the owner made it 3 longer on 2027-01-01, for a game that feels less stiff. Ultimate's, from player guides, is 6 frames (7 when held 2 frames or more) or 7 (LIKELY).

#### Still unverified

One list for the whole spec. Each line is a tunable starting value, or one place in the text, until someone finds Ultimate's value or rule. Grouped by part.

**Controls (§2, §4.5):**
- `fsmash_stick` 102 (0.8). Ultimate's forward smash x threshold is not among the named values; P has unnamed 0.8 entries beside the dash values.
- Stick jump on by default for gamepads (Ultimate's default remembered as on, not confirmed). View setting, F9.
- The right stick counts as pushed past 64 (0.5). View constant.
- A held press lasts about one frame after its button is let go (`HOLD_LIFE` 2).
- The stick jump waits `buffer` frames like a press but is not kept by holding the stick (ours, decision 94).
- Diagonals: up or down wins when |y| ≥ |x|, for tilts, smashes, aerials and the right stick.
- A flick's window counts the frame it left neutral as 1 (Ultimate's < or ≤ not known).
- Two jump buttons: we look at every jumpsquat step (Ultimate's `jump_mini_button_frame` 2 not decoded).
- Whether a status change clears the other waiting presses (we keep them).
- Whether a buffered Attack keeps the stick of its press frame (we read the stick when it is used).
- A Smash press counts 8 frames (1 to 8 after the press).
- The forward roll out of a dash: `state_frame` 0 to 4 (`dash_roll_frames` 5; the off-by-one of `dash_escape_frame` not checked).
- Up smash out of jumpsquat: the stick it needs (we use the up smash's 91), and that a press on the jump's own frame stays the short-hop aerial.
- RUN_TURN keeps every ground attack but `usmash` off for its whole length. Ultimate turns them off at its start (07 N4, LIKELY) and lets any ground move cancel a run turnaround (SmashWiki, SURE); the frame they come back was not found (`run_turn_cancel_enable_frame` 10 and `turn_run_back_cancel_enable_frame` 11 are not decoded).
- The air order (we use Smash 4's).
- A dodge flick waits like a press (§4.5, `flicks`): the bookkeeping is ours; Ultimate buffers stick commands in a way not decoded.
- The dash buffer (§4.5): its length, 9, ours since 2027-01-01 (the 10 when held comes from the flick's 2-frame window); that a buffered dash comes out with the stick let go; that a dash flick the other way, or any push the other way on its second frame, drops a waiting one, and that a waiting dash beats a crouch (ours). How Ultimate makes and keeps its dash commands was not decoded.

**Hits (§5, §6):**
- `ground_bounce` 800 (×0.8; SmashWiki suggests ×0.95, the in-flight floor bounce is ×0.9).
- `bounce_hold` 2 (Ultimate holds for 2 to 20 frames by a rule not known).
- A bounce cuts the hitstun **left** by ×0.8 ([05]), not the first amount ([02]).
- A floor bounce mirrors the launch only when it points into the floor (`isin(kb_angle) < 0`); one that still points up, because his own fall brought him down, keeps its angle. [05] says he bounces back up; how Ultimate turns the launch at the floor was not found.
- Several hits on one target in one frame: Melee's order (all damage first, one P, the largest KB launches).
- Hitlag is set to the new value, not kept at the larger (Melee). This holds for shield hits too.
- The victim turns to face the attacker (Melee).
- Gravity comes before the move on a launch's first frame (C's model puts it after).
- The vertical-launch band counts both ends (7000 and 11000).
- After hitstun, a fall faster than `fall_max` slows by `gravity` per step.
- Hitstun reads the KB after `launch_rate` (C reads it before).
- No sweep on a hitbox's first frame.
- No sideways flick out of TUMBLE.
- The hitstun cancel at `state_frame` 39 and 44: Ultimate's frames 40 and 45, counted from the hit frame.
- An air jump ends `short_hop`, and with it the ×0.85.
- A downward hit on a standing fighter that does not tumble keeps its sideways part as a slide.
- The top line compares the launch's upward speed (Ultimate does not say which speed; Melee uses the launch, [08] N6).
- A hit on an invincible fighter enters the attacker's stale queue (we say yes, the simplest). His shield still blocks as usual (the bubble is not a hurtbox).
- SDI's new direction: an axis points a way from 24 (the dead zone), and crossing the 0.7 line from inside counts too. SmashWiki gives the rule in words; the code was not seen. Shield SDI also waits for the second frozen frame.
- Landing in HITSTUN keeps the whole sideways part of the launch as a slide ([02] names `damage_speed_landing` 0.5 as a possible factor; not decoded).

**Shield, dodges and lying (§2.4, §6.6):**
- `shield_tilt` 8 px: how far a tilted shield moves.
- `shield_rebound_air_brake` 27: whether and how the attacker's rebound works in the air.
- `break_stand_frames` 31; whether that stand-up is intangible; the length of the knockdown after a break (we use the missed tech's 25) and whether it can be hit.
- The sword fighters' roll and spot dodge frames, intangible frames and spot-dodge attack frame: ours are Mario's, the cast's usual ones.
- `shield_break_pop`: how Ultimate turns the break height into a start speed; whether the flight can grab a ledge (we say no).
- The sword fighters' air dodge lengths and directional speed: our lengths are Cloud's and our speed Mario's (`airdodge_frames`, `airdodge_dir_frames`, `airdodge_up_frames`, `airdodge_down_frames`, `airdodge_speed`), chosen to match our fall.
- `airdodge_brake` 240 (made to fit the 20 u) and the pull's curve; the frame the slide hands on its speed (ours: after `state_frame` 10; Ultimate's model: its frame 12 to 14); whether a stale one hands on 1.3 u (LIKELY in the research) where ours scales it with the slide (464 fully stale); whether the waveland counts after the hand-on (ours: yes).
- The directional air dodge's length and landing lag between the measured directions (straight lines, §6.6; ours gives 91 frames at 45° up, Cloud's is 94).
- Whether a neutral air dodge slows before its frame 20 (ours keeps `vx`; a rebuild of the game's movement code brakes it by `escape_air_brake`, value not found).
- The speed curve inside a roll: ours are shaped on Ultimate's measured ones (§6.6), but our forward roll moves at full speed on its first frame, where Ultimate's barely moves on frames 1 and 2.
- The rounding of stale dodge lengths and of the stale spot dodge's attack frame (fully stale: Ultimate's frame 28, ours 27).
- `lock_frames` 20; whether a hit while lying (after the bound) can lock; whether the 220-frame timer includes the bound.
- No shield drain during shieldstun; a later shield hit replacing the shieldstun.
- Records against a fighter whose shield broke earlier in the same frame are void: no event, hitlag, stale entry or rebound (§5). The hit that breaks a shield gives its attacker no rebound. Our picks.
- Stacking only while the target has hitstun left (HITSTUN or TUMBLE with `stun > 0`, or the LANDING of a hitstun landing, which keeps its `stun`, §5). No source says whether Ultimate compares the launches once hitstun is over (the Fable audit's M1; our pick).
- The bubble tested before the body, hitbox by hitbox (Melee's order; Ultimate's code not seen).
- Which presses count for dizzy mashing (we count Attack, Special, Jump, Shield, Grab and a new stick push).

**Boxes and data (§3.1, §3.2, §5):**
- Hurtbox sizes, placement and postures, and the bubble's height (20 px): our pick on the drawn body; Ultimate's data was not found.
- Reading Ultimate's motion cancel frame as the FAF, so `iasa` = it − 1: may be off by 1.
- `next_from_whiff` 13 and its rule: only 8 of 19 sword fighters' jab scripts set the no-hit flag (frames 12 to 18); what the others do on a miss was not read.
- The POS flip when both fighters stand at the same `x`: our pick (the attacker's facing).
- The part order (body, legs, head) and the touch point: our picks.
- `SWEEP_MAX` 128 px: our pick; Ultimate's rule for a hitbox that teleports was not found.
- A two-point hitbox (`x2`, `y2`) sweeps with both ends when its entry changed, up to `SWEEP_LINE` 40 px: our pick (hitbox review, 23 Dec: 11 swings jumped past a standing body). [09] says Ultimate's stretched hitboxes do not sweep.
- The bubble uses the hurtbox touch test, so a touch shallower than 54 sub-px misses it too ([09] gives the glancing blow for hurtboxes only).
- The hurtbox status constants (normal 0, invincible 1, intangible 2): LIKELY.
- The `dair` spike's KO % off stage: not rerun with the corrected maths.
- Target 2's reach (§14): modelled with the short hop of §4.7 and its take-off drift, whose formula is unverified (Movement, below).

**Movement, ledges and respawn (§4.7):**
- `turn_frames` 4: the turn's length, the owner's pick (§1.3; it was 8). Ultimate's sword fighters turn for at least 10 to 15 frames (sound cues; the exact lengths were not found).
- `run_turn_brake` 200: when Ultimate doubles the turnaround brake.
- `skid_act_frame` 3 and `skid_dash_frame` 6: the skid's gates (a mod changelog says 5 for the dash).
- A back dash flick made on a dash's `state_frame` 6 to 9: ours, the dash back from the buffer when the dash ends (§4.7.3); a standing turn is the other reading. 07 §1.3 (SURE) calls the pivot at a dash's end tightly timed, and §4.7.10's source has it needing a fresh flick there: both fit the standing turn better. Kept with the owner's "Ultimate's buffer"; for the tight pivot, `_dash()` would drop the back slot on `state_frame` 6 to 9.
- `teeter_stick` 95: the stick needed to walk off an edge.
- Which ground states stop at an edge (§4.7.5). [06] §1.5 (LIKELY) settles ATTACK, DASH, SKID, JUMPSQUAT, LANDING, the shield and the dodges (stop) and RUN and HITSTUN (off). Our picks: IDLE, CROUCH, TURN, TURN_DASH and TEETER stop; RUN_TURN and the dizzy and lying states go off; HITSTUN goes on in the air facing out, and is the edge slip with his back to the edge (§2.4b, attack audit #73).
- `heavy_landing_after` 4: what `landing_heavy_frame` means.
- `jump_speed_x`, `jump_speed_x_mul`, `jump_speed_x_max` and `air_jump_x`: the formulas they go in.
- `fall_through_stick` 87.
- `ledge_stick` 64: the climb and drop sectors (`cliff_climb_stick` 50° and an unnamed 75° are not decoded).
- `ledge_jump_lockout` 0: the two rebuilds disagree, 0 and 44.
- "Just after a ledge drop" for the fast fall. Ours: the 44 frames (`LEDGE_REGRAB`) after letting go, counted in `ledge_drop` (§4.7.6).
- Where the ledge drop sits in the options order. Ours: last.
- Whether a ledge climb or drop spends the stick's flick. Ours: yes.
- Whether `airtime` counts while hanging. Ours: yes, as today.
- The sword fighters' bands for the walk, dash and run speeds, the walk and run acceleration, traction, gravity, air speed, air acceleration and air friction were not read. Ours (`walk_speed`, `walk_accel_*`, `dash_speed`, `run_speed`, `run_accel_*`, `traction`, `gravity`, `air_speed`, `air_accel_*`, `air_friction`, all P) are today's values or the cast medians.
- A run's minimum time before a run turnaround. Ultimate has a run timer here (07 N2, LIKELY); its length, and how it gates the skid's turnaround, were not found. Wave 1 lets a run turn at once.
- The sword fighters' ledge-jump rise. Ours: 38.165 u. The ledge grab box's height (`GRAB_TOP`, `GRAB_BOTTOM`, 16 to 48 px above the feet): our pick between Mario's 7.5 to 21 u and Marth's 8 to 24 u.
- No aerial for 2 frames after a ledge jump (`cliff_jump_disable_attack_frame`). Not modelled: LEDGE_JUMP allows nothing for its 14 frames, as today.
- The walk cycles' switch points, 1/3 and 3/4 of walk speed (view only, §8.6).

**Match (§5, §8):**
- Which speed the top line compares (see Hits).
- The respawn invincibility's rounding: the SP verification wiki's two pages differ by 1 frame on every other wait. Ours: 120 until 120 frames after the platform's arrival, 60 at 239 and 240 (§4.7.9).
- No leaving during the 60-frame descent: the first chance is frame 120 after the KO.
- Whether Ultimate's jump off the respawn platform spends the midair jump. Ours: no, the owner's pick (§1.3).
- The fight stops on the frame of the last KO (the time to "GAME!" was not found).
- Screen shake: Ultimate's 50 and 70 read as frames of hitstun (125 and 175 KB). The sizes and lengths are ours: 2 px for 6 frames, 5 px for 12, a KO 6 px for 18. The 160 KB flash is drawn as 2 white frames.
- The HUD cuts the % to one decimal (Ultimate's rounding not checked).

### 3.4 How today's constants become tunable, then Ultimate's

Two steps, in this order. Run the suite after each.

**Step 1: the swap. It changes nothing.**

1. `core/tuning.gd` is a new class, `Tuning`. It has one typed `int` variable per key. Each default is written as a literal number.
2. In `core/fighter.gd`, every **use** of a constant that is in the table changes from `WALK_SPEED` to `_t.walk_speed`. `_t` is the fighter's `Tuning`.
3. The **constants stay declared** in `fighter.gd`. The tests and the view read `Fighter.WALK_SPEED`, `Fighter.JUMPSQUAT_FRAMES`, `Fighter.LANDING_FRAMES`, `Fighter.BUFFER`, `Fighter.AIR_JUMPS`, `Fighter.FAST_FALL` and more. They mean "the default".
4. `Sim.new(players, seed, lives)` with no tuning makes `Tuning.new()`: the defaults in code. It never reads the file. So the 34 old core tests run on the defaults, whatever the owner has put in `tuning.json`.
5. The game (the view) loads `content/tuning.json` and passes it in.
6. The blast zones stay in `Stage`. `Sim.apply_tuning()` copies the four `blast_*` values into the stage (× 256). The Sim calls it once when it is made; the panel calls it after a change.
7. Two tests lock this (§10): every tunable default equals its `Fighter` constant, each of the four `Stage.new().blast_*` equals `Tuning.new().blast_*` × 256 (the stage keeps sub-pixels, the keys are px), and every `default` in `tuning.json` equals `Tuning.new()`.

In step 1, `Tuning` has every key of §3.3, all 94, and `KEYS` lists them. The 21 keys that replace a `Fighter` constant hold that constant's value today. Every other key holds its §3.3 default: the four blast lines equal today's `Stage` values, and the rest have no constant yet (the hit, shield, dodge, lying and input keys, read by `Combat` and the new states, and the 18 movement keys of step 2.1, which nothing reads until step 2). `WALK_ACCEL` and `FLICK` are not keys (§3.3 has `walk_accel_base`, `walk_accel_add` and the stick table of §2.3 instead), so they stay plain constants until step 2 removes them. The 34 old core tests pass unedited after step 1. Step 2 adds the 18 movement constants and gives the swapped constants their §3.3 values (step 2.1).

**Step 2: Ultimate's movement, ledges and respawn (§4.7).** This step changes built behaviour on purpose (§1.3). It does three things, then the suite is green again.

1. **Constants** in `fighter.gd`:
   - New values: `SHORT_HOP` 928, `FULL_HOP_BOOST` 2479, `FULL_HOP_RISE` 897, `AIR_JUMP` 1325, `FALL_MAX` 846, `FAST_FALL` 1354, `RESPAWN_WAIT` 120, `RESPAWN_MAX` 360. Since the owner's "less floaty" (§1.3): 977, 2479, 944, 1395, 900 and 1440, with `GRAVITY` 52 and `LEDGE_JUMP_RISE` 1484.
   - Removed: `WALK_ACCEL`, `FULL_TILT`, `PUSH`. (`HARD` and `FLICK` go with the stick table of §2.3.)
   - New, one per movement key of §3.3 that has no constant yet (18), named as the key in capitals, holding the table's default:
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
| `test_full_hop_is_about_two_body_heights` | `assert_between(arc.x, 74, 78, …)` → `69, 72`; `assert_between(arc.y, 54, 59, …)` → `52, 57` | The full hop rises 33.66 u (70 px) in 53 frames. Since the owner's "less floaty" (§1.3): 33.64 u in 51 frames, the window `50, 55` |
| `test_short_hop_when_jump_is_let_go_during_jumpsquat` | `assert_between(arc.x, 35, 38, …)` → `33, 35` | It rises 16.25 u (8702 sub-px: 33 px, as the test cuts it). Its 39 frames still fit 38 to 43. Since the owner's "less floaty" (§1.3): 16.23 u in 37 frames, the window `36, 41` |
| `test_the_shortest_boost_keeps_the_full_hop` (new) | `content/tuning.json`'s lowest `boost_frames` is 1; with it, Jump held 80 frames against 2 | The full hop rises more than 6/5 of the short hop (the full audit's MOVE-4) |
| `test_one_air_jump_as_high_as_a_full_hop_then_no_more` | `assert_between(…, 74, 78, "air jump rise in px")` → `69, 72` | The double jump rises 33.64 u (70 px) |
| `test_dash_dance` | After `_hold(_in(0, -127))`: `assert_eq(f.state, S.TURN_DASH, "a dash back stands still first")`, `assert_eq(f.facing, -1)`, `assert_eq(f.vx, 0)`. Then add `_hold(_in(0, -127), 2)`, `assert_eq(f.state, S.DASH)`, `assert_eq(f.vx, 0)`, `_hold(_in(0, -127))`, `assert_lt(f.vx, 0)` | A dash back stands still 3 frames (§4.7.3). The first half, a forward dash moving by frame 4, still passes |
| `test_run_turn_skids_then_runs_the_other_way` | `assert_eq(f.facing, 1, "still facing forward while skidding")` → `assert_eq(f.facing, -1, "the facing turns on the first frame")` | Ultimate turns at once (§4.7.4). The rest passes: RUN again after 10 frames |
| `test_walk_speed_follows_the_stick` | `Fighter.WALK_SPEED * 45 / Fighter.FULL_TILT` → `Fighter.WALK_SPEED * 45 / 127` | Full walk speed only at 127 (218 here). The slow push to 127 still ends in WALK at `WALK_SPEED` |
| `test_jump_pressed_just_before_landing_comes_out_after_landing_lag` | Both `Fighter.LANDING_FRAMES` → `Fighter.HEAVY_LANDING_FRAMES` | Its 80 px fall ends 16 frames at top speed, so the landing is heavy (§4.7.7) |
| `test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit` | The body below | The ledge jump now lands on the stage (§4.7.8). So each regrab is a drop, then a double jump straight up. Measured: back on the ledge 54 frames after the drop, after the 44-frame lockout, feet 19 px below the ledge |
| `test_lives_respawn_and_out` | `assert_eq(f.invuln, Fighter.respawn_intangibility(waited))` → `assert_eq(f.invincibility, Fighter.respawn_invincibility(waited))` and `assert_eq(f.invuln, 0, "invincible, not intangible")`. `respawn_intangibility(0)` → `respawn_invincibility(Fighter.RESPAWN_WAIT)` (120, "leave at once: 2 s"). `respawn_intangibility(Fighter.RESPAWN_MAX)` → `respawn_invincibility(Fighter.RESPAWN_MAX)` (60, "stay the full 4 s: 1 s") | §4.7.9. Its waits still fit: it pushes the stick at about `state_frame` 160 |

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
- After each step, every swapped `Fighter` constant appears in `core/fighter.gd` only on its own `const` line (and `AIR_JUMPS` once more, in `var jumps_left := AIR_JUMPS`). That is 21 constants after step 1, and 39 after step 2 (other sections may add constants of their own). Search for each name as a whole word to prove it: `AIR_JUMP` is not `AIR_JUMPS`, `BUFFER` is not `BUFFER_EMPTY`, `LEDGE_WAIT` is not `LEDGE_WAITS`. A use left behind is a number the panel cannot move.
- The static functions (`ledge_intangibility`, `respawn_invincibility`, `ledge_wait`, `getup_decay`) use only constants that are not tunable. They stay static.
- `state_frame >= LANDING_FRAMES` becomes `state_frame >= land_lag`. Every landing sets `land_lag` (§4.3, §4.7.7).
- Keep each formula's order and its divisions. In step 1, `clampi(_sx, -FULL_TILT, FULL_TILT) * _t.walk_speed / FULL_TILT` stays one multiplication, then one division. §4.7 writes out step 2's formulas in the order to use.

---

## 4. The fighter state machine

### 4.1 Frame counting (read this first)

- `state_frame` is 0 on the frame a state is entered. That is the frame the view first shows it. It is "frame 1" in Ultimate's words.
- A state that lasts N frames shows `state_frame` 0 to N − 1. On the step where `state_frame` reaches N the fighter leaves **and acts on that same step**. This is how `_getup()` works today.
- In ATTACK and AIR_ATTACK, `state_frame` is the move's frame. A hitbox with `from` 14 is out when `state_frame` is 14.
- While `hitlag > 0` the fighter is frozen: `state_frame` and every timer stand still (`invuln`, `invincibility`, `ledge_cooldown`, `ledge_drop`, `airtime`, `stun`, `charge`, the shield's regrowth, dodge staling, the attacker's `rebound`, the launch's decay, the tumble's speed-up `fly_f`). Only the input, `hitlag` itself and SDI move. §4.6 says exactly what a frozen step does.
- **The `stun` counter** (HITSTUN, TUMBLE, SHIELD_STUN) does not use `state_frame`. On each step that is not frozen: if `stun == 0` the stun is over **now** and the fighter acts on this same step; otherwise `stun -= 1` and he has no control. So `stun = S` gives exactly S steps without control, and the fighter acts on the step after them. This is the timing table of §5. A step on which the counter ran (it was above 0) is a **hitstun step**. DIZZY counts its `stun` in tenths of a frame, and KNOCKDOWN and DOWN_DAMAGE use `stun` as the down timer (§6.6).
- **A launch counts real frames.** The tumble speed-up (§6.5) makes the first frames of a launch cover more ground, but `state_frame`, `stun` and every other count still move by 1 per step. The first step a hit fighter moves is `state_frame` 1, because his frozen steps do not count. The hitstun cancel (§4.2, TUMBLE) and the bounce checks (§4.3) read `state_frame`.

### 4.2 New states

Add to the end of `Fighter.State`, in this order, after `OUT`: `ATTACK, AIR_ATTACK, SHIELD, SHIELD_STUN, SHIELD_DROP, SHIELD_BREAK, BREAK_DOWN, DIZZY, DIZZY_END, ROLL_F, ROLL_B, SPOT_DODGE, AIR_DODGE, HITSTUN, TUMBLE, KNOCKDOWN, DOWN_DAMAGE, GETUP, TURN, TURN_DASH, SKID, TEETER, GETUP_ROLL_F, GETUP_ROLL_B`. That is 24 new states. Do not reorder the old ones.

"Free ground states" below = IDLE, WALK, CROUCH, TURN, TEETER and RUN, and DASH, TURN_DASH, SKID and RUN_TURN as §4.4 says. Safe = intangible (cannot be hit). Frames are `state_frame` values; Ultimate's count is one higher.

| State | Entered | Lasts | Leaves to | Safe frames |
|---|---|---|---|---|
| ATTACK | An Attack or Smash press in a free ground state (§2.3, §4.4), from SHIELD, SHIELD_DROP or SPOT_DODGE (§2.4), or `usmash` from JUMPSQUAT (§2.3), or `getup_attack` while lying (§6.6) | The move's `len` | IDLE at `len`. From `iasa`: any action. From `next_from` (`next_from_whiff` while the jab has hit nothing): the next jab. It stops at an edge and plays on (§4.7.5) | none; `getup_attack` 0 to 24 |
| AIR_ATTACK | The press in AIR, in TUMBLE once hitstun is over or by the hitstun cancel, or waiting at take-off | The move's `len` | AIR at `len`. From `iasa`: any air action. LANDING on landing | none |
| LANDING (exists) | Any landing | `land_lag` frames (new field, §7) | IDLE | none |
| SHIELD | Shield held where §2.4 and §4.4 allow it; after SHIELD_STUN | While held, at least 3 frames | SHIELD_DROP on release. JUMPSQUAT, ROLL_F, ROLL_B, SPOT_DODGE or `usmash` (§2.4). SHIELD_BREAK at 0 HP. SHIELD_STUN when a hit lands on the bubble | none: the bubble blocks, but a hit that misses it can still hit the body |
| SHIELD_STUN | A hit on the bubble | `stun` frames (§6.6) | SHIELD with `state_frame` set to 3, acting on that same step (§2.4). A roll or spot dodge at once when `guard_hits` is 10 | as SHIELD |
| SHIELD_DROP | Shield let go in SHIELD | 11 | IDLE. JUMPSQUAT or `usmash` at any frame (§2.4) | none |
| SHIELD_BREAK | Shield HP reaches 0 | Until landing | BREAK_DOWN. No control, no ledge grab | 0 to 299 (the whole flight) |
| BREAK_DOWN | Landing in SHIELD_BREAK | 25 + `break_stand_frames` | DIZZY (DIZZY_END at 400 % or more). AIR if it slides off an edge | 25 to its end |
| DIZZY | After BREAK_DOWN | 400 − % frames, less when mashing (§6.6) | DIZZY_END. A real hit ends it. AIR if it slides off an edge | none |
| DIZZY_END | After DIZZY | 33 | IDLE. AIR if it slides off an edge | none |
| ROLL_F | §2.4 | 29 (up to 38 when stale, §6.6) | IDLE, **facing turned around** | 3 to 14 (§6.6 when stale or out of shieldstun) |
| ROLL_B | §2.4 | 34 (up to 51) | IDLE | 4 to 15 (as above) |
| SPOT_DODGE | §2.4 | 25 (up to 33) | IDLE. A ground attack from `state_frame` 20 (§6.6) | 2 to 16 (as above) |
| AIR_DODGE | Shield through the buffer in AIR, in AIR_ATTACK from `iasa`, or in TUMBLE once hitstun is over or by the hitstun cancel, if `dodged` is 0. Sets `dodged` to 1 (no direction) or 2 (with a direction) | `airdodge_frames` (1); 64 to 103 by direction (2) (§6.6) | AIR (never helpless). LANDING on landing. With a direction, a ledge grab from `state_frame` 24 | 2 to 28 (1); 2 to 20 (2); §6.6 when stale |
| HITSTUN | A hit whose hitstun is under `tumble_frames` (§6.5); every ground slide (§6.3) whatever its hitstun; a downward hit on a standing fighter that does not tumble | `stun` frames (§4.1) | IDLE on the ground or AIR in the air, on the step `stun` is 0. LANDING if he lands with `stun` left (§4.3). A new hit | none |
| TUMBLE | A hit whose hitstun is `tumble_frames` or more, unless it is a ground slide (§6.3). Always in the air | `stun` frames with no control (after the speed-up, §6.5); then until he acts, lands or grabs a ledge | Once `stun` is 0: AIR by a jump (if one is left), AIR_ATTACK, AIR_DODGE (if `dodged` is 0), LEDGE_HANG. **Hitstun cancel** while `stun > 0` ([02] SURE): AIR_DODGE from `state_frame` 39 if `kb_speed < 1339` (2.5 u), AIR_ATTACK from `state_frame` 44 if `kb_speed < 1071` (2.0 u); either sets `stun = 0`. The step it cancels into an aerial also drifts (AIR_ATTACK has normal drift). Landing: a floor bounce keeps TUMBLE, anything else is KNOCKDOWN (§4.3). No sideways flick out of TUMBLE: Ultimate lists none ([02] row 20) | none |
| KNOCKDOWN | Landing in TUMBLE with no floor bounce | The bound (25), then `down_frames` (220), counted in `stun` from `state_frame` 26 | From `state_frame` 25, a getup option (§6.6): ATTACK (`getup_attack`), GETUP_ROLL_F, GETUP_ROLL_B or GETUP. GETUP by itself when the down timer runs out. DOWN_DAMAGE on a locking hit; HITSTUN or TUMBLE on any other hit (§6.6). AIR if it slides off an edge | none |
| DOWN_DAMAGE | A locking hit in KNOCKDOWN or DOWN_DAMAGE (§6.6) | `lock_frames` | KNOCKDOWN at `state_frame` 25, or GETUP if the down timer is out. TUMBLE (`stun` 0) if it slides off an edge | none |
| GETUP | From KNOCKDOWN (by itself, or the stick up, §6.6) or DOWN_DAMAGE | `getup_frames` (29) | IDLE. AIR if it slides off an edge | 0 to `getup_invuln` − 1 (0 to 21) |
| GETUP_ROLL_F, GETUP_ROLL_B | A sideways push past 25 in KNOCKDOWN from `state_frame` 25: forward if it points the way he faces (§6.6) | 35 (`GETUP_ROLL_FRAMES`) | IDLE, facing kept. It stops at an edge | 0 to 20 forward, 0 to 21 back |
| TURN | Back ≥ 25 in IDLE, WALK or TEETER (§4.7.2) | `turn_frames` | IDLE, acting that step. DASH on a dash flick toward the new facing. Anything §4.4 allows | none |
| TURN_DASH | A back dash flick in IDLE, WALK or TEETER, or in DASH's windows (§4.7.3) | 2 | DASH at `state_frame` 0 | none |
| SKID | RUN with forward under 95 (§4.7.4) | Until `vx` is 0 | IDLE, or TEETER at a facing edge. RUN_TURN on back ≥ 76. DASH from `skid_dash_frame`. Anything §4.4 allows | none |
| SPECIAL | A Special press by the stick (§3.1 `specials`): side past 76, up or down past 64, else neutral. From every standing state, the run, the skid and the air; only up and side in the first 12 frames of a dash; only up out of a shield, a shield drop or a jumpsquat (in the shield within 3 frames of the press, or it is the shield lock). A back stick on the press, or up to frame 4, turns him, then with his speed; the same for what one of the four is in the air (`air`), not for the moves they go on to | the move's `len` | IDLE from `iasa`; in the air AIR, or HELPLESS if the move says so. The next special on a second press | the move's `safe` |
| HELPLESS | A `helpless` special ended in the air | Until landing | LANDING with the special's `landing_lag`; a ledge; a hit | none |
| TAUNT | The Taunt button, standing free, if his file has a `taunt` | `taunt` | IDLE | none |
| STUCK | A hitbox with `sticks` hits one standing on the main floor whose `stuck_wait` is 0 | 45 + half his % before the blow, 120 at most; each press takes 3. It runs on in every freeze | AIR with a hop, 8 safe frames, `stuck_wait` 90. A blow that would launch him flings him out; a weaker one only hurts | none |
| TEETER | WALK under `teeter_stick`, or a SKID, stopped at an edge it faces (§4.7.5) | Until the fighter acts | As IDLE. WALK (walks off) at forward ≥ `teeter_stick` | none |

Roll, spot dodge, air dodge, shield, shield-break and lying frames are Ultimate's (research 03 and 05). The safe frames above are for a fresh dodge; §6.6 gives them for stale ones. Name the new roll constants `DODGE_ROLL_F_FRAMES` and so on: `ROLL_FRAMES` already means the ledge roll. The hitstun cancel frames are Ultimate's frames 40 and 45 in this doc's count; whether Ultimate counts them from the hit frame is unverified.

### 4.3 What each state does each frame

| State | Movement |
|---|---|
| ATTACK | `vx` slows by traction, except on a `movement` frame, where `vx = facing × that vx`. Then ground physics. `facing` does not change |
| AIR_ATTACK | Normal air drift and fast fall. No air jump before `iasa`. No ledge grab. Normal air physics. Starting it ends a fast fall: `fast_fall = 0`, `vy = mini(vy, fall_max)`. A new fast fall can follow. It does not fall through thin platforms |
| SHIELD | `vx` slows by traction. Shield HP drops by `shield_drain`. The bubble follows the stick (§6.6). Stops at an edge |
| SHIELD_STUN | `vx` starts at the pushback (§6.6) and slows by traction. The bubble stays where it was. Stops at an edge: in Ultimate the pushback never pushes a shield off |
| SHIELD_DROP, SPOT_DODGE | `vx` slows by traction. Stops at an edge |
| BREAK_DOWN, DIZZY, DIZZY_END, KNOCKDOWN, GETUP | `vx` slows by traction. Sliding off an edge = AIR (the state ends) |
| DOWN_DAMAGE | `vx` slows by traction; the lock's sideways launch (§6.6) moves him on top. Sliding off an edge = TUMBLE with `stun` 0 |
| SHIELD_BREAK | At the break: `vx = 0`, `vy = −shield_break_pop`, off the ground. Then gravity only, with the fall speed capped as usual: no drift, no fast fall |
| ROLL_F, ROLL_B, GETUP_ROLL_F, GETUP_ROLL_B | `vx` covers `roll_distance`: a forward roll fastest at once and slowing to its end, a back roll steady and then slowing to a stop at three quarters, a getup roll evenly in its first two thirds, then 0 (§6.6; a getup roll's frames are `GETUP_ROLL_FRAMES`, and it uses up a Smash press new on its `state_frame` 0 to 2, `GETUP_ROLL_SMASH_FRAMES`). Stops at an edge |
| AIR_DODGE, no direction | Keeps its speed. Normal gravity. Drift and air friction from `state_frame` 19 (§6.6). No fast fall |
| AIR_DODGE, with a direction (`dodged` 2) | The pull, then the slide along `kb_angle`, which hands its end speed on to `vx` and `vy` (§6.6). `kb_angle` is the stick's angle in hundredths of a degree (`Fixed.iatan2`). No gravity while `state_frame < 4` or `kb_speed > 0`. Then air friction alone to `state_frame` 23, drift from 24. No fast fall |
| HITSTUN, TUMBLE while `stun > 0` | No control, no fast fall. The hit set `vx = 0` and `vy = 0` (§5). In the air: gravity as normal, except a TUMBLE's vertical-launch values (§6.3); air friction slows `vx` only while `kb_speed` is 0. On the ground: `vx` slows by traction. The launch (§6.3) moves him on top, faster in a TUMBLE's first frames (the speed-up, §4.6 C5) |
| TUMBLE with `stun` 0 | Normal air drift. Can grab a ledge once `ledge_cooldown` is 0. The launch keeps moving him until it has decayed. No fast fall, and no falling through thin platforms (§4.7.6) |
| TURN, TURN_DASH, SKID, TEETER | §4.7.2 to §4.7.5. Ground physics, then the edge rule of §4.7.5 |

The launch (`kb_speed`) is added in **every** state while it is above 0, and slows every frame (§6.3). So is an attacker's shield `rebound` (§6.6). Both are 0 in normal play, so movement does not change.

**Landing:**

| Landing in | Result |
|---|---|
| AIR, TRUMPED, LEDGE_JUMP | LANDING. `land_lag = heavy_landing_frames` if `top_fall >= heavy_landing_after`, else `landing_frames` (§4.7.7) |
| AIR_ATTACK | LANDING, `land_lag` = the move's `landing_lag`, or `heavy_landing_frames` inside an auto-cancel window |
| AIR_DODGE | LANDING. `land_lag` = `airdodge_land_lag` (`dodged` 1) or the blend of §6.6 (`dodged` 2). With a direction, the waveland sets `vx` first (§6.6) |
| TUMBLE | A floor bounce if `state_frame >= 3`, this was a hitstun step and `kb_speed >= 428` (§6.3): he stays in the air, in TUMBLE. Otherwise KNOCKDOWN: `vx = 0`, `stun = down_frames`, `locks = 0` (§6.6) |
| HITSTUN | LANDING, `land_lag = stun + 1`: the hitstun left plus 1 frame ([05] SURE). He acts on the same step he would have in HITSTUN. The launch keeps only its sideways part, as a slide (§6.3) |
| SHIELD_BREAK | BREAK_DOWN, `vx = 0` |

Every landing also does what a landing does today (jumps back, `ledge_grabs = 0`, `airtime = 0`), sets `top_fall = 0` and `short_hop = 0`, sets `dodged = 0` (read it for the landing lag first), and sets `kb_speed = 0` except the HITSTUN case. A floor bounce is not a landing. Landing is tested with the frame's **total** movement (own speed plus launch): the test runs when `y - py >= 0`, where `py` is `y` before this step's move. Today's code tests `vy >= 0`. The two are the same whenever `kb_speed` is 0, so plain movement does not change.

**Other rules:**
- Being pushed out of the main platform's side or underside sets `kb_speed = 0`, except a TUMBLE fighter's wall or ceiling bounce (§6.3). **A side is a wall only to a launch that points into it** (the full audit's FUZZ-1 and BOT-3): if `icos(kb_angle)` points away from the side he is pushed out of, or along it (0), the push only moves him: no stop and no bounce. The 14 px body of a fighter who slid off the top in HITSTUN still overlaps the corner he left, and before this his launch died there and he dropped straight down the wall. A fighter who was already inside it before the move (`px` and `py` inside: only a ledge getup's feet get there, §4.7.8) is put on its top instead, and his launch goes on: a hit on a getup's open frames launches him from the stage, never out through its side (our pick: how Ultimate's getups collide is not in the research).
- While `kb_speed > 0`, air friction does not slow `vx` ([02] LIKELY).
- Edges: one table for every state, the classes of §4.7.5. A state that **stops at an edge** has `x` set to the end of its surface and `vx = 0`, and stays on the ground. Sliding off in HITSTUN keeps HITSTUN, now in the air. DOWN_DAMAGE gives TUMBLE with `stun` 0.
- The ledge grab test is §4.7.8: AIR, or TUMBLE with `stun == 0`, moving down (`y - py > 0`); or a directional AIR_DODGE from `state_frame` 24, moving any way. Down under 84. The launch not carrying him upward (`ldy <= 0`) except in that air dodge. Never while `ledge_cooldown > 0`.
- **A ledge grab sets `kb_speed = 0`, `dodged = 0`, `rebound = 0`, `top_fall = 0` and `short_hop = 0`.** Without this a leftover launch would drag a hanging fighter off the ledge.
- A shield break sets `kb_speed = 0` and `rebound = 0`.
- `ledge_intangibility()` now gets the real %, in the sim's unit, with one division (§4.7.8).
- `intangible()` also returns true for the safe frames of §4.2 and §6.6 (stale dodges, the shield-break flight, BREAK_DOWN's stand-up), and while `invuln > 0`, as today.

### 4.4 Who can do what

| State | Attack (Attack or Smash) | Shield | Dodge | Jump |
|---|---|---|---|---|
| IDLE, WALK, CROUCH, TEETER | yes (§2.3, ground table) | yes | roll, spot dodge (§2.4) | yes |
| TURN | yes (ground table) | yes | spot dodge only: rolls are locked in TURN | yes |
| RUN | §2.3, RUN table | yes | from the shield | yes |
| DASH, TURN_DASH | §2.3, DASH table | no | forward roll: Shield in `state_frame` 0 to `dash_roll_frames` − 1; back roll (Shield with a back dodge flick) while a dash back is allowed (§4.7.3) | yes |
| SKID | §2.3, SKID table: `usmash` and `dash_attack` at once, the ground table from `skid_act_frame` | from `skid_act_frame` | from `skid_act_frame` | yes |
| RUN_TURN | `usmash` only. The other ground attacks are off (07 N4: off at its start, LIKELY; that they stay off to its end is unverified) | no: Shield alone is ignored (Ultimate) | back roll: Shield with a back dodge flick (§2.4). The run turnaround has already turned him, so "back" is against the new facing: a flick the way he was running | yes |
| JUMPSQUAT | an Attack press made during it with the stick up past 91: `usmash` at once; any other press waits and becomes a short-hop aerial at take-off (§2.3) | no | no | |
| AIR, TUMBLE after hitstun | aerials (§2.3, air table) | | air dodge, once | if a jump is left (the stick jump too) |
| TUMBLE while `stun > 0` | an aerial, from `state_frame` 44 if `kb_speed < 1071` | | an air dodge, from `state_frame` 39 if `kb_speed < 1339` and `dodged` is 0 | no |
| ATTACK, AIR_ATTACK | the next jab (§2.3); anything from `iasa` | from `iasa` | from `iasa` | from `iasa` |
| SHIELD | `usmash` only; other presses are used up (§2.4). The shield grab is wave 2 | | roll, spot dodge | yes |
| SHIELD_STUN | waits | | waits; at once after 10 blocked hits | waits |
| SHIELD_DROP | `usmash` only | no | no | yes |
| SPOT_DODGE | a ground attack from `state_frame` 20, not `dash_attack` | no | no | no |
| DIZZY, STUCK | no; presses and stick pushes shorten it | no | no | no |
| LEDGE_HANG | no (ledge attack: wave 2) | roll (exists) | | a Jump press, or a tap up (§4.7.8) |
| KNOCKDOWN from `state_frame` 25 | the getup attack: Attack, Special or a Smash press (§6.6) | no (the stick up is the getup) | the getup rolls: a sideways push past 25 | no |
| Everything else | no | no | no | no |

Order when several inputs are ready on the same frame. First that fits wins:
- **Standing** (IDLE, WALK, CROUCH, TEETER, TURN, the step a landing ends, ATTACK from `iasa`): 1. A Jump press and an Attack press (or a usable Smash press) both waiting: short-hop aerial (§2.3). 2. Dodge: Shield with a waiting dodge flick (§2.4). 3. Attack: a usable Smash press, then an Attack press. 4. Jump: a Jump press, then the stick jump. 5. Shield. 6. Platform drop, then movement (§4.7). This is Ultimate's standing check with its item, grab and special slots left out until wave 2 (01 §1.8, LIKELY). TURN locks walk, dash, turn and rolls until the step it ends on (`state_frame` ≥ `turn_frames`, §4.7.2), except the dash flick toward the new facing.
- **DASH and TURN_DASH** (07 N1, LIKELY): jump and attack together; the forward roll and the back roll; the DASH table; dash back and a new dash (movement); jump; run.
- **RUN** (07 N2, LIKELY): jump and attack together; shield; the RUN table; jump; the run turnaround; under 95, SKID.
- **SKID** (07 N3, LIKELY): 1. Jump and attack together. 2. Shield and dodges (from `skid_act_frame`). 3. The SKID table of §2.3 (`usmash` and `dash_attack` at once, the ground table from `skid_act_frame`). 4. Jump. 5. Run turnaround. 6. A new dash (from `skid_dash_frame`). 7. At `vx == 0`: TEETER or IDLE.
- **RUN_TURN** (07 N4, LIKELY): jump and attack together; the back roll; `usmash`; jump; then the turnaround's own movement (§4.7.4).
- **In the air** (AIR, AIR_ATTACK from `iasa`, TUMBLE after hitstun or by its cancel): 1. Air dodge. 2. Aerial: a usable Smash press, then an Attack press. 3. Jump: a Jump press, then the stick jump. 4. Fast fall and drift. This is Smash 4's buffer order (special, shield, attack, jump, stick), which Ultimate largely keeps (01 §1.4, LIKELY). Ultimate's own air order is unverified.

Jump is no longer first. Both of Ultimate's orders put an attack ahead of a lone jump.

"Any action" at `iasa` means: a waiting Jump, Attack or Smash press (a held one counts, §4.5), a dash flick waiting in the dash buffer (§4.5), the stick jump, Shield held, or the stick out of its dead zone. With none of those the move plays to `len`.

### 4.5 The buffer

- A **press** waits `buffer` frames (9: Ultimate's `precede` 7 + `precede_extension` 2, SURE). Each button keeps its age in 4 bits of `buffer`, as today: 0 on the frame of the press, one more each frame after, `NO_PRESS` (15) = nothing waiting. A press counts while its age is below `buffer`.
- **Hold buffer** (Ultimate, SURE; PLAN §3 asks for it). A press waits as long as its button stays held. Each step, after the ages grow: for each button that is held and whose press still counts (age below `buffer`), `age = mini(age, maxi(buffer - HOLD_LIFE, 0))`, with `HOLD_LIFE := 2`. So a held press never runs out, and once the button is let go it lasts about one frame more (vanilla keeps a held command's lifetime at 2, LIKELY; what happens after the release is unverified). No cap: the 24-frame cap of one mod is not vanilla.
- **A used press is never pressed again by holding.** `_use()` sets the age to `NO_PRESS`, and the hold rule leaves it there. So holding Jump through a full hop gives no double jump, as today, and holding Attack after `jab2` starts nothing (`jab3` takes a fresh press, decision 77).
- **Every action started by a button uses up that button's waiting press**, also when the action itself reads the held button: the ground shield (§2.4) and `jab2` started by holding Attack. Otherwise a shield held on the ground would air-dodge the moment you jump out of it. The same for a Shield press made while the shield is already up (let go and pressed again inside its 3-frame minimum, or in shieldstun): held, the shield uses it up on its next own step (the full audit's DEFENCE-1). (In Ultimate a status that starts from a command uses that command, LIKELY.)
- 7 buttons are buffered: the 6 of today and `SMASH` (bits 0 to 6). `JUMP_BOTH` and `TAP_JUMP` are not. `BUFFER_EMPTY` becomes `0xFFFFFFF` and the loop runs 7 times. Bit 28 (`HOP_BOTH`) is no age: set while both jump buttons are held in a jumpsquat, cleared as the next one starts (§2.3).
- **Dodge flicks wait too** (§2.4). The saved field `flicks` (§7) holds six 4-bit ages: the dodge flicks left (bits 0 to 3), right (4 to 7) and down (8 to 11), the two dash flicks of the next item, and the stick jump (20 to 23: set to 0 when `TAP_JUMP` is set, the stick is up past 89 and `y_age` is 1 to 3; it counts below `buffer` and the hold rule does not apply, §2.3); `FLICKS_EMPTY := 0xFFFFFF`. Each step, after the stick ages: a slot is set to 0 when the stick is past 89 that way and that axis's age (`x_age` or `y_age`) is 1 to 4; otherwise it grows by 1, up to `NO_PRESS`. A slot counts like a press (age below `buffer`), and the hold rule applies to it, "held" meaning the stick is still past 89 that way. `_use_flick(slot)` makes the `_use()` test and spends that axis. Spending an axis, here or by any rule with a window (§2.3), sets its age to `AGE_CAP` and its slots to `NO_PRESS` (sideways: the dodge and dash slots left and right; up and down: down), so one flick gives one action (up and down: down and the stick jump). The slots stand still in his hitlag like the button ages. The bookkeeping is ours: how Ultimate buffers stick commands was not decoded (§3.3, "Still unverified").
- **Dash flicks wait too, but holding keeps them no longer** (Ultimate: a dash buffers for 6 frames, 7 if the stick is held 2 frames or more, and dashes cannot be hold-buffered; LIKELY, player guides, §3.3). The owner chose this for the Fable audit's M2 (2026-12-08, "Ultimate's buffer"), and made it 3 frames longer on 2027-01-01: 9 frames, 10 when held. Two more slots of `flicks`: dash left (bits 12 to 15) and dash right (16 to 19). Each step, after the stick ages: a dash slot is set to 0 when the stick is past 108 that way and `x_age` is 1 or 2 (the dash flick of §2.3), and to `NO_PRESS` on a dash flick the other way, or when a push the other way reaches its second frame (`x_age` 2 or more) (ours: the newest flick wins, a waiting dash never goes against a held stick, and a pad's one-frame snap-back past the centre keeps it); otherwise it grows by 1, up to `NO_PRESS`. The hold rule does not apply. A dash slot counts while its age is below `DASH_BUFFER` (9). A stick still past 108 on the flick's second frame sets the slot to 0 again, which gives the 10. `_dash_flick(dir)` is the test of every dash rule (§4.7.2 to §4.7.4): true, and the sideways axis spent, if the slot that way counts. So a dash flick tapped up to 8 frames before a dash is allowed, or pushed up to 9 frames before and held, dashes on the first frame a dash is allowed, even if the stick has been let go: out of a landing, an attack (at `iasa` a waiting dash flick is an action, §4.4), a skid's lockout (§4.7.4) or a dash's end (§4.7.3; a forward flick still held there runs instead). A run turnaround spends the flick that started it. A stick held from earlier never dashes: it walks or turns. A waiting dash comes before a crouch: down held as a lag ends still dashes, since the dash is IDLE's first rule (ours). The slots stand still in his hitlag like the button ages.
- **A Smash press cannot be used on its own frame:** `_use(SMASH)` fails while `InputFrame.pressed(input, prev_input, SMASH)` is true. So it counts from 1 to `buffer` − 1 frames after the press (the right stick is 1 frame slower, §2.3).
- `_waiting(button)` makes the same test as `_use()` without using the press. The short-hop rules use it.
- Presses made in any state wait. A tapped press in the last 9 frames of an attack, a landing, hitstun, a roll, a getup or the knockdown's bound comes out on the first free frame. A held one comes out however early it was pressed: a smash held through a fall starts charging on landing (Ultimate's own example).
- **In his own hitlag the ages stand still** (decision 76; ours: Ultimate's rule was not found, nuance 19). A press made on a frozen step is age 0 and stays 0 until the freeze ends, as do the waiting flicks, so it comes out on the first free frame. A held button keeps its press, as always. The stick ages `x_age` and `y_age` run as normal in a freeze. A pummel's freeze still drops the next pummel's press (§2.4a).
- Call `_use()` only at the point where the action is then certain to happen. `_use()` eats the press even if the code afterwards decides not to act.
- Used through the buffer: Jump, Attack, Smash, Special (the getup attack, §6.6), and Shield (the air dodge, the ledge roll, and the ground shield, which uses the press as it comes up). The stick jump waits in `flicks` (§2.3). The smash charge and the jab continued by holding read held buttons.

### 4.6 One fighter's step, in order

`Fighter.step(input, stage)` does exactly this. The order matters: two developers who order it differently build two different games.

**0. Every step, first** (before A, B and C): `_x0 = x`, `_y0 = y`, `_f0 = state_frame`, `_move0 = move`, `_facing0 = facing` (the sweep of §5 reads them later in the same `Sim.step()`), and `_stunned = false`, `_landed_now = false`, `_bounce = -1`.

**A. OUT:** `prev_input = input`. Nothing else.

**B. Frozen** (`hitlag > 0` when the step starts):
1. Read the input exactly as on any other step (§4.5): the stick, the stick ages, the button ages and the dodge and dash flicks (they grow), the hold rule, `smash_dir`.
2. `hitlag -= 1`.
3. SDI, if `sdi_wait >= 0` (§6.7). It may move the fighter a little. On the ground its edge classes may change his state at once (§6.7, §4.7.5).
4. If `hitlag` is now 0, `state_frame == 0`, the state is TUMBLE, `stun > 0` and `launched == 0`: **the launch starts** (§6.3), with DI and LSI from this step's stick. (`launched == 0` leaves out a freeze that another player's stacked hit gave him on this very step, after his launch had started: it does not start again when that freeze ends. The full audit's COMBAT-1.) (`stun > 0` leaves out a TUMBLE entered with `stun` 0 by sliding off an edge in DOWN_DAMAGE during the freeze: a lock's slide takes no DI.)
5. `prev_input = input`. Nothing else changes: no timer (`invincibility` and dodge staling stand still too), no movement, no shield regrowth, no launch decay, no rebound, no speed-up.

**C. Otherwise:**
1. `state_frame += 1`; `invuln`, `invincibility`, `ledge_cooldown` and `ledge_drop` count down; `airtime` counts up only while `ground == -1` (today it also counts on the ground). Dodge staling recovers (§6.6).
2. Shield regrowth, its wait and `guard_hits` (§6.6, the block under "Holding and regrowth").
3. Read the input (§4.5: 7 buttons, the hold rule, the dodge and dash flicks, `smash_dir`).
4. The state's own logic: the `stun` counter (it sets `_stunned` when it runs), the hitstun cancel, the charge, the exits, and the control of `vx` and `vy` (§4.4, §4.7). It may change the state. When LANDING ends here (`state_frame` reaches `land_lag`), it first sets `_landed_now = true`, before the ground order and movement of that step run (the dash out of a landing, §4.7.3).
5. **The speed-up rate** `r`, in thousandths: if the state is TUMBLE and `fly_f > 0`: `m = Combat.balloon_rate(fly_f0, fly_f)`, `r = maxi(m, 1000)`, `fly_f -= r`, and `fly_f = 0` if `m <= 1000`. Otherwise `r = 1000`.
6. The launch for this step, from the values as they are now: `ldx = kb_speed * icos(kb_angle) / 10000`, `ldy = kb_speed * isin(kb_angle) / 10000`. Both are 0 when `kb_speed` is 0.
7. Physics, by the state the fighter is in **after** step 4:
   - **Air physics** for AIR, TRUMPED, LEDGE_JUMP (as today) and for AIR_ATTACK, AIR_DODGE, SHIELD_BREAK, TUMBLE, and HITSTUN with `ground == -1`. In this order:
     1. `vy`: the boost, the fast fall or gravity, as today, except: gravity is `g * r / 1000`; on a hitstun step of a TUMBLE whose `kb_angle` is 7000 to 11000, `g` and the fall cap are the vertical-launch values of §6.3 (40 and 964 at weight 100); and a fall faster than its cap slows down to it instead of being cut to it. Exactly, with `gs = g * r / 1000` (`g` the vertical-launch 40 where that applies) and `cap` this step's fall cap: `vy = maxi(vy - gs, cap)` if `vy > cap`, else `vy = mini(vy + gs, cap)`. No gravity at all in AIR_DODGE with `dodged == 2` while `state_frame < 4` or `kb_speed > 0`. After `vy` is set, `top_fall` per §4.7.6. The fast-fall test is §4.7.6's.
     2. `px = x`, `py = y`.
     3. `x += (vx + ldx) * r / 1000 + rebound`, `y += (vy - ldy) * r / 1000`.
     4. The boost's bookkeeping, as today.
     5. The landing test, if `y - py >= 0`. A fighter in AIR holding down ≥ `fall_through_stick` lands only on the main platform (`Stage.landing(…, thin = false)`, §4.7.6). A landing follows the table of §4.3 (a plain landing's `land_lag` is §4.7.7's) and ends the physics for this step (today's `return`). A TUMBLE fighter may bounce instead (§4.3, `_bounce = 0`): then he stays in the air and the physics go on.
     6. The push out of the main platform, as today, with `px` and `py`. A TUMBLE fighter may bounce off its side or underside (§6.3, `_bounce` = 1 or 2). A fighter who started the step inside it goes up onto its top and keeps `kb_speed` (§4.3). A push out of a side that the launch points away from or along keeps `kb_speed` too, with no bounce (§4.3). Any other push that moved the fighter sets `kb_speed = 0`.
     7. The ledge grab test of §4.7.8.
   - **Ground physics** for every other state with `ground >= 0`: `x += vx + ldx + rebound`, then the edge classes of §4.7.5. `r` is always 1000 here.
   - **No physics** for LEDGE_HANG, LEDGE_CLIMB, LEDGE_ROLL and RESPAWN. `kb_speed` and `rebound` are always 0 there. LEDGE_HANG sets `x` and `y` in its own logic on the grab step and the next (the snap, §4.7.8).
8. **Decay:** `kb_speed = maxi(kb_speed - k * r / 1000, 0)`, where `k = traction` if `ground >= 0` (a slide, [02] LIKELY) and `k = launch_decay` in the air; in AIR_DODGE with `dodged == 2`, the brake of §6.6 instead. Then `rebound` moves toward 0, never past it: by `traction * 110 / 100` when `ground >= 0`, by `shield_rebound_air_brake` when not. Once per step, after moving, also on the step of a landing.
9. `prev_input = input`.

A variable whose name starts with `_` is scratch: it is written in a step before it is read in that step. Nothing carries over from one step to the next except `FIELDS`. The scratch variables are `_input`, `_sx`, `_sy` (today), the sweep's `_x0`, `_y0`, `_f0`, `_move0`, `_facing0`, and `_stunned`, `_landed_now` and `_bounce`. After every fighter has stepped, the Sim adds a `bounce` event for each fighter whose `_bounce` is not −1 (§8.2), player 1 first.

### 4.7 Movement, ledges and respawn

These are Ultimate's rules (PLAN §3) for the states wave 1 has, with the sword-fighter numbers of §3.3. The stick thresholds and windows come from the §2.3 table: 23, 25, 76, 84, 87 within 6, 89 within 3, 95, and 108 within 2. A rule that uses a window spends the flick (§2.3). "Forward ≥ 95" means `_sx * facing >= 95`, "back ≥ 25" means `_sx * facing <= -25`, and "down ≥ 84" means `_sy >= 84`. A rule marked *unverified* uses a tunable starting value (§3.3, §4.7.11).

#### 4.7.1 Helpers and the ground order

- `_drive(t, a, b)` (new). If `t != 0` and (`vx * t <= 0` or `absi(vx) < absi(t)`): `vx = _approach(vx, t, a)`. Otherwise: `vx = _approach(vx, t, b)`. So the fighter speeds up by `a` toward a target he has not reached. He slows by `b` when the stick is at rest or he is faster than the target. This is Ultimate's control energy, on the ground and in the air (07 §1.2, N7; LIKELY).
- `walk_t = _sx * walk_speed / 127`, `walk_a = walk_accel_base + walk_accel_add * absi(_sx) / 127`.
- `run_t = facing * run_speed * maxi(_sx * facing, 0) / 127`, `run_a = run_accel_base + run_accel_add * maxi(_sx * facing, 0) / 127`.
- `Stage.surface_end(g, dir)` (new, `core/stage.gd`): the x of surface `g`'s left end (`dir` < 0) or right end (`dir` > 0), in sub-pixels.
- The ground order of §4.4 runs first, in each state's own list there (the standing states: jump, attacks, shield, dodges, then the platform drop; DASH, TURN_DASH, RUN, SKID and RUN_TURN as their §4.4 entries say). This section is its last slot, **movement**, state by state. A change "acts on that step" when the new state's movement runs in the same step (§4.1).
- `_landed_now` is a scratch flag. It is false at the start of every step, and true on the step a LANDING ends.

#### 4.7.2 Standing, walking and turning (IDLE, WALK, CROUCH, TEETER, TURN)

Movement in IDLE, WALK, CROUCH and TEETER. The first rule that fits wins:
1. A dash flick (108 within 2, now or waiting in the dash buffer of §4.5) forward: DASH (§4.7.3). A dash flick back: TURN_DASH. Neither in CROUCH while down ≥ 84.
2. Down ≥ 84: CROUCH, `vx = _approach(vx, 0, traction)`. The stick does not turn a crouching fighter (07 §1.5; the value SURE, its use LIKELY).
3. Back ≥ 25: TURN. It acts on that step.
4. Forward (any `_sx` past the dead zone, so 24 or more; Ultimate's walk starts at 23): WALK, `_drive(walk_t, walk_a, traction)`. In TEETER, forward under `teeter_stick` keeps TEETER with `vx = 0`.
5. Otherwise IDLE (TEETER stays TEETER), `vx = _approach(vx, 0, traction)`.

- **Walk** (07 §1.2; LIKELY). Full walk speed comes only at 127. At stick 64 the walk speeds up by 96 a frame, to 311. Shift (86) walks at 418. The facing never changes in WALK.
- **TURN** (07 §1.2, N5; R, LIKELY).
  - On entry `facing = -facing`. Ultimate flips the facing after the turn's first frame, and a jump before the flip still flips it, so the result is the same.
  - Each step, the entry step included: `_drive(walk_t, walk_a * 3 / 10, traction)` (`turn_speed_mul` 0.3).
  - Until `state_frame >= turn_frames` (4, the owner's pick, §1.3), walking, dashing, turning again and rolls are locked. Attacks, shield, spot dodge and jump are open (§4.4). Crouch is neither: holding down does nothing until the turn ends, then IDLE's rule 2 crouches on that step.
  - A dash flick toward the new facing during TURN, or one still waiting in the dash buffer (§4.5), gives DASH.
  - At `turn_frames`: IDLE, acting on that step. A push held through the turn walks: only a dash flick waiting in the buffer dashes (Ultimate: a held stick never dashes after a standing turn, LIKELY).
  - Example: walking right at stick 64 (`vx` 311), the player pushes to −64. TURN, facing −1, `vx` 283, 255, … 87. On the 9th step: WALK, `vx` −9.

#### 4.7.3 Dash and dash back (DASH, TURN_DASH)

- **DASH** is entered with `state_frame` 0 and `vx = 0`: a forward dash stands still for 1 frame (07 §1.3; C, W; LIKELY). Its speed by `state_frame`:
  - 0: `vx = 0`.
  - 1 to 5: `vx = facing * dash_speed`, whatever the stick (`dash_speed_keep_frame` 6; LIKELY).
  - From 6: `_drive(run_t, run_a, traction)`.
  - Always `vx = clampi(vx, -1607, 1607)` (3 u, `ground_speed_limit`; SURE).
- **Dash back** (07 §1.3, N1; the windows and their frames SURE). First that fits, before the speed (a dash flick is one made now or waiting in the dash buffer, §4.5):
  1. `state_frame` 0 to 5 (Ultimate's frames 1 to 6): a back dash flick gives TURN_DASH.
  2. `state_frame >= 12` (`retry_turn_dash_frame` 13): a back dash flick gives TURN_DASH. Back ≥ 25 gives TURN.
  3. `state_frame >= 14` (`re_dash_frame` 15): a forward dash flick starts a new DASH at `state_frame` 0.
  4. `state_frame >= dash_frames` (the dash's end, where a standing fighter's options open: 07 N1), first that fits:
     - Forward ≥ 95: RUN.
     - Otherwise IDLE.

     Each acts on that step. So a back dash flick on that step gives TURN_DASH through IDLE's rule 1 (Ultimate's pivot at the end of a dash, 07 §1.3, SURE). So does one made on `state_frame` 6 to 9, between the windows: it waits in the dash buffer, which makes the pivot a 5-frame window (`state_frame` 6 to 10). Ultimate Frame Data calls those frames a buffer window; that they give a dash back rather than a standing turn is unverified. A back push with no dash flick waiting gives TURN. There is no skid out of a dash (R; LIKELY).

  With `dash_frames` 10, rules 2 and 3 never fire. They matter only if the dash is tuned to 13 frames or more.
- **TURN_DASH.**
  - On entry `facing = -facing` and `vx = 0`.
  - `vx = 0` on each of its `TURN_DASH_FRAMES` (2) steps. On the step its `state_frame` reaches 2 it becomes DASH at `state_frame` 0, acting on that step.
  - So a dash back stands still for 3 frames in all, 2 more than a forward dash. C and W: SURE that it is longer; LIKELY that it is 3.
  - It allows what DASH allows (§4.4), by its own `state_frame`: the dash rolls too.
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
  - A forward dash flick with `state_frame >= skid_dash_frame`: DASH. The value 6 is Ultimate's frame 7 (*unverified*; a mod changelog says 5). The flick may wait in the dash buffer (§4.5), so a dash flick made in the skid's lockout dashes on `state_frame` 6 (Ultimate: a dash pressed again during the run brake's lockout comes out when it ends, LIKELY). A push held from the run never dashes: the skid ends in IDLE and he walks.
  - Otherwise `vx = _approach(vx, 0, traction)`.

  On the step `vx` reaches 0, the state becomes TEETER if `x == surface_end(ground, facing)`, else IDLE, at the end of that step. It acts in that state from the next step.
  - Jump, `usmash` and `dash_attack` are open at once (§2.3, SKID table).
  - The other ground attacks, shield and dodges open at `state_frame >= skid_act_frame`. The value 3 is Ultimate's frame 4 (*unverified*) (§4.4).
  - There is no crouch and no platform drop in a skid.
  - From the run speed (943) a skid lasts 17 frames, and the fighter is in IDLE on the 18th.
- **RUN_TURN** (07 N4).
  - On entry `facing = -facing` (SURE: a jump straight out goes backward, the reverse aerial rush).
  - On entry `vx = -facing * dash_speed`, the old direction (W; LIKELY). Out of a skid already slower than `run_speed`, his own speed instead, so a near-stopped turn does not speed him up (ours).
  - Each step, the entry step included: `vx = _approach(vx, 0, traction * run_turn_brake / 100)`. The value 200 is `turn_run_stop_brake_mul` 2; when it applies is *unverified*.
  - On the step `vx` reaches 0, the state becomes RUN if forward ≥ 95, else IDLE, at the end of that step. It acts in that state from the next step.
  - Jump and `usmash` are open. Shield is ignored (W; SURE). The other ground attacks are off: R turns them off at the start (LIKELY); that they stay off until the turnaround ends is *unverified* (§4.4).
  - Example: from a run, the player pushes back, then presses Jump with the stick at rest. Take-off `vx` is +609 while the fighter faces −1.

#### 4.7.5 Edges and teeter

Ground physics is `x += vx + ldx + rebound` (§4.6 C7). If the fighter is then off his surface, his state's class decides:

| Class | States | What happens | Conf. |
|---|---|---|---|
| Stop | IDLE, CROUCH, TURN, TURN_DASH, DASH, SKID, TEETER, JUMPSQUAT, LANDING, ATTACK, SHIELD, SHIELD_STUN, SHIELD_DROP, ROLL_F, ROLL_B, SPOT_DODGE, GETUP_ROLL_F, GETUP_ROLL_B | `x = surface_end(ground, signi(vx + ldx + rebound))`, `vx = 0`. He stays in his state; an attack plays on to its end. A SKID then ends in TEETER | ATTACK, DASH, SKID, JUMPSQUAT and LANDING LIKELY (06 §1.5: jabs, tilts, smashes, the dash attack, the initial dash, the run brake, jumpsquat and landings stop; no edge cancel on a landing, 07 §1.8). The shield and the dodges LIKELY (03: the pushback never pushes a shield off; a roll stops at the edge). The rest UNSURE: our pick |
| Teeter | WALK | Forward under `teeter_stick` (95, *unverified*): stop as above. TEETER only if it was moving the way it faces (`vx * facing > 0` before the stop); otherwise it stays in WALK with `vx` 0. Otherwise off | LIKELY (W, all games) |
| Off | RUN, RUN_TURN, BREAK_DOWN, DIZZY, DIZZY_END, KNOCKDOWN, GETUP | AIR, keeping `vx`, as today. The state ends | RUN LIKELY (W, 06 §1.5). The rest UNSURE: our pick |
| Off, stunned | HITSTUN, DOWN_DAMAGE | HITSTUN with his back to the edge is EDGE_SLIP (§2.4b); facing out, it stays HITSTUN, now in the air. DOWN_DAMAGE becomes TUMBLE with `stun` 0 | That grounded hitstun slides off is LIKELY (06 §1.5); the edge slip is Ultimate's [06] (attack audit #73) |

**TEETER** (W, R; LIKELY) acts as IDLE in everything: attacks, shield, dodges, jump, drop, crouch, turn and dash. There are two exceptions:
- Forward under `teeter_stick` keeps the fighter standing at the edge.
- Forward ≥ `teeter_stick` starts WALK, which walks off.

A landing next to an edge never starts a teeter.

**A walk-off stage** (`Stage.walk_off`: the causeway, §1.3). At the main platform's ends, WALK is Off at any push, and a SKID that stops there ends in IDLE: no TEETER, so nothing holds a walker on. Every other class is as in the table.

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
  - §2.3's fast-fall stick: down ≥ 100 with `y_age <= 3`.

  While `ledge_drop > 0`, he needs §2.3's "just after a ledge drop" stick instead: down ≥ 108 with `y_age <= 2` (06; LIKELY). `_let_go()` (a drop, a hang timeout or a trump) sets `ledge_drop = LEDGE_REGRAB` (44, *unverified*); it counts down like `ledge_cooldown`. A hit's ledge lockout (§5) does not ask for the harder flick (the Fable audit's L1, answering the owner question in docs/handoff/mvp-build.md: the drop has its own timer).

  There is never a fast fall in TUMBLE or HITSTUN (07 §1.7; LIKELY). Starting an aerial ends a fast fall: `fast_fall = 0`, `vy = mini(vy, fall_max)`. It spends the down flick, so only a new one falls fast in the move, and a fast fall no more than 5 frames old gives its speed back too (`slow_vy`).
- **Thin platforms.** In AIR, a fighter holding down ≥ `fall_through_stick` passes through thin platforms; the landing test sees only the main platform (W; LIKELY). The value 87 is *unverified*. This does not apply in AIR_ATTACK (W) or in TUMBLE.
- **`top_fall`** (new field, §7). In air physics, after `vy` is set: if `vy >= fall_max`, `top_fall = mini(top_fall + 1, AGE_CAP)`; otherwise 0. A fast fall counts. It is set to 0 on a landing, a ledge grab and in `spawn()`.

#### 4.7.7 Landing

- **A plain landing** (from AIR, TRUMPED or LEDGE_JUMP). If `top_fall >= heavy_landing_after` (4), `land_lag = heavy_landing_frames` (4). Otherwise `land_lag = landing_frames` (2) (07 §1.8; W; LIKELY).
  - The light 2 is every sword fighter's (`landing_frame_light` 1, 82 of 83 fighters).
  - The heavy 4 is our pick inside the sword fighters' 4 to 5 (UFD).
  - The 4 frames at top speed are `landing_heavy_frame` 4 (43 of 83 fighters), whose meaning is *unverified*.
  - A short hop lands light. A full hop, a fall from a platform's height and every fast fall land heavy.
- **An auto-cancelled aerial** lands heavy: `heavy_landing_frames` (W; LIKELY).
- **`airtime`** counts only while `ground == -1` (§4.6). Today it also counts on the ground. So a fighter who stood still, walked off and grabbed the ledge got the full air bonus. Leaving the respawn platform sets `airtime = 0`: the wait on it (120 to 360 frames with `ground == -1`) is not time in the air either (the full audit's MOVE-3).

#### 4.7.8 Ledges

**The grab** (06 §1.1, N3). It is tested in air physics (§4.6). A walk-off stage (§1.3) has no ledges: nothing is grabbed there. Elsewhere all of these must hold:
- One of:
  - the state is AIR, or TUMBLE with `stun == 0`, and the fighter moved down this step: `y - py > 0` (LIKELY; today `vy >= 0`);
  - the state is AIR_DODGE with a direction, from `state_frame` 24 (Ultimate's frame 25, LIKELY), moving any way (SURE).

  Never in TRUMPED, AIR_ATTACK, LEDGE_JUMP, a neutral AIR_DODGE or SHIELD_BREAK.
- The stick is down under 84 (`cliff_catch_cancel_stick_y`; SURE; today 64).
- `ledge_cooldown == 0`, `ledge_grabs < 6`, and the ledge's corner is inside the grab box: at most 16 u (`GRAB_FRONT`, 33.47 px) in front of his centre or 9.6 u (`GRAB_BACK`, 20.08 px) behind it, and 16 to 48 px above his feet (`GRAB_TOP`, `GRAB_BOTTOM`). The reach is Mario's and Marth's `cliff_hang_data` (p1.x and p2.x; the values SURE, their meaning LIKELY: the corner must lie in the box, x from his position, y from his feet); the height is our pick (§1.3).
- `ldy <= 0` (§6.3), except in that air dodge.

**The snap** (`cliff_catch_move_frame` 2; LIKELY). On the grab step, `x = hx + (x - hx) / 2` and `y = hy + (y - hy) / 2`: halfway to the hang point. The hang point is `hx = ledge_x - side * HANG_X`, `hy = floor_y + HANG_Y`. On the next step `x = hx` and `y = hy`. Both frames can be hit, as today.

**The grab animation.** The options open at `state_frame >= ledge_wait(ledge_grabs)`, where `LEDGE_WAITS = [19, 19, 20, 22, 23, 25]` for grabs 1 to 6. Ultimate plays the animation at rates 1, 1, 0.9375, 0.875, 0.8125 and 0.75: the values are SURE, their meaning LIKELY.

**Ledge intangibility** (the first grab only, as today):

`ledge_intangibility(percent, a) = LEDGE_WAIT + maxi(4, (120000 * mini(a, 300) + 26400000 - 220 * mini(percent, 120000)) / 600000)`

- `percent` is in the sim's unit, thousandths of a %, and `a = airtime`.
- One division: Ultimate sums in floats and truncates once.
- The result is 23 to 123 frames. 150 frames in the air at 60 % gives 71 (06 §1.6; the formula is SURE).

**Each step on the ledge** (06 N2; the order is LIKELY):
1. At `state_frame == 1`: the snap's second frame.
2. At `state_frame >= LEDGE_MAX` (390): TUMBLE with `stun = 0` and no launch. `ledge = -1`, `ledge_cooldown = 44`, `invuln = 0`. That he tumbles is SURE.
3. Before `ledge_wait`: nothing.
4. Then, first that fits:
   1. A Jump press (buffered), or a tap up: up ≥ 89 with `y_age <= 3`, with stick jump on or off. The tap spends the flick. LEDGE_JUMP (06; LIKELY).
   2. (The ledge attack: wave 2.)
   3. A Shield press (buffered): LEDGE_ROLL. It spends both stick axes' flicks (§4.5), as the getup roll does, so a direction held with Shield through the roll gives a shield after it, not a second dodge (keyboard 1's Space with A, D or S gave a roll or spot dodge on the roll's last frame; Ultimate's own case is UNSURE).
   4. LEDGE_CLIMB. The stick is toward the stage ≥ `ledge_stick`, or up ≥ `ledge_stick` without being a tap. The value 64 is *unverified*. It must have been pushed at or after the first option frame: `x_age` (or `y_age`) `<= state_frame - ledge_wait + 1`. A climb is not buffered (SURE). It spends the flick (*unverified*).
   5. A drop. The stick is away from the stage or down ≥ `ledge_stick`, pushed in the same way. It spends the flick, so a drop by down does not also fast fall (*unverified*). `_let_go()` works as today: AIR, `ledge_cooldown = 44`, `invuln = 0` (SURE). Where the drop sits in this order is UNSURE; one rebuild checks it last, as here.

**Getup intangibility on regrabs** (SURE).
- `getup_decay(frames, ledge_grabs) = frames * GETUP_DECAY[clampi(ledge_grabs, 1, 4) - 1] / 10`, with `GETUP_DECAY = [10, 8, 5, 0]`. `ledge_wait` clamps the same way, to 1 to 6. The count is 0 only when a test puts a fighter in LEDGE_HANG directly; `mini(ledge_grabs, 4) - 1` would read index −1 there, which GDScript takes as the last entry.
- Climb: 33, 26, 16, 0. Roll: 25, 20, 12, 0. Ledge jump: 12, 9, 6, 0.

**The ledge jump** (06 §1.3).
- `vy = -LEDGE_JUMP_RISE`. 1484 rises 38.17 u (79.8 px) with gravity 52 (1410 did with gravity 47, before the owner's "less floaty" (§1.3)). That is inside the cast's 29.9 to 42 u; our pick.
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
- At the start of a match every fighter faces the middle of the stage (`facing = 1` left of x 240, −1 right of it): the stage is its own mirror, so the start is too. Before, all four faced right and player 2 needed a dash back, 2 frames, to run at player 1 (the full audit's MOVE-6). A respawn keeps the facing he had (§7).
- Timing (LIKELY: 60, 60 and 240 frames in the parameter tables):
  - `state_frame` 0 to 59: he is gone; the view hides him.
  - 60 to 119: the platform comes down. The view draws it; the sim does not move him.
  - From `RESPAWN_WAIT` (120): any stick or new press drops him into AIR.
  - At `RESPAWN_MAX` (360) he drops anyway.
- **Leaving:** `invincibility = respawn_invincibility(state_frame)` and `invuln = 0`.
  - `respawn_invincibility(f) = 120 - maxi(f - 120 - 119, 0) / 2`. The first 120 is `RESPAWN_INVULN`, the second `RESPAWN_WAIT`. The 119 is Ultimate's offset and has no name: the code writes it as a number, so the formula stays one division (§13).
  - He gets 120 frames when he leaves within 120 frames of the platform's arrival, then 1 frame less for every 2 more he waits: 119 at 121 and 122, 90 at 180, 60 at 239 and when he is forced off at 240. The range is SURE. The curve is LIKELY: the SP verification wiki gives `120 - INT((wait - 119) / 2)`, the wait counted from the arrival, 120 at 119 or less, 60 at the least, and the parameter tables have 60 + 60 frames. Its KO page writes `INT(120 - (wait - 119) / 2)` instead, 1 frame less on every other wait (59 when forced off): ours is the form that keeps the stated 60 (the full audit's MOVE-2 research; before, a straight line from 120 to 60).
- **The step he leaves on is his first in the air** (the full audit's MOVE-2): `_control()` runs the air order (§4.4) on it, as Ultimate's respawn status checks the air actions straight from the platform (LIKELY). So Shield is the air dodge at once, his one until he lands (§6.6); Attack is the aerial by the stick; a push drifts; a Smash press gives its aerial a step later, as everywhere (§2.3). Jump, or a tap up with stick jump on, is a jump at the double jump's speed that spends no air jump: `jumps_left` is put back after it (the owner's pick, §1.3). Special, Grab and Taunt only drop him: wave 1 has nothing for them in the air. Before, the press only took him off, and was his air jump, aerial or air dodge a step later.
- **Invincible is not intangible** (SURE). A hit on him connects and the attacker gets hitlag, but he takes no damage, launch or hitstun (§5). `intangible()` is false once he has left. The view makes him blink (§8.6).

#### 4.7.10 The built code against Ultimate

| Where | Built today | Ultimate (source, conf.) | Wave 1 | Existing tests |
|---|---|---|---|---|
| `FALL_MAX` 803, `FAST_FALL` 1285 (COMBAT §4.1: 1.5 and 2.4) | The reference fighter's | Sword fighters 1.57–1.87 and 2.512–3.04 (UFD) | 900 and 1440: 1.68 u and 2.689 u (P; 846 and 1354 until the owner's "less floaty" (§1.3)) | None: the fast-fall air times stay inside the old windows (27 and 38). Since the owner's "less floaty" (§1.3) they are 26 and 36: `test_fast_fall_times_match_ultimate` takes 25 to 30 and 35 to 40 |
| `SHORT_HOP` 963, `FULL_HOP_*`, `AIR_JUMP` 1376 (17.54 u and 36.33 u) | The reference fighter's | Sword fighters: SH 13–17, FH 27.8–33.66, DJ 28–33.66 (UFD) | 977, 2479 + 944, 1395: 16.23 u, 33.64 u, 33.64 u (P) with gravity 52; 928, 2479 + 897, 1325 with gravity 47 until the owner's "less floaty" (§1.3) | Full hop, short hop, air jump |
| `_stand` walk | `clampi(_sx, ±90) × 618 / 90`; accel 51 at any tilt | Target × stick / 127; accel 0.105 + 0.15 × stick (07 §1.2; LIKELY) | §4.7.2 | `test_walk_speed…` |
| `_stand` turning | `facing = signi(_sx)` at once | A Turn: 0.3× accel, the walk, the dash and rolls locked (07 §1.2, N5; LIKELY) | TURN | None |
| `_start_dash`, `_dash` | Moves on frame 1. Held while forward. At 10, jumps to run speed. A back flick at any frame is a new dash that moves at once | 1 still frame. Speed held on frames 2 to 6, then eased to run speed. A dash back stands still 3 frames, in the windows 1–6 and from 13; a new forward dash from 15; a fresh flick at the dash's end (07 §1.3, UFD; windows SURE, the rest LIKELY) | §4.7.3, TURN_DASH | `test_dash_dance` |
| `_run` | Full speed for any forward push. Neutral gives IDLE. Crouch from a run at 64 | Target × stick. Under 95 a skid, with gates. No crouch from a run (07 §1.4; LIKELY) | SKID | None (`test_run_turn…` still reaches RUN) |
| `_run_turn` | Brakes 2× traction from the run's speed; turns at the end | Turns on frame 1 (SURE). Speed set to the dash speed in the old direction, then brakes (LIKELY); below run speed ours keeps his speed | §4.7.4 | `test_run_turn…` (facing) |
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
| `respawn_intangibility` | Intangible, 120 shrinking to 60 by frames since the KO | Invincible (SURE), 120 to 60 (SURE range; LIKELY curve, §4.7.9) | `invincibility`, `respawn_invincibility` | `test_lives_respawn_and_out` |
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

The movement, ledge and respawn values that are still unverified are listed once, in §3.3 ("Still unverified", Movement).

---

## 5. Hit resolution, step by step

`Sim.step(inputs)` runs in this order every frame:

1. **Clear** `events`. If `winner()` is not −1, do `frame += 1` and stop: the match is over and nothing else changes. (Ultimate ends the match at the last KO, [08] #35, SURE. The time to "GAME!" was not found, so the fight stops at once: unverified.)
2. **Step every fighter**, player 1 first (§4.6). Fighters do not touch each other here, so the order changes nothing. A frozen fighter only reads input, counts `hitlag` down, may be moved by SDI, and starts his launch on his last frozen step. Then the `bounce` events (§4.6), player 1 first.
   **2b. Body push** (decision 75, the owner: "Should work just like Ultimate."; research and code notes in `Sim._push_on_ground()`). Each fighter has a push body from `push_back` behind his feet to `push_front` ahead of them.
   - **On the ground** two bodies on one surface that did not overlap when the step began do not when it ends. The overlap the step made is taken back, each fighter moved by the other's share of the two `push_weight`s, so a walker shoves the other along, slower than he walks alone. An overlap that was there already (a landing on top, a roll that ended inside) closes by `push_speed` a step. All pairs are read before anyone moves.
   - **No body:** frozen, holding or held, rolling, dodging, at a ledge, out or respawning, and until `state_frame` 8 of HITSTUN, TUMBLE and DOWN_DAMAGE.
   - **Edges:** a push uses the classes of §4.7.5, so a standing, shielding or attacking fighter stops at the edge and a lying, dizzy or hit one goes over it. One who walks or runs is held too, whichever way he goes: only his own steps take him over. With `push_off_edge` 0 everyone is.
   - **In the air** (`push_air` 1) nobody is blocked: overlapping bodies, half as wide as on the ground, slide apart by at most 321 sub-px a step (airborne, over a grounded fighter), 80 (that grounded one) or 214 (both airborne). Which of 321 and 80 is whose is *unverified*. Never in a launch that KOs him (`doomed`).
   - It changes `x` only; `vx`, `state` and `ground` change only through the edge classes. No saved field.
3. **Ledges** (exists).
4. **Find hits.** Nothing is changed in this pass. For each attacker A, player 1 first:
   - A must be in ATTACK, AIR_ATTACK or SPECIAL (a special on the ground clanks as an ATTACK does, and its armour counts). A frozen attacker's hitboxes stay out and can still hit someone else [09].
   - For each other fighter T (never A himself), player 1 first:
     - Skip if A's `hit_mask` already has T's bit (one hit per target per move).
     - Skip if T is OUT or RESPAWN.
     - Take `A`'s hitboxes from `hitboxes(A)` in order (lowest `id` first). If T is in SHIELD or SHIELD_STUN, test each one against T's bubble first: `Combat.touches(hit, [cx, cy, cx, cy, R, 0, 0])`, with `(cx, cy, R) = T.shield_circle()` (§6.6). If it misses the bubble, try T's hurtboxes (`T.hurtboxes()`) in order: body, legs, head, and skip an intangible one (status 2). The first hitbox that touches the bubble or a hurtbox is the hit. A bubble touch marks the record **shield**; a hurtbox touch gives the record that hurtbox as its `part`. At most one per pair per frame. A glancing touch is no touch: the next pair is tried, and nothing is used up.
     - **Record everything the hit needs from A, now**: A's number, T's number, the hitbox, `B` and `S` (§6.1), A's `percent` (for rage), A's `facing` and `x`, the move's id and kind, whether this use of the move was not yet in A's stale queue when this frame began (`A.hit_mask & Fighter.QUEUED == 0`: the move's first connection), the shield mark or the `part`, and the touch point. A may be hit himself before his record is applied (a trade), and then his `move`, `charge` and `short_hop` are gone. Applying reads the record, never A.
5. **Apply hits**, target by target, T = player 1 first. Everything about T is read from T as he is when this pass starts. "On the ground" means `T.ground >= 0` then.
   - **T is invincible** (`T.invincible()`: the respawn invincibility after the platform, §4.7.9). This takes the records that touched his hurtboxes (status 1); a record marked shield is a shield hit as below, because the bubble is not a hurtbox (unverified). Each record connects [09]: A gets the hitlag of his hit, as for a body hit (step 6), A's mask bit is set, the move enters A's stale queue (step 7; unverified), and a `hit` event is added with the touched `part`, `damage` 0 and `kb` 0. Nothing happens to T: no damage, launch, hitstun or hitlag ([09], [08]; SURE).
   - **Shield hits first:** a record marked shield, on a T who is still in SHIELD or SHIELD_STUN, lands on the shield (§6.6), in record order. Each sets T's `sdi_wait = 1` and `sdi_buf = 0` (shield SDI). SHIELD_DROP does not block. Two shield records on one T in one frame: each takes its shield damage, and T keeps the `stun` and `vx` of the one with the larger shieldstun (the earlier record on a tie). The Sim keeps "the largest shieldstun on each target this frame" in a local variable of `step()`. It is not state. Once one breaks the shield, every other record against T this frame is **void**: it sets A's mask bit and nothing else (no event, no hitlag, no stale entry, no rebound; our pick). Every other record is **connected**, the breaking one and the invincible branch's included.
   - **Then the real hits** (the rest, shield pokes included), taken together:
     1. **Damage.** For each: `T.percent = mini(T.percent + shown, 999000)` (§6.1; `shown` has the 1v1 ×1.2).
     2. **One P for all.** `P` = T's `percent` when this pass started, plus the `D` of every one of these hits (no 1v1 ×1.2). Each hit's knockback uses this same `P` and its own `d` (§6.2). Melee sums the damage first like this ([MH]); Ultimate's order was not found. It also makes the result independent of player numbers.
     3. **The winner** is the hit with the largest KB. A tie keeps the lower attacker number. Only the winner can launch.
     4. Work out the winner's angle, speed, hitstun, tumble and speed-up (§6.3, §6.5), and T's hitlag (step 6).
     5. **What the winner does to T**, the first that fits:
        - **T is lying** (KNOCKDOWN or DOWN_DAMAGE): §6.6 decides between a lock and a normal hit. A lock keeps him on the floor. A normal hit goes on below.
        - **Stacking** [02] SURE: T is still flying from another player's hit (`T.kb_speed > 0`, and `T.kb_from` is neither 0 nor the winner's attacker number + 1) and has hitstun left (HITSTUN or TUMBLE with `stun > 0`, or the LANDING of a hitstun landing, which keeps its `stun` and cannot act yet, §4.3: our pick, *unverified*, the Fable audit's M1; once he can act, a weak hit flinches him again instead of only turning or not touching a launch he is already leaving). With `v` = the new launch speed and `c = T.kb_speed`: if `v * 10 < c * 5`, no new launch. If `v * 10 < c * 9`, the angle turns to the sum of both launches: `lx = c * icos(T.kb_angle) / 10000 + v * icos(a) / 10000`, `ly` the same with `isin`, `kb_angle = iatan2(ly, lx)`, where `a` is the new hit's world angle; speed, `stun`, state and `state_frame` stay, so there is no DI. Otherwise it is a new launch.
        - **A new launch.** T enters HITSTUN or TUMBLE (§4.2) with `state_frame = 0`, `stun` = the hitstun after the speed-up, `kb_speed`, `kb_angle`, `kb_from` = the winner's attacker number + 1, `launched = 0`, `fly_f0` and `fly_f` (§6.5). His attack, charge, shield, dodge, dizziness or ledge hold ends. Also `vx = 0`, `vy = 0` (his own speed starts from 0), `fast_fall = 0`, `boost = 0`, `move = −1`, `charge = 0`, `invuln = 0`, `short_hop = 0`, and `ledge = −1` if he held one. `jumps_left` is kept. He turns to face the attacker: `facing = signi(A.x − T.x)`, or `−A.facing` if they are equal ([MH], unverified for Ultimate). If his hitlag is 0 (a throw), the launch starts now (§6.3), with DI and LSI from his stick (attack audit #13).
     6. In every case of 5 (a lock, stacking or a new launch): `ledge_cooldown = 30` (Ultimate's lockout after a hit, wherever he is, [06] LIKELY), `ledge_grabs = 0` (SURE), `dodged = 0` (being hit gives the air dodge back, [03] SURE), `top_fall = 0`, `rebound = 0`, `sdi_wait = 1`, `sdi_buf = 0`.
   - A's bit for T is set in `A.hit_mask`, for every record.
   - One event per connected record (§8.2), in record order.
6. **Hitlag**, fighter by fighter, from connected records only. A fighter who was hit this frame, on his body or his shield, gets the largest hitlag of the hits he received, worked out for the victim (§6.5); one whose armour took them (§3.1) also keeps the hitlag of his own hits, whichever is larger. Records that went through step 5's invincible branch give their target nothing. A fighter who only hit gets the largest of the hits he landed, worked out for the attacker, and `sdi_wait = −1`. `hitlag` is **set** to that value, not kept at the larger of the old and the new: Melee sets it ([ME] N7), and Ultimate's rule was not found. So a trader takes the hitlag of the hit he received ([MH]). Shield hits follow the same rule. Then each attacker's `rebound` (§6.6): 0 if he took a real hit this frame (5.6); else, if his connected shield records gave one, the rebound of the one with the largest shieldstun (the earlier record on a tie; a record that broke the shield gives none); else it is left as it is. The Sim keeps these in a local of `step()`, like the largest shieldstun, so the order of the targets changes nothing.
7. **Stale queues.** For each connected record that was its move's first connection, once per attacker: push the move into the attacker's `stale` queue (§6.1) and set `Fighter.QUEUED` in his `hit_mask`. It is a shield entry if every connection that move made this frame was on a shield. A void record pushes nothing and sets no `QUEUED`, so when a use's only contact so far was void, its next real connection is still its first (the Fable audit's L2).
8. **KO check.** Player 1 first, a fighter who is not OUT and not in RESPAWN is KO'd if he is past the left, right or bottom blast line, or above the top line while his launch carries him up faster than 2.4 u: `kb_speed * isin(kb_angle) / 10000 > 1285` ([08]: the rule SURE, the number LIKELY), and he is not in an air dodge with a direction (`state == AIR_DODGE and dodged == 2`: that slide uses `kb_speed` but is not a launch). Anyone else may go above the top line and come back. The values are read as the fighters' step left them, after this frame's decay. He loses a Life. A `ko` event is added with his position before the respawn. Two fighters KO'd on the same frame both lose a Life, so the last two can both reach 0: `winner()` −2.
9. `frame += 1`.

**A hit on a fighter who is still frozen** from an earlier frame's hit: the same steps. His current launch is the one stored, so stacking compares with it. A new launch replaces the old one, `state_frame` is 0 again, and his hitlag is set to the new hit's. DI is read when that freeze ends.

**Hurtboxes, the drawn body** (update 14; the owner: "Make the area where fighters can be hit follow their real body?" "Yes, do that"). With `drawn_bodies` 1 in `content/tuning.json`, as shipped, a fighter is hit and grabbed where his body is drawn: `Fighter.hurtboxes()` gives the capsules baked for the drawing on show (`core/boxes.gd`, `content/boxes/<fighter>.json`), head, trunk, arms and legs, without weapons, cloaks, feathers and loose cloth.

- `Fighter.drawn()` names that drawing from the saved state alone, in whole numbers, by the rules of the view's `_anim` (§8.6); `tests/view/test_drawn_body.gd` holds the two together over real fights. A saved field, `came`, keeps the move he landed out of.
- Idle, walks, runs, jumps and falls have one body for all their drawings: where in them he is only the view knows.
- Ledge drawings hang from the stage's corner, and so do their capsules.
- A `low` window with `"flat": true` (the Shaolin's slide) keeps its low shape: he goes under what flies at his head.
- Pushing, the floor, ledge grabs, the kill lines and the footstool stay with the column (`Fighter.column()`, below). So do the Gladiator, the drawings nobody has baked, and every fighter in a core test: the default in the code is 0.
- Bake again after a change of a drawing: `python tools/art/boxes/bodies.py <fighter>`, then look at `--sheet`.

**The column.** Every fighter has three: body, legs and head. Each is a capsule (every point within `r` of a line) with its own status. (Ultimate gives every fighter several hurtboxes, each with a part and a status: [09].) Pixels from the feet, `x` forward (mirrored when facing left), `y` negative upward:

| Posture | body | legs | head | r | Used in |
|---|---|---|---|---|---|
| Stand | (0, −14) to (0, −26) | (0, −7) to (0, −14) | (0, −26) to (0, −33) | 7 | Every state not below |
| Crouch | (0, −11) to (0, −20) | (0, −7) to (0, −11) | (0, −20) to (0, −25) | 7 | CROUCH |
| Lie | (−9, −6) to (4, −6) | (4, −6) to (15, −6) | (−17, −6) to (−9, −6) | 6 | KNOCKDOWN, DOWN_DAMAGE, BREAK_DOWN (his head behind him) |

- Standing, the three fill the old 14 × 40 body box, with rounded corners. Crouching he is 32 px tall. Lying he is 12 px tall and 44 px long.
- The sizes are our pick, on the drawn body: Ultimate's hurtbox sizes were not found ([09]). The capsules are defined without reading the animations, as Ultimate's per-part hurtboxes would need; hurtboxes that follow every animation are wave 2.
- Status: 0 normal, 1 invincible, 2 intangible. In wave 1 all three share one: 2 when `intangible()`; 1 when `invincible()`; else 0. A touched invincible hurtbox is step 5's first case.
- Hurtboxes never sweep.

**Hitboxes.** `hitboxes(A)` gives each hitbox that is out on A's `state_frame`, in file order, as a capsule from (ax, ay) to (bx, by) with radius `r × 256`, in sub-pixels, world space:
- (ax, ay) is its centre now: `A.x + A.facing × x × 256`, `A.y + y × 256`.
- With `x2`, `y2`: (bx, by) is that second centre, worked out the same way. If another entry with the same `id` was out on the previous frame, two more capsules with the same n follow it: the way of each end since then (the ends paired the shorter way round), unless one went more than `SWEEP_LINE` = 10240 sub-pixels (40 px) on an axis, not counting his own way (`x − _x0`, `y − _y0`), or he himself more than `SWEEP_MAX`.
- Else, if it sweeps, (bx, by) is the centre it had on A's previous frame. That is the entry with the same `id` that was out on frame `_f0`, placed with `_x0`, `_y0` and `_facing0` (§4.6, step 0). It sweeps only if `_move0 == move`, `state_frame − _f0` is 0 or 1, such an entry exists (so never on its first frame, [09] UNSURE), that entry is not stretched, and the two centres are at most `SWEEP_MAX` = 32768 sub-pixels (128 px) apart on each axis (so a teleport draws no line). [09] SURE that hitboxes sweep.
- Else (bx, by) = (ax, ay): a circle.
- A frozen attacker has the same centre twice, so his hitboxes are circles. They stay out.

**Touch test** (`Combat.touches(hit, hurt) -> bool`), in integers:
1. Grow each capsule's line box by its radius. If the two boxes do not overlap: no touch.
2. Work relative to the hurtbox's first point, in units of 8 sub-pixels: take every difference in sub-pixels first, then divide it by 8 (cutting toward zero, so left and right mirror).
3. `R = (hit.r + hurt.r − 54) / 8`. 54 sub-pixels is 0.1 u. A touch shallower than that is a **glancing blow** (Ultimate, [09]): it counts as no touch.
4. They touch if the two lines cross, or if an end of either line is within `R` of the other line.
   - "Within", for a point P and the line from A to B: `d = B − A`, `w = P − A`, `t = w·d`, `L2 = d·d`. If `L2 == 0` or `t <= 0`: `w·w <= R²`. If `t >= L2`: `|P − B|² <= R²`. Else: `w·w × L2 − t² <= R² × L2`. No division, no square root.
   - "Cross": the two ends of each line lie strictly on opposite sides of the other line (their cross products have opposite signs).
5. Every product in plain `int`. With the loader's limits (§8.3) and `SWEEP_MAX`, the largest is under 10^18.

The shield bubble is tested with the same function, as a capsule of length 0.

**Touch point** (the hit event's `x`, `y`): the hitbox's centre now, clamped into the touched hurtbox's box (its line's box grown by its radius). For a shield hit: the hitbox's centre now, moved halfway toward the bubble's centre.

**Timing of one hit**, with hitlag H, found on frame N:

| Frame | Attacker | Victim |
|---|---|---|
| N | Move frame m. Hit found | Enters HITSTUN or TUMBLE, frame 0 |
| N+1 to N+H | Frozen on frame m | Frozen. SDI from frame N+2. On frame N+H his stick sets DI and LSI, and the launch starts |
| N+H+1 | Move frame m+1 | First frame of flight, `state_frame` 1. `stun` counts down |
| N+H+S+1 | | First free frame (S = hitstun, after the speed-up) |

---

## 6. The maths, in integers

Rules for all of it:
- Integers only. `/` is GDScript's integer division: it **cuts toward zero**, also for negative numbers. That keeps left and right exact mirrors.
- Do each formula in the order written. Do not reorder multiplications and divisions.
- No `float`, no `sin()`, no `sqrt()`, no `randf()` anywhere in `core/`.
- Never divide with `>>`. On a negative number it rounds down, not toward zero (`-7 >> 1` is −4, `-7 / 2` is −3), and left and right stop mirroring.
- `%` keeps the sign of the left number. Use `posmod()` for angles.
- `Vector2i`, `Vector3i` and `Rect2i` hold 32-bit numbers and wrap without a warning. Use them to hand geometry to the view. Do sums, products and squares in plain `int` variables (64 bits).
- With the loader's limits (§8.3) and the tuning ranges (§3.3) the largest product is in the touch test of §5, under 10¹⁸, kept there by the bounds written next to it. Everything else stays under 10¹⁴ (the largest is §6.2's `KB * rage`, about 2.8 × 10¹³). An overflow would wrap silently, so keep those limits.

Scales: damage and % in **thousandths of a %** (the JSON's `damage` is in tenths). Knockback in **thousandths** ("KB" below is always thousandths). Speeds in **sub-pixels per frame**. Angles in **hundredths of a degree**, 0 = right, 9000 = up, world space. Trig in **ten-thousandths**. Stale and rage factors in **hundred-thousandths**. The speed-up rate in **thousandths**.

### 6.1 Damage

```
B = hitbox.damage * 100                                  # thousandths of a %
if the move is a smash:
    c = mini(charge, charge_max)                         # charge may run on past charge_max (§2.3)
    B = B * (charge_max * 1000 + c * (charge_mult - 1000)) / (charge_max * 1000)
if the move is an aerial and A.short_hop == 1:
    B = B * 85 / 100                                     # short-hop aerial, [02] SURE
D = B * S / 100000                                       # S: the stale factor, below
shown = D * 12 / 10 if the match has exactly 2 fighters else D
percent = mini(percent + shown, 999000)
```

- Full charge on 150: `15000 × 84000 / 60000` = **21000**. Half charge (30 frames): **18000**.
- **The 1v1 rule** [02] SURE. A match that started with exactly two fighters (`fighters.size() == 2`; there are no items yet) adds 1.2 × the damage to the %. Only the % changes: knockback, hitstun, hitlag, shields and shieldstun all use `D`.
- **Stale moves** [02] SURE. Each fighter keeps a queue of the last 9 of his moves that connected (`stale`, §7), newest in slot 0. `S` is in hundred-thousandths:
  ```
  STALE = [9000, 8545, 7635, 6790, 5945, 5035, 4255, 3345, 2500]
  S = 100000 - the sum, over the slots holding this move, of STALE[slot]
               (× 85 / 100 for a slot that came from a shield hit)
  if no slot holds this move: S = 105000                 # fresh: × 1.05
  ```
  A move enters the queue once per use, at the end of the frame of its first connection (§5 step 7), whether it hit a body or a shield. Its own entry does not stale its later hits: if this use was already in the queue when the frame began (`A.hit_mask & Fighter.QUEUED`, §5 step 7), slot 0 (which holds this very use) is left out. A KO clears the queue (`spawn()`). The queue is a fighter's own: one fighter's moves never stale another's.

### 6.2 Knockback

Ultimate's formula [02] SURE: `KB = ((((p/10 + p·d/20) × 200/(w+100) × 1.4) + 18) × kbg/100 + bkb) × r`, capped at 2500.

- p = the % after the hit: `P` of §5 step 5.2, the % before this frame's hits plus their `D`. Not the 1v1 ×1.2.
- d = the damage with only 0.3 of the stale or fresh change: `d = B * (700000 + 3 * S) / 1000000`. Fresh, that is `B × 1.015`.
- w = `weight`.
- r = `launch_rate` × crouch cancel (0.85 when T is in CROUCH) × rage (A's % at the hit).

```
inner = P * (2000 + d) * 14 / (1000 * (weight + 100))
KB    = (inner + 18000) * kbg / 100 + bkb * 1000
KB    = KB * launch_rate / 100
if T is in CROUCH: KB = KB * 85 / 100                    # crouch cancel, [02] SURE
rage  = 100000 + (clampi(A_percent, 35000, 150000) - 35000) * 10000 / 115000
rage  = rage * aura / 100                                # aura: the larger of the two fighters' aura_launch, 100 without and on a blow that leads into the next (Combat.force)
KB    = KB * rage / 100000                               # 1.0 at 35 % or less, 1.1 at 150 % or more
KB    = mini(KB, 2500000)
```

Why `14 / 1000`: with p = P/1000 and d' = d/1000, `(p/10 + p·d'/20) × 1.4 × 200 / (w + 100)` is `P × (2000 + d) × 14 / (10⁶ × (w + 100))`; × 1000 for thousandths.

### 6.3 Launch

**The angle**, `a = hitbox.angle × 100`, then:

```
361, the Sakurai angle, decided by the victim:     [02] SURE
    in the air (ground == -1):     3800
    on the ground, KB <= 60000:    0
    on the ground, KB >= 88000:    3800
    on the ground, between:        (KB - 60000) * 3800 / 28000
0 with KB >= 120000:               3200              [02] SURE. 180 stays 180
```

**To world space: the flipper** [02] SURE. Each hitbox says which way it sends (`flip`, §3.1): forward (the default), backward, or by position.

```
side  = A.facing                          # forward
        -A.facing                         # backward
        signi(T.x - A.x), or A.facing if they are equal     # by position
world = a if side > 0 else posmod(18000 - a, 36000)
```

A `bair` at 3800 with `flip` backward goes to 14200 when A faces right, which is today's 142°.

**Speed:** `v = KB * launch_speed / 1000000`.

**A victim on the ground** (`ground >= 0` when the hit is applied):
- **World angle exactly 0 or 18000:** he stays on the ground and slides, in HITSTUN, never TUMBLE, whatever his hitstun [02] SURE. `kb_speed = mini(v, 4445)` (8.3 u, [02] LIKELY). No DI.
- **World angle pointing down** (18001 to 35999), [02] SURE:
  - If it tumbles: he bounces off the floor. `angle = 36000 − angle`, `kb_speed = v * ground_bounce / 1000`, and he leaves the ground (`ground = −1`) in TUMBLE. His hitstun is not cut.
  - If not: no vertical launch. He stays on the ground in HITSTUN, and only the sideways part slides: `c = v * icos(angle) / 10000`, `kb_speed = mini(absi(c), 4445)`, `kb_angle = 0 if c > 0 else 18000`.
- **Anything else:** he leaves the ground (`ground = −1`). His `y` does not change; the first moving frame decides whether he rises or lands again.

A victim in the air keeps the angle as it is, also when it points down.

**The launch start** (TUMBLE only). It runs on his last frozen step (§4.6 B.4), or at the hit when the hit gives no hitlag, once per launch: it sets `launched = 1`. In order:
1. DI, then LSI (§6.7), with that step's stick. Not when it runs at the hit.
2. `lx = kb_speed * icos(kb_angle) / 10000`, `ly = kb_speed * isin(kb_angle) / 10000`.
3. **The gravity boost** [02] LIKELY: if `kb_angle` is not 7000 to 11000, `ly += 5 * (gravity * 1000 - 40166) / 1000`. That is Ultimate's 5 × (g − 0.075 u); 59 at our gravity 52 (34 at 47, before the owner's "less floaty" (§1.3)).
4. **The vertical cap** [02] SURE: `ly = clampi(ly, -8033, 8033)` (15 u).
5. If step 3 or 4 changed `ly`: `kb_speed = isqrt(lx * lx + ly * ly)`, `kb_angle = iatan2(ly, lx)` (§6.4).

A HITSTUN launch has no start: it is never bent, boosted or capped (under 80 KB it is far below the cap).

**Every step the fighter is not frozen, while `kb_speed > 0`, in any state** (§4.6 C5 to C8):

```
in the air:    x += (vx + ldx) * r / 1000
               y += (vy - ldy) * r / 1000                 # vy already has this step's gravity
               kb_speed = maxi(kb_speed - launch_decay * r / 1000, 0)
on the ground: x += vx + ldx
               kb_speed = maxi(kb_speed - traction, 0)    # a slide slows by grip, [02] LIKELY
```

`r` is the speed-up rate of §6.5: 1000 except in the first frames of a tumble. The launch outlives hitstun, as in Ultimate. Gravity comes first in the step and the move second, as in today's air physics. C's model puts gravity after the move, so its first frame has none; that order is not confirmed and is not used (unverified).

**Vertical launches** [02] SURE. On a hitstun step of a TUMBLE whose `kb_angle` is 7000 to 11000 (both ends counted, unverified), gravity is `(42000 + 336 * weight) * 535552 / 1000000000` (Ultimate's 0.042 + 0.000336 × weight; 40 at weight 100) and the fall cap is 964 (1.8 u, every fighter). After hitstun a fall faster than `fall_max` slows by `gravity` per step until it is `fall_max` ([02] LIKELY; the rate is unverified).

**Own speed and air friction** [02] LIKELY: the hit sets `vx = 0` and `vy = 0`, and gravity builds `vy` up again. While `kb_speed > 0`, air friction does not slow `vx`. Drift still works once he has control.

**Landing in HITSTUN:** LANDING with `land_lag = stun + 1` (§4.3). The launch keeps only its sideways part, as a slide: `c = kb_speed * icos(kb_angle) / 10000`, `kb_speed = mini(absi(c), 4445)`, `kb_angle = 0 if c > 0 else 18000`.

**Bounces**, for a fighter in TUMBLE with `state_frame >= 3` ([05] LIKELY):
- **Floor**, on a hitstun step (§4.1) and `kb_speed >= 428` (0.8 u) ([05] values SURE, branch LIKELY): if the launch points into the floor (`isin(kb_angle) < 0`), `kb_angle = posmod(36000 - kb_angle, 36000)`; if it still points up (his own fall brought him down), `kb_angle` stays. So he bounces back up either way, as [05] says he does (the test is our reading, unverified). Then `kb_speed = kb_speed * 9 / 10`, `stun = stun * 8 / 10` (of the hitstun left, [05] LIKELY; [02] reads "of the first amount", unverified), `vy = 0`, `y` = the surface's top. He stays in the air, in TUMBLE. Anything else is a knockdown (§6.6).
- **Wall or ceiling**: the push out of the main platform's side or underside, with `kb_speed >= 536` (1 u) ([05]), a side only when the launch points into it (§4.3): `kb_angle = posmod(18000 - kb_angle, 36000)` off a side, `posmod(36000 - kb_angle, 36000)` off the underside; `kb_speed = kb_speed * 95 / 100`; `stun = stun * 8 / 10`; and he is held there: `hitlag = bounce_hold`, `sdi_wait = −1`. Ultimate holds him 2 to 20 frames by a rule that is not known; `bounce_hold` starts at the 2 (unverified). Slower: `kb_speed = 0` and he stops against it. (Ultimate's 20-frame stop-against-the-wall state is wave 2.)
- A bounce does not touch the speed-up.

**Jab locks** are in §6.6. The world angle it reads comes from here, in hundredths: 0 or 18000, or 23000 to 31000 with no tumble.

### 6.4 The trig table

`core/fixed.gd` holds `SIN`, 91 literal integers: `SIN[d] = round(sin(d°) × 10000)` for d = 0 to 90. Copy exactly:

```
0, 175, 349, 523, 698, 872, 1045, 1219, 1392, 1564,
1736, 1908, 2079, 2250, 2419, 2588, 2756, 2924, 3090, 3256,
3420, 3584, 3746, 3907, 4067, 4226, 4384, 4540, 4695, 4848,
5000, 5150, 5299, 5446, 5592, 5736, 5878, 6018, 6157, 6293,
6428, 6561, 6691, 6820, 6947, 7071, 7193, 7314, 7431, 7547,
7660, 7771, 7880, 7986, 8090, 8192, 8290, 8387, 8480, 8572,
8660, 8746, 8829, 8910, 8988, 9063, 9135, 9205, 9272, 9336,
9397, 9455, 9511, 9563, 9613, 9659, 9703, 9744, 9781, 9816,
9848, 9877, 9903, 9925, 9945, 9962, 9976, 9986, 9994, 9998,
10000
```

Angles are in hundredths of a degree. Between two whole degrees the value moves in a straight line:

```
q(a):          # 0 <= a <= 9000
    i = a / 100;  f = a % 100
    return SIN[i] if f == 0 else SIN[i] + (SIN[i + 1] - SIN[i]) * f / 100
isin(a):  a = posmod(a, 36000)
          a <= 9000:  q(a)              a <= 18000: q(18000 - a)
          a <= 27000: -q(a - 18000)     else:       -q(36000 - a)
icos(a):  isin(a + 9000)
iatan2(y, x):  # 0 to 35999; 0 when both are 0
    if x == 0 and y == 0: return 0   # else the loop below climbs to 9000
    ax = absi(x);  ay = absi(y);  lo = 0;  hi = 9000
    while lo < hi:                    # the largest angle whose tangent is at most ay / ax
        mid = (lo + hi + 1) / 2
        if q(mid) * ax <= q(9000 - mid) * ay: lo = mid
        else: hi = mid - 1
    x >= 0 and y >= 0: lo      x < 0 and y >= 0: 18000 - lo
    x < 0 and y < 0: 18000 + lo                  else: posmod(36000 - lo, 36000)
isqrt(n):  the largest s with s * s <= n, for n >= 0 (any integer method; the answer is unique)
```

The straight steps stay within 2 ten-thousandths of the true sine (1.7 at worst, checked at every hundredth). `isin` and `icos` mirror exactly (`isin(18000 − a) == isin(a)`, `icos(18000 − a) == −icos(a)`), and so does `iatan2` (`iatan2(y, −x) == posmod(18000 − iatan2(y, x), 36000)`), so left and right stay exact mirrors.

### 6.5 Hitstun, the speed-up and hitlag

```
hitstun = maxi(KB * hitstun_factor / 1000000, 5) - 1     # ⌊max(0.4 × KB, 5)⌋ − 1: at least 4, [02] SURE
tumble  = hitstun + 1 >= tumble_frames                    # ⌊0.4 × KB⌋ ≥ 32, so KB ≥ 80, [02] LIKELY
```

The victim cannot act for `hitstun` moving frames and acts on the next one (§4.1). Hitstun and tumble use the KB after `launch_rate`, crouch and rage. (C's model uses the KB before `launch_rate` for hitstun only; unverified, and it only matters when `launch_rate` is not 100.)

**The speed-up** ("balloon knockback": [02] SURE for the rule and its examples, LIKELY for the exact routine). Only a tumble has it. A tumble's first frames cover more ground and its hitstun is shorter, along the same path. With `F = hitstun + 1`:

```
Combat.balloon_rate(F, f):   # thousandths
    mag = 1000 + 100 * clampi(F - 30, 0, 50)              # 1 to 6
    return mag * clampi(f - 300 * F, 0, 700 * F) / (700 * F)
Combat.balloon_hitstun(F):   # Ultimate's routine, run to its end
    f = F * 1000;  n = 0;  m = 1000 + 100 * clampi(F - 30, 0, 50)
    while m > 1000:
        m = balloon_rate(F, f)
        f -= maxi(m, 1000);  n += 1
    return n + (f + 999) / 1000 - 1
```

At a tumbling hit: `stun = balloon_hitstun(F)`, `fly_f0 = F`, `fly_f = F * 1000`. Each flying step then runs `r = max(m, 1000)` thousandths of a frame's worth of own speed, launch, decay and gravity (§4.6 C5 to C8). Checks: 90 KB, hitstun 35 → **33**; 145 KB, 57 → **41**; 200 KB, 79 → 49; 250 KB → 61 (past 200 KB hitstun grows by about 0.25 per KB, as Ultimate's does). A HITSTUN hit: `stun = hitstun`, `fly_f = 0`.

**Hitlag** [02] SURE: `⌊⌊⌊(d × 0.65 + 6) × h × s⌋ × p⌋ × c⌋`, the same for attacker and victim.

```
mult = hitbox.hitlag, or maxi(hitbox.hitlag, 100) on a shield
h = (D * 65 + 600000) * mult * s / 1000000000        # D: thousandths of a %, staled, no 1v1 ×1.2; s = 100, or 67 on a shield
h = mini(h, 30)                                      # 20 for a crouch-cancelling victim
if h > 10: h = h * (20000 - (h - 10) * (1000 - pc)) / 20000    # pc = 1000, 925, 862 for 2, 3, 4 fighters at the start
if crouch cancel: h = h * 67 / 100                   # both fighters, when T was in CROUCH
hitlag = h * hitlag_scale / 100
```

- Checks: 15.0 % gives 15. 30.0 % gives 25. 21.0 % gives 19. 2.5 % gives 7. 9.0 % gives 11. 30.0 % with 4 fighters gives 22. A fresh `fsmash` (15.75 %) gives **16**, and 10 on a shield.
- Gone: the squeeze above 15 frames (Ultimate uses it only with the Spirits rule on) and the minimum of 5 (only one mod's changelog has it).
- The player factor is not for projectiles, and electric hits (× 1.5) do not exist yet (§1.2).
- `hitlag_scale` comes last. 0 gives no freeze at all: no SDI, and a tumble's launch then starts at the hit with no DI.

### 6.6 Shield, dodges and lying

These are Ultimate's rules: research 03 for shields and dodges, 05 for lying. In the tables, frames are Ultimate's (the first frame is 1); `state_frame` is one less.

**What a shield hit uses.**
- `D` = the hit's damage in thousandths of a %, as §6.1 gives it after charge, the short-hop ×0.85 and staling (freshness included), but **without** the 1v1 ×1.2. Shields, shieldstun and hitlag ignore the ×1.2 (SmashWiki, "1v1 multiplier"; SURE).
- Ultimate's per-hitbox extra shield damage and shieldstun multiplier are wave 2 (§1.2). None of our hitboxes has them.

**The bubble.** A circle. Its centre is `(x + tilt_x, y − 20 × 256 + tilt_y)`: 20 px up is the middle of the body (our pick). Its radius:

```
R = shield_size * 256 * (shield_hp * 85 / shield_max + 15) / 100
```

`shield_circle()` returns `(centre x, centre y, R)` in sub-pixels. §5 tests the bubble before the hurtbox, hitbox by hitbox: a hitbox that touches the bubble is blocked, and one that misses it but touches the body hits as normal (a shield poke).

In SHIELD, on every step that is not frozen (also its first):

```
tilt_x = _sx * shield_tilt * 256 / 127
tilt_y = _sy * shield_tilt * 256 / 127
```

SHIELD_STUN leaves both as they are: in Ultimate the shield cannot be tilted during shieldstun.

**A hit on the shield.**

```
shield_hp -= D * shield_damage / 100                 # 15750 * 119 / 100 = 18742 of 50000
if shield_hp <= 0: shield break (below)
t    = 725 for a smash, 330 for an aerial, 1000 otherwise
s    = D * shieldstun_factor * t / 1000000           # thousandths of a frame
stun = mini((s + 2000) / 1000, 60)
push = mini((s + 3000) * shield_push / 1000, shield_push_max)
side = signi(T.x - A.x)                               # A.facing if they are equal
T.vx      = push * side
rebound   = -side * (D * shield_rebound / 10000 + shield_rebound_add)   # A's; written to A in §5 step 6
```

- `s` keeps the fraction. The shieldstun cuts it: Ultimate's ⌊0.8 × d × t + 2⌋, at most 60. The pushback uses it whole, plus 3, as Ultimate does: (0.8 × d × t + 3) × 0.09 u a frame, at most 1.3 u.
- `t`: the aerial value is for hitboxes of AIR_ATTACK. (Ultimate does not use it for a landing hitbox; none of our moves has one.)
- Both fighters get the shield hitlag (§6.5): each `hitlag` is set to it, as for any hit (§5 step 6). This also holds when the hit breaks the shield, but that freeze has no SDI: `break_shield()` sets `sdi_wait = −1` (our pick: shield SDI is a shieldstun rule, and full SDI in the air could carry a fighter off the stage before his break flight).
- T enters SHIELD_STUN with `state_frame` 0 and the `stun` and `vx` above, and `guard_hits = mini(guard_hits + 1, 10)`.
- A hit on a later frame, while T is still in SHIELD_STUN, replaces `stun` and `vx` (unverified).
- **Several shield hits on T in one frame.** Each one takes its shield damage. T keeps the `stun` and `vx` of the hit with the largest shieldstun (the earlier record on a tie). The Sim keeps "the largest shieldstun on each target this frame" in a local variable of `step()`, like the largest knockback (§5). It is not state.
- A blocked hit stales the move, at 0.85 of its slot (§6.1).
- **Shield SDI** ([03] SURE). The shield hit sets T's `sdi_wait = 1` and `sdi_buf = 0`, as a body hit does. While frozen in that hitlag, T can SDI sideways only. Each nudge is × 66 / 100, and there is no 4-frame wait (§6.7).
- **The attacker's rebound.** On every step A is not frozen, `rebound` moves him (§4.6 C7), in any state, on the ground or in the air. After the move it slows toward 0 (never past it): by `traction * 110 / 100` on the ground (Ultimate's traction × 1.1), and by `shield_rebound_air_brake` in the air (unverified). A real hit on A, a ledge grab or a KO sets it to 0. A blocked hit's rebound is written in §5 step 6, after every target is applied, so the order the targets are applied in changes nothing. Ties still go by record order, so by player number (§13): A's rebound from two shields with equal shieldstun is the lower target's, T keeps the push of the lower attacker on a tie, and when two attackers' records empty one shield, the one before the break gives a rebound and the breaking one none.

**Holding and regrowth.** On every step that is not frozen (§4.6 C2), before the state's own logic:

```
if state is SHIELD or SHIELD_STUN:
    shield_wait = shield_regen_delay
else:
    guard_hits = 0
    if shield_wait > 0:
        shield_wait -= 1
    if shield_wait == 0 and state is not SHIELD_BREAK, BREAK_DOWN or DIZZY:
        shield_hp = mini(shield_hp + shield_regen, shield_max)
```

This runs before the state logic, so on the step the shield is let go it still sees SHIELD. The drop's `state_frame` 0 to 9 regrow nothing; regrowth starts on its `state_frame` 10.

In SHIELD's own logic, on every step that is not frozen and on which it stays in SHIELD (also its first): `shield_hp -= shield_drain`, then the break test. There is no drain in SHIELD_STUN (unverified). A full shield held untouched breaks on its 334th frame (`state_frame` 333).

**Shield break**, from a hit or from holding: `shield_hp = shield_reset`, `kb_speed = 0`, `rebound = 0`, `stun = 0`, `ground = −1`, `vx = 0`, `vy = −shield_break_pop`, enter SHIELD_BREAK. No damage. A `shield_break` event is added, and no `shield_hit` event for that hit. Other records against him later on the same frame do nothing (§5); records applied before the break stay. A break from holding starts its flight on the same step, so its SHIELD_BREAK is one frame shorter than after a hit. Then comes Ultimate's chain (the chain is SURE; the lengths in step 2 are not):

1. **SHIELD_BREAK**: straight up, then down. Gravity only (the fall speed is capped as usual), no drift, no fast fall, no control, no ledge grab. Intangible on `state_frame` 0 to 299. With `shield_break_pop` 1474 the flight lasts 59 frames. Landing: BREAK_DOWN, `vx = 0`.
2. **BREAK_DOWN**: the 25-frame knockdown (`DOWN_BOUND`), then the stand-up of `break_stand_frames` (31). The knockdown part can be hit; the stand-up is intangible (both unverified). Then DIZZY.
3. **DIZZY**: here `stun` is in **tenths** of a frame. On entry `stun = maxi(dizzy_frames * 10 - percent / 100, 0)`: 400 − % frames, with no minimum. If that is 0 (400 % or more), DIZZY_END at once. On each later step that is not frozen: `stun -= 10`, minus 54 for each of Attack, Special, Jump, Shield and Grab pressed new this frame, minus 30 if either stick axis left neutral or changed side this frame (`x_age == 1 or y_age == 1`). When `stun <= 0`: DIZZY_END, on that step. So at 50.0 % with no mashing, DIZZY lasts 350 frames. A real hit ends DIZZY (HITSTUN). Sliding off an edge ends it (AIR).
4. **DIZZY_END**: 33 frames, no control. It can be hit. Then IDLE.

The shield stays at `shield_reset` (37.5) from the break until DIZZY ends, because nothing regrows in SHIELD_BREAK, BREAK_DOWN and DIZZY. So it is 37.5 when the stun ends, as in Ultimate. At 0 % with no mashing, the chain takes 63 + 56 + 400 + 33 = 552 frames from the break to the first free frame.

**Dodges.** `n` = `dodge_stale` (0 to 5) as it is when the dodge starts. It does not change until the dodge ends.

| Dodge | Frames at n = 0 | Slower per level | Intangible at n = 0 | Intangible at n = 5 |
|---|---|---|---|---|
| ROLL_F | 29 | 6 % | 4 to 15 | 8 to 14 |
| ROLL_B | 34 | 10 % | 5 to 16 | 9 to 14 |
| SPOT_DODGE | 25 | 6 % | 3 to 17 | 6 to 17 |
| AIR_DODGE, neutral (`dodged` 1) | `airdodge_frames` (47) | 0 | 3 to 29 | 6 to 27 |
| AIR_DODGE, with a direction (`dodged` 2) | by direction (below) | 0 | 3 to 21 | 6 to 20 |

```
frames = (base * (100 + rate * n) + 99) / 100      # rounded up: a fully stale forward roll is 38
first  = first0 + (first5 - first0) * n / 5
count  = (count0 * (5 - n) + count5 * n) / 5     # count0 = last0 - first0 + 1, count5 = last5 - first5 + 1
last   = first + count - 1
intangible while first - 1 <= state_frame <= last - 1
```

These are Ultimate's values (Mario's, which are also the cast's usual ones for rolls and the spot dodge). Fully stale they give Ultimate's 38, 51 and 33 frames. Between them Ultimate moves the first frame and the count of frames evenly and rounds each down (research 03: this gives all 15 of Lucario's measured rows).

- **Staling.** Starting a dodge: `dodge_tick = 0`, `dodge_rest = 0`. Leaving a dodge state by any route (`_enter()` does it, so a hit, a landing and a ledge grab all count): `dodge_stale = mini(dodge_stale + 1, 5)`, `dodge_rest = 60`. On every step that is not frozen (§4.6 C1), while `dodge_stale > 0` or the fighter is in ROLL_F, ROLL_B, SPOT_DODGE or AIR_DODGE: `dodge_tick += 1`, and when it reaches 120 it goes back to 0 and `dodge_stale` drops by 1 (never below 0); then, if `dodge_rest > 0`, it counts down, and when it reaches 0 `dodge_stale` drops by 1 (never below 0). So the 120 frames count from every dodge's start, also one started at level 0. (Ultimate: one level back every 120 frames counted from the start of the last dodge, and one more 60 frames after that dodge ended; [03] SURE.) Ledge rolls do not count. Every dodge is shorter than 120 frames, so the level cannot change during one.
- **Rolls.** `d = roll_distance * 256`. After `t` frames a roll has gone `eased(t, a, b, d)`: `d * 2 * t / (a + b)` while `t <= a` (steady), `d * (2 * t * (b - a) - (t - a) * (t - a)) / ((a + b) * (b - a))` while `a < t < b` (slowing evenly), and `d` from `b`. `vx = dir * (eased(state_frame + 1) - eased(state_frame))`. ROLL_F: `a = 0`, `b = frames`: fastest at once (1145 sub-pixels on `state_frame` 0, about twice its average), 57 % of the way by frame 10, 77 % by 15, 90 % by 20, 98 % by 25 (Ultimate: 60 %, 72 to 81 %, 88 to 93 %, 97 to 98 %, its peak about twice its average). ROLL_B: `a = frames / 2`, `b = frames * 3 / 4`: steady (about 805 a frame) to frame 17, then slowing to a stop by frame 25; 48 % by frame 10, 76 % by 16, 93 % by 20 (Ultimate: 47 %, 78 %, 92 %). Research 03 gives these shapes as LIKELY and each frame's speed to about 20 %. A stale roll stretches the same curve over its longer length. A getup roll moves evenly in its first two thirds: `a = b = frames * 2 / 3`. ROLL_F: `dir` is the facing at the start, and the facing turns around when it ends. ROLL_B: `dir = −facing`. A roll stops at an edge.
- **Spot dodge.** From its frame 21 (`state_frame` 20; when stale, `(20 * (100 + 6 * n) + 99) / 100`), an Attack or Smash press starts a ground attack by the rules of §2.3, except `dash_attack`. That ends the dodge.
- **Out of shieldstun** (after 10 blocked hits): the roll or spot dodge also sets `invuln = first − 1`, so it is intangible from its first frame.
- **Neutral air dodge.** Keeps `vx` and `vy`, and a fast fall or a full hop's boost already running. Normal gravity. No drift and no air friction to `state_frame` 18; from 19 (Ultimate's frame 20) drift and air friction as in AIR (research 03, LIKELY). No new fast fall, no ledge grab. Landing lag `airdodge_land_lag`.
- **Air dodge with a direction.**
  - Direction: `kb_angle = Fixed.iatan2(-_sy, _sx)`, in hundredths of a degree (§6.4).
  - Length. `el` is the angle above (+) or below (−) the horizontal: `kb_angle` up to 9000, `18000 − kb_angle` up to 27000, `kb_angle − 36000` above 27000. Then:
    ```
    el >= 0:  frames = airdodge_dir_frames + (airdodge_up_frames - airdodge_dir_frames) * el / 9000
    el < 0:   frames = airdodge_dir_frames + (airdodge_down_frames - airdodge_dir_frames) * (-el) / 9000
    ```
    That gives 79 sideways, 91 at 45° up, 103 straight up, 72 at 45° down and 64 straight down. (Cloud's are 94 and 72 at the diagonals. That it blends is LIKELY; the shape of its blend is unverified.)
  - At the start: `vx = 0`, `vy = 0`, `fast_fall = 0`, `boost = 0`, `kb_speed = 0`.
  - `state_frame` 0 to 3, the pull, a short move the opposite way: `p = airdodge_pull * 256`, `q = eased(state_frame + 1, 0, 4, p) - eased(state_frame, 0, 4, p)` (the rolls' `eased`: 1680, 1200, 720 and 240 sub-pixels), `vx = -q * icos(kb_angle) / 10000`, `vy = q * isin(kb_angle) / 10000`.
  - `state_frame` 4: `vx = 0`, `vy = 0`, `kb_speed = airdodge_speed * (15 - n) / 15`. The launch step moves him along `kb_angle` (§4.6 C6 and C7). After each move, in place of `launch_decay` (§4.6 C8): `kb_speed -= airdodge_brake * (15 - n) / 15`, and if that leaves it under `e = airdodge_end_speed * (15 - n) / 15`, the slide hands on: `kb_speed = 0`, `vx = e * icos(kb_angle) / 10000`, `vy = -e * isin(kb_angle) / 10000`. Fresh, the slide moves 2249, 2009, 1769, 1529, 1289, 1049 and 809 sub-pixels, 10 703 in all (Ultimate's 20 u), and hands on 696 (1.3 u) after `state_frame` 10. Fully stale it is ×2/3 of that, at 2.8 u a frame, as in Ultimate, and hands on 464.
  - No gravity while `state_frame < 4` or `kb_speed > 0`. After the hand-on, normal gravity on the `vy` he carries; to `state_frame` 23 the stick does nothing and only air friction slows `vx` (`air_friction` a frame, above `air_speed` too); from 24 he drifts as in AIR (`_drift()`). No fast fall until the dodge ends. Sideways that is 26.8 px out when the slide ends and 167 px out on his first free step; straight up, 43.7 px up on `state_frame` 23; straight down, `fall_max` from `state_frame` 14 (Ultimate's model on our air physics, research 03: about 164 px, 43 px around frame 25, the fall speed by frame 16).
  - It can grab a ledge from `state_frame` 24 (Ultimate's frame 25, LIKELY) to its end.
  - Landing lag: `airdodge_dir_land_lag + (airdodge_dir_land_lag_max - airdodge_dir_land_lag) * (frames - state_frame) / frames`. That is 20 when landing at once and 10 at the end (the blend is unverified).
  - The waveland. On landing, before `kb_speed` is cleared: `vx = clampi((vx + kb_speed * icos(kb_angle) / 10000) * 85 / 100, -1071, 1071)` (Ultimate: × 0.85, at most 2.0 u a frame). Then traction slows it, and it stops at the edge. It counts for any landing before the dodge ends, so one after the hand-on slides on what he carried: sideways from 50 px over the stage, `vx` 493 and a 7.7 px slide (whether Ultimate's does after the hand-on is unverified).

**Lying** (KNOCKDOWN and DOWN_DAMAGE). This is Ultimate's missed tech (research 05), with its getup options. A Shield press up to 11 frames before the floor techs instead (`Fighter.TECH_WINDOW`).
- **Landing in TUMBLE** with no floor bounce (§6.3): KNOCKDOWN, `vx = 0`, `stun = down_frames` (the down timer), `locks = 0`. The first 25 frames (`DOWN_BOUND`) are the bound; after them he lies.
- **KNOCKDOWN**, on every step that is not frozen: from `state_frame` 26, `stun -= 1` (Ultimate's timer runs after the bound). From `state_frame` 25 (`DOWN_BOUND`, Ultimate's frame 26) a getup option starts on this step if one is waiting; otherwise at `stun` 0 or less, GETUP on this step, unless a Smash press is new on this step: it holds the options a step (rule 1), so the getup attack comes on the next (`state_frame` 246 at the latest). So he gets up by himself `down_frames` (220) frames after the bound: `state_frame` 245, 245 frames after the landing. He can be hit the whole time he lies.
- **The getup options**, read every step from `state_frame` 25, first that fits (Ultimate's options, [05] SURE; their order LIKELY):
  1. An Attack, Special or Smash press (from the buffer, §4.5): ATTACK with `getup_attack`, facing kept, `invuln = GETUP_ATTACK_INVULN` (25: intangible on `state_frame` 0 to 24). Its hitboxes are §3.2's: behind him on 18 and 19, in front on 23 and 24 (Mario face up hits on Ultimate's 19 to 20 and 24 to 25). Kind `getup`: ground, shieldstun ×1, stales as its own move (Ultimate gives the getup attacks their own attack-log ids, LIKELY). A Smash press waits from the step after it (§4.5), so on the step it is new nothing starts: its push does not roll first. Keyboard 1's RMB with A or D on one step is the getup attack a step later, as a pad's right stick is (the play check found it rolled, and a held RMB then gave a forward smash as the roll ended). That hold is our rule, from the owner's play check: what Ultimate's right stick does while lying is UNSURE ([01] says it takes over the left stick for a frame before its smash, which with [05]'s order would be a roll). A or D a step or two before RMB rolls (rule 2), and the roll uses that Smash press up (`GETUP_ROLL_SMASH_FRAMES`, our rule, §1.3): no forward smash comes out as the roll ends, however long RMB is held. A Smash press later in the roll waits as any press does (§4.5).
  2. The stick sideways past 25 (`GETUP_STICK`, Ultimate's 0.2, as `turn_stick_x`), held or new (it spends both axes' flicks, §4.5, so one push gives one roll and no dodge after it: down and forward with Shield held ends the roll in a shield, not a spot dodge; and a Smash press new on its `state_frame` 0 to 2 is used up, rule 1): GETUP_ROLL_F if it points the way he faces, else GETUP_ROLL_B. `invuln` 21 forward (0 to 20) or 22 back (0 to 21). 35 frames (`GETUP_ROLL_FRAMES`); he moves `roll_distance` evenly in its first two thirds (§6.6, Rolls), and stops at an edge. He keeps his facing (Mario's getup rolls end facing the way he lay; ours too, unverified for the sword fighters).
  3. The stick up past 25: GETUP (as by itself).
  Shield, Jump, Grab, Taunt, the stick down and pushes under 25 do nothing. Shield: vanilla Ultimate has no shield getup (LIKELY: its lying checks read no guard input, and a popular mod adds one); [05] was wrong to list it. Grab: UNSURE, Ultimate's grab button may count as Attack there. A press made during the bound waits in the buffer (9 frames) and comes out on `state_frame` 25; a stick held through the bound rolls on 25, unless a Smash press is new on 25 (the getup attack on 26, rule 1).
- **A real hit on a lying fighter** is first worked out as on a standing fighter (§6.2, §6.3, with `ground >= 0`). Then:
  1. If §6.3 turned a flat angle into 3200 (14800 when mirrored: a hitbox angle of 0 with KB 120000 or more on a fighter on the ground), it is a normal hit: he is launched.
  2. Otherwise, if the hit **locks** and `locks < 2`. It locks when its world angle is 0 or 18000, or from 23000 to 31000 when it does not tumble (§6.5: `hitstun + 1 < tumble_frames`, as in §6.3). Then: DOWN_DAMAGE, `state_frame` 0, `locks += 1`. Damage, hitlag and the event are as for any hit. `stun` (the down timer) is **not** changed. The launch keeps only its sideways part: `c = kb_speed * icos(kb_angle) / 10000`, `kb_speed = mini(absi(c), 4445)` (the slide cap of §6.3), `kb_angle = 0 if c > 0 else 18000` (at `c` = 0 the speed is 0 and the angle is never read), and `kb_from` = the attacker's number + 1, as a new launch sets it (so stacking, §5, compares with the locker). Traction slows it (§4.6 C8). He stays on the ground. No DI.
  3. Otherwise it is a normal hit (§5). A flat weak hit after two locks gives a slide in HITSTUN: he is up at once, flinching.
- **DOWN_DAMAGE** lasts `lock_frames` (unverified). The down timer counts in it too: `stun = maxi(stun - 1, 0)` on every step that is not frozen. At its end: GETUP if `stun` is 0, otherwise KNOCKDOWN with `state_frame = 25` (lying, so every getup option is open at once: that same step reads them, §4.1; the full audit's DEFENCE-5). Sliding off an edge in it gives TUMBLE with `stun = 0`.
- **GETUP** lasts `getup_frames` (29). Intangible on `state_frame` 0 to `getup_invuln` − 1 (0 to 21). Its last 7 frames can be hit, as in Ultimate. Then IDLE.
- Sources and confidence: the 25-frame bound and the 220-frame timer are SURE; that the timer starts after the bound is LIKELY (SmashWiki measures 245 frames lying in all). Which hits lock is LIKELY (SSBU-Calculator and SmashWiki). The sources describe locks during the bound; that a hit while lying locks too is our reading (unverified). The limit of two locks is SURE. No forced getup after a lock is SURE. The getup's 29 frames and 22 intangible frames are SURE. The options (their order is LIKELY, [05]), the getup roll's 35 frames and its intangibility, and the getup attack's 45 frames, hit frames, damage, angle, knockback and intangibility are Mario face up, SURE ([05]); the getup attack's two capsules are Mario's (bone `top`, Z −12 to −4 behind and 12 to 4 in front, Y 5, size 5) at 2.092 px a unit (LIKELY). The timer starting after the bound is LIKELY (SmashWiki: 245 frames lying in all, bound included). Ultimate probably keeps a braked slide when he lands lying (the amount is unknown); ours stops dead (`vx = 0`), unverified. The getup roll's distance is unknown (its animation moves him); `roll_distance` stands in.

### 6.7 DI, LSI and SDI

All three read the hit fighter's stick. None of them uses up `x_age` or `y_age` (§2.3). Each axis is read as in C's model ([02] LIKELY):

```
axis(v) = 0 if absi(v) < 24;  1000 * signi(v) if absi(v) > 120;  else v * 1000 / 120
X = axis(sx);  Y = axis(-sy)                         # thousandths; up is +
```

**DI** [02] SURE. Tumble only, once, on the last frozen step (§4.6 B.4).

```
cross    = (Y * icos(kb_angle) - X * isin(kb_angle)) / 10000
cross    = clampi(cross, -1000, 1000)
kb_angle = posmod(kb_angle + di_max * cross / 1000, 36000)      # di_max 974 = 9.74°
```

The stick at a right angle to the launch bends it the full 9.74°; along the launch it does nothing. The clamp is for a keyboard's corners, which reach further than a real stick can. Left and right mirror exactly: for the mirrored launch `18000 − a` and the mirrored stick `−sx`, `cross` is exactly the negative.

**LSI** [02] SURE. Tumble only, right after DI, with the same stick. Not when `kb_angle` (after DI) is 6500 to 11500 or 24500 to 29500.

```
Y > 0:  kb_speed = kb_speed * (1000 + 95 * Y / 1000) / 1000      # up to × 1.095
Y < 0:  kb_speed = kb_speed * (1000 - 80 * (0 - Y) / 1000) / 1000  # down to × 0.92
```

**SDI** [02] SURE for 2 u per push and the 4 frames, LIKELY for the 0.7 line; from the second frozen frame ([02], smash_ultimate.md, SmashWiki). On frozen steps with `sdi_wait >= 0` (§4.6 B.3). A hit sets `sdi_wait = 1` and `sdi_buf = 0` on its victim, on his body or his shield (§6.6); an attacker's freeze and a bounce hold set `sdi_wait = −1`.

1. A **push** is this step's raw stick (before the dead zone) at 89 or more (`sx * sx + sy * sy >= 7921`, the 0.7 line) when, against the previous step's stick (`prev_input`), it has just crossed that line from inside, or either axis now points a way it did not point before. An axis points a way when, after the dead zone, it is 24 or more from the centre (right or left, up or down); 0 is no way. So rolling the stick along the rim from straight right to down-right is a push (y now points down), and from down-right back to straight right is not (SmashWiki: a new direction on either axis counts, a diagonal back to a straight line does not). On a push: `sdi_buf = input`.
2. If `sdi_wait > 0`: `sdi_wait -= 1`. Else, if `sdi_buf != 0`: move by the push in `sdi_buf`, then `sdi_buf = 0`, and `sdi_wait = 3`, or `sdi_wait = 0` in SHIELD_STUN (shield SDI has no wait, [03] SURE).

So the first push can act on the second frozen step and the next one 4 steps later, and a push made while waiting acts when the wait ends (the latest push wins). In shieldstun every push after the first frozen step acts on its own step. `sdi_buf` holds a whole input, which is never 0 (§8.7: the stick bytes are offset by 128).

The move is always 2 u, in the stick's direction: `X = axis(InputFrame.stick_x(sdi_buf))`, `Y = axis(InputFrame.stick_y(sdi_buf))` (screen y, down is +). `L = isqrt(X * X + Y * Y)` (never 0 on a push), `X = X * 1000 / L`, `Y = Y * 1000 / L`. Then `dx = 1071 * X / 1000`, `dy = 1071 * Y / 1000` (1071 = 2 u, [02] SURE: the distance does not grow with the stick).
- On the ground (`ground >= 0`): `dy = 0`; `x += dx`, then the edge classes of §4.7.5 (in HITSTUN he goes off the edge, as a slide does; in SHIELD_STUN he stops on it).
- In the air: `x += dx`, `y += dy`. If that crossed a floor or platform top going down (`stage.landing`), `y` = its top and he stays in the air. Then the push out of the main platform, which here does not touch `kb_speed`. SDI never moves anyone through the stage.
- Shield SDI (§6.6): in SHIELD_STUN, `dy = 0` and `dx = dx * 66 / 100` (706 for a straight push), and no wait (rule 2).

A hit's SDI distance is × its hitbox's `sdi` / 100 (default 1; decision 74); shield SDI is always × 1. Ultimate's × 1.15 after every 5 hits in a row, come with multi-hit moves (§1.2).

**ASDI** [02] SURE: Ultimate gives it only to electric, paralyze, crumple and autoshift hits and to projectiles with no hitlag. Wave 1 has none of them, so no hit has it.

### 6.8 Worked examples (tests assert these)

All are from the integer model. Two fighters unless said, default tuning, no charge, the move fresh (not in the attacker's queue), the attacker at 0 % and facing right, the victim of weight 100.

**Example 1: forward smash sweetspot on a 60 % fighter.** Hitbox: damage 150, angle 361, bkb 30, kbg 58, hitlag 100, `flip` forward. The victim stands. Stick neutral. Worked at `gravity` 47 and `fall_max` 846, their values before the owner's "less floaty" (§1.3); the tests of Example 1 set them.

| Step | Sum | Result |
|---|---|---|
| B, S, D | 150 × 100; fresh; 15 000 × 105 000 / 100 000 | 15 000, 105 000, **15 750** (15.75 %) |
| % shown after | 60 000 + 15 750 × 12 / 10 | 78 900 (78.9 %) |
| P, d | 60 000 + 15 750; 15 000 × 1 015 000 / 1 000 000 | 75 750, 15 225 |
| inner | 75 750 × 17 225 × 14 / 200 000 | 91 335 |
| KB | (91 335 + 18 000) × 58 / 100 + 30 000 (rage 1.0) | **93 414** (93.4) |
| Angle | on the ground, KB ≥ 88 000 | **3800** |
| Speed | 93 414 × 16 067 / 1 000 000 | **1500** |
| Hitstun | 93 414 × 400 / 1 000 000 = 37; 37 − 1 | 36, so TUMBLE |
| Speed-up | F = 37: rates 1700, 1588, 1484, 1386, 1295, 1210, 1131, 1057, 1000 | hitstun **34** |
| Hitlag | (15 750 × 65 + 600 000) × 100 × 100 / 10⁹ = 16.2 | **16**, both fighters |
| Launch start | lx = 1500 × 7880 / 10 000 = 1182; ly = 1500 × 6157 / 10 000 = 923, + 34 (boost) = 957 | `kb_speed` isqrt(1182² + 957²) = **1520**, `kb_angle` iatan2(957, 1182) = **3899** |
| First moving frame | r = 1700; vy = 47 × 1700 / 1000 = 79; ldx = 1520 × 7772 / 10 000 = 1181; ldy = 1520 × 6291 / 10 000 = 956 | x **+2007**, y **−1490**; `kb_speed` 1520 − 45 = 1475 |
| After 3 moving frames | rates 1700, 1588, 1484 | x **+5477**, y **−3726**, `kb_speed` **1393** |

With the stick straight up on the last frozen frame: DI `cross = 1000 × 7880 / 10 000 = 788`, bend `974 × 788 / 1000 = 767`, angle **4567**. LSI (stick up, outside both bands): `1500 × 1095 / 1000` = **1642**. Boost: lx = 1642 × 6987 / 10 000 = 1147, ly = 1642 × 7152 / 10 000 = 1174, + 34 = 1208, so `kb_speed` **1665** and `kb_angle` **4648**.

**Example 2: a weak Sakurai hit that slides.** Hitbox: damage 25, angle 361, bkb 25, kbg 20 (built in the test, §3.2). Victim at 0 %, standing.

| Step | Sum | Result |
|---|---|---|
| D; % shown | 2500 × 105 000 / 100 000; × 12 / 10 | 2625; 3150 (3.15 %) |
| P, d | 2625; 2500 × 1 015 000 / 1 000 000 | 2625, 2537 |
| inner | 2625 × 4537 × 14 / 200 000 | 833 |
| KB | (833 + 18 000) × 20 / 100 + 25 000 | **28 766** |
| Angle | on the ground, KB ≤ 60 000 | **0**: he slides, stays on the ground |
| Speed | 28 766 × 16 067 / 1 000 000 | **462** |
| Hitstun | 11 − 1 | **10**, so HITSTUN |
| Hitlag | (2625 × 65 + 600 000) × 10⁴ / 10⁹ = 7.7 | **7** |
| Slide | 462 + 407 + 352 + 297 + 242 + 187 + 132 + 77 + 22, slowing by traction 55 (9 frames) | x **+2178** sub-pixels (8.5 px), then still |

**Example 3: the same forward smash on a full shield.** D = **15 750** (no ×1.2 on a shield). Shield damage `15 750 × 119 / 100` = **18 742**, so `shield_hp` 50 000 → **31 258**. A smash, so t = 725: `s = 15 750 × 800 × 725 / 10⁶` = **9135**. Shieldstun `(9135 + 2000) / 1000` = **11**. Push `(9135 + 3000) × 48 / 1000` = **582**: T's `vx`, away from A, then traction. Hitlag `(15 750 × 65 + 600 000) × 100 × 67 / 10⁹ = 10.9`, so **10**, both fighters. A's rebound `15 750 × 214 / 10 000 + 13` = **350**, slowed 60 a step on the ground (§6.6).

**Example 4: up smash sweetspot at 100 %.** Damage 130, angle 88, bkb 40, kbg 80, `flip` by position, the victim to the right (`usmash` id 0 as shipped). B 13 000, D **13 650**, P 113 650, d 13 195. inner `113 650 × 15 195 × 14 / 200 000` = 120 883. KB `(120 883 + 18 000) × 80 / 100 + 40 000` = **151 106**. Angle **8800**. Speed **2427**. Hitstun 59, TUMBLE, after the speed-up **42**. Hitlag **14**. The launch start changes nothing (8800 is a vertical launch: no boost). On its hitstun steps gravity is **40** and the fall cap **964**. First moving step: rate 4000, `vy` 160, x **+336**, y **−9060**.

**Example 5: the modifiers.** The same `fsmash` hitbox, used a second time (slot 0 holds `fsmash`), by an attacker at 100.0 %, on a crouching victim at 60.0 %, in a match of four.

| Step | Sum | Result |
|---|---|---|
| S | 100 000 − 9000 | 91 000 |
| D; % shown | 15 000 × 91 000 / 100 000; no ×1.2 with four | **13 650**; 13 650 |
| d, P | 15 000 × 973 000 / 1 000 000; 60 000 + 13 650 | 14 595, 73 650 |
| KB before r | inner 85 555; (85 555 + 18 000) × 58 / 100 + 30 000 | 90 061 |
| Crouch, rage | × 85 / 100 = 76 551; rage 100 000 + 65 000 × 10 000 / 115 000 = 105 652 | KB **80 877** |
| Angle | on the ground: (80 877 − 60 000) × 3800 / 28 000 | **2833**: he lifts off |
| Hitstun | 32 − 1 = 31; 32 ≥ 32 | TUMBLE; the speed-up leaves **31** (rates 1200, 1135, 1074, 1017, 1000) |
| Hitlag | 14 (cap 20 for him); 4 fighters: 14 × 19 448 / 20 000 = 13; crouch: × 67 / 100 | **8** for both (13 without the crouch) |

---

## 7. New state fields

Append to `Fighter.FIELDS`, in this order, after `prev_input`. All are integers. There are 31.

| Field | Start | Holds |
|---|---|---|
| `percent` | 0 | Damage in **thousandths** of a %. 0 to 999000 |
| `move` | −1 | The id of the move in ATTACK or AIR_ATTACK (§8.3). −1 otherwise. `_enter()` sets −1 for every other state |
| `charge` | 0 | Frames this smash has charged, 0 to `charge_max` + `charge_hold`. The damage uses `mini(charge, charge_max)` (§6.1). Kept until the move ends |
| `hit_mask` | 0 | One bit per player this move has already hit, and `Fighter.QUEUED` (bit 30): this use is in the stale queue (§5 step 7). 0 when a move starts (also `jab2`, `jab3`) |
| `hitlag` | 0 | Frozen frames left |
| `stun` | 0 | Frames left of hitstun (HITSTUN, TUMBLE) or shieldstun (SHIELD_STUN). In DIZZY and STUCK, tenths of a frame left. In KNOCKDOWN and DOWN_DAMAGE, frames left on the down timer |
| `stuck_wait` | 0 | Frames until he can be driven into the floor again (STUCK) |
| `kb_speed` | 0 | Launch speed along `kb_angle`. Also the slide of a directional air dodge |
| `kb_angle` | 0 | Launch direction, world, in **hundredths of a degree**, 0 to 35999 |
| `shield_hp` | 50000 | Shield strength in thousandths |
| `dodged` | 0 | 0 = no air dodge used. 1 = a plain air dodge, 2 = one with a direction. Kept until landing, a ledge grab or being hit. In AIR_DODGE it says which kind is running |
| `land_lag` | 2 | How long the current LANDING lasts |
| `guard_hits` | 0 | Hits blocked in a row since the shield last went down, 0 to 10 (§6.6). Each blocked record counts |
| `shield_wait` | 0 | Frames left before the shield starts to regrow |
| `rebound` | 0 | The attacker's shield pushback, sub-pixels per frame, signed. It moves him in any state until it is 0 |
| `tilt_x` | 0 | The bubble's offset from the body's middle, sub-pixels |
| `tilt_y` | 0 | |
| `dodge_stale` | 0 | Dodge staling level, 0 to 5 |
| `dodge_tick` | 0 | Frames since the last dodge started, 0 to 119. Counts while `dodge_stale > 0` or a dodge is running (§6.6) |
| `dodge_rest` | 0 | Frames left until the rest after a dodge takes one more level off |
| `locks` | 0 | Locks since this knockdown began, 0 to 2 |
| `kb_from` | 0 | Who launched him: the attacker's player number + 1. 0 = not a hit's launch. For stacking (§5) |
| `launched` | 0 | 1 once this launch has started (§6.3); 0 from a new launch until then. A later freeze does not start it again (§4.6 B.4) |
| `fly_f0` | 0 | The tumble's F (its hitstun + 1), for the speed-up (§6.5) |
| `fly_f` | 0 | The speed-up's progress, in thousandths of a frame. 0 = no speed-up running |
| `sdi_wait` | −1 | SDI: frozen steps to wait before the next push. −1 = no SDI in this freeze (§6.7) |
| `sdi_buf` | 0 | SDI: the whole input of the waiting push. 0 = none |
| `short_hop` | 0 | 1 from a short hop's take-off until he lands, is hit, grabs a ledge or jumps in the air (the air jump: unverified). His aerials deal ×0.85 (§6.1) |
| `stale` | 0 | His stale queue: 9 slots of 7 bits, slot 0 (newest) in bits 0 to 6. In each slot, bits 0 to 5 = move id + 1 (0 = empty; the pummel and the throws follow his last move) and bit 6 = the entry came from a shield hit |
| `smash_dir` | 0 | Direction of the last Smash press: 0 none (forward), 1 up, 2 down, 3 left, 4 right (`InputFrame.C_*`). Set on the frame of a Smash press, and on every later frame `SMASH` is still held with a direction. 5 to 8: the same directions + `TILT_AIM` (4), from the Tilt or Special stick; an Attack press with no direction clears those |
| `flicks` | 0xFFFFF | The waiting dodge and dash flicks: five 4-bit ages, dodge left (bits 0 to 3), right (4 to 7) and down (8 to 11), dash left (12 to 15) and right (16 to 19), `NO_PRESS` = none (§4.5) |
| `slow_vy` | 0 | His `vy` as the last fast fall began (§4.7.6) |
| `resting` | 0 | Frames until his specials with a `rest` are his again (the Medjay's fist: 40 after its end, ground and air together) |
| `top_fall` | 0 | Frames in a row the fighter has fallen at `fall_max` or faster (a fast fall counts). 0 on the ground, on a ledge and after a hit. Decides a heavy landing (§4.7.7) |
| `invincibility` | 0 | Frames left of respawn invincibility: hits connect but do nothing (§4.7.9, §5). Counts down like `invuln`, stands still while frozen |

- `spawn()` resets all 31 to the start values (`shield_hp` to `shield_max`, `land_lag` to `landing_frames`, `sdi_wait` to −1, `flicks` to `FLICKS_EMPTY`). So a KO clears the %, the freeze, the launch and the stale queue, as in Ultimate. A test that wants a damaged fighter sets `percent` after `spawn()`.
- `spawn()` also clears `ledge_cooldown`, `ledge_drop` and the button `buffer` (the Fable audit's L6). The stick's ages, `prev_input` and `facing` stay: the ages and `prev_input` follow the hand, so a button or stick held through the KO is no new press.
- One movement field was added after the 31: `ledge_drop` (start 0, after `ledge_cooldown` in `FIELDS`), the frames left of a ledge drop's harder fast-fall flick (§4.7.6).
- The declared defaults are literals (`var shield_hp := 50000`, `var land_lag := 2`, `var sdi_wait := -1`, `var flicks := 0xFFFFF`); `spawn()` then sets them from the tuning.
- `stun`, `charge`, `hit_mask`, `kb_angle`, `kb_from`, `fly_f0`, `sdi_buf`, `tilt_x`, `tilt_y`, `locks` and `guard_hits` may hold an old value while they mean nothing (for example `stun` after sliding off an edge while dizzy, or `hit_mask` after a trade). That is allowed: they are saved, so both peers hold the same old value, and every state that reads one sets it on entry (`tilt_x` and `tilt_y` on each SHIELD step, `locks` on entering KNOCKDOWN, `guard_hits` in §4.6 C2). `fly_f` is not one of them: it is set to 0 when a TUMBLE lands.
- Anything else that sets `kb_speed` (a directional air dodge) sets `kb_from = 0`, so stacking never compares a hit with an air dodge's slide.
- A push onto the stale queue: `stale = ((stale << 6) | entry) & ((1 << 54) - 1)`. Slot i: `(stale >> (6 * i)) & 63`. This is bit work, not division (§13).
- The smash charge: while in ATTACK with a `charge` frame C, if `state_frame` has just become C + 1, Attack or Smash is held and `charge < charge_max + charge_hold`: set `state_frame = C` and `charge += 1`. So an uncharged smash shows frame C once.
- Scratch, not saved (§4.6): `_x0`, `_y0`, `_f0`, `_move0`, `_facing0` (the sweep), `_stunned`, `_landed_now`, `_bounce`. `_init()` and `load_state()` set `_move0 = −1`, so the view's overlay draws no sweep until the next step.
- `Sim.save_state()` needs no change: it writes `FIELDS`. It stores 64-bit integers (`PackedInt64Array`) and `checksum()` hashes both halves, so the 54 bits of `stale` are safe.
- `Sim.events`, `Sim.tuning` and `Sim.moves` are **not** saved. Tuning and moves are settings, like the stage. A saved state only means the same thing in a sim with the same tuning, moves and player count.
- `Sim.load_state()` also empties `events`.
- The Sim holds no other state: `frame`, `rng`, `stage`, `fighters`, `events`, `tuning`, `moves`, and nothing else. No caches, and no `static var` anywhere in `core/`.

---

## 8. What the view reads

The view only reads. It never writes to a fighter, and it calls nothing on the sim except what is listed here.

### 8.1 `Fighter`

| Name | Type | Meaning |
|---|---|---|
| `x`, `y`, `vx`, `vy`, `facing`, `state`, `state_frame`, `lives`, `ground`, `jumps_left` | int | As today |
| `percent` | int | **Thousandths** of a %. The HUD shows `percent / 1000` and one decimal, `(percent / 100) % 10`: "78.9%" |
| `move` | int | Move id or −1 |
| `charge`, `hitlag`, `stun`, `kb_speed`, `shield_hp`, `land_lag` | int | §7. The view reads `land_lag` for LANDING (§8.6) |
| `kb_angle` | int | Hundredths of a degree |
| `guard_hits`, `rebound`, `tilt_x`, `tilt_y`, `dodge_stale`, `locks`, `top_fall` | int | §7 |
| `invincibility` | int | Frames of respawn invincibility left. The view makes the fighter blink while it is above 0 (§8.6) |
| `intangible()` | bool | Exists; now also true in the safe frames of §4.2 and §6.6 |
| `invincible()` | bool | `invincibility > 0`. Hits connect on him and do nothing else (§5). The overlay draws him green |
| `shielding()` | bool | In SHIELD or SHIELD_STUN |
| `shield_circle()` | Vector3i | The bubble: centre x, centre y and radius in sub-pixels, world space (§6.6). Hit resolution uses this same function. Meaningful while `shielding()` |
| `attacking()` | bool | In ATTACK or AIR_ATTACK |
| `charging()` | bool | A smash is waiting on its charge frame right now: in ATTACK, the move has a `charge` frame, `state_frame` equals it and `charge > 0`. Worked out from saved fields only |
| `hurtboxes()` | Array[PackedInt32Array] | The drawn body's capsules (part 0), or `column()`: three capsules, in the order body, legs, head: `[ax, ay, bx, by, r, part, status]`, sub-pixels, world space. `part` 0 body, 1 legs, 2 head. `status` 0 normal, 1 invincible, 2 intangible. The posture follows the state (§5, Hurtboxes). Reads saved fields only |
| `Fighter.RESPAWN_GONE`, `Fighter.RESPAWN_WAIT` | const | 60 and 120: when the view shows the respawning fighter, and when the platform has arrived |
| `State` | enum | Old values unchanged; the 22 new ones after `OUT` (§4.2) |

### 8.2 `Sim`

| Name | Type | Meaning |
|---|---|---|
| `Sim.new(player_count := 4, seed_value := 1, lives := 2, tuning: Tuning = null, moves: Moves = null)` | | `null` tuning = the defaults in code. `null` moves, or moves with errors (`is_empty()`), = no moves: Attack and Smash presses do nothing at all, so the old tests see today's game. The game passes `tuning.lives` (3) |
| `tuning` | Tuning | The live object. The panel changes it between steps |
| `moves` | Moves | |
| `apply_tuning()` | void | Copies the blast zones into the stage. Call after changing one |
| `events` | Array[Dictionary] | This step's events, in order. Cleared at the start of each step. Not saved |
| `hitboxes(i: int)` | Array[PackedInt32Array] | Fighter i's hitboxes that are out now, in file order (lowest `id` first): `[ax, ay, bx, by, r, n]`, sub-pixels, world space. A capsule from its centre now (ax, ay) to (bx, by): its centre on the previous frame (the sweep), its second centre (stretched), or the same point (a circle). `n` = its index in `Move.hitboxes`. Empty if none. Hit resolution uses this same function (§5) |
| `winner()` | int | −1 = still fighting (always −1 with one fighter). 0 to 3 = the last fighter with Lives. −2 = the last fighters lost their last Lives on the same frame: a draw for now (Ultimate plays Sudden Death: wave 2). Worked out from the fighters' Lives, not stored. Once it is not −1 the match is over: `step()` only counts `frame` (§5 step 1), so it never changes again |
| `frame`, `stage`, `fighters`, `step()`, `save_state()`, `load_state()`, `checksum()` | | As today |

Events are for the view only. Nothing in `core/` reads `events` back: they are not saved, so a sim that read them would go wrong after a load.

Events. Positions are sub-pixels. `x`, `y` of a hit = the hitbox's centre now, clamped into the touched hurtbox's box (the touch point). For a `shield_hit`, `x` and `y` are the hitbox centre moved halfway toward the bubble's centre (a hint for the view).

| `type` | Other keys |
|---|---|
| `"hit"` | `attacker`, `target` (player numbers from 0), `x`, `y`, `part` (0 body, 1 legs, 2 head), `damage` (thousandths of a %: what was added to his %; 0 on an invincible target), `kb` (whole points, `KB / 1000`; 0 on an invincible target), `angle` (world, hundredths, at the hit, before DI and before the ground cases of §6.3: a grounded tumbling spike shows 27000, not its bounced 9000), `hitlag` (the victim's freeze for this record), `tumble` (bool: the target is in TUMBLE after this frame's hits, so a ground slide strong enough to tumble in the air says false), `move` (id), `n` (the hitbox's index in `Move.hitboxes`, as in `hitboxes()`), `tags` (PackedStringArray) |
| `"shield_hit"` | `attacker`, `target`, `x`, `y`, `damage` (thousandths), `hitlag` |
| `"shield_break"` | `target`, `x`, `y`: for a break by a hit, the touch point; for a break by holding, the centre of `shield_circle()` after that step |
| `"bounce"` | `player`, `x`, `y`, `surface` (0 floor, 1 wall, 2 ceiling). A tumbling fighter bounced off a surface (§6.3). The view draws a puff of dust, as Ultimate does |
| `"ko"` | `player`, `x`, `y`, `lives` (left) |

### 8.3 `Moves` (`core/moves.gd`)

```gdscript
class_name Moves
const PATH := "res://content/moves/short_sword.json"
const NAMES: PackedStringArray = ["jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack",
    "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair", "getup_attack"]   # the index is the move id
enum Kind { JAB, TILT, DASH, SMASH, AERIAL, GETUP }
enum Flip { F, B, POS }           # "F", "B", "POS" in the JSON

var list: Array[Move]             # 16 moves by id, or empty
var errors: PackedStringArray     # empty = good

static func from_file(path: String = PATH) -> Moves    # never crashes; problems go in errors
static func from_dict(data: Dictionary) -> Moves       # the parsed JSON; tests use this
static func id_of(move_name: String) -> int            # -1 if unknown
func is_empty() -> bool
func get_move(id: int) -> Move

class Move:
    var id: int; var name: String; var kind: int; var len: int; var iasa: int
    var charge: int             # -1 if none
    var next: int               # move id, -1 if none
    var next_from: int          # after this jab hit a fighter or a shield
    var next_from_whiff: int    # after a miss; equals next_from when the file has none
    var landing_lag: int; var autocancel_before: int; var autocancel_from: int
    var hitboxes: Array[Hitbox] # file order: by id, then by first
    var movement: Array[Vector3i]   # (from, to, vx)

class Hitbox:
    var id: int                     # 0 to 7; the lowest wins; repeats for a late hit
    var first: int; var last: int   # "from" and "to" in the JSON
    var x: int; var y: int; var r: int
    var x2: int; var y2: int        # the second centre of a stretched hitbox; equal to x, y if none
    var damage: int; var angle: int; var bkb: int; var kbg: int; var hitlag: int
    var flip: int                   # Flip
    var tags: PackedStringArray
```

The loader checks, and names the move and field in each error:
- all 16 names and no others; whole numbers;
- `0 ≤ from ≤ to < len`; last hitbox frame `< iasa ≤ len`; `angle` 0 to 359 or 361; `charge` before the first hitbox; aerials have the three landing fields;
- `next` is a known move and `next_from < iasa`; `next_from_whiff` only with `next`, and `next_from ≤ next_from_whiff < iasa`;
- every hitbox has an `id` from 0 to 7 and a `flip` of `"F"`, `"B"` or `"POS"`;
- the list is in `id` order, and by `from` within one `id`; two entries with the same `id` share no frame;
- `x2` and `y2` come together, and are not both equal to `x` and `y`.

If `errors` is not empty, `list` is empty.

It also keeps every number inside these limits, so no formula of §5 or §6 can overflow or divide by zero, whatever the owner types: `len` 1 to 300; `damage` 0 to 999; `bkb` 0 to 300; `kbg` 0 to 300; `hitlag` 0 to 300; `x`, `y`, `x2` and `y2` −200 to 200; `r` 1 to 100; `landing_lag` 1 to 60; `movement` `vx` −5000 to 5000.

A `Moves` object never changes after it is loaded. Several sims may share one.

### 8.4 `Tuning` (`core/tuning.gd`)

```gdscript
class_name Tuning
const PATH := "res://content/tuning.json"
const KEYS: Array[StringName]     # the 101 keys, in the table's order
var walk_speed: int = 618         # ... one int per key, default written as a literal
var errors: PackedStringArray

static func from_file(path: String = PATH) -> Tuning    # defaults for anything missing or wrong; problems in errors
func load_file(path: String = PATH) -> bool             # reads into THIS object; on any error changes nothing, returns false
func get_value(key: StringName) -> int
func set_value(key: StringName, value: int) -> void     # unknown key: ignored, with an error pushed
```

The loader reads `key`, `value`, `min` and `max` from each entry and keeps only the value; `min` and `max` are read to check it, and the rest of an entry is for the panel (§8.8). It reports an unknown key, a missing key, a fraction, or a value outside `min` to `max`.

Both loaders are the only place a JSON number is turned into an `int` (Godot 4.7 hands every JSON number over as a float, also `150`). That happens at load time, never during `step()`. Use this test for "a whole number"; it needs none of the words that `test_core_uses_no_floats` bans (§10):

```gdscript
static func _whole(v: Variant) -> bool:
    return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == int(v))
```

Then store `int(v)`. `set_value()` and the loader also keep the hard limits of §3.3.

### 8.5 `Combat` and `Fixed` (for tests and tools)

```gdscript
class_name Fixed          # core/fixed.gd
static func isin(cdeg: int) -> int          # hundredths of a degree in, ten-thousandths out (§6.4)
static func icos(cdeg: int) -> int
static func iatan2(y: int, x: int) -> int   # 0 to 35999; 0 when both are 0
static func isqrt(n: int) -> int            # n >= 0

class_name Combat         # core/combat.gd; every formula of §5 and §6, no state. % and damage in thousandths
static func charged(damage: int, charge: int, short_hop: bool, t: Tuning) -> int   # B: damage in tenths in
static func stale_factor(queue: int, move: int, skip_newest: bool) -> int         # S, hundred-thousandths
static func push_stale(queue: int, move: int, on_shield: bool) -> int
static func staled(b: int, s: int) -> int                                         # D = B * S / 100000
static func kb_damage(b: int, s: int) -> int                                      # d, §6.2
static func rage(attacker_percent: int) -> int                                    # hundred-thousandths
static func knockback(p: int, d: int, kbg: int, bkb: int, crouch: bool, rage: int, t: Tuning) -> int
static func sakurai(kb: int, grounded: bool) -> int
static func launch_angle(angle: int, kb: int, grounded: bool) -> int   # the JSON angle in: 361, the 0 rule, × 100
static func world_angle(angle: int, flip: int, facing: int, side: int) -> int
static func launch_speed(kb: int, t: Tuning) -> int
static func hitstun(kb: int, t: Tuning) -> int
static func balloon_hitstun(f: int) -> int
static func balloon_rate(f0: int, f: int) -> int
static func hitlag(d: int, mult: int, on_shield: bool, players: int, crouch: bool, victim: bool, t: Tuning) -> int
static func shieldstun(d: int, kind: int, t: Tuning) -> int            # with the cap of 60 (§6.6)
static func shield_push(d: int, kind: int, t: Tuning) -> int
static func shield_rebound(d: int, t: Tuning) -> int
static func dodge_frames(base: int, rate: int, stale: int) -> int
static func di(angle: int, sx: int, sy: int, t: Tuning) -> int
static func lsi(speed: int, angle: int, sy: int) -> int
static func sdi(sx: int, sy: int) -> Vector2i                           # the push in sub-pixels, screen y
static func touches(hit: PackedInt32Array, hurt: PackedInt32Array) -> bool   # the touch test of §5, glancing blows included
```

`knockback()` returns the capped KB after `launch_rate`, crouch and rage. `hitlag()` returns the finished value, `hitlag_scale` included. Every function takes and returns the units of §5 and §6.

### 8.6 State to animation

Names are from `art/anims/timings.json` (`warrior_anims`, `shared_anims`, `grab_anims`). The frame to show is `state_frame` unless noted. AIR is noted: a double jump does not restart its `state_frame`, so the view times `jump`, `double_jump` and `fall` from the frame each began (view only). A missing animation shows the rest pose, as today. "frames" is the animation's frame count. A wanted name is not in `timings.json`, which nobody edits in the MVP, so the view uses the fallback until Track C delivers it.

| State | Animation | Note |
|---|---|---|
| IDLE | `idle` | |
| WALK | `walk_slow` and `walk_middle` (wanted), and `walk`, the fast walk (drawn). Until the slower two exist: `walk` at every speed | Frame by distance (rule below), not `state_frame` |
| DASH | `dash` (drawn: 10 frames, the length of `dash_frames`). Without it: `run` | `dash` by `state_frame`; RUN then starts `run` at phase 0, and the dash's last drawing leads into the run's first. Without `dash`: `run` by the walk and run rule below, carried on into RUN |
| RUN | `run` | Frame by distance |
| TURN | `turn` (drawn: 8 frames, facing the new way, its first drawings mirrored). Without it: `idle` | Frame = `state_frame × frames / turn_frames` (8 drawings in the 4-frame turn) |
| TURN_DASH | `turn_dash` (wanted). Until then: `turn`; without it, `run` frame 0 | `turn`: frame = `state_frame × frames / TURN_DASH_FRAMES`, so he turns while he stands still |
| SKID | `skid` | |
| RUN_TURN | `turn_run` (drawn: 12 frames, facing the new way, its first drawings mirrored). Without it: `skid`, drawn facing `-facing` while `vx × facing < 0` | `turn_run` by `state_frame` |
| TEETER | `teeter` | A loop |
| CROUCH | `crouch` | |
| JUMPSQUAT | `jumpsquat` | |
| AIR | `jump` rising, `fall` falling | `double_jump` when rising with no air jump left |
| LANDING | `landing_lag` when `land_lag > tuning.heavy_landing_frames` (an aerial's or an air dodge's landing lag), else `land` | Either: frame = `state_frame × frames / land_lag`, so it lasts exactly the lag (07 N8; LIKELY) |
| TRUMPED | `tumble` | |
| LEDGE_HANG | `ledge_catch` (drawn: 12 frames, one shot), then `ledge_hang`. Without `ledge_catch`: `ledge_hang` | `ledge_catch` by `state_frame` 0 to 11: frame 0 reaches for the corner (the snap's halfway point), and from 1 the palm is on it. `ledge_hang` loops from its first drawing on `state_frame` 12, which the catch's last drawing leads into |
| LEDGE_CLIMB | `ledge_climb` | |
| LEDGE_ROLL | `ledge_roll` | |
| LEDGE_JUMP | `ledge_jump` (wanted). Until then: `jump` | |
| RESPAWN | Hidden while `state_frame < Fighter.RESPAWN_GONE`. From then: `idle`, on a drawn platform. Until `Fighter.RESPAWN_WAIT` he is drawn `(RESPAWN_WAIT − state_frame) × 2` px higher | The platform coming down |
| OUT | (hidden) | |
| ATTACK, AIR_ATTACK | `Moves.NAMES[f.move]` | Pass `f.charging()` as the players' `charging` argument |
| SHIELD, SHIELD_STUN | `shield` | Plus the shield bubble (§11, Track D) |
| SHIELD_DROP | `idle` | |
| SHIELD_BREAK | `shield_break` | Frame = `mini(state_frame, 39)`: its last frame, a limp hang, holds until he lands |
| BREAK_DOWN | `knockdown`, then `getup` | `knockdown`'s whole strip stretched over its first 25 frames, then held on its last frame; `getup` spread over the `break_stand_frames` after |
| DIZZY | `dizzy` | Looped |
| DIZZY_END | `dizzy` | Played on. A wake-up animation is wanted later |
| ROLL_F | `roll_f` | Frame = `state_frame` × the strip's length / the dodge's length (§6.6): a stale dodge is longer and its strip slows with it, as Ultimate's does ([03] §1.11), so no recovered-looking last drawing is held while he still cannot act (the full audit's ANIM-2). A fresh one plays frame for frame |
| ROLL_B | `roll_b` | As ROLL_F |
| SPOT_DODGE | `spot_dodge` | As ROLL_F |
| AIR_DODGE | `air_dodge` | Stretched to the dodge's own length (47 frames neutral, 64 to 103 with a direction), like the rolls (attack audit #59) |
| HITSTUN | `hit` | While `hitlag > 0`, shake the sprite 1 px side to side |
| TUMBLE | `tumble` | Same shake |
| KNOCKDOWN | `knockdown`, then `down_wait` | `knockdown` (25 frames) over the bound, then `down_wait` looped from `state_frame` 25. Without a `down_wait` drawing, `knockdown` plays on |
| DOWN_DAMAGE | `knockdown` | Its last frame, with the 1 px hit shake |
| GETUP | `getup` | Frame = `state_frame × len / getup_frames`, `len` the drawing's length: stretched to the state's length |
| GETUP_ROLL_F, GETUP_ROLL_B | `getup_roll_f`, `getup_roll_b` | By `state_frame`: 35 frames each, drawn in place (the sim moves him) |
| Any state | | While `invincibility > 0`: drawn at half alpha when `(invincibility / 4) % 2 == 1` |

Once `sim.winner()` is not −1 the fight has stopped wherever the winner is: he shows `victory` in any state on the ground or on his respawn point; a winner in the air holds the drawing he had (`Poses.GROUNDED_VICTORY`, view/poses.gd; false = in any state, as before). His fields are frozen with the fight, so the view does not read them for him: a winner who was respawning is shown at his point (not hidden, not lifted), fully opaque, with no charge tremble and no shield bubble (the full audit's ANIM-1).

Wave 2 states will show:

| State | Animation | Note |
|---|---|---|
| A helpless fall | `helpless` | A loop |
| GRABBED (held, pummelled or thrown) | `grabbed` | A loop |
| The grab, the pummel, the four throws | `grab`, `pummel`, `fthrow`, `bthrow`, `uthrow`, `dthrow` | |
| Any other new state | `idle` on the ground, `fall` in the air | Until it gets its own row |

The 16 move names are `jab1 jab2 jab3 ftilt utilt dtilt dash_attack fsmash usmash dsmash nair fair bair uair dair getup_attack`.

**Slash arcs.** A warrior whose art has `art/fx/<warrior>/slash.json` (the Ronin's, code-drawn by `tools/art/fx/ronin_slash.py`) gets each listed move's `art/fx/<warrior>/<move>.png` from `FramePlayer.play()`: cell (`state_frame` − the move's `start`) / `ticks` (one cell a game frame), in his cell with his anchor, on a child of his player, so it is drawn over his frame, under the effects, and moves, flips and blinks with him; nothing outside the sheet's frames. His strips have no baked trail on those moves (`tools/art/model3d/strips.py`). The Gladiator has no `art/fx/gladiator/`: no slash.

**Walk and run cycles.**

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
  - WALK picks `walk_slow` while `absi(vx) × 3 < tuning.walk_speed`, `walk_middle` while `absi(vx) × 4 < tuning.walk_speed × 3`, else `walk` (`tuning` is the Sim's live `Tuning`, §8.2). These switch points are ours (UNSURE).
  - On a switch the view keeps `phase / old frames` as the fraction of the new cycle.
- **The rig check.** (As of 2026-12-08, after the rig run `wf_53bece62-1c8`.)
  - At full speed the game moves the walker 618 × 2 / 256 = 4.83 art px a frame, and the runner 943 × 2 / 256 = 7.37.
  - The rig run has redrawn the Gladiator's `walk` (20 frames, `P` = 4.83) and `run` (14 frames, `P` = 7.37) in `art/anims/gladiator/stance.json`, so both stay planted at full speed with this rule. `tools/art/gait.py` works the cycles out from `core/fighter.gd`'s `WALK_SPEED` and `RUN_SPEED`. Run again after a change of `WALK_SPEED`, it redraws the doll's `walk` for the new speed, so the doll's `P` below and the 618 in `view/main.gd`'s `DOLL_GROUND` must change with it (the run's `P` there follows `Fighter.RUN_SPEED` by itself). With 26 px legs that walk is a jog: both feet leave the ground between steps. It is only the fallback.
  - `docs/art/animation_guide.md` ("Playback speed") already gives this rule for today's cycles: advance `abs(vx) / 618` frames a game frame for `walk` and `abs(vx) / 943` for `run` (also DASH, 1.10 at 1037), a float frame per fighter that starts at 0 when the cycle begins, carries on from DASH into RUN, and wraps at `len`. The divisor is the speed the cycle was drawn for (`P` × 128), not the tuned value.
  - (Before the rig run, the drawn walk was planted for 0.83 and the run for 3.33. The 3D trial's are planted for 1.44 and 3.68.)
  - **Owner decision, 2026-12-08** (relayed by the supervisor session at about 04:16): "yes finish the mvp but use the complete 3d higsfeild ones for it". The MVP's Gladiator is the 3D Higgsfield model. The 3D session renders the §8.6 set into `art/frames/gladiator/` in the existing frames format, the view shows those frames first, and the paper doll is only a fallback. So the cycles players see are the 3D session's `walk` and `run`, played by this rule with their own `P`, which that session records as a `"ground"` field (px a frame, in the frame's own px; the view draws frames 1:1) in `art/frames/gladiator/gladiator.json`. The doll's `walk` and `run` above are the fallback. A drawn cycle without `"ground"` plays one frame per game frame, as today.
  - **Owner decisions, 2026-12-08** (relayed by the supervisor session): "Slow it to fit" (about 08:30) made `walk_speed` 256, and the 3D `walk` was redrawn for `"ground"` 2.0 (7e0db45). "bring the old speed back" (that evening) made it 618 again (§1.3), so the 3D `walk` is again the one drawn for 618 (`"ground"` 4.83, as in fa66403). Then `fable-refine`'s pass ("Yes, do all 37") remade every strip with the longer blade, `walk` with 24 drawings and `run` with 20 at the same `"ground"`, and drew `dash`, `turn`, `turn_run` and `landing_lag`.
  - So today's `walk` is the fast walk (the 3D one, drawn for 618; the doll's is the fallback), and Track C owes only the slower two:

    | Cycle | Planted speed (art px a frame) | Covers | Status |
    |---|---|---|---|
    | `walk_slow` | about 1.0 | 0 to 1.6 | wanted |
    | `walk_middle` | about 2.6 | 1.6 to 3.6 | wanted |
    | `walk` (fast) | 4.83 | 3.6 to 4.83 | 3D, 24 frames, drawn for 618 |
    | `run` | 7.37 | | 3D, 20 frames |

  - For the 3D frames `P` is the manifest's `"ground"`. For the doll's `walk` and `run` it is 4.83 and 7.37: the speeds they were drawn for (618 and 943) × 2 / 256, as the guide says. Track C records `P` for each new cycle. A cycle played between 0.75× and 1.25× of its drawn rate reads as planted.

### 8.7 `InputFrame` (`core/input_frame.gd`): what the view writes

```gdscript
class_name InputFrame
const ATTACK := 1
const SPECIAL := 2
const JUMP := 4
const SHIELD := 8
const GRAB := 16
const TAUNT := 32
const SMASH := 64            # the right stick (or the keyboard's Smash key) is pushed
const JUMP_BOTH := 128       # two jump buttons are held: a short hop
const TAP_JUMP := 1 << 27    # this player's stick jump is on
const C_NONE := 0            # right-stick direction, bits 24 to 26
const C_UP := 1
const C_DOWN := 2
const C_LEFT := 3
const C_RIGHT := 4
const NEUTRAL := (128 << 8) | (128 << 16)

static func pack(buttons: int, stick_x: int, stick_y: int, c_dir: int = C_NONE, tap_jump: bool = false) -> int
static func c_dir(frame: int) -> int    # (frame >> 24) & 7; 5 to 7 (a raw frame from the network) read as C_NONE
# buttons(), stick_x(), stick_y(), held(), pressed() as today. held(frame, TAP_JUMP) reads the flag.
```

Bits 0 to 7: buttons. 8 to 15: stick x + 128. 16 to 23: stick y + 128. 24 to 26: right-stick direction. 27: `TAP_JUMP`. 28 to 31 stay 0, so a frame is always a positive int in a `PackedInt32Array`. `pack()` with three arguments gives what it gives today, so every old call keeps its meaning.

### 8.8 `TuningPanel` (`view/tuning_panel.gd`): what Track D calls

Track E writes it (§11); Track D's `main.gd` only makes one and calls this:

```gdscript
class_name TuningPanel
extends CanvasLayer
signal value_changed(key: StringName, value: int)
func bind(tuning: Tuning, path: String = Tuning.PATH) -> void   # reads labels, ranges and groups from the file; builds the rows
func refresh() -> void                                          # reads the file again and shows the tuning object's values
```

Track E delivers this file first as a stub (these lines, each `func` closed with `:` and the body `pass`), so `main.gd` parses before the panel is done (§12.2 step 5).

---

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
- **Its stick values stay clear of Ultimate's thresholds** (§2.3): tilts at 60 or 80 (past 32, under the smashes' 91 and 102, under the crouch's 84); the walk at 80 (under the dash's 108 and under `teeter_stick` 95, so a walk never dashes and stops at an edge by itself; on the causeway's walk-off ends rule 14 stops it, §1.3); a drop as a fresh full push down (87 within 6).

Who the CPU plays (`_is_cpu()` in `view/main.gd`): unless the mode is OFF, every fighter from 2 on whose seat has no gamepad (§2.1), and every fighter the `cpu=` word names, fighter 1 too. It starts in FIGHT, a second gamepad or not, and keeps its mode after an online session. F6 cycles OFF, STAND, SHIELD, FIGHT for every CPU at once. In OFF nobody is a CPU: fighter 2 without a gamepad reads keyboard 2, and fighters 3 and 4 without one get no input and stand still.

What each mode is for:

| Mode | Does | The owner uses it to |
|---|---|---|
| OFF | Nothing: a human plays that fighter | Play with a friend |
| STAND | Stands still, and comes back to the stage when launched | Practise combos, look at hitboxes, find the % a move KOs at |
| SHIELD | Holds its shield whenever it stands on the ground | Tune shield damage, pushback, the break and the dizzy time |
| FIGHT | Walks in, pokes, shields about a third of the attacks it sees, smashes from 80 %, punishes a broken shield, and pauses now and then | Play a match alone |

FIGHT is a sparring partner, not an opponent to beat the owner. It never charges a smash and never chases off stage. Decisions 161 to 164 (`view/bot.gd`, which is the reference where it and this table differ) gave it levels 1 to 9 (every level acts all the time; a lower one reacts later, spaces worse, slips into busy but wrong actions and gets the hard reads right less often), DI (frozen in a launch's hitlag: in and a little down to live, Ultimate's with LSI, else toward the flat; a steep launch sideways), the mash out of holds and the dizzy (a fresh button every 2nd frame at level 9, every 5th at level 1), punishes, combos and the edge guard, out-of-shield options, spot dodges and rolls, varied ledge options and throws (at kill % the hardest launch toward the nearer side line or up). It still never SDIs or air dodges except as its last way home.

`target` = the nearest other fighter that is not OUT (sideways distance; a tie goes to the lower number). A fighter on the respawn platform (RESPAWN) is the last choice: he is the target only when no other is left. A target nothing can hurt (RESPAWN, or `invincibility > 0`) is **safe**: rules 11, 12, 13 and 16 do not fire at him, and within 60 px of him the CPU stands and waits instead of walking in (before, it up-smashed at the platform and jabbed through his invincible frames: the full audit's BOT-4). `dx`, `dy` = target minus me, in pixels. "Toward" = the sign of `dx`. Rules, first that fits:

| # | When | Input |
|---|---|---|
| 1 | Mode OFF, or I am OUT, or there is no target | Neutral |
| 2 | I am frozen (`hitlag > 0`), in HITSTUN or TUMBLE with `stun > 0`, or DIZZY | Neutral, except in FIGHT: DI on the frozen frames of a launch, and the mash while HELD or DIZZY (decision 162). Nothing it holds fires the moment it can act |
| 3 | RESPAWN | Stick toward centre stage (x 240; no respawn point is at 240). It leaves on the first frame it may (§4.7.9) |
| 4 | LEDGE_HANG | A fresh push toward the stage (climb). A push during the grab animation is not buffered (§4.7.8); the 4-in-8 fresh pushes find a frame after it within 8 frames |
| 5 | In the air, and off the main platform sideways or below its top | Stick fully toward centre stage, never down. Jump when falling with a jump left |
| 6 | TUMBLE with `stun` 0 | Jump if one is left, else stick fully toward centre stage. (Ultimate has no sideways-flick exit from tumble) |
| 7 | Mode STAND | Neutral. (So the dummy stands still but comes back when launched) |
| 8 | Mode SHIELD | On the ground: hold Shield, stick neutral. In the air: neutral. (After a break it goes through the whole break chain, then shields again) |
| 8a | Mode FIGHT, in KNOCKDOWN or DOWN_DAMAGE | Neutral in DOWN_DAMAGE and until `state_frame` 25 + dice % 16. Then, with the target within 48 px sideways (`GETUP_NEAR`): dice < 40 Attack (the getup attack), 40 to 74 a getup roll away from the target, else stick up (the getup). Farther: dice < 35 a getup roll toward centre stage, else the getup. A roll with under 72 px (`GETUP_ROOM`, about `roll_distance` plus a margin) of stage on its side, measured from where it lies, goes the other way |
| 9 | On the ground, target is DIZZY, `abs(dx) <= 40`, `abs(dy) <= 30` | Smash with the right stick toward the target (`C_LEFT` or `C_RIGHT`), left stick neutral: `fsmash`, one frame after the press. A broken shield is punished |
| 10 | In IDLE, WALK, CROUCH, TURN, TEETER or RUN, target is attacking, `abs(dx) < 60`, `abs(dy) < 40`, dice < 35 | Hold Shield. (Not in DASH, where Shield rolls, nor in RUN_TURN, where it does nothing) |
| 10a | In SHIELD, target is attacking, `abs(dx) < 60`, `abs(dy) < 40`, and his move has not touched me yet (my bit of his `hit_mask` is 0) | Keep holding Shield, whatever the dice. Without this the CPU let go on the next frame, because SHIELD is not one of rule 10's states, and was hit in the shield's 11 open frames: it blocked nothing (the full audit's BOT-1). It lets go once the move has come, so a long hold cannot break its shield |
| 11 | On the ground, target is above (`dy < −30`) and `abs(dx) < 30` | dice < 50: Smash with the right stick up (`C_UP`, `usmash`) if the target's % is 90.0 or more, else stick up at 80 + Attack (`utilt`). dice 50 or more: Jump, and while in JUMPSQUAT hold Jump on every frame. Held, it is a full hop (about 70 px): with an aerial's reach (about 34 px, rule 13) it reaches a fighter on any platform, the top one 96 px up included. A tapped Jump is a short hop (about 33 px): the CPU would hop under the platform for ever |
| 12 | On the ground, `abs(dx) <= 34`, `abs(dy) <= 30` | dice 0 to 34: Attack, stick neutral (jab; keeps pressing for the combo). 35 to 54: stick toward at 60 + Attack (`ftilt`). 55 to 64: stick down at 80 + Attack (`dtilt`). 65 to 84: if the target's % is 80.0 or more, Smash with the right stick toward the target (`fsmash`); else jab. **85 to 99: neutral. It waits.** This pause is the opening a new player needs; without it the CPU jabs on the first possible frame, for ever. If I face away from the target, the three attack bands all give the `ftilt` **At a lying target** (KNOCKDOWN or DOWN_DAMAGE), whose hurtbox the jabs, `ftilt` and `fsmash` pass over (§12.1): after the pause and the turn-round, stick down at 80 + Attack (`dtilt`), or on dice 65 to 84 with his % at 80.0 or more, Smash with the right stick down (`dsmash`). Before, 3 of its 50 swings at a lying fighter hit (the full audit's BOT-5) |
| 13 | In the air over the stage, `abs(dx) <= 34`, `abs(dy) <= 34`, and 64 px or more from the main platform's edge on the target's side (`AERIAL_ROOM`: an aerial carries the CPU about 60 px; nearer the edge it flew off and fell under the stage) | Attack with the stick fully toward the target (`fair` or `bair`; `nair` when `dx` is 0). The 64 px also count to the edge it is moving to (`vx`'s side), when it is moving: an aerial started while drifting out over a near edge ended under the stage (the full audit's BOT-2) |
| 13a | In the air, target is off the stage (outside the main platform's width), and I am under 64 px from the main platform's edge on the target's side | Stick fully toward centre stage, no button: "never chases off stage" holds in the air too. Before, rule 17 flew it out after him and it lost Lives without being hit (BOT-2) |
| 14 | On the ground, target is off the stage, and I am within 16 px of that edge | Neutral (wait at the edge; never walk off) |
| 15 | In IDLE, WALK, CROUCH or TEETER on a thin platform (`ground > 0`), target is lower (`dy > 30`) | A fresh push fully down: it drops through the platform (Ultimate drops only from standing, walking or crouching). Without this rule a CPU on a platform stands over a target under it for ever, and two CPUs can stall a match |
| 16 | On the ground and not in JUMPSQUAT, `40 <= abs(dx) <= 80`, `abs(dy) <= 30`, dice 75 or more, and 64 px or more from the main platform's edge on the target's side (as rule 13) | Jump + Attack on the same frame, stick fully toward: a short-hop `fair`. It gives the player something to shield or to hit out of the air |
| 17 | Otherwise | Toward the target: run (see above) when `abs(dx) > 120`, stick at 80 (walk) when nearer |

Ranges, so the numbers above make sense: a jab reaches 35 px, `ftilt` 41, `dtilt` 39, `fsmash` 45, a short-hop `fair` 40 plus its drift (§3.2, with the capsules and the glancing blow of §5; if the data's reaches change, change these bands with them).

---

## 10. Tests

All in GUT, run by the command at the top of the brief. The 46 existing tests are not edited, except the nine of §3.4 step 2 (all in `tests/core/test_movement.gd`), changed exactly as listed there.

**Rule:** tests in `tests/core/` never read `content/`, except `test_content.gd`. They use `Tuning.new()` and a small moveset built in the test with `Moves.from_dict()`. So the owner's tweaks cannot break them. The shared moveset lives in `tests/core/combat_fixture.gd` (no `test_` prefix, so GUT skips it); it holds **all 16 moves** as a dictionary written out in GDScript, a frozen copy of §3.2 with `id`, `flip` and `next_from_whiff` on every move that has them, and gives them out through `static func moves() -> Moves`. (The loader refuses a set with a move missing, and the input tests need every move.) Nobody keeps it in step with `content/` afterwards: that is the point.

**Common setup.** Unless a row says otherwise: 2 fighters, `Tuning.new()`, the fixture moveset, the attacker (index 0) facing right at centre stage, the victim (index 1) standing in reach at 0 %, neutral input, no charge. In the defence rows A is the attacker (player 0) and T the defender (player 1), facing each other about 20 px apart on the main platform. "Set directly" means the test writes the fighter's fields before the step, the way `test_movement.gd` places fighters. Every value comes from the integer model of §6.8. A test that KOs a fighter and then plays on gives him `lives` 2 or more, or §5 step 1 stops the sim at the last KO.

### Track A

**`test_tuning.gd`**

| Test | Proves |
|---|---|
| `test_default_tuning_equals_todays_constants` | Each key that has a `Fighter` constant equals it (after §3.4 step 2, the new values). Each `Stage.new().blast_*` equals `Tuning.new().blast_*` × 256 |
| `test_changing_a_value_changes_the_game` | Doubling `walk_speed` doubles the top walk speed; the default does not change it |
| `test_blast_zones_follow_tuning` | `Sim.new(1, 1, 3)`, `f.spawn(650, 100)`: one step later `lives` is 2 (past the usual line). A new sim with `sim.tuning.set_value(&"blast_right", 700)` and `sim.apply_tuning()` first: `stage.blast_right == 179200`, and after the same spawn and step `lives` is still 3 |
| `test_core_uses_no_floats` | Reads every `core/*.gd`, removes comments and string literals, then finds none of these as **whole words** (regex `\b`, case kept, so `isin`, `icos`, `floor_y`, `InputFrame` and `TYPE_FLOAT` pass): `float`, `randf`, `randi`, `randomize`, `sin`, `cos`, `tan`, `atan`, `atan2`, `sqrt`, `pow`, `lerp`, `round`, `floor`, `ceil`, `abs`, `sign`, `min`, `max`, `clamp`, `Vector2`, `Vector3`, `Rect2`, `Time`, `OS`, `Engine`, `Input`. Also no decimal literal (`\d\.\d`) and no `static var`. The integer forms are fine: `absi`, `signi`, `mini`, `maxi`, `clampi`, `posmod`, `Vector2i`, `Vector3i`, `Rect2i` |

**`test_combat_math.gd`** (pure functions; `t = Tuning.new()`)

| Test | Exact assertion |
|---|---|
| `test_trig_table` | `isin`: 0 → 0, 3000 → 5000, 9000 → 10000, 18000 → 0, 27000 → −10000, 3850 → 6225, 4567 → 7152, 31000 → −7660. `icos`: 0 → 10000, 6000 → 5000, 9000 → 0, 4567 → 6987. For every a from −36000 to 36000: `isin(−a) == −isin(a)`, `isin(18000 − a) == isin(a)`, `icos(18000 − a) == −icos(a)`, and `absi(isin(a) − roundi(sin(deg_to_rad(a / 100.0)) * 10000)) <= 2` (floats are allowed in tests) |
| `test_iatan2_and_isqrt` | `iatan2(957, 1182) == 3899`, `iatan2(1, 0) == 9000`, `iatan2(0, −5) == 18000`, `iatan2(−957, −1182) == 21899`, `iatan2(0, 0) == 0`, `iatan2(8033, 510) == 8636`. For every x, y from −50 to 50 but (0, 0): `iatan2(y, −x) == posmod(18000 − iatan2(y, x), 36000)`. `isqrt(2312973) == 1520`, `isqrt(64789189) == 8049`, `isqrt(0) == 0`; for every n up to 10⁶ and 100 spread values up to 10¹¹: `s * s <= n < (s + 1) * (s + 1)` |
| `test_knockback_example_fsmash_at_60` | Example 1 through `Combat`: `charged(150, 0, false, t)` 15000; `stale_factor(0, fsmash, false)` 105000; `staled` 15750; `kb_damage` 15225; `knockback(75750, 15225, 58, 30, false, 100000, t)` 93414; `launch_angle(361, 93414, true)` 3800; `launch_speed` 1500; `hitstun` 36; `balloon_hitstun(37)` 34; `hitlag(15750, 100, false, 2, false, true, t)` 16 |
| `test_knockback_example_jab_at_0` | Example 2: D 2625; `D * 12 / 10` 3150; d 2537; KB 28766; angle 0; speed 462; hitstun 10 (under 31: no tumble); hitlag 7 |
| `test_example_usmash_at_100` | Example 4: D 13650; d 13195; `knockback(113650, 13195, 80, 40, false, 100000, t)` 151106; `launch_angle(88, 151106, true)` 8800; speed 2427; hitstun 59; `balloon_hitstun(60)` 42; hitlag 14 |
| `test_example_modifiers` | Example 5: `stale_factor(push_stale(0, fsmash, false), fsmash, false)` 91000; D 13650; d 14595; `rage(100000)` 105652; `knockback(73650, 14595, 58, 30, true, 105652, t)` 80877; `launch_angle(361, 80877, true)` 2833; hitstun 31; `balloon_hitstun(32)` 31; `hitlag(13650, 100, false, 4, true, true, t)` 8, and 8 with `victim` false |
| `test_sakurai_angle` | `sakurai(60000, true)` 0; `sakurai(88000, true)` 3800; `sakurai(74000, true)` 1900; `sakurai(1, false)` 3800. `launch_angle(0, 119999, true)` 0; `launch_angle(0, 120000, true)` 3200; `launch_angle(180, 200000, true)` 18000 |
| `test_flipper` | `world_angle(angle, flip, facing, side)` with the three flips of §3.1: (3800, F, 1, 1) 3800; (3800, F, −1, 1) 14200; (3800, B, 1, 1) 14200; (3800, B, −1, 1) 3800; (3800, POS, 1, −1) 14200; (27000, F, −1, 1) 27000; (0, F, −1, 1) 18000 |
| `test_hitlag_matches_ultimate` | `hitlag(D, 100, false, 2, false, true, t)` unless said: 15000 → 15; 30000 → 25; 21000 → 19; 2500 → 7; 9000 → 11; 15750 → 16, and 10 on a shield. 30000 → 23 with 3 fighters, 22 with 4. 999000 → 25 with 4. 15000 with `mult` 50 → 7, and 10 on a shield. Crouch cancel on 999000: 13 for the victim (cap 20), 20 for the attacker. Any D with `hitlag_scale` 0 → 0 |
| `test_shield_example` | Example 3 (§6.8), `fsmash` id 0 uncharged and fresh on a full shield, D 15750: shield damage 18742, so `shield_hp` 31258; `s` 9135; `shieldstun(15750, Moves.Kind.SMASH, t)` 11; `shield_push(15750, Moves.Kind.SMASH, t)` 582; `hitlag(15750, 100, true, 2, false, true, t)` 10, for both fighters; `shield_rebound(15750, t)` 350. `shieldstun` is never above 60 (D 999000, each kind) |
| `test_charge_damage` | `charged(150, c, false, t)`: 15000, 18000, 21000 at c = 0, 30, 60, and 21000 at 180. `charged(95, 0, true, t)` 8075 |
| `test_stale_queue` | Queues built with `push_stale`. Empty: 105000. One `fsmash`: 91000 for `fsmash`, 105000 for `ftilt`, 105000 for `fsmash` with `skip_newest`. One `fsmash` from a shield: 92350. Nine `fsmash`: 46950, and still 46950 after a tenth. `fsmash`, `ftilt`, `fsmash` pushed in that order: 83365 for `fsmash`, 91455 for `ftilt` |
| `test_rage` | `rage` of 0, 35000, 100000, 150000, 999000: 100000, 100000, 105652, 110000, 110000 |
| `test_knockback_cap_and_crouch` | `knockback(999000, 100000, 300, 300, false, 100000, t)` 2500000. `knockback(75750, 15225, 58, 30, true, 100000, t)` 79401 |
| `test_balloon_knockback` | `balloon_hitstun` of 32, 36, 37, 58, 60, 80, 100, 120: 31, 33, 34, 41, 42, 49, 61, 74. From `f = 37000`, each step `m = balloon_rate(37, f)`, `f -= maxi(m, 1000)`: m is 1700, 1588, 1484, 1386, 1295, 1210, 1131, 1057, then 1000 or less |
| `test_di_bends_at_most_di_max` | `di(angle, sx, sy, t)`: (3800, 0, −127) 4567; (0, 127, 0) 0; (9000, −127, 0) 9974; (9000, 127, 0) 8026; (0, 0, −127) 974; (4500, −127, −127) 5474 (the clamp); (14200, 0, −127) 13433; (3800, 23, 0) 3800; (3800, 60, 0) 3501. For every angle in steps of 500 and every stick in {−127, −60, 0, 60, 127}²: the bend is at most 974, and `di(posmod(18000 − a, 36000), −sx, sy) == posmod(18000 − di(a, sx, sy), 36000)` |
| `test_lsi` | `lsi(speed, angle, sy)`: (1500, 4567, −127) 1642; (1500, 4567, 127) 1380; (1500, 9000, −127) 1500; (1500, 27000, 127) 1500; (1500, 30000, 127) 1380; (1500, 4567, 0) 1500 |
| `test_sdi_push` | `sdi(sx, sy)`: (127, 0) (1071, 0); (−127, 0) (−1071, 0); (127, 127) (757, 757); (−127, −127) (−757, −757); (0, −127) (0, −1071); (89, 0) (1071, 0); (63, 63) (757, 757). Always 2 u, whatever the tilt |
| `test_touch_is_capsule_distance_less_the_glance` | `Combat.touches([0, 0, 0, 0, 2048, 0], [D, 0, D, 0, 1792, 0, 0])` is true for D = 3776 and false for D = 3800 (reach 3840 less 54), and the same for −D. A swept hit `[−20000, −3776, 20000, −3776, 256, 0]` against `[0, 1792, 0, −1792, 1792, 0, 0]`: true; at y −3800: false. Two lines that cross, `[−20000, 0, 20000, 0, 256, 0]` against `[0, −20000, 0, 20000, 256, 0, 0]`: true |

**`test_attacks.gd`** (fixture moves)

| Test | Proves |
|---|---|
| `test_each_input_starts_its_move` | Every row of §2.3's ground, DASH, RUN, SKID and air tables, one case each (a row whose press waits: the state goes on) |
| `test_flick_windows_match_ultimate` (was `test_flick_rule_windows`) | Standing, stick 0 → 105 (no dash) held: Attack at `x_age` 6 = `fsmash`, at 7 = `ftilt`. Stick 0 → 127 (a dash): Attack at dash `state_frame` 5 = `fsmash`, at 6 = `dash_attack`. Stick 0 → −127 (no stick jump): Attack at `y_age` 4 = `usmash`, at 5 = `utilt`. Stick 0 → 127 down on the main platform: Attack at `y_age` 4 = `dsmash`, at 5 = `dtilt`. With `smash_window_side` 5 and `smash_window_updown` 3: 105 at `x_age` 6 = `ftilt`, −127 at `y_age` 4 = `utilt` |
| `test_attack_then_direction_is_a_jab` (was `…_within_3_frames_is_still_a_smash`) | Attack with the stick at rest on frame 1, stick (127, 0) on frame 2: `move` is `jab1` on frames 2 to 4. The same with (0, −127). There is no chord rule |
| `test_jab_combo_by_pressing_or_holding` (was `…_by_pressing_three_times`) | J pressed three times with a dummy in reach, each press on the jab's `next_from`: `jab1`, `jab2`, `jab3`, each starting on that frame. With nobody in reach the buffer keeps each press to `next_from_whiff`: the same three, each 5 frames later. J held 90 frames: `jab1`, `jab2`, `jab3`, then IDLE, never a fourth jab. A Smash press (`C_RIGHT`) at `jab1`'s `next_from` with the dummy in reach: `jab2`, not `fsmash` |
| `test_move_lasts_len_and_frees_at_iasa` | Acts on `iasa` with an input; ends on `len` without |
| `test_smash_charge_holds_120_more_frames_then_releases` (was `…_holds_the_frame_and_caps_at_60`) | `fsmash` with Attack held, a standing dummy in reach: `state_frame` equals the charge frame C on 181 steps in a row (`charge` 0, then 1 to 180), then C + 1; the `hit` event's damage is §6.1's `shown` for `Combat.charged(d, 60, false, t)`, fresh, two fighters. Let go at `charge` 30: the same for `Combat.charged(d, 30, false, t)` |
| `test_short_hop_aerial_from_jump_and_attack` | Short hop; aerial on the first airborne frame |
| `test_aerial_landing_lag_and_autocancel` | Lag frames mid-move; `heavy_landing_frames` in each auto-cancel window |
| `test_dash_attack_slides` | Attack pressed in RUN, or at dash `state_frame` 6 or later (earlier gives `fsmash`): it moves forward by its `movement` |
| `test_an_attack_stops_at_the_edge` | Running right, Attack pressed with the stick let go to neutral (and kept there) when `x` is 30 px left of `floor_right`: `dash_attack`. On the step its slide reaches the edge, `x == floor_right` and `vx` 0; it stays in ATTACK with `ground` 0 on every later step, and is IDLE on the step `state_frame` reaches `len`. The same mirrored at `floor_left` |
| `test_presses_buffer_through_an_attack` | A tapped press 8 frames before `iasa` comes out; a tapped one 10 frames before does not; one pressed 30 frames before and held comes out |
| `test_right_stick_smash_comes_out_one_frame_later` | Standing, facing right. Attack + stick 0 → 127 on frame 1: `fsmash` after frame 1. `SMASH` + `C_RIGHT` (left stick neutral) on frame 1: IDLE after frame 1, `fsmash` facing 1 after frame 2. `C_LEFT`: `fsmash` facing −1. `C_UP`: `usmash`. `C_DOWN`: `dsmash`. `C_NONE` while facing −1: `fsmash` facing −1. `SMASH` + `C_NONE` on frame 1, `SMASH` + `C_LEFT` on frame 2, facing 1: `fsmash` facing −1. The `C_RIGHT` case mirrored (facing −1, `C_LEFT`) gives the mirrored `x` to the sub-pixel |
| `test_right_stick_aerial_keeps_facing_and_drift` | In AIR facing 1, left stick (127, 0) held 5 frames; each case from this start. `SMASH` + `C_LEFT` with the left stick still (127, 0): one frame after the press `move == bair`, `facing == 1`, `vx` not lower than before. `C_UP` `uair`, `C_DOWN` `dair` with `fast_fall == 0`, `C_RIGHT` `fair`, `C_NONE` `fair` |
| `test_up_smash_out_of_jumpsquat` | Standing, `TAP_JUMP` off, the stick held at (0, −100) for 10 frames (no flick left). (a) Jump pressed, then Attack on JUMPSQUAT's `state_frame` 1: `usmash` on that step, `ground` 0. (b) The same with the stick at (0, −90): JUMPSQUAT goes on, `uair` at take-off. (c) Jump and Attack on one frame, the stick at (0, −100): `uair` at take-off. (d) `TAP_JUMP` on, from neutral the stick pushed to (0, −127) (JUMPSQUAT), Attack on the next frame: `usmash` |
| `test_smash_press_in_jumpsquat_takes_the_left_stick` | Standing, facing 1. Jump on frame 1; `SMASH` + `C_LEFT` with the left stick neutral on frame 2: at take-off `move == nair`, `boost == 0` (short hop). With the left stick (127, 0) at take-off: `fair` |
| `test_dash_allows_only_ultimates_attacks` | A dash (stick 0 → 127). Attack at `state_frame` 3: `fsmash`. Attack at `state_frame` 6 with the stick still (127, 0): `dash_attack`. Stick (0, −127) + Attack at `state_frame` 2: `usmash`. `SMASH` + `C_DOWN` at `state_frame` 1: still DASH through `state_frame` 5. Stick at rest from `state_frame` 6 and Attack at 7: still DASH. Stick (0, 50) + Attack at `state_frame` 7: still DASH. In RUN_TURN with Shield held: never SHIELD while RUN_TURN lasts |
| `test_a_skid_allows_ground_attacks_from_its_4th_frame` | Run, then neutral (SKID). Attack at SKID `state_frame` 2: still SKID. From a fresh skid at 3: `move == jab1`. Attack with (0, −127) at 0: `usmash`. Attack with the stick at (50, 0) at 1: `dash_attack`. In RUN, `SMASH` + `C_DOWN` with the stick held forward: still RUN; let go, and the skid gives `dsmash` on its `state_frame` 3 |
| `test_run_turnaround_allows_only_up_smash` | Run, (−127, 0), then Attack: still RUN_TURN. Again with (0, −127) + Attack: `usmash` |
| `test_an_aerial_ends_a_fast_fall` | Full hop, fast fall, then Attack: `fast_fall == 0`, `vy == Fighter.FALL_MAX` after that frame |
| `test_an_auto_cancelled_aerial_lands_heavy` | An aerial landing inside its auto-cancel window: `land_lag == Fighter.HEAVY_LANDING_FRAMES` |

**`test_input.gd`** (new; fixture moves where a row needs them)

| Test | Setup | Asserts |
|---|---|---|
| `test_input_frame_round_trip_with_the_new_bits` | `f = pack(ATTACK \| SMASH \| JUMP_BOTH, -127, 127, C_LEFT, true)` | `buttons(f) == 193`; `stick_x(f) == -127`; `stick_y(f) == 127`; `c_dir(f) == C_LEFT`; `held(f, TAP_JUMP)`; `0 < f < (1 << 28)`; `PackedInt32Array([f])[0] == f`; `c_dir(pack(0, 0, 0, c)) == c` for c 0 to 4; `pack(JUMP, 5, -5) == pack(JUMP, 5, -5, C_NONE, false)` |
| `test_stick_table_thresholds` | Standing, facing right, 10 neutral frames before each case | y −32 held 10 frames, then Attack: `utilt`; −31: `jab1`. y 0 → −91 with Attack on that frame: `usmash`; −90: `utilt`. x 0 → 102 with Attack: `fsmash`; 101: `ftilt`. In the air: Attack at (50, 50) `nair`, (51, 0) `fair`, (0, −51) `uair`, (−51, 0) `bair`, (60, 60) `dair`. `TAP_JUMP` on, y 0 → −89: JUMPSQUAT; −88: not. `TAP_JUMP` off, −127: not |
| `test_one_flick_gives_one_action` | No moves. Standing on a thin platform (`tests/core/stage_fixture.gd`); stick (0, 127) held 5 frames | Frame 1: AIR (dropped). Frames 2 to 5: `fast_fall == 0` although `vy >= 0`. Then 1 neutral frame and (0, 127) again: `fast_fall == 1` |
| `test_a_dodge_flick_waits_and_is_used_once` | Standing at centre stage | (a) Stick (0, 127) in one frame and held; Shield pressed 3 frames later: SPOT_DODGE. (b) The same with Shield pressed 15 frames later: SPOT_DODGE (the hold rule). (c) Stick (0, 60) for 5 frames, then (0, 127), then Shield: SHIELD (no flick). (d) After the spot dodge of (a), the stick still held, Shield let go and pressed again: SHIELD (the flick was used) |
| `test_stick_jump_follows_the_tap_jump_bit` | No moves, centre stage | `TAP_JUMP` on, y 0 → −127 held 10 frames: JUMPSQUAT on frame 1, rise 69 to 72 px. Held 1 frame then neutral: rise 33 to 35 px. `TAP_JUMP` off, −127 held 10 frames: stays IDLE. `TAP_JUMP` on, y −40, −60, −80, −100 on four frames: no jump. In the air with a jump left, `TAP_JUMP` on, a fresh push to −127: `jumps_left` drops by 1 |
| `test_two_jump_buttons_give_a_short_hop` | No moves, centre stage | `JUMP \| JUMP_BOTH` held 10 frames: rise 33 to 35 px. `JUMP` alone held 10 frames: 69 to 72 px |
| `test_hold_buffer_keeps_an_unused_press_while_held` | As `test_jump_pressed_just_before_landing_comes_out_after_landing_lag`, with `early` = 20 | Jump pressed 20 frames before landing and held for `early + HEAVY_LANDING_FRAMES + 1` frames: JUMPSQUAT. Held 10 frames, then neutral: not JUMPSQUAT. Tapped: not JUMPSQUAT. While held, the Jump age `(f.buffer >> 8) & 15` is `mini(k, 7)` k frames after the press |
| `test_holding_never_presses_again` | No moves, centre stage | Jump held 60 frames: one full hop, `jumps_left == AIR_JUMPS` on every airborne frame |
| `test_ground_shield_uses_its_press` | Standing | Shield pressed and held: SHIELD. 5 frames later Jump pressed, Shield still held: JUMPSQUAT, then AIR; for 20 airborne frames `state != AIR_DODGE` and `dodged == 0` |
| `test_a_raw_stick_byte_of_zero_reads_as_full_tilt` | A raw frame with both stick bytes 0; `pack(0, −500, 500)` | `stick_x` and `stick_y` −127 and −127; −127 and 127 (the full audit's MOVE-7) |
| `test_a_shield_press_with_the_shield_up_is_used_too` | Standing, two runs. Shield for 1 frame; in the second run `block(10, 0)` (a blocked hit) here; Shield let go for 1 frame, then pressed again and held 30 frames; then Jump with Shield held | SHIELD after the 30 frames, JUMPSQUAT on the Jump, and for 20 airborne frames `state != AIR_DODGE` (the full audit's DEFENCE-1) |
| `test_ground_and_air_order` | | During `ftilt`, Jump pressed 3 frames before `iasa` and Attack 2 frames before: at `iasa` JUMPSQUAT, at take-off AIR_ATTACK `nair`. During `ftilt`, Jump pressed 2 frames before `iasa` with Shield held: JUMPSQUAT at `iasa`. In `nair`, Shield and Attack pressed before `iasa`, both still counting: AIR_DODGE at `iasa`. In AIR with a jump left, Jump and Attack on one frame: AIR_ATTACK, `jumps_left` unchanged on that step |

**`test_hits.gd`**

| Test | Setup | Exact assertion |
|---|---|---|
| `test_hit_lands_on_the_first_active_frame_only_in_reach` | | Hit on `from`, not before; no hit out of reach |
| `test_one_hit_per_target_per_move` | | A 4-frame hitbox hits once; `jab2` hits again |
| `test_lowest_hitbox_id_wins` | Sweetspot and sourspot both touch | The sweetspot's damage: the % rises by 18900 (15750 × 1.2) |
| `test_hitlag_freezes_both_then_the_victim_flies` | | The timing table of §5, frame by frame; the victim's `state_frame` is 1 on his first moving step |
| `test_launch_frames_match_example_1` | `fsmash` id 0 on the victim at `percent` 60000 | `percent` 78900; both `hitlag` 16. When the launch starts: `kb_speed` 1520, `kb_angle` 3899, `stun` 34. First moving step: x +2007, y −1490, `kb_speed` 1475. After three: x +5477, y −3726, `kb_speed` 1393 (from his position at the hit) |
| `test_di_changes_where_you_go` | Example 1; the victim's stick at (0, −127) on the last frozen step only | `kb_angle` 4648 and `kb_speed` 1665 when the launch starts. The stick up only on an earlier frozen step, or only on the first moving step: 3899 and 1520 |
| `test_jab_slide_matches_example_2` | Example 2's hitbox (built in the test) | `percent` 3150. HITSTUN, `stun` 10, `hitlag` 7, `ground` unchanged, `kb_angle` 0, `kb_speed` 462. He moves 462, 407, 352, 297, 242, 187, 132, 77, 22 on his first 9 moving steps (+2178), then stays put |
| `test_trade_both_get_hit` | Set directly, the frame before both hits: player 0 at (210, 200) facing right in `ftilt` at `state_frame` 7; player 1 at (240, 200) facing left in `jab1` at `state_frame` 3. On the next step `ftilt` id 0 reaches player 1 and `jab1` id 1 reaches player 0 (id 0 falls short) | Two `hit` events. Player 1: `percent` 11340 (D 9450), HITSTUN on the ground, `kb_angle` 0, `kb_speed` 866 (KB 53950), `hitlag` 12. Player 0: `percent` 3150 (D 2625), HITSTUN on the ground, `kb_angle` 0 (the tip's 180 turned by player 1's facing from before the hit), `kb_speed` 447 (KB 27824), `hitlag` 7. Each fighter's `hitlag` is that of the hit he received |
| `test_two_attackers_one_target_on_the_same_frame` | 3 fighters. Indexes 0 (facing right) and 2 (facing left) hit index 1 on the same frame, both with Example 2's hitbox | `percent` 5250 (both damages; three fighters, so no ×1.2). Each KB uses P 5250: 28933 and 28933. The tie keeps index 0's launch: `kb_angle` 0, `kb_from` 1. `hitlag` 7 |
| `test_a_hit_during_hitlag_sets_the_new_freeze` (was `…_restarts_the_freeze`) | 3 fighters. Index 0 lands `fsmash` id 0 on index 2 at 60000: his `percent` 75750, `kb_speed` 1500, `kb_angle` 3800, `stun` 34, `hitlag` 15. On his 5th frozen step index 1, facing left, hits him with (a) `jab1` id 0, (b) `jab3` id 0, (c) `ftilt` id 0 (three runs) | (a) 505 is under half of 1500: `kb_speed` 1500, `kb_angle` 3800, `stun` 34, `state_frame` 0 and `kb_from` 1 stay; `percent` 78375; `hitlag` 7 (set, not kept at 10). (b) 1316 is between half and 0.9: `kb_angle` 8521; `kb_speed` 1500 and `stun` 34 stay; `percent` 81000; `hitlag` 13. (c) 1388 is 0.9 or more: a new launch, TUMBLE, `kb_angle` 14200, `kb_speed` 1388, `stun` 32 (hitstun 33), `kb_from` 2, `state_frame` 0; `percent` 85200; `hitlag` 11 |
| `test_a_stacked_hit_on_the_last_frozen_step_starts_the_launch_once` | The row above with `jab1` id 0, connecting on index 2's 14th frozen step, then on his 15th and last (two runs); each with his stick neutral on every step, then at (0, −127) on every step | Both runs, when the 7 frozen steps of `jab1`'s freeze have passed: `kb_angle` 3971 and `kb_speed` 1536 with the neutral stick, 4706 and 1684 with the stick up; `state_frame` 0, `hitlag` 0. (Without `launched` the run on his last frozen step gave 4136 and 1573, and 5473 and 1889: the launch start twice. The full audit's COMBAT-1) |
| `test_intangible_fighters_are_not_hit` | | Ledge, roll, spot dodge, air dodge, GETUP `state_frame` 0 to 21, the shield-break flight, BREAK_DOWN's stand-up and a stale dodge's safe frames: no hit, no hitlag, no mask bit. A hit on GETUP's `state_frame` 22 lands. (After a respawn he is invincible, not intangible: next row) |
| `test_invincible_fighters_are_hit_but_unhurt` | Example 1's hit on a victim with `invincibility` above 0 | The attacker's `hitlag` is 16 and his `hit_mask` has the victim's bit; one `hit` event with `damage` 0 and `kb` 0; the victim's `percent`, state, `hitlag`, `kb_speed` and `ledge_cooldown` do not change; the hitbox does not hit him on a later frame; the attacker's stale queue holds the move |
| `test_facing_left_mirrors_everything` | Each case runs twice: as written, and mirrored about the stage's centre line x = 240 px (the stage is symmetric about it). In the mirror every fighter starts at 480 − x px with `facing` negated, and every input has its stick x negated and `C_LEFT` and `C_RIGHT` swapped. The cases: Example 1 (`fsmash` id 0 from (215, 200) facing right on a victim standing at (240, 200) at 60 %); the same with the victim's stick at (−127, −60) on his last frozen step (DI); a `bair` id 0 on a victim 25 px behind; the SDI push of `test_sdi_moves_the_frozen_victim`; the blocked hit of `test_the_attacker_is_pushed_back_by_a_blocked_hit`; a forward roll; an air dodge with the stick at (90, −40); and the dash-back, skid, run-turnaround and teeter tests of `test_movement_parity.gd` | After every step, for every fighter: his `x` in the mirror is 122880 − his `x` (sub-pixels); `y`, `vy`, `state`, `state_frame`, `percent`, `stun`, `hitlag` and `kb_speed` are equal; `vx`, `facing`, `tilt_x` and `rebound` are negated; while `kb_speed > 0`, `kb_angle` is `posmod(18000 − kb_angle, 36000)` |
| `test_the_hit_event_says_tumble_only_when_he_tumbles` | `jab1` with angle 0, BKB 100, KBG 0 on a standing victim; again with angle 45 | Angle 0: HITSTUN (a ground slide), the event's `tumble` false. Angle 45: TUMBLE, `tumble` true |
| `test_hurtboxes_follow_the_posture` | A fighter at (100, 200) px, facing right | IDLE: `hurtboxes()` is `[25600, 47616, 25600, 44544, 1792, 0, 0]`, `[25600, 49408, 25600, 47616, 1792, 1, 0]`, `[25600, 44544, 25600, 42752, 1792, 2, 0]`. CROUCH: the body is `[25600, 48384, 25600, 46080, 1792, 0, 0]`. KNOCKDOWN facing left: the head is `[29952, 49664, 27904, 49664, 1536, 2, 0]`. ROLL_F at `state_frame` 5: status 2 on all three |
| `test_a_glancing_blow_is_not_a_hit` | The attacker faces right in `jab1` | On frame 4 the target's line stands 3560 sub-pixels past the tip's centre (the attacker's x + 5632): no hit, no hitlag, `hit_mask` 0. Before frame 5, move the target to 3456 past it: a hit on frame 5, from id 1 |
| `test_a_hitbox_sweeps_between_frames` | `jab1`'s hitboxes replaced by `{id 0, from 4, to 4, x −40, y −24, r 2}` and `{id 0, from 5, to 5, x 40, y −24, r 2}` (other fields as today's id 0). The target stands 20 px in front | Frame 4: no hit. Frame 5: a hit, `part` 0, and the event's `x` is the attacker's x + 27 × 256. The same with the second entry's `id` 1: no hit. The same with the second entry stretched (`x2` 41, `y2` −24): no hit |
| `test_flips_pick_the_launch_side` | `jab1`'s id 0 given `angle` 45, `bkb` 100, `r` 30, and each flip in turn; the attacker faces right | Target 10 px behind him: F gives `kb_angle` 4500, B 13500, POS 13500. Target 10 px in front: F 4500, B 13500, POS 4500. Target at the same x: POS 4500, and 13500 with the attacker facing left. Read `kb_angle` on the frame of the hit |
| `test_the_hit_event_names_the_part` | A standing target | `jab1`'s near hit: `part` 0. `jab1`'s id 0 moved to `y` −1, `r` 2, with the target's line 4 px from its centre: `part` 1. Moved to `y` −38 the same way: `part` 2 |
| `test_lying_lasts_the_bound_and_220_frames_then_gets_up` (was `test_tumble_lands_in_knockdown_then_gets_up`) | T in TUMBLE with `stun` 0, dropped from 20 px | KNOCKDOWN shows `state_frame` 0 to 244 (the bound, then the 220-frame timer) with `vx` 0; GETUP shows 0 to 28 with `intangible()` on 0 to 21 only; then IDLE |
| `test_weak_hit_landing_becomes_landing_lag` (was `…_stays_in_hitstun`) | Set directly: HITSTUN, 1 px above the floor at centre stage, `stun` 5, `vy` 300, `kb_speed` 1000, `kb_angle` 31000, `fly_f` 0; a Jump press waiting | On the landing step: LANDING, `land_lag` 5, `kb_speed` 587 (642 sideways, less traction), `kb_angle` 0. LANDING for 4 more steps, the jump on the 5th: the step HITSTUN would have freed him |
| `test_spike_bounces_off_the_ground` | `dair` id 0 on a standing victim, two runs | At 100000: TUMBLE, in the air, `kb_angle` 9000, `kb_speed` 1591 (1989 × 0.8), unchanged by the launch start. At 0: HITSTUN, still on the ground, `kb_speed` 0, `stun` 16 |
| `test_tumble_can_grab_a_ledge_and_act_after_hitstun` | (a) `f.spawn(80, 205)` (where `_hang_left()` grabs), then set directly: TUMBLE, `stun` 0, `kb_speed` 300, `kb_angle` 27000 (straight down, so `ldy` < 0 and the grab is allowed). Neutral. (b) The same with `ledge_cooldown` 30. (c) `f.spawn(240, 50)`, then TUMBLE, `stun` 5, `kb_speed` 0, `fly_f` 0; Attack held | (a) LEDGE_HANG on the 7th step (from AIR, as in `test_the_grab_snaps_over_two_frames`, it is the 11th: the launch adds to his fall), with `kb_speed` 0 after it: the grab cleared it (else 111). (b) No LEDGE_HANG in the next 30 steps: he falls past the ledge. (c) TUMBLE on the next 5 steps, then AIR_ATTACK `nair` on the 6th |
| `test_every_hit_sets_the_ledge_lockout` | Example 1's hit; then a hit on a fighter hanging on the ledge (after his ledge intangibility) | `ledge_cooldown` 30 right after each hit; the hanging fighter lets go (`ledge` −1) |
| `test_vertical_launch_uses_ultimates_fall` | Example 4: `usmash` id 0 on the victim at 100000 | When the launch starts: `kb_angle` 8800, `kb_speed` 2427 (no boost, no cap), `stun` 42. First moving step: rate 4000, `vy` 160, x +336, y −9060. `vy` never exceeds 964 while `stun > 0` |
| `test_launch_caps` | (a) The fixture with `jab1` id 1's `bkb` set to 300; the victim 30 px in front at 0 % (only id 1 reaches). (b) `jab1` id 0's `angle` set to 90, `bkb` and `kbg` to 300; the victim 15 px in front at 300 % | (a) On the hit step: HITSTUN on the ground, `kb_angle` 18000, `kb_speed` 4445, the slide cap (uncapped 4865, KB 302824). (b) On the hit step: TUMBLE, `kb_angle` 9000, `kb_speed` 10320 (KB 642330). On the step his `hitlag` reaches 0 (7 steps later) the launch starts: `kb_speed` 8033, the 15 u cap, `kb_angle` 9000 (no gravity boost at 90°) |
| `test_floor_bounce_in_hitstun` | Set directly: TUMBLE, 1 px above the floor at centre stage, `state_frame` 5, `stun` 20, `kb_speed` 1000, `kb_angle` 31000, `vx` 0, `vy` 0, `fly_f` 0 | After one step: TUMBLE, `ground` −1, `y` = the floor's top, `vy` 0, `kb_angle` 5000, `kb_speed` 873 (×0.9, then 27 of decay), `stun` 15 (19 × 0.8). Three more runs end in KNOCKDOWN: `kb_speed` 400; `state_frame` 1; `stun` 0 |
| `test_a_floor_bounce_keeps_a_launch_that_points_up` | (a) Set directly as above, but `kb_angle` 1000 and `vy` 800 (his fall beats the launch's rise). (b) `fsmash` id 0 from (215, 200) on a victim standing at (240, 200) with `percent` 45000 | (a) After one step: one `bounce` event (`surface` 0), `kb_angle` 1000 (not mirrored), `kb_speed` 873, `stun` 15, `y` = the floor's top, `vy` 0. After the next step: no `bounce` event, TUMBLE, `y` = the floor's top − 99 (`vy` 52 down, the launch 151 up), `kb_speed` 846. (b) Exactly one `bounce` event in his whole flight, then KNOCKDOWN |
| `test_wall_bounce` | Set directly: TUMBLE, `state_frame` 5, `stun` 20, `kb_speed` 2000, `kb_angle` 0, `vx` 0, `vy` 0, `fly_f` 0, `x` = `floor_left − HALF_W − 10`, `y` = 250 px | After one step: `x` = `floor_left − HALF_W`, `kb_angle` 18000, `kb_speed` 1873 (×0.95, then decay), `stun` 15, `hitlag` 2, `sdi_wait` −1. With `kb_speed` 500: `kb_speed` 0, `stun` 19, `hitlag` 0 |
| `test_a_slide_off_the_edge_keeps_its_launch` | Both sides. Example 2's moves; the victim 1 px inside the stage's end facing in, the attacker 20 px behind him; `jab1` | The hit: HITSTUN on the ground, `kb_speed` 462. After the freeze and one step: HITSTUN in the air, 435, 206 sub-pixels past the end. One more step: `kb_speed` 408. One more: he moved 408 outward (the full audit's FUZZ-1, BOT-3) |
| `test_a_lock_slide_off_the_edge_keeps_its_launch` | Set directly: DOWN_DAMAGE 2 px inside the left end, `stun` 100, `kb_speed` 800, `kb_angle` 18000 | He leaves the end as TUMBLE with `stun` 0; one step later `kb_speed` is the speed he left with less `launch_decay` |
| `test_a_launch_away_from_the_stage_does_not_bounce_off_its_corner` | Both sides. Set directly: TUMBLE, `state_frame` 19, `stun` 12, 1 sub-pixel outside the end, 233 sub-pixels above the top, `vy` 900, `kb_speed` 796, `kb_angle` 15012 on the left (2988 on the right), `fly_f` 0 | After one step: `x` = the end ∓ `HALF_W`, no `bounce` event, `kb_angle` unchanged, `kb_speed` 769, `stun` 11, `hitlag` 0 |
| `test_top_blast_line_needs_an_upward_launch` | Set directly at mid-stage, `y` = `blast_top` − 10 px, four runs | AIR with `vy` −2000: no KO. TUMBLE with `kb_angle` 9000, `kb_speed` 1313 (1286 after this step's decay): KO. The same with 1312 (1285): no KO. AIR_DODGE with `dodged` 2, `kb_angle` 9000, `kb_speed` 2249: no KO |
| `test_one_v_one_adds_a_fifth_to_the_percent_only` | Example 1 with 2 fighters; again with 3 (the third far away) | 2: `percent` +18900, the event's `kb` 93, `hitlag` 16. 3: `percent` +15750, `kb` 93, `hitlag` 15 |
| `test_stale_moves_weaken_and_a_ko_clears_them` | The attacker (`lives` 2) lands `fsmash` id 0 on the victim in two separate uses; then the attacker is KO'd, respawns and lands it again | The victim's `percent` rises by 18900, then 16380, then 18900 |
| `test_one_use_is_not_staled_by_itself` | 3 fighters. One `fsmash` id 0 hits index 1, and on a later frame of the same use (the attacker frozen, his hitbox still out) hits index 2 | Each takes 15750; the attacker's queue then holds one `fsmash` entry |
| `test_stacking_needs_hitstun_left` | `Fighter.new()`, `spawn(240, 100)`, then set directly: `kb_speed` 2600, `kb_angle` 4500, `kb_from` 1, and the state and `stun` of each case; `take_hit(40000, 4500, 3, -1, 11)` | TUMBLE or LANDING with `stun` 10: it stacks (the same state, `stun` 10, `kb_speed` 2600, `kb_angle` 4500, `kb_from` 1). TUMBLE, AIR or LANDING with `stun` 0, and DOWN_DAMAGE with `stun` 10 (stun outside hitstun): a new launch (HITSTUN, `kb_from` 3, `stun` above 0, `kb_speed` under 2600) |
| `test_a_void_record_is_not_the_swings_first_connection` | 4 fighters, the fixture's `jab1` with one hitbox (x 20, y −20, r 30, damage 300). Players 1 and 3 hit player 2's shield (`shield_hp` 30000) from both sides on `jab1`'s frame 4; player 3's queue holds one earlier `jab1`. A frame later player 4 stands in player 3's hitbox | Frame 1: one `shield_break` and no other event; player 3 has no hitlag and the same queue. Frame 2: one `hit`, player 3 on player 4; player 4's `percent` 27300 (×0.91 for the earlier use, not a fresh ×1.05); this use enters player 3's queue |
| `test_crouch_cancel` | Example 1's hit on a victim in CROUCH | KB 79401, `kb_angle` 2632, HITSTUN (hitstun 30, no tumble), `hitlag` 10 for both |
| `test_short_hop_aerial_deals_less` | A rising `fair` id 0 from Jump + Attack on a standing victim; in a second sim, a full-hop `fair` id 0 | `percent` +10173 (B 8075, D 8478); then +11970 |
| `test_rage_launches_further` | Example 1 with the attacker at `percent` 150000 | KB 102755 (the event's `kb` 102) |
| `test_sdi_moves_the_frozen_victim` | Example 1. The victim's stick at (127, 0) on frozen steps 1, 3, 5, … and neutral on steps 2, 4, 6, … | He moves +1071 on frozen steps 2, 6, 10 and 14 (+4284), and not on the others. Held at (127, 0) the whole freeze: +1071 once, on step 2. Rolled along the rim, (127, 0) on steps 1 to 4, (90, −90) on 5 to 8, (127, 0) from 9: (+1071, 0) on step 2 and (+757, −757) on step 6, and nothing later (back to a straight line is no push). The attacker does not move |
| `test_hitstun_cancel` | Set directly: TUMBLE high in the air, `stun` 20, `fly_f` 0, `kb_angle` 9000, `dodged` 0, a press waiting | Shield, `state_frame` 38 before the step, `kb_speed` 1338: AIR_DODGE, `stun` 0. With 1339: TUMBLE. With `state_frame` 37 and 1000: TUMBLE. Attack, `state_frame` 43, `kb_speed` 1070: AIR_ATTACK. With 1071: TUMBLE |
| `test_a_shield_held_through_hitstun_air_dodges_when_it_ends` | A's `fsmash` hits B at 100.0 % (B tumbles); B presses Shield on his first frozen step and holds it | B is in AIR_DODGE on the first step he has control, `dodged` 1 or 2 |
| `test_presses_age_during_hitlag` | A's `fsmash` hits a standing B (both frozen 16) | A taps Jump on his first frozen step: 5 frozen steps later A's Jump age `(buffer >> 8) & 15` is 5. Held instead: it is 7 after 10 frozen steps |

**`test_defence.gd`** (replaces the 9 rows of the old plan)

| Test | Setup | Proves (exact) |
|---|---|---|
| `test_shield_blocks_and_takes_shield_damage` | T holds Shield from 10 frames before; A's `ftilt` reaches him | On the frame of the `shield_hit` event: T's `percent` is 0. T's `shield_hp` fell by the event's `damage × 119 / 100 + 150` (the hit and that frame's drain). Both fighters' `hitlag` = `Combat.hitlag(damage, the hitbox's hitlag, true, 2, false, true, t)`. T is in SHIELD_STUN with `stun == Combat.shieldstun(damage, Moves.Kind.TILT, t)` and `guard_hits == 1` |
| `test_shieldstun_then_shield_drop_takes_11_frames` | As above; T lets go of Shield during the shieldstun | After the freeze T stays in SHIELD_STUN for exactly `stun` steps. The next step shows SHIELD_DROP, which shows `state_frame` 0 to 10, then IDLE |
| `test_shield_drains_and_regrows` | (a) T holds Shield from full, untouched. (b) T at `shield_hp` 40000 lets go. (c) T blocks one hit | (a) SHIELD shows `state_frame` 0 to 332, and the next step is SHIELD_BREAK. (b) `shield_hp` stays 40000 on the steps that show SHIELD_DROP's `state_frame` 0 to 9, is 40080 on its `state_frame` 10, then rises 80 a step and never passes 50000. (c) During the shieldstun `shield_hp` does not change |
| `test_shield_breaks_into_dizzy` | T at 50.0 % holds Shield with `shield_hp` 1000; A's `ftilt` breaks it | A `shield_break` event and no `shield_hit`; T's % unchanged. SHIELD_BREAK shows `state_frame` 0 to 58, `intangible()` on all of them. BREAK_DOWN shows 0 to 55: `intangible()` false on 0 to 24, true on 25 to 55. DIZZY shows 0 to 349 with no input. DIZZY_END shows 0 to 32. Then IDLE. `shield_hp` is 37500 from the break to the last DIZZY frame |
| `test_mashing_shortens_dizziness` | T dizzy at 0.0 % | No input: DIZZY shows `state_frame` 0 to 399. Attack pressed on its odd `state_frame`s and let go on the even ones: 0 to 108. The stick swapped between full left and full right every step: 0 to 99. At 400.0 %: no DIZZY frame (BREAK_DOWN goes on to DIZZY_END) |
| `test_rolls_take_ultimates_frames` | A fresh fighter in IDLE, at least 100 px from both edges (exactly 100 from both is impossible on the 300 px floor; the test starts at 240 px); Shield and a sideways flick | ROLL_F shows `state_frame` 0 to 28, then IDLE facing the other way; `intangible()` exactly on 3 to 14; `x` moves exactly 16 896 (66 px) over `state_frame` 0 to 28. ROLL_B: 0 to 33, safe on 4 to 15, 16 896 back over 0 to 24 and not after. A forward roll started 30 px from an edge ends with `x` on the edge, on the ground |
| `test_rolls_start_fast_and_ease_out` | As above, both rolls | `x` after `state_frame` 4, 9, 14, 19 and 24: 5323, 9643, 12 958, 15 268 and 16 574 forward (31.5, 57.1, 76.7, 90.4 and 98.1 %); −4022, −8045, −12 068, −15 638 and −16 896 back. It moves on `state_frame` 0 to 28 forward and 0 to 24 back, and no step is more than 1 sub-pixel faster than the one before. A forward roll's first step is over 1106 (1.9 × its average) |
| `test_spot_dodge_takes_ultimates_frames` | Shield and a down flick, the stick back to neutral; Attack pressed on `state_frame` 15 | SPOT_DODGE shows `state_frame` 0 to 19, then `jab1` on the next step; safe on 2 to 16. Without the press: 0 to 24, then IDLE |
| `test_dodges_go_stale_and_recover` | Five spot dodges in a row, each on the first free step, then standing still | Lengths 25, 27, 28, 30, 31. If the fifth started on step S: `dodge_stale` is 5 on S + 31 to S + 90, 4 on S + 91 to S + 119, 3 from S + 120, 2 from S + 240, 1 from S + 360, 0 from S + 480. A sixth spot dodge started at once instead lasts 33 and is safe on `state_frame` 5 to 16. From level 0, a sideways air dodge started on step S, the first step after `f.spawn(470, -50)` (off the right side, nothing under him), with the stick at (−127, 0) on that step and neutral after it (toward the stage, so the speed it carries does not take him past the right blast line): `dodge_stale` is 1 on S + 79 to S + 119 and 0 from S + 120 (the 120 frames count from the dodge's start). `Combat.dodge_frames` gives 29, 31, 33, 35, 36, 38 (forward roll) and 34, 38, 41, 45, 48, 51 (back roll) for levels 0 to 5 |
| `test_staling_trims_intangibility_like_ultimate` | One fighter set into each dodge state (AIR_DODGE with `dodged` 1 and 2), `dodge_stale` 0 to 5 | The intangible frames (`_dodge_window()` + 1), first and last, levels 0 to 5: ROLL_F (4, 15), (4, 14), (5, 14), (6, 14), (7, 14), (8, 14); ROLL_B (5, 16), (5, 14), (6, 14), (7, 14), (8, 14), (9, 14); SPOT_DODGE (3, 17), (3, 16), (4, 16), (4, 16), (5, 16), (6, 17); the neutral air dodge (3, 29), (3, 28), (4, 28), (4, 27), (5, 27), (6, 27); with a direction (3, 21), (3, 20), (4, 20), (4, 19), (5, 19), (6, 20) |
| `test_air_dodge_once_per_airtime` | | A second Shield press in the same airtime does nothing. It works again after landing, after a ledge grab and after being hit |
| `test_directional_air_dodge_moves_and_has_more_landing_lag` | High in the air, fresh; the stick at (127, 0) when Shield is pressed | `kb_angle` 0. On `state_frame` 0 to 3 `x` moves −1680, −1200, −720 and −240, and `y` not at all. On 4 to 10 `x` moves 2249, 2009, 1769, 1529, 1289, 1049, 809, and `y` not at all. After 10: `kb_speed` 0, `vx` 696, `vy` 0; on 11 he moves (691, 52). With `dodge_stale` set to 5 first, `x` has moved −3840 + 7133 after `state_frame` 10, with `vx` 464. Started 1 px above the floor with the stick at (127, 127): lands on `state_frame` 5 with `land_lag` 19 and `vx` 1071. With the stick at (0, 127): `land_lag` 19 and `vx` 0. A neutral air dodge's landing, from 4 px up: `land_lag` 10 |
| `test_directional_air_dodge_grabs_a_ledge_from_frame_25` | Placed so the ledge grab test would pass on every frame from `state_frame` 15 | He grabs on `state_frame` 24, not before. With a neutral air dodge from its own spot, (80, 83) px, he grabs only after it ends, on the step after its `state_frame` 46 (a neutral dodge falls about 137 px, so the directional spot cannot work) |
| `test_directional_air_dodge_distance_per_direction` | From `f.spawn(240, -40)` (240 px over the stage), one run per stick: (127, 0), (90, −90), (0, −127), (−90, −90), (−127, 0), (−90, 90), (0, 127), (90, 90) | After `state_frame` 10 he is 6863 sub-pixels (26.8 px) along the stick, 4852 each way on the diagonals. Free (AIR) on step 79 sideways, 91 at 45° up, 103 up, 72 at 45° down and 64 down, and then, in sub-pixels right and up: (±42 812, −54 756), (±28 099, −50 108), (0, −53 137), (±25 591, −59 252), (0, −55 163) |
| `test_directional_air_dodge_has_no_gravity_until_its_slide_ends` | From `f.spawn(240, -40)`, the stick at (0, −127) | Upward moves on steps 0 to 10: −1680, −1200, −720, −240, 2249, 2009, 1769, 1529, 1289, 1049, 809 (no gravity); on 11 to 25: 644, then 52 less each step, to −84. His top is 11 179 sub-pixels (43.7 px) up |
| `test_directional_air_dodge_carries_its_end_speed` | From `f.spawn(240, -40)`, the stick at (127, 0), then neutral; from step 11 the stick at (−127, 0) | `x` moves 691, then 5 less each step, to 631 on `state_frame` 11 to 23 (air friction alone: the stick does nothing yet), then 589, 547, 505 and 463 on 24 to 27 (drift, 42 a step); still AIR_DODGE |
| `test_a_waveland_after_the_slide_keeps_the_speed_it_carried` | From `f.spawn(240, 150)` (50 px over the stage), the stick at (127, 0) | LANDING with `land_lag` 15 and `vx` 493 (85 % of the 581 he carried); 20 steps later IDLE with `vx` 0, 1964 sub-pixels (7.7 px) further on |
| `test_a_dodge_that_lands_in_its_wind_up_slides_the_way_the_stick_points` | From `f.spawn(240, 199)` (1 px over the stage), the stick at (90, -90) | The wind-up takes him down on the first step: LANDING with `vx` `WAVELAND_MAX`, forward, and 30 steps later he is further forward; the wind-up's own speed is not kept (it slid him 38.8 px backward) |
| `test_a_neutral_air_dodge_drifts_from_frame_20` | From `f.spawn(240, -40)`, Shield alone; two runs: standing still with the stick at (127, 0) from the second step, and at `vx` 647 with the stick neutral | `vx` after `state_frame` 17 to 22: 0, 0, 42, 84, 126, 168; and 647, 647, 642, 637, 632, 627 |
| `test_a_dash_shield_rolls` | Shield pressed on DASH's `state_frame` 0, …, 6, one run each | On 0 to 4: ROLL_F in the dash direction on that step. On 5 and 6: still DASH, no shield |
| `test_jump_out_of_shield` | | A Jump press in SHIELD gives JUMPSQUAT on that step. A Jump press on SHIELD_DROP's `state_frame` 5 gives JUMPSQUAT on that step. Jump and Attack together in SHIELD give a short-hop aerial |
| `test_up_smash_out_of_shield` | | The up-smash input of §2.4 in SHIELD and on SHIELD_DROP's `state_frame` 5 gives `usmash` on that step. A plain Attack press in SHIELD changes nothing |
| `test_a_hit_that_misses_the_bubble_hits_the_body` | T shields with `shield_hp` set to 1000 (bubble radius 4 px); A's `dtilt` reaches T's feet | A `hit` event and no `shield_hit`; T is in HITSTUN or TUMBLE. With a full shield the same hit gives a `shield_hit` |
| `test_the_shield_tilts_but_not_in_shieldstun` | T in SHIELD; the stick moved right slowly (60 for 5 steps, then 127), so no dodge flick | `tilt_x` is 2048 and `shield_circle().x == x + 2048`; no roll. After a shield hit, with the stick moved full left, `tilt_x` stays 2048 until the step SHIELD_STUN ends, then is −2048 |
| `test_a_flick_under_the_lock_does_not_roll_when_the_lock_opens` | T facing right, A far away, two runs. Shield and Special held 6 frames; in the second run `block(12, 0)` (a blocked hit) here; then the stick at (127, 0) with both held for 6 frames; then Special let go, Shield and the stick held for 20 frames | In both runs no ROLL_F on any of the 20 frames; at the end SHIELD with `tilt_x` 2048 (the full audit's DEFENCE-3) |
| `test_a_locked_shield_only_tilts` | (a) T, facing right with A far away, holds Shield and Special for 10 frames, then the stick goes from 0 to (127, 0) in one frame, Shield and Special still held. (b) The same with Grab instead of Special. (c) Shield and Special held, `TAP_JUMP` on, the stick from 0 to (0, −127) in one frame. (d) As (a) with only Shield held | (a), (b): SHIELD on the flick's step and the next, `tilt_x` 2048, no roll. (c) SHIELD, `tilt_y` −2048, no JUMPSQUAT. (d) ROLL_F on the flick's step |
| `test_the_right_stick_dodges_out_of_shield` | T, facing right with A far away, holds Shield for 10 frames. Then one frame of Shield + `SMASH` with each right-stick direction (one run each), Shield held after | The press step is still SHIELD (a Smash press is never used on its own frame, §2.3). The next step: `C_RIGHT` ROLL_F, `C_LEFT` ROLL_B, `C_DOWN` SPOT_DODGE, `C_NONE` ROLL_F, `C_UP` ATTACK with `move` = `usmash` (fixture moves) |
| `test_the_attacker_is_pushed_back_by_a_blocked_hit` | A's `ftilt` on T's shield, A on the left | When the hit lands, A's `rebound` is −(`damage` × 214 / 10000 + 13) (`damage` from the event). On his first step after the freeze `x` moves by that on top of his own movement. After each step it is 60 nearer 0, and it stops at 0 |
| `test_ten_blocked_hits_let_a_dodge_cut_shieldstun` | (a) T's `guard_hits` set to 8, then one blocked hit. (b) Set to 9, then one blocked hit. A dodge flick toward A during the shieldstun each time | (a) The roll waits until the shieldstun ends. (b) ROLL_F on the first step after the flick that is not frozen, and `intangible()` on every step from its `state_frame` 0 to 14 |
| `test_shield_sdi_moves_sideways_without_a_wait` | T, on the right, blocks A's `fsmash` id 0 (both frozen 10, Example 3). T's stick (127, 0) on frozen steps 1, 3, 5, 7 and 9, neutral on 2, 4, 6, 8 and 10 | T's `x` moves +706 (1071 × 66 / 100) on steps 2, 3, 5, 7 and 9 (+3530 in all), and `y` never moves. The attacker does not move |
| `test_two_shield_hits_on_one_frame_keep_the_larger_shieldstun` | Three fighters: player 0's `jab1` and player 2's `ftilt` reach player 1's shield on the same frame | `shield_hp` fell by both `damage × 119 / 100` and that frame's drain. `stun` and `vx` are the `ftilt`'s (`Combat.shieldstun`, `Combat.shield_push`, its side) |
| `test_a_hit_attacker_gets_no_rebound` | Three fighters, set directly, the frame before both hits. (a) Player 1 in SHIELD at (285, 200) facing left, full shield, Shield held; player 2 at (240, 200) facing right, in `ftilt` at `state_frame` 7; player 0 at (225, 200) facing right, in `jab1` at `state_frame` 3 (its reach stops short of the bubble). (b) The same with players 0 and 2 swapped | On the next step the `ftilt` lands on player 1's shield and the `jab1` hits the `ftilt`'s attacker. (a) Player 2 is in HITSTUN with `rebound` 0. (b) Player 0 is in HITSTUN with `rebound` 0, whatever the order the targets are applied in |
| `test_the_shield_does_not_slide_off_an_edge` | T shields 2 px from the edge; A's `fsmash` pushes him toward it | T stays on the ground in SHIELD_STUN with `x` on the edge |
| `test_a_lying_fighter_is_locked_twice_then_hit_normally` | T in KNOCKDOWN (as in `test_lying_lasts_the_bound_and_220_frames_then_gets_up`) at `state_frame` 10; A's jab combo, from a copy of the fixture with the jab hitboxes at y −6: the shipped ones (y −24, lowest point 16 px up) pass over the Lie hurtbox, whose top is 12 px up (§12.1) | `jab1`: DOWN_DAMAGE, `locks` 1, still on the ground, `stun` (the down timer) not reset. `jab2`: DOWN_DAMAGE, `locks` 2. `jab3`: not a lock (HITSTUN or TUMBLE). With no third hit, DOWN_DAMAGE ends in KNOCKDOWN at `state_frame` 25 |
| `test_a_strong_flat_hit_on_a_lying_fighter_launches_at_32` | T in KNOCKDOWN at 150.0 %; a copy of the fixture with `fsmash`'s angle set to 0 and its hitboxes at y −6 (the shipped ones, lowest point 13 px up, pass over a lying fighter); check first that `Combat.knockback` gives 120000 or more | T is in TUMBLE, off the ground, with `kb_angle` 3200 (14800 when A faces left) |

**`test_movement_parity.gd`** (new). It uses the same `before_each` and helpers as `test_movement.gd`: `Sim.new(1, 1, 99)`, then `_hold(N, 10)`, so the fighter stands at x 150 facing 1. Copy the helpers `_in`, `_hold`, `_wait_for`, `_jump_arc` and `_hang_left`. `(sx, sy)` below means `_in(0, sx, sy)` held for one frame unless a count is given.

| Test | Setup | Exact assertion |
|---|---|---|
| `test_walk_speeds_up_by_how_far_the_stick_is_pushed` | (64, 0) held 4 frames | `vx` after frames 1 to 4: 96, 192, 288, 311. State WALK, `facing` 1 |
| `test_standing_turn_takes_4_frames_at_30_percent_accel` | (64, 0) 6 frames, then (−64, 0) held | Frames 1 to 4 of the turn: TURN, `facing` −1, `vx` 283, 255, 227, 199. Frame 5: WALK, `vx` 103 (still braking) |
| `test_a_dash_flick_during_a_turn_dashes` | (−50, 0), then (−127, 0) twice | After the first: TURN, `facing` −1. After the second: DASH, `vx` 0. After the third: `vx` −1037 |
| `test_dash_back_stands_still_three_frames` | (−127, 0) held 13 frames | Frames 1 and 2: TURN_DASH, `vx` 0, `facing` −1. Frame 3: DASH, `vx` 0. Frame 4: `vx` −1037. Frame 12: DASH. Frame 13: RUN |
| `test_dash_back_windows` | (a) (127, 0) 4 frames, then (−127, 0): the back flick lands on the dash's `state_frame` 4. (b) (127, 0) 5 frames, then (−127, 0): on `state_frame` 5, the window's last frame. (c) (127, 0) 6 frames, then (−127, 0) held 5 frames: pushed on `state_frame` 6. (d) (127, 0) 6 frames, then (−50, 0), (−80, 0) and (−127, 0) 3 frames: 108 reached on `x_age` 3, no dash flick. (e) (127, 0) 6 frames, neutral 4, then (−127, 0): a fresh flick on `state_frame` 10 | (a) TURN_DASH. (b) TURN_DASH. (c) DASH on the dash's `state_frame` 6 to 9; TURN_DASH on its `state_frame` 10 (the dash ends; the flick waited in the dash buffer, §4.5). (d) DASH on 6 to 9; TURN on 10 (no flick waiting). (e) DASH through `state_frame` 9; TURN_DASH on `state_frame` 10 |
| `test_dash_holds_its_speed_then_eases_to_the_run` | (127, 0) held 11 frames | `vx` by the dash's `state_frame`: 0 → 0; 1 to 5 → 1037; 6 → 982; 7 to 9 → 943. Frame 11: RUN, `vx` 943 |
| `test_a_dash_out_of_a_landing_skips_five_frames` | `f.spawn(150, 150)`. Neutral until LANDING. Neutral `f.land_lag - 1` frames, then (127, 0) | That frame: DASH, `state_frame` 5, `vx` 1037. 5 frames later: RUN (stick held) |
| `test_a_dash_flick_waits_9_frames_10_when_held` | `f.spawn(150, 150)`, neutral until LANDING, then `f.land_lag = 20`. (127, 0) k steps before the step the landing ends on, then held, or neutral after 1 frame: (a) tapped, k = 8. (b) tapped, k = 9. (c) held, k = 9. (d) held, k = 10 | On that step: (a) DASH, `state_frame` 5 (out of a landing). (b) IDLE. (c) DASH. (d) WALK: a held stick walks |
| `test_letting_go_of_a_run_skids_17_frames` | (127, 0) 15 frames (RUN). (a) (95, 0) once. (b) Again from a fresh run: neutral 18 frames | (a) RUN. (b) After 17: SKID, `vx` 8. After 18: IDLE, `vx` 0 |
| `test_a_skid_allows_a_new_dash_from_its_7th_frame` | Run, neutral 5 frames (SKID `state_frame` 0 to 4), then (127, 0) held | `state_frame` 5: SKID. `state_frame` 6: DASH (the lockout ends; the flick waited, §4.5) |
| `test_a_press_in_the_skids_lockout_dashes_when_it_opens` | Run, neutral once (SKID `state_frame` 0), (127, 0) on `state_frame` 1, then (a) held, (b) neutral | `state_frame` 2 to 5: SKID. `state_frame` 6: DASH at `state_frame` 0, the run's facing |
| `test_a_buffered_dash_spends_its_flick` | Run, neutral once, (127, 0) 6 frames, 10 more, then Shield with (127, 0) twice | DASH at `state_frame` 0 (from the skid's `state_frame` 6), then RUN, SHIELD, and SHIELD again: no forward roll |
| `test_a_tapped_dash_flick_ends_an_attack_at_iasa` | With moves: (101, 0) and Attack from standing (`ftilt`: `iasa` 26, `len` 30); neutral until `state_frame` 22, (127, 0) once, neutral 3 | DASH at `state_frame` 0: at `iasa` the waiting dash flick is an action (§4.4) |
| `test_a_push_the_other_way_drops_a_waiting_dash` | `f.spawn(150, 150)` facing right, neutral until LANDING, `f.land_lag = 20`. (a) Neutral until `state_frame` 16, (127, 0) once, then (−60, 0) 3 steps. (b) Neutral until `state_frame` 15, (127, 0), neutral, (−127, 0), neutral 2. (c) As (a), but (−30, 0) once, then neutral 2 | (a) TURN when the landing ends: the push back dropped the dash on its second frame. (b) TURN_DASH: the newest flick. (c) DASH facing right: a one-frame snap-back past the centre keeps it |
| `test_a_run_turnaround_spends_its_flick` | `run_turn_brake` 1000 (a 2-frame turnaround). Run, (−127, 0) once, neutral 8 | RUN_TURN facing −1, then IDLE: no dash |
| `test_run_turnaround_turns_at_once_and_jumps_backward` | Run; (−127, 0); `_in(J)`; neutral 3 | After (−127, 0): RUN_TURN, `facing` −1, `vx` 927. After J: JUMPSQUAT. After 3: AIR, `facing` −1, `vx` 609 |
| `test_run_turnaround_brakes_to_zero_then_runs` | Run; (−127, 0) held 11 frames | Frame 9: RUN_TURN, `vx` 47. Frame 10: RUN, `vx` 0. Frame 11: `vx` −83 |
| `test_a_jump_keeps_part_of_the_run` | Run; then (a) `_in(J)`, neutral 3. (b) `_in(J, 127, 0)`, (127, 0) 3 | (a) AIR, `vx` 622. (b) AIR, `vx` 696 |
| `test_double_jump_takes_90_percent_of_the_air_speed` | J 4 frames, neutral 10, then `_in(J, -127, 0)` | That frame: `vx` −624 (−582 from the jump, then one frame of drift), `facing` 1, `jumps_left` 0 |
| `test_drift_above_the_target_slows_only_by_air_friction` | `f.spawn(250, 200)`, neutral 10, (127, 0) held until AIR, then neutral 3 | `vx` after the neutral frames: 938, 933, 928 |
| `test_a_slow_walk_teeters_at_the_edge` | `f.spawn(370, 200)`, neutral 10, (64, 0) 30 frames; then (94, 0) 10 frames; then (95, 0) | After the 30 (he reaches the edge on the 18th): TEETER, `x == sim.stage.floor_right`, `vx` 0. After the 10: TEETER. After (95, 0): AIR |
| `test_a_dash_and_a_landing_stop_at_the_edge` | (a) `f.spawn(370, 200)`, neutral 10, (127, 0) held. (b) `f.spawn(350, 196)`, `f.vx = 1000`, neutral 40 | (a) On the dash's `state_frame` 9: DASH, `x == floor_right`, `vx` 0. On its `state_frame` 10: AIR (the run goes off). (b) `ground` 0, `x == floor_right`, `vx` 0, IDLE |
| `test_states_that_slide_off_an_edge` | Set directly, one run per state: on the floor (`ground` 0), `x` = `floor_right` − 256, `vx` 512, `state_frame` 0, then one neutral step. KNOCKDOWN (`stun` 100), DIZZY (`stun` 1000), BREAK_DOWN, DIZZY_END, GETUP; HITSTUN with `stun` 10; DOWN_DAMAGE (`stun` 100); ATTACK with `move` `ftilt` (a sim made with the fixture moves) | The first five: AIR, `ground` −1, `vx` 457 (512 less traction). HITSTUN: still HITSTUN, `ground` −1, `stun` 9. DOWN_DAMAGE: TUMBLE, `ground` −1, `stun` 0. ATTACK: still ATTACK, `ground` 0, `x == floor_right`, `vx` 0 |
| `test_crouch_needs_84_and_never_comes_from_a_run` | (0, 83); (0, 84). Then run, and (127, 127) | (0, 83): IDLE. (0, 84): CROUCH. (127, 127) in RUN: RUN |
| `test_platform_drop_needs_87_within_6_frames` | With the three thin platforms of `tests/core/stage_fixture.gd`: `f.spawn(160, 140)`, neutral 20: standing on the left platform (`ground` 1). (a) (0, 86), then neutral, then (0, 87). (b) The same spawn, then (0, 40) 5 frames, (0, 127). (c) The same spawn, then (0, 40) 6 frames, (0, 127) | (a) CROUCH with `ground` 1; then AIR. (b) AIR (`y_age` 6). (c) CROUCH (`y_age` 7) |
| `test_holding_down_falls_through_thin_platforms` | With the fixture's thin platforms, `f.spawn(160, 120)`: (a) (0, 127) held 40 frames. (b) (0, 86) held 40 frames | (a) `ground` 0. (b) `ground` 1 |
| `test_light_and_heavy_landings` | `_jump_arc(Fighter.JUMPSQUAT_FRAMES)`; `_jump_arc(10)`; `_jump_arc(Fighter.JUMPSQUAT_FRAMES, true)`. Each returns on the landing step | After each: LANDING, `land_lag` 2, 4, 4 (`top_fall` was 1, 12, 7) |
| `test_airtime_counts_only_in_the_air` | Neutral 200 frames | `airtime` 0 |
| `test_a_fast_fall_needs_a_fall` | (a) `f.spawn(240, 100)` (`vy` 0), then (0, 127) held 2 frames. (b) `_hang_left()`, drop with (0, 127) held 3 frames, neutral, (0, 100), neutral, (0, 108) | (a) After 1: `fast_fall` 0. After 2: 1. (b) `fast_fall` stays 0 through (0, 100) (the drop's flick was spent, and 100 < 108); 1 after (0, 108) |
| `test_the_ledge_lockout_after_a_hit_keeps_the_normal_fast_fall` | `f.spawn(240, 100)`, neutral 2, then `ledge_cooldown` 30 (a hit's lockout) and `ledge_drop` 1 (a drop's countdown ending this step) set directly, (0, 100) | `fast_fall` 1: the normal flick (84 within 4) |
| `test_grab_only_while_moving_down` | `f.spawn(82, 230)`, `f.vy = -520`, neutral | After 10 frames (the 10th has `vy` 0 and no movement): AIR. After 11: LEDGE_HANG |
| `test_the_reach_is_16_u_in_front_and_9_6_u_behind` | Falls from rest with his feet 30 px above the left ledge's top, `out` px off its corner | Facing the stage: 33 px out grabs on step 22, 34 never does. Facing away: 20 px grabs, 21 never does; a grab from behind turns him to the stage |
| `test_from_above_he_is_caught_as_his_feet_pass_16_px_below_the_ledge` | 30 px out, feet 30 px above the top, falling, neutral | LEDGE_HANG; on the step before, his feet were less than `GRAB_TOP` below the top |
| `test_from_below_a_double_jump_that_peaks_in_the_box_grabs_on_its_way_down` | 30 px out, feet 110, 116, 118 and 122 px below the top, one double jump, then neutral | An apex inside the box grabs 1 or 2 steps after it; the 122 px one peaks under the box and never grabs |
| `test_rising_through_the_box_never_grabs` | 20 px out, feet 58 px below the top, `vy` −900, neutral | No grab on any step inside the box's height while not moving down; LEDGE_HANG on step 18, the first step down |
| `test_a_ledge_roll_spends_the_push_held_with_shield` | `_hang_left()`, then Shield with (127, 0), (−127, 0) or (0, 127) held | LEDGE_ROLL, then SHIELD when it ends, never ROLL_F, ROLL_B or SPOT_DODGE |
| `test_the_grab_snaps_over_two_frames` | `f.spawn(80, 205)`, neutral until LEDGE_HANG | That frame: `f.y < sim.stage.floor_y + Fighter.HANG_Y`. Next frame: `f.y == floor_y + HANG_Y`, `f.x == ledge_x(0) - HANG_X` |
| `test_holding_down_past_84_refuses_the_grab` | `f.spawn(80, 205)`: (a) (0, 83) held until LEDGE_HANG or 30 frames. (b) (0, 84) held 15 frames (longer reaches the blast zone at 330 px) | (a) LEDGE_HANG. (b) AIR |
| `test_regrabs_wait_longer_and_their_getups_decay` | `Fighter.ledge_wait(n)` for n = 1 to 7; `Fighter.getup_decay(33, n)` for n = 1 to 5. Then `_hang_left()`; (−127, 0), `_in(J)`, `_wait_for(S.LEDGE_HANG, 120)` (grab 2); neutral 25; (−127, 0), `_in(J)`, `_wait_for(S.LEDGE_HANG, 120)` (grab 3); neutral 18, (127, 0), neutral, (127, 0) | 19, 19, 20, 22, 23, 25, 25. 33, 26, 16, 0, 0. After the first push: LEDGE_HANG. After the second: LEDGE_CLIMB, `invuln` 16 |
| `test_hang_timeout_tumbles` | `_hang_left()`, neutral 370, then neutral 1 | After 370: LEDGE_HANG. Then: TUMBLE, `stun` 0, `ledge_cooldown` 44, `invuln` 0, `ledge` −1 |
| `test_climb_is_not_buffered_but_jump_is` | (a) `f.spawn(80, 205)`, `_wait_for(LEDGE_HANG, 30)`, neutral 10, (127, 0) held 30, neutral, (127, 0). (b) The same grab, neutral 15, `_in(J)`, neutral 3 | (a) LEDGE_HANG after the 30; LEDGE_CLIMB after the last push. (b) LEDGE_JUMP on `state_frame` 19 |
| `test_tap_up_is_a_ledge_jump_and_a_slow_push_climbs` | (a) `_hang_left()`, (0, −127). (b) `_hang_left()`, (0, −40) 3 frames, (0, −127) | (a) LEDGE_JUMP. (b) LEDGE_CLIMB |
| `test_ledge_jump_rises_its_own_height_and_lands_on_the_stage` | `_hang_left()`, `_in(J)`, neutral 60 | The lowest `f.y` seen is `sim.stage.floor_y + Fighter.HANG_Y - 20440` exactly. After each LEDGE_JUMP frame with `f.y <= floor_y`, `vx` is 321 (lower, the stage's side holds him: §4.7.8). `ground` 0 at the end |
| `test_trump_lockout_is_44_frames` | `_hang_left()`, `f.trumped(sim.stage)` | `ledge_cooldown == Fighter.LEDGE_REGRAB` (44) |
| `test_respawn_waits_for_the_platform_and_gives_invincibility` | `Sim.new(1, 1, 3)`, `f.spawn(240, 290)`, neutral until RESPAWN. (a) Then (0, 127) held. (b) Again, neutral throughout | (a) RESPAWN at `state_frame` 119; AIR at 120 with `invincibility` 120, `invuln` 0, `intangible()` false, `invincible()` true. (b) RESPAWN at 359; AIR at 360 with `invincibility` 60 |
| `test_the_respawn_platform_does_not_count_as_airtime` | `Sim.new(1, 1, 3)`, `f.spawn(240, 290)`, neutral until RESPAWN, then 360 neutral frames | AIR with `airtime` 0 on his first frame off the platform, 5 after 5 more (the full audit's MOVE-3) |
| `test_a_jump_off_the_respawn_platform_keeps_the_air_jump` | `_on_the_respawn_platform()`: `Sim.new(1, 1, 3)`, `f.spawn(240, 290)`, neutral until RESPAWN, then `RESPAWN_WAIT` neutral frames. Leave with (a) `_in(J)`, (b) a tap up with stick jump on (`InputFrame.pack(0, 0, -127, C_NONE, true)`), each held 1 or 12 steps; neutral past the buffer; then `_in(J)` | The leave step: AIR, `vy` −1343 (−`air_jump` + `gravity`, an air jump's first step), `jumps_left` 1. After the buffer: AIR, `jumps_left` 1. The next Jump: `vy` −1343, `jumps_left` 0 (the full audit's MOVE-2: before, the leave press was his air jump a step later) |
| `test_a_press_off_the_respawn_platform_acts_on_the_step_he_leaves` | `_on_the_respawn_platform()` (the fixture moveset for Attack). Leave with (a) Attack, (b) Shield, (c) (127, 0) | On the leave step: (a) AIR_ATTACK, `nair`, `state_frame` 0. (b) AIR_DODGE, `state_frame` 0, `dodged` 1. (c) AIR, `vx` 42 (`air_accel_base` + `air_accel_add`: one step of drift). `jumps_left` 1 in all three |
| `test_respawn_invincibility_loses_a_frame_for_every_two_waited_past_120` | `Fighter.respawn_invincibility(RESPAWN_WAIT + w)` for w = 0, 120, 121, 122, 123, 180, 239 and 240 frames after the platform's arrival | 120, 120, 119, 119, 118, 90, 60, 60 (§4.7.9; before, a straight line: 120, 90, 90, 90, 90, 75, 61, 60) |

**`test_match.gd`**

| Test | Proves |
|---|---|
| `test_a_ko_takes_a_life_and_clears_percent` | Also a `ko` event with the old position. `hitlag`, `kb_speed`, `stun` and `invincibility` are 0 after it; `stale`, `kb_from`, `fly_f`, `short_hop` and `sdi_buf` are 0 and `sdi_wait` is −1 |
| `test_every_fighter_starts_facing_the_middle` | `Sim.new(4, …)`; then `Sim.new(2, …)`, 30 neutral frames, both sticks pushed toward the other from the same frame | `facing` 1, −1, 1, −1 (players 1 to 4 at 150, 330, 210, 270 px); both reach dash speed on the same step (the full audit's MOVE-6) |
| `test_a_ko_clears_the_ledge_lockout_and_the_presses` | After `ko()`: `ledge_cooldown` 0, `ledge_drop` 0, `buffer` `BUFFER_EMPTY`; `x_age` is kept |
| `test_last_fighter_standing_wins` | `winner()` is −1, then the survivor; −2 on a double KO (the stand-in for Sudden Death, §1.3); −1 for ever with one fighter |
| `test_the_match_ends_at_the_last_ko` (replaces `test_the_winner_stays_the_winner`) | `Sim.new(2, 1, 1)`, no moves, 10 neutral steps. `fighters[0].spawn(560, 100)` (past the right line), one neutral step: a `ko` event for player 0, and `winner() == 1`. Then `s = save_state()`, and 60 steps of random inputs (every button bit, both sticks): on every step `events` is empty and `winner() == 1`; at the end `save_state()` equals `s` except index 0, which is `s[0] + 60` |
| `test_events_are_cleared_every_step_and_not_saved` | A's `jab1` on a standing victim (the common setup). On the hit step `events` holds its `hit` event; after the next step (both frozen, nothing new) it is empty. `save_state()` on the hit step equals `save_state()` taken again after `events.clear()`. After `load_state()`, `events` is empty |
| `test_replay_with_attacks_gives_the_same_checksum_twice` | 1800 frames of seeded random inputs on **every button bit** (`JUMP_BOTH` included), both sticks and the right-stick direction, with `TAP_JUMP` on for fighters 0 and 2; 4 fighters, Lives 9, the fixture moveset, run twice: same checksum and state. The four start within 40 px of each other, and the test first asserts that the script really fights: at least 10 `hit` events, 1 `shield_hit` and 1 `ko` (choose the seed and the press rates so it does). This is "the fight script" below |
| `test_rollback_on_every_frame` | The fight script, 600 frames. Every frame: save, step, note the checksum, load, step again with the same input: the same checksum. This is rollback at its worst |
| `test_a_fresh_sim_loaded_mid_fight_stays_in_step` | The fight script. Every 97 frames: make a **new** `Sim` with the same tuning and moves, `load_state()` into it, step both for 60 frames with the same inputs, compare the checksum every frame. A new object has no leftovers, so this catches state kept outside `FIELDS` (an `_` variable or a Sim variable that carries over), which loading into the same object hides |
| `test_every_public_fighter_variable_is_a_saved_field` | Every script variable of `Fighter` whose name does not start with `_` is in `FIELDS`, by name. (The old round-trip test misses a variable that never changes during its run) |
| `test_save_and_load_mid_combo` | Save between `jab1` and `jab2` landing (both frozen), run on, load, run again: same checksum. Then the rollback test of `test_sim.gd` with the random attack script |
| `test_every_new_field_survives_save_and_load` | The check of `test_sim.gd`, after a fight, for all 31 fields of §7 |
| `test_step_with_fighting_fits_the_budget` | Under 1 ms a step, 4 fighters attacking |
| `test_movement_tests_still_pass_with_default_tuning` | Not a new test: the 34 old core tests, run with the nine edits of §3.4 step 2 and nothing else. Listed so nobody forgets |

**`test_getup.gd`** (new; fixture moves; fighter 0 set lying in KNOCKDOWN, the others out of reach)

| Test | Proves |
|---|---|
| `test_the_bound_takes_no_option` | Presses and held pushes of every kind on `state_frame` 1 to 24: still KNOCKDOWN |
| `test_a_press_in_the_bounds_last_frames_comes_out_on_its_end` | Attack pressed `buffer` − 1 frames before the bound's end: the getup attack on `state_frame` 25. One frame earlier: it has expired, still lying |
| `test_a_stick_held_through_the_bound_rolls_on_its_end` | Stick at 127 from the landing: GETUP_ROLL_F on the step `state_frame` would be 25 |
| `test_attack_or_special_held_through_the_bound_is_the_getup_attack_on_its_end` | Attack, then Special, held from `state_frame` 1: the hold rule (§4.5) keeps the press, ATTACK `getup_attack` on the step `state_frame` would be 25 |
| `test_attack_special_or_smash_while_lying_is_the_getup_attack` | Attack, Special, and Smash with `C_LEFT` (a frame later), both facings: ATTACK `getup_attack` at `state_frame` 0, facing kept, intangible to 24, IDLE at 45 |
| `test_the_getup_attack_hits_behind_then_in_front` | Fighters 24 px behind and in front: hit on `state_frame` 18 (behind) then 23 (in front), each launched away from him |
| `test_a_sideways_push_while_lying_is_a_getup_roll` | Forward and back pushes, both facings: GETUP_ROLL_F or _B with facing kept, intangible to 20 or 21, moves `roll_distance` that way, IDLE at 35 |
| `test_a_getup_roll_spends_its_flick` | Shield and (127, 0), or (127, 127), held from `state_frame` 30: GETUP_ROLL_F, then SHIELD when it ends, not a second roll or a spot dodge from the same push |
| `test_up_while_lying_is_the_neutral_getup` | Stick up, Shield with up, and (20, −127): GETUP, intangible to 21, IDLE at 29 |
| `test_small_pushes_down_shield_and_jump_leave_him_lying` | ±24 sideways, −24 up, down, Shield, Jump, Grab, Taunt: still lying |
| `test_a_push_of_exactly_getup_stick_acts` | (25, 0): GETUP_ROLL_F; (0, −25): GETUP |
| `test_the_options_go_in_ultimates_order` | Attack with a push: the getup attack; Special up-back: the getup attack; up-forward: a forward roll; up-back: a back roll |
| `test_a_smash_press_with_a_push_is_the_getup_attack_a_step_later` | Smash with (±127, 0) held from `state_frame` 30: still lying on that step, the getup attack facing 1 on the next; held 60 steps more, no other attack |
| `test_a_smash_press_in_a_getup_rolls_first_steps_is_used_up` | D held from `state_frame` 30 for 1, 2 or 3 steps, then Smash with D held: a getup roll; held on 45 steps, no attack after a lead of 1 or 2, `fsmash` after a lead of 3 |
| `test_an_option_on_the_timers_last_frame_beats_the_forced_getup` | On `state_frame` 245, where the timer runs out: a push rolls; nothing pressed: GETUP; a new Smash press, alone or with a push: still lying on 245, the getup attack on 246 |
| `test_with_no_moves_attack_special_and_smash_do_nothing` | No moves (§8.2): Attack, Special or Smash on `state_frame` 30: still lying |
| `test_a_lock_leaves_every_option_open` | A lock ends at `state_frame` 25; a back push then rolls at once |
| `test_a_lock_ends_into_a_getup_option_on_the_same_step` | DOWN_DAMAGE on its last step, four runs: Attack pressed, the stick at (127, 0), at (−127, 0), at (0, −127) on that step | ATTACK (the getup attack), GETUP_ROLL_F, GETUP_ROLL_B, GETUP, each with `state_frame` 0 after that one step (the full audit's DEFENCE-5) |
| `test_a_getup_roll_stops_at_the_edge` | Lying 10 px from the edge, rolling toward it: grounded the whole roll, never past the edge |

**`test_walk_off.gd`** (new; `Sim.new(1, 1, 3, null, null, [], stage_id)`, 10 neutral frames first; §1.3, §4.7.5)

| Test | Proves |
|---|---|
| `test_each_stage_builds_its_layout` | Stage id "", colosseum, swamp and an unknown "moon": main platform [90, 200, 390, 240] px, no thin platforms, not a walk-off, blast lines −60, 540, −70, 330 px. Causeway: [0, 200, 480, 240], none, a walk-off, −150, 630, −70, 330; the spawn stands on its floor |
| `test_a_walk_or_a_run_goes_off_either_end_of_the_causeway` | Both ends. Standing 20 px in, the push raised over 3 frames to 64, 94 or 127, then held 80: he leaves the floor and is past the end, not teetering. From 150 px in, 127 held: a RUN that goes off (AIR). A SKID 1 px from an end sliding out at 512: stops there in IDLE, `vx` 0 |
| `test_the_causeways_ends_are_no_ledges` | Both ends. Spawned 10 px past an end and 5 px under the floor's top, facing it, 60 neutral frames: never LEDGE_HANG, and he falls below 260 px. The colosseum from the same place: LEDGE_HANG within 30 |
| `test_the_causeways_side_lines_ko_only_past_them` | Both sides. In the air 100 px past an end (past the usual lines): one step, no Life lost; 1 sub-pixel past the causeway's line: one step, a Life lost |

### Track B

| File | Test | Proves |
|---|---|---|
| test_content.gd | `test_moves_file_loads_without_errors` | `Moves.from_file()`: `errors` is empty and `list.size() == 16` |
| | `test_every_move_agrees_with_timings_json` | For all 16: same `len`; hitbox frames joined = `active`; same `charge` |
| | `test_every_move_is_well_formed` | The loader's checks of §8.3 (with `id`, `flip`, `x2`/`y2` and `next_from_whiff`), plus `kind` right for each name, aerials only in the `air` list of `timings.json`, and each move's `flip` as Ultimate sets it: `"F"` on every hitbox of `jab1`, `jab2`, `jab3`, `ftilt`, `dash_attack`, `fsmash` and `fair`; `"B"` on `bair`; `"POS"` on the rest |
| | `test_moves_sit_in_the_sword_bands` | Every move inside its band (the table below) |
| | `test_tuning_file_has_every_key_once` | The 101 keys of `Tuning.KEYS`, no others; every field present; `min ≤ value ≤ max`, `min ≤ default ≤ max` |
| | `test_tuning_defaults_equal_the_code` | Each `default` = `Tuning.new()`'s value |
| | `test_forward_smash_kos_between_90_and_140_at_centre_stage` | See below |
| | `test_a_missed_smash_can_be_punished` | Every smash has `iasa` − last hitbox frame ≥ 20 |
| | `test_jab_combo_connects_at_every_range` | §14 target 1, exactly as below |
| | `test_short_hop_aerials_hit_a_standing_fighter` | §14 target 2, exactly as below |
| | `test_no_ground_attack_is_punishable_on_hit` | §14 target 4, exactly as below. Until the owner decides (§14), it checks `fsmash` from 10 % |
| | `test_tilts_start_combos` | §14 target 5, exactly as below |
| | `test_other_kill_moves_ko_in_their_bands` | §14 target 6, exactly as below. Lowest KO %: `usmash` 115 to 130, `dsmash` and `bair` 135 to 155 |
| | `test_a_blocked_smash_can_be_punished` | §14 target 7: for each hitbox of each smash, of `dash_attack` and of `jab3`, from the data: `iasa` − its first frame − its shieldstun − 12 ≥ 5 |
| | `test_a_held_shield_breaks_under_pressure` | §14 target 8, exactly as below (arithmetic, no sim) |

**The bands** (`test_moves_sit_in_the_sword_bands`). Source: a public datamine of Ultimate 13.0.1 (github.com/rubendal/ssbu), the move scripts and motion lists of 20 sword fighters: Byleth, Chrom, Cloud, Corrin, Dark Pit, Hero, Ike, Link, Lucina, Marth, Meta Knight, Mii Swordfighter, Mythra, Pit, Pyra, Roy, Sephiroth, Shulk, Toon Link, Young Link. Launching hitboxes only. Frames are in Ultimate's count (our frame + 1). Numbers are in our file's units: damage in tenths, hitlag in hundredths, `r` in px (Ultimate's size × 2.092). Both ends are inside. For each move:
- "First hit": its earliest `from` + 1.
- "FAF": `iasa` + 1, with 1 frame of slack at each end (reading the cancel frame as the FAF may be off by 1, and `jab1`'s FAF is 19 because `timings.json` fixes its `len` at 18).
- Every hitbox: `damage`, `bkb`, `kbg`, `hitlag` and `r` inside their columns; `angle` in "Angles" where that column is filled.
- Smashes: `charge` + 1 inside "Hold".
- Aerials: `landing_lag` 7 to 14 (MVP's band; Marth's and Ike's fit; the scan did not read landing lag); `autocancel_before` + 1 and `autocancel_from` + 1 inside the last column.

| Move | First hit | FAF | damage | bkb | kbg | hitlag | r | Angles | Hold | Autocancel before + 1 / from + 1 |
|---|---|---|---|---|---|---|---|---|---|---|
| jab1 | 2–7 | 20–30 | 15–75 | 15–55 | 10–60 | 70–180 | 3–10 | 38, 62, 69, 180, 361 | | |
| jab2 | 3–6 | 17–34 | 15–60 | 10–62 | 10–75 | 100–170 | 5–9 | 45, 180, 361 | | |
| jab3 | 3–7 | 31–45 | 30–70 | 50–75 | 50–160 | 150–220 | 5–15 | 30 to 70, 361 | | |
| ftilt | 6–15 | 26–45 | 20–135 | 20–55 | 20–105 | 60–130 | 4–13 | | | |
| utilt | 4–11 | 26–52 | 40–140 | 20–80 | 30–140 | 60–160 | 3–18 | 65 to 108 | | |
| dtilt | 3–13 | 20–43 | 30–110 | 15–90 | 25–90 | 70–130 | 2–11 | | | |
| dash_attack | 6–21 | 33–57 | 30–150 | 35–100 | 50–160 | 70–170 | 3–15 | | | |
| fsmash | 10–31 | 42–84 | 60–360 | 20–80 | 12–122 | 60–200 | 3–13 | | 3–25 | |
| usmash | 6–25 | 43–78 | 50–320 | 30–85 | 75–148 | 70–200 | 4–15 | 60 to 100 | 3–13 | |
| dsmash | 4–21 | 38–83 | 40–260 | 10–85 | 50–113 | 70–200 | 2–19 | 27 to 78, 361 | 1–9 | |
| nair | 4–13 | 36–60 | 30–110 | 10–105 | 30–150 | 70–180 | 5–27 | | | 2–10 / 16–54 |
| fair | 5–18 | 34–54 | 30–140 | 20–68 | 26–147 | 70–220 | 3–17 | | | 0–9 / 20–53 |
| bair | 6–19 | 25–55 | 40–150 | 10–80 | 60–198 | 70–200 | 3–17 | 28 to 72, 361 | | 0–7 / 26–47 |
| uair | 5–16 | 27–60 | 40–160 | 10–90 | 60–143 | 70–200 | 4–14 | 50 to 106 | | 2–11 / 16–56 |
| dair | 4–22 | 28–80 | 60–190 | 0–97 | 55–108 | 70–150 | 5–14 | | | 2–13 / 26–65 |
| getup_attack | 18–20 | 45–47 | 70 | 80 | 48 | 100 | 10–11 | 48 | | |

`getup_attack` is not a sword band: it is pinned to Mario's face-up getup attack ([05], §1.3), with the same 1 frame of slack on its first hit (Ultimate's 19) and FAF (46), and `r` 10 or 11 for its size 5 at 2.092 px a unit (10.46).

The KO test, exactly: 2 fighters, `Tuning.from_file()`, `Moves.from_file()`, Lives 9. Spawn the attacker at (215, 200) and the victim at (240, 200). Run 10 neutral frames so both stand. Then set the victim's `percent` to p × 1000 (after the spawn, because `spawn()` clears it). The attacker presses Smash with the right stick right (`C_RIGHT`, left stick neutral) for one frame, then nothing; the smash starts on the next frame. The victim gets neutral input. Run 300 frames. It counts as a KO if a `ko` event for the victim has `x` beyond the right blast zone or `y` above the top one. Falling off the bottom does not count. Find the lowest p from 50 to 200. Assert `90 ≤ p ≤ 140`. With the numbers of §3.2 the model gives 128.

The target tests, exactly. They share the KO test's set-up: 2 fighters, `Tuning.from_file()`, `Moves.from_file()`, Lives 9. The attacker is fighter 0 at (200, 200). The victim is fighter 1 at (200 + d, 200), or at (200 − d, 200) when he stands behind. Both face right (set `facing` = 1 after the spawn). Run 10 neutral frames so both stand, then set the victim's `percent` to p × 1000. "Frame 1" is the next step. "Set into a move" means: on the attacker, `state` = ATTACK, `move` = its id, `state_frame` = −1, `charge` = 0, `hit_mask` = 0, so the next step shows its frame 0 (no press, no smash window).
- **Target 1** (`test_jab_combo_connects_at_every_range`). For d = 0, 4, 8, …, 32 and 35, and p = 0, 60, 120 and 180: the attacker holds Attack on frames 1 to 60, then nothing. Run 120 frames. Assert exactly three `hit` events with `target` 1, with `move` `jab1`, `jab2`, `jab3` in that order. The model: all pass. `jab1` touches up to 37 px since the longer sword (§1.3) and misses at 38; `test_jab_combo_connects_at_the_longest_reach` finds that reach itself and checks the combo there and 1 px nearer (the full audit's DATA-5).
- **Target 2** (`test_short_hop_aerials_hit_a_standing_fighter`). p = 0. After the 10 frames set the victim's `invuln` to 600, so nothing connects and he stays put. Frame 1: Jump and Attack pressed. The left stick on frames 1 to 4 (the take-off is frame 4): (0, 0) for `nair`, (64, 0) for `fair`, (−64, 0) for `bair`; neutral after. Cases: `nair` at 0 and 20 px in front and 20 px behind; `fair` at 10, 25 and 40 px in front; `bair` at 15, 25 and 40 px behind. Count the steps on which the attacker is in AIR_ATTACK with that move and `Combat.touches(h, b)` holds for some `h` in `sim.hitboxes(0)` and `b` in `sim.fighters[1].hurtboxes()`. Assert 2 or more.
- **Target 4** (`test_no_ground_attack_is_punishable_on_hit`). For each hitbox entry `n` of `jab1`, `jab2`, `jab3`, `ftilt`, `utilt`, `dtilt`, `dash_attack`, `fsmash`, `usmash` and `dsmash`, at p = 0, 30, 60, 100 and 150 (and 5 to 25 in steps of 5 for `fsmash`): the victim stands in front, or behind when the entry's `x` is below 0. Take the smallest d from 0 to 80 at which the first `hit` event has this `n`; assert there is one. Set the attacker into the move on frame 1 and give him neutral input after. The victim holds Attack from the step after the hit (left stick neutral), so he attacks on his first free step. Run up to 600 frames. **A** = N + H + `iasa` − m, where N is the hit step, H the attacker's `hitlag` after it and m his `state_frame` on it: the step on which his move reaches `iasa` (§4.1; a move whose `iasa` equals its `len` leaves ATTACK on that step). **V** = the first step on which the victim is in ATTACK or AIR_ATTACK. A step that he begins in TUMBLE, or in HITSTUN with `stun` 0, and ends in LANDING is also V: his aerial landed on its first frame (§4.3), and holding Attack starts no other (§4.5). A `ko` event for the victim first passes the case. L = A − V. G = the distance between their `x` after step V, in whole px (cut). **K** = 6 if the victim is in AIR_ATTACK or LANDING after step V (an aerial's 6th frame); else 5 + the dash frames, ceil((G − 36) / 4) when G is over 36 and 0 otherwise (a jab's 5th frame, 36 px reach, after a dash of 4 px a frame). Assert K > L: his answer would not land before step A. This is a stand-in count, not a sim of the dash. Until the owner decides (§14), skip `fsmash` at 0 and 5 %.
- **Target 5** (`test_tilts_start_combos`). For `dtilt` and `utilt`, d = 10, p = 0, 30 and 60: set the attacker into the move on frame 1, then neutral input. The victim holds Attack from the step after the hit. A and V as for target 4. Assert V − A ≥ 6, and that the victim's `x` after step A differs from his `x` after the hit step by under 20 × 256.
- **Target 6** (`test_other_kill_moves_ko_in_their_bands`). The KO test above with these changes. `usmash`: the attacker at (230, 200), the right stick up (`C_UP`). Assert 115 ≤ p ≤ 130 (model 125). `dsmash`: the right stick down (`C_DOWN`). Assert 135 ≤ p ≤ 155 (model 145). `bair`: after the 10 frames call `fighters[0].spawn(265, 170)` (in the air, facing right, 25 px in front of the victim, falling); on frame 1 he presses Smash with the right stick left (`C_LEFT`), which gives `bair` and keeps his facing. A KO beyond the left line counts. Assert 135 ≤ p ≤ 155 (model 136; a short-hop `bair` would give 160).
- **Target 8** (`test_a_held_shield_breaks_under_pressure`). Arithmetic on `Tuning.from_file()` (`t`), `Moves.from_file()` and `Combat`, no sim. `hp` = `shield_max`, stale queue `q` = 0. A blocked `ftilt` (move id 3; its hitbox id 0, damage 90 and `hitlag` 100 in §3.2) lands on steps 0, 32, 64 and so on. On a hit step: D = `Combat.staled(damage × 100, Combat.stale_factor(q, 3, false))`; `hp -= D × shield_damage / 100 + shield_drain`; `q = Combat.push_stale(q, 3, true)`. Then come `Combat.hitlag(D, hitlag, true, 2, false, true, t)` frozen steps and `Combat.shieldstun(D, Moves.Kind.TILT, t)` shieldstun steps, with no drain. Every other step: `hp -= shield_drain`. Assert `hp ≤ 0` on some step up to 149. The model: D is 9450, 8311, 7657, 7073 and 6554, and the shield breaks on the fifth hit, step 128.

### Track D

| File | Test | Proves |
|---|---|---|
| tests/view/test_bot.gd | `test_the_same_state_gives_the_same_input` | Two sims in the same state: same input; and `think()` leaves the checksum unchanged |
| | `test_stand_mode_does_nothing_on_stage` | 600 frames: fighter 2 never leaves IDLE |
| | `test_fight_mode_hits_a_standing_dummy` | Within 900 frames the dummy's % is above 0 |
| | `test_the_bot_does_not_walk_off_the_stage` | 3600 frames against a standing dummy: no Life lost |
| | `test_rule_14_waits_at_the_edge_while_the_target_is_off_stage` | FIGHT, 10 px inside either edge in IDLE, WALK or RUN, the target 80 px past that edge: `think()` returns neutral |
| | `test_rule_14_keeps_the_cpu_on_the_stage_at_any_speed` | 10 px inside either edge and moving toward it (WALK with `walk_speed` 256, 618 or 1000; RUN with `run_speed` 943 or 1500), the target 150 px past that edge: 60 steps, never off the ground, no Life lost. Unlike `test_the_bot_does_not_walk_off_the_stage`, it does not depend on today's tuning (the Fable audit's M3) |
| | `test_rule_16_jumps_in_only_with_room_to_land` | A press frame whose dice is 75 or more. 100 px from the edge, the target 60 px nearer it: Jump + Attack, stick fully toward. 60 px from the edge, the target 40 px nearer it: stick at 80 (rule 17) |
| | `test_rule_10_blocks_the_attack_it_shields` | FIGHT on frames whose dice stays under 35; the other fighter 24 px away starts `jab1`, `ftilt` or `dtilt`, or `fsmash` from 40 px | The CPU raises its shield, a `shield_hit` on it comes, and it takes 0 % (the full audit's BOT-1) |
| | `test_rule_10_keeps_the_shield_up_while_the_attack_is_out` | Set directly: the CPU in SHIELD, the target 24 px away in `ftilt` frame 2; an odd and an even frame | Shield held while the target's `hit_mask` has no bit for the CPU; not held once it has |
| | `test_in_the_air_the_bot_does_not_follow_a_target_off_the_stage` | Both sides. The CPU in the air 20 px inside an edge, the target 10, 70 and 140 px past it; frames 0 to 7 | Every frame: the stick toward centre stage, no button (BOT-2) |
| | `test_in_the_air_the_bot_stays_over_the_stage_while_its_target_is_off_it` | Both sides. The CPU spawned in the air 12 px inside an edge, a STAND fighter 140 px past it; 150 frames | 0 frames outside the stage's width, Lives 3 |
| | `test_the_bot_starts_no_aerial_while_drifting_out_over_a_near_edge` | Both sides. The CPU in the air 7 px inside an edge with `vx` 400 outward, then inward; the target 4 px behind it on the stage | No Attack drifting out; Attack drifting in |
| | `test_the_bot_starts_nothing_at_a_fighter_nothing_can_hurt` | FIGHT, the target standing 24 px away with `invincibility` 100, then 0; frames 0 to 63 | Invincible: no frame with Attack, Smash, Special or Jump. Vulnerable: some (BOT-4) |
| | `test_the_bot_does_not_pick_a_respawning_fighter_over_one_it_can_hit` | 3 fighters at their spawns; fighter 3 (the nearest to fighter 1) set to RESPAWN; then fighter 2 set to OUT | `_target` for fighter 1: 3, then 2, then 3 |
| | `test_the_bot_hits_a_lying_fighter_with_moves_that_reach_him` | FIGHT, the target lying 24 px away at 0 % and at 100 %; every press frame of 640. Then 120 frames against him lying | The input is neutral on dice 85+, `dsmash` on dice 65 to 84 at 100 %, else `dtilt`. At least one `hit` on him (BOT-5) |
| | `test_the_bot_comes_back_from_off_stage` | Spawned off the edge, it is back on the platform or the ledge within 240 frames. Also from 5 px inside the side blast zone at ledge height, and from 100 px out and 40 px under the ledge (§14 target 9) |
| | `test_on_the_causeway_the_bot_stays_on_the_floor` | The causeway: 3600 frames against a standing dummy, no Life lost; then `test_rule_14_keeps_the_cpu_on_the_stage_at_any_speed`'s cases at its two ends: 0 frames off the floor, no Life lost |
| | `test_on_the_causeway_the_bot_comes_back_onto_the_floor` | Both ends of the causeway: from 30 px out and 50 px above the floor's top, 120 px out at its height, and 100 px out and 40 px under it: back on the floor within 240 frames, no Life lost, never LEDGE_HANG |
| | `test_a_bot_match_ends_with_a_winner` | Two FIGHT bots, Lives 1: `winner()` is not −1 within 3 minutes of frames (0, 1, or −2 for a same-frame double KO) |
| | `test_the_bot_is_neutral_while_frozen_stunned_or_dizzy` | FIGHT, fighter 2 next to a standing target: `think()` returns `InputFrame.NEUTRAL` with `hitlag` 5 set on fighter 2; in HITSTUN with `stun` 10; in TUMBLE with `stun` 10; in DIZZY |
| | `test_a_lying_cpu_gets_up_with_an_option` | FIGHT, lying, 8 dice windows near (30 px), far (150 px) and by the edge (30 px from it, its target 30 px inside): up within 1 to 18 frames of the bound's end; the getup attack only when near; a roll goes away when near, home when far, and inward by the edge; the attack, a roll and the getup all used; in DOWN_DAMAGE it presses nothing |
| | `test_the_bot_smashes_with_the_right_stick` | FIGHT, fighter 2 on the ground, its target DIZZY 20 px to its right, an even frame: `think()` has `SMASH` set, `c_dir == C_RIGHT`, the left stick at 0, 0 |
| tests/view/test_effects.gd | `test_every_sheet_is_whole_cells_in_a_row` | `fx.json`'s 12 sheets load; each texture is `frames` cells of `cell` in a row, and its anchor is on the cell |
| | `test_a_hit_starts_the_sheet_for_its_knockback` | `kb` 150 with `damage` 0, and `kb` 59: `hit_weak`; 60 and 119: `hit_medium`; 120 and 200: `hit_strong`; a `meteor` hit: `hit_meteor`; `kb` 80 at `angle` 140° by an attacker facing right: `hit_medium` with `flip` −1, and at 40° by one facing left: `flip` 1; with no sheets, a `meteor` hit: the code drawing |
| | `test_shield_hits_bounces_and_kos_turn_and_colour_their_sheets` | A `shield_hit` starts no sheet, only the bubble's ripple; a `shield_break`: `shield_break` in bronze; a side bounce left of the stage's middle: `land_dust` turned −90°; a bounce off the underside with its event at (240, 280): `land_dust` at (240, 240), his head; a KO at x −100: `ko_burst` at (0, 135), turned 0. `_draw` runs |
| | `test_a_landing_a_dash_and_a_skid_raise_dust_once` | The first step only notes the states. AIR to LANDING: one `land_dust` under the feet, and no more while LANDING goes on. TURN_DASH: none. DASH facing left: `dash_dust` 3 px behind, mirrored. SKID: another. DASH again from `state_frame` 0 (a re-dash): another; a frozen DASH: none. DOWN_DAMAGE, then KNOCKDOWN (a jab lock's end): no `land_dust`. After `clear()`, with the state changed to LANDING, the first step only notes the states again |
| | `test_a_fast_fall_starts_a_glint` | A fighter in AIR; `fast_fall` 0 on one step, 1 on the next two | One `fastfall_glint`, `GLINT_UP` (24) px above his feet; no more while the fast fall goes on |
| | `test_a_ledge_grab_flashes_once_on_the_corner` | A fighter in AIR at (200, 100), then LEDGE_HANG facing left at `state_frame` 0, 1 and 2; then LEDGE_CLIMB, and LEDGE_HANG again at `state_frame` 2 | None on the grab step; one `ledge_catch` on `state_frame` 1 at (192, 68), the corner `HANG_X` (8) px toward the stage and `HANG_Y` (32) px above his feet; none on 2; the second grab flashes too, though it skipped frame 1 |
| tests/view/test_fighter_light.gd | `test_a_stage_light_sets_the_shader_and_none_clears_it` | `FramePlayer.set_light()`: a stage.json "light" gives a `ShaderMaterial` of `art/shaders/fighter_light.gdshader` with its colours and `rim_dir` read, and his cell and anchor for the shade; `{}` clears it, so a stage with no "light" draws him unlit |
| | `test_every_stage_light_is_gentle` | Every stage with a "light": `ambient_strength` at most 0.5, `exposure` from 0.85 to 1 (the owner: "not brighter just better lighting effects"), `rim_strength` at most 0.85 (the owner's strength pick, "2") |
| tests/view/test_frame_player.gd | `test_a_warrior_with_slash_sheets_draws_his_moves_slash_over_his_frame` | `FramePlayer.new("ronin")` with the real `art/fx/ronin/slash.json`: `play()` of jab1, ftilt, fsmash, dair and getup_attack at the move's `start` + k shows `art/fx/ronin/<move>.png` cell k (256 × 160) with his anchor (the player's `offset`), in a child of the player; nothing the frame before `start`, after the last cell, or in `idle`; mirrored when the player is (`scale.x` −1). `FramePlayer.new("gladiator")`: no slash |

| tests/view/test_stages.gd | `test_every_stage_matches_its_layout_in_the_sim` | Each of `StageView.IDS`: a `name`, a 160 × 90 `thumb`, and a `geometry` equal to `Stage.new(id)`'s main platform, the main platform's two top corners as its ledges, and no thin platforms |
| | `test_every_stage_draws_its_layers` | Each stage: one node a layer, every picture loads; a second `show_stage()` replaces the first one's layers |
| | `test_pulse_and_scroll_follow_the_game_frame` | The swamp at frame 30: `fireflies0`'s alpha 0.5 + 0.5 sin(2π × 0.2), `main_glow`'s 0.9 and added, `main` opaque; at frame 100 the mist is 15 px across and none down. The pyramid's rain (layer 1) at frame 1: (959.4, 9); at frame 60 its 540 px down wraps to 0 |
| | `test_the_select_moves_and_wraps` | Three columns, fourteen stages and Random. From temple: right wraps to colosseum, down to castle, swamp and on to steppe, down wraps to the top, up wraps to steppe, left wraps to Random, a release moves nothing |
| | `test_the_select_picks_on_the_confirm_release` | A release with no press picks nothing; Enter picks on its release, not its press; the d-pad and the right face button pick temple; Numpad 1 on Random picks one of the stages |
| | `test_the_select_goes_back_on_special_or_esc` | Esc, K and the bottom face button go back, once each; nothing is picked |
| | `test_one_stick_push_moves_one_tile` | Pushed past 0.6: one tile; held, with another pad's idle stick between: no more; back to the centre and pushed again: the next tile; down: the row below |
| | `test_the_mouse_points_and_clicks` | Pointing at a tile moves the cursor there; a click on it picks it |
| | `test_the_game_goes_menu_select_fight_rematch_and_back` | `main.tscn` with no command-line words: the menu; Local play: the stage select, and the sim waits; castle: its layers and a new fight; Esc mid-fight: the pause panel, not the stage select, and Resume; after a win, Enter: a new sim on castle; Esc: the stage select on castle; back: the menu |
| tests/view/test_controls.gd | `test_the_defaults_are_the_owners_layout_keyboard_2_and_ultimates_pad` | Keyboard 1: A D W S, Shift, no Jump key, LMB, RMB, Space, E MMB K, Q I, T, stick jump and light attack on. Keyboard 2: its old keys but Numpad Add for Ctrl (a browser's Ctrl with W or T closes or opens a tab), both switches off. Every player's pad: Ultimate's layout, stick jump on. Players 3 and 4: no keyboard |
| | `test_the_owners_keys_give_their_frames` | `keys_frame()` from held inputs: W = the stick up at 127 with `TAP_JUMP`; W + LMB = Attack with the stick at 86; RMB + W = an up smash with the stick at 0; RMB; Space; Shift + D at 86; LMB + D + S at 86 on both axes |
| | `test_keyboard_2_and_the_pad_read_as_before` | Keyboard 2 and `pad_frame()` give what the old reader gave (Numpad Add for Ctrl): Numpad Add at 86, Numpad 4 aimed by the arrows (left before right), no stick jump or light attack; every pad button, both jump buttons = `JUMP_BOTH`; the right stick's larger axis, a tie up, under 64 not pushed |
| | `test_a_pad_button_bound_to_smash_aims_with_the_left_stick` | Smash on the right stick's press: down aims and y reads 0; a small push gives no direction |
| | `test_a_rebind_changes_the_frame_and_a_clash_swaps` | Attack on J: J attacks, LMB does nothing. From the defaults, Attack on Space: Shield takes LMB. The pad's Special on the top button: Jump keeps the left button and takes the bottom one. Keyboard 2's Numpad 1 is found for the screen's warning |
| | `test_the_hint_follows_the_bindings` | The owner's hint line exactly, and keyboard 2's; Attack on J with stick jump off: no Jump part; player 3: none |
| | `test_w_with_lmb_is_an_up_tilt_or_up_air_never_a_jump` | The sim with the fixture moves, frames read as the game reads them (light attack's memory): W + LMB on one frame = `utilt`; W held 8 frames = AIR, then W + LMB = `uair`; Shift + W held 5 frames, then LMB = `utilt` |
| | `test_a_click_in_lag_is_still_a_tilt_when_it_comes_out` | Landing lag 12; D, A, W or S with an LMB click of 1 to 6 frames, pressed 1 to 9 frames before the lag's last frame: never a smash, and the kept clicks come out as tilts. A one-frame click in the jumpsquat with W held: the short-hop `uair`, not the up smash out of it |
| | `test_w_jumps_again_once_lmb_is_let_go` | In the air after a neutral air with LMB held on: W gives no jump while LMB is held; LMB let go, W a frame later is the double jump |
| | `test_a_tapped_w_is_a_short_hop_and_a_held_w_a_full_hop` | W for 2 frames rises more than 10 px; held, more than 1.5 times as high |
| | `test_rmb_smashes_by_its_direction` | RMB + S = `dsmash`; RMB a frame before W = `usmash`; RMB alone facing left = `fsmash`, still facing left; in the air RMB + D = `fair` facing right, `bair` facing left, no turn |
| | `test_lmb_with_a_direction_is_a_tilt` | LMB + D on one frame = `ftilt`, not a smash; LMB + S = `dtilt` |
| | `test_space_shields_rolls_spot_dodges_and_air_dodges` | Space + D = ROLL_F; Space + S = SPOT_DODGE; Space = SHIELD; Space in the air = AIR_DODGE |
| | `test_saved_controls_load_back` | Changes to four devices are saved, and load back equal with no message; a file saved with keyboard 2's old Ctrl loads it back, no message |
| | `test_no_file_or_a_bad_one_gives_the_defaults` | No file: the defaults, no message. Not JSON, version 2, players not a list, three players, a switch not true or false, an unknown action, "key:J", a key on a pad, Esc bound, key 0, the mouse wheel, a 20-digit number (no engine error), a 10-digit key and Esc with Shift's bit (past `KEY_CODE_MASK`), another pad's button (`joy:1048576`): each a message and the defaults. The good file loads |
| | `test_the_screen_takes_a_key_cancels_and_refuses_a_reserved_one` | Attack's row: Esc cancels without leaving the screen; F5 refused; a release ignored; J taken, shown and saved; a double click's second press on Special's row binds nothing; LMB taken for Smash; Numpad 1 for Shield warns of P2's Attack and leaves keyboard 2 alone |
| | `test_the_pad_confirms_and_takes_a_trigger_by_its_push` | The Gamepad tab: the movement rows read "Left stick", disabled; the right face button confirms on its release; Start refused; a stick, or a trigger under half, ignored; the left trigger past half taken for Smash, swapped with Shield; Back cancels |
| | `test_reset_switches_players_and_back` | The stick jump switch; Reset to defaults; P3 shows only its gamepad; the bottom face button goes back without pressing the focused row; Esc, Back and the Back button go back too |
| | `test_the_menu_has_controls_and_the_right_face_button_confirms` | The menu's Controls entry; the right face button presses it on its release, not its press |
| | `test_the_stage_select_confirms_with_a_keyboards_attack_as_bound` | Attack on J and Special on L: L goes back, J picks fjord on its release |
| | `test_esc_or_start_pauses_a_local_fight_and_leads_to_the_controls` | `main.tscn`, a fight: Esc opens the pause panel, the sim waits, the hint shows; Esc closes it; Start opens it; Controls, the sim still waits; Back: the pause panel; Menu: the menu; its Controls, then Back: the menu; F2 still freezes, without the panel |
| | `test_a_pad_joining_with_start_starts_a_bigger_fight_unpaused` | Pads in seats 1 and 2, a third pad's Start: a fight for three, running, with no pause panel |
| | `test_an_online_read_the_session_drops_leaves_light_attacks_memory` | `main.tscn` with a `NetGame` alone in a room: an LMB click read in the lobby, which the session does not take, leaves `InputReader._attack` as it was; a read used directly ages it |
| | `test_an_online_stall_leaves_light_attacks_memory_and_a_step_ages_it` | Two `NetGame`s over the pretend network, the host through `main.tscn`: F1's text names P1 YOU and P2 online; an LMB click, then the guest silent for 20 ticks: a stalled tick leaves `InputReader._attack` as it was, a step ages it a frame |
| | `test_lmb_held_across_an_online_rematch_never_smashes` | The same pair, `landing_frames` 6, input delay 1 or 2: LMB held through a match's last 10 ticks, then a rematch with LMB held 1 tick and D from tick 1 to 13: never a smash (9 of 26 were before `_net_tick` started the memory again with each match) |
| | `test_a_local_restart_starts_light_attacks_memory_again` | `main.tscn`, LMB held 10 steps, then F7: the restart clears `InputReader._attack`, and the next step's read is a fresh press, `[0, true]` |
| | `test_a_click_attacks_only_on_the_fight` | `main.tscn` in a SubViewport with the tuning panel open, clicks pushed through its GUI: one on the panel is not P1's Attack; one on the fight is, until its release; one held across the pause panel needs a new click |
| tests/view/test_game_flow.gd | `test_a_link_joins_or_hosts_once_then_the_menu` | `_opening()`: `?join=` joins and `?host=` hosts, once (after leaving, the menu); no word, or only `rooms=`: the menu; any other word: the fight at once |
| | `test_the_join_field_takes_a_code_or_a_pasted_link` | The menu's Join field: a pasted invite link joins its `?join=` code, upper-cased, with what follows `#` or `&` cut off, by Enter and by the Join button; codes of 3 and 8 letters join (the full audit's VIEW-7: the field kept 5 characters, "HTTPS") |
| | `test_a_code_the_room_server_would_refuse_is_not_tried_and_the_menu_says_why` | `main.tscn`: no code, 2 and 9 letters, a dash, a space, and a link's underscore: no `NetGame`, the menu stays, and its line, hidden until then, says what is wrong; the field shows the code read (the full audit's G4) |
| | `test_an_online_match_fights_with_the_files_values` | The F4 panel's gravity reaches the local fight; `_go_online()` gives the `NetGame` the file's gravity |
| | `test_the_victory_counts_from_the_win_that_stands` | The victory counts from the win's frame; a win taken back (as a rollback does) stops it, and the real win starts it from its own frame |
| | `test_the_key_hint_counts_only_the_fights_frames` | `main.tscn`: 600 ticks on the menu and 60 on the stage select, then a fight: the key hint shows on its 1st and 599th frame, and is gone on its 600th (DATA-2) |
| | `test_f2s_freeze_ends_with_a_rematch_a_new_stage_or_going_online` | F2, then a win: Enter's rematch steps; F2, a win, Esc and a stage pick: that fight steps; F2, a win and a third gamepad's Start: that fight, with 3 fighters, steps; F2, then `_go_online()`: `paused` is false (VIEW-3) |
| | `test_after_leaving_online_every_seated_pad_has_a_fighter_and_f6_and_f9_stay` | Pads in seats 1 to 3, F6 and F9 pressed, then a new `main.tscn` (what `_leave()`'s reload makes): 3 fighters, the CPU mode OFF, the stick jump as F9 left it (VIEW-4) |
| | `test_after_a_win_the_menu_shows_a_fresh_fight_behind_it` | A local win, Esc, then back from the stage select: the menu, over a sim with no winner (VIEW-6) |
| | `test_f11_is_in_the_hint_and_works_on_every_screen` | Both key bars name "F11 full screen"; `main.tscn` in a `Window` of its own: F11 on the menu makes it full screen, on the stage select windowed, in the fight full screen again (WEB-7) |
| | `test_the_desktop_fills_the_window_by_fractions` (`test_display_scaling.gd`) | `scale_mode` is `fractional`, web too; renderer `gl_compatibility` |
| | `test_the_web_page_leaves_f5_to_the_browser` | `export_presets.cfg`'s Web preset: its `html/head_include` has the window's capturing `keydown` listener that stops F5 before the game's canvas (WEB-10) |
| | `test_the_web_build_mixes_sound_on_a_thread_of_its_own` | `export_presets.cfg`'s Web preset has threads, and `tools/net/export_web.sh` writes the two Cross-Origin headers they need: without them the music has holes |
| | `test_online_esc_or_back_asks_then_a_second_press_leaves` | `main.tscn` as the tree's current scene, hosting a room over the pretend network: Esc keeps it in the room and says "Press Esc or Back again to leave"; 120 ticks later the pad's Back asks again; Back again leaves the room, and the scene loads again on the menu (G2, G3) |
| | `test_once_the_session_has_ended_one_back_leaves` | `main.tscn` as the tree's current scene, hosting over the pretend network, the session ended ("Everyone else left the game"): one press of the pad's Back, with no question, and the scene loads again on the menu (G3) |
| | `test_a_match_that_stands_still_says_so_and_how_to_leave` | Host (`main.tscn`) and guest over the pretend network, the guest silent on ticks 20 to 79: each tick the banner is "Waiting for the other players..." over "Esc or Back: leave" from the 30th stalled tick in a row, else empty; nobody is dropped (NET-6) |
| | `test_online_the_reader_keeps_a_press_as_long_as_the_online_sim` | `main.tscn`: the F4 panel moves `buffer` off the file's value, and the reader counts with it; after `_go_online()` the reader's `buffer` is the online sim's (G5) |
| tests/view/test_hud.gd | `test_the_arrows_are_drawn_over_the_meters` | A `Hud` that writes its drawing calls down, 4 fighters: every meter, then every arrow (VIEW-5) |
| | `test_every_hint_line_fits_the_screen` | The hint with four "Nintendo Switch Pro Controller" pads (1236 px at size 12), local and online: three lines, each ending inside the 10 px margin; the two key lines at size 12 (VIEW-5) |
| | `test_the_tags_are_drawn_under_the_meters` | The same `Hud` that also writes its name tags down, 4 fighters: every tag, then every meter, then every arrow (a fighter low on the screen had his tag over the cards) |
| | `test_a_respawning_fighters_tag_rides_his_platform` | A fighter at (240, 220) px: the tag points 10 px over his body box; respawning, none before `RESPAWN_GONE`, then over him on the platform `Hud.respawn_lift()` up (it stood at his landing point, shown while he was hidden); out, none |
| | `test_a_tag_stays_on_screen_at_the_top` | Body's middle on screen with the head above the top: the tag at 22 px (it was hidden, with no arrow either); middle off the top: no tag |
| tests/view/test_player_names.gd | `test_a_huge_name_is_cleaned_at_once` | `PlayerNames.clean()` of 100 000 letters gives 10 of them, and of 100 000 newlines then "Bo" gives "", both in under 50 ms (another player's long name took the host 4 s, twice a second; only the first `SCAN` characters are read) |
| tests/view/test_input_reader.gd | `test_pads_take_the_lowest_free_seat_once` | Pads join at the lowest free seat, whatever their device number, once; `has_pad()` and `device_name()` follow |
| | `test_unplugging_one_pad_moves_nobody_else` | An unplugged pad frees its seat only, and its light attack memory goes with it; the next pad takes the free seat |
| | `test_a_fifth_pad_gets_no_seat` | Four seats: a fifth pad gets none |
| | `test_no_pad_reads_as_keys_or_neutral` | Player 4, with no pad and no keyboard, reads `NEUTRAL` |
| | `test_keyboard_1s_real_keys_give_its_frames` | Real key presses (`Input.parse_input_event()`, by the key's place alone: `physical_keycode`, no letter) through `read()`: keyboard 1's Space, K, I and T; W a stick jump; D 127, Shift + D 86, Shift on both axes, A and D together no push; keyboard 2 sees none of them (the full audit's VIEW-11) |
| | `test_keyboard_2s_real_keys_give_its_frames` | The same for keyboard 2: Numpad 0 to 5, Numpad Add 86 on both axes, Numpad 4 aimed up with Left still moving, left before right; keyboard 1 sees none |
| | `test_a_real_pads_buttons_triggers_and_sticks` | A real pad (button and axis events) in seat 1: idle with and without stick jump, every button of Ultimate's layout, Start and Back none, both jump buttons `JUMP_BOTH`, a trigger from 0.5, the left stick, the right stick from 64 and a tie up |
| | `test_real_keys_and_a_real_pad_merge` | Real keys and a real pad at once: buttons OR-ed, the larger push wins with its stick jump, the pad's right stick beats Numpad 4's aim, a pad in seat 2 drives player 2 only |
| | `test_a_key_tapped_inside_one_drawn_frame_counts_for_one_tick` | `main.tscn`: K (keyboard 1's Special) and Numpad 1 (keyboard 2's Attack), each pressed and let go with no tick between, are in the next tick's input and not the one after (the full audit's VIEW-10) |
| | `test_an_online_tap_counts_for_one_tick` | Two `NetGame`s over the pretend network, the host through `main.tscn`'s own tick: K pressed and let go with no tick between is in the host's next read and not the one after |

`tests/view/test_controls.gd` and `test_game_flow.gd` save to their own `user://test_controls_<process id>.json` and `user://test_game_flow_<process id>.json`, and `test_stages.gd`, `test_frame_player.gd` and `test_input_reader.gd` point `Bindings.path` at a missing file, so no test reads or writes the owner's `user://controls_2.json`.
| tests/view/test_camera.gd | `test_two_close_fighters_are_framed_nearer_than_two_far_ones` | Two fighters 40 px apart: the nearest view, 480 / `MAX_ZOOM` px wide; 260 px apart: wider, still under 480. Both 16:9, inside the fixed screen, with each fighter's `ROOM` in view |
| | `test_fighters_far_apart_get_the_widest_view` | 420 px apart side by side, and 232 px apart one over the other: the view is the fixed screen, 480 × 270, a world px 2 view px |
| | `test_a_fighter_past_the_blast_line_or_high_above_does_not_pull_the_view_out` | One fighter past the left or the right blast line, 400 px over the top, past a corner, under the bottom, 90 frames each: the view inside the fixed screen every frame; framed as if he stood at the screen's edge nearest him, and as wide as the rooms' parts on the screen need |
| | `test_it_eases_yet_keeps_every_fighter_in_view` | From far apart to close in one frame: the view goes `FOLLOW` of the way, and is there within 150 frames. Then a launch of 10 px right and 6 up a frame, past the corner: both fighters' `BODY` in view every frame, no edge moving 25 px or more in a frame |
| | `test_a_launch_too_fast_to_follow_widens_without_a_cut` | Two fighters close together, the view at its nearest; fighter 2 flies up 56 px a frame for 8 frames (a strong launch's speed in a CPU fight): no edge moves `CATCH_UP` + 8 px or more in a frame, the view stays inside the fixed screen, and it has widened by more than 40 px |
| | `test_a_respawning_fighters_platform_is_framed` | Just KO'd: framed as the other fighter alone. From `RESPAWN_GONE`: his respawn point with its room is the goal, eased toward, and in view by the time the platform lands. A winner frozen on his point (the other's last Life gone): framed there |
| | `test_the_arrows_point_from_the_cameras_view` | `Hud.arrow()`: none for either at the fixed screen's transform. The camera on the right half: fighter 1, at x 100, gets one at the view's left edge, level with him, pointing left; fighter 2 none. Fighter 1 respawning: none |
| | `test_the_layers_follow_by_their_parallax_and_never_show_an_edge` | Every stage; the widest view, and zooms 1.5 and 1.2 at the four corners and the middle: every layer that covers the fixed screen (the far plate with its 5 % more) still covers the 960 × 540 view. The swamp zoomed into its bottom right corner: each layer's place and size on screen are its `parallax` share of the move and the zoom |
| | `test_a_ko_bursts_on_the_edge_of_the_cameras_view` | The camera on the right half, a KO at x −100: `ko_burst` at (160, 135), the view's left edge, pointing at the view's centre. The view then moves in to (200, 100, 240 × 135): the burst moves with its edge, to (200, 135), still pointing at its centre |
| | `test_the_stage_and_the_fighters_keep_even_pixels_when_zoomed` | `main.tscn`: the drawn fighters and the stage draw through `sharp_pixels.gdshader` with linear filtering, and every stage layer takes it but an additive light; the stage select's preview has no material |
| | `test_the_sim_is_the_same_with_and_without_the_camera` | `main.tscn` and a bare `Sim` with the same tuning, moves and seed; two FIGHT CPUs' inputs read from the bare one, 1800 frames, the game's sim stepped, then `_after_step()` and `_physics_process()`: the same checksum every frame and the same `save_state()` at the end, with a KO on the way and the camera zoomed in |
| | `test_the_game_shows_the_cameras_view` | `main.tscn`, the CPU off: a new match starts on the camera's framing; a step with fighter 2 moved to x 440 moves its right edge toward him, and after it and after a new stage (`_set_stage`) the world node's scale and place, the HUD's `world`, the effects' `view` and each stage layer's transform are the camera's. Fighter 2 past the left blast line: for the burst's first 4 frames `ko_burst` sits on the moving view's left edge, and the shake is added to the camera's place. A rematch starts on the framing again |
| | `test_the_layers_glide_as_the_view_pans` | The project does not snap 2D drawing to whole px. `main.tscn`: the camera pans right at its nearest zoom, 0.37 world px a frame for 40 frames: no stage layer's place on screen ever steps back to the left |
`tests/view/test_controls.gd` saves to its own `user://test_controls_<process id>.json` and `test_stages.gd` and `test_frame_player.gd` point `Bindings.path` at a missing file, so no test reads or writes the owner's `user://controls_2.json`.

`tests/view/test_bot.gd` uses `Tuning.new()` and the fixture moveset too (`preload("res://tests/core/combat_fixture.gd").moves()`), so the owner's tweaks cannot break it.

Track E has no automated test; its check list is in §11.

Removed with the rules they tested: `test_attack_then_direction_within_3_frames_is_still_a_smash` (the chord rule), `test_the_winner_stays_the_winner` and §14's `test_getup_gives_no_free_hit` (Ultimate's getup can be hit on its last 7 frames).

---

## 11. Who owns which files

Nobody edits a file outside his list. Everybody codes against §8 and nothing else.

Files that **nobody** edits in the MVP: `art/anims/timings.json`, `project.godot` (but for the web build's scaling, the owner's pick in §1.3), `.gutconfig.json` (it already runs every `test_*.gd` under `tests/`, sub-folders too), `run_tests.ps1`, the tests that exist today (except the nine edits of §3.4 step 2, which Track A makes), and this file. Track C's files are `view/doll.gd`, `view/doll_anim.gd`, `view/doll_player.gd`, `view/frame_player.gd`, `view/move_viewer.*` and everything under `art/`. Track D calls `DollPlayer.show(anim, t, charging)` and `FramePlayer.play(anim, t, charging)` as they are today and does not edit them. `tests/core/combat_fixture.gd` is Track A's; Track D only reads it.

### Track A: the simulation

**Files:** `core/fighter.gd`, `core/sim.gd`, `core/stage.gd`, `core/input_frame.gd`, new `core/tuning.gd`, `core/moves.gd`, `core/fixed.gd`, `core/combat.gd`; `tests/core/test_tuning.gd`, `test_combat_math.gd`, `test_attacks.gd`, `test_hits.gd`, `test_defence.gd`, `test_match.gd`, `test_input.gd`, `test_movement_parity.gd`, `test_walk_off.gd`, `combat_fixture.gd`; and in `tests/core/test_movement.gd`, only the nine edits of §3.4 step 2. Not `tests/core/test_content.gd`.

**Delivers**, in the steps of §12.2:
1. **Contract** (§12.2 step 1): `InputFrame`'s new bits and `pack()`'s two new arguments (§8.7); the 7-button hold buffer, `_waiting()`, `smash_dir` and the dodge flicks' bookkeeping (§4.5, §7); `Tuning` and the swap (§3.4 step 1); `Moves`, `Fixed` (`isin`, `icos`, `iatan2`, `isqrt`), `Combat` (§6, §8.5: `touches()`, `shieldstun()`, `shield_push()`, `shield_rebound()`, `dodge_frames()` included); the new fields and state names; `Sim`'s new signature, `events`, `hitboxes()`, `hurtboxes()`, `shield_circle()`, `winner()`, `apply_tuning()`. The 34 old core tests pass after this step, unedited.
2. **Ultimate's movement**, ledges and respawn (§12.2 step 2; §3.4 step 2, §4.7), with the nine test edits and nothing else. The 34 pass again. `core/stage.gd` gains `surface_end()` and `landing(…, thin)`.
3. **Behaviour** (§12.2 step 4): the new states (§4), the input rules (§2.3, §2.4), and hit resolution (§5): the three hurtboxes, the sweep and the glancing blow, the flips (§6.3), the shield bubble before the body, invincible targets, the stale queue, stacking, the speed-up, bounces, SDI. The shield with its tilt, the attacker's rebound and the break chain; dodge staling; lying and locks (§6.6). Events (the `hit` event with `part`), `hitboxes()`, `hurtboxes()`, `shield_circle()`, `winner()` and the end of the match, the top blast line, `apply_tuning()` (§8.1, §8.2).
4. Every Track A test of §10. `combat_fixture.gd`'s frozen copy of §3.2 carries `id`, `flip` and `next_from_whiff` on every move that has them.

**Rules:** the hard rules at the top of §6. `fighter.gd` may be split into more files in `core/` if that keeps it readable; the names in §8 must not change.

### Track B: the data

**Files:** `content/moves/short_sword.json`, `content/tuning.json`, `tests/core/test_content.gd`.

**Delivers:** both files exactly as §3 says (the 16 moves of §3.2 in the format of §3.1, every hitbox with its `id` and `flip`; every entry of §3.3, in table order), and the Track B tests. The static tests (they only read the files, §12.2 step 3) pass as soon as Track A's contract step (§12.2 step 1) exists, except `test_tuning_defaults_equal_the_code`: until the movement step (§12.2 step 2) `Tuning` holds today's values for the six keys that step changes (§3.4 step 2.1). The sim-driven ones, the KO test and §14's A checks of targets 1, 2, 4, 5 and 6, pass once Track A's behaviour step (§12.2 step 4) is done.

### Track C: the rig and the animations

Handled separately. The view needs only the animation names of §8.6. Track C also draws the wanted animations of §8.6 (`walk_slow`, `walk_middle`, `dash`, `turn`, `turn_dash`, `turn_run`, `ledge_jump`) for the planted speeds of §8.6, and records `P` for each cycle. Until they exist the view uses the fallbacks.

### Track D: the game view

**Files:** `view/main.gd`, `view/main.tscn`, new `view/hud.gd`, `view/effects.gd`, `view/bot.gd`, `view/stage_view.gd`, `view/stage_select.gd`, `view/bindings.gd`, `view/controls_screen.gd`, `view/pause_panel.gd`, new `view/fight_camera.gd` and `view/sharp_pixels.gdshader`; `view/input_reader.gd`; `view/menu.gd`'s Controls entry; `tests/view/test_bot.gd`, `tests/view/test_effects.gd`, `tests/view/test_stages.gd`, `tests/view/test_controls.gd`, `tests/view/test_camera.gd`.

**Delivers:**

| Part | What |
|---|---|
| `input_reader.gd` | §2.1 and §2.2: the merged devices, each read through its bindings (`view/bindings.gd`): its inputs, stick jump and light attack. Ultimate's gamepad layout (shield on the triggers, grab on the bumpers, Attack on the right face button), the right stick, the Smash key as the keyboard's right stick, the modifier at 86 on both axes, `JUMP_BOTH`, `TAP_JUMP`. `InputReader.read(player)` (F9's flag lives in the bindings now) and `device_name(player)`; `keys_frame()` and `pad_frame()` make a frame from any device, for the tests, with light attack's memory of the Attack press when given a slot; a mouse button counts from a press no control took (`mouse_down`, kept by `main.gd`) |
| `bindings.gd` | §2.2: the defaults, every player's devices, `user://controls_2.json` (read at start, written on each change; a bad file gives the defaults and a message), the refused inputs, the swap, and the hint's first line |
| `controls_screen.gd` | §2.2's remapping screen: the players, the devices, a row per action, the two switches, Reset to defaults, Back. Mouse, keys or pad |
| `pause_panel.gd` | §2.5: Esc or Start in a running local fight. Resume, Controls, Menu |
| `main.gd`: start | Load `Tuning.from_file()` and `Moves.from_file()` once. Make `Sim.new(count, 12345, tuning.lives, tuning, moves)`. Keep the same `Tuning` object for every restart, so the panel stays bound |
| `main.gd`: keys | §2.5, F9 included, with its 2-second "Stick jump on/off" text. F5: `tuning.load_file()`, a fresh `Moves.from_file()`, `panel.refresh()`, then restart. If either has errors: keep the old data and show the errors on screen until the next F5 |
| `main.gd`: loop | Each physics frame, unless paused or a screen is open (the menu, the stage select, the pause panel, the controls): read inputs (CPU via `Bot.think` for its fighters), `sim.step()`, give `sim.events` to the effects, move the camera (`fight_camera.gd`), place the fighters. Once `sim.winner()` is not −1 the fight has stopped (§5 step 1): keep calling `step()` (it only counts frames) and show the banner |
| `main.gd`: animation | The table of §8.6, the walk and run rule under it, the respawn drawing (hidden, then the platform coming down) and the blink while `invincible()` |
| `main.gd`: overlay (F1) | Hurtboxes from `hurtboxes()` as capsules: outlined in the player's colour, blue when intangible, green when invincible (Ultimate's training colours). Hitboxes from `sim.hitboxes(i)` as red capsules, so a sweep shows as a band. The shield state and the bubble's outline. Per fighter: device, state, frame, %, move name, hitlag, stun, shield HP, launch speed, `guard_hits`, `dodge_stale`, `locks` |
| Shield bubble | A circle from `shield_circle()` in the player's colour, while `shielding()`. It moves with the stick and shrinks as the shield wears down, exactly where hits are blocked |
| `hud.gd` | Per fighter, bottom of the screen, on its own CanvasLayer so it does not shake: the player's colour, "P1" or "CPU", the % with one decimal from `percent` in thousandths (`percent / 100` tenths, cut: `78.9%`; never above `999.0%`). Its colour goes from white through red to maroon, darkest at 300 % (Ultimate's meter), and the number shakes for a moment when its fighter is hit. The Lives as icons; above 5, one icon and "×N". A banner "PLAYER 2 WINS" from `sim.winner()`, or "DRAW" for −2, over a smaller line of the keys that come next (`after_win`, set by `main.gd`: a rematch, or the stage select; online, leave) |
| `buried.gd` | A fighter driven into the ground (`STUCK`): the hole with its back edge behind him and its front edge before him, the burst, slabs, stones and crumbs, read off his state each step (no event), coloured per map; sheets in `art/fx/buried/`. A fighter with a strip `stuck` (two drawings: braced, pushing) shows it, the others their `hit`. |
| `effects.gd` | From events, with `fable-refine`'s sheets in `art/fx/` (`fx.json`: 12 sheets code-drawn by pixelfx, MIT, credited in `CREDITS.md` with its license in `art/fx/CREDITS_pixelfx.txt`; each cell shows 2 game frames, pixelfx's 30 fps, so a sheet lasts 16 to 52 frames; drawn at 1 art px a screen px, which is 0.5 world px). At each `hit`: `hit_weak` under 60 `kb` (which is in whole points) or for `damage` 0 (a hit on an invincible fighter), `hit_medium` under 120, else `hit_strong` (the bands are ours); a `meteor` hit `hit_meteor`. The hit sheets are mirrored when the event's world `angle` sends him leftward (over 90° and under 270°), a bair's too: their long ray points along the blow. A `shield_hit` starts no sheet: the shield bubble ripples (`docs/handoff/shield-bubble.md`). `shield_break` at each `shield_break`, in bronze. `land_dust` at each `bounce`, turned away from the side wall or down off the underside (there at his head). `ko_burst` at each `ko`, on the screen's edge, turned to point into the screen, in the player's colour, lightened. From state changes the sim sends no event for (view only): `land_dust` under the feet on entering LANDING, KNOCKDOWN or BREAK_DOWN (every way into them is a landing, but DOWN_DAMAGE to KNOCKDOWN, a jab lock's end), and `dash_dust` behind the back foot on entering DASH or SKID or on DASH starting again (a re-dash), mirrored for a fighter facing left. `ledge_catch`, untinted, on the ledge's corner when LEDGE_HANG reaches `state_frame` 1, once a grab: the snap is over and the hand is home, where Ultimate shows its `sys_cliff_catch` effect on the hand on `CliffCatch`'s frame 2 (LIKELY: `docs/research/parity/06_ledge.md`). `fastfall_glint` (drawn pale blue-violet, untinted) `GLINT_UP` (24) px above the feet for its 16 frames when `fast_fall` goes from 0 to 1, left where he was: Ultimate shows a small blue-purple twinkle as a fast fall starts (LIKELY; its size, length and place are not known, so ours are ours). `clank` waits for wave 2's clanks. A missing sheet falls back to its code drawing (the meteor's downward rays, the shield break's pop and ring, a four-point glint). Screen shake only on hits that tumble: medium (2 px for 6 frames) from 125 KB, large (5 px for 12 frames) from 175 KB, Ultimate's 50 and 70 frames of hitstun. A 2-frame white flash on any hit of 160 KB or more. A KO shakes 6 px for 18 frames. The shake sizes are world px (twice that on screen). The thresholds are Ultimate's (LIKELY); the sizes and lengths are ours (Ultimate's not found). The view may use floats and `randf()` |
| `bot.gd` | §9 |
| `stage_view.gd` | A stage's art from `art/stages/<id>/stage.json` (`fable-refine`'s format; `docs/handoff/stages-wiring.md`): its layers in order, at art px, behind everything (`show_behind_parent`). A `pulse` sets the alpha by the sim's frame, so a pause stops it; `blend` "add" adds; a layer with `scroll` or `scroll_y` wraps on the axes it moves; the far plate is drawn 5 % larger round its centre, so the screen shake shows no edge; `parallax` waits for a camera. A picture that will not load is left out. `IDS` is the stage select's order. The fight's layout is `core/stage.gd`'s for the id: `Sim.new` takes the id (local play from `main.gd`, online from the start message), and each `geometry` must match it (`test_every_stage_matches_its_layout_in_the_sim`) |
| `fight_camera.gd` | §1.3's camera, view only: `reset()` for a new match, `follow()` after each sim step, `framing()` (where it heads) and `transform()` (world px to view px). `main.gd` moves and zooms its node, the world, by it (the stage, the fighters, the effects, the shield bubbles and the F1 boxes), with the shake added in view px; the HUD and the screens stay on their canvas layers. Its numbers are at the top of the file (`docs/HOW_TO_TWEAK.md` §7) |
| `sharp_pixels.gdshader` | Sharp bilinear for pixel art under the camera's zoom: each texel an even square, only its edges blended, over about a screen px. Needs linear filtering; not magnified, it samples texel centres (nearest). On the stage and the drawn fighters (`main.gd`) |
| `stage_select.gd` | Ultimate's stage select, before a fight, local or hosted online: the seven thumbs and a Random tile in two columns, the stage's name, a big preview that plays. Arrows, WASD, the d-pad or the left stick (one tile a push) move; Enter, a keyboard's Attack key as bound (Numpad 1 by default; keyboard 1's LMB is a click), the right face button or Start pick, on the release, so the button is up on the fight's first frame; Esc, a keyboard's Special key as bound (K, Numpad 2) or the bottom face button go back; the mouse points and clicks |
| `main.gd`: stages | Menu, Local play, the stage select, the fight. After a win: Enter or Start, a rematch on the same stage; Esc or Back, the stage select, and from there back to the menu. `stage=ID` on the command line. Online: Host online goes through the stage select; the pick goes to the room in the start message (`NetGame.stage_id`), and every player fights on it, rematches too |
| Panel hook | Make a `TuningPanel` (§8.8), call `bind(tuning)`, toggle it with F4, and on `value_changed` call `sim.apply_tuning()` |

### Track E: tweaking

**Files:** new `view/tuning_panel.gd`, new `docs/HOW_TO_TWEAK.md`, new `play.cmd` (starts Godot 4.7.2 from winget's install folder on this project, passes its words on, and says how to install Godot if it is missing).

**Delivers the panel**, with exactly the API of §8.8:

- Built in code, no scene file. A column on the right, about 300 px wide, that scrolls. Hidden at the start.
- One foldable section per `group`, in file order. One row per entry: the `label`, a slider (`min`, `max`, `step`), "−" and "+" buttons, the value, a reset button.
- Show the value in the owner's terms by `unit`: `subpx` also as px per frame (value / 256, two decimals); `x1000` and `hp` divided by 1000; `x100` divided by 100; the rest as they are.
- A change calls `tuning.set_value()` at once and emits `value_changed`. The game keeps running.
- Buttons at the top: **Save** (writes every `value` back to the file, keeping all other fields and the order), **Reset all** (every value to its `default`), **Reload** (same as `refresh()`: the file's labels, ranges and groups again, with the game's current values; only F5 reads the file's values).
- Every control has `focus_mode = FOCUS_NONE`: mouse only. Game keys must never move a slider. A click on the panel never reaches the fight either: keyboard 1's mouse buttons count only for a press no control took (§2.2).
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

---

## 12. Risks, and the order to put it together

### 12.1 Risks

| Risk | What we do |
|---|---|
| ~~A missed tech leaves a fighter lying up to 220 frames with nothing to do.~~ Settled 2026-12-08: the owner asked (§1.3) and lying has Ultimate's getup options. Floor teching came with the swarm batch (2026-12-22) | Only if lying still feels slow: teching (wave 2), or `down_frames` on the panel for playtests |
| ~~**RMB a step after A or D, while lying, rolls and then smashes.** A or D a step early rolls (§6.6 rule 2), and a held RMB came out as a forward smash as the roll ended (the hold buffer, §4.5). A human's together is often a step apart~~ Settled 2026-12-09: the owner said "Do what you think", so our rule: a Smash press new on a getup roll's `state_frame` 0 to 2 is used up (§1.3, §6.6 rule 1) | Only if the getup attack is still hard to get: RMB has to come first, or with A or D |
| **Parry: built.** Was: no parry. A hit in the first 5 frames of SHIELD_DROP hits the body; in Ultimate it is parried (no shield damage, a longer freeze for the attacker, a free drop cancel; [03] §1.6, SURE) | Parry is wave 2 by name (§1.3). The owner decides: keep it there, or bring it into wave 1 (it touches only SHIELD_DROP and the shield-hit maths) |
| **Three even Attack taps under 11 frames apart give `jab1` and `jab2` on a hit** (under 9 on a whiff); `jab3` then needs a fourth tap. Holding or mashing Attack (LMB on keyboard 1) is not affected (§2.3) | Ultimate's plain buffer: presses age in hitlag (§4.5, LIKELY). Whether Ultimate's jab keeps an early press was not found. It puts the P checks of §14 targets 1 and 3 (three taps) at risk. The owner decides: keep it; or let a jab keep an Attack or Smash press made after it started until its `next_from`; or stop a fighter's presses ageing in his own hitlag. Either change is a §4.5 rule. `test_even_jab_taps_and_the_hitlag` pins today's rule |
| `jab1`'s FAF is 19, one frame under the sword fighters' lowest (20) | A named exception (§1.3). `timings.json` fixes its `len` at 18, and nobody edits that file in the MVP. The owner decides: allow `len` 20 (two more animation frames, `iasa` 19), or keep 19 |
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
| KOs at the ledge come early (about 71 % for `fsmash` with no DI) | Explained in §3.2. The levers are `launch_rate` and the blast zones. The owner decides after playing |
| Ground slides at low % are about half as long (they slow by traction), so `fsmash` at 0 and 5 % is punishable on hit (§14 target 4) | The owner decides: accept it as Ultimate's (the target then reads "from 10 %"), or raise `fsmash`'s bkb in the data. Never a rule |
| Floor bounces replace many low-% knockdowns (§14 target 9's bands) | That is Ultimate's missed tech |
| Hitlag is longer: 16 frames on `fsmash`, 20 on a full charge (the squeeze above 15 was a Spirits rule) | That is Ultimate. `hitlag_scale` is on the panel; the blind A/B of §14 target 10 decides |
| Shields are too strong with no grabs to beat them | Ultimate's shield numbers, the 10-frame regrowth wait, the staling of blocked moves and the long break chain (§14 target 8). `shield_damage`, `shield_regen` and `shield_drain` are on the panel. Grabs are wave 2 |
| A weak shield lets low and high hits through (the bubble is a circle, the body is not) | That is Ultimate's shield poke. `shield_size` is on the panel |
| The bubble's height is tied to the body | The bubble's 20 px (§6.6) is the middle of the standing body. If the hurtboxes change, change it with them |
| Ground attacks clank as in Ultimate | Built (§1.2). Aerials still trade, as in Ultimate |
| Several hits on one target in one frame, and the hitlag rule, follow Melee | Rare in play. Listed under "Still unverified"; each is one place in §5 |
| The speed-up routine's exact form is LIKELY, not SURE | It meets Ultimate's known examples (§6.5); it is two small functions |
| Respawns take 2 to 6 s instead of 0.5 to 5, so matches run longer | Ultimate's frames ([08]). `lives` is on the panel |
| The match stops dead on the last KO, with no "GAME!" pause | The banner and Enter. Ultimate's timing was not found |
| A same-frame double KO on the last Lives is a draw, not Sudden Death | −2 is where Sudden Death will start (wave 2). Rare in 1v1 |
| An invincible fighter freezes his attacker, so a fighter just back from a respawn can punish a hit on him | That is Ultimate ([09]). The overlay shows him green and the view makes him blink |
| An upward air dodge from the top platform can pass the top line at 2249 sub-px a frame, and it shares `kb_speed` with a launch | §5's KO step skips a directional air dodge |
| A run off an edge now flies far: above the stick's speed only `air_friction` (5 a frame) slows it | Ultimate's rule ([07] N7). `air_friction` is on the panel. An owner decision |
| Holding down to fast fall now also falls through thin platforms | Ultimate's rule. `fall_through_stick` is on the panel. An owner decision |
| The walk and run skate until the art is redrawn | The §8.6 rule plants the feet at any speed. Track C has the numbers |
| Some edge classes are our guess | One table (§4.7.5) to change |
| Our hurtbox sizes are not Ultimate's (its data was not found) | Standing, their union is the old box. Exact sizes are wave 2 |
| The drawn sword does not follow several hitboxes | The data follows Ultimate's bands; the art follows the data after the art rework (PLAN §3: boxes never come from the drawing). The list is in `docs/research/parity/fix/boxes-data.md`, D.6 |
| Numbers marked unverified are wrong | Each is on the panel or named in "Still unverified" (§3.3, §4.7.11), with a starting value inside what is known. Try first: `turn_frames`, `skid_act_frame`, `heavy_landing_after`, `jump_speed_x_mul`, `bounce_hold`, `ground_bounce`. The side-by-side test (§1.4 item 13) finds the ones that matter |
| The research disagrees with itself (shield pushback at an edge: [03] against [06]; `d` with staling: [02] against [MH]; a hitlag minimum of 5) | Ultimate's own sources win: the shield stays on the edge ([03], "no edge slip since Smash 4"), `d` as [02] gives it, no minimum ([02]) |
| Muscle memory from M1: instant walk turns, crouching out of a run, drops from a run, 30-frame respawns | `HOW_TO_TWEAK.md` lists what changed (§11, Track E); the side-by-side test |
| The §14 numbers, §3.2's columns and §6.8 come from an integer model of the rules, not from the built sim | §12.2 step 7 runs the A checks of §14 on the built sim. A number that differs is checked against the rules of §4 to §6 before any data changes |
| A replay or an online match runs with different tuning or moves on each side | Online play exists now (`docs/net/DESIGN.md`): a match is refused unless both builds have the same id, and it fights with the data files' values, never the panel's (the full audit's DATA-1). Replays: none yet; a replay file would store both |
| The owner breaks a JSON file | The error is shown on screen with the move and field; the game keeps the last good data |
| The owner's tweaks make tests fail | Core tests never read `content/`. Only the KO band test can fail, and it should: it is the alarm |
| Two players on one keyboard lose key presses (a hardware limit) | Said in `HOW_TO_TWEAK.md`: use gamepads for more than one human |
| The four tracks disagree on a name | §8 is the only interface. Nothing outside it may be used across tracks |
| Events fire twice when rollback re-runs frames | Not a problem yet. Written here for M3: the view must skip events of re-run frames |
| The hold buffer fires a held button long after it was pressed: a shield held through hitstun air-dodges the frame it ends, a held Attack fires off a ledge | That is Ultimate ([01] §1.4, a known complaint). Not capped: the 24-frame cap is a mod's. Two tests lock it (§10) |
| Keyboard 2 (and keyboard 1 with light attack off): Numpad 1 a frame before the arrow gives a jab (the chord rule is gone). By the same order rule, an arrow a frame before Numpad Add starts a dash (Numpad 1 then gives a forward smash), and Numpad 3 a frame before the arrow gives an air dodge in place. Keyboard 1's defaults have the air dodge's order (Space a frame early: in place) | Numpad 4 is that keyboard's sure smash; it takes its direction a frame late. `HOW_TO_TWEAK.md` §3 says "the arrow first" and "Numpad Add first" for keyboard 2 (§2.3) |
| Keyboard 1: W is up and Jump, so its up attacks need close timing. The up tilt needs W and LMB on one frame (W first is a short-hop up air, LMB first a jab), or Shift + W first. The up smash needs RMB on W's frame or a frame before: W first starts a jump, and RMB in the jumpsquat is a short-hop neutral air (W reads 0 while RMB is held); RMB two frames early is a forward smash | §2.3's keyboard-1 table and `HOW_TO_TWEAK.md` §3 say so. The owner decides: keep it, or let a Smash press up during JUMPSQUAT start the up smash as Attack with the stick up already does (§2.3; a core change, and whether Ultimate's right stick does that in jumpsquat is unverified) |
| Keyboard 2: with Up held, Numpad 1 a frame or two after Numpad 0 gives a grounded up smash, not a short-hop up air (keyboard 1's light attack never does: W, then LMB is the short-hop up air) | Ultimate's up smash out of jumpsquat (§2.3, LIKELY). §2.3's keyboard rows say: Numpad 0, Numpad 1 and Up on one frame, or Numpad 1 after take-off. The owner decides: keep it, or allow that up smash only when the stick went up after the jump began (`y_age` ≤ `state_frame`). That leaves a pad's tap-jump up smash, but it departs from Ultimate and from `test_up_smash_out_of_jumpsquat` (a) |
| Ultimate's pad layout moves Attack to the right face button | The owner decides (§1.3). It is one line in `input_reader.gd` |
| Stick jump on by default surprises a pad player | F9 turns it off; the screen says which |
| The forward-smash threshold is not Ultimate's confirmed value | `fsmash_stick` is on the panel (Input), marked unverified |
| No jab lock with the shipped moves: `jab1` to `jab3`, `ftilt`, `utilt`, `fsmash` and `usmash` pass over a lying fighter (the Lie hurtbox's top is 12 px up; the jabs' lowest point is 16 px up). Of the ground moves only `dtilt`, `dash_attack` and `dsmash` reach him; aerials can, from low enough. Ultimate has jab locks | The lock rule is built and tested with low copies of the hitboxes (§10). The owner decides: lower the jabs' hitboxes, raise the Lie capsule, or accept |
| The CPU's aerials near an edge carried it off the stage, under the main platform, to its death (found by the integrator's recordings) | Rules 13 and 16 of §9 need 64 px of room toward the target's side (`AERIAL_ROOM` in `view/bot.gd`) |

### 12.2 Order

1. **Track A, step "contract":** `InputFrame`'s new bits (§8.7), the 7-button hold buffer, `_waiting()`, `smash_dir` and the dodge flicks' bookkeeping (§4.5; they change no old test: each Jump that `test_movement.gd` holds is used on the step it is pressed, and a used press is never pressed again by holding; `test_sim.gd`'s random held Jumps only check determinism), `Tuning` with the swap (§3.4 step 1), `Moves`, `Fixed`, `Combat`, the new fields and state names, `Sim`'s new signature, `events`, `hitboxes()`, `hurtboxes()`, `shield_circle()`, `winner()`, `apply_tuning()`. Behaviour may still be missing. Check: the 34 old core tests pass unedited; `test_tuning.gd` and `test_combat_math.gd` pass.
2. **Track A, step "Ultimate's movement":** §3.4 step 2 and §4.7, with its nine test edits and nothing else. Check: the 34 old core tests pass again; `test_movement_parity.gd` passes. The owner plays this build before attacks land.
3. **Track B** on top: both data files and `test_content.gd`. Check: the static Track B tests pass, the ones that only read the files: the file loads, timings agree, well-formed, the sword bands, the tuning keys and defaults, the missed and blocked smash checks and the held-shield count (§14 target 8). The sim-driven ones (the KO test and §14 targets 1, 2, 4, 5 and 6) wait for step 4.
4. **Track A, step "behaviour"**, in this order, tests green after each: the input rules of §2.3 and §2.4 (the stick table, stick jump and `JUMP_BOTH`, the dodge flicks, the shield lock, the right-stick dodges); attacks and charge; hits (the sweep, staling, the 1v1 rule, rage, crouch cancel), launch (the flipper, the start, the speed-up, the caps), hitstun and its cancel, bounces, DI, LSI, SDI; stacking; knockdown, lying and locks; the shield, its bubble and its break chain; dodges and dodge staling; invincible targets; KO, the top line and the end of the match; the replay and save tests. Check: every Track A test, `test_input.gd` included, and now every sim-driven Track B test: the KO test and the A checks of §14 targets 1, 2, 4, 5 and 6.
5. **Track D** on top. It needs `view/tuning_panel.gd` to parse: Track E's file, at least its stub (§8.8). Check: `test_bot.gd`; then by hand, a match against the CPU from start to "PLAYER 1 WINS" and a restart.
6. **Track E** last (it only needs `Tuning` from step 1, so it can be written any time). Check: its list in §11.
7. **Everything together:** the whole test suite, with the A checks of §14 on the built sim; then the owner's list in §1.4.

Tracks B, D and E can all be written while Track A works, because they only use §8. They can only be **run** in the order above.

---

## 13. Determinism checklist (Track A ticks every line before handing over)

Rollback and replays (PLAN §8.3, M3) only work if the same state and the same inputs always give the same next state, on every machine. Each line below is a way this has broken in other games.

**Numbers**
- [ ] No `float` anywhere in `core/`: no decimal literal, no `sin`, `cos`, `sqrt`, `pow`, `lerp`, `randf`, no `Vector2`, `Vector3` or `Rect2` (the `i` forms are fine). `test_core_uses_no_floats` passes.
- [ ] Every division is `int / int`, written in the order §6 gives. No `>>` used as a division: today's two uses (the button buffer and `checksum()`) are bit work and stay, and `stale` is only read and written with `<<`, `>>` and `&` on 6-bit slots.
- [ ] Every angle is in hundredths of a degree and goes through `posmod(…, 36000)`. Every % and damage is in thousandths. No function takes tenths or whole degrees.
- [ ] `mini`, `maxi`, `clampi`, `absi`, `signi` only. Never the untyped `min`, `max`, `clamp`, `abs`, `sign`.
- [ ] Trig only through `Fixed.isin()`, `Fixed.icos()` and `Fixed.iatan2()`, roots only through `Fixed.isqrt()`. The table in `core/fixed.gd` is the 91 literals of §6.4, read with its straight steps. `test_trig_table` and `test_iatan2_and_isqrt` pass.
- [ ] Every fractional factor of Ultimate's (the fresh ×1.05, the 1v1 ×1.2, the short-hop ×0.85, the stale table, rage, LSI, the player factor, the crouch ×0.85 and ×0.67) is an integer multiply and then a divide, in the order §6 writes it.
- [ ] The balloon routine (§6.5) is plain `int` and gives the values of `test_balloon_knockback`.
- [ ] Products and squares are done in plain `int`, never inside a `Vector2i`, `Vector3i` or `Rect2i` (32 bits, silent wrap); also the bubble test and the capsule touch test.
- [ ] The touch test (§5) uses integers only: a box cull in sub-pixels, then differences divided by 8 toward zero, and squared distances compared without division or square root. Every product is in plain `int` and under 10^18.
- [ ] The sim divides by these tunables only: `charge_max`, `weight + 100`, `shield_max`, the sum of two `push_weight`s and the directional air dodge's length. `Tuning` refuses 0 for each (§3.3, hard limits).
- [ ] The movement formulas of §4.7 divide only by literals (2, 10, 100, 127, 240, 12700, 600000), never by a tunable.
- [ ] `ledge_intangibility()` and `respawn_invincibility()` do one division each.
- [ ] The move loader enforces the limits of §8.3.
- [ ] Every formula of §6 gives the numbers of §6.8. The examples and the knockback and KO % columns of §3.2 come from one integer model of these rules (the "ledge" column is a hit 5 px in from the edge); the built sim must give the same numbers. The KB column is rounded; the `hit` event's `kb` is cut, so compare `KB / 1000` rounded, or allow 1 less.

**State**
- [ ] Every `Fighter` variable is in `FIELDS` or starts with `_`. `test_every_public_fighter_variable_is_a_saved_field` passes.
- [ ] Every `_` variable is written in a step before it is read in that step, and none carries anything to the next step. The sweep's `_x0`, `_y0`, `_f0`, `_move0`, `_facing0` are written in §4.6 step 0, before the OUT and frozen branches, and read only by `hitboxes()` later in the same `Sim.step()` (and by the view after it); `_init()` and `load_state()` set `_move0 = −1`. `_landed_now` is set to false at the top of every step before anything reads it. `_stunned` is written in C4 before C7 reads it.
- [ ] No sweep when the two centres are more than `SWEEP_MAX` (128 px) apart on either axis.
- [ ] Every value a rule must remember from one frame to the next is a saved field of §7: the stale queue, dodge staling, `invincibility`, `top_fall`, the down timer and `locks`, the launch's source and speed-up, `smash_dir`, the dodge and dash flicks (`flicks`). None lives in a `_` variable or on the Sim.
- [ ] `Sim` has no variables beyond `frame`, `rng`, `stage`, `fighters`, `events`, `tuning`, `moves`. No `static var` in `core/`. (Two shield records on one target in one frame, and each attacker's rebound, use local variables of `step()`, §5.)
- [ ] `winner()` is worked out from the fighters' Lives each time it is called. It is never stored.
- [ ] Nothing in `core/` reads `events`. `load_state()` empties them.
- [ ] `step()` reads `Tuning` and `Moves` and never writes to them.
- [ ] `spawn()` resets every new field of §7: `invincibility`, `top_fall`, `smash_dir`, `kb_from`, `fly_f0`, `fly_f`, `sdi_wait` (to −1), `sdi_buf`, `short_hop`, `stale` and `flicks` (to `FLICKS_EMPTY`) included. `_enter()` sets `move = -1` for every state but ATTACK and AIR_ATTACK.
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
- [ ] A hit on an invincible fighter changes nothing on him: only the attacker's hitlag, mask bit and stale queue, and the event.
- [ ] The launch starts on the last frozen step, or at the hit when there is no hitlag, and never on any other step.
- [ ] The top-line test reads `kb_speed` and `kb_angle` as the fighters' step left them (after this frame's decay).
- [ ] DIZZY's mashing reads only this step's input, `prev_input`, `x_age` and `y_age`.
- [ ] `_use()` is called only where the action then certainly happens.
- [ ] The hold rule runs inside `_read()`, after the ages grow and before any `_use()` of the step, on frozen steps too.
- [ ] A flick is spent only by writing `AGE_CAP` into `x_age` or `y_age` and `NO_PRESS` into that axis's slots of `flicks`, which are saved. Nothing else remembers it.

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
- [ ] Each swapped `Fighter` constant appears in `fighter.gd` only on its own `const` line (and `AIR_JUMPS` once more, in `var jumps_left := AIR_JUMPS`): 21 after step 1, 39 after step 2 (other sections may add constants of their own). Search each name as a whole word.
- [ ] With `kb_speed == 0`, the new landing test (`y - py >= 0`) decides exactly as today's code does. The ledge grab test differs from today's only where §4.7.8 says (the fighter must be moving down).

**Left and right**
- [ ] `test_facing_left_mirrors_everything` passes to the sub-pixel, and covers a blocked hit, a roll and an air dodge. Division cuts toward zero everywhere; `isin`, `icos` and `iatan2` are exact mirrors, and so are DI (`test_di_bends_at_most_di_max`) and the flipper (`test_flipper`).
- [ ] The pushback, the rebound, the roll, the pull and the waveland are signed and divide toward zero, so they mirror. The ledge snap's halfway point is `hx + (x - hx) / 2`. `_drive()` compares with `vx * t <= 0` and `absi()`.
- [ ] Every hitbox and hurtbox point is `x + facing × dx`. The POS flip uses the attacker's facing when both fighters stand at the same `x`.
- [ ] The right-stick direction is left or right in world terms. Forward and back come from `facing`, as for the left stick, so a mirrored input gives the mirrored move.
- [ ] Track A runs mirrored copies of the dash-back, skid, run-turnaround and teeter tests, facing left.
- [ ] The only things that do not mirror are the tie-breaks by player number: equal KB on one target (§5), today's ledge trump, the body push of two fighters on one sub-pixel facing the same way, both with a push body as the step began (the lower number goes left), and the record-order ties of shield records (equal shieldstun, and which record breaks a shield; §5 steps 5 and 6, §6.6). The centre-line test in `_push_out_of_main_platform` no longer meets a fighter at the centre: one who starts a move inside the main platform goes up onto its top (§4.3), and one who falls onto it lands unless his centre is past an edge, so it mirrors.

---

## 14. Feel targets

The tests of §10 prove the rules are built right. These ten targets say whether the fight is **fun and readable in its first minute**. Each has a number, a way to check it, and what the reference models give (weight 100, default tuning, no DI unless said). The rules are Ultimate's, so if a target fails, change the data (§3.2, §3.3), never a rule.

"The model gives" comes from one integer model of the rules of §4 to §6 on the data of §3.2, the one behind §6.8 and §3.2's columns. "Not rerun" marks a number it did not recompute. The A checks then run on the built sim (§12.2 step 7).

How each is checked:
- **A** = automated. Track B adds it to `tests/core/test_content.gd`, next to the KO test. Like the KO test it reads `content/`, so it is also the alarm when the owner's tweaks break a target.
- **P** = playtest, by the owner, with the standing dummy (F6) and the overlay (F1). Ten tries each unless said.

| # | Target | Check | The model gives |
|---|---|---|---|
| 1 | **The jab combo is reliable.** Three Attack presses (LMB on keyboard 1) land all three hits on a standing fighter from every distance at which the first jab touches, at 0, 60, 120 and 180 % | A: `test_jab_combo_connects_at_every_range` (distances 0 to 32 px in steps of 4, and 35). P: 10 of 10 | All three hit from 0 to 37 px at every %. DI does nothing to a jab (DI works on tumble only); SDI can still move the victim out, as in Ultimate |
| 2 | **Jump + Attack hits.** A rising short-hop `nair`, `fair` and `bair` (Jump and Attack pressed on the same frame) hit a fighter standing in front (behind for `bair`) on at least 2 of their active frames | A: `test_short_hop_aerials_hit_a_standing_fighter`, exactly as in §10 (`nair` at 0 and 20 px in front and 20 px behind, `fair` at 10, 25 and 40 px, `bair` at 15, 25 and 40 px behind). P: 9 of 10 | Rerun with the short hop of §4.7 (34 px, was 37) and the stick of §10, with and without its drift at take-off: on 2 or more frames, `nair` from 0 to 22 px either side, `fair` from 8 to 49 px (9 to 50 with the drift), `bair` from 11 to 50 px behind (12 to 50). So `bair` is checked from 15 px. A rough model: the rounded top of the hurtbox trims reach near the top of the hop |
| 3 | **The keyboard gives the move you meant.** On keyboard 1's defaults the owner gets the right move 9 times in 10 for each of: the jab combo (three LMB clicks, or hold LMB); A or D + LMB (side tilt); RMB with a direction (smash); W + LMB on one frame, or Shift + W then LMB (up tilt); tap W, then LMB (short-hop aerial); Space with A or D (roll) | P, reading the move name on the overlay | By §2.2's light attack and §2.3's keyboard-1 table: LMB never smashes, RMB takes its direction up to 1 frame late, and the up tilt needs W and LMB on one frame (or Shift first). Without light attack (keyboard 2) Attack may follow the direction by up to 5 frames (3 up or down) for a smash; if tilts turn into smashes there, use the modifier, or the smash windows' low setting (5 and 3) |
| 4 | **No hit is punishable on hit.** After any ground attack hits a fresh fighter (0 %) at the closest distance that hitbox reaches, the fighter who was hit cannot land an attack before the attacker is free again. Counted as: from where he is on his first free frame, the victim dashes in at once (4 px a frame) and jabs (5th frame, 36 px reach), or uses his fastest aerial (6th frame) if he is in the air. That is a stand-in for his real fastest answers (a dash into a short-hop `fair`, or the dash attack once the smash window has passed), which are no quicker | A: `test_no_ground_attack_is_punishable_on_hit`, exactly as in §10 | The corrected slide of §6 makes `fsmash` punishable on hit at low %: the sweetspot at 0 and 5 % (free 10 and 9 frames late, 40 and 44 px apart, needs 6 and 7), the sourspot at 0 and 5 % (7 and 6 late, 33 and 35 px, needs 5). Safe from 10 %. Everything else holds: the `usmash` sweetspot and sourspot 5 late with the target in the air beside the attacker (needs 6); the late hit of `dash_attack` 4 late at 29 px, the target in the air (needs 6); `dsmash` front 9 late at 63 px (needs 12); `jab1` and `jab2` 3 late, `jab3` 1 late. Checked at 0, 30, 60, 100 and 150 %, and `fsmash` every 5 % up to 30. **The owner decides**: accept it (the target then reads "from 10 %"), or raise `fsmash`'s bkb. Until then the A test checks `fsmash` from 10 % |
| 5 | **Low % has combos.** At 0 to 60 % `dtilt` and `utilt` leave the attacker free at least 6 frames before the target, and by then the hit has carried the target less than 20 px sideways (so a tilt landed from close up leaves him in reach). `dtilt` → jab, `dtilt` → `utilt` and `utilt` → `utilt` work at 0 to 30 %; `utilt` → jump → `uair` works at 30 to 80 % | A: `test_tilts_start_combos` (the frame advantage, and how far the hit has carried the target when the attacker is free, at 0, 30 and 60 %). P: 8 of 10 for each of the four combos | `dtilt` +8, +12, +16 frames at 0, 30, 60 % (target 12 to 18 px further, 16 to 32 px up). `utilt` +6, +11, +15 (target 2 to 3 px to the side, 23 to 59 px up; at 60 % it tumbles) |
| 6 | **KOs come around 100 to 130 %.** With no DI, from centre stage: `fsmash` 125 to 140, `usmash` 115 to 130, `dsmash` and `bair` 135 to 155. Nothing but a charged smash or a spike KOs under 60 % anywhere. Over 10 matches the middle KO is between 90 and 130 %, at least 4 different moves take a Life, and a 3-Life match of two lasts 2 to 4 minutes | A: the KO test of §10, and the same test for `usmash`, `dsmash` and `bair`. P: note the % and the move of every KO for 10 matches | Centre / 5 px from the ledge: `fsmash` 128 / 71, `usmash` 125 off the top from anywhere (110 from a low platform, 94 from the top one), `dsmash` 145 / 66 and 140 / 63, `bair` 136 / 76. With the best DI (the stick tried every 10°): `fsmash` 139 / 79, `usmash` 127, `dsmash` 161 / 77 and 155 / 74, `bair` 148 / 85. Full-charge `fsmash` 84 / 42. Spike off stage from about 40 (not rerun). Matches run longer than before: the respawn takes 120 to 360 frames |
| 7 | **A missed or blocked smash is punished.** Every smash leaves at least 20 frames between its last hitbox frame and `iasa`. On a shield, a defender who lets go of his shield is free at least 5 frames before the attacker (what a jab needs) for every uncharged smash, `dash_attack` and `jab3`. Tilts, and aerials that hit just before landing, are safe on shield | A: `test_a_missed_smash_can_be_punished` (§10) and `test_a_blocked_smash_can_be_punished` (from the data, for each hitbox of each smash, of `dash_attack` and of `jab3`: `iasa` − its first frame − its shieldstun − 12 ≥ 5. The 12 is the frame after shieldstun plus the 11 frames of the drop: a safe lower bound, since Ultimate's jump and up smash cut the drop short) | Missed: `fsmash` 27, `usmash` 27, `dsmash` 24 frames. Blocked, fresh, with §6.6's shieldstun: `fsmash` 7 (sourspot 9), `usmash` 10 (sourspot 11), `dsmash` 14 (front) and 5 (back; this needs its `iasa` of 42), `dash_attack` 5, `jab3` 7. A full-charge `fsmash` leaves 4: more damage is more shieldstun, as in Ultimate, and a jump into an aerial still punishes it. Tilts leave the attacker free 0 to 6 frames before a defender who drops his shield (`utilt` 0, `ftilt` 3, `dtilt` 6); `nair`, `fair`, `bair` and `uair` that hit on their last frame in the air, 5 to 8 (not rerun) |
| 8 | **Shields are honest without grabs.** A fighter who only holds his shield against steady attacks loses it in under 3 seconds, and the break is long enough for a full-charge `fsmash`. Shielding everything is never the best plan | P: CPU on SHIELD (F6); attack it with `ftilt` only, then jab combos only, then landing `fair` only, and time the break. A: `test_a_held_shield_breaks_under_pressure` (9.0 % on the shield every 32 frames breaks it within 150 frames; arithmetic, §10) | Untouched, a held shield breaks on its 334th frame (5.6 s). A blocked `ftilt` every 32 frames (the A test): the move stales, so the hits do 9.45, 8.31, 7.66, 7.07 and 6.55 %, and the fifth breaks the shield, at frame 128. The playtest's break times (`ftilt`, jab combos, landing `fair`) are not rerun. After a break: a 63-frame flight, 56 frames down and standing up, 400 − % dizzy with no minimum (mashing shortens it), then a 33-frame wake-up: 552 frames at 0 % with no mashing. A full charge needs 75 |
| 9 | **Getting hit is not the end.** A fighter with his air jump gets back to the stage or the ledge from anywhere inside the side blast zones that is no lower than 40 px under the ledge (on the causeway, which has no ledge, from about 135 px out at the floor's height and 110 px out 40 px under it, §1.3). After a launch steeper than 50° he can always act (jump, aerial, air dodge) before he comes back down to the floor. A fighter who lies after a missed tech gets up by himself within 245 frames of the landing (the 25-frame bound, then 220), safe for 22 of his 29 getup frames | A: `test_the_bot_comes_back_from_off_stage` (§10), run from two more starts: 5 px inside the side blast zone at ledge height, and 100 px out and 40 px under the ledge. A: `test_lying_lasts_the_bound_and_220_frames_then_gets_up`. P: the owner, launched by the CPU's `fsmash` at 60 to 100 %, gets back 8 times in 10 | Back from 149 px out at ledge height and from 140 px out at 80 px under it (a rough model of drift and the air jump, from before the new fall speeds and heights: trust the test). Every launch steeper than 50° that tumbles leaves at least 7 free frames before the floor (the fewest: `dash_attack` at 19 %; the late `dash_attack` and `dair` id 1 10, `dtilt` 11, the `usmash` sourspot 13, `utilt`, `uair` and the `usmash` sweetspot 14). **It fails for one hit:** `dair` id 0 on a standing fighter. The floor turns the spike straight up (§6.3), and from 45 % to about 65 % he is free only 0 to 4 frames before he lands (0 at 45, 48 and 49 %). **The owner decides**: accept it (the bounce off the floor is Ultimate's rule, [02] SURE), or change `dair` id 0's numbers. Never the rule. Flat launches that reach the floor in hitstun bounce off it, as in Ultimate when the tech is missed: `fsmash` at 41 to 56 % (and 59), its sourspot 50 to 74 % (and 79), `ftilt` 61 to 86 % (and 90, 91), `fair` 63 to 82 % (and 86), `nair` 84 to 109 % (and 114), `jab3` 69 to 108 % (and 115, 116), `dsmash` front 32 to 84 % and back 30 to 81 % (from 74 and 70 % the bounce carries him off the stage), `bair` 45 to 60 %. Each bounces once, about 2 to 4 px up, and he is free at least 1 frame before he lands for good (`dsmash` 3, `bair` 7). Platforms were left out of this count. Free frames count from his first free step to his landing step. A fighter who does land in tumble lies up to 245 frames, open to hits: a bigger reward for a knockdown than before (§12.1) |
| 10 | **Hits are heavy and readable.** Both fighters freeze 7 frames on a jab, 12 on `ftilt`, 16 on `fsmash`, 20 on a full charge (fresh moves, 2 fighters). In a blind test with `hitlag_scale` at 100 and then at 0, the tester prefers 100 and says why. In 9 of 10 KOs the player who lost the Life can name the move that did it. No fighter is ever both alive and invisible (the off-screen arrows), except the 60 frames after a KO, when Ultimate hides him too | A: `test_hitlag_matches_ultimate` (§10). P: the blind A/B; "what hit you?" after each KO for 10 matches | 7, 12, 16, 20. With 4 fighters: 7, 11, 15, 18. `jab3` 14 (its hitlag ×1.5) |

What to do when a target fails, in order (COMBAT §9): compare with Ultimate first; then one number at a time on the panel: movement, `hitlag_scale` and the shake, landing lags, `launch_rate` against the blast zones, the shield numbers. Write the playtest up in `docs/playtests/`, as COMBAT §7 asks.

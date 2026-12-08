# How the engine runs a fighter: what Melee's source shows, checked against Ultimate

Topic: the per-frame update order (one fighter and the whole match), how an action state is built, shared behaviour, input storage, hitlag, landing, edges, teeter, hit detection.

**How to read this file**
- Melee facts come from the decompiled source at https://github.com/doldecomp/melee. We only read it. Paths are relative to that repository. Function names appear only so we can find the code again. Nothing here is code to copy, and none of Melee's names or identifiers belong in our project.
- Melee's numbers are Melee's own (its units, its data file). Where Ultimate's rule is known, Ultimate's wins, and the file says so.
- Confidence: **SURE** = a source states it for Ultimate. **LIKELY** = stated for Smash 4, or a mod or calculator treats it as vanilla. **UNSURE** = inferred. Melee facts were read directly in the code, so they are certain for Melee, but on their own they say nothing about Ultimate.
- "The reference" = `docs/research/smash_ultimate.md`.

---

## Part 1. Rules and numbers

| # | Rule | Ultimate | Source | Confidence |
|---|---|---|---|---|
| 1 | Which input wins when several are ready on the same free frame | Special, then shield, then attack, then jump, then stick (movement). Buffer of 9 frames; a button held into the window also buffers | https://www.ssbwiki.com/Buffer (fetched this round: the page gives the order for Smash 4 and says Ultimate "largely retains" that system) | LIKELY |
| 2 | Attack pressed during jumpsquat | Always a short-hop aerial, even with jump held | https://www.ssbwiki.com/Buffer, reference §2 | SURE |
| 3 | When the launch speed slows | The fighter moves by launch speed plus own speed, **then** the launch speed drops by 0.051 along its angle | rubendal SSBU-Calculator, `js/knockback.js`, trajectory loop (https://github.com/rubendal/SSBU-Calculator) | LIKELY |
| 4 | Launch while sliding on the ground | The sideways launch speed drops by the fighter's **traction** each frame, not by 0.051 | Same file, sliding branch; the reference §5 also quotes HDR's vanilla side: "traction while in hitstun ×1.0" | LIKELY |
| 5 | DI | Read on the last hitlag frame | Reference §5 | SURE |
| 6 | SDI | 2 units per push, at most one push every 4 frames, from the 2nd hitlag frame | Reference §5 | SURE (as marked there) |
| 7 | Hitlag when hit again while still frozen | Not stated anywhere I found | https://www.ssbwiki.com/Hitlag (fetched: silent on it) | not found |
| 8 | Hitboxes between frames | A hitbox covers last frame's position, this frame's, and the line between. Hurtboxes don't | Reference §9 | SURE |
| 9 | Several hitboxes of one move touching | The lowest ID wins | Reference §9 | SURE |
| 10 | Teeter | Walking slowly to an edge stops you at it. You only go over with the stick past a threshold. Any action ends it. No threshold is published | https://www.ssbwiki.com/Teeter (fetched) | SURE (rule); threshold not found |
| 11 | Ground attacks at an edge | Ordinary grounded attacks don't slide off by themselves; only a windbox push takes them over | https://www.ssbwiki.com/Edge_cancel (fetched; implied, no game named) | UNSURE |
| 12 | Landing lag ended by sliding off an edge | The reference says landing lag can be edge-cancelled, though air dodges can't. /Edge_cancel says that from Smash 4 on, only "specific actions and moves" can | Reference §2 vs https://www.ssbwiki.com/Edge_cancel | conflict, UNSURE |
| 13 | Landing | Light landing 2 frames. Heavy landing 2 to 6 frames depending on the fighter, after falling at top speed for a while | Reference §2 | SURE |
| 14 | Aerial landing lag | Set per aerial. Landing inside an auto-cancel window gives only normal landing lag | Reference §4 | SURE |
| 15 | Fast fall | Tap down while falling, not in tumble. Fall speed jumps straight to fast-fall speed | Reference §2 | SURE |
| 16 | How an action state is built | Each "status" has a setup script run on entry, a main script (runs once, then a per-frame loop that holds the exits), an every-frame calculation script, and an end script run on leaving | smashline wiki, "Status Scripts" (https://github.com/blu-dev/smashline/wiki/Status-Scripts). Seen only as a search summary: the page returned 404 when fetched | UNSURE |
| 17 | Phase order inside a frame; order between players | Not found | | not found |
| 18 | ECB shape, its lock after leaving the ground, sub-steps | Not found (reference §11 also lists it as missing) | | not found |
| 19 | Stick dead zone, walk/dash/flick thresholds | Not found (reference §11) | | not found |

### Notes: how Melee does it, where, and what it means for us

#### N1. The whole match, one frame

**Melee.** Every game object (fighter, item, stage, camera) registers a few per-frame jobs, each with a priority number. Each frame the scheduler runs priority 0 for every object, then priority 1 for every object, and so on up. Within one priority, objects run in their list order. I didn't check whether fighters are listed by slot or by creation order. So the match moves one phase at a time: every fighter counts down hitlag, then every fighter advances its animation, then every fighter reads input, then every fighter moves, then every fighter collides with the stage, then all hitboxes are tested, then all hits are applied. Stages move at the same priority as fighter physics (4), so a moving platform has already moved when fighters collide with it at 6.

**Where.** `src/sysdolphin/baselib/gobj.c` (the loop over priorities) and `gobjproc.c` (jobs queued by priority). `src/melee/ft/fighter.c`, `Fighter_Create`, lines ~899–913, registers the fighter's jobs: 0 hitlag, 1 animation and script, 2 CPU, 3 input, 4 physics, 6 stage collision, 7 IK, 8 accessories, 9 hitbox and hurtbox positions, 12 grab detection, 13 attack detection, 14 hit resolution, 16 cloth and hair, 18 camera, 22 player bookkeeping. Items: `src/melee/it/item.c` ~974–983. Stages: `src/melee/gr/`.

**For us.** `Sim.step` runs each fighter's whole step, then ledges, then finds hits, then applies them (MVP §5). For everything that matters this is the same as Melee, because nothing in a fighter's own step reads another fighter (MVP §5 step 2). Keep that rule: anything that reads two fighters (ledge occupancy, grabs, body pushing) belongs in a later pass, as it does in Melee. Ultimate's own order isn't published (row 17).

#### N2. One fighter, one frame (Melee)

| Phase (priority) | What happens | In hitlag |
|---|---|---|
| Hitlag (0) | Count hitlag down. At 0, run the state's after-hitlag hook (a hit fighter's DI and automatic SDI happen here), then unfreeze | runs |
| Animation (1) | Advance the animation by its rate. Run the move's command script up to the new frame (hitboxes on and off, the interrupt flag, intangibility...). Tick the per-frame counters. Run the state's animation callback, which ends the state when the animation runs out. A hit fighter's hitstun also counts down here | frozen |
| CPU (2) | The AI writes its pad | |
| Input (3) | Shift the input history; read the pad; apply dead zones; work out pressed and released buttons, stick-crossing counters and frames-since-press counters; then run the state's input callback (the interrupt list) | input is read and presses pile up; the callback waits |
| Physics (4) | The state's physics callback sets the fighter's own speed (gravity, drift, friction, fast fall). Then the launch speed slows, then own speed, launch speed and shield push are added to the position. The blast-zone test is here | frozen |
| Stage collision (6) | Count the ECB lock down; rebuild the ECB; run the state's collision callback, which keeps the fighter on the floor, stops him at an edge, lets him walk off, lands him, catches a ledge, or stops him at a wall or ceiling. Landing and ledge catches change the state here | runs (only SDI moves him then) |
| Box positions (9) | Hitboxes and hurtboxes follow the bones | runs |
| Grabs (12), attacks (13) | Detection only: results are written to logs | runs |
| Resolution (14) | Each fighter applies its logs: damage, launch, the new state, and hitlag. Shield regrowth is also here | runs |

`src/melee/ft/fighter.c`: `Fighter_procHitlag` (~1395), `Fighter_procAnim` (~1446), `Fighter_procInput` (~1778), `Fighter_procUpdate` (~2153), `Fighter_procMap` (~2476), `Fighter_procCollPos` (~2552), `Fighter_procGrabColl` (~2589), `Fighter_procAttackColl` (~2621), `Fighter_procCollResolve` (~2807).

**For us.** MVP §4.6 has the same order inside a step: frame counter, input, state logic, physics, landing, ledge. Then come hits, after every fighter has moved (MVP §5). Melee runs the animation end (step 1) before input (step 3), so a state that ends on this frame hands over, and the next state's interrupts run **on the same frame**. That is MVP §4.1's "leaves and acts on that same step". These match.

#### N3. What an action state is (Melee)

**Melee.** One table entry per action: the animation, flags saying what survives a change of action, the attack ID (used for staling), and five callbacks: animation (phase 1), input/interrupts (3), physics (4), stage collision (6), camera (18). A single change-action function does all the bookkeeping. It installs the new callbacks, clears every one-shot hook (before, during and after hitlag, on dealing damage, on hitting a shield, on taking damage), resets per-action flags unless the entry says keep them (fast fall, hitboxes, hurtbox state and more), turns the interrupt flag off, and starts the animation. It can start mid-animation; then the script fast-forwards to that frame without its side effects.

Shared behaviour is reused in two ways:
- Every "can I do X now?" is one function that tests the input and, if the test passes, enters X and returns true. A state's input callback is just an ordered list of these, and it stops at the first that fires. Standing, landing, crouching and the end of an attack all reuse the same list, sometimes trimmed.
- Physics and collision callbacks are picked from a small shared set: ground friction or acceleration, air drift with gravity and fast fall, three ground-edge behaviours (N9), and air collision with or without ledge catching, each with a landing callback.

Interrupting a move early: the move's script raises an "interrupt allowed" flag on its IASA frame, and the move's input callback runs the shared list only while the flag is up.

**Where.** `src/melee/ft/types.h` (the state table entry, ~1175–1205), `src/melee/ft/forward.h` (keep-flags, ~177–256), `src/melee/ft/fighter.c` `Fighter_ChangeMotionState` (~935–1393), and `src/melee/ft/kinds/ftCommon/` (one file per common state; each `*_CheckInput` function is a test-and-enter).

**For us.** COMBAT §3 ("one function per state with all its exits") is this design. A small habit worth copying: one `_try_X()` per action that both tests and enters, called in a fixed order. Then every free state uses the same order (Part 2, row 1) and nothing is written twice. Ultimate is built much the same way (row 16, UNSURE).

#### N4. Move scripts (Melee)

**Melee.** Each animation has an event list. Every frame a timer drops by the animation rate, and events run while the timer is at or below 0. The list can wait for N frames or until frame N, loop, call a subroutine, jump, and end. Events include: create, move and remove hitboxes (a new hitbox group clears the "already hit" list), set the interrupt flag, intangibility for the whole body or one bone, mark the fighter airborne, open a jab-combo window, mark the smash-charge frame, mark an aerial's landing-lag window, play sounds and effects. Hitlag freezes the timer too.

**Where.** `src/melee/ft/ftaction.c` (event table ~173–209, hitboxes ~287–363, interrupt flag ~507–512, interpreter ~1323–1427), `src/melee/lb/lbcommand.c` (waits, loops, subroutines).

**For us.** Our move JSON (`from`/`to` hitbox frames, `iasa`, `next_from`, `movement` frames, `landing_lag`, auto-cancel window) carries the same information. Nothing is missing for the MVP.

#### N5. Input storage (Melee)

**Melee.** Per fighter it keeps:
- 3 frames of stick, C-stick, trigger and button history;
- dead zones (a value inside is 0), pressed and released buttons;
- per stick axis and direction: frames since the stick crossed the "smash" line, and how long it has stayed past it ("none" = 254 once back inside);
- frames-since-press counters for several buttons.

A flick is "stick past the line AND crossed fewer than W frames ago". Whatever uses a flick (dash, smash turn, fast fall, tap jump, platform drop, SDI) stamps the counter to "none", so one flick gives one action. A jump remembers what started it (button, stick or C-stick), and the short-hop test in jumpsquat checks the release of that same input. During hitlag the input is still read and presses pile up, but the interrupt list doesn't run. Melee has no general buffer: a press only acts on its own frame, apart from one exception (N7).

**Where.** `src/melee/ft/fighter.c` `Fighter_procInput` and its helper (~1759–2144); `src/melee/ft/types.h` (common data ~80–480, input fields ~1587–1619); `src/melee/ft/kinds/ftCommon/ftCo_Jump.c`, `ftCo_KneeBend.c`, `ftCo_Dash.c`, `ftCo_Pass.c`; fast fall in `src/melee/ft/ftcommon.c` (~480–525).

**For us.** `core/fighter.gd` keeps `x_age`/`y_age` and fires `_flick_x`/`_flick_down` only on the frame the stick first reaches HARD. That gives the same "one flick, one action" without stamping. Ultimate's 9-frame press buffer (row 1) replaces Melee's raw counters, as MVP §4.5 already does. Melee's thresholds (dead zone, smash line, tap jump) are Melee's; Ultimate's aren't published (row 19).

#### N6. Interrupt order (Melee, for comparison)

- **Standing:** special > item throws > grab > forward/up/down smash > forward/up/down tilt > jab > spot dodge > shield > taunt > jump > dash or smash turn > crouch > turn > walk (`ftCo_Wait.c`).
- **Landing**, once interruptible: the same list, but crouch only on its first allowed frame (`ftCo_Landing.c`).
- **Crouch:** the standing list, then platform drop. A down-flick on a platform drops after a short delay if the fighter is still on the platform; holding shield turns the flick into an instant drop (`ftCo_Squat.c`, `ftCo_Pass.c`).
- **Jumpsquat:** grab and up smash can cancel the jump, then the short-hop release test (`ftCo_KneeBend.c`).
- **Air** (jump, fall, after a drop): special > item throw > tether or air grab > air dodge > aerial > double jump (`ftCo_Fall.c`, `ftCo_Jump.c`). Fast fall is not in the list: the air physics tests it, and only while the fighter is already moving down (`ft_081B.c` `ft_80084DB0`).

Melee, like Ultimate, puts attacks before jump. The MVP doesn't (Part 2, row 1).

#### N7. Hitlag, DI, hitstun (Melee)

**Melee.**
- A hit sets hitlag during resolution (phase 14). The value is worked out from this frame's hit and **replaces** whatever freeze was left; a crouching victim gets less.
- During the freeze, a hit fighter's per-frame hook moves him a little toward the stick (SDI), only when the stick crossed the line recently, and then stamps the counter. So it's one push per fresh crossing, every frame. Ultimate instead allows one push every 4 frames (row 6).
- When the freeze ends, the after-hitlag hook does the automatic SDI and then the DI (it turns the launch toward the side the stick is on), using that frame's stick.
- Hitstun counts down in the animation phase. On the frame it reaches 0 the fighter can act, because input runs after animation. After that the damage animation keeps playing, but the whole air or ground interrupt list is open.
- A jump pressed in the last few frames of hitstun is replayed on the first free frame: a tiny jump-only buffer.
- Landing while hit depends on launch speed: fast means a bounce or knockdown, medium means a normal landing, slow means he keeps flinching on the ground.

**Where.** `src/melee/ft/fighter.c` (hitlag enter and exit ~2729–2805; hitlag set in resolution ~2965–2990), `src/melee/ft/ftcommon.c` `ftCommon_CalcHitlag` (~658), `src/melee/ft/kinds/ftCommon/ftCo_Damage.c` (SDI ~500, DI ~522–598, hitstun countdown ~851, interrupts after hitstun ~898–950, landing ~965).

**For us.** MVP §4.6 B.3 (DI from the stick on the last frozen frame) matches Ultimate (row 5) and Melee. MVP's "act on the step after `stun` frames" is equivalent. MVP's buffer covers what Melee's jump replay does. One open point is hitlag on a re-hit (Part 2, row 6).

#### N8. Moving and the launch (Melee)

**Melee.** The fighter has his own speed, a separate launch speed, and the attacker's shield push. On the ground, own speed runs along the floor slope. In the air, the launch slows by a fixed amount along its angle **before** it is added to the position. On the ground, the launch slows by the fighter's traction times a common factor, along the floor. On landing, the ground speed is capped and the air speed carries into it.

**Where.** `src/melee/ft/fighter.c` `Fighter_procUpdate` (~2153–2438).

**For us.** Ultimate differs from Melee on the order. The calculator moves first and slows second (row 3), and that is what MVP §4.6 step 7 does, so keep it. Ultimate agrees with Melee that a ground slide slows by traction (row 4), and the MVP doesn't (Part 2, row 2).

#### N9. Stage collision, ECB, edges, teeter (Melee)

**ECB.** A diamond (top, bottom, left, right) rebuilt every frame from 6 bones relative to the fighter's origin. It has a minimum width and height. On the ground its bottom is pinned to the feet; in the air it never goes below them. When the fighter leaves the ground, the bottom point is **locked** for 10 frames, so legs tucking up in a jump don't suddenly change what touches a floor; landing unlocks it. ECB size changes blend in over the movement. Each frame's movement, plus any ECB growth, is split into equal sub-steps of at most 6 units (Melee units). Collision runs after each sub-step and stops once something is hit. `src/melee/mp/mpcoll.c`: ECB build ~330–441, lock ~603–641, sub-steps ~889–960. `src/melee/ft/ftcommon.c` ~527–612 has leaving and landing on the ground.

**Leaving the ground.** Walking off spends the ground jump and keeps the air jumps. Landing restores all jumps and the wall jump. Then the state's landing callback picks Landing, a special landing, an aerial landing with its lag, or standing. Light or heavy landing is chosen by the vertical speed on touchdown (`src/melee/ft/ftchangeparam.c`). Landing lag is made by stretching one landing animation to the wanted number of frames. An aerial gives its own landing lag only if its script has the landing-lag window open; otherwise it is a normal landing (`ftCo_LandingAir.c`, `ftCo_AttackAir.c`).

**Three ground-edge behaviours**, chosen per state (`src/melee/mp/mpcoll.c` ~3494–3637 and the dispatcher ~3748; `src/melee/ft/ft_081B.c` ~392–423 and ~1035–1162):

| Behaviour | States |
|---|---|
| Always stop at the edge | Jab, side tilt, side smash, dash attack (the ground attacks I checked), rolls and spot dodge, teetering itself |
| Teeter rule: stop at the edge if facing it and the stick toward it is below a threshold (0.75 in Melee) | Walking, landing |
| Can go over the edge (the state then becomes falling) | Dash, run, crouch, jumpsquat, shield (with a special slip case), hit on the ground |

**Teeter.** A walk or landing stopped by the rule goes into a teeter state with its speed set to 0. Walking on needs the stick past the same threshold. If the floor disappears he falls; if he moves away from the edge he goes back to standing (`ftCo_Ottotto.c`, `ftCo_Walk.c`).

**Ledge catch.** Air states pick a collision mode that can catch ledges, and catching is off while the ledge cooldown runs. A catch needs: the catch box touching a ledge, the stick not held down, and the ledge free. If another fighter holds it, the catch fails; Melee has no trump. On a catch the fighter faces the ledge, stops, and snaps to the hang point (`src/melee/ft/ftcliffcommon.c`, `ftCo_FallSpecial.c` ~136).

**For us.** We have no ECB: a feet point, a fixed box and a swept landing test (MVP §4.3 and §4.6) don't need a lock or sub-steps, because nothing animates the box. Holding down to skip a ledge is already in (`_sy < PUSH` in `core/fighter.gd`). Ultimate trumps an occupied ledge, and MVP has TRUMPED. Edge behaviour per state is the open point (Part 2, rows 3 and 4).

#### N10. Hit detection and resolution (Melee)

**Melee.**
- Each fighter, as the target, loops over the other fighters as attackers, in list order. It skips the same player, teammates when team attack is off, and some grab cases.
- (a) **Clank**: when both fighters are on the ground, the attacker's hitbox is tested against the target's own hitboxes. Each pair is tested only once (from the fighter later in the list).
- (b) **Shield**: if the target's shield is up and the hitbox touches it, it's a shield hit.
- (c) **Hurtboxes**: otherwise the hitbox is tested against the target's hurtboxes in order (none at all while intangible). The first one it touches records a hit, and the next hitbox is tested.
- Each hitbox remembers whom it has hit, so it hits each target once.
- Hitboxes sweep from last frame's position to this frame's, except on their first active frame.
- All of this only writes logs. Phase 14 applies them afterwards, so two fighters hitting each other on the same frame both get hit.
- Grab detection (12) runs before attack detection (13).

**Where.** `src/melee/ft/ftcoll.c` (`ftColl_80078C70` ~1382–1730 for fighter against fighter; hitbox positions and sweep ~2504–2541), `src/melee/lb/lbcollision.c` (capsule tests), `src/melee/ft/fighter.c` (~2589–2660).

**For us.** MVP §5 (find everything, then apply in order; one hit per pair per frame; lowest hitbox ID first) is the same design, and Ultimate's lowest-ID rule (row 9) agrees. Hitbox sweep is deferred to M2 on purpose (MVP §1.2); when it comes, follow Melee in not sweeping a hitbox on its first active frame. Ultimate's first-frame rule wasn't found.

---

## Part 2. Where docs/MVP.md differs from Ultimate

| # | § | MVP says | Ultimate does | Confidence |
|---|---|---|---|---|
| 1 | §4.4, last paragraph | Ground: Jump, then Shield, then Smash, then Attack, then platform drop, then movement. Air: Jump, then air dodge, then aerials, then fast fall and drift | Special > shield > attack > jump > stick, on the ground and in the air: **jump comes after attacks**. Melee agrees. Keep the short-hop rule ("an attack with or during jumpsquat = short-hop aerial") as its own check before the list; that rule is probably what "Jump first" was protecting | LIKELY (/Buffer: Smash 4 order, which Ultimate "largely retains") |
| 2 | §6.3 "every frame... `kb_speed - launch_decay`", §4.3 landing in HITSTUN, §6.8 Example 2 | A ground slide slows by `launch_decay` (27 subpx a frame), like a flight | The sideways launch on the ground slows by the fighter's traction (0.102 u, our `TRACTION` 55 subpx). The slide stops about twice as fast, and Example 2's 18 frames and 4185 subpx change. Melee also uses traction | LIKELY (calculator code + HDR vanilla note) |
| 3 | §4.3 Other rules: "Sliding off in any other ground state gives AIR... Only a roll stops at the edge" | Ordinary grounded attacks don't slide off by themselves (only a windbox push takes them over). Melee always stops ground attacks, rolls and spot dodges at the edge | UNSURE (/Edge_cancel implies it for attacks; nothing found for shield, getup or dizzy) |
| 4 | §1.2 (teeter in M2), §4.3 | No teeter: a walk goes straight off the edge | A slow walk stops at the edge (teeter); going over needs the stick past a threshold. Deferred on purpose; when M2 adds it, Melee's rule is "facing the edge and the stick below the threshold, from walking or landing" | SURE (rule), threshold not found |
| 5 | §1.2 (hitbox sweep in M2) | Hitboxes are tested at this frame's position only | Hitboxes cover last frame's position and the line to this one | SURE (deferred on purpose) |
| 6 | §5 step 5.3, §6.6, and "A hit on a fighter who is still frozen" | Hitlag becomes the larger of what is left and the new hit's | Not stated for Ultimate. Melee **replaces** what is left with the new hit's hitlag | UNSURE: an open question, not a proven deviation. Test side by side: two hits a few frames apart, the second one weaker |
| 7 | §4.2, JUMPSQUAT row | A Smash press during jumpsquat becomes a short-hop aerial | In Melee up smash and grab cancel the jumpsquat. Ultimate's jump-cancelled up smash and grab weren't checked this round | UNSURE (goes with "up smash out of shield", already M2 in §1.2) |
| 8 | §3.3 `landing_frames` 2, every landing | One landing lag for all normal landings | Heavy landing 2 to 6 frames depending on the fighter, after falling at top speed for a while | SURE (reference §2). Small; our fighter's heavy value is a design choice |

**Open questions in docs/MVP.md that Melee's engine settles.** MVP.md has no list of open questions. These are the points it leaves open, or decides without an Ultimate source, where Melee gives an answer:

1. **Which ground states stop at an edge, teeter, or go over** (MVP: only rolls stop). Melee answers per state; see the table in N9. Ultimate agrees only for attacks, and only as an implication (row 3).
2. **A re-hit during hitlag**: max or replace? Melee replaces (row 6). Ultimate unknown.
3. **Can a state that ends this frame act this frame?** Yes in Melee: the ending happens in the animation phase, before input. MVP §4.1 already does this.
4. **The order inside a step**: Melee goes animation and script, input, physics, stage collision (landing, ledge), box positions, grabs, hits found, hits applied. MVP §4.6 and §5 have the same order.
5. **Presses during hitlag**: Melee reads input, piles presses up, and runs no interrupt until the freeze ends. MVP §4.5 (record, freeze the button ages, keep the stick ages running) fits this. Ultimate's buffer during hitlag wasn't found.
6. **When DI is applied**: at the end of the freeze, from that frame's stick. MVP §4.6 B.3 matches.
7. **When the KO test runs**: Melee tests the blast zones in each fighter's physics phase, before hit detection. MVP §5 tests after hits are applied, so a fighter already past the blast zone can still be hit on that frame. Ultimate unknown; it rarely matters.
8. **Landing while hit**: Melee chooses by launch speed (bounce or knockdown, landing, or flinching on). MVP: TUMBLE goes to KNOCKDOWN, HITSTUN stays HITSTUN on the ground. Ultimate's rule wasn't checked here.
9. **The ECB**: Melee needs a 10-frame lock and sub-steps because its box follows the bones. Ours doesn't follow anything, so neither is needed (N9).
10. **Fast fall at the top of a jump**: Melee needs the fighter already moving down. MVP allows `vy == 0`. Ultimate says "while falling". It makes a difference only at the exact peak frame.

---

## Part 3. Not found

- Ultimate's phase order inside a frame, and whether players are processed in slot order (rows 17, 18).
- What Ultimate does when a fighter is hit again during hitlag. SmashWiki /Hitlag is silent.
- Ultimate's teeter threshold, stick dead zone, and walk, dash and flick thresholds.
- Ultimate's ECB: shape, any lock after leaving the ground, sub-steps.
- Which of Ultimate's ground states stop at edges, beyond the implication for attacks. The landing-lag edge cancel is in conflict (row 12).
- Ultimate's status-script layout. The smashline wiki page returned 404, so it was seen only as a search summary.
- SmashWiki's page on trades: /Trade and /Trading both returned 404.
- Whether Ultimate's buffer ages stop during hitlag.
- In Melee, I didn't read which hit wins when one target is hit by several attackers on the same frame, or the details of the clank result.

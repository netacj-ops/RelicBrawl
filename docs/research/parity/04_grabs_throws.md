# Parity 04: grabs and throws (what Ultimate does)

Research only. Units: **u** = Ultimate unit, **px** = u × 2.092 (COMBAT §1), **f** = frame. Frame numbers are Ultimate's (first frame = 1); MVP `state_frame` is Ultimate's count minus 1. Read 2026-12-07.

**Sources**

- **P**: Ultimate's `common` parameter table as dumped by the community (PropaSmike/clone_pack_workbench `fighter_common.tsv`, game 13.0.x). The fudgepop01/amiibo_research dump agrees on every value used here. Names in `code` are the game's.
- **S**: the game's per-fighter scripts (ACMD) as dumped in WuBoytH/SSBU-Dumped-Scripts: Mario's and Marth's `Catch`, `CatchDash`, `CatchTurn`, `CatchAttack`, `Throw*`, and Marth's `Capture*` and `CatchCut`. The values are the game's. What a field means is read from the macro names.
- **F**: ultimateframedata.com: Mario, Marth, Lucina, Link, Ike, Roy, Chrom, Shulk, Cloud, Ganondorf, Fox, and the stats page.
- **W**: SmashWiki: Grab, Shield grab, Dash grab, Pivot grab, Boost grab, Jump-canceled grab, Pummel, Throw, Grab release, Button mashing, Chain grab, Invincibility, Intangibility, Out of shield, Shield, Spot dodge, Hitbox, Controls, 1v1 multiplier, Stale moves, Mario (SSBU), Marth (SSBU).
- **R**: mod code that rebuilds vanilla status logic: ssbexo `guard_damage.rs`, `capture.rs` and `catchdash.rs`; HewDraw Remix (HDR) `catch*.rs`, `attackdash.rs` and shield `misc.rs`; WuBor `turn_run.rs`. Also the HDR and WuBor changelogs, where they say what vanilla did. The mods' own values are ignored.
- **D**: the Melee decompilation (doldecomp/melee: `ftCo_CaptureWait.c`, `ftcommon.c`). Used for the mechanism only. No Melee numbers are used.

**Confidence:**
- **SURE**: a source states it for Ultimate (W, F, or a P or S value).
- **LIKELY**: stated for Smash 4, or a mod's changelog or rebuilt code calls it vanilla.
- **UNSURE**: my inference.

---

## Part 1. Rules and numbers

### 1.1 Inputs and grab types

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| How a grab is entered | Any one of these: the grab button; Shield and Attack pressed on the same frame; Attack pressed while shielding. The grab button counts as Shield + Attack at once, so where no grab is possible it does the shield or attack action instead | W Grab | SURE |
| Default buttons | **Pro Controller and dual Joy-Con:** grab is L or R (the bumpers); shield is ZL or ZR (the triggers). **GameCube:** grab is Z; shield is L or R | W Grab, Shield | SURE |
| Shield grab | A grab from the shield needs no shield drop. A grab cannot cancel the 11 f drop: it must be pressed while the shield is still up | W Shield grab, Out of shield | SURE |
| Shield grab right after shieldstun | After a blocked hit (not after a parry), the shielder cannot grab for 4 more frames (`shield_setoff_catch_frame` 4). On F's stats page, every fighter's shield grab after shieldstun is his grab startup + 4: Mario 6 → 10, Ike 7 → 11, Cloud 9 → 13 | P, R, F | SURE |
| Standing grab | From standing or walking | W | SURE |
| Dash grab | A grab while dashing or running | W | SURE |
| Pivot grab | A grab at the moment of turning around in a dash or run. It reaches behind the facing the grab started with | W | SURE |
| Pivot windows | Two ways into a pivot grab: reverse the stick in the first 4 f of a dash grab, or grab in the first 4 f of a run turnaround (`catch_turn_frame` 4) | P, R | LIKELY |
| Boost grab | A grab in the first 3 f of a dash attack becomes a dash grab, or a pivot grab if the stick is reversed. It slides further: that is the "boost" (`catch_dash_frame` 3) | W, P, R | SURE (W) / LIKELY (the 3 f) |
| Run into shield | Shield out of a run, then grab within 3 f: the result is a dash grab or pivot grab, not a standing grab | R (HDR shield code), P | LIKELY |
| Jab into grab | The grab button continues a jab combo, because it counts as an Attack press. WuBor's changelog removes this, which makes it vanilla | R | LIKELY |
| Jump-cancelled grab | Not in Ultimate. It was Melee only; HDR adds it back as a mod feature | W, R | SURE |
| After a spot dodge | Ultimate lets a spot dodge cancel 5 f early into any ground attack, but not into a grab or a dash attack | W Spot dodge | SURE |

### 1.2 Timings (F)

Each cell gives startup, active frames, total, and end lag after the last active frame.

| Fighter | Standing | Dash | Pivot |
|---|---|---|---|
| Mario | 6, 6–7, 34, 27 | 9, 9–10, 42, 32 | 10, 10–11, 36, 25 |
| Marth = Lucina = Link | 6, 6–7, 34, 27 | 9, 9–10, 42, 32 | 10, 10–11, 37, 26 |
| Ike = Roy = Chrom = Shulk | 7, 7–8, 36, 28 | 10, 10–11, 44, 33 | 11, 11–12, 39, 27 |
| Cloud | 9, 9–10, 36, 26 | 12, 12–13, 44, 31 | 13, 13–14, 39, 25 |
| Ganondorf | 8, 8–10, 38, 28 | 11, 11–13, 46, 33 | 12, 12–14, 41, 27 |
| Fox (not a sword fighter) | 6, 6–7, 36, 29 | 10, 10–11, 44, 33 | 11, 11–12, 39, 27 |

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Pattern | A dash grab starts 3 f after the standing grab and a pivot grab 4 f after it. Each has 2 active frames. Exceptions: Fox is +4 and +5; Ganondorf has 3 active frames | F | SURE |
| Average sword fighter | Marth's numbers: standing 6 (34 total), dash 9 (42), pivot 10 (37) | F | SURE |
| Miss | A missed grab ends 25 to 33 f after its last active frame. The dash grab has the most end lag (31 to 33 f) and the pivot grab the least | F | SURE |
| F's "total" | The last frame of the animation, so the first frame the fighter can act is one later | F | UNSURE |

### 1.3 Grab boxes against hurtboxes

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Two boxes per grab | Each grab has two boxes. One catches only grounded targets (`COLLISION_SITUATION_MASK_G`); the other catches only airborne targets (`_A`). The airborne box has half the radius and covers the same front-to-back span. So against airborne targets a grab is half as thick, not half as long. The span matches exactly in 5 of the 6 grabs read; in Marth's dash grab the airborne box is 0.4 u shorter at each end | S | SURE (values) / LIKELY (G and A mean the target's situation) |
| Mario, standing | Frames 6–7. Ground box: radius 3.3 u, 6.6 u above the feet, from z 4.0 to z 8.7. It reaches from 0.7 u to 12.0 u in front of his centre (1.5 to 25.1 px). Air box: radius 1.65, z 2.35 to 10.35, same reach | S | SURE |
| Mario, dash | Frames 9–10. Ground box: radius 2.6, z 4.0 to 10.4, reaching 13.0 u (27.2 px). Air box: radius 1.3, z 2.7 to 11.7 | S | SURE |
| Mario, pivot | Frames 10–11. Ground box: radius 3.3, z −4.0 to −14.7, reaching 18.0 u (37.7 px) behind the starting facing. Air box: radius 1.65, z −2.35 to −16.35 | S | SURE |
| Marth, standing | Ground box: radius 3.3, 8.0 u high, z 4.0 to 7.7, reaching 11.0 u (23.0 px). Air box: radius 1.65, z 2.35 to 9.35 | S | SURE |
| Marth, dash | Ground box: radius 3.0, 7.25 u high, z 4.0 to 9.4, reaching 12.4 u (25.9 px). Air box: radius 1.3, 7.0 u high, z 2.7 to 10.7 | S | SURE |
| Marth, pivot | Ground box: radius 3.3, 7.0 u high, z −4.0 to −13.2, reaching 16.5 u (34.5 px). Air box: radius 1.65, z −2.35 to −14.85 | S | SURE |
| SmashWiki's reach ranking | Mario 12.0 u (matches S). Marth 14.5 u (S gives 11.0, a conflict). Roy and Chrom 14.2, Ike 11.5, Cloud 12.0, Link 11.0, Fox 11.0. Tether grabs reach up to 42.2 | W | SURE / conflict for Marth |
| Shields | Grab boxes ignore shields: a fighter is grabbed straight out of his shield | W Grab, Hitbox | SURE |
| What a box can catch | Only the grabbable hurtboxes. Most fighters cannot be grabbed by the lower arms, legs or tail | W | SURE |
| Behind the grabber | A grab box does not catch an opponent who is behind the grabber. WuBor's changelog changes this, so vanilla does not allow it | R | LIKELY |
| One grab at a time | A fighter holds one opponent at a time. Until the grab ends, nobody else can grab the grabber or the victim | W | SURE |
| Grab-parry window | `GrabModule::set_rebound` opens 1 f before the grab box comes out and closes when the box goes. For Mario's standing grab that is frames 5–7 | S | SURE |

### 1.4 What a grab beats and loses to

| Situation | Result | Source | Conf. |
|---|---|---|---|
| Shield | The grab wins | W | SURE |
| Armour, super armour, most counters | The grab wins | W | SURE |
| A hitbox and a grab connect on the same frame | The hit wins. The grabber takes the full hit, damage and knockback. The fighter he caught is released at once (a grab release) and takes 3 % | W Grab | SURE |
| Exceptions to the above | Sonic's Homing Attack, Spin Dash and Spin Charge lose to grabs. So does Banjo's Wonderwing, which still deals ×0.25 damage to the grabber | W | SURE |
| Grab against grab, each inside its rebound window | Both cancel, like a clank ("grab parrying"). Each fighter takes 1 % and plays a rebound; in the air, the grab release animation instead. The Grab release page says 1.2 % instead (probably 1 % × the 1v1 multiplier) | W Grab, Grab release | SURE (1 %) / UNSURE (1.2 %) |
| Fighter lying on the floor | Cannot be grabbed | W | SURE |
| Fighter hanging on a ledge | Can be grabbed if the grab box reaches low enough (in every game but Melee) | W | SURE |
| Spot dodge, roll, air dodge, any intangibility | The grab passes through. SmashWiki calls the spot dodge useful for avoiding grabs. Intangibility is "not hit by attacks at all", but the page does not mention grabs | W Spot dodge, Intangibility | SURE (spot dodge) / LIKELY (general) |
| Holding an item | A grab input throws or drops the item instead | W | SURE |
| The attacker whose hit was just blocked | Cannot grab the blocker for ⌊0.8 × (S + 11)⌋ f from the hit, where S is the shieldstun before rounding down. After a parry the time is ⌊0.8 × S⌋. Only that attacker is stopped; anyone else may grab | R (ssbexo's rebuild of the vanilla function), P (`shield_ignore_capture_rate` 0.8, `guard_off_cancel_frame` 11), WuBor changelog | LIKELY |
| A fighter who was just released or thrown | Nobody can grab him for 60 f (`invalid_capture_frame` 60). He flashes yellow. Special-move grabs obey this too | P, W Grab, Chain grab | SURE |

### 1.5 Hold time and mashing

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Hold time | ⌊90 + 1.7 × p⌋ f, where p is the victim's % at the moment of the grab (`capture_cut_frame` 90, `capture_cut_frame_damage` 1.7). Pummels and outside hits do not change it. At 0 %: 90 f. At 50 %: 175. At 100 %: 260. At 150 %: 345 | P, W | SURE |
| Countdown | 1 per frame (`capture_recovery` 1) | P | SURE |
| Mash value | Each counted stick direction takes 8 f off (`capture_clatter_frame` 8). Each counted button takes 14.4 f off (8 × 1.8) | P, W | SURE |
| Mash rules | The 4 stick directions are separate inputs. The same input never counts on two frames in a row. At most one input counts per frame. A button counts every 2 f if it repeats the same action, and every 3 f when it switches between actions. The C-stick and taunts do not count | W Button mashing | SURE |
| Fastest escape | Stick directions alternating every frame take 9 f off per frame (8 + the countdown), so a 100 % hold ends after 29 f | from the rows above | UNSURE (my arithmetic) |
| Floor | A hold always lasts at least 19 f | W | SURE |
| Warning | The victim flashes yellow once 180 f or fewer remain | W | SURE |
| CPUs | Levels 1–2 never mash. Level 3 mashes every 12–13 f, level 9 every 2–3 f | W Button mashing | SURE |

### 1.6 Pummel

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Input | Attack or grab while holding | W | SURE |
| The hit | On frame 1 for most fighters. WuBor's list of vanilla values gives frame 2 for Dedede and Ridley and frame 5 for Kazuya; F gives frame 2 for Ganondorf. The hitbox is out 1 frame and touches only the held fighter (`set_catch_only_all`) | S, F, R | SURE |
| Mario and Marth | 1.3 %, angle 361, KBG 100, set knockback 30, BKB 0, hitlag ×2.1. Radius 5.0 u (Mario) and 5.8 u (Marth) | S, W | SURE |
| Damage across the cast | 1.0 to 1.6 %, mostly 1.3 %. Fox 1.0; Ike and Ganondorf 1.6. Kazuya's 3.4 % is the outlier | F, W | SURE |
| Length | 15 to 21 f in all, of which F counts 10 to 14 f as hitlag. Mario 19 (14 of them hitlag), Marth 19 (13), Link 18 (13), Cloud 18 (12), Shulk 15 (13), Fox 15 (10), Ganondorf 21 (14), Ike 20. The usual hitlag formula gives ⌊(1.3 × 0.65 + 6) × 2.1⌋ = 14 | F, S | SURE (F) / UNSURE (how F splits it) |
| How many | No limit while the hold lasts | W | SURE |
| Buffer | The next pummel cannot be buffered during the hitlag. The victim can mash during it | W | SURE |
| Staleness | Pummels enter the stale-move queue like any move, so they also push other moves out of it. The 1v1 ×1.2 damage multiplier applies to them | W | SURE |

### 1.7 Throws

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Input | The stick in one of 4 directions while holding | W | SURE |
| Escape | A throw cannot be escaped once it starts | W | SURE |
| Thrower protection | **Invincible, not intangible,** from frame 1 until the victim is released. Hits connect and cause hitlag but deal no damage and no knockback. Nothing extends it past the release (`throw_invincible_frame` 0) | W Throw, Invincibility; P | SURE |
| The release | A throw command touches only the thrown fighter. It is an `ATTACK_ABS` of kind THROW, applied by `ATK_HIT_ABS` on the release frame, and its hitlag is ×0. With no hitlag there is no SDI | S, W | SURE |
| Other hitboxes | Ordinary hitboxes before the release hit the victim and bystanders. Some are scripted to hit only bystanders (`ATTACK_IGNORE_THROW`). Example: Mario's back throw on frame 13, 8 %, 50°, KBG 70, BKB 100 | S, W | SURE |
| Flinch | The release always makes the victim flinch, even through armour | W | SURE |
| Weight | Knockback uses the victim's real weight and knockback multipliers. The throw itself plays at the same speed for every victim: weight-dependent throws were removed in Ultimate | W | SURE |
| Tumble | Throws do not force tumble; a weak throw leaves normal hitstun. WuBor changes this | R | LIKELY |
| CATCH value | Every throw also sets an `ATTACK_ABS` of kind CATCH: 3 %, 361°, KBG 100, BKB 40 to 60. This is probably the 3 % dealt when a hold breaks | S | UNSURE (its use) |

Mario's and Marth's throws (release and total frames from F; damage, angle, KBG and BKB from S and W; angles are as written in the script):

| Throw | Mario: release, total | Mario: hit | Marth: release, total | Marth: hit |
|---|---|---|---|---|
| Forward | 13, 27 | 8 %, 45°, 65, 60 | 18, 34 | 4 %, 50°, 50, 100 |
| Back | 44, 59 | 11 %, 45°, 66, 70; plus the 8 % bystander hit on frame 13 | 19, 44 | 4 %, 140°, 60, 80 |
| Up | 18, 39 | 7 %, 90°, 72, 70 | 13, 44 | 5 %, 93°, 102, 70 |
| Down | 18, 39 | 5 %, 68°, 90, 40 | 20, 46 | 4 %, 100°, 57, 95 |

### 1.8 Grab release

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| When | The hold timer reaches 0 | W, P | SURE |
| Frames | Both fighters are stuck 29 f, in a ground or an air release: neither side has the advantage | W Grab release | SURE |
| Ground release | The victim's feet are on the ground. He slides back by traction, and the grabber may slide a little too. Likely parameters: `capture_cut_ground_speed` 1.9, `capture_cut_brake_mul` 1 | W, P | SURE / UNSURE (parameters) |
| Air release, cause | The victim pressed jump or up shortly before the release, and the grabber is not pummelling | W | SURE |
| Air release, feet off the ground | Also happens when the victim's feet are off the ground. Stated for Brawl, "mostly identical" in Smash 4, "very similar" in Ultimate | W | LIKELY |
| Air release, movement | The victim arcs back into the air. Possibly `capture_cut_speed_x` 1.2 and `capture_cut_y` 27 | W, P | SURE (the arc) / UNSURE (parameters) |
| Pummel release | A release at or just after a pummel works like a ground release, and jump cannot turn it into an air release | W | SURE |
| Other ways a hold ends | **The grabber takes knockback:** see §1.9. **The grabber's platform vanishes:** the victim takes 3 % and the grabber arcs away. **A platform lifts the victim away:** both go into a ground-release-like state. **The two drift apart:** probably at `capture_cut_dist_x/y` 6 | W, P | SURE / UNSURE (drifting apart) |
| Air jump | Being grabbed does not give the victim his air jump back (HDR's changelog adds this) | R | LIKELY |
| Afterwards | 60 f of grab immunity (§1.4) | P, W | SURE |

### 1.9 When someone hits the grabber or the victim

| Situation | Result | Source | Conf. |
|---|---|---|---|
| The grabber takes knockback | He lets go and flinches as usual. A victim who was not hit goes into a ground-release-like state | W Grab | SURE |
| The grabber and/or the victim enter knockback | The victim takes an extra 3 % | W Grab release | SURE |
| A third fighter hits the victim | The victim armours through it and stays held, up to 10 % in total from such hits. At 10 % he is launched by the hit that crossed it, and the grabber goes into the release state | W Grab (Brawl onward) | SURE |
| Hits on the thrower during a throw | Invincible until the release (§1.7) | W | SURE |

### 1.10 Order of operations

Steps 1 to 3 come from W and P (SURE) plus mod code (LIKELY where marked). Steps 5 and 7 use Melee's mechanism (D) where Ultimate's own common status code was not available.

1. **Input.** A grab starts on a free ground frame, or from the shield. It needs one of these:
   - the grab button;
   - Shield and Attack on the same frame;
   - Attack while shielding, once the 4 f lock after shieldstun is over.

   Which grab comes out:
   - **Dash grab:** from a dash or run, in the first 3 f of a dash attack, or within 3 f of shielding out of a run (the last two LIKELY).
   - **Pivot grab:** in the first 4 f of a run turnaround, or if the stick reverses in the first 4 f of a dash grab (LIKELY).
   - **Standing grab:** otherwise.
2. **Grab boxes, each active frame.** For each other fighter T, skip T in any of these cases:
   - T is intangible.
   - T is lying on the floor.
   - T is in a grab already, as grabber or victim.
   - T has the 60 f grab immunity.
   - T's blocked-hit immunity names this grabber.
   - T is behind the grabber (LIKELY).

   Then test the ground box if T is grounded and the air box if T is airborne. The test is against T's grabbable hurtboxes, and T's shield is ignored.
3. **The same frame as hits.** A hit beats a grab: if the grabber is hit on the frame his grab connects, he takes the full hit, and T is released with 3 %. Two grabs that meet inside both rebound windows cancel each other: 1 % each, and both rebound.
4. **Grab made.** The victim is pulled in and held, and the grabber goes into his hold. The hold timer is set once, to ⌊90 + 1.7p⌋.
5. **Each held frame.** The timer drops by 1, and by 8 or 14.4 more for each counted mash input (at most one a frame). The 19 f floor applies, and the victim flashes yellow at 180 f or fewer. Melee works the same way (D): the timer counts down each frame, a new button press or a stick move into a new zone cuts it, and the release comes at 0.
6. **The grabber acts.**
   - **Pummel:** the hit comes out on frame 1 and touches only the victim. Its ×2.1 hitlag freezes both fighters; the victim can mash during it, and the next pummel cannot be buffered.
   - **Throw:** the thrower is invincible from frame 1. Any scripted hitboxes come out on their frames. On the release frame, the THROW command launches the victim using his weight, with no hitlag. Once the throw starts, the hold timer no longer matters.
7. **Timer at 0.** Which release happens:
   - **Ground release (the pummel release):** if a pummel is running or has just ended.
   - **Air release:** otherwise, if the victim pressed jump or up recently or is off the ground. The jump press may need to be within `capture_cut_jump_button_count` 4 f (UNSURE).
   - **Ground release:** otherwise.

   Either way, both fighters are stuck 29 f, and the victim gets 60 f of grab immunity.
8. **Hits during the hold.**
   - **Knockback on the grabber:** the victim is released and takes 3 %.
   - **Hits on the victim:** absorbed up to 10 % in total. Then the victim is launched and the grabber goes into the release state.

### 1.11 Corrections to the project's other docs

- **Thrower protection.** COMBAT §4.9 and the reference (`smash_ultimate.md` §7) say the thrower is intangible until the release. In Ultimate he is invincible: hits connect and cause hitlag, but deal no damage or knockback (§1.7).
- **Airborne targets.** "Halved range against airborne targets" is really a second box with half the radius and the same reach. It is thinner, not shorter (§1.3).
- **Grab against grab** costs 1 % each. The reference's "another page says 1.2 %" is probably the 1v1 multiplier.
- **The extra 3 %.** It applies whenever the grabber and/or the victim enter knockback. It also goes to the would-be victim when a hit beats a grab on the same frame. The reference lists only the case where the grabber is hit.
- **The 60 f grab immunity** follows a throw as well as a release (W Chain grab). COMBAT §4.9 mentions only the release.
- **Missing from both docs:**
  - the blocked-attacker grab immunity (§1.4);
  - the 4 f pivot window;
  - the 3 f boost-grab and run-to-shield windows;
  - the victim's armour up to 10 %;
  - the airborne-only grab box.
- **Outside this topic:** SmashWiki lists respawn protection (60 to 120 f in Ultimate) as invincibility, not intangibility. MVP §5 skips RESPAWN fighters as if they were intangible.

---

## Part 2. Where docs/MVP.md differs from Ultimate

The MVP leaves grabs out on purpose (§1.2, until M2). Every row below follows from that choice. They are listed so that M2 knows what has to change.

| § | MVP says | Ultimate does | Conf. |
|---|---|---|---|
| §1.2 | "Grabs, pummel, throws, grab release" are out until M2 (rules) and M4 | Every fighter has a grab, a pummel and 4 throws. The grab is the universal answer to a shield | SURE |
| §2.2 | The Grab key "does nothing yet" (I, Numpad 5, LT/RT) | The grab button grabs. Where no grab is possible it counts as Shield + Attack (it continues a jab combo: LIKELY) | SURE |
| §2.2 | Gamepad: Shield is LB/RB (the bumpers) and Grab is LT/RT (the triggers) | Ultimate's default on a Pro Controller or dual Joy-Con is the other way round: shield on ZL/ZR (the triggers), grab on L/R (the bumpers). On GameCube: shield on L/R, grab on Z | SURE |
| §2.4, "In the shield" | A new sideways push rolls, down spot-dodges, Jump jumps. Attack does nothing | Attack or grab in the shield is a shield grab, with no drop lag. After shieldstun it waits 4 f more; after a parry it does not wait | SURE |
| §2.4, "Why a shield is not unbeatable without grabs" | With no grabs, shield damage, drain and the break keep shields honest. "The answer to a turtle is to keep hitting the shield with safe moves" | Ultimate's answer to a turtle is the grab. The attacker cannot grab the shield he just hit for ⌊0.8 × (S + 11)⌋ f, so a grab straight after a blocked hit does not work | SURE / LIKELY (the immunity) |
| §2.4 table, "Blocking gives little back" | "Out of shield there is only jump…, roll, spot dodge, or the 11-frame drop". Tilts and late aerials "are safe on shield": the attacker is free 1 to 8 f before the drop ends | The shield grab is the main punish out of shield. A 6 f grab is out 10 f after shieldstun ends (6 + 4), 6 f sooner than a drop and then a 5 f jab. In my count (a spot dodge is intangible from its 3rd frame), a move that leaves the attacker free fewer than about 4 f before the drop ends gets shield-grabbed if the grab reaches. A sword fighter's grab reaches about 23 to 25 px from his centre | SURE (timing) / UNSURE (the MVP's margins, recounted) |
| §4.2, SHIELD row | Exits are SHIELD_DROP, JUMPSQUAT, ROLL_F, ROLL_B, SPOT_DODGE, SHIELD_BREAK and SHIELD_STUN | Ultimate also exits to a grab, on an Attack or grab press, with no drop | SURE |
| §4.2, SHIELD_STUN row | Returns to SHIELD "with `state_frame` set to 3 so it can drop at once" | That suits the drop, but a grab stays locked for 4 f after shieldstun (`shield_setoff_catch_frame` 4) | SURE |
| §4.4, SHIELD row | Attack: "no" | Attack is a grab | SURE |
| §4.4, DASH and RUN rows | Attack gives a dash attack, tilts or smashes. There is no grab | A grab in a dash or run is a dash grab; at the turn, a pivot grab; in the first 3 f of a dash attack, a boost grab | SURE / LIKELY (the 3 f and 4 f windows) |
| §4.4, IDLE, WALK and RUN_TURN rows | No grab | A standing grab from standing or walking. A pivot grab in the first 4 f of a run turnaround | SURE / LIKELY (4 f) |
| §4.4, input order | "Jump, then Shield, then Smash, then Attack": Shield and Attack on the same frame give a shield | Shield and Attack on the same frame give a grab | SURE |
| §4.5 | The buffer has 7 buttons, and Grab is not one of them | Grab presses buffer like any other. The rule that a pummel cannot be buffered during hitlag implies they buffer at other times | LIKELY |
| §5 | Hit resolution has only hits and shields | A separate grab-box pass. Grabs ignore shields. They lose to a hit on the same frame: the grabber takes the hit, and the fighter he caught takes 3 % and is released. Two grabs cancel each other for 1 % each | SURE |
| §9 | The CPU's rules never grab and never mash | Ultimate's CPUs grab, and mash by level: never at levels 1–2, every 12–13 f at level 3, every 2–3 f at level 9 | SURE (the mash rates) |
| §2.4 (last paragraph), §12.1, §14 target 8 | "Shields are too strong with no grabs"; "Shields are honest without grabs". The fallback levers raise `shield_damage` (119 → 150), lower regen and raise drain | Ultimate keeps ×1.19, 0.08 and 0.15 and relies on the grab. Pulling those levers would move off Ultimate's shield numbers | SURE |

Checked and not a deviation: `ledge_cooldown = 30` after a hit (§5, step 5.5) matches `damage_cliff_no_catch_frame` 30 (P).

---

## Part 3. Not found

- **What these parameters mean:**
  - `capture_cut_jump_button_count` 4: probably how recent the jump press must be.
  - `capture_cut_y` 27 and `capture_cut_speed_x` 1.2: the air release arc.
  - `capture_cut_ground_speed` 1.9 and `capture_cut_brake_mul` 1: the ground release slide.
  - `capture_cut_dist_x/y` 6, `capture_landing_offset` 3, `clatter_cont_value` 0.5 and `catch_dash_brake_mul` 1.6.
  - The grab-parry set: `catch_rebound_frame` 15, `catch_rebound_stop_frame` 10, `catch_rebound_speed_x` 1.5, `catch_rebound_jump_y` 15, `catch_rebound_jump_speed_x` 0.5 and `catch_rebound_jump_cancel_frame` 16.
- **Release distances:** the air release path in units, and how far a ground release slides.
- **Pummel hitlag:** whether the hold timer counts down during it. The victim can mash then, but the countdown itself was not found.
- **The 19 f floor:** whether it clamps the starting timer or the time held.
- **Stick threshold:** how far the stick must move for a mash direction to count in Ultimate. Melee's code uses a move into a new zone past a threshold; Ultimate's value was not found.
- **Several targets:** which fighter is grabbed when two or more are in the box on the same frame.
- **Respawning fighters:** whether an invincible fighter can be grabbed.
- **During a throw:** whether a third fighter can hit the victim, and whether the victim is protected then.
- **DI and teching after throws in Ultimate:** the release has no hitlag, so there is no SDI. Normal DI on throws was not confirmed.
- **Game data:** only W gives the 29 f release lag and the 10 % victim armour; no game-data source was found for either.
- **Marth's reach:** W's ranking says 14.5 u; the script gives 11.0 u.
- **Marth's throw release frames:** the script releases on frames 15, 16, 13 and 16, after an `FT_CATCH_STOP` of 4 or 5 f. F lists 18, 19, 13 and 20.
- **Pummel length:** the script length is 5 to 7 f, read from F's total minus its hitlag; not read directly.
- **Thrown bodies:** no source says a thrown fighter's body hits others in flight. Only the throw's own hitboxes are documented.
- **Ultimate's common code for the grab, hold and release states** is not in the dumped script repo. So the order in §1.10 is rebuilt from W, P, mod code and Melee's mechanism.
- **Not checked:**
  - whether a grab comes out of a crouch as a standing grab;
  - what the grab button does in the air for a fighter with no tether.

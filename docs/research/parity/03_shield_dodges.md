# Parity 03: shield and dodges (what Ultimate does)

Research only. Units: **u** = Ultimate unit, **px** = u × 2.092 (COMBAT §1), **sub-px** = px × 256, **f** = frame. Frame numbers are Ultimate's (first frame = 1); MVP `state_frame` is Ultimate's count minus 1.

**Sources**

- **P**: Ultimate's own parameter tables (the `common` table, and the per-fighter `param_motion` and fighter tables), as dumped by the community for game version 13.0.x (public repo PropaSmike/clone_pack_workbench, `clone_pack_gui/data/params/*.tsv`). These give raw values. Names in `code` are the game's parameter names.
- **W**: SmashWiki pages Shield, Shieldstun, Perfect shield, Shield SDI, Out of shield, Shield poke, Shield jump, Stun, Roll, Spot dodge, Air dodge, Dodge staling, Wavedash.
- **F**: ultimateframedata.com (the Mario page and the stats page).
- **R**: mod source code that rebuilds the vanilla status scripts (WuBor Patch `status/guard/*` and `status/escape/*`; HewDraw Remix `airdodge.rs` and its changelog). Used only for the order of operations. The mods' own changed values are ignored.
- **D**: the Melee decompilation (doldecomp/melee), used for the mechanism only: the shield-break state chain. No Melee numbers are used.

**Confidence:** **SURE** = a P value, or W or F data, with nothing that disagrees. **LIKELY** = one source, or a reading of rebuilt code. **UNSURE** = my inference.

---

## Part 1. Rules

### 1.1 Shield

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Max HP | 50 (`shield_max`) | P, W | SURE |
| Damage to the shield | (damage + the hitbox's own shield-damage bonus) × 1.19 (`shield_damage_mul`; `shield_damage_add` 0). Effective HP 42.02. The ×1.19 does not change shieldstun or pushback | P, W | SURE |
| Drain while held | 0.15 per frame (`shield_dec1`). A full shield breaks after 333 f (5.56 s) of holding | P, W | SURE |
| Regrowth | 0.08 per frame when not shielding (`shield_recovery1`). From near-empty to full: 10.39 s | P, W | SURE |
| Regrowth delay | No regrowth for 10 f after the shield goes off (`guard_off_disable_shield_recovery` 10) | P, R | LIKELY |
| Comes out | On the first frame of input | W | SURE |
| Minimum hold | 3 f before it can be dropped (`shield_min_frame`) | P, W | SURE |
| Drop lag | 11 f (`guard_off_cancel_frame`). Shield and dodges stay locked for the whole drop (11 + `guard_off_enable_shield_frame` 0) | P, R | SURE (lock LIKELY) |
| Size | Radius per fighter (`shield_radius`: Mario 9.7 u = 20 px, Fox 9.2, Marth 11.9, cast median 11.55 u = 24 px) × (HP / 50 × 0.85 + 0.15) (`shield_scale_min` 0.15) | P, W | SURE |
| Shape, shield poke | A bubble. Hurtboxes stay live inside it. A hitbox that touches the bubble is blocked. One that misses the bubble but touches the body hits: normal knockback, and the shield ends | W | SURE |
| Tilting | A slow tilt of the stick shifts the bubble. A fast one rolls or spot dodges | W | SURE |
| Shield lock | Holding special, both shield buttons, or the grab button while shielding: the stick only tilts the shield (no roll, dodge or jump) | W | SURE |
| Edges | Shield pushback cannot push a shielding fighter off an edge (no edge slipping since Smash 4) | W | SURE |
| Hitlag on shield | × 0.67 | W, R | SURE |
| Shield SDI | Horizontal only. Each nudge is 0.66 × a normal SDI nudge (`hit_stop_delay_guard_mul` 0.66, about 1.33 u). The 4-frame SDI limit does not apply | P, W | SURE |

### 1.2 Shieldstun

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Formula (as measured) | ⌊0.8 × d × t × m × p + 2⌋, capped at 60 (cap since 9.0.0) | W | SURE |
| Formula (as the game stores it) | d × (status multiplier) × 0.8 (`shield_setoff_mul`) [× `just_shield_setoff_mul` 1 when parried] + 3 (`shield_setoff_add`), cap 60 (`shield_stiff_frame_max`), cut to a whole number. The wiki's +2 is the same count, read from the first frame the defender can act. The pushback uses the +3 value (see 1.3 Pushback), which matches the wiki's "(shieldstun + 1)" | P, R | LIKELY |
| t | 0.725 for smash attacks (`shield_stiff_mul_attack_4`), 0.33 for aerials (`shield_stiff_mul_attack_air`; not grab aerials, not landing hitboxes), 1 otherwise | P, W | SURE |
| m, p | m = the hitbox's own shieldstun multiplier (it also scales pushback). p = 0.29 for projectiles, only when t and m are both 1 (`shield_setoff_mul_fighter_shot`) | P, W | SURE |
| d | The damage the hit would do, after staling and the short-hop ×0.85. Hitting a shield stales the move | W | SURE |
| Several hits on one frame | Each is worked out alone; the highest shieldstun is used (9.0.0) | W | SURE |
| Which hitbox | The lowest-ID hitbox that touches the shield | W | SURE |
| During shieldstun | No drop, no tilt. Held inputs act on the frame it ends | W | SURE |
| Shieldstun cancel | After 10 blocked hits in a row (`shield_setoff_escape` 10), a roll or spot dodge can cancel shieldstun, intangible from its frame 1 | P, W | SURE |

### 1.3 Pushback

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Defender | min(0.09 × (0.8 × d × t × m × p + 3), 1.3) u/f: (unrounded shieldstun + 1) × 0.09, cap 1.3 (`shield_setoff_speed_mul`, `shield_setoff_speed_max`; per-fighter `guard_speed_limit` 1.3, a few 0.7). Then slows by traction | P, W, R | SURE |
| Parried | Defender pushback × 0.15 (`just_shield_speed_rate`) | P, W | SURE |
| Attacker | 0.04 × d + 0.025 u/f, no cap (`shield_rebound_speed_mul`, `shield_rebound_speed_add`). The attacker's traction is × 1.1 until it ends (`shield_rebound_ground_brake`) | P, W | SURE |
| Attacker in the air | A separate brake of 0.05 exists (`shield_rebound_air_brake`) | P | UNSURE |

### 1.4 Grabs around shields (no grabs in the MVP; kept for M2)

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Grab out of shieldstun | A grab input waits 4 extra frames (`shield_setoff_catch_frame` 4). Mario's out-of-shield grab goes from 6 to 10 | P, F | SURE |
| Attacker can't grab back | After a non-projectile hit on shield, that attacker cannot grab the defender for (stored shieldstun + 11) × 0.8 frames (`shield_ignore_capture_rate` 0.8). After a parry: shieldstun × 0.8 | P, R | LIKELY |

### 1.5 Out of shield and the drop

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Straight out of shield | Jump, up smash, up special (no jump needed), grab, roll, spot dodge | W, F | SURE |
| Cancelling the drop | Jump, up smash and up special cancel the 11-frame drop at any time, so aerials too (through the jump). A grab does not | W | SURE |
| Mario's timings | Up special out of shield 3, `nair` 6 (3 jumpsquat + 3), `uair` 7 | F | SURE |
| Platforms | No drop through a platform from shield (a mod adds it as a new feature) | R | LIKELY |
| Run and dash | Shield out of a run (with a slide), not out of the initial dash | W | SURE |
| `dash_escape_frame` 5 | Exists. Meaning not confirmed: maybe a window at the start of a dash in which a shield press gives a roll | P | UNSURE |

### 1.6 Parry

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Trigger | Release the shield. The first 5 frames of the 11-frame drop are the parry (`shield_just_frame` 5 × the fighter's `just_shield_check_frame`). The shield must have been up for 3 f, so the earliest parry is 4 f after pressing. The parry is always full size | P, W | SURE |
| Effects | No shield damage. The defender is intangible. Shieldstun is unchanged (× 1). Pushback × 0.15. Any action cancels the drop. The input buffer is extended (`just_shield_precede_extension` 20) | P, W, R | SURE (buffer LIKELY) |
| Extra hitlag (attacker / defender) | Direct melee hit +14 / +11: the defender acts 3 f sooner than after a normal block, and the drop is skippable. Indirect melee +14 / +2. Direct projectile +0 / +8. Indirect projectile +0 / −1 (9.0.0 values) | W | SURE |
| After a normal block | Parry is off for 3 f (`guard_damage_just_shield_disable_frame` 3): the drop must start at least 3 f after shieldstun ends to parry | P, W | SURE |
| One per drop | One parry per drop (3.0.0). Exception: two hits 1 frame apart on the first frame of the drop | W | SURE |

### 1.7 Shield break and stun

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Trigger | Shield HP reaches 0, from a hit or from holding. No damage | W | SURE |
| Chain | Flight upward (the "shield jump"), fall, knocked down on landing, stand up, stunned, then a 33-frame wake-up. Melee runs the same chain as separate states: fly, fall, down, stand, stunned | W, D | SURE (stand-up step in Ultimate LIKELY) |
| Flight | Straight up to a height per fighter (`shield_break_y`: Mario 44.1 u = 92 px; cast median 40 u = 84 px; most 33 to 58; one outlier at 936.84). Melee sets an upward speed and then lets gravity act. Ultimate stores a height | P, W, D | height SURE, how it becomes a speed UNSURE |
| Intangible | For the whole flight (`shield_break_xlu_frame` 300 caps it). Not intangible if the shield breaks in the last 5 s of a timed match | P, W | SURE (cap LIKELY) |
| Stand-up | Whole-body intangible for 31 f (`furafura_stand_whole_hit_xlu_frame`) | P | UNSURE |
| Stun | 400 − % at the break (`furafura_frame` 400). No minimum: the 90-frame minimum of Smash 64 and Melee is still in Brawl's and Smash 4's files but unused | P, W | SURE |
| Mashing | −3 f per stick input (`furafura_clatter_frame` 3), −5.4 f per button. Mashing also speeds up the animation | P, W | SURE |
| Ends early | Any hit that makes the fighter flinch | W | SURE |
| Shield afterwards | Set to 37.5 (`shield_reset`, 75 %) when the stun ends | P, W | SURE |

### 1.8 Rolls

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Forward | Mario 29 f (first actionable frame 30, `escape_f_cancel_frame`), intangible 4 to 15 (`escape_f_hit_xlu_frame` 4, 12 frames). Cast median the same; Fox 26 f | P, W, F | SURE |
| Back | Mario 34 f (first actionable frame 35), intangible 5 to 16 | P, W, F | SURE |
| Facing | The forward roll turns the fighter around | W | SURE |
| Edges | A roll stops at an edge | W | SURE |
| Distance | Measured on the training stage: Mario 32.17 u forward (67 px), 30.63 u back (64 px). Cast median 31.76 / 31.47 u (66 px); range 26.5 to 39.7 u | W | LIKELY (approximate measurements) |
| Speed curve | Moved by the animation. No curve found | | not found |
| Input | Stick x past 0.7, reached within 4 f of leaving neutral (`escape_fb_stick_x` 0.7, `escape_fb_flick_x` 4) | P | LIKELY |

### 1.9 Spot dodge

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Frames | Mario 25 f (first actionable frame 26, `escape_n_cancel_frame`), intangible 3 to 17 (`escape_n_hit_xlu_frame` 3, 15 frames). Intangibility from frame 3 for the whole cast but two | P, W, F | SURE |
| What cancels it | From frame 21 (`escape_attack_frame` 21; cast 19 to 24): any ground attack, specials included. Not a grab, not a dash attack. Attacks started this way cannot be jump-cancelled into aerials | P, W | SURE |
| Input | Stick y below −0.7 within 4 f (`escape_stick_y`, `escape_flick_y`) | P | LIKELY |

### 1.10 Air dodge

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| How often | Once per airtime, either kind. Refreshed by landing, being hit, or a ledge grab | W | SURE |
| Helpless | Never | W | SURE |
| From tumble | Allowed once hitstun is over | W | SURE |
| Neutral or directional | Directional when the stick is past 0.66 (`escape_air_slide_stick`), at any angle | P | LIKELY |
| Neutral: frames | Mario 52 f (`escape_air_stiff_frame`; cast 38 to 63, median 49), intangible 3 to 29 (`escape_air_hit_xlu_frame` 3, 27 frames). Each fighter's length is set so everyone falls about the same distance | P, W, F | SURE |
| Neutral: motion | Keeps the fighter's momentum | W | SURE |
| Neutral: landing lag | 10 (`landing_frame_escape_air`) | P, W | SURE |
| Directional: frames | Mario: down 71 (`escape_air_slide_d_stiff_frame`), sideways 86 (`escape_air_slide_stiff_frame`), up 115 (`escape_air_slide_u_stiff_frame`). Frame data measures 71, 77 (diagonal down), 87, 102 (diagonal up) and 116, so the angles in between are blended | P, F | values SURE, blending LIKELY |
| Directional: intangible | 3 to 21 (`escape_air_slide_hit_xlu_frame` 3, 19 frames) | P, W, F | SURE |
| Directional: motion | First a short pull the opposite way for 4 f (`escape_air_slide_back_end_frame` 4, `escape_air_slide_back_distance` 7, a bezier-shaped curve in the rebuilt code); the wiki calls it a 5-frame windup. Then 4.2 u/f along the stick (`escape_air_slide_speed`; 8.8 px/f = 2249 sub-px; cast 4.0 to 4.2), over 20 u (`escape_air_slide_distance`, 42 px; Ness and Lucas 25, Little Mac 15), slowing to 1.3 u/f (`escape_air_slide_end_speed`). Then the fighter falls | P, W, R | values SURE, curve UNSURE |
| Directional: ledge | Can grab a ledge from frame 24 (Mario) | W, F | SURE |
| Directional: landing lag | Between 10 and 20 (`landing_frame_escape_air_slide`, `landing_frame_escape_air_slide_max`). The earlier you land, the longer it is; measured 11 to 19 | P, W | values SURE, blending LIKELY |
| Waveland | On landing, horizontal speed × 0.85 (`landing_speed_mul_escape_air_slide`), capped at 2.0 u/f (`escape_air_slide_landing_speed_max`, 1071 sub-px), then traction. The slide cannot go off an edge | P, W, R | SURE |
| Ledge cancel | Air dodge landing lag cannot be ledge-cancelled | W | SURE |

### 1.11 Dodge staling

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Level | One shared level, 0 to 5 (`escape_penalty_max_count` 5), for rolls, spot dodge and both air dodges. Ledge rolls do not count | P, W | SURE |
| Slower animation | Per level: spot dodge and forward roll +0.06, back roll +0.1, air dodges 0 (`escape_penalty_motion_rate`, `escape_f_…` / `escape_b_…` / `escape_air_penalty_motion_rate`). At level 5: × 1.3, × 1.5, unchanged. Mario fully stale: forward roll 38 f, back roll 51 f, spot dodge 33 f | P, W | SURE |
| Less intangibility | Moves toward the `*_penalty_hit_*` values. Mario fully stale: spot dodge 6 to 17, forward roll 8 to 14, back roll 9 to 14, neutral air dodge 6 to 27, directional 6 to 20. In-between levels scale evenly | P, W | SURE |
| Shorter directional air dodge | Fully stale: 13.33 u at 2.8 u/f (`escape_air_slide_penalty_distance`, `escape_air_slide_penalty_speed`). Distance by level: 1.0, 0.933, 0.867, 0.8, 0.733, 0.667. Length and landing lag unchanged | P, W | SURE |
| Recovery | −1 level every 120 f (`escape_penalty_recovry_frame`), counted from the start of the last dodge. Also −1 when 60 f (`escape_penalty_frame`) pass after the last dodge's first actionable frame (it was 0.5 s before 3.0.0) | P, W | SURE |

### 1.12 Algorithms and order of operations

**A hit on a shield** (one attacker, one frame):

1. Collision. The bubble is tested before the body. Any hitbox touching the bubble is blocked; the lowest-ID one is used. A hitbox that misses the bubble but touches a hurtbox is a normal hit (shield poke).
2. Shield HP −= (d + shield bonus) × 1.19. At 0 or less: shield break (1.7). No damage.
3. Hitlag × 0.67 on both. A parry adds the table in 1.6.
4. Stored shieldstun s = min(0.8 × d × t × m × p + 3, 60) (× 1 when parried). It is cut to a whole number for the timer; the fighter acts on the frame the wiki formula gives.
5. Defender speed = min(0.09 × s, 1.3) away from the attacker (× 0.15 when parried), slowing by traction, stopping at the edge. Attacker speed = 0.04 × d + 0.025 backwards, his traction × 1.1 until it is spent.
6. Grab locks (1.4). After a normal block, the parry is off for 3 f.
7. When shieldstun ends: back to holding, with the 3-frame minimum already met. A drop gives 11 frames; the first 5 are the parry; jump, up smash and up special cancel it. Regrowth starts 10 f after the shield goes off.

**A dodge.** Staling level n (0 to 5) is read at the start. The animation runs at 1 / (1 + rate × n). Intangibility moves from the fresh values toward the penalty values. Then n += 1. Recovery runs on the two timers in 1.11.

**A directional air dodge.** Frames 1 to 4: pull the opposite way. Then 4.2 u/f along the stick angle, slowing to 1.3 u/f over 20 u. Then fall. Intangible 3 to 21. Ledge grab from frame 24. On landing: lag 10 to 20, and the horizontal speed × 0.85, capped at 2.0 u/f, slows by traction.

**A shield break.** Flight up to `shield_break_y`, intangible. Fall. Knockdown. Stand up. Stun 400 − % (mashable, ended by any flinching hit). 33-frame wake-up. Shield = 37.5.

---

## Part 2. Where MVP.md differs

Checked and matching: shield 50 HP, × 1.19, drain 0.15, regrowth 0.08, reset 37.5; shieldstun 0.8 with t 0.725 / 0.33 and +2; pushback 48 and 696 sub-px (= 0.09 and 1.3 u); hitlag × 0.67; minimum 3; drop 11; roll and spot dodge frames and intangibility; neutral air dodge 52 f, 3 to 29, landing lag 10; directional intangibility 3 to 21; the directional distance of 20 u; the shield bubble's size formula (§11; 26 px = 12.4 u, near the cast median of 11.55 u); shield out of RUN; no shield in DASH; never helpless; once per airtime; air dodge from TUMBLE; a hit ends DIZZY; intangible break flight; forward roll turns around; rolls stop at edges.

| § | MVP says | Ultimate does | Conf. |
|---|---|---|---|
| §1.2 | Parry is left for M2 | Parry is a core rule: the first 5 f of the drop. No shield damage, intangible, 3 f better than a normal block, and any action skips the drop (1.6) | SURE |
| §1.2 | Dodge staling is left for M2 | One shared level, 0 to 5: slower dodges, less intangibility, shorter directional air dodge (1.11) | SURE |
| §1.2, §4.4 | No up smash out of shield. SHIELD allows no attack | Up smash, up special and grab come straight out of shield | SURE |
| §1.2 | SDI is left for M2, so no shield SDI | Shield SDI: horizontal, 0.66 × a normal nudge | SURE |
| §2.4 | Roll and spot dodge need the stick at HARD (100/127 = 0.79) as a "new push", with no time limit | Stick past 0.7, reached within 4 f (a flick). A slow tilt only moves the shield | LIKELY |
| §2.4, §2.3 chord table | DASH + Shield in the dash's first 3 f gives ROLL_F | Ultimate has `dash_escape_frame` 5. Its meaning is not confirmed | UNSURE |
| §2.4 table, §3.3 `dizzy_min`, §4.2 DIZZY | Dizzy = max(400 − %, 60) | 400 − % with no minimum. Plus mashing (−3 per stick input, −5.4 per button), a knockdown and a stand-up before it, and a 33-frame wake-up after it | SURE |
| §2.4 table ("Blocking gives little back"), §14 target 7 | Out of shield there is only jump, roll, spot dodge or the 11-frame drop. Defenders who drop the shield are free N frames after the attacker | Also up smash, up special and grab; and jump, up smash and up special cancel the drop at any time. So the "safe on shield" numbers overstate the attacker's safety | SURE |
| §3.3 `airdodge_frames` 52, `airdodge_invuln` 27, `airdodge_dir_invuln` 19, and the note under the table | Marked invented ("as remembered") | They are Ultimate's (Mario): 52 f, 3 to 29, 3 to 21. They can be marked U | SURE |
| §3.3 `airdodge_dir_frames` 76 | One length for every direction | Mario: 71 down, 86 or 87 sideways, 115 or 116 up, blended for the angles between (77 diagonal down, 102 diagonal up) | SURE |
| §3.3 `airdodge_dir_land_lag` 15 | A fixed 15 | 10 to 20, longer the earlier you land (measured 11 to 19) | SURE (blend LIKELY) |
| §3.3 `airdodge_speed` 762, §4.3 directional AIR_DODGE | Starts at once at 762 sub-px/f (1.42 u/f), slows by 27 a frame for about 28 f, no gravity while it lasts | A 4-frame pull the opposite way first. Then 4.2 u/f (2249 sub-px), slowing to 1.3 u/f (696) over 20 u. The total distance matches; the burst is about 3 times faster and much shorter (if the brake is constant: 0.4 u/f² for about 7 f) | values SURE, curve UNSURE |
| §4.3 directional AIR_DODGE | 8 directions; an axis counts past PUSH (64/127 = 0.50) | Any stick angle. Directional when the stick is past 0.66. (The 8 directions may be a keyboard limit) | LIKELY |
| §4.2 AIR_DODGE | No ledge grab during an air dodge | A directional air dodge can grab a ledge from frame 24 | SURE |
| §4.3 landing (`kb_speed = 0`; the directional dodge set `vx = 0`) | No slide on landing, so no waveland | Landing keeps 0.85 × the horizontal speed, at most 2.0 u/f (1071 sub-px), then traction; the slide stops at edges | SURE |
| §3.3 `roll_speed` 768, §4.3 ROLL_F / ROLL_B | 3 px/f for 20 f = 60 px (28.7 u), the same both ways | Mario 67 px forward, 64 px back (cast median about 66 px). Speed set by the animation | LIKELY |
| §4.2 SPOT_DODGE | 25 f, no cancel | Cancels into any ground attack from frame 21 (20 f), not into a grab or dash attack | SURE |
| §4.2 SHIELD_DROP | 11 f, no cancels | Jump, up smash and up special cancel it at any time | SURE |
| §4.2 SHIELD_BREAK → DIZZY, §4.3 | Landing goes straight to DIZZY | Landing gives a knockdown, then a stand-up (possibly intangible for 31 f), then the stun, then a 33-frame wake-up | chain SURE, stand-up UNSURE |
| §3.3 `shield_break_pop` 1400 | One launch speed for everyone | A height per fighter: Mario 44.1 u (92 px, about 1490 sub-px/f with MVP gravity 47), median 40 u (84 px, about 1419). 1400 gives about 81 px (39 u): close to the median | SURE |
| §6.6 break, §4.6 C2 | `shield_hp = shield_reset` at the break, then it regrows through SHIELD_BREAK and DIZZY, so the fighter wakes with nearly a full shield | Exactly 37.5 when the stun ends | SURE |
| §4.6 C2, §6.6 | Regrowth starts on the first frame out of SHIELD | No regrowth for 10 f after the shield goes off | LIKELY |
| §4.3 SHIELD_STUN | Sliding off an edge = you fall | Shield pushback cannot push a shield off an edge | SURE |
| §5 | "The shield covers the whole body" | A bubble (radius × shrink). A hitbox that touches it is blocked; one that misses it but touches the body hits (shield poke), with normal knockback. The MVP already draws this bubble (§11) but does not use it | SURE |
| (missing) | No shield tilting, no shield lock | A slow tilt moves the bubble. Special, both shields or grab lock it. Matters once the bubble is used | SURE |
| §6.6 push, §6.8 example 3 | push = (whole stun + 1) × 48: 528 for the `fsmash` | Uses the unrounded shieldstun: 0.09 × (8.7 + 3) = 1.053 u/f = 564 sub-px | SURE |
| §6.6, §4.3 | No attacker pushback | The attacker slides back 0.04 × d + 0.025 u/f, no cap, his traction × 1.1 until it is spent. `fsmash`: 0.625 u/f = 335 sub-px. Same rule in the air: unknown | SURE (ground) |
| §6.6 | A hit during SHIELD_STUN replaces `stun` and `vx`. Two hits on one frame: the last processed wins | On one frame, the highest shieldstun is used. Matters with 4 players | SURE |
| §6.6 | No per-hitbox shieldstun multiplier, no 60 cap, no per-hitbox shield damage | All three exist. Harmless with the MVP's moves: the longest shieldstun is 14 f (a full-charge `fsmash`) | SURE |
| §6.6 | No shieldstun cancel | After 10 blocked hits in a row, a roll or spot dodge cancels shieldstun | SURE |

---

## Part 3. Not found

- The directional air dodge's exact speed curve: how 4.2 slows to 1.3 u/f over 20 u, when gravity comes back, and what `escape_air_slide_stiff_start_frame` 26 does. The game hides this in an engine routine that the mods do not rebuild.
- How `escape_air_slide_back_distance` 7 becomes the real length of the opposite-way pull.
- The exact blending for diagonal air dodge lengths and for the 10 to 20 landing lag.
- Whether the fighter can drift or fast fall during a neutral air dodge. What `escape_air_brake` 1 does.
- The roll speed curve (only the total distances were measured).
- How long a parry keeps the defender intangible. What `continue_just_shield_count` 4 does.
- Shield break: the knockdown length, the exact intangibility chain (300 cap, the 31-frame stand-up), any sideways motion during the flight, and whether the shield regrows during the stun before the reset.
- Whether attacker pushback applies to an attacker in the air (`shield_rebound_air_brake` 0.05 suggests it does).
- How far a tilted shield can move.
- Whether the shield drains during shieldstun.
- The meaning of `shield_hop_angle` 80, `shield_comp_mul` 0.5, `shield_comp_reach_mul` 0.3, `shield_pattern_power_mul` 0.85, `dash_escape_frame` 5, the per-fighter `escape_air_landing_frame` 35, and `escape_air_cancel_frame` (Mario 55, most −1).
- The grab lock in 1.4 from a source other than mod code.

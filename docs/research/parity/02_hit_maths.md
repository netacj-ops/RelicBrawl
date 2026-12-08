# Parity 02: the maths of a hit (what Ultimate does)

Research only. Researched 2026-12-07. Units: **u** = Ultimate unit, **px** = u × 2.092 (COMBAT §1), **sub-px** = px × 256, so a speed of 1 u/frame = 535.6 sub-px/frame. **KB** = knockback units. **f** = frame.

**Sources**

- **P**: Ultimate's own `common` and `fighter_param` tables as dumped by the community for game version 13.0.x (public repo PropaSmike/clone_pack_workbench, `clone_pack_gui/data/params/fighter_common.tsv` and `fighter_param.tsv`). Names in `code` are the game's parameter names. The `battle_object` table is not in that dump.
- **W:<page>**: the SmashWiki article of that name (Knockback, Hitlag, Hitstun, Tumbling, Directional influence, Smash directional influence, Sakurai angle, Angle, Rage, 1v1 multiplier, Stale Moves, Short hop, Crouch cancel, Hitstun canceling, Meteor smash).
- **C**: rubendal's Ultimate knockback calculator source (github.com/rubendal/SSBU-Calculator, branch gh-pages: `js/formulas.js`, `js/knockback.js`, `Data/mario/data.json`). A data-mined model of the game, not the game's code.
- **G**: BenHall-7's decompiled damage speed-up routine with its vanilla params (gist.github.com/BenHall-7/fb584467c316739f123cd32994b61336).
- **H**: HewDraw Remix (a gameplay mod): its changelog's "vanilla → HDR" lines (hdr-development.github.io/hdr-website/print.html) and its `battle_object` param names (github.com/HDR-Development/HewDraw-Remix, pre-release). Only the names and the "vanilla" side are used. Warning: its "vanilla" gravity-boost numbers disagree with P, so H alone is never enough here.
- Melee decomp: not used for this topic. The Melee mechanisms (phase order, hitlag on a re-hit) are in `melee_engine.md`.

**Confidence:** **SURE** = W states it for Ultimate, or a P value whose meaning W or C confirms. **LIKELY** = stated for Smash 4 and kept in Ultimate, a P value read from its name, a mod changelog calling it vanilla, or only C's code. **UNSURE** = my inference, or sources disagree.

---

## Part 1. Rules and numbers

### 1.1 Knockback

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Formula | KB = ((((p/10 + p·d/20) × 200/(w+100) × 1.4) + 18) × kbg/100 + bkb) × r | W:Knockback; C `VSKB` | SURE |
| p | Target's % after this hit, counting the hit's stale/fresh damage but **not** the 1v1 ×1.2 | W:Knockback, W:1v1 multiplier; C | SURE |
| d | The hit's damage with only 0.3× of the stale/fresh change: d = D × (1 − 0.3 × (1 − S)), S = stale factor (1.05 when fresh) | W:Knockback, W:Stale Moves; C | SURE |
| w | Target's weight; 100 for weight-independent hits | W:Knockback | SURE |
| r | Product of launch rate (rules option 0.5–2.0, default 1.0), crouch 0.85, rage 1.0–1.1, and mode/size factors. Applied last | W:Knockback | SURE |
| Armour | Knockback resistance is subtracted after r | W:Knockback | SURE |
| Caps | KB ≤ 2500 (launch speed 75); vertical launch speed ≤ 15 u (= 500 KB) | W:Knockback (trivia) | SURE |
| Set knockback | p = 10 and d = the set value: KB = (((1 + set/2) × 200/(w+100) × 1.4) + 18) × kbg/100 + bkb. Ignores staling. In Ultimate rage, launch rate and the other modifiers no longer touch it. No balloon speed-up | W:Knockback, W:Rage, W:Hitstun; C `WeightBasedKB` | SURE |
| Rage | 1 + (A − 35)/115 × 0.1 for the attacker's % A, clamped to 35–150 (so 1.0 to 1.1). `damage_reaction_mul_max` 1.1, `_min_damage` 35, `_max_damage` 150 | W:Rage; P; C | SURE |
| Crouch cancel | KB × 0.85 (`squat_damage_reaction_mul`); hitlag × 0.67 for **both** fighters (`hit_stop_squat_mul`) | W:Crouch cancel; P | SURE |
| Smash-charge interruption bonus | Gone in Ultimate (`smash_hold_reaction_mul` 1) | W:Knockback; P | SURE |
| 1v1 multiplier | Match started with exactly 2 players and items off: 1.2× damage taken. Ignored by KB, hitstun, hitlag and shieldstun | W:1v1 multiplier | SURE |
| Short-hop aerials | 0.85× damage (`mini_jump_attack_mul`), so slightly less KB | W:Short hop; P | SURE |
| Stale moves | Queue of the last 9 moves that connected. Slot reductions 0.09, 0.08545, 0.07635, 0.0679, 0.05945, 0.05035, 0.04255, 0.03345, 0.025. A move not in the queue deals ×1.05 (freshness). A shield hit enters at 0.85× of its slot value (`shield_pattern_power_mul`). A KO clears the queue. Off in single-player (Training: optional, and then no freshness) | W:Stale Moves; P; C | SURE |
| Knockback stacking | Only between different sources (another fighter, a projectile, an article). Compare the new launch speed with the victim's **current** launch speed: under 0.5× → he takes no new launch; 0.5×–0.9× → angle from the sum of both vectors, the old speed and hitstun stay, no DI; otherwise the new hit replaces the old. `damage_speed_composition_rate_min` 0.5, `_max` 0.9 | W:Knockback; P | SURE |
| Screen flash | At KB ≥ 160 (`damage_flash_screen_reaction`) | W:Knockback; P | SURE |

### 1.2 Launch

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Launch speed | KB × 0.03 u/frame (`damage_speed_mul`) | W:Knockback; C; H | SURE |
| Decay | −0.051 u/frame along the launch direction until 0 (`damage_air_brake`) | W:Knockback; P; C | SURE |
| Own speed | Kept apart from the launch. Starts at 0 on the hit, then gains gravity each frame up to fall speed. Air friction is off during the launch | C; H's simulation; W:Knockback | LIKELY |
| Frame order | Move by launch + own speed, **then** decay the launch, **then** add gravity. So the first moving frame has no gravity | C (trajectory loop); H's simulation | UNSURE |
| Vertical launches | A tumble launch at 70°–110° (`fly_top_angle_lw/hi` 1.22173 / 1.919862 rad) uses `damage_fly_top_speed_y_stable` = 1.8 (every fighter) and `damage_fly_top_air_accel_y` as fall speed and gravity during hitstun. The gravity is per fighter: Mario 0.074928, Fox 0.067872, Peach 0.071904; all 94 rows of P fit 0.042 + 0.000336 × weight exactly (0.0756 at weight 100). After hitstun, gravity eases a too-fast fall back to the normal fall speed | W:Knockback, W:Angle; P; C | SURE (1.8, the band, the gravity values); LIKELY (the after-hitstun part) |
| Gravity boost | Vertical launch speed + 5 × (g − 0.075), g = the target's gravity (`damage_fly_speed_y_mul` 5, `_base_accel` 0.075). C adds it only to tumble launches outside 70°–110° and not to set knockback. W says the boost is no longer applied, in the paragraph about 70°–110° launches | P (values); C (when); W | LIKELY |
| Balloon knockback | Tumble launches (not set knockback) run faster at the start, on the same path. 90 KB: 33 frames of hitstun instead of 35; 145 KB: 41 instead of 57. Stops growing above 200 KB, after which hitstun grows by (KB − 200) × 0.25. Routine in N3 | W:Hitstun; G; C | SURE (rule, examples); LIKELY (exact routine) |
| Launch rate | Multiplies all KB except set KB. C applies it before the Sakurai and tumble tests | W:Knockback; C | SURE (hitstun: Part 3) |

### 1.3 Hitstun

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Hitstun | ⌊max(0.4 × KB, 5)⌋ − 1, so a flinch is never under 4 frames. Some moves add or remove frames (hitstun modifiers) | W:Hitstun; C | SURE |
| Tumble | When ⌊0.4 × KB⌋ ≥ 32, the count **before** the −1. So KB ≥ 80, which leaves 31 frames of hitstun | W:Tumbling ("32 frames before any modifiers"); C (`hitstun + 1 >= 32`) | LIKELY |
| Tumble-only effects | DI, LSI, hitstun canceling, balloon speed-up, the 70°–110° values | W:Directional influence, W:Hitstun canceling; C | SURE |
| Landing in non-tumble hitstun | Allowed. The rest of the hitstun carries into the landing and lasts 1 frame longer | W:Hitstun (Smash 4 rule, kept in Ultimate) | LIKELY |
| After a bounce | Hitstun × 0.8 of the first amount (`damage_fly_reflect_reaction_frame_mul`). Not after a grounded meteor smash | W:Hitstun; P | SURE |
| Hitstun canceling | Air dodge from frame 40 if the current launch speed < 2.5 u (`damage_fly_escape_frame`, `_speed`); aerial from frame 45 if < 2.0 u (`damage_fly_attack_frame`, `_speed`) | W:Hitstun canceling; P; C | SURE |
| Reeling | 30 % chance on a tumble launch if the target is at 100 % or more after the hit. Looks only | W:Tumbling | SURE |

### 1.4 Hitlag

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Formula | ⌊⌊⌊(d × 0.65 + 6) × h × e × s⌋ × p⌋ × c⌋, the same for attacker and victim | W:Hitlag; C | SURE |
| d | The damage with staling or freshness. Not the 1v1 ×1.2, not shield damage | W:Hitlag | SURE |
| h | The hitbox's hitlag multiplier (default 1). 0 means no hitlag at all | W:Hitlag | SURE |
| e | 1.5 for electric hits | W:Hitlag | SURE |
| s | 0.67 on shield. Hitbox multipliers under 1 count as 1 on shield | W:Hitlag | SURE |
| c | 0.67 crouch cancel, both fighters | W:Hitlag; P | SURE |
| Cap | 30 frames, before the player step (20 for a crouch-cancelling victim) | W:Hitlag | SURE |
| Player count p | Only when the hitlag so far, H, is over 10: 1 − (H − 10)/20 × (1 − pc). pc = 1.0 (2 players), 0.925 (3), 0.862 (4), 0.8116, 0.77464, 0.752464, 0.75 (5–8). Uses the player count at match start. Not for projectile hits | W:Hitlag (C scales only the d × 0.65 term instead) | SURE |
| Spirits squeeze | Only when the **Spirits** rule is on (in Training, only with a spirit equipped): a result over 15 (10 when crouching) becomes ⌊H × 0.3 + 10.5⌋ | W:Hitlag | SURE |
| Minimum | 5 frames per H's changelog; no other source has a minimum | H | UNSURE |
| Examples | 2.5 % → 7; 9 % → 11; 15 % → 15; 21 % → 19; 30 % → 25 (spirits off) | arithmetic | SURE |

### 1.5 DI, LSI, SDI

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| DI | Read on the last frame of hitlag, tumble launches only. Bends the launch angle by up to 9.74° (`damage_fly_correction_max`; 0.17 rad in C) × the part of the stick at right angles to the launch | W:Directional influence; P; C | SURE |
| DI stick | Per axis, raw −127…127: under 24 → 0, over 120 → ±1, else value/120. Bend = 0.17 rad × \|X·Ly − Y·Lx\| / \|L\|, toward the stick's side | C `DI`, `StickSensibility` | LIKELY |
| LSI | Tumble only, after DI: launch speed × (1 + 0.095 Y) with the stick up, × (1 − 0.08 \|Y\|) with it down (`damage_fly_length_mul_max` 1.095, `_min` 0.92). None if the angle **after DI** is 65–115° or 245–295° | W:Directional influence; P; C | SURE |
| SDI | During hitlag, 2 u per input (`hit_stop_delay_flick_mul`) × the hitbox's SDI multiplier. Next input read 4 frames later; the latest one is buffered. Distance × 1.15 after each 5 consecutive hits. On a grounded hit that does not lift, the vertical part is dropped (after 20 hits it is not). Stick threshold 0.7 (`hit_stop_delay_stick`) | W:Smash directional influence; P | SURE (stick threshold LIKELY) |
| ASDI | Only for electric, paralyze, crumple and autoshift hits and 0-hitlag projectiles (applied twice). Never for 70°–under 110° launches. 0.65 × SDI (`hit_stop_delay_auto_mul`), so about 1.3 u | W:Smash directional influence; P | SURE (distance LIKELY) |

### 1.6 Angles

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Sakurai angle (361) | Target in the air: 38°. On the ground: KB < 60 → 0°, KB ≥ 88 → 38°, linear in between | W:Sakurai angle; C | SURE |
| Angle 0 at high KB | Angle 0 becomes 32° when KB ≥ 120. Angle 180 does not | W:Sakurai angle, W:Angle | SURE |
| Which way (angle flipper) | Each hitbox says: forward (the attacker's facing), backward, or by position (the side of the attacker the target is on); projectiles go by their motion. Ultimate sets every jab, nearly every dash attack, ftilt, fsmash and fair to forward, every bair to backward; the rest are by position (Mario: utilt, dtilt, usmash, dsmash, nair, uair, dair) | W:Angle; C (Mario's data) | SURE |
| 362 | Along the line from the hitbox centre to the hurtbox centre | W:Angle | SURE |
| 363–368 | Autolink angles that follow the attacker's motion, for multi-hits | W:Angle, W:Autolink angle | SURE |

### 1.7 Ground, walls and ceilings

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Grounded, not lifted, no tumble | Stays on the ground | W:Angle | SURE |
| Grounded 0° | Slides along the floor and never tumbles, whatever the hitstun | W:Angle | SURE |
| Slide decay | The slide slows by the victim's **traction** (`ground_brake`, Mario 0.102), not by 0.051 | W:Sakurai angle; C (sliding branch); P | LIKELY |
| Slide cap | The grounded launch speed is at most 8.3 u | C; H (vanilla side) | LIKELY |
| Grounded meteor smash | Downward hit on a standing target. If it tumbles: he bounces off the floor, KB cut (W says 5 %; C uses × 0.8), hitstun not cut, no tech. If not: no vertical launch at all, hitstun only | W:Meteor smash, W:Knockback; C | SURE (behaviour); UNSURE (size of the cut) |
| Bounce in flight | A tumbling fighter hitting a floor at launch speed ≥ 0.8 u, or a wall or ceiling at ≥ 1 u, bounces: angle mirrored about the surface, speed × 0.9 (floor) or × 0.95 (wall, ceiling). `damage_fly_reflect_d_speed` 0.8, `_d_speed_mul` 0.9, `_speed` 1, `_speed_mul` 0.95 | P; C; W:Knockback (5 %) | SURE |
| No bounce | A slower or non-tumble contact with the floor: he slides, vertical speed removed, at most 8.3 u, slowing by traction | C | LIKELY |
| Meteor blast line | Meteor smashed at launch speed ≥ 3 u (`dead_down_damage_speed`) when about 25 u below the camera edge: KO'd before the lower blast line | W:Meteor smash; P | SURE |

### Notes

**N1. One hit, in order** (as the sources describe it).

1. Damage D = base × smash charge × short hop 0.85 × stale/fresh S. The % shown also gets × 1.2 in a 1v1 with items off.
2. KB from the formula, with p and d as in 1.1; × r; minus armour; cap 2500.
3. Angle: 361 → Sakurai (by KB and whether the target is grounded); 0 → 32 at KB ≥ 120; the flipper picks left or right.
4. Tumble if ⌊0.4 × KB⌋ ≥ 32. Grounded rules: 0° slides, downward hits bounce (tumble) or don't lift (no tumble), anything else lifts.
5. Launch speed = KB × 0.03; gravity boost for tumble launches outside 70°–110°.
6. Hitlag for both fighters. During it: SDI (and ASDI where allowed).
7. Last frame of hitlag: DI (tumble only), then LSI (tumble only, angle bands).
8. Hitstun = ⌊max(0.4 × KB, 5)⌋ − 1 (+ the move's modifier); tumble launches get the speed-up of N3.
9. Each frame: move by launch + own speed, decay the launch by 0.051 (by traction when sliding), then gravity (the 70°–110° values during hitstun). Surfaces: bounce or slide (1.7).

**N2. Hitlag check numbers** (spirits off, no other factor): 15.0 % → ⌊15.75⌋ = 15. 30.0 % → ⌊25.5⌋ = 25. A full-charge 21.0 % → ⌊19.65⌋ = 19. With the Spirits rule on, the last two become 18 and 16, which are the numbers in COMBAT §4.5 and MVP §6.5.

**N3. Balloon knockback** (G, with params `damage_fly_speed_up_reaction_frame_min` 30, `_max` 80, `_end_rate` 70, `_max_mag` 6). I ran it: it gives W's 33 for 90 KB and 41 for 145 KB.

```
F   = hitstun + 1                                   # first free frame without the speed-up
mag = 1 + 5 * clamp((F - 30) / 50, 0, 1)
f = F;  n = 0;  m = mag
while m > 1:
    m  = mag * clamp((f - 0.3 * F) / (0.7 * F), 0, 1)
    f -= m if m >= 1 else 1
    n += 1
new_F = n + ceil(f)                                 # new hitstun = new_F - 1
```

Each game frame the launch runs m frames' worth of movement, decay and gravity, so the path is the same and only faster. The angle terms (`angle_base` 90, `min_max_angle` 45, `angle_rate` 100) multiply by 1, so they do nothing in vanilla. For MVP's §6.8: Example 1 (92.2 KB) 35 → 33; Example 4 (144.3 KB) 56 → 41.

**N4. Speeds in MVP units** (× 535.6): decay 0.051 → 27.3 sub-px; traction 0.102 → 55; 70°–110° fall speed 1.8 → 964 and gravity 0.0756 (weight 100) → 40.5; slide cap 8.3 → 4445; floor-bounce speed 0.8 → 428; wall bounce 1 → 536; hitstun-cancel speeds 2.5 → 1339 and 2.0 → 1071; meteor line 3 → 1607; vertical cap 15 → 8033. SDI 2 u = 4.18 px.

---

## Part 2. Where docs/MVP.md differs from Ultimate

Most important first. Row 22 is what MVP §1.2 already puts off to M2; row 11 is partly there too.

| # | § | MVP says | Ultimate does | Conf. |
|---|---|---|---|---|
| 1 | §6.5; §10 `test_hitlag_matches_ultimate`; §14 target 10 (and COMBAT §4.5) | Hitlag over 15 is squeezed: `h * 3/10 + 10500`. "30.0 % gives 18"; "16 on a full charge" | That squeeze exists only with the Spirits rule on. Without it there is none: 30.0 % → 25, a full-charge fsmash (21.0 %) → 19; 15.0 % → 15 either way. Drop the line, keep the 30 cap | SURE (19 assumes the charged damage is the d of hitlag: LIKELY) |
| 2 | §6.7; §4.6 B.3 | DI on every airborne HITSTUN or TUMBLE launch | DI (and LSI) only when the launch tumbles. A non-tumble launch cannot be bent | SURE |
| 3 | §6.5 `tumble = hitstun >= tumble_frames`; §4.2 | With hitstun = ⌊0.4KB⌋ − 1 this needs KB ≥ 82.5 | Tumble when ⌊0.4 × KB⌋ ≥ 32, before the −1: KB ≥ 80. One-line fix: `tumble = hitstun + 1 >= tumble_frames` | LIKELY |
| 4 | §6.3 (decay "in any state", "on the ground: x only"); §4.3 landing in HITSTUN; §4.6 step 7 | A ground slide decays by `launch_decay` (27 = 0.051 u), like a flight | On the ground the launch slows by the victim's traction (MVP's own `traction` 55 is Mario's 0.102: about twice as fast) and starts at no more than 8.3 u (4445 sub-px). Example 2 would slide about 9 frames and 2180 sub-px, not 18 and 4185 | LIKELY |
| 5 | §6.3, grounded victim, world angle 181–359 | Always bounces: angle mirrored, × `ground_bounce`, airborne | Only when the hit tumbles. A non-tumble downward hit gives no vertical launch: he stays grounded in hitstun. MVP's `dair` id 0 does 43 KB at 0 %, so on a standing target it should not pop him up | SURE |
| 6 | §6.3 "To world space" | Every angle is mirrored by the attacker's facing | Each hitbox picks forward, backward or by position. Ultimate: jab, dash attack, ftilt, fsmash, fair forward; bair backward; utilt, dtilt, usmash, dsmash, nair, uair, dair by position. In MVP's data this matters for `nair` (centred on the body: a target behind goes the wrong way) and `dair` id 1 (60°); the others barely | SURE |
| 7 | §4.3 air physics in HITSTUN/TUMBLE | Normal `gravity` 47 and `fall_max` 803 in every launch | A tumble launch at 70°–110° uses fall speed 1.8 u (964 sub-px) and a lower gravity (0.0756 u = 40.5 sub-px at weight 100) during hitstun. This changes MVP's `usmash`, `utilt` and `uair` KO % | SURE (band, 1.8); LIKELY (gravity) |
| 8 | §5 steps 4–6; "A hit on a fighter who is still frozen" | A new hit always replaces the launch; on one frame the larger KB wins | For hits from a **different** source: under 0.5× his current launch speed → no new launch; 0.5–0.9× → angle from both vectors, old speed and hitstun kept, no DI; else replaces. Same-source hits replace. Matters with 3–4 fighters. Same-frame tie-break: not found | SURE |
| 9 | §6.3 | No rule for angle 0 at high KB | Angle 0 becomes 32° at KB ≥ 120 (not 180°). No MVP hitbox uses 0 yet | SURE |
| 10 | §4.3 landing in TUMBLE | Always KNOCKDOWN | At launch speed ≥ 0.8 u (428 sub-px) he bounces off the floor (mirrored, × 0.9) and his hitstun becomes 0.8× the first amount; slower: knockdown | SURE |
| 11 | §4.3 "pushed out of the main platform's side or underside sets `kb_speed = 0`. No bounces yet." | Stop dead | Tumbling at ≥ 1 u (536 sub-px): bounce off walls and ceilings (mirrored, × 0.95, hitstun × 0.8). Wall and ceiling bounces are listed as later (§1.2); floor bounces (row 10) are not | SURE |
| 12 | §4.3 landing in HITSTUN | The rest of the stun carries on | Same, plus 1 frame | LIKELY |
| 13 | §6.5 | No minimum hitstun ("not applied") | At least 4 frames. No effect on today's data, as MVP says | SURE |
| 14 | §3.3 `di_max` 10; §6.7 | 10°, full bend only at stick ±127 | 9.74°; the stick counts as full from 120 of 127, with a 24 dead zone | SURE (9.74); LIKELY (stick) |
| 15 | §6.5 shield | `h * 67/100` after the hitbox multiplier | Same, but a hitbox multiplier under 1 counts as 1 on shield. No effect today (all 100) | SURE |
| 16 | §6.2 last line, §6.5 | Hitstun and tumble from the KB after `launch_rate` | C: tumble and Sakurai use the rated KB, hitstun the unrated one. Matters only when `launch_rate` ≠ 100 | UNSURE |
| 17 | §4.6 order; §6.8 Example 1 | Gravity first, then the move: frame 1 is 911 up, 47 down | C and H's simulation: move, then decay, then gravity, with own speed 0 at the hit, so frame 1 has no gravity (y −911) | UNSURE |
| 18 | §6.3 Sakurai ramp | (KB − 60000) × 38 / 28000 | C adds 1° inside the ramp, citing a 2018 tweet. Keep MVP's | UNSURE |
| 19 | §6.3 `ground_bounce` 800 | Grounded meteor × 0.8 | C uses × 0.8 and H calls 0.8 vanilla; W says the bounce costs 5 %; P's floor-bounce factor is 0.9. Keep 0.8 until one is confirmed | UNSURE |
| 20 | §4.2, TUMBLE row | A sideways flick ends TUMBLE | W lists the flick-out for Melee and Brawl only. In Ultimate tumble ends by aerial, jump, special, air dodge, tech or ledge grab | UNSURE |
| 21 | (none) | No caps | KB ≤ 2500; vertical launch speed ≤ 15 u. Only matters at absurd % | SURE |
| 22 | §1.2 Out (later, M2) | Left out | Stale moves (a fresh move deals × 1.05 even with an empty queue); rage; the 1v1 × 1.2 (MVP's default match is 2 fighters and no items, which is exactly when Ultimate uses it; it changes % only, not KB, hitstun or hitlag); short hop × 0.85; crouch cancel; set knockback; LSI; SDI and ASDI; balloon knockback (the biggest feel gap: Example 4's hitstun 56 → 41); hitstun cancel; the player-count hitlag factor; the meteor blast line; the gravity boost (5 × (g − 0.075), P). Numbers in Part 1 | as Part 1 |

---

## Part 3. Not found

- **Two hits on one target on the same frame from two attackers:** which launch Ultimate keeps. MVP keeps the larger KB. Nothing found.
- **Hitlag when hit again while still frozen:** max of the two (MVP) or the new one. Melee replaces it (`melee_engine.md` N7); nothing for Ultimate.
- **Grounded meteor's KB cut:** 0.95 (W), 0.9 (P's floor bounce) or 0.8 (C, H). Unresolved.
- **C's × 0.8 on grounded 0° launches:** only in C. P's `damage_ground_mul` is 1, so if that param is this rule, Ultimate has no cut. Unresolved; MVP applies none.
- **Launch rate and hitstun:** whether the hitstun uses the rated KB. Only C's code, and it is inconsistent.
- **First-frame gravity:** C and H's simulations put gravity after the move. Not seen in game code.
- **Unused-by-me params whose role is unknown:** `damage_speed_landing` 0.5 (perhaps the launch kept on landing in hitstun, which MVP keeps whole), `damage_speed_no_cliff_stop` 0.9 (perhaps a slide below this speed stops at the ledge; MVP always slides off), `damage_reaction_mul_min_reaction` 0 / `_max_reaction` 180 / `_min_ratio` 100 (rage), `damage_speed_composition_speed` 2 (W's older "2 units" stacking rule?), `damage_fly_reflect_stop_frame_min/max/rate` 2 / 20 / 0.15 (a freeze on bounces?), `damage_fly_reflect_disable_escape_frame` 18, `damage_fly_reflect_max` 15, `damage_knock_back_hitstop_frame_rate` 70, `hit_stop_delay_flick_max_count` 16.
- **The `battle_object` table** (`damage_speed_mul`, `hitstop_frame_*`, `damage_level*`, `damage_angle_*`, the speed-up params) is not in the dump I used; the values come from W, C and G instead.
- **Minimum hitlag 5:** only H. With hitlag multiplier 1 the formula never goes under 6, so it doesn't matter for MVP's data.
- **H's "tumble knockback threshold 90 (vanilla)":** meaning unknown; P and C say 80.
- **C's DI exception:** C refuses DI when the launch is within 0.17 rad of 0° (straight forward to the right only). Looks like a calculator artefact; not confirmed.
- **Exact 70°/110° edges** (inclusive or not) and whether the band is tested before or after DI.
- **Autolink angles 363–368:** exact maths not collected; no MVP move uses them.
- **Melee decomp:** not read for this topic. Ultimate's numbers were all found elsewhere, and the Melee mechanisms are already in `melee_engine.md`.

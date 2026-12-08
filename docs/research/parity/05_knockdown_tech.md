# Parity 05: knockdown, teching and getups (what Ultimate does)

Research only. Frame numbers are Ultimate's (first frame = 1). "Acts on N" = the first frame the fighter can act. Speeds are Ultimate units per frame (u/f); px = u × 2.092 (COMBAT §1). In MVP counting (MVP §4.1) a state that acts on Ultimate frame N lasts N − 1, and intangibility on frames 1 to K is `invuln` K.

**Sources**

- **P**: Ultimate's parameter tables, community dump for 13.0.x: the `common` table and the per-fighter table (PropaSmike/clone_pack_workbench, `clone_pack_gui/data/params/fighter_common.tsv`, `fighter_param.tsv`). Checked against a second dump (fudgepop01/amiibo_research, `research/paramDecoding/common/param/common.xml`): `passive_trigger_frame` 12, `air_escape_passive_trigger_frame` 15 and `down_frame` 220 agree; `no_rapid_frame_value` is not in it. Names from ultimate-research/skyline-smash `src/params/common.rs`. Names in `code` are the game's.
- **M**: per-motion data for 13.0.1 (rubendal/ssbu, `public/data/patch/13.0.1/character/<Name>/data.json`): intangible frames (XluStart to XluEnd − 1), the first actionable frame (CancelFrame) and the ACMD scripts. Read for 16 fighters: Bowser, Cloud, Donkey Kong, Fox, Ganondorf, Ike, Jigglypuff, Kirby, Little Mac, Lucina, Marth, Mario, Pikachu, Roy, Samus, Snake. This mapping matches ultimateframedata's ledge getup numbers exactly for Mario, Donkey Kong, Samus and Kirby.
- **W**: SmashWiki pages Tech, Lock, Floor getup, Floor attack, Hitstun, Tumbling, Tripping, Wall jump, Tech-chasing.
- **R**: mod source that rebuilds the vanilla status scripts, used for the order of operations: HewDraw Remix (`function_hooks/effect.rs` `was_passive_disabled`, `general_statuses/down.rs`, `downdamage.rs`, `damageflyreflect.rs`) and WuBor Patch (`status/passive.rs`, `status/escape/escape_air.rs`), plus both changelogs where they name the vanilla value. The mods' own changes are ignored. Vanilla code that a mod left commented out is marked as such.
- **C**: rubendal/SSBU-Calculator `js/knockback.js`: the calculator's model of bounces, techability and jab locks.
- **D**: the Melee decompilation (doldecomp/melee, `src/melee/ft/kinds/ftCommon/ftCo_DownBound.c`, `ftCo_PassiveWall.c` and the files next to them). Mechanism only. No Melee numbers are used.

**Confidence:** **SURE** = a source states it for Ultimate (P, M, or the Ultimate section of W). **LIKELY** = stated for Smash 4, called vanilla in a mod changelog, read from rebuilt vanilla code (R), or only in the calculator (C). **UNSURE** = my inference.

---

## Part 1. Rules and numbers

### 1.1 The tech input

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Tech window | **12 f** (`passive_trigger_frame`). A shield press counts if fewer than 12 frames have passed since it when the fighter touches the surface: the contact frame plus the 11 before it. SmashWiki's "11 frames" is most likely the same window, counted without the contact frame | P (both dumps); R (HDR changelog: 12 to 20; WuBor: 20 instead of 12) | SURE (12); LIKELY (where the count starts) |
| Lockout (anti-mash) | **28 f** (`no_rapid_frame_value`). A press inside the window fails if the press before it came fewer than 28 frames earlier. There is no other penalty. SmashWiki's 40 is the Brawl number (Smash 4 was 30); its Ultimate section names no lockout | P (one dump); R (HDR changelog: 28 to 40; HDR `was_passive_disabled`) | SURE (28); LIKELY (the rule) |
| Window multiplier | The window is 12 × `passive_trigger_frame_mul`, a per-fighter value. Its value was not found; 1 assumed | R (WuBor) | UNSURE |
| Press during hitlag | Counts (Smash 4 removed this; Ultimate brought it back). No tech happens on a frozen frame: it comes on the first moving frame that touches | W; R (`is_damage_stop` check) | SURE |
| Shield held | Once hitstun is over, a held shield techs a floor landing with no fresh press, however long ago it was pressed. Vanilla code (left commented out in WuBor): hitstun left ≤ 0 and shield held → tech. The same function serves walls and ceilings, but that use is not confirmed | W; R | SURE (floor); UNSURE (walls, ceilings) |
| Air dodge into a surface | An air dodge taken out of tumble becomes a tech if it touches a surface in its first 15 f (`air_escape_passive_trigger_frame`) and the tech press test passes (a fresh press, or hitstun over with shield held). Floor: roll or tech in place, by the stick. Wall: a wall-jump tech if jump was pressed within those 15 f or the stick y is 0.7 or more, otherwise a wall tech. Ceiling: a ceiling tech. Smash 4 used 7 f | P; R (WuBor `escape_air.rs`); W (Smash 4) | SURE (15); LIKELY (the rule) |
| Surfaces | Floor, walls and ceilings (also Steve's blocks). A fighter already touching a wall or ceiling when he presses can still tech; one already on the ground cannot | W | SURE |
| Who can tech | A tumbling fighter, in or after hitstun. This includes reeling, which is only cosmetic in Ultimate, and a fighter who was footstooled | W | SURE |
| Earliest frame | Bounce and tech checks start on frame 3 of the launch (`damage_fly_reflect_check_frame` 3; an HDR comment says vanilla allows a tech only from frame 3 of the launch status). The calculator also treats a floor touch on launch frame 1 as untechable | P (name); R; C | LIKELY |
| Too fast to tech | Walls and ceilings: a launch speed of 6 u/f (12.6 px/f) or more at contact (`invalid_passive_speed` 6; SmashWiki "6 or higher"; the calculator lets exactly 6 tech). Floor: a much lower limit, which the calculator puts at 3 u/f (6.3 px/f), measured before the floor's ×0.9. Vanilla has this threshold (HDR's changelog removes it) | P; W; C; R | SURE (6); LIKELY (floor 3) |
| Exceptions | A downward hit on a standing fighter (a grounded meteor) can never be teched. A hit can carry a no-tech flag (WuBor names Ike's Aether and Byleth's Sword of the Creator as vanilla cases). Ganondorf's Flame Choke has its own 8-f window (`ganon_special_s_passive_trigger_frame`) | W; R; P | SURE (meteor); LIKELY (flag); UNSURE (Flame Choke, read from the name) |

### 1.2 What a tech does

| Option | Ultimate | Source | Conf. |
|---|---|---|---|
| Which tech | Floor: a stick x of 0.2 or more (`passive_fb_cont_value`; WuBor's changelog gives 0.2 as vanilla) makes it a tech roll, backward if stick x × facing < 0 and forward otherwise. With no stick, a tech in place. Wall: the jump button held, or stick y of 0.7 or more (`jump_stick_y`), makes it a wall-jump tech; otherwise a wall tech. Ceiling: a ceiling tech | P; R | SURE (values); LIKELY (order) |
| Tech in place (`passive`) | Intangible on frames 1–20. Acts on 27 (26 f). The same for all 16 fighters | M | SURE |
| Tech roll (`passive_stand_f`, `_b`) | Intangible on frames 1–20. Acts on 41 (40 f). Forward and back are the same, for all 16. Distance: not found (it comes from the animation) | M | SURE |
| Wall tech (`passive_wall`) | Intangible on frames 1–20. The fighter holds on the wall for 5 f (`passive_wall_stop_frame`), then pushes off at 0.5 u/f, 1.05 px/f (`passive_wall_x_speed`; 0.7 for Bowser and King K. Rool). The motion has no cancel frame, so when he can act is not in the data. In Melee's code he can act as soon as the hold ends; SmashWiki (all games) says it ends much sooner than a floor tech | M; P; D; W | SURE (1–20); LIKELY (the hold and the push, read from the names); UNSURE (when he acts) |
| Wall-jump tech (`passive_wall_jump`) | Every fighter can do it, even those with no wall jump. He kicks off at x 1.3 u/f (`passive_wall_jump_x_speed`; 1.4 for five fighters, 0.5 for Giga Bowser) and y 1.6 to 3.3 u/f, set per fighter (`passive_wall_jump_y_speed`; Mario 2.3, Fox 3.3). No intangibility in Ultimate (Melee to Smash 4 had some) | P; W; M | SURE |
| Ceiling tech (`passive_ceil`) | Intangible on frames 1–17. Its script changes his movement on frame 18 (the drop from the ceiling). Acts on 27 (26 f). `passive_ceil_x_speed` is 1 for most fighters (0.6 to 2); its meaning is not confirmed | M; P | SURE (frames); UNSURE (the drop) |

### 1.3 Missed tech: the bounce and lying down

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Floor bounce | A fighter tumbling in hitstun who touches the floor at 0.8 u/f (1.67 px/f) or more (`damage_fly_reflect_d_speed`) bounces back up, still tumbling, and keeps ×0.9 of his speed (`damage_fly_reflect_d_speed_mul`). Slower than that: knockdown | P; C | SURE (values); LIKELY (the branch) |
| Bounces cut hitstun | ×0.8 (`damage_fly_reflect_reaction_frame_mul`) on floor, wall and ceiling bounces. Not for grounded meteors. SmashWiki says it is ×0.8 of the original hitstun; WuBor's changelog says of the hitstun left. Kept from Smash 4 | P; W; R | SURE (0.8); LIKELY (of the hitstun left) |
| Knockdown (`Down`) | Landing in tumble, in or after hitstun, with no tech and no bounce | R; W | SURE |
| The bound | `down_bound_u` (face up) or `down_bound_d` (face down): 25 f with no intangibility and no actions. Its script flags the change to lying on frame 26 | M; W | SURE (25); LIKELY (26 is the first frame he can choose) |
| Lying | `down_wait_u` or `_d`, in the same status. He is on the ground and can be hit (no intangibility), but cannot be grabbed. If he slides off an edge while lying, he becomes an ordinary falling fighter | W; R | SURE (can be hit); LIKELY (no grab, the fall) |
| Forced getup | `down_frame` 220 f. The timer is set when the knockdown starts; at 0, a neutral getup starts by itself | P; R | SURE (220); LIKELY (when it starts); UNSURE (whether the bound counts) |
| Choices while lying | Read every frame once the bound is over, in this order: a food item in reach plus attack → eat it; attack or special → getup attack; stick x of 0.2 or more (`stand_fb_stick_x`) → a getup roll that way; stick y of 0.2 or more (`stand_stick_y`), or a shield press → neutral getup; the timer runs out → neutral getup | R (HDR's copy of vanilla `sub_down_wait_common`); P; W | SURE (the options); LIKELY (order, thresholds, shield) |
| Walls and ceilings | A fighter tumbling into one at 1 u/f or more (`damage_fly_reflect_speed`) bounces off. He keeps ×0.95 of his speed (`damage_fly_reflect_speed_mul`) and stays held against the surface for 2 to 20 f (`damage_fly_reflect_stop_frame_min`, `_max`, rate `_stop_frame_rate` 0.15; WuBor gives 2 to 20 as vanilla). His hitstun is ×0.8. Slower than that, he stops against it (`stop_wall` acts on 21; `stop_ceil` keeps x ×0.8 and y ×0.9) | P; C; M; R | SURE (values); LIKELY (the branch); UNSURE (what the 0.15 multiplies) |
| After a wall bounce | `damage_fly_reflect_disable_escape_frame` 18 (by its name: no air dodge for 18 f). `damage_fly_reflect_max` 15 (perhaps a cap on bounces) | P | UNSURE (meanings) |

### 1.4 Getup options

All 16 fighters are the same here, except the intangibility of rolls and attacks. U = lying face up, D = face down.

| Option | Intangible | Acts on (length) | Source | Conf. |
|---|---|---|---|---|
| Neutral getup (`down_stand_u`, `_d`) | Frames 1–22. He can be hit on 23–29 (7 f) | 30 (29 f) | M | SURE |
| Getup roll (`down_forward_*`, `down_back_*`) | Set per fighter and side, from 1–14 to 1–29. Mario: U forward 1–21, back 1–22; D forward 1–19, back 1–24. Marth: 1–19, except D back 1–24 | 36 (35 f) | M | SURE |
| Getup attack (`down_attack_u`, `_d`) | From frame 1 through its last active frame (1–20 to 1–27) | 46 (45 f) | M | SURE |
| Getup attack hits | Two hits, behind him first and then in front, each 2 f: 7 %, angle 48 (Ganondorf face up: 361), BKB 80, KBG 48, size 5, +8 shield damage. Mario U: 19–20 and 24–25; D: 16–17 and 21–22. Across the 16 fighters, the first hit starts on frames 14 to 20 and the second on 19 to 26. (SmashWiki's 6 % is the older games' value) | M | SURE |
| Trip, for reference | Sitting after a trip (`slip`): intangible 1–5, acts on 30. He sits for at most 240 f (`slip_wait_frame`) and can be grabbed. Getup: intangible 1–16, acts on 22. Roll: 1–9, acts on 29. Attack: 1–7, acts on 50 (5 %, angle 361, BKB 60, KBG 50) | M; P; W | SURE |

### 1.5 Hitting a fighter who is down (locks)

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Lock | A hit that can lock, landing during the bound, keeps him on the floor (`DownDamage`: a small bounce while still lying) | W | SURE |
| Which hits lock | A hit whose final angle is 0 or 180, with KB above 0 and not a windbox. This includes the Sakurai angle under 60 KB on the ground. A 0 or 180 hit of 120 KB or more is turned to 32° and launches him instead. Also a downward angle (230–310) that does not tumble (about KB < 80). The requirements are unchanged from Smash 4 | C; W | LIKELY |
| After a lock | He lies again with every getup option; Ultimate dropped the forced getup. In vanilla code (HDR left it commented out), a lock that ends on the ground returns to lying (`DownWaitContinue`), or to a neutral getup if the 220-f timer has run out. One that ends in the air becomes a tumble fall | W; R | SURE (options kept); LIKELY (timer, air) |
| Lock limit | 2 (`damage_down_damage_max_continue`; SmashWiki: a two-hit limit). Smash 4 allowed 3 | P; W | SURE |
| Past the limit | A weak hit that can no longer lock makes him get up at once in a grounded flinch (SmashWiki, every game) | W | LIKELY |
| Other hits | They knock a lying fighter back like a grounded one: normal knockback, the grounded Sakurai angle | W; C | UNSURE |
| Hit after the bound | In Brawl and Smash 4 he is not forced up and keeps every option | W | LIKELY |
| Damage on a lying fighter | No multiplier found (Smash 64 halved it) | W | UNSURE (none found) |
| Jab reset | Melee's reset, a hit that forced a getup, does not exist in Ultimate | W | SURE |

### 1.6 Landing in hitstun

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Tumbling | A tech, a bounce or a knockdown (1.1 to 1.3) | | |
| Not tumbling | He lands. The hitstun he has left carries into the landing animation in place of the normal landing lag, plus 1 frame. A Smash 4 rule that Ultimate kept | W | SURE |

### 1.7 Order of operations

This is the rebuilt vanilla code (R). That walls and ceilings are checked before the floor is my reading of it. Each frame, for a fighter in tumble:

1. **Hitlag frame.** Nothing moves and no tech happens. A shield press made now is recorded.
2. **Move, then find what was touched.** The floor if he is now grounded and touching below. A wall if he is airborne and touching a side. A ceiling if he is airborne and touching above.
3. **Is a tech allowed?** No on launch frames 1 and 2, if the hit or the move bars teching, or if his speed at contact is over the limit (6 for walls and ceilings, about 3 for the floor).
4. **Was there a tech press?** Yes if the latest shield press is under 12 f old and the press before it came 28 f or more earlier. On the floor, also yes if hitstun is over and shield is held.
5. **Tech.** Floor: a roll if |stick x| ≥ 0.2, otherwise a tech in place. Wall: a wall-jump tech if jump is held or stick y ≥ 0.7, otherwise a wall tech. Ceiling: a ceiling tech. His momentum is absorbed.
6. **No tech.** Floor: if he is in hitstun and his speed is 0.8 or more, he bounces (speed ×0.9, hitstun ×0.8); otherwise knockdown. Wall or ceiling: if his speed is 1 or more, he bounces (speed ×0.95, held 2 to 20 f, hitstun ×0.8); otherwise he stops against it.
7. **Knockdown.** A 25-f bound with no actions. Then he lies, and the choices in 1.3 are read every frame until he takes one or the 220-f timer ends.

**In MVP counting (§4.1), as length / `invuln`:** bound 25 / 0; tech in place 26 / 20; tech roll 40 / 20; ceiling tech 26 / 17; neutral getup 29 / 22; getup roll 35 / 14 to 29; getup attack 45 / 20 to 27. Also the lying timer 220, the tech window 12 and the lockout 28.

---

## Part 2. Where docs/MVP.md differs from Ultimate

| § | MVP says | Ultimate does | Conf. |
|---|---|---|---|
| 1.2 | Teching, tech rolls, jab lock, wall and ceiling bounces, getup attack and getup roll wait for M2 | All of them exist (Part 1). This is a known scope cut, and Part 1 has the numbers for M2 | SURE |
| 3.3, 4.2 | `knockdown_frames` 20 ("time lying down"), then GETUP "by itself" | A 25-f bound with no actions. Then he lies until he picks an option. A neutral getup starts by itself only when `down_frame` 220 runs out | SURE |
| 3.3 | `getup_frames` 30. With §4.1 counting he acts on Ultimate frame 31 | The neutral getup acts on frame 30, so `getup_frames` should be 29 | SURE |
| 3.3 note, 10, 12.1 | "the 23 of Ultimate's floor getup", "safe for 23"; `getup_invuln` ships at 30 | Intangible on frames 1–22, so `getup_invuln` should be 22 in MVP counting. The note's 23 is one too many: frame 23 is the first one that can be hit. Its count of 7 hittable frames is right | SURE |
| 4.2, 4.4 | KNOCKDOWN has a single exit, GETUP, and both states fall under "Everything else: no" | A lying fighter chooses: getup attack (attack or special), a roll either way (stick x ≥ 0.2), a neutral getup (stick up or shield), or waiting. The three getups differ in length (1.4) | SURE |
| 4.2, 4.3 | A TUMBLE landing always becomes KNOCKDOWN, with `vx = 0` | A tech comes first (12-f window): in place or a roll. Untechable or no press: if he is in hitstun at 0.8 u/f or more he bounces off the floor and keeps tumbling (speed ×0.9, hitstun ×0.8); otherwise knockdown | SURE (tech); LIKELY (bounce threshold) |
| 4.2, 4.3 | An AIR_DODGE from TUMBLE that lands gets air-dodge landing lag | If it touches the floor, a wall or a ceiling in its first 15 f, it becomes a tech | LIKELY |
| 4.3 | A HITSTUN landing "Stays HITSTUN, on the ground" | He lands, and the hitstun left plus 1 frame is his landing lag. The difference is the +1 | SURE |
| 4.3 | Being pushed out of the platform's side or underside sets `kb_speed = 0`: "No bounces yet" | Tumbling into a wall or ceiling: a tech, or a bounce at 1 u/f or more (speed ×0.95, held 2 to 20 f, hitstun ×0.8), or a stop against it | SURE (values); LIKELY (the branch) |
| 6.3 | No rule for a lying fighter: a downward hit bounces him at ×`ground_bounce`, and a 0 or 180 hit makes him slide in HITSTUN | During the bound, a 0 or 180 hit under 120 KB, or a downward hit that does not tumble, locks him. He stays down with every option kept, at most 2 locks in a row | SURE (limit, options); LIKELY (which hits lock) |
| 8.6, 4.2 | One knockdown and one getup, with no face up or face down | Face up and face down each have their own bound, lying pose, rolls and attack. Roll intangibility differs by side (Mario's back roll: 1–22 face up, 1–24 face down) | SURE |
| 14 (target 9), 10 | "cannot be hit from the frame he starts to get up until he can act"; `test_getup_gives_no_free_hit` | Every getup can be hit at its end: the neutral getup for 7 f, rolls for 6 to 21 f, getup attacks for 18 to 25 f. The MVP does this on purpose (§3.3 note), to drop when the getup options arrive | SURE |
| 10 | `test_tumble_lands_in_knockdown_then_gets_up`: 20 down, 30 getup, safe for 23 | A 25-f bound, then lying for as long as he chooses (220 at most), then a 29-f neutral getup, intangible for 22 | SURE |
| 9 | The CPU never techs | Not a rule difference: it is a choice for the bot | |

**What already matches:** `ground_bounce` ×0.8, for a standing fighter hit downward into the floor (HDR's changelog gives 0.8 as the vanilla ground-bounce knockback multiplier; LIKELY). A fighter who slides off an edge while down falls normally.

**Other docs on this topic:**
- COMBAT §4.5 "Jab lock" says a jab on a downed fighter forces a getup, then says he keeps full options. Ultimate does not force the getup.
- COMBAT §4.5 and smash_ultimate.md §5 still give the window and lockout as 11 and 40. The game's values are 12 and 28 (1.1).

---

## Part 3. Not found

- How far tech rolls and getup rolls travel (it comes from the animation, and no dump I read has it).
- How long the lock animations (`down_damage`) are in Ultimate.
- When a wall tech can act (its motion has no cancel frame).
- The value of `passive_trigger_frame_mul` (assumed 1).
- Whether the 220-f lying timer runs during the 25-f bound.
- Whether the press count starts at 0 or 1: is the window the contact frame plus the 11 before it, or the 12 before it?
- Whether a jump press gets a lying fighter up.
- What decides whether a fighter lands face up or face down.
- The floor's speed limit for a tech, as a game value (only the calculator's 3 was found).
- The lock rules from any source but the calculator, and whether a hit after the bound counts toward the limit of 2.
- Momentum while lying and during getups, and what these parameters do: `passive_ground_damage_speed_mul` 0.1, `damage_speed_down` 5, `damage_speed_landing` 0.5, `damage_fly_reflect_down_speed_mul` 0.2 with `_damage` 70, `passive_wall_xlu_frame` 0, `damage_fly_reflect_xlu_frame` 0.
- Whether a fighter in non-tumble hitstun can tech.
- Two sources could not be reached: the Japanese Smash wiki pages (404) and ultimate-hitboxes.com (no response).

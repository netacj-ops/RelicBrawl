# Defence: corrections to docs/MVP.md (proposal)

Part: **defence**. It owns §2.4 and §6.6. It also owns the shield, shield break, dizzy, roll, spot dodge, air dodge, knockdown, lying and getup rows of §4.2, §4.3 and §4.4, dodge staling, and their fields (§7), tuning entries (§3.3), §8 additions and tests (§10).

**Sources.** Research file 03 (shield and dodges) is the main one. File 05 gives the knockdown and lying rules. Files 01, 02, 06, 07, 09 and melee_hits.md were used where they touch this part. Three SmashWiki pages were read again for this proposal:
- "1v1 multiplier": shields are not affected by the 1v1 ×1.2, and neither are shieldstun or hitlag. SURE. (This settles a point the research left open.)
- "Stun": the shield-break stun counts from when the fighter has got up (at 400 % or more he wakes at once). Going airborne ends it. The end animation is 33 frames. SURE.
- "Shield": since Smash 4, shield pushback does not push a shielding fighter off an edge. SURE. File 06's "edge slip from shield pushback" is the older games' rule.

**Words.** u = Ultimate unit = 2.092 px = 535.552 sub-pixels. Ultimate counts frames from 1; `state_frame` is one less. SURE, LIKELY and UNSURE as in the research files. In §3.3's `src` column this part uses:
- `U`: Ultimate's value (SURE unless the cell says LIKELY).
- `our pick`: Ultimate's value differs per fighter; we chose one inside Ultimate's range. The note says which.
- `unverified`: Ultimate's value is not known. A tunable starting value, listed under "Still unverified".

**Built behaviour.** Shield, dodges, knockdown and getup are all new in the MVP. Nothing in this part changes what is already built, and no existing test changes.

---

## A. The subsections this part owns

### A.1 §2.4: replace the whole subsection with this

### 2.4 Shield and dodge inputs

These are Ultimate's rules (research 03; the stick values are from 01). Stick values are out of 127, after the dead zone: 0.7 of a full push is 89, and 0.66 is 84.

- **Shield** is held, not pressed. It comes up on the first frame you are free and holding Shield (§4.4 lists the states). It stays up at least 3 frames.
- **The dodge flick.** The stick reaches 89 sideways, or 89 down, within 4 frames of leaving neutral on that axis (`x_age` or `y_age` ≤ 4 on the frame it reaches 89). The flick is recorded on that frame. Then it waits like a button press (§4.5): for `buffer` frames, and after that for as long as the stick stays past 89 on that side.
- **Roll** = Shield held while a sideways dodge flick waits. It is a forward roll if the flick points the way you face, a back roll if not. **Spot dodge** = Shield held while a down dodge flick waits. If both wait, the roll wins. Shield and the flick may come in either order.
- **Where they start.** Straight out of IDLE, WALK and CROUCH, with no frame of shield first, and out of SHIELD. RUN gives the shield first (it slides), and the roll or spot dodge can follow from the shield. DASH and RUN_TURN: see **Dash** below.
- **A slower push only tilts the shield.** The bubble moves toward the stick (§6.6). Holding Special or Grab while shielding locks the shield: the stick then only tilts it (no dodge flick, no tap jump).
- **Out of shield.** In SHIELD, and on the frame shieldstun ends, in this order:
  1. Jump and Attack together: the short-hop aerial of §2.3, through JUMPSQUAT.
  2. A roll or spot dodge. The right stick (the Smash key on a keyboard) also does them: sideways = roll, down = spot dodge. The Smash key with no direction = a forward roll.
  3. Up smash: Attack with the up-smash flick of §2.3, or the right stick (Smash key) up. There is no drop.
  4. Any other Attack press: it is used up and nothing happens. (It is the shield grab, which comes in wave 2.)
  5. Jump (the button, or a tap-jump flick when tap jump is on): JUMPSQUAT. No drop lag.
  6. Shield let go (once the 3 frames are over): the 11-frame drop. Jump and up smash cut the drop at any frame. Shield and dodges stay locked until it ends.
- **In shieldstun** nothing comes out, and the bubble's tilt stays where it was. Presses and flicks made during it wait in the buffer and come out on the frame it ends. After 10 blocked hits in a row without the shield going down, a roll or spot dodge cuts the shieldstun at once. That dodge is intangible from its first frame.
- **Dash.** No shield in DASH. Shield held in its first `dash_roll_frames` frames (5: `state_frame` 0 to 4) gives a forward roll in the dash direction. Shield with a back dodge flick gives a back roll while DASH still allows a dash back (§2.3). RUN_TURN ignores Shield alone; Shield with a back dodge flick gives a back roll there too.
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

---

### A.2 §6.6: replace the whole subsection with this

(The title changes, because lying moves in here too.)

### 6.6 Shield, dodges and lying

These are Ultimate's rules: research 03 for shields and dodges, 05 for lying. In the tables, frames are Ultimate's (the first frame is 1); `state_frame` is one less.

**What a shield hit uses.**
- `D` = the hit's damage in tenths, as §6.1 gives it after charge, the short-hop ×0.85 and staling (freshness included), but **without** the 1v1 ×1.2. Shields, shieldstun and hitlag ignore the ×1.2 (SmashWiki, "1v1 multiplier"; SURE).
- `B` = the hitbox's `shield_bonus`: extra shield damage in tenths, 0 when the move has none, may be negative (§3.1).
- `M` = the hitbox's `shieldstun_mul`, ×100, 100 when the move has none (§3.1).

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
shield_hp -= maxi((D + B) * shield_damage, 0)        # 150 * 119 = 17850 of 50000
if shield_hp <= 0: shield break (below)
t    = 725 for a smash, 330 for an aerial, 1000 otherwise
s    = D * shieldstun_factor * t / 10000 * M / 100    # thousandths of a frame
stun = mini((s + 2000) / 1000, 60)
push = mini((s + 3000) * shield_push / 1000, shield_push_max)
side = signi(T.x - A.x)                               # A.facing if they are equal
T.vx      = push * side
A.rebound = -side * (D * shield_rebound / 100 + shield_rebound_add)
```

- `s` keeps the fraction. The shieldstun cuts it: Ultimate's ⌊0.8 × d × t + 2⌋, at most 60. The pushback uses it whole, plus 3, as Ultimate does: (0.8 × d × t + 3) × 0.09 u a frame, at most 1.3 u.
- `t`: the aerial value is for hitboxes of AIR_ATTACK. (Ultimate does not use it for a landing hitbox; none of our moves has one.)
- Both fighters get the shield hitlag (§6.5): each `hitlag` becomes the larger of what it has and the new one. This also holds when the hit breaks the shield.
- T enters SHIELD_STUN with `state_frame` 0 and the `stun` and `vx` above, and `guard_hits = mini(guard_hits + 1, 10)`.
- A hit on a later frame, while T is still in SHIELD_STUN, replaces `stun` and `vx` (unverified).
- **Several shield hits on T in one frame.** Each one takes its shield damage. T keeps the `stun` and `vx` of the hit with the largest shieldstun (the earlier record on a tie). The Sim keeps "the largest shieldstun on each target this frame" in a local variable of `step()`, like the largest knockback (§5). It is not state.
- A blocked hit stales the move, at 0.85 of its slot (§6.1).
- **Shield SDI.** While frozen in that hitlag, T can SDI sideways only. Each nudge is × 66 / 100, and there is no limit on how many (the SDI rule of §6).
- **The attacker's rebound.** On every step A is not frozen, `rebound` moves him (§4.6 C6), in any state, on the ground or in the air. After the move it slows toward 0 (never past it): by `traction * 110 / 100` on the ground (Ultimate's traction × 1.1), and by `shield_rebound_air_brake` in the air (unverified). A real hit on A, a ledge grab or a KO sets it to 0.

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

**Shield break**, from a hit or from holding: `shield_hp = shield_reset`, `kb_speed = 0`, `rebound = 0`, `stun = 0`, `ground = −1`, `vx = 0`, `vy = −shield_break_pop`, enter SHIELD_BREAK. No damage. A `shield_break` event is added, and no `shield_hit` event for that hit. Other records against him on the same frame do nothing (§5). Then comes Ultimate's chain (the chain is SURE; the lengths in step 2 are not):

1. **SHIELD_BREAK**: straight up, then down. Gravity only (the fall speed is capped as usual), no drift, no fast fall, no control, no ledge grab. Intangible on `state_frame` 0 to 299. With `shield_break_pop` 1400 the flight lasts 63 frames. Landing: BREAK_DOWN, `vx = 0`.
2. **BREAK_DOWN**: the 25-frame knockdown (`DOWN_BOUND`), then the stand-up of `break_stand_frames` (31). The knockdown part can be hit; the stand-up is intangible (both unverified). Then DIZZY.
3. **DIZZY**: here `stun` is in **tenths** of a frame. On entry `stun = maxi(dizzy_frames * 10 - percent, 0)`: 400 − % frames, with no minimum. If that is 0 (400 % or more), DIZZY_END at once. On each later step that is not frozen: `stun -= 10`, minus 54 for each of Attack, Special, Jump, Shield and Grab pressed new this frame, minus 30 if either stick axis left neutral or changed side this frame (`x_age == 1 or y_age == 1`). When `stun <= 0`: DIZZY_END, on that step. So at 50.0 % with no mashing, DIZZY lasts 350 frames. A real hit ends DIZZY (HITSTUN). Sliding off an edge ends it (AIR).
4. **DIZZY_END**: 33 frames, no control. It can be hit. Then IDLE.

The shield stays at `shield_reset` (37.5) from the break until DIZZY ends, because nothing regrows in SHIELD_BREAK, BREAK_DOWN and DIZZY. So it is 37.5 when the stun ends, as in Ultimate. At 0 % with no mashing, the chain takes 63 + 56 + 400 + 33 = 552 frames from the break to the first free frame.

**Dodges.** `n` = `dodge_stale` (0 to 5) as it is when the dodge starts. It does not change until the dodge ends.

| Dodge | Frames at n = 0 | Slower per level | Intangible at n = 0 | Intangible at n = 5 |
|---|---|---|---|---|
| ROLL_F | 29 | 6 % | 4 to 15 | 8 to 14 |
| ROLL_B | 34 | 10 % | 5 to 16 | 9 to 14 |
| SPOT_DODGE | 25 | 6 % | 3 to 17 | 6 to 17 |
| AIR_DODGE, neutral (`dodged` 1) | `airdodge_frames` (52) | 0 | 3 to 29 | 6 to 27 |
| AIR_DODGE, with a direction (`dodged` 2) | by direction (below) | 0 | 3 to 21 | 6 to 20 |

```
frames = (base * (100 + rate * n) + 99) / 100      # rounded up: a fully stale forward roll is 38
first  = first0 + (first5 - first0) * n / 5
last   = last0 + (last5 - last0) * n / 5
intangible while first - 1 <= state_frame <= last - 1
```

These are Ultimate's values (Mario's, which are also the cast's usual ones for rolls and the spot dodge). Fully stale they give Ultimate's 38, 51 and 33 frames. Ultimate scales the levels in between evenly; the rounding is ours (unverified).

- **Staling.** Starting a dodge: `dodge_tick = 0`, `dodge_rest = 0`. Leaving a dodge state by any route (`_enter()` does it, so a hit, a landing and a ledge grab all count): `dodge_stale = mini(dodge_stale + 1, 5)`, `dodge_rest = 60`. While `dodge_stale > 0`, on every step that is not frozen (§4.6 C1): `dodge_tick += 1`, and when it reaches 120 it goes back to 0 and `dodge_stale` drops by 1; then, if `dodge_rest > 0`, it counts down, and when it reaches 0 `dodge_stale` drops by 1 (never below 0). (Ultimate: one level back every 120 frames counted from the start of the last dodge, and one more 60 frames after that dodge ended.) Ledge rolls do not count. Every dodge is shorter than 120 frames, so the level cannot change during one.
- **Rolls.** `m = frames * 2 / 3` (19 for a fresh forward roll). While `state_frame < m`: `vx = dir * (roll_distance * 256 * (state_frame + 1) / m - roll_distance * 256 * state_frame / m)`. Then `vx = 0`. So the roll covers exactly `roll_distance`, evenly, in its first two thirds (the real curve is unverified). ROLL_F: `dir` is the facing at the start, and the facing turns around when it ends. ROLL_B: `dir = −facing`. A roll stops at an edge.
- **Spot dodge.** From its frame 21 (`state_frame` 20; when stale, `(20 * (100 + 6 * n) + 99) / 100`), an Attack or Smash press starts a ground attack by the rules of §2.3, except `dash_attack`. That ends the dodge.
- **Out of shieldstun** (after 10 blocked hits): the roll or spot dodge also sets `invuln = first − 1`, so it is intangible from its first frame.
- **Neutral air dodge.** Keeps `vx` and `vy`. Normal gravity, no drift, no fast fall, no ledge grab. Landing lag `airdodge_land_lag`.
- **Air dodge with a direction.**
  - Direction: `kb_angle = Fixed.iangle(_sx, -_sy)`, any whole degree.
  - Length. `el` is the angle above (+) or below (−) the horizontal: `kb_angle` up to 90, `180 − kb_angle` up to 270, `kb_angle − 360` above 270. Then:
    ```
    el >= 0:  frames = airdodge_dir_frames + (airdodge_up_frames - airdodge_dir_frames) * el / 90
    el < 0:   frames = airdodge_dir_frames + (airdodge_down_frames - airdodge_dir_frames) * (-el) / 90
    ```
    That gives 86 sideways, 100 at 45° up, 115 straight up, 79 at 45° down and 71 straight down. (Ultimate measures 102 and 77 at the diagonals. That it blends is LIKELY; the shape of its blend is unverified.)
  - At the start: `vx = 0`, `vy = 0`, `fast_fall = 0`, `boost = 0`, `kb_speed = 0`.
  - `state_frame` 0 to 3, the pull, a short move the opposite way: `p = airdodge_pull * 256`, `q = p * (state_frame + 1) / 4 - p * state_frame / 4`, `vx = -q * icos(kb_angle) / 10000`, `vy = q * isin(kb_angle) / 10000`.
  - `state_frame` 4: `vx = 0`, `vy = 0`, `kb_speed = airdodge_speed * (15 - n) / 15`. The launch step moves him along `kb_angle` (§4.6 C5). After each move, in place of `launch_decay` (§4.6 C7): `kb_speed -= airdodge_brake * (15 - n) / 15`, and if that leaves it under `airdodge_end_speed * (15 - n) / 15`, `kb_speed = 0`. Fresh, the slide moves 2249, 2009, 1769, 1529, 1289, 1049 and 809 sub-pixels, then stops: 10 703 sub-pixels in all, Ultimate's 20 u. Fully stale it is ×2/3 of that, at 2.8 u a frame, as in Ultimate.
  - No gravity while `state_frame < 4` or `kb_speed > 0`. After that, normal gravity from a standstill, no drift, no fast fall, until the dodge ends.
  - It can grab a ledge from `state_frame` 23 to its end.
  - Landing lag: `airdodge_dir_land_lag + (airdodge_dir_land_lag_max - airdodge_dir_land_lag) * (frames - state_frame) / frames`. That is 20 when landing at once and 10 at the end (the blend is unverified).
  - The waveland. On landing, before `kb_speed` is cleared: `vx = clampi((vx + kb_speed * icos(kb_angle) / 10000) * 85 / 100, -1071, 1071)` (Ultimate: × 0.85, at most 2.0 u a frame). Then traction slows it, and it stops at the edge.

**Lying** (KNOCKDOWN and DOWN_DAMAGE). This is Ultimate's missed tech (research 05). Teching and the getup options are wave 2.
- **Landing in TUMBLE** with no floor bounce (§6.3): KNOCKDOWN, `vx = 0`, `stun = down_frames` (the down timer), `locks = 0`. The first 25 frames (`DOWN_BOUND`) are the bound; after them he lies.
- **KNOCKDOWN**, on every step that is not frozen: `stun -= 1`; at 0 or less, GETUP on this step. So he gets up by himself after `down_frames` (220) frames. He can be hit the whole time.
- **A real hit on a lying fighter** is first worked out as on a standing fighter (§6.2, §6.3, with `ground >= 0`). Then:
  1. World angle 0 or 180, and KB 120 000 or more: the angle becomes 32 (148 if it was 180), and it is a normal hit: he is launched.
  2. Otherwise, if the hit **locks** and `locks < 2`. It locks when its world angle is 0 or 180, or from 230 to 310 with a hitstun under `tumble_frames`. Then: DOWN_DAMAGE, `state_frame` 0, `locks += 1`. Damage, hitlag and the event are as for any hit. `stun` (the down timer) is **not** changed. The launch keeps only its sideways part: `c = kb_speed * icos(kb_angle) / 10000`, `kb_speed = absi(c)`, `kb_angle = 0 if c >= 0 else 180`. He stays on the ground. No DI.
  3. Otherwise it is a normal hit (§5). A flat weak hit after two locks gives a slide in HITSTUN: he is up at once, flinching.
- **DOWN_DAMAGE** lasts `lock_frames` (unverified). The down timer counts in it too: `stun = maxi(stun - 1, 0)` on every step that is not frozen. At its end: GETUP if `stun` is 0, otherwise KNOCKDOWN with `state_frame = 25` (lying, so every wave-2 option is open). Sliding off an edge in it gives TUMBLE with `stun = 0`.
- **GETUP** lasts `getup_frames` (29). Intangible on `state_frame` 0 to `getup_invuln` − 1 (0 to 21). Its last 7 frames can be hit, as in Ultimate. Then IDLE.
- Sources and confidence: the 25-frame bound and the 220-frame timer are SURE (whether the 220 frames include the bound is unverified). Which hits lock is LIKELY (SSBU-Calculator and SmashWiki). The sources describe locks during the bound; that a hit while lying locks too is our reading (unverified). The limit of two locks is SURE. No forced getup after a lock is SURE. The getup's 29 frames and 22 intangible frames are SURE.

---

## B. Additions to shared parts (lists for the editor to merge)

### B.1 §3.3 tuning entries

**Legend line** (replaces "Source: E = … I = invented starting value."; boxes-data and the other parts may add to it): Source: E = today's constant in `core/fighter.gd` or `core/stage.gd`. U = Ultimate's value (U (LIKELY) when the research is only LIKELY). our pick = Ultimate's value differs per fighter; we chose one inside the sword fighters' range (the notes say which). unverified = Ultimate's value is not known; a starting value to tune, listed under "Still unverified".

**Rows.** These replace the Shield, Dodge and Knockdown rows (`shield_max` to `getup_invuln`), in this order. This part takes 5 entries out (`dizzy_min`, `roll_speed`, `airdodge_invuln`, `airdodge_dir_invuln`, `knockdown_frames`) and adds 17, so the count rises by 12 (64 → 76 before the other parts' changes). The editor updates "All 64 entries", §8.4 ("the 64 keys") and `test_tuning_file_has_every_key_once`.

| group | key | default | min | max | step | unit | label | src |
|---|---|---|---|---|---|---|---|---|
| Shield | shield_max | 50000 | 10000 | 150000 | 1000 | hp | Shield strength | U |
| Shield | shield_drain | 150 | 0 | 1000 | 10 | hp | Shield lost per frame held | U |
| Shield | shield_regen | 80 | 0 | 1000 | 10 | hp | Shield regained per frame | U |
| Shield | shield_regen_delay | 10 | 0 | 60 | 1 | frames | Wait after the shield goes down before it regrows | U (LIKELY) |
| Shield | shield_damage | 119 | 0 | 400 | 1 | x100 | Damage attacks do to a shield | U |
| Shield | shield_reset | 37500 | 1000 | 150000 | 500 | hp | Shield strength after a break | U |
| Shield | shield_size | 25 | 5 | 60 | 1 | px | Shield bubble radius when full | our pick |
| Shield | shield_tilt | 8 | 0 | 30 | 1 | px | How far the stick moves the shield bubble | unverified |
| Shield | shieldstun_factor | 800 | 0 | 2000 | 50 | x1000 | Shieldstun per % of damage | U |
| Shield | shield_push | 48 | 0 | 200 | 1 | subpx | Pushback per frame of shieldstun | U |
| Shield | shield_push_max | 696 | 0 | 2000 | 8 | subpx | Largest pushback | U |
| Shield | shield_rebound | 214 | 0 | 1000 | 2 | subpx | Attacker's pushback per 10 % blocked | U |
| Shield | shield_rebound_add | 13 | 0 | 200 | 1 | subpx | Attacker's pushback, fixed part | U |
| Shield | shield_rebound_air_brake | 27 | 0 | 200 | 1 | subpx | How fast the attacker's pushback slows in the air | unverified |
| Shield | shield_break_pop | 1400 | 300 | 3000 | 8 | subpx | How high a shield break throws you | our pick |
| Shield | break_stand_frames | 31 | 1 | 120 | 1 | frames | Standing up after a shield break, before the dizziness | unverified |
| Shield | dizzy_frames | 400 | 30 | 600 | 10 | frames | Stun after a shield break (minus your %) | U |
| Dodge | dash_roll_frames | 5 | 0 | 10 | 1 | frames | Shield this early in a dash gives a forward roll | U (LIKELY) |
| Dodge | roll_distance | 66 | 20 | 150 | 1 | px | How far a roll goes | our pick |
| Dodge | airdodge_frames | 52 | 20 | 119 | 1 | frames | Air dodge length (no direction) | U |
| Dodge | airdodge_dir_frames | 86 | 20 | 119 | 1 | frames | Air dodge length, sideways | U |
| Dodge | airdodge_up_frames | 115 | 20 | 119 | 1 | frames | Air dodge length, straight up | U |
| Dodge | airdodge_down_frames | 71 | 20 | 119 | 1 | frames | Air dodge length, straight down | U |
| Dodge | airdodge_speed | 2249 | 0 | 5000 | 8 | subpx | Air dodge with a direction: start speed | U |
| Dodge | airdodge_brake | 240 | 8 | 1000 | 8 | subpx | Air dodge with a direction: slowdown per frame | unverified |
| Dodge | airdodge_end_speed | 696 | 0 | 2500 | 8 | subpx | Air dodge with a direction: it stops below this speed | U |
| Dodge | airdodge_pull | 2 | 0 | 20 | 1 | px | Air dodge with a direction: the short pull the other way first | unverified |
| Dodge | airdodge_land_lag | 10 | 2 | 40 | 1 | frames | Landing lag after an air dodge (no direction) | U |
| Dodge | airdodge_dir_land_lag | 10 | 2 | 40 | 1 | frames | Landing lag after an air dodge with a direction, landing at its end | U |
| Dodge | airdodge_dir_land_lag_max | 20 | 2 | 40 | 1 | frames | Landing lag after an air dodge with a direction, landing at once | U |
| Knockdown | down_frames | 220 | 25 | 600 | 5 | frames | Lying down before getting up by itself | U |
| Knockdown | lock_frames | 20 | 1 | 60 | 1 | frames | Hit while down: how long the bounce on the floor lasts | unverified |
| Knockdown | getup_frames | 29 | 10 | 90 | 1 | frames | Getup length | U |
| Knockdown | getup_invuln | 22 | 0 | 90 | 1 | frames | Getup safe frames | U |

**Notes.** Take out the three notes about the air dodge lengths, `airdodge_speed` 762 and `getup_invuln` 30. Put these in:
- `shield_size` 25 px is Marth's 11.9 u. The cast's median is 11.55 u (24 px) and Mario's is 9.7 u (20 px). The bubble shrinks to 15 % of it as the shield empties (§6.6).
- `shield_tilt` 8 px: Ultimate moves the bubble toward a slowly tilted stick. How far is not known.
- `shield_rebound` 214 = 0.04 u per % × 10 % × 535.552 sub-pixels; `shield_rebound_add` 13 = 0.025 u. On the ground the rebound slows by the attacker's traction × 1.1, a constant. `shield_rebound_air_brake` 27 is Ultimate's 0.05 u, from a parameter whose use is not known.
- `shield_regen_delay` 10 is LIKELY: a parameter and a mod's copy of the game's code agree.
- `shield_break_pop` 1400 throws a fighter 78.7 px (37.6 u) up with our gravity, in a 63-frame flight. Ultimate sets a height per fighter: 33 to 58 u for most, 40 u in the middle, Mario 44.1 u. How Ultimate turns the height into a speed is not known.
- `break_stand_frames` 31: the stand-up between the knockdown and the dizziness. The research has its length and its intangibility as UNSURE.
- `dash_roll_frames` 5 is Ultimate's `dash_escape_frame`. Whether the window is dash frames 1 to 5 or 1 to 4 is not checked.
- `roll_distance` 66 px = 31.6 u, the middle of the cast (Mario: 67 px forward, 64 back).
- The air dodge lengths are Mario's. Our gravity and fall speed are Mario's, and Ultimate sets each fighter's lengths so that everyone falls about the same distance. They stop at 119 so that dodge staling cannot change during a dodge (§6.6).
- `airdodge_speed` 2249 = 4.2 u and `airdodge_end_speed` 696 = 1.3 u are Ultimate's. `airdodge_brake` 240 is ours, chosen so the slide is 10 703 sub-pixels, Ultimate's 20 u. `airdodge_pull` 2 px is a guess at the size of the pull.
- `airdodge_dir_land_lag` 10 and `airdodge_dir_land_lag_max` 20 are Ultimate's two ends. The straight line between them (§6.6) is ours.
- `down_frames` 220 is Ultimate's `down_frame`. Wave 1 has no getup options, so a fighter who lands in TUMBLE lies the whole 220 frames and can be hit all that time. This is the lever if that plays badly.
- `getup_frames` 29 and `getup_invuln` 22 are Ultimate's neutral getup: he acts on its frame 30, and frames 23 to 29 can be hit.
- `lock_frames` 20: the length of Ultimate's bounce on the floor after a lock was not found.

In the note "The first numbers to reach for": `knockdown_frames` (lying down too long) becomes `down_frames` (lying down too long).

**Hard limits** (add): `down_frames`, `lock_frames`, `airdodge_frames`, `airdodge_dir_frames`, `airdodge_up_frames` and `airdodge_down_frames` are 1 or more. The last sentence becomes: "The sim divides by `charge_max`, `weight + 100`, `shield_max` (the bubble, §6.6) and the length of an air dodge with a direction (made from `airdodge_dir_frames`, `airdodge_up_frames` and `airdodge_down_frames`, so never under the smallest of them), and by no other tunable."

**Not tunable** (replace "the shieldstun factors 0.725 and 0.33; roll and spot dodge frames; shield minimum 3 and drop 11"): the shieldstun factors 0.725 and 0.33 and its cap of 60; the attacker's ground brake × 1.1; roll and spot dodge frames, every dodge's intangible frames, the spot dodge's attack frame and the dodge staling numbers; shield minimum 3, drop 11, and the 10 blocked hits that open the shieldstun cancel; the bubble's height (20 px); the shield-break flight's 300 intangible frames, the 25-frame knockdown, the 33-frame wake-up and the dizzy mash values; the directional air dodge's 4 pull frames, its ledge grab from frame 24 and the waveland's × 0.85 and 2.0 u cap; the lock limit of 2 and the 120 KB and 32° rule.

**Still unverified** (lines for the shared subsection):
- `shield_tilt` 8 px: how far a tilted shield moves.
- `shield_rebound_air_brake` 27: whether and how the attacker's rebound works in the air.
- `break_stand_frames` 31; whether that stand-up is intangible; whether the 25-frame knockdown after a break can be hit.
- `shield_break_pop`: how Ultimate turns the break height into a start speed; whether the flight can grab a ledge (we say no).
- `airdodge_brake` 240 (made to fit the 20 u) and `airdodge_pull` 2 px; whether a directional air dodge stops dead after its slide.
- The directional air dodge's length and landing lag between the measured directions (straight lines, §6.6).
- Whether a neutral air dodge can drift.
- `dash_roll_frames` 5: dash frames 1 to 5, or 1 to 4.
- The speed curve inside a roll (we move evenly in its first two thirds).
- The rounding of stale dodge lengths, of stale intangible frames and of the stale spot dodge's attack frame.
- `lock_frames` 20; whether a hit while lying (after the bound) can lock; whether the 220-frame timer includes the bound.
- No shield drain during shieldstun; a later shield hit replacing the shieldstun.
- The bubble tested before the body, hitbox by hitbox (Melee's order; Ultimate's code not seen).
- Which presses count for dizzy mashing (we count Attack, Special, Jump, Shield, Grab and a new stick push).

### B.2 §4.2 states

The list after `OUT` (other parts may add more): `ATTACK, AIR_ATTACK, SHIELD, SHIELD_STUN, SHIELD_DROP, SHIELD_BREAK, BREAK_DOWN, DIZZY, DIZZY_END, ROLL_F, ROLL_B, SPOT_DODGE, AIR_DODGE, HITSTUN, TUMBLE, KNOCKDOWN, DOWN_DAMAGE, GETUP`. New from this part: BREAK_DOWN, DIZZY_END, DOWN_DAMAGE.

These rows replace the rows from SHIELD to SPOT_DODGE, the AIR_DODGE row and the KNOCKDOWN and GETUP rows:

| State | Entered | Lasts | Leaves to | Safe frames |
|---|---|---|---|---|
| SHIELD | Shield held where §2.4 and §4.4 allow it; after SHIELD_STUN | While held, at least 3 frames | SHIELD_DROP on release. JUMPSQUAT, ROLL_F, ROLL_B, SPOT_DODGE or `usmash` (§2.4). SHIELD_BREAK at 0 HP. SHIELD_STUN when a hit lands on the bubble | none: the bubble blocks, but a hit that misses it can still hit the body |
| SHIELD_STUN | A hit on the bubble | `stun` frames (§6.6) | SHIELD with `state_frame` set to 3, acting on that same step (§2.4). A roll or spot dodge at once when `guard_hits` is 10 | as SHIELD |
| SHIELD_DROP | Shield let go in SHIELD | 11 | IDLE. JUMPSQUAT or `usmash` at any frame (§2.4) | none |
| SHIELD_BREAK | Shield HP reaches 0 | Until landing | BREAK_DOWN. No control, no ledge grab | 0 to 299 (the whole flight) |
| BREAK_DOWN | Landing in SHIELD_BREAK | 25 + `break_stand_frames` | DIZZY (DIZZY_END at 400 % or more) | 25 to its end |
| DIZZY | After BREAK_DOWN | 400 − % frames, less when mashing (§6.6) | DIZZY_END. A real hit ends it. AIR if it slides off an edge | none |
| DIZZY_END | After DIZZY | 33 | IDLE | none |
| ROLL_F | §2.4 | 29 (up to 38 when stale, §6.6) | IDLE, **facing turned around** | 3 to 14 (§6.6 when stale or out of shieldstun) |
| ROLL_B | §2.4 | 34 (up to 51) | IDLE | 4 to 15 (as above) |
| SPOT_DODGE | §2.4 | 25 (up to 33) | IDLE. A ground attack from `state_frame` 20 (§6.6) | 2 to 16 (as above) |
| AIR_DODGE | Shield through the buffer in AIR, in AIR_ATTACK from `iasa`, or in TUMBLE once hitstun is over or cancelled, if `dodged` is 0. Sets `dodged` to 1 (no direction) or 2 (with a direction) | `airdodge_frames` (1); 71 to 115 by direction (2) (§6.6) | AIR (never helpless). LANDING on landing. With a direction, a ledge grab from `state_frame` 23 | 2 to 28 (1); 2 to 20 (2); §6.6 when stale |
| KNOCKDOWN | Landing in TUMBLE with no floor bounce | `down_frames` (220), counted in `stun`. The first 25 are the bound | GETUP by itself. DOWN_DAMAGE on a locking hit; HITSTUN or TUMBLE on any other hit (§6.6). AIR if it slides off an edge | none |
| DOWN_DAMAGE | A locking hit in KNOCKDOWN or DOWN_DAMAGE (§6.6) | `lock_frames` | KNOCKDOWN at `state_frame` 25, or GETUP if the down timer is out. TUMBLE (`stun` 0) if it slides off an edge | none |
| GETUP | From KNOCKDOWN or DOWN_DAMAGE | `getup_frames` (29) | IDLE | 0 to `getup_invuln` − 1 (0 to 21) |

The line under the table becomes: "Roll, spot dodge, air dodge, shield, shield-break and lying frames are Ultimate's (research 03 and 05). The safe frames above are for a fresh dodge; §6.6 gives them for stale ones. Name the new roll constants `DODGE_ROLL_F_FRAMES` and so on: `ROLL_FRAMES` already means the ledge roll."

### B.3 §4.3

**Movement rows.** These replace the SHIELD, SHIELD_STUN, "SHIELD_DROP, SPOT_DODGE, DIZZY, KNOCKDOWN, GETUP", SHIELD_BREAK, "ROLL_F, ROLL_B" and both AIR_DODGE rows:

| State | Movement |
|---|---|
| SHIELD | `vx` slows by traction. Shield HP drops by `shield_drain`. The bubble follows the stick (§6.6). Stops at an edge |
| SHIELD_STUN | `vx` starts at the pushback (§6.6) and slows by traction. The bubble stays where it was. Stops at an edge: in Ultimate the pushback never pushes a shield off |
| SHIELD_DROP, SPOT_DODGE | `vx` slows by traction. Stops at an edge |
| BREAK_DOWN, DIZZY, DIZZY_END, KNOCKDOWN, GETUP | `vx` slows by traction. Sliding off an edge = AIR (the state ends) |
| DOWN_DAMAGE | `vx` slows by traction; the lock's sideways launch (§6.6) moves him on top. Sliding off an edge = TUMBLE with `stun` 0 |
| SHIELD_BREAK | At the break: `vx = 0`, `vy = −shield_break_pop`, off the ground. Then gravity only, with the fall speed capped as usual: no drift, no fast fall |
| ROLL_F, ROLL_B | `vx` covers `roll_distance` in the first two thirds of the roll, then 0 (§6.6). Stops at an edge |
| AIR_DODGE, no direction | Keeps its speed. Normal gravity. No drift, no fast fall |
| AIR_DODGE, with a direction (`dodged` 2) | The pull, then the slide along `kb_angle`, then a fall from a standstill (§6.6). `kb_angle` is any whole degree (`Fixed.iangle`). No gravity while `state_frame < 4` or `kb_speed > 0`. No drift, no fast fall |

New line under the table: **Stops at an edge**: if this step's ground move would take him past the end of the surface, `x` is set to the end and `vx = 0`. He stays on the ground. (Movement-ledge may define this once for every state that stops.)

**Landing rows** (replace AIR_DODGE, TUMBLE and SHIELD_BREAK):

| Landing in | Result |
|---|---|
| AIR_DODGE | LANDING. `land_lag` = `airdodge_land_lag` (`dodged` 1) or the blend of §6.6 (`dodged` 2). With a direction, the waveland sets `vx` first (§6.6) |
| TUMBLE | A floor bounce if §6.3 gives one. Otherwise KNOCKDOWN: `vx = 0`, `stun = down_frames`, `locks = 0` |
| SHIELD_BREAK | BREAK_DOWN, `vx = 0` |

**Other rules:**
- "Sliding off in any other ground state gives AIR … Only a roll stops at the edge." becomes: "Sliding off in any other ground state gives AIR, as today. These stop at the edge instead: SHIELD, SHIELD_STUN, SHIELD_DROP, ROLL_F, ROLL_B, SPOT_DODGE (and the states movement-ledge lists). DOWN_DAMAGE gives TUMBLE with `stun` 0."
- The ledge grab test also passes for `state == AIR_DODGE and dodged == 2 and state_frame >= 23`.
- "A ledge grab sets `kb_speed = 0` and `dodged = 0`" gains "and `rebound = 0`". "A shield break sets `kb_speed = 0`" gains "and `rebound = 0`".
- "`intangible()` also returns true for the safe frames in §4.2" becomes "… for the safe frames of §4.2 and §6.6 (stale dodges, the shield-break flight, BREAK_DOWN's stand-up), and while `invuln > 0`, as today".

### B.4 §4.4

The table, whole (only the Shield and Dodge columns and the new rows are this part's; the Attack and Jump cells are today's):

| State | Attack | Shield | Dodge | Jump |
|---|---|---|---|---|
| IDLE, WALK, CROUCH | yes | yes | roll, spot dodge (§2.4) | yes |
| RUN_TURN | yes | no | back roll (§2.4) | yes |
| RUN | yes (tilts up and down, dash attack, smashes) | yes | from the shield | yes |
| DASH | yes (same as RUN) | no | forward roll in its first `dash_roll_frames` frames; back roll while a dash back is allowed (§2.4) | yes |
| JUMPSQUAT | a press waits and becomes a short-hop aerial | no | no | |
| AIR, TUMBLE after hitstun | aerials | | air dodge, once | if a jump is left |
| ATTACK, AIR_ATTACK | the next jab; anything from `iasa` | from `iasa` | from `iasa` | from `iasa` |
| SHIELD | `usmash` only; other presses are used up (§2.4) | | roll, spot dodge | yes |
| SHIELD_STUN | waits | | waits; at once after 10 blocked hits | waits |
| SHIELD_DROP | `usmash` only | no | no | yes |
| SPOT_DODGE | a ground attack from `state_frame` 20, not `dash_attack` | no | no | no |
| DIZZY | no; presses and stick pushes shorten it | no | no | no |
| LEDGE_HANG | no (ledge attack is later) | roll (exists) | | yes (exists) |
| Everything else | no | no | no | no |

The order line is the controls part's. This part needs: Jump and Attack together first; then a dodge (Shield with a waiting dodge flick); then Smash or Attack; then Jump; then a plain Shield (Ultimate's ground order, research 01).

### B.5 §4.6

- C1 gains: "Dodge staling recovers (§6.6)."
- C2 becomes: "Shield regrowth, its wait and `guard_hits` (§6.6, the block under 'Holding and regrowth')."
- C6, air physics, line 1: "No gravity at all in AIR_DODGE with `dodged == 2` while `state_frame < 4` or `kb_speed > 0`."
- C6, air physics, line 3: "`x += vx + ldx + rebound`, `y += vy - ldy`."
- C6, ground physics: "`x += vx + ldx + rebound`, then the edge test (§4.3 says which states stop at the edge and what leaving it does)."
- C7 becomes: "`kb_speed = max(kb_speed - launch_decay, 0)`; in AIR_DODGE with `dodged == 2`, the brake of §6.6 instead. Then `rebound` moves toward 0, never past it: by `traction * 110 / 100` when `ground >= 0`, by `shield_rebound_air_brake` when not. Once per step, after moving, also on the step of a landing."

### B.6 §5

- Step 4, "Take A's hitboxes … At most one per pair per frame." becomes: "Take A's hitboxes that are out on A's `state_frame`, lowest id first. If T is in SHIELD or SHIELD_STUN, test each one against T's bubble first (`T.shield_circle()`: they touch when the distance between the centres is at most the sum of the radii, worked out squared in plain `int`), then against T's hurtbox. The first hitbox that touches either is the record, marked **shield** if it touched the bubble. At most one per pair per frame."
- Step 5, the "Shield" bullet becomes: "**Shield:** a record marked shield, on a T who is still in SHIELD or SHIELD_STUN, lands on the shield (§6.6). Every other record is a real hit, also on a shielding T (a shield poke). SHIELD_DROP does not block. Two shield records on one T in one frame: each takes its shield damage, and T keeps the `stun` and `vx` of the one with the larger shieldstun (the earlier record on a tie). The Sim keeps 'the largest shieldstun on each target this frame' in a local variable of `step()`. It is not state."
- Step 5, real hit, item 4: "T's attack, charge, shield, dodge, dizziness or ledge hold ends." Add: "A hit on T in KNOCKDOWN or DOWN_DAMAGE goes through §6.6 (lying) first: a lock keeps him on the floor instead."
- Step 5, real hit, item 5: add `rebound = 0` to the list.
- Overlap test: add "Bubble against hitbox: `dx × dx + dy × dy <= (R + Rb) × (R + Rb)`, with the bubble's centre and radius `Rb` from `shield_circle()`."

### B.7 §6.8 Example 3 (replace it)

**Example 3: a smash on a full shield.** A smash hit with D = 150 (its damage after charge, freshness and staling; a shield ignores the 1v1 ×1.2). Shield damage 150 × 119 = 17 850, so **32 150** HP left (before drain). `s = 150 × 800 × 725 / 10 000` = 8 700. Shieldstun `(8 700 + 2 000) / 1 000` = **10**. Hitlag `15 750 × 67 / 100 = 10 552`, so **10**. Pushback `(8 700 + 3 000) × 48 / 1 000` = **561**. The attacker's rebound `150 × 214 / 100 + 13` = **334**, slowing by 60 a frame on the ground.

(If the hits part keeps 150 as the forward smash's damage after freshness, the first sentence can stay "the same forward smash on a full shield".)

### B.8 §7 fields

Append after `land_lag`, in this order:

| Field | Start | Holds |
|---|---|---|
| `guard_hits` | 0 | Hits blocked in a row since the shield last went down, 0 to 10 (§6.6) |
| `shield_wait` | 0 | Frames left before the shield starts to regrow |
| `rebound` | 0 | The attacker's shield pushback, sub-pixels per frame, signed. It moves him in any state until it is 0 |
| `tilt_x` | 0 | The bubble's offset from the body's middle, sub-pixels |
| `tilt_y` | 0 | |
| `dodge_stale` | 0 | Dodge staling level, 0 to 5 |
| `dodge_tick` | 0 | Frames since the last dodge started, 0 to 119. Counts only while `dodge_stale > 0` |
| `dodge_rest` | 0 | Frames left until the rest after a dodge takes one more level off |
| `locks` | 0 | Locks since this knockdown began, 0 to 2 |

The `stun` row becomes: "Frames left of hitstun (HITSTUN, TUMBLE) or shieldstun (SHIELD_STUN). In DIZZY, tenths of a frame left. In KNOCKDOWN and DOWN_DAMAGE, frames left on the down timer."

The bullet "`spawn()` resets all 11" becomes "all 20" (plus the other parts' fields). Add `tilt_x`, `tilt_y`, `locks` and `guard_hits` to the bullet about fields that may hold an old value: each is set before it is read (on each SHIELD step, on entering KNOCKDOWN, and in C2).

### B.9 §8

**§8.1 `Fighter`**, add:

| Name | Type | Meaning |
|---|---|---|
| `shield_circle()` | Vector3i | The bubble: centre x, centre y and radius in sub-pixels, world space (§6.6). Hit resolution uses this same function. Meaningful while `shielding()` |
| `guard_hits`, `rebound`, `tilt_x`, `tilt_y`, `dodge_stale`, `locks` | int | §7 |

Change `intangible()` to "Exists; now also true in the safe frames of §4.2 and §6.6", and `State` to "Old values unchanged; the new ones after `OUT` (§4.2)".

**§8.2 events**: for a `shield_hit`, `x` and `y` are the hitbox centre moved halfway toward the bubble's centre (a hint for the view).

**§8.5**, add to `Fixed` and change in `Combat`:

```gdscript
static func iangle(x: int, y: int) -> int     # Fixed. y up. 0 to 359 (below)

static func shieldstun(damage: int, kind: int, mul: int, t: Tuning) -> int    # now with mul and the cap of 60
static func shield_push(damage: int, kind: int, mul: int, t: Tuning) -> int
static func shield_rebound(damage: int, t: Tuning) -> int
static func dodge_frames(base: int, rate: int, stale: int) -> int
```

`iangle(x, y)` is the whole degree `a`, 0 to 359, for which `x * icos(a) + y * isin(a)` is largest. On a tie it takes the one with the smaller `absi(isin(a))`, then the smaller `a`. (0, 0) gives 0. It loops over the table; no other maths. It mirrors exactly: `iangle(-x, y) == posmod(180 - iangle(x, y), 360)` and `iangle(x, -y) == posmod(-iangle(x, y), 360)`, checked in a model on a grid of step 3 with no failure.

**§8.6 rows** (replace SHIELD_BREAK, DIZZY, KNOCKDOWN, GETUP; add the new states). `knockdown`, `getup` and `shield_break` are already in `shared_anims`:

| State | Animation | Note |
|---|---|---|
| SHIELD_BREAK | `shield_break` | |
| BREAK_DOWN | `knockdown`, then `getup` | `knockdown` over its first 25 frames, held on its last frame; `getup` spread over the `break_stand_frames` after |
| DIZZY | `dizzy` | Looped |
| DIZZY_END | `dizzy` | Played on. A wake-up animation is wanted later |
| KNOCKDOWN | `knockdown` | Over the 25-frame bound, then held on its last frame while he lies |
| DOWN_DAMAGE | `knockdown` | Its last frame, with the 1 px hit shake |
| GETUP | `getup` | Its frames spread over `getup_frames` |

### B.10 §10 tests

All with `Tuning.new()` and the fixture moveset. A = attacker (player 0), T = defender (player 1), two fighters on the main platform, facing each other about 20 px apart, unless said.

**test_defence.gd** (replaces its 9 rows):

| Test | Setup | Proves (exact) |
|---|---|---|
| `test_shield_blocks_and_takes_shield_damage` | T holds Shield from 10 frames before; A's `ftilt` reaches him | On the frame of the `shield_hit` event: T's `percent` is 0. T's `shield_hp` fell by the event's `damage × 119 + 150` (the hit and that frame's drain). Both fighters' `hitlag` = `Combat.hitlag(damage, hitbox hitlag, true, t)`. T is in SHIELD_STUN with `stun == Combat.shieldstun(damage, TILT, 100, t)` and `guard_hits == 1` |
| `test_shieldstun_then_shield_drop_takes_11_frames` | As above; T lets go of Shield during the shieldstun | After the freeze T stays in SHIELD_STUN for exactly `stun` steps. The next step shows SHIELD_DROP, which shows `state_frame` 0 to 10, then IDLE |
| `test_shield_drains_and_regrows` | (a) T holds Shield from full, untouched. (b) T at `shield_hp` 40000 lets go. (c) T blocks one hit | (a) SHIELD shows `state_frame` 0 to 332, and the next step is SHIELD_BREAK. (b) `shield_hp` stays 40000 on the steps that show SHIELD_DROP's `state_frame` 0 to 9, is 40080 on its `state_frame` 10, then rises 80 a step and never passes 50000. (c) During the shieldstun `shield_hp` does not change |
| `test_shield_breaks_into_dizzy` | T at 50.0 % holds Shield with `shield_hp` 1000; A's `ftilt` breaks it | A `shield_break` event and no `shield_hit`; T's % unchanged. SHIELD_BREAK shows `state_frame` 0 to 62, `intangible()` on all of them. BREAK_DOWN shows 0 to 55: `intangible()` false on 0 to 24, true on 25 to 55. DIZZY shows 0 to 349 with no input. DIZZY_END shows 0 to 32. Then IDLE. `shield_hp` is 37500 from the break to the last DIZZY frame |
| `test_mashing_shortens_dizziness` | T dizzy at 0.0 % | No input: DIZZY shows `state_frame` 0 to 399. Attack pressed on its odd `state_frame`s and let go on the even ones: 0 to 108. The stick swapped between full left and full right every step: 0 to 99. At 400.0 %: no DIZZY frame (BREAK_DOWN goes on to DIZZY_END) |
| `test_rolls_take_ultimates_frames` | A fresh fighter in IDLE, 100 px from both edges; Shield and a sideways flick | ROLL_F shows `state_frame` 0 to 28, then IDLE facing the other way; `intangible()` exactly on 3 to 14; `x` moves exactly 16 896 (66 px) over `state_frame` 0 to 18 and not after. ROLL_B: 0 to 33, safe on 4 to 15, 16 896 back over 0 to 21. A forward roll started 30 px from an edge ends with `x` on the edge, on the ground |
| `test_spot_dodge_takes_ultimates_frames` | Shield and a down flick, the stick back to neutral; Attack pressed on `state_frame` 15 | SPOT_DODGE shows `state_frame` 0 to 19, then `jab1` on the next step; safe on 2 to 16. Without the press: 0 to 24, then IDLE |
| `test_dodges_go_stale_and_recover` | Five spot dodges in a row, each on the first free step, then standing still | Lengths 25, 27, 28, 30, 31. If the fifth started on step S: `dodge_stale` is 5 on S + 31 to S + 90, 4 on S + 91 to S + 119, 3 from S + 120, 2 from S + 240, 1 from S + 360, 0 from S + 480. A sixth spot dodge started at once instead lasts 33 and is safe on `state_frame` 5 to 16. `Combat.dodge_frames` gives 29, 31, 33, 35, 36, 38 (forward roll) and 34, 38, 41, 45, 48, 51 (back roll) for levels 0 to 5 |
| `test_air_dodge_once_per_airtime` | | A second Shield press in the same airtime does nothing. It works again after landing, after a ledge grab and after being hit |
| `test_directional_air_dodge_moves_and_has_more_landing_lag` | High in the air, fresh; the stick at (127, 0) when Shield is pressed | `kb_angle` 0. On `state_frame` 0 to 3 `x` moves −128 a step and `y` not at all. On 4 to 10 `x` moves 2249, 2009, 1769, 1529, 1289, 1049, 809, and `y` not at all. From 11 `kb_speed` is 0 and he falls. With `dodge_stale` set to 5 first, the slide moves 7133 in all. Started 4 px above the floor with the stick at (127, 127): lands on `state_frame` 4 with `land_lag` 19 and `vx` 1071. With the stick at (0, 127): `land_lag` 19 and `vx` 0. A neutral air dodge's landing: `land_lag` 10 |
| `test_directional_air_dodge_grabs_a_ledge_from_frame_24` | Placed so the ledge grab test would pass on every frame from `state_frame` 15 | He grabs on `state_frame` 23, not before. With a neutral air dodge in the same place he grabs only after it ends |
| `test_a_dash_shield_rolls` | Shield pressed on DASH's `state_frame` 0, …, 6, one run each | On 0 to 4: ROLL_F in the dash direction on that step. On 5 and 6: still DASH, no shield |
| `test_jump_out_of_shield` | | A Jump press in SHIELD gives JUMPSQUAT on that step. A Jump press on SHIELD_DROP's `state_frame` 5 gives JUMPSQUAT on that step. Jump and Attack together in SHIELD give a short-hop aerial |
| `test_up_smash_out_of_shield` | | The up-smash input of §2.4 in SHIELD and on SHIELD_DROP's `state_frame` 5 gives `usmash` on that step. A plain Attack press in SHIELD changes nothing |
| `test_a_hit_that_misses_the_bubble_hits_the_body` | T shields with `shield_hp` set to 1000 (bubble radius 4 px); A's `dtilt` reaches T's feet | A `hit` event and no `shield_hit`; T is in HITSTUN or TUMBLE. With a full shield the same hit gives a `shield_hit` |
| `test_the_shield_tilts_but_not_in_shieldstun` | T in SHIELD; the stick moved right slowly (60 for 5 steps, then 127), so no dodge flick | `tilt_x` is 2048 and `shield_circle().x == x + 2048`; no roll. After a shield hit, with the stick moved full left, `tilt_x` stays 2048 until the step SHIELD_STUN ends, then is −2048 |
| `test_the_attacker_is_pushed_back_by_a_blocked_hit` | A's `ftilt` on T's shield, A on the left | When the hit lands, A's `rebound` is −(`damage` × 214 / 100 + 13) (`damage` from the event). On his first step after the freeze `x` moves by that on top of his own movement. After each step it is 60 nearer 0, and it stops at 0 |
| `test_ten_blocked_hits_let_a_dodge_cut_shieldstun` | (a) T's `guard_hits` set to 8, then one blocked hit. (b) Set to 9, then one blocked hit. A dodge flick toward A during the shieldstun each time | (a) The roll waits until the shieldstun ends. (b) ROLL_F on the first step after the flick that is not frozen, and `intangible()` on every step from its `state_frame` 0 to 14 |
| `test_two_shield_hits_on_one_frame_keep_the_larger_shieldstun` | Three fighters: player 0's `jab1` and player 2's `ftilt` reach player 1's shield on the same frame | `shield_hp` fell by both `damage × 119` and that frame's drain. `stun` and `vx` are the `ftilt`'s (`Combat.shieldstun`, `Combat.shield_push`, its side) |
| `test_the_shield_does_not_slide_off_an_edge` | T shields 2 px from the edge; A's `fsmash` pushes him toward it | T stays on the ground in SHIELD_STUN with `x` on the edge |
| `test_a_lying_fighter_is_locked_twice_then_hit_normally` | T in KNOCKDOWN (as in `test_lying_lasts_220_frames_then_gets_up`) at `state_frame` 10; A's jab combo | `jab1`: DOWN_DAMAGE, `locks` 1, still on the ground, `stun` (the down timer) not reset. `jab2`: DOWN_DAMAGE, `locks` 2. `jab3`: not a lock (HITSTUN or TUMBLE). With no third hit, DOWN_DAMAGE ends in KNOCKDOWN at `state_frame` 25 |
| `test_a_strong_flat_hit_on_a_lying_fighter_launches_at_32` | T in KNOCKDOWN at 150.0 %; a copy of the fixture with `fsmash`'s angle set to 0; check first that `Combat.knockback` gives 120000 or more | T is in TUMBLE, off the ground, with `kb_angle` 32 (148 when A faces left) |

**test_hits.gd**:
- `test_tumble_lands_in_knockdown_then_gets_up` is renamed `test_lying_lasts_220_frames_then_gets_up`. Setup: T in TUMBLE with `stun` 0, dropped from 20 px. Proves: KNOCKDOWN shows `state_frame` 0 to 219 with `vx` 0; GETUP shows 0 to 28 with `intangible()` on 0 to 21 only; then IDLE.
- `test_intangible_fighters_are_not_hit` adds: the shield-break flight, BREAK_DOWN's stand-up, a stale dodge's safe frames, and GETUP's `state_frame` 0 to 21 (and a hit on 22).
- `test_facing_left_mirrors_everything` adds: a blocked hit (T's `vx`, A's `rebound`), a roll and an air dodge at (90, −40) mirror to the sub-pixel.

**test_combat_math.gd**:
- `test_shield_example`: Example 3: 17850, `s` 8700, 10, 10, 561, 334. `Combat.shieldstun` is never above 60 (damage 999, each kind).
- New `test_iangle`: (127, 0), (0, 127), (−127, 0), (0, −127), (127, 127), (127, −127) give 0, 90, 180, 270, 45, 315. For every (x, y) on a grid of step 5 from −125 to 125, except (0, 0): `iangle(-x, y) == posmod(180 - iangle(x, y), 360)` and `iangle(x, -y) == posmod(-iangle(x, y), 360)`.

**test_content.gd**: `test_tuning_file_has_every_key_once` counts the new number of keys.

None of these is one of the 46 tests that exist today. No test that exists today presses Shield in a way this part changes (only the ledge roll uses Shield, and it is not touched).

### B.11 §11 deliverables

- Track A, item 4, add: "the shield bubble, its tilt and the attacker's rebound; the shield-break chain; dodge staling; lying and locks (§6.6); `shield_circle()` and `Fixed.iangle()` (§8)".
- Track D, the "Shield bubble" row becomes: "A circle from `shield_circle()` in the player's colour, while `shielding()`. It moves with the stick and shrinks as the shield wears down, exactly where hits are blocked. (It replaces the 26 px formula.)"
- Track D, the overlay (F1) adds: `guard_hits`, `dodge_stale`, `locks`, and the bubble's outline.

### B.12 §12.1 risks

- "Knockdown with no tech feels harsh" becomes: "Lying with no getup options feels harsh: in wave 1 a fighter who lands in TUMBLE lies 220 frames and can be hit all that time | Ultimate's number is kept. `down_frames` is on the panel. The getup options come in wave 2. The owner decides whether to lower it for playtests".
- "The air dodge frame counts are from memory" becomes: "Some shield and dodge numbers are not known for Ultimate (§3.3, Still unverified) | Each is on the panel, marked unverified, with a starting value inside what is known".
- New: "A weak shield lets low and high hits through (the bubble is a circle, the body a box) | That is Ultimate's shield poke. `shield_size` is on the panel".
- New: "The bubble's height is tied to the body box | `SHIELD_Y` is the middle of the body. If per-part hurtboxes change the body, it moves with them".

### B.13 §13 determinism lines

- Numbers: "The sim divides by two tunables only …" becomes: "The sim divides by these tunables only: `charge_max`, `weight + 100`, `shield_max` and the directional air dodge's length. `Tuning` refuses 0 for each (§3.3, hard limits)."
- Numbers: "Products and squares are done in plain `int`" adds: "also the bubble test and `Fixed.iangle()`'s dot products".
- Numbers, new: "`Fixed.iangle()` mirrors exactly: `test_iangle` passes."
- State: "`spawn()` resets all 11 new fields" becomes "resets all the new fields (20 with this part's)".
- State: "A ledge grab, a landing (except in HITSTUN), a shield break and a push out of the platform each set `kb_speed = 0`" adds: "A lock keeps only the launch's sideways part. A landing in a directional air dodge reads `kb_speed` for the waveland before clearing it. A shield break and a ledge grab also set `rebound = 0`."
- Order, new: "Two shield records on one target in one frame: each takes its shield damage; `stun` and `vx` come from the larger shieldstun, the earlier record on a tie. The Sim keeps that in a local variable of `step()`."
- Order, new: "DIZZY's mashing reads only this step's input, `prev_input`, `x_age` and `y_age`."
- Left and right, new: "The pushback, the rebound, the roll, the pull and the waveland are signed and divide toward zero, so they mirror. `test_facing_left_mirrors_everything` covers a blocked hit, a roll and an air dodge."

### B.14 §1.2 Out

- Take out of today's rows: "jab lock" (the lock is in), "dodge staling" (in), "up smash out of shield" (in).
- Add, one line each, as "wave 2, docs/PARITY.md":
  - Parry: a shield let go just as a hit comes, with its own pushback, hitlag and drop cancel
  - Shield grab, grab out of shieldstun, and the grab lock after a blocked hit
  - Up special out of shield and out of the shield drop
  - Getup options while lying: a neutral getup by input, getup rolls, getup attacks; lying face up and face down
  - Teching: in place, tech rolls, wall and ceiling techs
  - No intangible shield-break flight in the last 5 s of a timed match
  - Projectile shieldstun (× 0.29)
  - Unblockable hitboxes
  - Hits with a stun effect (they put the target in the dizzy state)

### B.15 §1.3

Nothing. This part changes no behaviour that is built today.

### B.16 §14 (for scope-rest)

- Target 7: freshness (×1.05) and the new ways out of shield shift the model's "Blocked" numbers; re-run them. The test's 12 (the frame after shieldstun plus the 11-frame drop) stays a safe lower bound.
- Target 8: "Dizzy 400 − % frames, at least 60" becomes "no minimum". The break also costs a 63-frame flight, a 56-frame knockdown and stand-up, and a 33-frame wake-up. The break times in the model shift with the 10-frame regrowth wait.
- Target 9: "A knocked-down fighter cannot be hit from the frame he starts to get up until he can act" and `test_getup_gives_no_free_hit` are not Ultimate: the neutral getup's last 7 frames can be hit. Suggested: "A knocked-down fighter lies at most 220 frames, then gets up safe for 22 of his 29 frames", checked by `test_lying_lasts_220_frames_then_gets_up`. With 220 frames of lying, a flat launch that knocks down is a much bigger reward than the target's text says.

---

## C. Change log

One line each: old → new | source | confidence.

1. Roll and spot dodge input: the stick at HARD as a new push, no time limit → past 89 within 4 frames of leaving neutral (a flick); a slower push tilts the shield | 01, 03 | LIKELY
2. Dodges "when the shield comes up" from IDLE, WALK, CROUCH, RUN_TURN → straight out of IDLE, WALK, CROUCH and SHIELD; RUN_TURN ignores Shield alone | 01, 07 | LIKELY
3. Roll in DASH's first 3 frames (chord rule) → forward roll with Shield in the first `dash_roll_frames` (5); back roll while a dash back is allowed, and in RUN_TURN | 01, 07 | LIKELY
4. Out of shield: jump only → also jump + attack, up smash, roll, spot dodge; a plain Attack is used up | 01, 03 | SURE
5. Shield drop: 11 frames with no way out → jump and up smash cut it | 03 | SURE
6. No shield lock → Special or Grab held: the stick only tilts the shield | 03 | SURE
7. No shield tilt → the bubble follows a slow stick, frozen in shieldstun | 03 | SURE (how far: unverified)
8. No shieldstun cancel → after 10 blocked hits in a row, a roll or spot dodge cuts it, intangible at once | 03 | SURE
9. Air dodge direction: one of 8, an axis past PUSH → any whole degree, directional from 84 out | 03, 01 | LIKELY
10. Shield damage `D × 119` → `(D + shield_bonus) × 119`, with D without the 1v1 ×1.2 | 03, SmashWiki "1v1 multiplier" | SURE
11. Shieldstun `D × 800 × t / 10 000 000 + 2` → `(s + 2000) / 1000` with `s` in thousandths, × the hitbox's `shieldstun_mul`, at most 60 | 03 | SURE
12. Pushback `(stun + 1) × 48` → `(s + 3000) × 48 / 1000`, the unrounded value; Example 3: 528 → 561 | 03 | SURE
13. No attacker pushback → rebound 0.04 u per % + 0.025 u, slowing by traction × 1.1 | 03 | SURE (ground); unverified (air)
14. The shield covers the whole body → a bubble at 20 px up, radius `shield_size` × (HP × 0.85 / max + 0.15); a hit that misses it hits the body | 03 | SURE (size: our pick, 25 px)
15. Two shield hits on one frame: the later replaces → the larger shieldstun is kept, both damages count | 03 | SURE
16. Regrowth from the first frame out of shield → after a 10-frame wait | 03 | LIKELY
17. Regrowth during SHIELD_BREAK and DIZZY → none: exactly 37.5 when the stun ends | 03 | SURE
18. SHIELD_STUN slides off an edge → stops at the edge | 03, SmashWiki "Shield" | SURE
19. SHIELD_BREAK landing goes to DIZZY → it goes to BREAK_DOWN (25 + `break_stand_frames`), then DIZZY, then DIZZY_END (33) | 03, SmashWiki "Stun" | chain SURE; stand-up unverified
20. Break flight safe "all" → `state_frame` 0 to 299 (the whole flight) | 03 | SURE (the cap LIKELY)
21. DIZZY max(400 − %, `dizzy_min` 60) → 400 − %, no minimum, mashable, ended by going airborne | 03, SmashWiki "Stun" | SURE (mash inputs: unverified)
22. `dizzy_min` 60 → removed | 03 | SURE
23. `shield_break_pop` src I → our pick (height per fighter; speed mapping unverified) | 03 | our pick
24. `roll_speed` 768 for 20 frames → `roll_distance` 66 px over the roll's first two thirds | 03 | our pick (curve unverified)
25. Spot dodge: no cancel → any ground attack but `dash_attack` from its frame 21 | 03 | SURE
26. Dodge staling: wave 2 → wave 1 (longer rolls and spot dodges, shorter safe windows, shorter air dodge slides; recovery 120 and 60 frames) | 03 | SURE
27. `airdodge_invuln` 27 and `airdodge_dir_invuln` 19 (tunable) → constants, Ultimate's 3 to 29 and 3 to 21, staled | 03 | SURE
28. `airdodge_frames` 52 src I → U | 03 | SURE
29. `airdodge_dir_frames` 76 → 86 sideways, 115 up, 71 down, blended by angle | 03 | values SURE; blend LIKELY
30. `airdodge_speed` 762, slowing by `launch_decay` → 4 pull frames, then 2249 (4.2 u) slowing by `airdodge_brake` to 696 (1.3 u): 20 u | 03 | SURE (pull size and brake unverified)
31. `airdodge_dir_land_lag` 15 → 10 to 20 by how early it lands | 03 | SURE (blend unverified)
32. No waveland → on landing, the slide's sideways speed × 0.85, at most 2.0 u a frame | 03 | SURE
33. Directional air dodge: no ledge grab → from frame 24 | 03, 06 | SURE
34. `knockdown_frames` 20, then GETUP → a 25-frame bound, then lying until `down_frames` 220 | 05 | SURE (whether 220 includes the bound: unverified)
35. `getup_frames` 30 → 29 | 05 | SURE
36. `getup_invuln` 30 → 22 | 05 | SURE
37. No locks → DOWN_DAMAGE, at most 2, then a normal hit | 05 | LIKELY (limit SURE; `lock_frames` unverified)
38. A strong flat hit on a lying fighter → turned to 32° | 05 | LIKELY
39. §8.6 KNOCKDOWN `crouch` → `knockdown`; GETUP `land` → `getup`; SHIELD_BREAK `tumble` → `shield_break` | art/anims/timings.json | SURE (the names exist)
40. Track D's own 26 px bubble → `shield_circle()` | 03 | SURE
41. `Combat.shieldstun(damage, kind, t)` → `shieldstun(damage, kind, mul, t)`; new `shield_push`, `shield_rebound`, `dodge_frames`, `Fixed.iangle` | this part | —
42. Example 3 → 17850, 10, 10, 561, rebound 334 | 03 | SURE
43. §3.3 rows: −5, +17 (64 → 76 from this part) | this part | —

---

## D. Questions for other parts, and owner decisions

**controls (§2, §4.4 order, §4.5):**
1. The dodge flick needs bookkeeping: reached 89 within 4 frames of leaving neutral, then waiting like a press for `buffer` frames and after that while the stick stays past 89. A flick that waits across steps is saved state (like the button ages). Please own it in §2.3 or §4.5 and name it, so §2.4 can point to it.
2. The Smash key (the right stick) in SHIELD: sideways = roll, down = spot dodge, up = up smash, none = forward roll. Please confirm the Smash key stays the right stick's stand-in.
3. The ground order line in §4.4 (B.4 lists what this part needs).
4. Is tap jump in wave 1? If not, §2.4's "or a tap-jump flick" goes.
5. The shield lock uses Special or Grab held. If you add a second shield bit, add "both shields" to the lock.
6. The hold buffer (01): a Shield held through hitstun gives an air dodge on the first free frame. §2.4 points to §4.5 for it.
7. Keyboard: Shift + direction must stay under 89, so a keyboard player can tilt the shield without rolling. A plain direction key is always a flick (the keyboard table's "Hold L, tap A or D" still works).

**hits (§4.1, §5, §6):**
1. Please define `D` in §6.1 as the damage after charge, freshness and staling and the short-hop ×0.85, and the 1v1 ×1.2 as a separate last step, so §6.6 can say "without the ×1.2". A shield hit stales the move at 0.85 of its slot.
2. Shield SDI (sideways only, × 0.66, no limit): §6.6 points to "the SDI rule of §6"; please give it a place.
3. The shield hitlag (× 0.67) and the compression above 15 (research 09 says it applies only with Spirits) are yours.
4. KNOCKDOWN needs "no floor bounce": please define the bounce in §6.3 (in hitstun and `kb_speed` ≥ 428) and the TUMBLE landing row's first half.
5. AIR_DODGE from TUMBLE "once hitstun is over or cancelled (§6.5)": please define the hitstun cancel there.
6. §4.1's stun counter: take DIZZY out of its list (DIZZY counts tenths, takes off first and then tests, §6.6). KNOCKDOWN and DOWN_DAMAGE use `stun` as the down timer.
7. Example 3's first sentence depends on whether Example 1's 150 is still the forward smash's damage after freshness.
8. The lock keeps only the launch's sideways part, like the HITSTUN landing rule. Please confirm the wording matches yours.
9. The HITSTUN and TUMBLE rows of §4.2 are yours; TUMBLE's "KNOCKDOWN on landing" now goes through the floor bounce first.

**movement-ledge (§4.3 edges, ledges, dash):**
1. Edges: this part stops SHIELD, SHIELD_STUN, SHIELD_DROP, ROLL_F, ROLL_B and SPOT_DODGE at an edge, sends BREAK_DOWN, DIZZY, DIZZY_END, KNOCKDOWN and GETUP into AIR, and DOWN_DAMAGE into TUMBLE. Research 06 says shieldstun slips off an edge; that is the older games' rule (SmashWiki "Shield": not since Smash 4). Please fix 06's row and keep one edge rule for all states.
2. The ledge grab test gains the directional air dodge from `state_frame` 23 (B.3).
3. The dash-back windows (frames 1 to 6 and from 13) and RUN_TURN's back roll: please name them, so §2.4 can point to them.
4. LANDING stops at an edge (06). The waveland needs that.

**boxes-data (§3.1, §3.3, §8.3):**
1. Two hitbox fields: `shield_bonus` (tenths, default 0, −999 to 999) and `shieldstun_mul` (×100, default 100, 0 to 300), in §3.1, in §8.3's `Hitbox` and in the loader's limits.
2. The bubble sits 20 px up, the middle of today's 40 px body. If per-part hurtboxes change the body, `SHIELD_Y` should stay at its middle.
3. The §3.3 count (this part: −5, +17) and the src legend (B.1).

**scope-rest (§1.2, §12, §14):** B.14 and B.16.

**Only the owner can decide:**
1. Lying with no getup options. Ultimate's numbers mean a fighter who lands in TUMBLE lies 220 frames, open to hits, then gets up. The task puts the getup options in wave 2. Choices: (a) keep 220 (pure Ultimate, harsh until wave 2); (b) bring forward Ultimate's neutral getup by input (stick up or a Shield press once the 25-frame bound is over: the same 29-frame getup); (c) lower `down_frames` for the playtests. Recommended: (b). It is Ultimate's own rule, it is one input, and the other options can wait.
2. `break_stand_frames` 31 and whether that stand-up is safe. It sets how long the free punish after a break lasts. A playtest call.
3. `lock_frames` 20. A guess until the number is found.
4. Our picks inside Ultimate's range: `shield_size` 25 px (Marth), `roll_distance` 66 px, `shield_break_pop` 1400 (37.6 u high).

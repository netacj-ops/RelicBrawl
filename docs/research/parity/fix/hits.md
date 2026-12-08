# Hits: corrections to docs/MVP.md (proposal)

Part: **hits**. It owns §4.1, §4.6, §5, §6.1 to §6.5 (with the §6.4 trig table), §6.7 and §6.8. It also owns the hit, hitlag, hitstun, tumble, launch, slide and bounce rows of §4.2 and §4.3, and the §7 fields, §3.3 entries, §8 additions and §10 tests these need. Knockdown, lying, locks and getup are the defence part's (its §6.6); this part only says when a tumble lands without a bounce.

**Sources.** Research files 02 (hit maths) first, then 05 (knockdown and bounces), 06 (ledge lockout), 08 (top blast line), 09 (boxes), melee_hits.md and melee_engine.md (Melee's order, only where Ultimate's is not known). Written [02], [05] and so on. SURE, LIKELY and UNSURE as in those files. Every number here was recomputed with a separate integer model written for this proposal. The same model with today's rules gives MVP's own numbers exactly (Example 1, and the KO columns 133 / 75, 124, 150 / 69, 141 / 79, 319 / 170, 209 / 114), so the two models agree on what they share.

**Words.** u = Ultimate unit = 2.092 px = 535.552 sub-pixels. KB = knockback. In §3.3's `src` column: `U` = Ultimate's value, `I` = a starting value because Ultimate's is not known. Every value or rule marked **unverified** is tunable or easy to change, and is listed under "Still unverified" at the end.

**Three unit changes** (all new in the MVP, so nothing built changes):
- **% and damage in thousandths of a %** inside the sim (15.0 % = 15000). The fresh bonus ×1.05, the stale factors (five decimals) and the 1v1 ×1.2 do not fit in tenths. The JSON `damage` stays in tenths.
- **Angles in hundredths of a degree** (38° = 3800). Ultimate's DI is 9.74°, and whole degrees gave DI only 21 steps (MVP §12.1). The trig table stays the 91 literals, read with linear steps between them.
- **Stale, rage and LSI factors** in hundred-thousandths or thousandths, as each formula says.

---

## A. The subsections this part owns

### A.1 §4.1: replace the whole subsection with this

### 4.1 Frame counting (read this first)

- `state_frame` is 0 on the frame a state is entered. That is the frame the view first shows it. It is "frame 1" in Ultimate's words.
- A state that lasts N frames shows `state_frame` 0 to N − 1. On the step where `state_frame` reaches N the fighter leaves **and acts on that same step**. This is how `_getup()` works today.
- In ATTACK and AIR_ATTACK, `state_frame` is the move's frame. A hitbox with `from` 14 is out when `state_frame` is 14.
- While `hitlag > 0` the fighter is frozen: `state_frame` and every timer stand still (`invuln`, `ledge_cooldown`, `airtime`, `stun`, `charge`, the shield's regrowth, the launch's decay, the tumble's speed-up `fly_f`). Only the input, `hitlag` itself and SDI move. §4.6 says exactly what a frozen step does.
- **The `stun` counter** (HITSTUN, TUMBLE, SHIELD_STUN, DIZZY) does not use `state_frame`. On each step that is not frozen: if `stun == 0` the stun is over **now** and the fighter acts on this same step; otherwise `stun -= 1` and he has no control. So `stun = S` gives exactly S steps without control, and the fighter acts on the step after them. This is the timing table of §5. A step on which the counter ran (it was above 0) is a **hitstun step**.
- **A launch counts real frames.** The tumble speed-up (§6.5) makes the first frames of a launch cover more ground, but `state_frame`, `stun` and every other count still move by 1 per step. The first step a hit fighter moves is `state_frame` 1, because his frozen steps do not count. The hitstun cancel (§4.2, TUMBLE) and the bounce checks (§4.3) read `state_frame`.

### A.2 §4.6: replace the whole subsection with this

### 4.6 One fighter's step, in order

`Fighter.step(input, stage)` does exactly this. The order matters: two developers who order it differently build two different games.

First, on every path: `_x0 = x`, `_y0 = y` (scratch; the sweep test of §5 reads them later in the same frame).

**A. OUT:** `prev_input = input`. Nothing else.

**B. Frozen** (`hitlag > 0` when the step starts):
1. Read the input exactly as on any other step (§4.5): the stick, the stick ages, the button ages (they grow), the hold rule, `smash_dir`. (Controls part's line.)
2. `hitlag -= 1`.
3. SDI, if `sdi_wait >= 0` (§6.7). It may move the fighter a little.
4. If `hitlag` is now 0, `state_frame == 0` and the state is TUMBLE: **the launch starts** (§6.3), with DI and LSI from this step's stick.
5. `prev_input = input`. Nothing else changes: no timer, no movement, no shield regrowth, no launch decay, no speed-up.

**C. Otherwise:**
1. `state_frame += 1`; `invuln` and `ledge_cooldown` count down; `airtime` counts up (as today).
2. The shield's regrowth (§6.6, defence part).
3. Read the input (§4.5).
4. The state's own logic: the `stun` counter (it sets the scratch `_stunned` when it runs), the hitstun cancel, the charge, the exits, and the control of `vx` and `vy`. It may change the state.
5. **The speed-up rate** `r`, in thousandths: if the state is TUMBLE and `fly_f > 0`: `m = Combat.balloon_rate(fly_f0, fly_f)`, `r = maxi(m, 1000)`, `fly_f -= r`, and `fly_f = 0` if `m <= 1000`. Otherwise `r = 1000`.
6. The launch for this step, from the values as they are now: `ldx = kb_speed * icos(kb_angle) / 10000`, `ldy = kb_speed * isin(kb_angle) / 10000`. Both are 0 when `kb_speed` is 0.
7. Physics, by the state the fighter is in **after** step 4:
   - **Air physics** for AIR, TRUMPED, LEDGE_JUMP (as today) and for AIR_ATTACK, AIR_DODGE, SHIELD_BREAK, TUMBLE, and HITSTUN with `ground == -1`. In this order:
     1. `vy`: the boost, the fast fall or gravity, as today, except: gravity is `g * r / 1000`; on a hitstun step of a TUMBLE whose `kb_angle` is 7000 to 11000, `g` and the fall cap are the vertical-launch values of §6.3 (40 and 964 at weight 100); and a fall faster than its cap slows by `g` per step until it is at the cap (instead of being cut to it). No gravity in AIR_DODGE with `dodged == 2` while `kb_speed > 0`.
     2. `px = x`, `py = y`.
     3. `x += (vx + ldx) * r / 1000`, `y += (vy - ldy) * r / 1000`.
     4. The boost's bookkeeping, as today.
     5. The landing test, if `y - py >= 0`. A landing follows the table of §4.3 and ends the physics for this step (today's `return`). A TUMBLE fighter may bounce instead (§4.3): then he stays in the air and the physics go on.
     6. The push out of the main platform, as today, with `px` and `py`. A TUMBLE fighter may bounce off its side or underside (§4.3). Any other push that moved the fighter sets `kb_speed = 0`.
     7. The ledge grab test (§4.3).
   - **Ground physics** for every other state with `ground >= 0`: `x += vx + ldx`, then the edge test, as today (§4.3 says what leaving the edge does). `r` is always 1000 here.
   - **No physics** for LEDGE_HANG, LEDGE_CLIMB, LEDGE_ROLL and RESPAWN. `kb_speed` is always 0 there.
8. **Decay:** `kb_speed = maxi(kb_speed - k * r / 1000, 0)`, where `k = traction` if `ground >= 0` (a slide, [02] LIKELY) and `k = launch_decay` in the air. Once per step, after moving, also on the step of a landing.
9. `prev_input = input`.

A variable whose name starts with `_` is scratch: it is written in a step before it is read in that step. Nothing carries over from one step to the next except `FIELDS`.

### A.3 §5: replace the whole section with this

## 5. Hit resolution, step by step

`Sim.step(inputs)` runs in this order every frame:

1. **Clear** `events`.
2. **Step every fighter**, player 1 first (§4.6). Fighters do not touch each other here, so the order changes nothing. A frozen fighter only reads input, counts `hitlag` down, may be moved by SDI, and starts his launch on his last frozen step.
3. **Ledges** (exists).
4. **Find hits.** Nothing is changed in this pass. For each attacker A, player 1 first:
   - A must be in ATTACK or AIR_ATTACK. A frozen attacker's hitboxes stay out and can still hit someone else [09].
   - For each other fighter T (never A himself), player 1 first:
     - Skip if A's `hit_mask` already has T's bit (one hit per target per move).
     - Skip if T is OUT or RESPAWN, or `T.intangible()`.
     - Take A's hitboxes that are out on A's `state_frame`, lowest id first. The first that touches T (the sweep test below; the shield bubble first, §6.6) is the hit. At most one per pair per frame.
     - **Record everything the hit needs from A, now**: A's number, T's number, the hitbox, `B` and `S` (§6.1), A's `percent` (for rage), A's `facing` and `x`, the move's id and kind, whether A's `hit_mask` was 0 when this frame began (the move's first connection), whether the hitbox touched T's shield bubble, and the touch point. A may be hit himself before his record is applied (a trade), and then his `move`, `charge` and `short_hop` are gone. Applying reads the record, never A.
5. **Apply hits**, target by target, T = player 1 first. Everything about T is read from T as he is when this pass starts. "On the ground" means `T.ground >= 0` then.
   - **T is invincible** (`T.invincible()`: the respawn invincibility after the platform, movement-ledge part): each record against him connects [09]. A gets the hitlag of his hit (step 6), A's mask bit is set, and a `hit` event is added with `damage` 0 and `kb` 0. Nothing happens to T.
   - **Shield hits first**: the records whose hitbox touched T's shield bubble (§6.6, defence part), in record order. Once one breaks the shield, every other record against T this frame does nothing to T and gives nobody hitlag; only the mask bit is set.
   - **Then the real hits** (the rest, shield pokes included), taken together:
     1. **Damage.** For each: `T.percent = mini(T.percent + shown, 999000)` (§6.1; `shown` has the 1v1 ×1.2).
     2. **One P for all.** `P` = T's `percent` when this pass started, plus the `D` of every one of these hits (no 1v1 ×1.2). Each hit's knockback uses this same `P` and its own `d` (§6.2). Melee sums the damage first like this ([MH]); Ultimate's order was not found. It also makes the result independent of player numbers.
     3. **The winner** is the hit with the largest KB. A tie keeps the lower attacker number. Only the winner can launch.
     4. Work out the winner's angle, speed, hitstun, tumble and speed-up (§6.3, §6.5), and T's hitlag (step 6).
     5. **What the winner does to T**, the first that fits:
        - **T is lying** (KNOCKDOWN or DOWN_DAMAGE): §6.6 (defence part) decides between a lock and a normal hit. A normal hit goes on below.
        - **Stacking** [02] SURE: T is still flying from another player's hit (`T.kb_speed > 0`, and `T.kb_from` is neither 0 nor the winner's attacker number + 1). With `v` = the new launch speed and `c = T.kb_speed`: if `v * 10 < c * 5`, no new launch. If `v * 10 < c * 9`, the angle turns to the sum of both launches: `lx = c * icos(T.kb_angle) / 10000 + v * icos(a) / 10000`, `ly` the same with `isin`, `kb_angle = iatan2(ly, lx)`, where `a` is the new hit's world angle; speed, `stun`, state and `state_frame` stay, so there is no DI. Otherwise it is a new launch.
        - **A new launch.** T enters HITSTUN or TUMBLE (§4.2) with `state_frame = 0`, `stun` = the hitstun after the speed-up, `kb_speed`, `kb_angle`, `kb_from` = the winner's attacker number + 1, `fly_f0` and `fly_f` (§6.5). His attack, charge, shield, dodge or ledge hold ends. Also `vx = 0`, `vy = 0` (his own speed starts from 0), `fast_fall = 0`, `boost = 0`, `move = −1`, `charge = 0`, `invuln = 0`, `dodged = 0`, `ledge_grabs = 0`, `short_hop = 0`, `rebound = 0` (defence part), and `ledge = −1` if he held one. `jumps_left` is kept. He turns to face the attacker: `facing = signi(A.x − T.x)`, or `−A.facing` if they are equal ([MH], unverified for Ultimate). If his hitlag is 0, the launch starts now (§6.3), with no DI or LSI.
     6. In every case of 5: `ledge_cooldown = 30` (Ultimate's lockout after a hit, wherever he is, [06] LIKELY), `sdi_wait = 1`, `sdi_buf = 0`.
   - A's bit for T is set in `A.hit_mask`, for every record.
   - One event per record (§8.2), in record order.
6. **Hitlag**, fighter by fighter. A fighter who was hit this frame, on his body or his shield, gets the largest hitlag of the hits he received, worked out for the victim (§6.5). A fighter who only hit gets the largest of the hits he landed, worked out for the attacker, and `sdi_wait = −1`. `hitlag` is **set** to that value, not kept at the larger of the old and the new: Melee sets it ([ME] N7), and Ultimate's rule was not found. So a trader takes the hitlag of the hit he received ([MH]).
7. **Stale queues.** For each record that was its move's first connection, once per attacker: push the move into the attacker's `stale` queue (§6.1). It is a shield entry if every connection that move made this frame was on a shield.
8. **KO check.** First work out `decided = winner() != -1`, once, before looking at anybody. Then, player 1 first, a fighter who is not OUT and not in RESPAWN is KO'd if he is past the left, right or bottom blast line, or above the top line while his launch carries him up faster than 2.4 u: `kb_speed * isin(kb_angle) / 10000 > 1285` ([08]: the rule SURE, the number LIKELY). Anyone else may go above the top line and come back. If `decided` is false he loses a Life, as today. If it is true he goes back to his respawn point with his Lives unchanged. A `ko` event is added either way, with his position before the respawn. So two fighters KO'd on the same frame both lose a Life (a draw is possible), and once the match is decided `winner()` never changes.
9. `frame += 1`.

**A hit on a fighter who is still frozen** from an earlier frame's hit: the same steps. His current launch is the one stored, so stacking compares with it. A new launch replaces the old one, `state_frame` is 0 again, and his hitlag is set to the new hit's. DI is read when that freeze ends.

**Hurtbox:** one box per fighter, the body: 14 px wide, 40 px tall, from the feet up. The same in every state, and it never sweeps [09]. Ultimate's hurtboxes are capsules on the skeleton in three parts (head, body, legs) that follow every animation. Their sizes are not published, and our poses are Track C's and not final, so they cannot be written down without reading the animations. This box is the closest stand-in. Wave 2 builds per-state boxes from the rig (§1.2).

**The sweep test** [09] SURE (that it sweeps). That a hitbox does not sweep on its first frame is [09] UNSURE ("presumably": it has no earlier position), so unverified. A hitbox covers where it was one step ago, where it is now, and the line between. In sub-pixels:
- Its centre now: `cx1 = A.x + A.facing × x × 256`, `cy1 = A.y + y × 256`.
- Its centre one step ago: the same with `A._x0` and `A._y0`, if the hitbox was also out on the move frame before (`hitbox.first < A.state_frame`). Otherwise (its first frame) the centre now. A frozen attacker has not moved, so his hitboxes do not sweep.
- Radius `R = r × 256 − 54`. A touch less than 0.1 u deep is a **glancing blow**: no hit, no mask bit, and the move can still hit later [09].
- `Combat.sweep_hits(cx0, cy0, cx1, cy1, R, box)`, with `box` = T's hurtbox:

```
dx = cx1 - cx0;  dy = cy1 - cy0
if absi(dx) > 32768 or absi(dy) > 32768:          # over 128 px in one step: test the end only
    cx0 = cx1;  cy0 = cy1;  dx = 0;  dy = 0
hit = crosses(box grown by R left and right) or crosses(box grown by R up and down)
      or near(c) for any of the box's four corners c
crosses(rect): the segment's bounding box overlaps rect (touching counts), and rect's
    four corners are not all strictly on one side of the segment's line, where
    side(c) = signi((c.x - cx0) * dy - (c.y - cy0) * dx)
near(c):  wx = c.x - cx0;  wy = c.y - cy0
          t = wx * dx + wy * dy;  dd = dx * dx + dy * dy
          if t <= 0:  return wx * wx + wy * wy <= R * R
          if t >= dd: return (c.x - cx1)² + (c.y - cy1)² <= R * R
          cr = wx * dy - wy * dx
          if absi(cr) > R * (absi(dx) + absi(dy)): return false
          return cr * cr <= R * R * dd
```

With `dx = dy = 0` this is exactly the old test: the point of the box nearest the centre is within R. The bounds keep every product under 3 × 10¹⁸: `R ≤ 25600` (the loader's `r ≤ 100`), so `cr² ≤ (25600 × 65536)²` and `R² × dd ≤ 25600² × 2 × 32768²`.

**Timing of one hit**, with hitlag H, found on frame N:

| Frame | Attacker | Victim |
|---|---|---|
| N | Move frame m. Hit found | Enters HITSTUN or TUMBLE, frame 0 |
| N+1 to N+H | Frozen on frame m | Frozen. SDI from frame N+2. On frame N+H his stick sets DI and LSI, and the launch starts |
| N+H+1 | Move frame m+1 | First frame of flight, `state_frame` 1. `stun` counts down |
| N+H+S+1 | | First free frame (S = hitstun, after the speed-up) |

### A.4 §6 lead-in: change two lines

The rules list stays. Two lines change:
- The overflow line becomes: "With the loader's limits (§8.3) and the tuning ranges (§3.3) the largest product is in the sweep test of §5, under 3 × 10¹⁸, kept there by the bounds written next to it. Everything else stays under 10¹³. An overflow would wrap silently, so keep those limits."
- The scales line becomes: "Scales: damage and % in **thousandths of a %** (the JSON's `damage` is in tenths). Knockback in **thousandths** ("KB" below is always thousandths). Speeds in **sub-pixels per frame**. Angles in **hundredths of a degree**, 0 = right, 9000 = up, world space. Trig in **ten-thousandths**. Stale and rage factors in **hundred-thousandths**. The speed-up rate in **thousandths**."

### A.5 §6.1: replace with this

### 6.1 Damage

```
B = hitbox.damage * 100                                  # thousandths of a %
if the move is a smash:
    c = mini(charge, charge_max)                         # charge may run on past charge_max (controls part)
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
  A move enters the queue once per use, at the end of the frame of its first connection (§5 step 7), whether it hit a body or a shield. Its own entry does not stale its later hits: if A's `hit_mask` was not 0 when the frame began, slot 0 (which holds this very use) is left out. A KO clears the queue (`spawn()`). The queue is a fighter's own: one fighter's moves never stale another's.

### A.6 §6.2: replace with this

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
KB    = KB * rage / 100000                               # 1.0 at 35 % or less, 1.1 at 150 % or more
KB    = mini(KB, 2500000)
```

Why `14 / 1000`: with p = P/1000 and d' = d/1000, `(p/10 + p·d'/20) × 1.4 × 200 / (w + 100)` is `P × (2000 + d) × 14 / (10⁶ × (w + 100))`; × 1000 for thousandths.

### A.7 §6.3: replace with this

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

**To world space: the flipper** [02] SURE. Each hitbox says which way it sends (`flip`, §3.1, boxes-data part): forward (the default), backward, or by position.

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

**The launch start** (TUMBLE only). It runs on his last frozen step (§4.6 B.4), or at the hit when the hit gives no hitlag. In order:
1. DI, then LSI (§6.7), with that step's stick. Not when it runs at the hit.
2. `lx = kb_speed * icos(kb_angle) / 10000`, `ly = kb_speed * isin(kb_angle) / 10000`.
3. **The gravity boost** [02] LIKELY: if `kb_angle` is not 7000 to 11000, `ly += 5 * (gravity * 1000 - 40166) / 1000`. That is Ultimate's 5 × (g − 0.075 u); 34 at our gravity 47.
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
- **Floor**, on a hitstun step (§4.1) and `kb_speed >= 428` (0.8 u) ([05] values SURE, branch LIKELY): `kb_angle = posmod(36000 - kb_angle, 36000)`, `kb_speed = kb_speed * 9 / 10`, `stun = stun * 8 / 10` (of the hitstun left, [05] LIKELY; [02] reads "of the first amount", unverified), `vy = 0`, `y` = the surface's top. He stays in the air, in TUMBLE. Anything else is a knockdown (§6.6, defence part).
- **Wall or ceiling**: the push out of the main platform's side or underside, with `kb_speed >= 536` (1 u) ([05]): `kb_angle = posmod(18000 - kb_angle, 36000)` off a side, `posmod(36000 - kb_angle, 36000)` off the underside; `kb_speed = kb_speed * 95 / 100`; `stun = stun * 8 / 10`; and he is held there: `hitlag = bounce_hold`, `sdi_wait = −1`. Ultimate holds him 2 to 20 frames by a rule that is not known; `bounce_hold` starts at the 2 (unverified). Slower: `kb_speed = 0` and he stops against it. (Ultimate's 20-frame stop-against-the-wall state is wave 2.)
- A bounce does not touch the speed-up.

**Jab locks** are the defence part's (§6.6). The world angle it reads comes from here, in hundredths: 0 or 18000, or 23000 to 31000 with no tumble.

### A.8 §6.4: replace with this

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

### A.9 §6.5: replace with this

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

At a tumbling hit: `stun = balloon_hitstun(F)`, `fly_f0 = F`, `fly_f = F * 1000`. Each flying step then runs `r = max(m, 1000)` thousandths of a frame's worth of own speed, launch, decay and gravity (§4.6 C5 and C7). Checks: 90 KB, hitstun 35 → **33**; 145 KB, 57 → **41**; 200 KB, 79 → 49; 250 KB → 61 (past 200 KB hitstun grows by about 0.25 per KB, as Ultimate's does). A HITSTUN hit: `stun = hitstun`, `fly_f = 0`.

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

### A.10 §6.7: replace with this

### 6.7 DI, LSI and SDI

All three read the hit fighter's stick. None of them uses up `x_age` or `y_age` (controls part). Each axis is read as in C's model ([02] LIKELY):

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

**SDI** [02] SURE for 2 u and the 4 frames, LIKELY for the 0.7 line; from the second frozen frame ([02], smash_ultimate.md). On frozen steps with `sdi_wait >= 0` (§4.6 B.3). A hit sets `sdi_wait = 1` and `sdi_buf = 0` on its victim; an attacker's freeze and a bounce hold set `sdi_wait = −1`.

1. A **push** is this step's stick at 89 or more (`sx * sx + sy * sy >= 7921`, the 0.7 line) when the previous step's stick (`prev_input`) was not. On a push: `sdi_buf = input`.
2. If `sdi_wait > 0`: `sdi_wait -= 1`. Else, if `sdi_buf != 0`: move by the push in `sdi_buf`, then `sdi_buf = 0`, `sdi_wait = 3`.

So the first push can act on the second frozen step and the next one 4 steps later, and a push made while waiting acts when the wait ends (the latest push wins). `sdi_buf` holds a whole input, which is never 0 (§2.2: the stick bytes are offset by 128).

The move: `X = axis(InputFrame.stick_x(sdi_buf))`, `Y = axis(InputFrame.stick_y(sdi_buf))` (screen y, down is +). `L = isqrt(X * X + Y * Y)`; if `L > 1000`: `X = X * 1000 / L`, `Y = Y * 1000 / L`. Then `dx = 1071 * X / 1000`, `dy = 1071 * Y / 1000` (1071 = 2 u).
- On the ground (`ground >= 0`): `dy = 0`; `x += dx`, then the edge test (off the edge he falls, as a slide does).
- In the air: `x += dx`, `y += dy`. If that crossed a floor or platform top going down (`stage.landing`), `y` = its top and he stays in the air. Then the push out of the main platform, which here does not touch `kb_speed`. SDI never moves anyone through the stage.
- Shield SDI (defence part): in SHIELD_STUN, `dy = 0`, × 66 / 100, and no wait.

Every wave-1 hitbox has Ultimate's default SDI multiplier, 1. Per-hitbox multipliers, and Ultimate's × 1.15 after every 5 hits in a row, come with multi-hit moves (§1.2).

**ASDI** [02] SURE: Ultimate gives it only to electric, paralyze, crumple and autoshift hits and to projectiles with no hitlag. Wave 1 has none of them, so no hit has it.

### A.11 §6.8: replace with this

### 6.8 Worked examples (tests assert these)

All are from the integer model. Two fighters unless said, default tuning, no charge, the move fresh (not in the attacker's queue), the attacker at 0 % and facing right, the victim of weight 100.

**Example 1: forward smash sweetspot on a 60 % fighter.** Hitbox: damage 150, angle 361, bkb 30, kbg 58, hitlag 100, `flip` forward. The victim stands. Stick neutral.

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

**Example 3: the same forward smash on a full shield.** This part gives only the hitlag: `(15 750 × 65 + 600 000) × 100 × 67 / 10⁹ = 10.9`, so **10**, both fighters. The shield damage, shieldstun and push are the defence part's (§6.6), from D = 15 750.

**Example 4: up smash sweetspot at 100 %.** Damage 130, angle 88, bkb 35, kbg 80, `flip` by position, the victim to the right. B 13 000, D **13 650**, P 113 650, d 13 195. inner `113 650 × 15 195 × 14 / 200 000` = 120 883. KB `(120 883 + 18 000) × 80 / 100 + 35 000` = **146 106**. Angle **8800**. Speed **2347**. Hitstun 57, TUMBLE, after the speed-up **41**. Hitlag **14**. The launch start changes nothing (8800 is a vertical launch: no boost). On its hitstun steps gravity is **40** and the fall cap **964**.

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

## B. Additions to shared parts

### B.1 §1 Scope

**§1.1**, the combat line becomes: "Damage % with stale moves, the 1v1 ×1.2 and the short-hop ×0.85. Ultimate's knockback with rage and crouch cancel. Launch with decay, the tumble speed-up (balloon knockback), the gravity boost and the caps. Hitlag for both fighters, with the player-count factor. Hitstun, tumble and the hitstun cancel. Floor, wall and ceiling bounces. DI, LSI and SDI. The Sakurai angle and the angle flipper. The hitbox sweep between frames."

**§1.2.** Delete the rows "Balloon knockback, the gravity boost…" and "Hitbox sweep between frames…": what is still out of them is in the lines below. From the other rows remove stale moves, rage, SDI, LSI, crouch cancel, short-hop ×0.85, the 2-player ×1.2, the 4-player hitlag factor, hitstun cancel, and "Per-body-part hurtboxes" (a line below). Add these rows, one line each:

| Left out | PLAN milestone |
|---|---|
| Set knockback and weight-independent hits | wave 2, docs/PARITY.md |
| Autolink angles 362 to 368 (multi-hit moves that carry the target) | wave 2, docs/PARITY.md |
| Electric hits (hitlag ×1.5) and ASDI with the hits that have it (electric, paralyze, crumple, autoshift, projectiles with no hitlag) | wave 2, docs/PARITY.md |
| Armour and heavy armour, flinchless hits (windboxes) | wave 2, docs/PARITY.md |
| Multi-hit moves: rehit rates, per-hitbox hitstun and SDI multipliers, SDI ×1.15 after every 5 hits in a row | wave 2, docs/PARITY.md |
| Capsule hitboxes and hitboxes that hit only grounded or only airborne targets | wave 2, docs/PARITY.md |
| Per-part hurtboxes (head, body, legs capsules on the rig, per animation), intangible or invincible body parts | wave 2, docs/PARITY.md |
| The meteor blast line (a spike at 3 u or more KOs about 25 u under the camera edge) | wave 2, docs/PARITY.md |
| The 20-frame stop against a wall or ceiling for a slow tumble, and the real rule for the 2 to 20 frame bounce hold | wave 2, docs/PARITY.md |
| Techs on floor, wall and ceiling, and tech rolls (defence part's line) | wave 2, docs/PARITY.md |
| Reeling: a looks-only tumble, 30 % chance from 100 % (needs `sim.rng`) | wave 2, docs/PARITY.md |
| Projectile hit rules (no player-count hitlag factor, ASDI) | wave 2, docs/PARITY.md |

**§1.3.** Change two rows, add two:

| Decision | Why |
|---|---|
| (changed) Knockback in thousandths, % and damage in thousandths of a %, angles in hundredths of a degree, trig as the 91-entry ×10000 table read with straight steps between whole degrees (PLAN §12.2 says 16 fractional bits) | Exact, and Ultimate's 9.74° DI, the ×1.05 fresh bonus and the five-decimal stale factors fit |
| (changed) Once the match is decided, a KO no longer takes a Life (§5 step 8) | as today |
| (new) The top blast line KOs only a fighter launched upward faster than 2.4 u (§5 step 8) | Ultimate's rule [08]. **Built behaviour changes:** today `Stage.outside_blast_zone()` (called from `core/sim.gd`) KOs anyone above the top line. Nothing can get above it today (a full hop and an air jump from the top platform peak about 18 px under it), and no existing test tries, so **no existing test changes** |
| (new) One 14 × 40 px hurtbox, not Ultimate's per-part capsules | Their sizes are not published and they follow animations that are not final (§5). Wave 2 |

### B.2 §3.2 The KB and KO columns, and "About KO %" (recomputed)

The last two columns of the hitbox table become (same order; the two ids of `jab1`, `jab2`, `jab3`, `ftilt`, `utilt`, `dtilt`, `fair` and `bair` share their values). The model: §6 as corrected here, the world angle toward the near blast zone, no DI, two fighters.

| Move | id | KB at 0 / 50 / 100 % | KO % centre / ledge |
|---|---|---|---|
| jab1, jab2 | 0, 1 | 32 / 35 / 37 | never |
| jab3 | 0, 1 | 56 / 69 / 83 | 311 / 165 |
| ftilt | 0, 1 | 53 / 75 / 96 | 203 / 110 |
| utilt | 0, 1 | 57 / 78 / 99 | 271 (top) |
| dtilt | 0, 1 | 52 / 69 / 86 | 371 (top) / 298 |
| dash_attack | 0 | 72 / 92 / 111 | 237 / 117 |
| dash_attack | 1 | 49 / 62 / 75 | never / 303 |
| fsmash | 0 | 51 / 86 / 121 | **128 / 71** |
| fsmash | 1 | 58 / 80 / 102 | 189 / 98 |
| usmash | 0 | 61 / 103 / 146 | **130 (top, anywhere on the floor)** |
| usmash | 1 | 63 / 94 / 124 | 180 (top) |
| dsmash | 0 | 64 / 88 / 112 | 145 / 66 |
| dsmash | 1 | 65 / 90 / 114 | 140 / 63 |
| nair | 0 | 44 / 65 / 86 | 227 / 134 |
| nair | 1 | 30 / 42 / 55 | never / 286 |
| fair | 0, 1 | 46 / 73 / 99 | 178 / 103 |
| bair | 0, 1 | 50 / 83 / 116 | 136 / 76 |
| uair | 0 | 47 / 74 / 101 | 234 (top) |
| dair | 0 | 44 / 84 / 123 | spikes off stage from about 40 (it tumbles from 45 %) |
| dair | 1 | 47 / 75 / 102 | 237 / 145 |

"About KO %" becomes:

| Move | Centre stage | 5 px from the ledge | With the best DI |
|---|---|---|---|
| `fsmash` sweetspot | 128 | 71 | 143 / 82 |
| `fsmash` sweetspot, full charge | 84 | 42 | |
| `usmash` sweetspot (off the top) | 130 from the floor, 116 from a low platform, 100 from the top platform | same | 133 |
| `dsmash` front / back | 145 / 140 | 66 / 63 | 164 / 158 and 80 / 76 |
| `bair` | 136 | 76 | 152 / 88 |
| `dair` spike on a fighter off stage | from about 40 (under 20 he can still jump back) | | |

In the paragraph under it: "a Life usually ends between 70 and 145 %, about 110 on average" becomes "between 63 and 145 %". The KO test sentence becomes "With the numbers of §3.2 the model gives 128."

What moved, and why: the fresh ×1.05 adds a little KB to every first hit, so side KOs come 3 to 9 % earlier. KOs off the top come 6 to 20 % later, because the top line now needs an upward launch speed (§5 step 8). The speed-up shortens hitstun but does not change the path. The ground slides at low % are about half as long (they now slow by traction, [02] LIKELY): `fsmash` 49 → 25 px, its sourspot 64 → 33, `ftilt` 55 → 28, `jab3` 60 → 30, `nair` 37 → 19, `fair` 42 → 21 at 0 %. The "Low %" paragraph and target 4 must be measured again (§12).

### B.3 §3.3 `content/tuning.json`

Change one row, add two (all in the Launch group, after `hitlag_scale`; one new key, so the count and `Tuning.KEYS` grow by one):

| group | key | default | min | max | step | unit | label | src |
|---|---|---|---|---|---|---|---|---|
| Launch | di_max | 974 | 0 | 3000 | 10 | x100 | How much the victim can bend a launch (974 = 9.74°) | U |
| Launch | ground_bounce | 800 | 0 | 1000 | 50 | x1000 | Speed kept when a tumbling hit drives a standing fighter into the floor | U |
| Launch | bounce_hold | 2 | 0 | 20 | 1 | frames | Freeze when bounced off a wall or ceiling | I |

Notes:
- Replace "`di_max` is Ultimate's 9.74°, rounded to whole degrees" with: "`di_max` 974 is Ultimate's 9.74° exactly: angles are in hundredths of a degree (§6)."
- Add: "`ground_bounce` 800 is the ×0.8 that SSBU-Calculator and HDR's changelog give as Ultimate's; SmashWiki says the bounce costs 5 %, and the in-flight floor bounce is ×0.9. Unverified."
- Add: "`bounce_hold` 2: Ultimate holds a fighter against a wall or ceiling for 2 to 20 frames by a rule that is not known; 2 is its minimum. Unverified."
- **Not tunable** gains (Ultimate's fixed rules, constants in `core/`): the 1v1 ×1.2; the fresh ×1.05 and the stale table; the short-hop ×0.85; the knockback formula's numbers (1.4, 18, the 0.3 share of staling); rage (×1 at 35 %, ×1.1 at 150 %); crouch cancel (KB ×0.85, hitlag ×0.67, hitlag cap 20); the KB cap 2500; angle 0 becoming 32° from 120 KB; the slide cap 4445; the gravity boost; the vertical cap 8033; the vertical-launch gravity (0.042 + 0.000336 × weight) and fall 964; the speed-up; the hitlag cap 30 and player factors; the DI stick values 24 and 120; LSI's ×1.095 and ×0.92 and its bands; SDI's 1071, its wait of 4 and its line of 89; the bounce speeds 428 and 536 and factors 0.9, 0.95 and 0.8; the hitstun cancel frames 39 and 44 and speeds 1339 and 1071; the top line speed 1285; the ledge lockout of 30 after a hit; the stacking limits 0.5 and 0.9.

### B.4 §4.2, §4.3, §4.4

**§4.2**, replace the HITSTUN and TUMBLE rows:

| State | Entered | Lasts | Leaves to | Safe frames |
|---|---|---|---|---|
| HITSTUN | A hit whose hitstun is under `tumble_frames` (§6.5); every ground slide (§6.3) whatever its hitstun; a downward hit on a standing fighter that does not tumble | `stun` frames (§4.1) | IDLE on the ground or AIR in the air, on the step `stun` is 0. LANDING if he lands with `stun` left (§4.3). A new hit | none |
| TUMBLE | A hit whose hitstun is `tumble_frames` or more, unless it is a ground slide (§6.3). Always in the air | `stun` frames with no control (after the speed-up, §6.5); then until he acts, lands or grabs a ledge | Once `stun` is 0: AIR by a jump (if one is left), AIR_ATTACK, AIR_DODGE (if `dodged` is 0), LEDGE_HANG. **Hitstun cancel** while `stun > 0` ([02] SURE): AIR_DODGE from `state_frame` 39 if `kb_speed < 1339` (2.5 u), AIR_ATTACK from `state_frame` 44 if `kb_speed < 1071` (2.0 u); either sets `stun = 0`. Landing: a floor bounce keeps TUMBLE, anything else is KNOCKDOWN (§4.3). No sideways flick out of TUMBLE: Ultimate lists none ([02] row 20) | none |

The hitstun cancel frames are Ultimate's frames 40 and 45 in this doc's count (§4.2's lead-in); whether Ultimate counts them from the hit frame is unverified. In the AIR_ATTACK and AIR_DODGE rows, "Entered" gains "or by the hitstun cancel (TUMBLE)".

**§4.3**, replace the two hit rows:

| State | Movement |
|---|---|
| HITSTUN, TUMBLE while `stun > 0` | No control, no fast fall. The hit set `vx = 0` and `vy = 0` (§5). In the air: gravity as normal, except a TUMBLE's vertical-launch values (§6.3); air friction slows `vx` only while `kb_speed` is 0. On the ground: `vx` slows by traction. The launch (§6.3) moves him on top, faster in a TUMBLE's first frames (the speed-up, §4.6 C5) |
| TUMBLE with `stun` 0 | Normal air drift. Can grab a ledge once `ledge_cooldown` is 0. The launch keeps moving him until it has decayed |

**Landing** table, replace two rows:

| Landing in | Result |
|---|---|
| TUMBLE | A floor bounce if `state_frame >= 3`, this was a hitstun step and `kb_speed >= 428` (§6.3): he stays in the air, in TUMBLE. Otherwise KNOCKDOWN (§6.6, defence part) |
| HITSTUN | LANDING, `land_lag = stun + 1`: the hitstun left plus 1 frame ([05] SURE). He acts on the same step he would have in HITSTUN. The launch keeps only its sideways part, as a slide (§6.3) |

**Other rules:**
- "Being pushed out of the main platform's side or underside sets `kb_speed = 0`. No bounces yet." becomes: "Being pushed out of the main platform's side or underside sets `kb_speed = 0`, except a TUMBLE fighter's wall or ceiling bounce (§6.3)."
- New: "While `kb_speed > 0`, air friction does not slow `vx` ([02] LIKELY)."
- "`ledge_intangibility()` now gets the real %: `percent / 10`" becomes "`percent / 1000`" (whole %).

**§4.4**, one new row after "AIR, TUMBLE after hitstun":

| State | Attack | Shield | Dodge | Jump |
|---|---|---|---|---|
| TUMBLE while `stun > 0` | an aerial, from `state_frame` 44 if `kb_speed < 1071` | | an air dodge, from `state_frame` 39 if `kb_speed < 1339` and `dodged` is 0 | no |

### B.5 §7 New state fields

Two rows change:

| Field | Start | Holds |
|---|---|---|
| `percent` | 0 | Damage in **thousandths** of a %. 0 to 999000 |
| `kb_angle` | 0 | Launch direction, world, in **hundredths of a degree**, 0 to 35999 |

Append, in this order (after the other parts' fields, as the editor merges them):

| Field | Start | Holds |
|---|---|---|
| `kb_from` | 0 | Who launched him: the attacker's player number + 1. 0 = not a hit's launch. For stacking (§5) |
| `fly_f0` | 0 | The tumble's F (its hitstun + 1), for the speed-up (§6.5) |
| `fly_f` | 0 | The speed-up's progress, in thousandths of a frame. 0 = no speed-up running |
| `sdi_wait` | −1 | SDI: frozen steps to wait before the next push. −1 = no SDI in this freeze (§6.7) |
| `sdi_buf` | 0 | SDI: the whole input of the waiting push. 0 = none |
| `short_hop` | 0 | 1 from a short hop's take-off until he lands, is hit, grabs a ledge or jumps in the air (the air jump: unverified). His aerials deal ×0.85 (§6.1) |
| `stale` | 0 | His stale queue: 9 slots of 6 bits, slot 0 (newest) in bits 0 to 5. In each slot, bits 0 to 4 = move id + 1 (0 = empty) and bit 5 = the entry came from a shield hit |

- `spawn()` resets these 7 too (`sdi_wait` to −1). So a KO clears the stale queue, as in Ultimate.
- Anything else that sets `kb_speed` (a directional air dodge, defence part) sets `kb_from = 0`, so stacking never compares a hit with an air dodge's push.
- A push onto the queue: `stale = ((stale << 6) | entry) & ((1 << 54) - 1)`. Slot i: `(stale >> (6 * i)) & 63`. This is bit work, not division (§13).
- Scratch, not saved: `_x0`, `_y0` (§4.6), `_stunned` (§4.6 C4).
- `kb_from`, `fly_f0` and `sdi_buf` may hold old values while they mean nothing (§7's rule).

### B.6 §8 What the view reads

**§8.1 `Fighter`:**
- `percent` | int | **Thousandths** of a %. The HUD shows `percent / 1000` and one decimal, `(percent / 100) % 10`: "78.9%".
- `kb_angle` | int | Hundredths of a degree.
- `invincible()` | bool | The respawn invincibility after the platform (movement-ledge part). Hits connect on him and do nothing (§5). The overlay draws him green.

**§8.2 events**, the `hit` row becomes: `attacker`, `target`, `x`, `y`, `damage` (thousandths of a %: what was added to his %; 0 on an invincible target), `kb` (whole points, `KB / 1000`; 0 on an invincible target), `angle` (world, hundredths, at the hit, before DI), `hitlag`, `tumble` (bool), `move` (id), `tags`.

**§8.5 `Combat` and `Fixed`**, replace the block:

```gdscript
class_name Fixed          # core/fixed.gd
static func isin(cdeg: int) -> int          # hundredths of a degree in, ten-thousandths out (§6.4)
static func icos(cdeg: int) -> int
static func iatan2(y: int, x: int) -> int   # 0 to 35999; 0 when both are 0
static func isqrt(n: int) -> int            # n >= 0

class_name Combat         # core/combat.gd; every formula of §6, no state. % and damage in thousandths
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
static func shieldstun(...)                                            # defence part
static func di(angle: int, sx: int, sy: int, t: Tuning) -> int
static func lsi(speed: int, angle: int, sy: int) -> int
static func sdi(sx: int, sy: int) -> Vector2i                           # the push in sub-pixels, screen y
static func sweep_hits(x0: int, y0: int, x1: int, y1: int, r: int, box: Rect2i) -> bool   # r already less 54
```

`knockback()` returns the capped KB after `launch_rate`, crouch and rage. `hitlag()` returns the finished value, `hitlag_scale` included. Every function takes and returns the units of §6.

### B.7 §10 Tests

All values are from the integer model of this proposal. "Set directly" means the test writes the fighter's fields before the step, the way `test_movement.gd` places fighters. Unless a row says otherwise: 2 fighters, `Tuning.new()`, the fixture moveset, the attacker (index 0) facing right at centre stage, the victim (index 1) standing in reach at 0 %, neutral input, no charge.

**Track A, `test_combat_math.gd`** (rows that change, then new rows):

| Test | Setup | Exact assertion |
|---|---|---|
| `test_trig_table` | none | `isin`: 0 → 0, 3000 → 5000, 9000 → 10000, 18000 → 0, 27000 → −10000, 3850 → 6225, 4567 → 7152, 31000 → −7660. `icos`: 0 → 10000, 6000 → 5000, 9000 → 0, 4567 → 6987. For every a from −36000 to 36000: `isin(−a) == −isin(a)`, `isin(18000 − a) == isin(a)`, `icos(18000 − a) == −icos(a)`, and `absi(isin(a) − roundi(sin(deg_to_rad(a / 100.0)) * 10000)) <= 2` (floats are allowed in tests) |
| `test_iatan2_and_isqrt` (new) | none | `iatan2(957, 1182) == 3899`, `iatan2(1, 0) == 9000`, `iatan2(0, −5) == 18000`, `iatan2(−957, −1182) == 21899`, `iatan2(0, 0) == 0`, `iatan2(8033, 510) == 8636`. For every x, y from −50 to 50 but (0, 0): `iatan2(y, −x) == posmod(18000 − iatan2(y, x), 36000)`. `isqrt(2312973) == 1520`, `isqrt(64789189) == 8049`, `isqrt(0) == 0`; for every n up to 10⁶ and 100 spread values up to 10¹¹: `s * s <= n < (s + 1) * (s + 1)` |
| `test_knockback_example_fsmash_at_60` | Example 1 through `Combat` | `charged(150, 0, false, t)` 15000; `stale_factor(0, fsmash, false)` 105000; `staled` 15750; `kb_damage` 15225; `knockback(75750, 15225, 58, 30, false, 100000, t)` 93414; `launch_angle(361, 93414, true)` 3800; `launch_speed` 1500; `hitstun` 36; `balloon_hitstun(37)` 34; `hitlag(15750, 100, false, 2, false, true, t)` 16 |
| `test_knockback_example_jab_at_0` | Example 2 | D 2625; `D * 12 / 10` 3150; d 2537; KB 28766; angle 0; speed 462; hitstun 10 (under 31: no tumble); hitlag 7 |
| `test_example_usmash_at_100` | Example 4 | D 13650; d 13195; KB `knockback(113650, 13195, 80, 35, false, 100000, t)` 146106; `launch_angle(88, 146106, true)` 8800; speed 2347; hitstun 57; `balloon_hitstun(58)` 41; hitlag 14 |
| `test_example_modifiers` (new) | Example 5 | `stale_factor(push_stale(0, fsmash, false), fsmash, false)` 91000; D 13650; d 14595; `rage(100000)` 105652; `knockback(73650, 14595, 58, 30, true, 105652, t)` 80877; `launch_angle(361, 80877, true)` 2833; hitstun 31; `balloon_hitstun(32)` 31; `hitlag(13650, 100, false, 4, true, true, t)` 8, and 8 with `victim` false |
| `test_sakurai_angle` | | `sakurai(60000, true)` 0; `sakurai(88000, true)` 3800; `sakurai(74000, true)` 1900; `sakurai(1, false)` 3800. `launch_angle(0, 119999, true)` 0; `launch_angle(0, 120000, true)` 3200; `launch_angle(180, 200000, true)` 18000 |
| `test_flipper` (new) | `world_angle(angle, flip, facing, side)` with the boxes-data part's three flip values | (3800, forward, 1, 1) 3800; (3800, forward, −1, 1) 14200; (3800, backward, 1, 1) 14200; (3800, backward, −1, 1) 3800; (3800, by position, 1, −1) 14200; (27000, forward, −1, 1) 27000; (0, forward, −1, 1) 18000 |
| `test_hitlag_matches_ultimate` | `hitlag(D, 100, false, 2, false, true, t)` unless said | 15000 → 15; 30000 → 25; 21000 → 19; 2500 → 7; 9000 → 11; 15750 → 16, and 10 on a shield. 30000 → 23 with 3 fighters, 22 with 4. 999000 → 25 with 4. 15000 with `mult` 50 → 7, and 10 on a shield. Crouch cancel on 999000: 13 for the victim (cap 20), 20 for the attacker. Any D with `hitlag_scale` 0 → 0 |
| `test_shield_example` | Example 3 | hitlag 10, both fighters (the rest is the defence part's) |
| `test_charge_damage` | | `charged(150, c, false, t)`: 15000, 18000, 21000 at c = 0, 30, 60, and 21000 at 180. `charged(95, 0, true, t)` 8075 |
| `test_stale_queue` (new) | queues built with `push_stale` | empty: 105000. One `fsmash`: 91000 for `fsmash`, 105000 for `ftilt`, 105000 for `fsmash` with `skip_newest`. One `fsmash` from a shield: 92350. Nine `fsmash`: 46950, and still 46950 after a tenth. `fsmash`, `ftilt`, `fsmash` pushed in that order: 83365 for `fsmash`, 91455 for `ftilt` |
| `test_rage` (new) | | `rage` of 0, 35000, 100000, 150000, 999000: 100000, 100000, 105652, 110000, 110000 |
| `test_knockback_cap_and_crouch` (new) | | `knockback(999000, 100000, 300, 300, false, 100000, t)` 2500000. `knockback(75750, 15225, 58, 30, true, 100000, t)` 79401 |
| `test_balloon_knockback` (new) | | `balloon_hitstun` of 32, 36, 37, 58, 80, 100, 120: 31, 33, 34, 41, 49, 61, 74. From `f = 37000`, each step `m = balloon_rate(37, f)`, `f -= maxi(m, 1000)`: m is 1700, 1588, 1484, 1386, 1295, 1210, 1131, 1057, then 1000 or less |
| `test_di_bends_at_most_di_max` | `di(angle, sx, sy, t)` | (3800, 0, −127) 4567; (0, 127, 0) 0; (9000, −127, 0) 9974; (9000, 127, 0) 8026; (0, 0, −127) 974; (4500, −127, −127) 5474 (the clamp); (14200, 0, −127) 13433; (3800, 23, 0) 3800; (3800, 60, 0) 3501. For every angle in steps of 500 and every stick in {−127, −60, 0, 60, 127}²: the bend is at most 974, and `di(posmod(18000 − a, 36000), −sx, sy) == posmod(18000 − di(a, sx, sy), 36000)` |
| `test_lsi` (new) | `lsi(speed, angle, sy)` | (1500, 4567, −127) 1642; (1500, 4567, 127) 1380; (1500, 9000, −127) 1500; (1500, 27000, 127) 1500; (1500, 30000, 127) 1380; (1500, 4567, 0) 1500 |
| `test_sdi_push` (new) | `sdi(sx, sy)` | (127, 0) (1071, 0); (−127, 0) (−1071, 0); (127, 127) (757, 757); (−127, −127) (−757, −757); (0, −127) (0, −1071); (89, 0) (793, 0); (63, 63) (562, 562) |
| `test_sweep_hits` (new) | `box = Rect2i(12800, −2560, 512, 5120)`, R = 1226 (r 5) | (0, 0) → (25600, 0): true. (25600, 0) → (25600, 0): false. (0, 3786) → (25600, 3786): true; at 3787: false. Still at (11574, 0): true; at (11573, 0): false (the glancing rule). (0, 0) → (40000, 0): false (over 128 px: the end only). Every case mirrored (x → −x, the box mirrored) gives the same answer |

**Track A, `test_hits.gd`** (rows that change, then new rows):

| Test | Setup | Exact assertion |
|---|---|---|
| `test_lowest_hitbox_id_wins` | as before | the % rises by 18900 (the sweetspot's 15750 × 1.2) |
| `test_hitlag_freezes_both_then_the_victim_flies` | as before | the timing table of §5, frame by frame; the victim's `state_frame` is 1 on his first moving step |
| `test_launch_frames_match_example_1` | `fsmash` id 0 on the victim at `percent` 60000 | `percent` 78900; both `hitlag` 16. When the launch starts: `kb_speed` 1520, `kb_angle` 3899, `stun` 34. First moving step: x +2007, y −1490, `kb_speed` 1475. After three: x +5477, y −3726, `kb_speed` 1393 (from his position at the hit) |
| `test_di_changes_where_you_go` | Example 1; the victim's stick at (0, −127) on the last frozen step only | `kb_angle` 4648 and `kb_speed` 1665 when the launch starts. The stick up only on an earlier frozen step, or only on the first moving step: 3899 and 1520 |
| `test_jab_slide_matches_example_2` | Example 2's hitbox (built in the test) | `percent` 3150. HITSTUN, `stun` 10, `hitlag` 7, `ground` unchanged, `kb_angle` 0, `kb_speed` 462. He moves 462, 407, 352, 297, 242, 187, 132, 77, 22 on his first 9 moving steps (+2178), then stays put |
| `test_trade_both_get_hit` | as before | as before, and each fighter's `hitlag` is that of the hit he received |
| `test_two_attackers_one_target_on_the_same_frame` | 3 fighters. Indexes 0 (facing right) and 2 (facing left) hit index 1 on the same frame, both with Example 2's hitbox | `percent` 5250 (both damages; three fighters, so no ×1.2). Each KB uses P 5250: 28933 and 28933. The tie keeps index 0's launch: `kb_angle` 0, `kb_from` 1. `hitlag` 7 |
| `test_a_hit_during_hitlag_sets_the_new_freeze` (replaces `…_restarts_the_freeze`) | 3 fighters. Index 0 lands `fsmash` id 0 on index 2 at 60000: his `percent` 75750, `kb_speed` 1500, `kb_angle` 3800, `stun` 34, `hitlag` 15. On his 5th frozen step index 1, facing left, hits him with (a) `jab1` id 0, (b) `jab3` id 0, (c) `ftilt` id 0 (three runs) | (a) 585 is under half of 1500: `kb_speed` 1500, `kb_angle` 3800, `stun` 34, `state_frame` 0 and `kb_from` 1 stay; `percent` 78375; `hitlag` 7 (set, not kept at 10). (b) 1236 is between half and 0.9: `kb_angle` 8292; `kb_speed` 1500 and `stun` 34 stay; `percent` 81000; `hitlag` 9. (c) 1388 is 0.9 or more: a new launch, TUMBLE, `kb_angle` 14200, `kb_speed` 1388, `stun` 32 (hitstun 33), `kb_from` 2, `state_frame` 0; `percent` 85200; `hitlag` 11 |
| `test_invincible_fighters_are_hit_but_unhurt` (new) | Example 1's hit on a victim for whom `invincible()` is true | the attacker's `hitlag` is 16 and his `hit_mask` has the victim's bit; one `hit` event with `damage` 0 and `kb` 0; the victim's `percent`, state, `hitlag`, `kb_speed` and `ledge_cooldown` do not change; the hitbox does not hit him on a later frame |
| `test_facing_left_mirrors_everything` | as before, plus DI with a mirrored stick, a `bair` and an SDI push | the mirrored position, to the sub-pixel |
| `test_vertical_launch_uses_ultimates_fall` (new) | Example 4: `usmash` id 0 on the victim at 100000 | when the launch starts: `kb_angle` 8800, `kb_speed` 2347 (no boost, no cap), `stun` 41. First moving step: rate 3800, `vy` 152, x +307, y −8333. `vy` never exceeds 964 while `stun > 0` |
| `test_weak_hit_landing_becomes_landing_lag` (replaces `test_weak_hit_landing_stays_in_hitstun`) | Set directly: HITSTUN, 1 px above the floor at centre stage, `stun` 5, `vy` 300, `kb_speed` 1000, `kb_angle` 31000, `fly_f` 0; a Jump press waiting | on the landing step: LANDING, `land_lag` 5, `kb_speed` 587 (642 sideways, less traction), `kb_angle` 0. LANDING for 4 more steps, the jump on the 5th: the step HITSTUN would have freed him |
| `test_spike_bounces_off_the_ground` | `dair` id 0 on a standing victim, two runs | at 100000: TUMBLE, in the air, `kb_angle` 9000, `kb_speed` 1591 (1989 × 0.8), unchanged by the launch start. At 0: HITSTUN, still on the ground, `kb_speed` 0, `stun` 16 |
| `test_tumble_can_grab_a_ledge_and_act_after_hitstun` | as before | as before, and no grab while `ledge_cooldown > 0` |
| `test_every_hit_sets_the_ledge_lockout` (new) | Example 1's hit; then a hit on a fighter hanging on the ledge (after his ledge intangibility) | `ledge_cooldown` 30 right after each hit; the hanging fighter lets go (`ledge` −1) |
| `test_floor_bounce_in_hitstun` (new) | Set directly: TUMBLE, 1 px above the floor at centre stage, `state_frame` 5, `stun` 20, `kb_speed` 1000, `kb_angle` 31000, `vx` 0, `vy` 0, `fly_f` 0 | after one step: TUMBLE, `ground` −1, `y` = the floor's top, `vy` 0, `kb_angle` 5000, `kb_speed` 873 (×0.9, then 27 of decay), `stun` 15 (19 × 0.8). Three more runs end in KNOCKDOWN: `kb_speed` 400; `state_frame` 1; `stun` 0 |
| `test_wall_bounce` (new) | Set directly: TUMBLE, `state_frame` 5, `stun` 20, `kb_speed` 2000, `kb_angle` 0, `vx` 0, `vy` 0, `fly_f` 0, `x` = `floor_left − HALF_W − 10`, `y` = 250 px | after one step: `x` = `floor_left − HALF_W`, `kb_angle` 18000, `kb_speed` 1873 (×0.95, then decay), `stun` 15, `hitlag` 2, `sdi_wait` −1. With `kb_speed` 500: `kb_speed` 0, `stun` 19, `hitlag` 0 |
| `test_top_blast_line_needs_an_upward_launch` (new) | Set directly at mid-stage, `y` = `blast_top` − 10 px, three runs | AIR with `vy` −2000: no KO. TUMBLE with `kb_angle` 9000, `kb_speed` 1313 (1286 after this step's decay): KO. The same with 1312 (1285): no KO |
| `test_one_v_one_adds_a_fifth_to_the_percent_only` (new) | Example 1 with 2 fighters; again with 3 (the third far away) | 2: `percent` +18900, the event's `kb` 93, `hitlag` 16. 3: `percent` +15750, `kb` 93, `hitlag` 15 |
| `test_stale_moves_weaken_and_a_ko_clears_them` (new) | The attacker lands `fsmash` id 0 on the victim in two separate uses; then the attacker is KO'd, respawns and lands it again | the victim's `percent` rises by 18900, then 16380, then 18900 |
| `test_one_use_is_not_staled_by_itself` (new) | 3 fighters. One `fsmash` id 0 hits index 1, and on a later frame of the same use (the attacker frozen, his hitbox still out) hits index 2 | each takes 15750; the attacker's queue then holds one `fsmash` entry |
| `test_crouch_cancel` (new) | Example 1's hit on a victim in CROUCH | KB 79401, `kb_angle` 2632, HITSTUN (hitstun 30, no tumble), `hitlag` 10 for both |
| `test_short_hop_aerial_deals_less` (new) | A rising `fair` id 0 from Jump + Attack on a standing victim; in a second sim, a full-hop `fair` id 0 | `percent` +10173 (B 8075, D 8478); then +11970 |
| `test_rage_launches_further` (new) | Example 1 with the attacker at `percent` 150000 | KB 102755 (the event's `kb` 102) |
| `test_sdi_moves_the_frozen_victim` (new) | Example 1. The victim's stick at (127, 0) on frozen steps 1, 3, 5, … and neutral on steps 2, 4, 6, … | he moves +1071 on frozen steps 2, 6, 10 and 14 (+4284), and not on the others. Held at (127, 0) the whole freeze: +1071 once, on step 2. The attacker does not move |
| `test_hitstun_cancel` (new) | Set directly: TUMBLE high in the air, `stun` 20, `fly_f` 0, `kb_angle` 9000, `dodged` 0, a press waiting | Shield, `state_frame` 38 before the step, `kb_speed` 1338: AIR_DODGE, `stun` 0. With 1339: TUMBLE. With `state_frame` 37 and 1000: TUMBLE. Attack, `state_frame` 43, `kb_speed` 1070: AIR_ATTACK. With 1071: TUMBLE |

**Track A, `test_match.gd`:** `test_a_ko_takes_a_life_and_clears_percent` also asserts `stale`, `kb_from`, `fly_f`, `short_hop` and `sdi_buf` are 0 and `sdi_wait` is −1 after the KO.

**Track B, the KO test:** "set the victim's `percent` to p × 1000". "With the numbers of §3.2 the model gives **128**." The band 90 to 140 stays.

### B.8 §11 Who owns which files

- Track A delivers, item 3: "`Moves`, `Fixed` (`isin`, `icos`, `iatan2`, `isqrt`), `Combat` (§6, §8.5)". Item 4 gains: "the stale queue, the speed-up, bounces, SDI, the sweep test (§5, §6)".
- Track A changes `core/stage.gd`'s `outside_blast_zone()` (or `core/sim.gd`'s KO check) for the top line rule (§1.3).
- Track B: the KB and KO columns of §3.2 as B.2 gives them, and the KO test's `p × 1000`.
- Track D: the HUD reads `percent` in thousandths ("78.9%"). The `hit` event's `damage` is in thousandths and its `angle` in hundredths. Spark size and the shake still use `kb` (whole points).

### B.9 §12 Risks

Replace the row "Launch angles move in whole degrees, so DI has 21 steps…" and add the rest:

| Risk | What we do |
|---|---|
| (replaces the whole-degree row) The straight steps between whole degrees are not the true sine | They stay within 2 ten-thousandths of it; `test_trig_table` checks every hundredth, and DI bends by any amount up to 9.74° |
| Every unit changes at once (% and damage in thousandths, angles in hundredths). One function left in the old unit is a silent bug | §6's scales line, the units in §8.5, and an exact-number test for every `Combat` function (§10) |
| Ground slides at low % are about half as long (they slow by traction), so a smash that lands at 0 % may now leave its victim close enough to punish the attacker (target 4) | Measure target 4 again in the model before Track B writes the data (boxes-data part). The fix is data (`bkb`, `iasa`), not the rules |
| Floor bounces replace many low-% knockdowns (target 9's bands) | It is Ultimate's missed tech. §14 says so (B.11) |
| Ultimate's order for several hits on one target in one frame, and whether hitlag is set or kept at the larger, were not found. Melee's rules are used | Rare in play. Listed under "Still unverified"; each is one place in §5 |
| The sweep test holds the largest products in the sim (up to 3 × 10¹⁸) | The two bounds next to it (a step over 32768 sub-pixels tests the end only; `r ≤ 100`) and `test_sweep_hits` |
| The speed-up routine's exact form is LIKELY, not SURE | It meets Ultimate's known examples (§6.5); it is two small functions |
| A value marked unverified feels wrong | `bounce_hold`, `ground_bounce` and `di_max` are on the panel; the rest are listed at the end of this file |

§12.2 Order, step 3: "hits, launch, hitstun, DI" becomes "hits (the sweep, staling, the 1v1 rule, rage, crouch cancel), launch (the flipper, the start, the speed-up, the caps), hitstun and its cancel, bounces, DI, LSI, SDI".

### B.10 §13 Determinism checklist

**Numbers**, change two lines and add three:
- "Trig only through `Fixed.isin()`, `Fixed.icos()`, `Fixed.iatan2()` and `Fixed.isqrt()`. The table in `core/fixed.gd` is the 91 literals of §6.4, read with the straight steps of §6.4. `test_trig_table` and `test_iatan2_and_isqrt` pass."
- "Every formula of §6 gives the numbers of §6.8. The five examples, the trig table, the knockback columns and the KO % columns of §3.2 were recomputed in a separate integer model for this proposal: all agree."
- [ ] Every angle is in hundredths of a degree and goes through `posmod(…, 36000)`. Every % and damage is in thousandths. No function takes tenths or whole degrees.
- [ ] The sweep test keeps its two bounds, so no product passes 3 × 10¹⁸.
- [ ] `stale` is only read and written with `<<`, `>>` and `&` on 6-bit slots (bit work, not division).

**State**, change two lines and add two:
- "`spawn()` resets all new fields, including `kb_from`, `fly_f0`, `fly_f`, `sdi_wait` (to −1), `sdi_buf`, `short_hop` and `stale`."
- "A ledge grab, a landing (except in HITSTUN), a shield break and a push out of the platform each set `kb_speed = 0`. The only exceptions are a TUMBLE fighter's floor bounce and his wall or ceiling bounce at 536 or more."
- [ ] `_x0` and `_y0` are written first in every step (§4.6), and `_stunned` in C4 before C7 reads it.
- [ ] Stacking reads only the target's saved fields (`kb_speed`, `kb_angle`, `kb_from`).

**Order**, change two lines and add one:
- "`Sim.step()` follows §5: clear events, step fighters, ledges, find **all** hits, apply them target by target (shield hits first), set hitlag, push the stale queues, KO check, `frame += 1`."
- "Two hits on one target in one frame: all their damage first, one P, the largest KB launches, the lower attacker on a tie; each fighter's hitlag is set once, after every hit is applied. Nothing depends on which target is applied first."
- [ ] The launch starts on the last frozen step, or at the hit when there is no hitlag, and never on any other step.

**Left and right**, change one line:
- "`test_facing_left_mirrors_everything` passes to the sub-pixel. Division cuts toward zero everywhere; `isin`, `icos` and `iatan2` are exact mirrors, and so are DI (`test_di_bends_at_most_di_max`) and the flipper (`test_flipper`). The only new tie-break by player number is equal KB on one target (§5)."

### B.11 §14 Feel targets

- **Target 6**, "The model gives": "Centre / 5 px from the ledge: `fsmash` 128 / 71, `usmash` 130 (116 from a low platform, 100 from the top one), `dsmash` 145 / 66 and 140 / 63, `bair` 136 / 76. With the best DI about 15 higher (`fsmash` 143 / 82, `usmash` 133, `dsmash` 164 / 80 and 158 / 76, `bair` 152 / 88). Full-charge `fsmash` 84 / 42. Spike off stage from about 40." The target's bands still hold (`usmash` at the top of its 115 to 130).
- **Target 9**, the launch half of "The model gives": "A launch moves for about 0.6 frames per point of knockback and hitstun is 0.4 (less after the speed-up), so the last part of a steep flight is free: every launch steeper than 50° that tumbles leaves at least 9 free frames before the floor (the fewest: `dash_attack` at 19 %; `utilt` and `uair` 15, `usmash` 14, `dtilt` and `dair` id 1 12, the late `dash_attack` 11; 18 after `dash_attack` at 60 %, 13 after `dtilt` at 90 %). Flat launches that reach the floor in hitstun now bounce off it, as in Ultimate when the tech is missed: `fsmash` at 41 to 52 %, its sourspot 50 to 67 %, `ftilt` 61 to 79 %, `fair` 63 to 77 %, `nair` 84 to 102 %, `jab3` 87 to 116 %, `dsmash` front 32 to 74 % and back 30 to 70 %, `bair` 45 to 56 %. After the bounce he is always free before he lands for good." Platforms were left out of this count, as before. The getup half is the defence part's.
- **Target 10**: "Both fighters freeze 7 frames on a jab, 12 on `ftilt`, 16 on `fsmash`, 20 on a full charge." The model gives "7, 12, 16, 20".
- **Targets 4 and 5** must be measured again (B.2, B.9): the slides and the hitlag both moved.
- The KO test (§10): "the model gives 128".

---

## C. Change log

One line per change: old → new | source | confidence.

**Units**
1. % and damage in tenths → thousandths of a % (JSON stays in tenths) | needed for ×1.05, the stale table, ×1.2 [02] | SURE (the factors)
2. Angles in whole degrees → hundredths | DI's 9.74° [02] | SURE (the value)
3. Trig by whole degree → the same table read with straight steps; `iatan2`, `isqrt` added | own | checked against the true sine (2 ten-thousandths)

**Damage (§6.1)**
4. No staling → stale queue of 9 with Ultimate's factors, ×0.85 for a shield entry, a KO clears it | [02] | SURE
5. Fresh move ×1.00 → ×1.05 | [02] | SURE
6. % = damage → % = damage × 1.2 with exactly 2 fighters (only the %) | [02] | SURE
7. Short-hop aerials ×1.00 → ×0.85 | [02] | SURE
8. Charge read as is → `mini(charge, charge_max)` (charge runs on to `charge_max + charge_hold`) | controls part, [02] | SURE
9. A use enters the queue at the end of the frame of its first connection; a use does not stale itself | [02] | SURE (the rule), our reading of "first connection"

**Knockback (§6.2)**
10. d = damage → d = B × (0.7 + 0.3 × S): staling counts 0.3 in KB | [02] | SURE
11. P = the % after this hit → the % before this frame plus every D of this frame (no ×1.2) | [MH] (Melee) | unverified for Ultimate
12. No rage → ×1.0 at 35 % to ×1.1 at 150 % of the attacker | [02] | SURE
13. No crouch cancel → KB ×0.85 on a fighter in CROUCH | [02] | SURE
14. No cap → KB capped at 2500 | [02] | SURE

**Launch (§6.3)**
15. Angle 0 unchanged at any KB → 32° from 120 KB (180 stays) | [02] | SURE
16. Every angle mirrored by facing → per-hitbox flipper: forward, backward or by position | [02] | SURE
17. Ground slide decays by `launch_decay`, no cap → by `traction`, start capped at 4445 (8.3 u) | [02] | LIKELY
18. A downward hit on a standing fighter always bounces → only if it tumbles; otherwise no vertical launch | [02] | SURE (the sideways slide: unverified)
19. No gravity boost → `ly += 5 × (g − 0.075 u)` outside 70° to 110° | [02] | LIKELY
20. No vertical cap → 15 u (8033) | [02] | SURE
21. Normal gravity in every launch → 0.042 + 0.000336 × weight and fall 1.8 u on hitstun steps of 70° to 110° | [02] | SURE (band ends unverified)
22. A too-fast fall is cut to `fall_max` → it eases by `gravity` per step | [02] | LIKELY (the rate unverified)
23. Own speed kept and air friction always on → `vx = vy = 0` at the hit, no air friction while launched | [02] | LIKELY
24. TUMBLE landing always KNOCKDOWN → a floor bounce at 0.8 u or more in hitstun (×0.9, stun ×0.8) | [05], [02] | SURE (values), LIKELY (branch)
25. Pushed out of a wall or ceiling: stop → bounce at 1 u or more (×0.95, stun ×0.8, held `bounce_hold`) | [05] | SURE (values), LIKELY (branch), hold unverified
26. HITSTUN landing stays HITSTUN → LANDING with `land_lag = stun + 1` | [05] | SURE
27. Bounces from `state_frame` 3 | [05] | LIKELY
28. Bounce hitstun: of the hitstun left ([05] LIKELY) rather than of the first amount ([02]) | [05] vs [02] | unverified
29. Gravity before the move kept; C's order (gravity after) not used | C | unverified

**Hitstun, speed-up, hitlag (§6.5)**
30. Tumble hitstun = 0.4 × KB → the speed-up (balloon knockback): shorter hitstun, faster first frames | [02] | SURE (rule), LIKELY (routine)
31. Hitstun cancel absent → air dodge from 39 under 2.5 u, aerial from 44 under 2.0 u | [02] | SURE (frames' off-by-one unverified)
32. Sideways flick ends TUMBLE → removed | [02] row 20 | UNSURE that Ultimate has it, so not built (unverified)
33. Hitlag squeezed above 15 and at least 5 → no squeeze, no minimum | [02] | SURE
34. No player-count factor → ×0.925 (3) and ×0.862 (4) above 10 frames | [02] | SURE
35. No crouch-cancel hitlag → ×0.67 for both, victim's cap 20 | [02] | SURE
36. Shield hitlag → ×0.67, the hitbox multiplier at least 1 | [02] | SURE
37. Hitlag = the larger of the old and the new → set to the new (largest of this frame) | [ME] N7 (Melee) | unverified for Ultimate

**DI, LSI, SDI (§6.7)**
38. DI 10° in whole degrees → 9.74° in hundredths, stick read 24 to 120, clamped at the keyboard corners | [02] | SURE (9.74), LIKELY (stick reading)
39. No LSI → ×1.095 up, ×0.92 down, none at 65° to 115° and 245° to 295° | [02] | SURE
40. No SDI → 2 u per push, a push every 4 frozen steps from the second, line 0.7, flat on the ground | [02] | SURE (0.7 LIKELY)
41. ASDI: none in wave 1, because no wave-1 hit has a trigger | [02] | SURE
42. `di_max` 10 (degrees) → 974 (x100) | [02] | SURE

**Hit resolution (§5)**
43. Point test each frame → the sweep between frames; none on a hitbox's first frame | [09] | SURE (sweep), UNSURE (first frame: unverified)
44. A touch of any depth hits → a glancing blow (under 0.1 u) misses | [09] | SURE
45. Respawn invincibility (new): the hit connects, the attacker freezes, the target is untouched | [09] | SURE
46. Same-frame hits on one target: both damages, larger launch → one P for all, largest KB wins, lower attacker on a tie | [MH] (Melee) | unverified for Ultimate
47. A hit on a flying fighter replaces his launch → stacking: under 0.5× nothing, 0.5 to 0.9 the angle turns, else replace | [02] | SURE
48. Facing unchanged → the victim turns to face the attacker | [MH] | unverified for Ultimate
49. No ledge lockout after a hit → `ledge_cooldown = 30` on every hit | [06] | SURE (30), LIKELY (every hit)
50. Any fighter above the top line is KO'd → only one launched upward faster than 2.4 u | [08] | SURE (rule), LIKELY (number)
51. The KO check moves from §5 step 6 to step 8 (hitlag and stale queues come first) | own | —

**Tuning, data, tests**
52. `ground_bounce` 800 kept, now marked unverified | [02] UNSURE, [05] LIKELY | unverified
53. `bounce_hold` 2 (new) | [05] (2 to 20) | unverified
54. KB and KO columns of §3.2 and "About KO %" recomputed (KO test 133 → 128) | model | —
55. Examples 1, 2, 4 recomputed in the new units; Example 3 is the hitlag only; Example 5 added | model | —
56. Tests: 21 revised, 24 new, 1 extended in `test_match.gd`, and the KO test's `p × 1000` (B.7). None of them exists yet, so no built test changes | — | —

---

## D. Questions for the other parts, and the owner's decisions

**Defence part**
1. D is now in thousandths of a % (§6.1). Your §6.6 formulas take it in tenths (the shieldstun `s = D * shieldstun_factor * t / 10000 * M / 100`, the rebound `D * shield_rebound / 100`): divide by 100 more, or name the scale. Example 3's shield damage comes from D = 15750.
2. Your §6.6 keeps the larger of the old and the new hitlag; §5 step 6 here sets it (Melee's rule; Ultimate's not found). One rule for both, please. I propose "set", so a shield hit and a body hit on one frame resolve the same way.
3. Angles are in hundredths: the air dodge direction becomes `Fixed.iatan2(-_sy, _sx)` (any hundredth, not `iangle` in whole degrees), its `el` limits ×100, the lock angles 0 or 18000 and 23000 to 31000, the lock slide `kb_angle = 0 if c >= 0 else 18000`.
4. The 32° rule: [02] (SURE) turns a **hitbox** angle of 0 into 32° from 120 KB, and never turns 180. Your line "the angle becomes 32 (148 if it was 180)" reads the world angle. Proposed: take it from §6.3 (`launch_angle` before `world_angle`), so a left-facing hit with hitbox angle 0 goes to 14800, and a hitbox angle of 180 stays. Your `test_a_strong_flat_hit_on_a_lying_fighter_launches_at_32` then asserts 3200, or 14800 when A faces left. ([05] says both 0 and 180 turn, LIKELY; the SURE source wins.)
5. `test_tumble_lands_in_knockdown_then_gets_up` needs a TUMBLE landing that does not bounce: `kb_speed` under 428, or `stun` 0, or `state_frame` under 3 (the setup of `test_floor_bounce_in_hitstun`).
6. A directional air dodge sets `kb_from = 0` (B.5), so stacking never compares a hit with the dodge's push.
7. DIZZY's "whole %" is now `percent / 1000`.
8. §5 sets `rebound = 0` only on a new launch. Should a hit that leaves the launch alone (stacking) clear it too?

**Controls part**
1. `short_hop` is in §7 (B.5). Please set it at take-off: 1 on a short hop, 0 on a full hop.
2. Done: `mini(charge, charge_max)` (§6.1), and `test_charge_damage` has "180 gives 21000" (the new units).
3. Done: DI, LSI and SDI never spend `x_age` or `y_age`.
4. Done: your §4.6 B.1 line is in this part's §4.6.
5. `test_presses_age_during_hitlag`: Example 1's `fsmash` now freezes both for **16**, not 15. `test_a_shield_held_through_hitstun_air_dodges_when_it_ends` still works: `fsmash` at 100 % frees him before `state_frame` 39, so the hitstun cancel never comes into it.
6. The hitstun cancel (TUMBLE row) uses the air dodge press and the aerial press exactly as in AIR, through the buffer. Please confirm your §2.3 rules apply unchanged.

**Boxes-data part**
1. Each hitbox needs a `flip` (§3.1, `Hitbox.flip` in §8.3; forward by default). Ultimate's pattern [02]: jabs, `dash_attack`, `ftilt`, `fsmash`, `fair` forward; `bair` backward; `utilt`, `dtilt`, `usmash`, `dsmash`, `nair`, `uair`, `dair` by position. Re-express two angles: `bair` 142 → 38 backward, `dsmash` id 1 150 → 30 by position. B.2's columns assume this.
2. Please measure the §3.2 play paragraphs ("Jabs", "Tilts", "Low %") and targets 4 and 5 again with §6 as corrected: low-% slides are about half as long, mid hits freeze about 1 frame longer, and a repeated move is weaker.
3. Example 2's built hitbox stays (`jab1`'s dictionary with 25 / 361 / 25 / 20).
4. The loader's angle check stays in whole degrees (0 to 359, or 361); the sim multiplies by 100.

**Movement-ledge part**
1. §5 needs `invincible()` (§8.1): the respawn invincibility after leaving the platform (Ultimate's 60 to 120 frames, [09]). Which field holds it?
2. A landing and a ledge grab set `short_hop = 0` (your code).
3. Every hit sets `ledge_cooldown = 30` and ends a ledge hold (`ledge = −1`). Your grab test must read `ledge_cooldown` in TUMBLE too.
4. No air friction while `kb_speed > 0` (§4.3), in your air physics.
5. `ledge_intangibility()` reads `percent / 1000`.
6. The landing test and the push out of the platform gain the TUMBLE bounce branches (§4.6 C7.5 and C7.6). They read `px` and `py` as today.

**Scope-rest part**
1. The top line rule (§5 step 8, §1.3) changes `Stage.outside_blast_zone()`: it now needs the fighter's `kb_speed` and `kb_angle`. Word it in §8, or leave it inside §5?
2. §14 targets 6, 9, 10 and the KO test are in B.11. Targets 4 and 5 wait for the boxes-data part's measurement.
3. §1.1, §1.2 and §1.3 lines are in B.1.
4. Ultimate shows floor and wall bounces (a puff of dust). Add a `bounce` event (`player`, `x`, `y`, `surface`), or let the view read the state change?
5. The HUD shows the % with one decimal from thousandths. Ultimate's screen flash comes at 160 KB, the MVP's at 150 (research 08): yours.

**Only the owner can decide**
1. **The 1v1 rule is on whenever exactly two fight**, CPU matches included, as in Ultimate. The % climbs 1.2 times as fast, so a Life takes about a sixth fewer hits; knockback at a given % does not change.
2. **Low-% smashes may become punishable on hit** (target 4), because Ultimate's slides are shorter. Fix it in the data (more `bkb`, shorter tails), or accept it as Ultimate's behaviour?
3. **Same-frame hits and the hitlag rule follow Melee** until Ultimate's are found. They only matter when two hits land on one frame.
4. **One hurtbox per fighter** until wave 2 builds per-part ones from the rig.
5. KOs off the top now come later (`usmash` 130, was 124) because the top line needs an upward launch. They stay inside target 6.
6. The defence part's lying rules (forced getup after 220 frames, no getup options in wave 1) and its `getup_invuln` (Ultimate's 22 of 29, which target 9 does not allow) are theirs to put to you.

---

## Still unverified

Each is tunable, or one place in the text:

1. `ground_bounce` 800 (×0.8; SmashWiki suggests ×0.95, the in-flight floor bounce is ×0.9).
2. `bounce_hold` 2 (Ultimate holds for 2 to 20 frames by a rule not known).
3. A bounce cuts the hitstun **left** by ×0.8 ([05]), not the first amount ([02]).
4. Several hits on one target in one frame: Melee's order (all damage first, one P, the largest KB launches).
5. Hitlag is set to the new value, not kept at the larger (Melee).
6. The victim turns to face the attacker (Melee).
7. Gravity comes before the move on a launch's first frame (C's model puts it after).
8. The vertical-launch band counts both ends (7000 and 11000).
9. After hitstun, a fall faster than `fall_max` slows by `gravity` per step.
10. Hitstun reads the KB after `launch_rate` (C reads it before).
11. No sweep on a hitbox's first frame.
12. No sideways flick out of TUMBLE.
13. The hitstun cancel at `state_frame` 39 and 44: Ultimate's frames 40 and 45, counted from the hit frame.
14. An air jump ends `short_hop`, and with it the ×0.85.
15. A downward hit on a standing fighter that does not tumble keeps its sideways part as a slide.
16. The top line compares the launch's upward speed (Ultimate does not say which speed; Melee uses the launch).
17. The one 14 × 40 hurtbox stands in for Ultimate's per-part capsules.

# Parity 09: hitboxes, hurtboxes and clanking

Research for the parity pass (2026-12-07): what Smash Ultimate does with hitboxes, hurtboxes, protective states (intangible, invincible, armour) and attacks that meet, with its numbers in its own units and frames. Rules only. A character's name appears only where a source uses that move as its example.

**Confidence.** SURE: a source states it for Ultimate, or for the whole series with no exception for Ultimate. LIKELY: stated for Smash 4, given as vanilla in a mod's changelog, or read from the game's own script vocabulary (constant names and values). UNSURE: inferred, or seen only in Melee's decompiled code (read for mechanism only; Ultimate wins where they differ).

**Units.** u = Ultimate distance unit; 1 u = 2.092 px = 535.6 sub-px (COMBAT §0). Frames are Ultimate's (counted from 1) unless a row says MVP frames.

**Sources** (the short names used in the tables):

| Short name | URL |
|---|---|
| ssbwiki.com/&lt;Page&gt; | `https://www.ssbwiki.com/<Page>`: Hitbox, Hurtbox, Priority (`/Rebound` and `/Phantom_hit` redirect to Priority and Glancing_blow), Transcendent_priority, Armor, Intangibility, Invincibility, Revival_platform, Angle, Autolink_angle, Hitlag, Shield, Glancing_blow. Read as pages and as raw wikitext (`index.php?title=<Page>&action=raw`) |
| ufd/smash | https://ultimateframedata.com/smash (its notes on reading hitbox data) |
| lua_const | The game's script constant names and values, as listed by the skyline-smash modding library: https://github.com/ultimate-research/skyline-smash/blob/master/src/lua_const.rs |
| smash-script | The argument list of Ultimate's hitbox command (`ATTACK`) and hurtbox commands in the smash-script modding library: https://github.com/blu-dev/smash-script/blob/master/src/macros.rs |
| HDR, WuBor | The vanilla side of two mods' changelogs: https://hdr-development.github.io/hdr-website/print.html, https://wuboyth.github.io/The-WuBor-Patch/print.html |
| calc | rubendal's SSBU-Calculator: https://github.com/rubendal/SSBU-Calculator/blob/gh-pages/js/formulas.js |
| modpack | The Ultimate Training Modpack's hitbox display: https://github.com/jugeeya/UltimateTrainingModpack/blob/main/src/hitbox_visualizer/mod.rs |
| melee | The Melee decompilation, https://github.com/doldecomp/melee: `src/melee/ft/ftcoll.c`, `src/melee/lb/lbcollision.c`. Mechanism only |

---

## 1. Rules and numbers

### 1.1 Shapes and the sweep

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Hitbox shape | A sphere (a bone, an offset from it, a radius called "size") or a capsule: the same with an optional second offset point, the radius swept between the two points | ssbwiki.com/Hitbox; smash-script (`ATTACK` takes x, y, z and optional x2, y2, z2) | SURE |
| Hurtbox shape | Spheres and capsules too, each fixed to a bone, so they move with every animation | ssbwiki.com/Hurtbox, ssbwiki.com/Hitbox | SURE |
| Third dimension | Hitboxes and hurtboxes meet in all three dimensions, even on a flat stage | ssbwiki.com/Hitbox | SURE |
| Sweep (interpolation) | Under most conditions a hitbox occupies where it is now, where it was one frame earlier and the straight line between, whatever the animation did in between, so a fast hitbox can't skip a target | ssbwiki.com/Hitbox | SURE |
| Sweep exceptions | Stretched hitboxes (Brawl onward) don't sweep. Whether every two-point hitbox in Ultimate counts as "stretched" isn't stated. On its first frame a hitbox has no previous position, so presumably no sweep | ssbwiki.com/Hitbox | SURE / UNSURE |
| Hurtboxes don't sweep | A fast-moving fighter can pass through a slow or still hitbox unhurt | ssbwiki.com/Hitbox, ssbwiki.com/Hurtbox | SURE |
| Contact test | Capsule against capsule: the closest distance between the two segments against the sum of the radii (a sphere is a capsule of length 0) | melee (`lbcollision.c`) | UNSURE (Melee) |
| Glancing blow | A hitbox that reaches less than 0.1 u into a hurtbox does not connect: small sparks and a quiet sound, no damage, no freeze for the defender, and it counts as not hitting, so the move can still connect on a later frame. "Unchanged from Brawl" in Smash 4 and Ultimate (WuBor lists removing them, so vanilla has them). Ours: 0.21 px, 54 sub-px | ssbwiki.com/Glancing_blow; WuBor | SURE |
| Hitboxes during hitlag | A frozen attacker's hitboxes stay out and can hit fighters other than the one he hit | ssbwiki.com/Hitlag | SURE |

### 1.2 Hurtboxes

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Parts | Every hurtbox has a part: head, body, legs, or "etc" (other). A hitbox carries a part mask that limits which parts it can hit (constants `COLLISION_PART_MASK_HEAD` 0x10, `_BODY` 0x9, `_LEGS` 0xC, `_ETC` 0x2, combinations, `_ALL` 0x1F) | ssbwiki.com/Hitbox (collision part, Ultimate); lua_const | SURE |
| What parts change | Which hitboxes can reach them (one special move uses the mask to deal extra damage on head hits). No general damage multiplier by part was found | ssbwiki.com/Hitbox | SURE / UNSURE (no general multiplier) |
| Height | Each hurtbox also has a height, low, centre or high (constants 0, 1, 2), which picks the low, middle or high flinch animation. A hitbox can force the height whatever it hits (the "set attack height" flag, used by most down tilts and angled forward tilts) | ssbwiki.com/Hitbox, ssbwiki.com/Hurtbox; lua_const (`HIT_HEIGHT_*`, `ATTACK_HEIGHT_*`) | SURE |
| Status per hurtbox | Normal, invincible, intangible ("XLU") or off; a move's script sets it for the whole body, by bone, or by hurtbox number | lua_const (`HIT_STATUS_NORMAL` 0, `_INVINCIBLE` 1, `_XLU` 2, `_OFF` 3); smash-script (`WHOLE_HIT`, `HIT_NODE`, `HIT_NO`) | LIKELY |
| Count and size | Not published. Ultimate's training display draws only the parts of a hurtbox that overlap the model, not its true shape | ssbwiki.com/Hurtbox | not found |
| Shield poke | A shield bubble shrinks as it weakens and can leave hurtboxes outside it; a hitbox that reaches one hits normally (full knockback) and the fighter is out of shield | ssbwiki.com/Shield | SURE |

### 1.3 Intangible, invincible, armour

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Intangible | The hurtbox can't be hit at all: no damage, no hitlag for anyone. The hit isn't used up: a hitbox still out when the intangibility ends can hit | ssbwiki.com/Intangibility | SURE |
| Intangible attacker | Intangibility covers hurtboxes only; the fighter's own hitboxes still hit (moves are made intangible so that they land without trading; ledge attacks hit while intangible) | ssbwiki.com/Intangibility; reference §3 | SURE |
| Invincible | Attacks connect: the attacker takes his normal hitlag; the target is otherwise unaffected (no damage, knockback, hitstun or freeze) and can punish the frozen attacker. The hit is used up: the move won't connect once the invincibility ends (Brawl was the exception) | ssbwiki.com/Invincibility | SURE |
| Per part | Both states can cover the whole body or single parts (the head during some up tilts, the arms during some moves) | ssbwiki.com/Intangibility, ssbwiki.com/Invincibility | SURE |
| Training colours | Intangible parts blue, invincible parts green | ssbwiki.com/Intangibility, ssbwiki.com/Invincibility; ufd/smash | SURE |
| Common sources | Intangible: rolls, spot dodge, air dodge, ledge grab and ledge getups, techs, floor getups, parry, the shield-break launch, the respawn platform itself. Invincible: the 60 to 120 frames after leaving the respawn platform (fewer the longer you waited), and some moves | ssbwiki.com/Intangibility, ssbwiki.com/Invincibility, ssbwiki.com/Revival_platform | SURE |
| Armour | The fighter takes hitlag and damage, but doesn't flinch and takes no (or reduced) knockback | ssbwiki.com/Armor | SURE |
| Armour kinds | Super armour: infinite. Damage threshold: holds while a hit's damage stays under a % threshold. Knockback threshold: holds while knockback stays under a threshold in units, either subtracting the threshold from the knockback or giving full knockback once passed. The game's modes: `ALWAYS` 1, `REACTION_VALUE` 2, `DAMAGE_POWER` 3, `DAMAGE_POWER_COUNT` 4 (meaning of the last unknown). Ultimate's own tips call all of them super armour; players say "armour" or "heavy armour" for the threshold kinds | ssbwiki.com/Armor; lua_const (`DAMAGE_NO_REACTION_MODE_*`) | SURE / LIKELY (mode mapping) |
| Thresholds and 1-on-1 | A damage threshold compares damage before the 1-on-1 ×1.2. Several hits: (earlier hits' base damage × 1.2) + this hit's base damage > threshold breaks it. Knockback thresholds ignore the ×1.2 (knockback is worked out first) | ssbwiki.com/Armor | SURE |
| What beats armour | Grabs ignore all armour. A hitbox flag, force knockback, ignores any armour (counterattacks, most Final Smashes). Windboxes still push an armoured fighter. Multi-hits can break single-hit armour | ssbwiki.com/Armor, ssbwiki.com/Hitbox | SURE |
| Piercing | A special property that lets a hitbox ignore invincibility (in the property table for all games; no Ultimate example given) | ssbwiki.com/Hitbox | LIKELY |

### 1.4 Which hitbox lands, and how often

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Lowest ID | When several hitboxes of one move connect on the same frame, the lowest ID registers | ufd/smash; ssbwiki.com/Hitbox | SURE |
| Parts (groups) | Hitboxes in different parts are separate: each part can hit the same target, even on the same frame. Most moves put every hitbox in part 0. Mixing parts can give odd knockback or shield results | ufd/smash; ssbwiki.com/Hitbox; smash-script (`ATTACK`'s 2nd field) | SURE |
| Masks first | A hitbox that can't hit this target (situation, part, prone) is skipped for it, so the next ID can land. A shield counts as both grounded and airborne; where ground-only and air-only hitboxes overlap it, the lowest ID hits the shield | ssbwiki.com/Shield | LIKELY |
| Once per target | Each part hits each target once per move. Repeats come from a rehit rate, from the script removing and re-creating the hitboxes (the "hitbox loop", how most multi-hits without a rehit rate work), or from switching a hitbox's hit bits off and on in gaps (Smash 4 onward) | ssbwiki.com/Hitbox | SURE |
| Rehit rate | Per hitbox, in frames: if not 0, the hitbox may hit the same target again after that many frames; 0 = once. Vanilla examples: a throw's drill hitting every 5 frames (WuBor's vanilla side), a spinning aerial at rehit 0 that loops instead (HDR's vanilla side) | ssbwiki.com/Hitbox; WuBor; HDR | SURE / LIKELY (examples) |
| Rehit bookkeeping | Melee keeps a list of victims per hitbox, each entry with its own countdown | melee (`lbcollision.c`) | UNSURE (Melee) |
| Two hits on one target in a frame | Melee: all the damage adds up, the hit with the highest knockback sets the launch, an earlier entry wins a tie; shield damage keeps the largest | melee (`ftcoll.c`) | UNSURE (Melee); Ultimate not found |
| Keeping a target in a multi-hit | Autolink angles. 367 (the most common): launch speed = the attacker's momentum + 20 % of the gap between hitbox and target, worked out after hitlag; a grounded target goes at 80°; speed capped at 3 for 5 frames, vertical speed at −1. 366: pulled to the hitbox centre for 5 frames, then the attacker's movement. 365: 50 % of the attacker's momentum. 363: the attacker's direction, speed unchanged. 368: a position vector (bone, x and y offset, a number of frames) pulls the target to that point within those frames | ssbwiki.com/Autolink_angle | SURE (368: the page calls itself incomplete) |

### 1.5 Hitbox fields and flags

Ultimate's hitbox command takes, in order (smash-script; SURE): id, part, bone, damage, angle, knockback growth, set knockback, base knockback, size, x, y, z, optional x2, y2, z2, hitlag multiplier, SDI multiplier, clank kind, flipper ("LR check"), set weight, shield damage, trip chance, rehit rate, reflectable, absorbable, flinchless, disable hitlag, direct, ground/air mask, hit bits, part mask, friendly fire, effect, sound level, sound kind, region.

| Field or flag | Ultimate | Source | Confidence |
|---|---|---|---|
| Clank kind | `ON`: clanks and rebounds normally. `THRU`: clanks but never rebounds (a "trample"). `OFF`: can't interact with other hitboxes at all (transcendent). A fourth constant, `NO_STOP`, exists; meaning unknown | ssbwiki.com/Hitbox (names ON, OFF, THRU); lua_const (`ATTACK_SETOFF_KIND_OFF` 0, `_ON` 1, `_THRU` 2, `_NO_STOP` 3) | SURE / UNSURE (NO_STOP) |
| Flipper | Decides whether the launch goes the attacker's way or the opposite. Default: away from the attacker, judged by the two fighters' positions, not by where the hitbox or hurtbox is. Forward: all jabs, almost all dash attacks, forward tilts, forward smashes, forward aerials. Backward: all back aerials. Constants: `POS` 0, `SPEED` 1, `LR` 2, `F` 3, `B` 4, `PART` 5, `BACK_SLASH` 6 (launches without turning the target around), `LEFT` 7, `RIGHT` 8 | ssbwiki.com/Angle, ssbwiki.com/Hitbox; lua_const (`ATTACK_LR_CHECK_*`) | SURE (uses) / UNSURE (what SPEED, LR, PART, LEFT, RIGHT do) |
| Ground/air mask | Hits grounded targets only, airborne only, or both (`G` 1, `A` 2, `GA` 3); a separate bit (`IGNORE_DOWN`) makes it skip a fighter lying on the floor, used for burying hits | ssbwiki.com/Hitbox; lua_const (`COLLISION_SITUATION_MASK_*`) | SURE |
| Part mask | Which hurtbox parts it can hit (§1.2) | as §1.2 | SURE |
| Shield damage | Extra damage to shields, usually 0, may be negative (most projectiles since 3.0.0). It is multiplied by the 1.19 shield constant too, so a shield loses (damage + shield damage) × 1.19. Unblockable is this field set to "no" | ssbwiki.com/Shield, ssbwiki.com/Hitbox | SURE (the exact order LIKELY) |
| Set knockback, set weight | Set knockback: the same launch at any %. Set weight: knockback as if every target weighed 100 | ssbwiki.com/Hitbox; reference §9 | SURE |
| Flinchless | No hitstun and no hitlag; the knockback only pushes or pulls (a windbox) | ssbwiki.com/Hitbox | SURE |
| Disable hitlag | Still in the command, no longer used in Ultimate | ssbwiki.com/Hitbox | SURE |
| Direct or indirect | Changes shieldstun from Smash 4 on (and parry hitlag, reference §6) | ssbwiki.com/Hitbox | SURE |
| Hit bits | What it can touch: fighters, enemies, items, stage objects, the floor (`COLLISION_CATEGORY_MASK_*`) | ssbwiki.com/Hitbox; lua_const | SURE |
| Rehit, reflectable, absorbable, trip chance, friendly fire, effect, sound, region | As named | ssbwiki.com/Hitbox | SURE |
| Flags set by the script | Hitstun modifier and shieldstun multiplier (a glitch can apply them to all the move's hitboxes until changed), position vector, force knockback, set attack height, critical hit (zoom), no finish camera, disable tech, grab armour, angle modifier, freeze multiplier | ssbwiki.com/Hitbox | SURE |
| How many at once | The training modpack reads 8 hitbox slots per fighter (ids 0 to 7) | modpack | UNSURE |

### 1.6 When two fighters' hitboxes meet

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Grounded against grounded | Two hitboxes of grounded attacks that touch clank, freezing both fighters. Within 9 % damage of each other: both moves end and both fighters rebound. More than 9 % apart: the stronger move continues, the weaker ends and its fighter rebounds | ssbwiki.com/Priority | SURE |
| Which damage | Compared after most damage multipliers, before the 1-on-1 ×1.2 | ssbwiki.com/Priority | SURE |
| Aerials | An aerial never clanks with grounded attacks or other aerials: both hitboxes stay out and both can hit (a trade). The rule is about attacks made in the air (the page's Brawl notes include airborne specials; Melee's code checks that both fighters are grounded) | ssbwiki.com/Priority; melee | SURE (aerials) / LIKELY (airborne specials) |
| Projectile against grounded attack | The attack more than 9 % stronger: the projectile is destroyed, the attack continues. Within 9 %: the projectile is destroyed and the attack ends in rebound. The projectile at least 9 % stronger (the page's wording here): the attack rebounds and the projectile continues, usually hitting next frame | ssbwiki.com/Priority | SURE |
| Projectile against aerial | Aerials can clank with projectiles: the aerial freezes for the stronger hit's hitlag, then carries on (never a rebound); the projectile is destroyed unless it does more than 9 % more | ssbwiki.com/Priority | SURE |
| Projectile against projectile | The weaker is destroyed; the stronger is destroyed too unless it does 9 % more | ssbwiki.com/Priority | SURE |
| Transcendent (`OFF`) | Can't clank with anything, even other transcendent hitboxes: transcendent grounded attacks trade with grounded attacks and can't cancel projectiles; transcendent projectiles pass through projectiles and don't clank with aerials or grounded attacks. Since 9.0.0 many rapid jabs and their finishers are transcendent, so the finisher can't be cancelled | ssbwiki.com/Transcendent_priority, ssbwiki.com/Priority | SURE |
| Trample (`THRU`) | Clanks but never rebounds: the animation plays on as if nothing met it. Its clanked hitbox still counts as blocked against the other clanker unless the trampling move was more than 9 % stronger. A clank blocks only the current hit, so a later hit of a trampling multi-hit can still connect | ssbwiki.com/Priority (`/Rebound` redirects there), ssbwiki.com/Hitbox | SURE |
| Clank freeze | Each clanking fighter freezes for the hitlag of the stronger attack (by %); the electric ×1.5 applies to a fighter only if his own hitbox is electric. All his hitboxes are off during the freeze | ssbwiki.com/Priority | SURE |
| Rebound length | ⌊(d + 4) × 15/8⌋ frames, d = the stronger hitbox's damage, the same for both fighters, at most 58 (reached at 27 %). So two rebounding fighters act on the same frame, unless one had the electric freeze. (Smash 4 used each fighter's own damage) | ssbwiki.com/Priority | SURE |
| Clank frame | The two clankers can't hit each other on the frame of the clank. A stronger move that continues can hit the loser from the next frame if it is still out. Until the rebound begins, a clanking attack can still hit bystanders | ssbwiki.com/Priority | SURE |
| During rebound | The fighter can't act until it ends and can be hit, usually by the move that kept going | ssbwiki.com/Priority | SURE |
| Trade | When nothing clanks (an aerial, a transcendent hitbox, or two hitboxes that don't touch each other) and each hitbox reaches the other's hurtbox, both hits land | ssbwiki.com/Priority | SURE |
| Grab against attack | Hitboxes beat grabs in Smash 4 and Ultimate. The Armor page details the case of a grab connecting with an armoured attacker's active hitbox: the grabber takes the hit's full damage and knockback, the grabbed fighter is released with 3 %. Two grabs cancel each other: 1 % each, both rebound | ssbwiki.com/Priority, ssbwiki.com/Armor | SURE |
| Props | A few attacks from props or summoned objects collide with attacks but only cancel projectiles within 9 %, and always lose to regular hitboxes | ssbwiki.com/Priority | SURE |

### Notes

**N1. A clank, in order.** Steps 1 to 6 are Ultimate's rules above (SURE); the placement of the clank pass before shields and hurtboxes in step 7 is Melee's code (UNSURE), and it is what makes the clank-frame rule hold.
1. Find pairs of active hitboxes of different fighters that touch. (Whether this test uses the sweep: not found.)
2. A pair can clank only if neither hitbox is `OFF`, and the case allows it: two grounded attacks; a projectile against anything; an aerial only against a projectile.
3. Compare the damages d1 and d2 (after staleness, charge and the like, before the 1-on-1 ×1.2). |d1 − d2| ≤ 9: both lose. Otherwise the weaker loses.
4. A losing grounded attack with `ON` ends and its fighter rebounds. A `THRU` attack plays on, but its clanked hit is blocked against the other clanker unless it was more than 9 % stronger (its later hits are not blocked). A losing projectile is destroyed. An aerial never rebounds: it freezes and carries on.
5. Every clanking fighter freezes for the stronger attack's hitlag (×1.5 for a fighter whose own hitbox is electric), with all his hitboxes off.
6. A rebound lasts ⌊(d_stronger + 4) × 15/8⌋ frames, at most 58, for both.
7. On the clank frame the two clankers are not tested against each other's hurtboxes or shields; each can still hit a third fighter that frame. The winner can hit the loser from the next frame.

**N2. One frame's hit detection, in order (proposed).** Order from Melee's code (UNSURE); every rule inside a step is Ultimate's (SURE).
1. Each active hitbox: its shape now plus its sweep from last frame's position.
2. Clanks (N1).
3. For each attacker and each other fighter: skip an intangible hurtbox; skip a target this part has already hit (unless the rehit timer has run out); skip hitboxes whose ground/air mask, prone bit or part mask rule the target out. Test the shield bubble first, then hurtboxes. Per part, the lowest ID that connects at least 0.1 u deep is the hit.
4. An invincible hurtbox: the hit connects (attacker hitlag, the hit is used up) and does nothing else.
5. Apply every hit found: a trade lands both.

**N3. Clanks with the MVP's moves** (damage from MVP §3.2; hitlag by Ultimate's standard formula, N5):
- `jab1` against `jab1` (2.5 % each): both rebound. Freeze ⌊2.5 × 0.65 + 6⌋ = 7 frames, rebound ⌊6.5 × 15/8⌋ = 12 (11 if d is rounded down first: not found).
- `ftilt` against `dash_attack` (9 % each): both rebound. Freeze ⌊11.85⌋ = 11, rebound ⌊13 × 15/8⌋ = 24.
- `fsmash` sweetspot (15 %) against `ftilt` (9 %): 6 apart, both rebound. Freeze 15, rebound ⌊19 × 15/8⌋ = 35.
- `fsmash` sweetspot against `jab1`: 12.5 apart, the smash continues. Both freeze 15; the jabber rebounds 35 frames and the smash can hit him from the next frame while it is still out.
- Full-charge `fsmash` (21 %) against `dsmash` front (11 %): 10 apart, the smash continues. Freeze 19, the loser rebounds ⌊25 × 15/8⌋ = 46.
- Any aerial against a grounded jab: no clank; each can hit the other.

**N4. The flipper with the MVP's moves.** Ultimate's choice would be: `jab1` to `jab3`, `ftilt`, `fsmash`, `dash_attack`, `fair` forward; `bair` backward; `nair`, `uair`, `dair`, `utilt`, `dtilt`, `usmash`, `dsmash` by position (the angle is mirrored when the target stands on the attacker's left, whatever the facing). The MVP's `bair` angle of 142 under facing-mirroring already equals Ultimate's backward flipper with 38. Facing-mirroring differs from the position flipper only for a target whose centre is behind the attacker's: of the MVP's hitboxes (§3.2), `nair` (centred on him), `uair`, `dair` id 1, `utilt` id 0 and `usmash` id 0 reach there, and launch such a target forward where Ultimate launches it backward (a small change at the near-vertical 85 and 88). `dsmash`'s back hit (x −22, angle 150) already launches backward; `dtilt` reaches behind the centre only at its very edge. What Ultimate does when both fighters stand at exactly the same x: not found.

**N5. Found outside this topic** (for the owners of those topics):
- **Hitlag is not compressed in normal play.** The ⌊x × 0.3 + 10.5⌋ step above 15 frames applies only when Spirits are on in the rules (in training mode only when a spirit is equipped); normal play uses ⌊(d × 0.65 + 6) × h × e × s⌋ (h the hitbox's hitlag multiplier, e electric ×1.5, s shield ×0.67, as `smash_ultimate.md` §5 lists them), then the player-count factor beyond 10 frames, then crouch, capped at 30 (20 for a crouch-cancelling victim) ([/Hitlag](https://www.ssbwiki.com/Hitlag), raw text; the calculator also caps only with Spirits on, at 16). SURE. A 30 % hit freezes 25 frames, not 18. Affects `smash_ultimate.md` §5, COMBAT §4.5, MVP §6.5 and §14 target 10, and the clank freeze above.
- **Respawn protection is invincibility.** On the platform: intangible. After leaving it: invincible (hits connect, the attacker freezes). `smash_ultimate.md` §8 and COMBAT §4.10 call the second part intangibility. SURE.
- **The clank frame protects only the two clankers from each other**; `smash_ultimate.md` §5 ("nobody can be hit") and COMBAT §4.7 ("nobody can be hit by a clanking hitbox") are wider than Ultimate. COMBAT §4.7 should also say the rebound uses the stronger hitbox's damage for both, and give the separate projectile and aerial cases (§1.6).
- **Grabs (WuBor's vanilla side):** vanilla grab boxes don't reach an opponent behind the grabber, and grabs have separate ground-only and air-only grab boxes. LIKELY.

---

## 2. Where docs/MVP.md differs from Ultimate

| § | MVP says | Ultimate does | Confidence |
|---|---|---|---|
| §1.2, §5 step 5 | Clanking and rebound are left out: two attacks that meet both land | Grounded attacks whose hitboxes touch clank: within 9 % both freeze for the stronger hit's hitlag, then both rebound ⌊(d + 4) × 15/8⌋ frames (max 58); more than 9 % apart, the stronger continues. Only aerials, transcendent hitboxes, or hitboxes that don't touch each other trade | SURE |
| §10 `test_trade_both_get_hit` | Two fighters who hit each other on the same frame both take the hit | Only when their hitboxes don't clank. Two grounded attacks whose hitboxes overlap clank, and neither is hit by the other that frame | SURE |
| §1.2, §5 "Hurtbox", §8.1 `hurtbox()` | One 14 × 40 px box from the feet, the same in every state | Spheres and capsules on bones, each with a part (head, body, legs) and a height (low, centre, high), moving with every animation, so crouching, attacking and dodging change what can be hit | SURE (sizes not found) |
| §1.2, §3.1 (`x`, `y`, `r`), §8.3 `Hitbox` | Circles at a fixed offset from the feet; no sweep between frames | Spheres or capsules (an optional second point) on bones; each hitbox also covers last frame's position and the line between (stretched ones excepted) | SURE |
| §5 "Overlap test" | Touching counts (distance ≤ R) | A contact less than 0.1 u deep (0.21 px, 54 sub-px) is a glancing blow: sparks, no damage, no freeze, and not counted as a hit | SURE |
| §4.3 and §8.1 `intangible()`, §5 step 4, with M1's respawn `invuln`; §10 `test_intangible_fighters_are_not_hit` (lists Respawn) | The 60 to 120 frames after leaving the respawn platform are intangibility: no hit, no hitlag, no mask bit | Invincibility: the hit connects, the attacker gets his normal hitlag, the move's hit on that fighter is used up; he takes no damage, knockback, hitstun or freeze. On the platform he is intangible, as in the MVP | SURE |
| §4.2, §8.1 | Protection is whole-body intangibility only; no invincible or armoured state | Each hurtbox can be normal, invincible, intangible or off on its own; armour (super, damage threshold, knockback threshold) is separate. No MVP move needs them; the respawn row above does | SURE |
| §11 Track D, overlay (F1) | Hurtboxes blue when intangible | Blue for intangible parts, green for invincible parts | SURE |
| §6.3 "To world space" | Every angle mirrors with the attacker's facing, which is Ultimate's "forward" flipper on every hitbox | Each hitbox has a flipper: forward only for jabs, almost all dash attacks, forward tilts, forward smashes and forward aerials; backward for back aerials; the rest launch away from the attacker by position. So `nair`, `uair`, `dair` id 1, `utilt` id 0 and `usmash` id 0 launch a target behind the attacker's centre forward, where Ultimate launches it backward; `dsmash`'s back hit already agrees (N4) | SURE |
| §5 step 4, §7 `hit_mask`, §1.2 (multi-hits) | The lowest overlapping id is the hit; one hit per target per move | The lowest ID per part; separate parts can hit on the same frame; rehit rates and re-created hitboxes give repeat hits. Same result for the 15 single-hit MVP moves, but the format can't express Ultimate's multi-hits | SURE |
| §3.1, §8.3 (fields; `angle` 0 to 359 or 361) | 13 fields per hitbox | Ultimate's hitbox also carries part, set knockback, clank kind (normal, no rebound, transcendent), flipper, ground/air mask with a not-prone bit, hurtbox-part mask, extra shield damage or unblockable, rehit rate, set weight, SDI multiplier, flinchless, direct or indirect, hit bits; script flags for hitstun and shieldstun modifiers, attack height, force knockback, disable tech, critical zoom; and angles 362 to 368 | SURE |
| §6.6 | `shield_hp -= D * shield_damage` (D × 1.19) | (D + the hitbox's own shield damage, which may be negative) × 1.19; unblockable hitboxes ignore the shield | SURE (order LIKELY) |
| §5 "Shield" | The shield covers the whole body | The bubble shrinks as it weakens; a hurtbox outside it can be hit (a shield poke, full knockback). It counts as grounded and airborne for ground-only and air-only hitboxes | SURE |
| §6.5, §14 target 10 (outside this topic, N5) | Hitlag compressed above 15 frames; full-charge `fsmash` 16 | Compression only with Spirits on. Normal play: ⌊(d × 0.65 + 6) × …⌋ up to 30, so full-charge `fsmash` (21 %) 19 frames, a 30 % hit 25. This also sets the clank freeze | SURE |

The MVP agrees with Ultimate on: the lowest id winning (§3.1); a frozen attacker's hitboxes staying out and able to hit others (§5); the respawn platform itself and every dodge, ledge and getup safe window being intangibility (§4.2); hurtboxes not sweeping. §5 step 5.6 (both damages count, the larger knockback's launch stays, the lower player wins a tie) is exactly what Melee's code does; Ultimate's rule was not found.

---

## 3. Not found

- **Hurtbox sizes, counts and placement** for any Ultimate fighter, and so their size relative to his height (fighter heights in units are still missing too). SmashWiki has none; searches for datamined hurtbox data found none. A way forward: frame-step Ultimate's training mode with the intangibility display, or keep our hurtboxes on the drawn body.
- **Simultaneous hits:** whether Ultimate resolves hits by port order or all at once; which launch wins when two attackers hit one target in the same frame; what hitlag a fighter gets in a trade, where he is both attacker and victim.
- **The sweep:** whether Ultimate's two-point hitboxes sweep, whether a hitbox sweeps on its first frame, and whether the clank test uses the sweep.
- **Rehit timer:** per target or per hitbox, and whether it runs during hitlag (Melee: one countdown per victim entry).
- **Meanings** of the flipper constants `SPEED`, `LR`, `PART`, `LEFT`, `RIGHT`; the clank kind `NO_STOP`; the armour mode `DAMAGE_POWER_COUNT`; whether "piercing" exists in Ultimate.
- **Rebound:** whether d is rounded down before the formula (12 or 11 frames for a 2.5 % jab); which hitlag multipliers besides electric apply to the clank freeze.
- **The position flipper's tie** (both fighters at the same x).
- **A front-or-back hit restriction for attacks** in Ultimate (Melee's "check front/back" flag); only grab boxes are implied (WuBor).
- **Typical armour thresholds** for ordinary moves (only per-character examples exist).
- **Damage multipliers by hurtbox part:** none found beyond one special move's head bonus.
- Counters, reflectors and absorbers: not researched (not in the MVP).

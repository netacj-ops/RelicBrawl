# Smash Ultimate reference: the numbers we copy

**Why this exists:** the owner's direction (2026-12-07) is that combat works exactly like Super Smash Bros. Ultimate (COMBAT.md §0). This file holds every Ultimate rule and number we have found, where it came from and how sure we are. COMBAT.md §4 turns it into our rules. Rules and numbers only: no characters, art, names or stages.

**Sources** (read 2026-12-07): SmashWiki pages named per section (`ssbwiki.com/<Page>`), and [ultimateframedata.com/stats](https://ultimateframedata.com/stats) plus its Marth and Ike pages. From round 4 also the changelogs of two Ultimate mods, [HDR](https://hdr-development.github.io/hdr-website/print.html) and [WuBor](https://wuboyth.github.io/The-WuBor-Patch/print.html), for vanilla values (marked likely). From round 7 also rubendal's [SSBU-Calculator](https://github.com/rubendal/SSBU-Calculator) (MIT), a community knockback calculator whose code holds the formulas and constants players have worked out (marked calc; its README says KO results can be off by a small margin).

**Confidence marks:**
- **(sure):** read directly from the page.
- **(summary):** from a summary of a long page; check before building on it.
- **(missing):** not found; we chose a value.
- **(likely):** the vanilla side of "old → new" lines in fan-mod changelogs (HDR, WuBor), which come from the game's data files. Used when two mods agree and no better source exists.

---

## 1. Scale: Ultimate units to our pixels

Ultimate measures distance in "units". We convert with **1 unit = 2.092 px**: Mario's full hop (36.33 units) becomes our 76 px, which is 2 body heights of our 40 px fighters.

Every speed, gravity and distance is multiplied by 2.092. Frame counts and formulas carry over unchanged.

Fighter heights and stage sizes in units weren't found (summary), so this scale is checked by eye in the side-by-side test (COMBAT.md §7).

Movement stats from ultimateframedata.com/stats (sure). Speeds are units per frame; gravity and accelerations are units per frame².

| Stat | Mario | Marth | Ike | Roy | Fox | **Ours (Mario × 2.092, px)** |
|---|---|---|---|---|---|---|
| Walk | 1.155 | 1.575 | 0.912 | 1.208 | 1.523 | 2.42 |
| Initial dash | 1.936 | 2.255 | 1.815 | 2.2 | 2.09 | 4.05 |
| Run | 1.76 | 1.964 | 1.507 | 2.145 | 2.402 | 3.68 |
| Air speed | 1.208 | 1.071 | 1.134 | 1.302 | 1.11 | 2.53 |
| Air acceleration (base + extra at full tilt) | 0.01 + 0.07 | 0.01 + 0.07 | 0.01 + 0.04 | 0.02 + 0.03 | 0.01 + 0.08 | 0.02 + 0.146 |
| Gravity | 0.087 | 0.075 | 0.092 | 0.114 | 0.23 | 0.182 |
| Fall / fast fall | 1.5 / 2.4 | 1.58 / 2.528 | 1.65 / 2.64 | 1.8 / 2.88 | 2.1 / 3.36 | 3.14 / 5.02 |
| Traction | 0.102 | 0.114 | 0.112 (summary) | | | 0.213 |
| Weight | 98 | 90 | 107 | 95 | 77 | 100 |
| Full hop / short hop / double jump height | 36.33 / 17.54 / 36.33 | 33.66 / 16.26 / 33.66 | 29.9 / 16 / 31 | | | 76 / 36.7 / 76 |
| **Airtime (frames)**: short hop, full hop, short hop fast-falled, full hop fast-falled | 40, 56, 28, 39 | 41, 55, 28, 38 | 37, 48, 26, 33 | 30, 44, 20, 31 | 24, 36, 17, 27 | **41, 57, 29, 40 (tested)** |

**Full hops have a fast start (sure):** in Ultimate the first frames of a full hop are sped up, so fighters reach their peak sooner. Mario covers 19.98 of his 36.33 units in the first 4 frames (summary); Marth and Ike also cover 55 %. A "softhop" (jumping within 4 frames of leaving a ledge) has no fast start.

Modelling the fast start this way reproduces Ultimate's airtimes to within a frame. Ours (`core/fighter.gd`): 4 frames at 10.45 px/frame, then a normal rise.

Other facts:
- Jumpsquat is 3 frames for everyone except two special characters (sure).
- Ultimate's weight range is 62 to 135, average about 96 (summary).

## 2. Ground and air movement

| Rule | Ultimate | Confidence |
|---|---|---|
| Short hop | Let go of jump before leaving the ground. Jump + attack = short-hop aerial; an aerial pressed during jumpsquat is always from a short hop. Two jump buttons = short hop (2.0.0+) | sure |
| Short-hop aerials | ×0.85 damage and shieldstun | sure |
| Fast fall | Tap down while falling (not in tumble); fall speed becomes fast-fall speed at once | sure |
| Initial dash | 10 to 15 frames by fighter (Marth, Ike 10); speed capped at 3 units/frame; no shield or tilt during it; dash dance for everyone | summary |
| Pivot | A turnaround dash waits 3 frames before moving | summary |
| Run turnaround | Any ground move can cancel it; shield is ignored during it | summary |
| Landing | Light landing 2 frames; heavy landing 2 to 6 by fighter, after falling at max speed for a while | sure |
| Buffer | 9 frames. Priority: special > shield > attack > jump > stick. A button held until the window starts also buffers | sure |
| Smash input window | The stick must go from neutral to its edge within 6 frames for a forward smash, 4 for up and down smashes, 8 for smash-input side specials, at normal stick sensitivity; the low and high options take 1 frame off or add 1. The option doesn't change dash, tap jump, fast fall or platform drop ([/Control_stick](https://www.ssbwiki.com/Control_stick), round 8) | sure |
| Stick thresholds | No published dead zone, dash, walk or flick values. From mod changelogs (vanilla side): spot dodge needs stick y past −0.75, a tech roll stick x past 0.2, and dropping through a platform from shield y past −0.9875 (nearly impossible, which is why Ultimate has no shield drop) (HDR, WuBor, round 8) | likely |
| Hold buffer | Holding a button keeps it buffered with no limit in vanilla (WuBor caps it at 24 frames; its tap buffer starts from 9) | likely |
| Teeter | Walking slowly toward an edge stops at it; you only go over if the stick passes a threshold | sure |
| Edge cancel | Sliding off an edge during landing lag or some special endings cancels them; not air dodges | sure |
| Footstool | Jump off an opponent's head; no damage; the footstooled fighter can tech | sure |
| Wall jump | Some fighters only; all can wall tech | sure |

## 3. Ledges

All rows are sure (from `/Edge`) unless the row says otherwise.

| Rule | Ultimate |
|---|---|
| Grab | Automatic near a ledge unless holding down. Grab box behind you is 40 % shorter than in front |
| Grab animation | 19 frames, actionable on frame 20; repeat grabs speed it up (1, 1, 0.9375, 0.875, 0.8125, 0.75) |
| Intangibility | 60 × airtime/300 + 44 − 44 × %/120 + 19, airtime ≤ 300, % ≤ 120, total 23 to 123. Starts after 2 vulnerable frames |
| Regrab | **No intangibility on a regrab without landing or being hit.** At most 6 grabs without landing or hitstun |
| Getup intangibility | ×0.8 after the 1st regrab, ×0.5 after the 2nd, 0 from the 3rd (tether recoveries) |
| Hang time | 6.5 s under 100 %. The 100 %+ value for Smash 4 and Ultimate still didn't parse in round 3 (the other games' columns read 8, 8 and 5 s) |
| Drop | Down or away; ends intangibility at once |
| Trump | Grabbing a held ledge "gently" removes the holder, who is pushed away and can't act for a moment. Ledge-hogging no longer exists. **First actionable frame 28, pushed at 0.9 units/frame**: the vanilla side of the [HDR](https://hdr-development.github.io/hdr-website/print.html) and [WuBor](https://wuboyth.github.io/The-WuBor-Patch/print.html) mod changelogs (both start from 28; likely, not from Nintendo or SmashWiki). Built round 4 |
| Regrab timer | 44 frames after dropping, 30 after being hit (vanilla side of the HDR changelog; WuBor agrees on 44; likely). Built round 4 |
| Getups | Neutral, roll, jump, attack; no slow getups above 100 % |
| Getup timings (Mario; Marth the same except roll 1–27) | Neutral 34 frames, intangible 1–33; roll 45, intangible 1–25; jump 14, intangible 1–12; attack 55, intangible 1–26, 9 %, −22 on shield. Ledge attacks hit on the last 3 intangible frames (page note; so 24–26 is inferred). Source: [ufd stats](https://ultimateframedata.com/stats), Ledge Stats table. **Built** (round 2) |

## 4. Attacks

| Rule | Ultimate | Confidence |
|---|---|---|
| Smash charge | Up to 60 frames for ×1.4 damage, then hold up to 2 more seconds with no gain | sure |
| Tilts | Light tilt + attack | sure |
| Jab | Hits send horizontally with little scaling; holding attack repeats the first hit; rapid jabs end in a finisher | summary |
| Dash attack | Cross-ups mostly gone; grab or shield right after cancels into a boost grab | summary |
| Aerial landing lag | Lowered across the board. Marth 7 / 10 / 10 / 8 / 14, Ike 8 / 14 / 11 / 9 / 14 (neutral / forward / back / up / down) | sure |
| Auto-cancel | Landing in an aerial's early or late window gives only normal landing lag (heavy landing animation) | sure |
| Helpless | After almost every up special: only drift, fast fall and ledge grab until landing. Air dodge doesn't cause it | sure |
| Helpless landing lag | Set by each up special, not one global value: Marth's 24 frames (raised from 20 in a patch; [SmashWiki](https://www.ssbwiki.com/Marth_(SSBU)) and [ufd](https://ultimateframedata.com/marth)); Mario's 30 (ufd, unlabeled column) | sure / likely |
| Up special intangibility | Mario frames 3–6 ([ufd](https://ultimateframedata.com/mario)); Marth 4–5 per ufd, but SmashWiki's text says frame 1: **conflict**, check in game | conflict |
| Floor and edge attack damage | Getup attack front and back 7 %, trip getup 5 %, edge attack 9 % (Mario and Marth, SmashWiki pages above); frames for floor attacks **missing** | sure |
| Sweetspot | The strongest part of a hitbox ("critical hit"); sourspot is the weakest | sure |

Typical frame data, sword fighters Marth / Ike (ultimateframedata, sure):

| Move | Startup (frames) | Total |
|---|---|---|
| Jab | 5 / 4 | 25 / 23 |
| Forward, up, down tilt | 8, 6, 7 / 12, 11, 7 | 33, 33, 23 / 41, 39, 28 |
| Forward, up, down smash | 10, 13, 6 / 31, 25, 13 | 51, 58, 55 / 83, 70, 70 |
| Dash attack | 13 / 15 | 49 / 47 |
| Aerials (neutral, forward, back, up, down) | 6, 6, 7, 5, 9 / 10, 11, 7, 13, 16 | 49, 37, 39, 45, 59 / 59, 51, 54, 56, 54 |
| Grab: standing, dash, pivot | 6, 9, 10 / 7, 10, 11 | 34, 42, 37 / 36, 44, 39 |

Grabs and throws, Mario / Marth ([ufd Mario](https://ultimateframedata.com/mario), [ufd Marth](https://ultimateframedata.com/marth), round 7; the column labels didn't come through, so "release" is read from the startup column):

| Move | Release or startup | Total | Damage |
|---|---|---|---|
| Standing, dash, pivot grab | 6, 9, 10 / 6, 9, 10 | 34, 42, 36 / 34, 42, 37 | — |
| Pummel | 1 / 1 | 19 / 19 (14 / 13 of it hitlag) | 1.3 / 1.3 |
| Forward throw | 13 / 18 | 27 / 34 | 8 / 4 |
| Back throw | 44 / 19 | 59 / 44 | 11 / 4 |
| Up throw | 18 / 13 | 39 / 44 | 7 / 5 |
| Down throw | 18 / 20 | 39 / 46 | 5 / 4 |

## 5. Hits

All rows are sure unless the row says otherwise.

| Rule | Ultimate |
|---|---|
| Knockback | `((((p/10 + p×d/20) × 200/(w+100) × 1.4) + 18) × s + b) × r` (`/Knockback`; the weight term was garbled in extraction, check) |
| Rage | 1 + (p − 35)/115 × 0.1 for 35 to 150 %, max ×1.1; not on set knockback |
| Stale moves | 9 slots: 0.09, 0.08545, 0.07635, 0.0679, 0.05945, 0.05035, 0.04255, 0.03345, 0.025; fresh ×1.05; on shield ×0.85 of the slot value |
| Launch speed | KB × 0.03 units/frame, slowing 0.051/frame along its own direction (x by 0.051 cos θ, y by 0.051 sin θ, stopping at 0). The fighter's gravity and fall speed are a separate velocity added on top, capped at its fall speed ([/Knockback](https://www.ssbwiki.com/Knockback); split and separate gravity from the calculator's code, calc). Ours: × 2.092 px |
| Balloon knockback | A frame-speed multiplier: each real frame, the launch and the hitstun count advance m frames, so strong hits fly out fast and end sooner without going further. Read verbatim in round 6 ([/Hitstun](https://www.ssbwiki.com/Hitstun)); the algorithm below reproduces both of the page's Ultimate examples (90 KB → 33 frames, 145 KB → 41), so it is **sure**:<br>1. F₀ = hitstun + 1 (the first actionable frame). No speed-up when hitstun < 31.<br>2. m₀ = 1 + 5 × (clamp(F₀, 30, 80) − 30) / 50 (×1 at 30, ×6 at 80; the page's example: 39 hitstun → F₀ 40 → ×2).<br>3. F = F₀. Each frame: advance m frames, then F −= m and m = max(1, m₀ × (0.3 F₀ − F) / (0.3 F₀ − F₀)) (the example's 2nd frame: ×1.857).<br>4. Hitstun ends when F reaches 0.<br>Above 200 KB the speed-up stops growing and hitstun grows by (KB − 200) × 0.25. The calculator's code does the same steps (F₀ = hitstun + 1 + the move's hitstun bonus; its launch-angle parameters cancel out, so the angle has no effect) |
| Launch caps and bounces | Grounded initial launch speed at most 8.3; a ground bounce keeps ×0.8 of the knockback; traction while in hitstun ×1.0 (vanilla side of [HDR](https://hdr-development.github.io/hdr-website/print.html), likely) |
| Gravity in the launch | Tumbling launches add 5 × (gravity − 0.075) to the vertical launch speed, except launches between 70° and 110° and set-weight hits (calculator code). SmashWiki's "no longer applied" sentence sits in its 70°–110° passage, so both agree: no boost for near-vertical launches, Smash 4's boost otherwise. Likely; HDR's gravity lines may be other parameters |
| Bounces | A tumbling fighter bouncing off a wall or ceiling keeps ×0.95 of its launch speed (SmashWiki's 5 % loss), off a floor ×0.9 (calc). A meteor's ground bounce keeps ×0.8 of the vertical launch speed (calc; HDR agrees) |
| 1-on-1 | Damage ×1.2 when the match has 2 players; that hit's knockback and hitlag use the damage before the ×1.2 (calc) |
| Sakurai angle (361) | Ground: 0° at ≤ 60 KB, 38° at ≥ 88 KB, straight line between; air: 38° |
| Hitlag | ⌊(d × 0.65 + 6) × h × e × s⌋, compressed above 15 to ⌊x × 0.3 + 10.5⌋; minimum 5 (HDR, likely); electric ×1.5, shield ×0.67, crouch ×0.67 both sides; player-count factor (4 players: up to ×0.862 beyond 10 frames); cap 30. No knockback means no victim hitlag |
| Hitstun | ⌊KB × 0.4⌋ − 1; at least 4 frames of flinch. Some moves add a per-move hitstun bonus (a few frames). HDR's changelog confirms 0.40 |
| Tumble | 32 or more frames of hitstun (HDR: vanilla 32). HDR also lists a separate tumble knockback threshold of 90; how the two combine: check |
| Hitstun cancel | Ultimate keeps it: air dodge from 40 frames, aerial from 45, not counting balloon speed-up ([/Hitstun](https://www.ssbwiki.com/Hitstun)). The launch-speed conditions (< 2.5, < 2) are Smash 4's on SmashWiki; the calculator's code uses the same for Ultimate, checking the speed after decay each frame (and one frame later for electric hits). A [measurement](https://www.ssbwiki.com/User:DrakRoar/SSBU_tumble_hitstun) found Ultimate's cancel windows 1 to 2 frames shorter than Smash 4's at mid knockback and no exact formula |
| Screen shake | Weak from 85 frames of hitstun, strong from 95 (vanilla side of [HDR](https://hdr-development.github.io/hdr-website/print.html), likely) |
| DI | Stick on the last frame of hitlag; most effect at right angles. 0.17 rad (9.74°), kept in Ultimate (the [HDR](https://hdr-development.github.io/hdr-website/print.html) and [WuBor](https://wuboyth.github.io/The-WuBor-Patch/print.html) changelogs both start from 9.74°) |
| LSI | ×1.095 up / ×0.92 down; none for launch angles 65–115° and 245–295°; tumble only |
| SDI | 2 units per push (ours 4.2 px), one push per 4 frames, from the 2nd hitlag frame; ×1.15 every 5 hits of a multi-hit. HDR's changelog agrees on 2 units and 4 frames and lists an ASDI multiplier of 0.65 (check) |
| Crouch cancel | Knockback ×0.85, hitlag ×0.67 to both |
| Meteor smash | A downward hitbox. **No meteor cancelling in Ultimate.** Grounded meteors can't be teched |
| Tech | **Conflict:** the HDR changelog (read verbatim in round 5) and WuBor start from a 12-frame window and a 28-frame lockout, SmashWiki says 11 and 40. Game data is the likelier; the side-by-side test decides. Within 11 frames before hitting a surface while tumbling (up from 8); 40-frame lockout after a press (stated in the page intro, Ultimate implied); tech roll with a sideways stick; untechable at launch speed ≥ 6. Ultimate also: shield can be held well past the 11-frame window and a ground tech still comes out; a press during hitlag counts again; walls and ceilings can be teched; no ground tech while already touching the ground ([/Tech](https://www.ssbwiki.com/Tech), round 3) |
| Missed tech | Lie down, then stand, roll or attack (5 to 6 %); auto-stand after a few seconds. Bounce and timings **missing** (`/Missed_tech` is a 404; [/Floor_getup](https://www.ssbwiki.com/Floor_recovery) has no frames, round 3) |
| Jab lock | Works with almost all jabs; at most 2 locking hits; the locked fighter keeps full getup options |
| Priority (clanking) | Ground attacks clank if within 9 % damage: both rebound; more than 9 % stronger wins. Rebound lasts ⌊(d + 4) × 15/8⌋ frames, max 58. **Aerials don't clank** with ground attacks or other aerials. Projectiles clank with everything. On the clank frame nobody can be hit. Grabs lose to attacks |
| Armour | Armour takes hitlag and damage but no knockback; super armour ignores knockback; grabs beat all armour. Damage-threshold armour exists |
| Intangible vs invincible | Intangible: no hit at all, no hitlag. Invincible: hit with hitlag but no damage |

## 6. Defence

All rows are sure unless the row says otherwise.

| Rule | Ultimate |
|---|---|
| Shield | 50 HP; attacks ×1.19 to it; drains 0.15/frame held; regrows 0.08/frame; breaks at 0, after 5.56 s of holding a full shield. Size (HP/50) × 0.85 + 0.15 of full. Comes out on the first frame ([/Shield](https://www.ssbwiki.com/Shield), round 4; HDR's changelog agrees on 50, 0.15, 0.08 and 11) |
| Shield break | Launched upward, intangible until landing, then stunned 400 − % frames (the Brawl-onward rule, so Ultimate too: [/Stun](https://www.ssbwiki.com/Stun)); mashing shortens it, 3 frames per stick input and 5.4 per button in Smash 4 and Ultimate (the page's general section says 6 and 10.8: check); shield returns at 37.5 HP. The launch itself: missing |
| Shield drop | Up 3 frames first; dropping takes 11 frames |
| Parry | Release shield and be hit in the first 5 frames of the 11-frame drop (earliest 4 frames after shielding); full-size shield; no shield damage, intangible. Extra hitlag attacker / defender: direct hit 14 / 11, indirect 14 / 2, direct projectile 0 / 8, indirect projectile 0 / −1. Shieldstun is unchanged, but the defender acts 3 frames sooner (1 if indirect). One parry per drop (3.0.0) ([/Perfect_shield](https://www.ssbwiki.com/Perfect_shield), round 4) |
| Shieldstun | ⌊0.8 × d × t × m × p + 2⌋ (t: 0.725 smash, 0.33 aerial, 1 else; m: per move; p: 0.29 for projectiles, only when t and m are 1); cap 60 (9.0.0) ([/Shieldstun](https://www.ssbwiki.com/Shieldstun)) |
| Shield pushback | (shieldstun + 1) × 0.09, capped at 1.3 |
| Out of shield | Up smash and up special without jumping; grab, jump, roll, spot dodge, drop. A grab after shieldstun has 4 extra startup frames. No shield platform drop in Ultimate |
| Roll | Forward intangible 4–15, total 29; back 5–16, total 34 (Mario and Marth, [ufd stats](https://ultimateframedata.com/stats)) |
| Spot dodge | Intangible 3–17, total 25, or 20 when cancelled (Mario and Marth, ufd stats; replaces the earlier 3–16 of 24 from a summary). What may cancel it is **missing** |
| Dodge staling | Each dodge adds to a penalty (rolls +0.06/+0.1, spot dodge +0.06); duration × (1 + penalty); resets after about 1 s |
| Air dodge | Once per airtime; neutral keeps momentum, landing lag 10 (HDR lists vanilla landing lag 20 / 10 and a 2.0 maximum landing speed); directional moves you about 20 units, landing lag 11–19 (19 if you land early); not helpless; can grab a ledge after frame 24 of a directional dodge |

## 7. Grabs

All rows are sure unless the row says otherwise.

| Rule | Ultimate |
|---|---|
| Grab | Grab button, or shield + attack; standing (fastest), dash, pivot (longest reach); can't be shielded; can't grab a fighter lying on the floor; grab boxes are halved against airborne targets. A hitbox meeting a grab wins. After shieldstun, a shield grab waits 4 extra frames ([/Grab](https://www.ssbwiki.com/Grab), [/Shield_grab](https://www.ssbwiki.com/Shield_grab), round 6) |
| Grab vs grab | Both cancel and rebound ("grab parry"); 1 % (another page says 1.2 %) |
| Hold time | 90 + 1.7 × % (Brawl onward), at least 19 frames; the % is the victim's when grabbed, so pummels don't lengthen it (summary). A hit on the grabber or a vanishing platform also ends the hold |
| **Mashing out** | Each stick direction cuts 8 frames, each button 14.4. The same input can't count on two frames in a row; same-action buttons count every 2 frames, alternating ones every 3. Flashes yellow when 180 frames or fewer remain |
| Release | Ground and air release: both fighters stuck 29 frames, no advantage; the victim slides back (ground, by traction) or arcs back (air). Holding jump or up just before the release forces an air release, unless the grabber is pummelling; a release during a pummel is always a ground release. Then 60 frames of grab immunity ([/Grab_release](https://www.ssbwiki.com/Grab_release)) |
| Pummel | 1 to 1.6 %, most 1.3 %; 15 to 21 frames in all, most of it hitlag. The victim can mash during pummel hitlag; the next pummel can't be buffered during it ([/Pummel](https://www.ssbwiki.com/Pummel)) |
| Throws | 4 directions; can't be escaped once started; thrower intangible from frame 1 until release; speed doesn't depend on weight; the release hit only touches the thrown fighter, but a throw's earlier hits can hit bystanders ([/Throw](https://www.ssbwiki.com/Throw)). Release frames: per throw, e.g. 13 to 44 (table in §4) |
| Hitting the grabber | Victim takes an extra 3 % |

## 8. Respawn

| Rule | Ultimate | Confidence |
|---|---|---|
| Platform | Intangible on it; it vanishes when you move or attack, or after 5 s ([/Revival_platform](https://www.ssbwiki.com/Revival_platform)) | sure |
| After leaving | 120 frames of intangibility, shrinking in proportion to the time waited, minimum 60 (no exact formula given; ours is linear over the 5 s) | sure |
| Delay before appearing | Missing (not in the mod changelogs either, round 4) | |
| Meteor blast line | Ultimate only: a fighter moving down faster than 3 units/frame is KO'd at a second bottom line above the normal one ([/Blast_line](https://www.ssbwiki.com/Blast_line)) | sure |

## 9. Hitboxes and hurtboxes

Source: `/Hitbox`, `/Angle` and `/Knockback`, loop round 1. All rows are sure unless the row says otherwise.

| Rule | Ultimate |
|---|---|
| Shapes | Spheres and capsules (a stretched sphere) for both hitboxes and hurtboxes |
| Several hitboxes of one move touching | Only the lowest ID counts that frame (usually the one nearest the attacker) |
| Once per move | A move hits each target once unless it is a multi-hit (hitbox "parts", a rehit timer, or a new hitbox set) |
| Hurtboxes | Spheres and capsules attached to body parts; each part is head, body or legs, and a hitbox's collision part can limit which of them it hits. Counts and sizes aren't published on SmashWiki (round 3) |
| Intangible or invincible parts | Either state can cover the whole body or single parts (some up tilts make the head and arms intangible). Intangible: the hit passes through, no hitlag for anyone. Invincible: it connects, the attacker gets hitlag, the target takes no damage, knockback or hitstun. Armour: damage but no knockback ([/Intangibility](https://www.ssbwiki.com/Intangibility), [/Invincibility](https://www.ssbwiki.com/Invincibility)) |
| Interpolation | A hitbox covers its current position, last frame's position and the line between them, so fast swings can't skip through a target. Hurtboxes don't interpolate |
| Per-hitbox properties | Damage, angle, base KB, KB growth or set KB, hitlag multiplier, SDI multiplier, shieldstun multiplier, shield damage or unblockable, clank or not, hitstun modifier, body zone (head, body, legs), position vector (pulls toward a point, for multi-hits), force knockback (beats armour), disable tech, critical hit |
| Angle flipper | Jabs, most dash attacks, forward tilts, forward smashes and forward airs always launch forward; back airs always launch backward; otherwise away from the attacker's position |
| Special angles | 361 Sakurai; 362 radial (centre to centre); 363 to 368 follow the attacker's movement (368 with a position vector, Ultimate's multi-hits) |
| Angle 0 | Becomes 32° at 120+ KB. On the ground, a 0° hit with 32+ frames of hitstun slides the target instead of tumbling |
| Vertical launches | 70° to 110°: fall speed held at 1.8 during hitstun |
| Set knockback | Uses p = 10 and d = the set value in the KB formula; weight still counts; rage, launch rate and stale moves don't (summary) |
| Caps | KB 2500 (launch speed 75) in every game; Ultimate raised the vertical launch speed cap to 15, which is 500 KB ([/Knockback](https://www.ssbwiki.com/Knockback), verbatim) |
| Projectiles | Separate objects with hitboxes; reflectable (ownership changes), most absorbable; the target takes hitlag, the thrower doesn't |

## 10. Training mode (what Ultimate offers)

Source: `/Training_mode`, loop round 1.

Ultimate's training mode, all of it a target for our own:

- **Speeds:** 1×, 1.5×, 2/3×, 1/2×, 1/4× and frame advance.
- **Overlay:** damage with decimals, combo counter, total damage.
- **CPU behaviours:** stand, walk, jump, evade, attack, control by a second player. Up to 3 CPUs.
- **Trajectory guide:** launch lines at 0, 50 and 100 %.
- **Fixed damage**, and a stale-moves toggle.
- **Intangibility overlay:** blue = intangible, green = invincible.
- **CPU DI and SDI:** none, a little, a lot.

No hitbox display: we add one (COMBAT.md §6).

## 11. Still missing (looked for, not found)

Round 8 (`docs/research/parity/`, files 01 to 09, 2026-12-07) found most of this list. A struck line was found; the file named after it has the answer and its sources. Where a parity file and this reference differ, the parity file wins.

- Stage sizes and blast zones in units.
- Fighter height in units.
- Hurtbox sizes. Still not published (09 §1.2).
- ~~Floor (getup) attack frame data; which actions cancel a spot dodge.~~ Found: the getup attack is 45 frames with two 7 % hits (05 §1.4); a spot dodge is cancelled from frame 21 by any ground attack but a grab or a dash attack (03 §1.9).
- Marth's up special intangibility (ufd and SmashWiki disagree).
- ~~Trump and regrab timers from a non-mod source (the built values come from mod changelogs).~~ Found in the param dumps: 28, 0.9, 44 and 30 (06 §1.4).
- ~~Hang time above 100 %.~~ Found: 6.5 s at any % (06 §1.2).
- ~~Missed-tech timings, and tech and tech-roll frames.~~ Found (05 §1.2 to §1.4).
- Rehit timers: the rule is found (per hitbox, in frames; 0 = once; 09 §1.4). How the game keeps count is still missing.
- ECB shape and behaviour (`/ECB` and `/Size` are 404s).
- ~~Respawn delay.~~ Found: 60 frames gone, then a 60-frame descent (08 #14, #15; LIKELY).
- ~~The tumble knockback threshold of 90 (HDR).~~ Tumble starts at KB 80 (02 §1.3; LIKELY). What HDR's 90 means is still unknown.
- Stick thresholds: ~~the dash, walk and flick thresholds~~ are in the param dumps (01 §1.3). Still missing: the dead zone, and the forward smash's sideways threshold.
- **Stopped looking (round 6):** stage widths and blast zones. No source has Ultimate's; our stage's blast zones get tuned by the KO % test (PLAN §3.4) instead.
- ~~Shield-break launch.~~ Found: straight up to a height per fighter, Mario 44.1 units (03 §1.7). How the height becomes a speed is still UNSURE.
- ~~Tech window and lockout (11 and 40 on SmashWiki, 12 and 28 in mod changelogs).~~ Found: 12 and 28 in the game's params (05 §1.1).

**New gaps from round 8:**
- The curve of the respawn invincibility between 60 and 120 frames (08 #18).
- Whether a fighter can leave the respawn platform while it comes down (08 #15).
- Which speed the top blast line compares with 2.4 units/frame (08 #20).
- The time from the last KO to "GAME!" (08 #35).
- The screen-shake sizes, and whether 50 and 70 count frames of hitstun (08 #27, #29).
- What sets a heavy landing (07 §1.8).
- The jump momentum formulas, such as the double jump's sideways speed (07 §1.6).
- Ultimate's order for several hits on one target in one frame (the MVP uses Melee's).
- Whether a hit on an invincible target enters the stale-move queue.

**Corrections from round 8.** These rows above still hold the old text:

| Row | Correction | File |
|---|---|---|
| §2 Edge cancel | Landing lag is never edge-cancelled: not aerials, special-fall landings or air dodges. Only a short list of specials can be | 06 §1.8 |
| §3 Getup intangibility | The ×0.8, ×0.5, 0 decay applies to every ledge grab, not only tethers | 06 §1.8 |
| §5 Hitlag | The squeeze above 15 frames happens only with the Spirits rule on, so a 30 % hit freezes 25 frames. The minimum of 5 has one source (UNSURE). The cap of 30 comes before the player-count factor (20 for a crouch-cancelling victim) | 02 §1.4 |
| §5 Tumble | KB 80 and up: ⌊0.4 × KB⌋ ≥ 32, counted before the −1 (LIKELY) | 02 §1.3 |
| §5 Screen shake | From 50 and 70 frames of hitstun, tumbling launches only; 85 and 95 are wrong (values LIKELY, unit UNSURE) | 08 #27, N3 |
| §5 Tech | A 12-frame window and a 28-frame lockout. Once hitstun is over, a held shield techs a floor landing | 05 §1.1 |
| §5 Priority (clanking) | On the clank frame only the two clankers can't hit each other. The rebound uses the stronger hit's damage for both. Aerials do clank with projectiles | 09 §1.6 |
| §6 Shield break | The 3 and 5.4 mash values are SURE for Ultimate. The flight is a height per fighter (Mario 44.1 units) | 03 §1.7 |
| §7 Grab | Against airborne targets the grab box is half as thick, not half as long | 04 §1.3 |
| §7 Grab vs grab | 1 % each (SURE); the 1.2 % is probably 1 % × the 1-on-1 multiplier | 04 §1.4 |
| §7 Throws | The thrower is invincible, not intangible | 04 §1.7 |
| §7 Hitting the grabber | The extra 3 % comes whenever the grabber and/or the victim enter knockback. A third fighter's hits on the victim are armoured up to 10 % | 04 §1.9 |
| §8 After leaving | Invincible, not intangible; 60 to 120 frames; the curve wasn't found | 08 #18, 09 §1.3 |
| §8 Delay before appearing | 60 frames, then a 60-frame descent (LIKELY) | 08 #14, #15 |
| §9 Angle 0 | Below 120 KB, a 0° hit on a grounded target always slides him and never tumbles, whatever the hitstun | 02 §1.7 |

Each gets looked up again, with other sources, before the system that needs it is built; the research loop (PLAN §20) carries this list.

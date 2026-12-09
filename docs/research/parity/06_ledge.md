# 06 Ledges: Ultimate parity

Research for the ledge rules: grabbing, hanging, getting up, trumps, and what a fighter does at an edge on the ground. Written 2026-12-07. Numbers come from Ultimate's own data wherever it exists. Mods and the Melee decompilation were read for mechanisms only (PLAN §3), and no code is copied here.

- **Units.** 1 Ultimate unit (u) is 2.092 px, and there are 256 sub-px per px. Stick values are out of 127. Frames are 60 fps game frames.
- **Confidence.**
  - SURE: Ultimate data, or two independent sources agree.
  - LIKELY: one good source, or a mod's copy of vanilla code.
  - UNSURE: inferred.
- **The mod code.** HDR and the WuBor Patch replace Ultimate's common status functions with copies of the vanilla ones, then change parts of them. Behaviour is marked LIKELY vanilla when:
  - both copies agree, or
  - a mod's own changelog or docs lists the opposite as its own change.

## Sources

Parameter dumps:
- P1: vanilla common params, version 13.0.4 (flat dump): https://github.com/PropaSmike/clone_pack_workbench/blob/main/clone_pack_gui/data/params/fighter_common.tsv. Field order is in https://github.com/PropaSmike/clone_pack_workbench/blob/main/docs/fighter_common_copies_13.0.4.tsv
- P2: vanilla common params, an older dump that includes the list values: https://github.com/fudgepop01/amiibo_research/blob/master/research/paramDecoding/common/param/common.xml
- P3: HDR's table of vanilla against HDR values: https://github.com/HDR-Development/HDR-Frame-Data-Site/blob/main/beta/attributes.json
- P4: param field names: https://github.com/ultimate-research/skyline-smash/blob/master/src/params/common.rs
- P5: vanilla per-fighter params (`cliff_jump_y`, `cliff_jump_x_speed`): https://github.com/fudgepop01/amiibo_research/blob/master/research/paramDecoding/common/param/fighter_param.xml
- P6: Pikachu's vl params (`cliff_hang_data`): https://github.com/fudgepop01/amiibo_research/blob/master/research/paramDecoding/pikachu/vl.xml
- P7: every fighter's vl params (`cliff_hang_data`), flat dump: https://github.com/PropaSmike/clone_pack_workbench/blob/main/clone_pack_gui/data/params/vl.tsv

Move scripts and frame data:
- A1: vanilla move scripts (ACMD dumps): https://github.com/WuBoytH/SSBU-Dumped-Scripts/tree/main/smashline. Folders used: `mario/mario`, `marth/marth`, `ike/ike`, `fox/fox`.
- F1: https://ultimateframedata.com/stats
- F2: https://ultimateframedata.com/mario and https://ultimateframedata.com/marth

Mod code and docs (mechanisms only):
- C1: HDR ledge statuses: https://github.com/HDR-Development/HewDraw-Remix/blob/pre-release/fighters/common/src/general_statuses/cliff.rs
- C2: HDR trump status: https://github.com/HDR-Development/HewDraw-Remix/blob/pre-release/fighters/common/src/general_statuses/cliffrobbed.rs
- C3: HDR fast-fall check: https://github.com/HDR-Development/HewDraw-Remix/blob/pre-release/fighters/common/src/general_statuses/mod.rs
- C4: HDR ledge page, which lists its changes from vanilla: https://github.com/HDR-Development/hdr-website/blob/main/src/engine/ledges.md
- C5: WuBor ledge wait and intangibility: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/cliff/cliff_wait.rs
- C6: WuBor ledge exit: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/cliff.rs
- C7: WuBor ledge grab check: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/sub_transitions.rs
- C8: WuBor hurt-status start: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/damage/damage.rs
- C9: WuBor ground status setups (attack, escape, guard, movement folders): https://github.com/WuBoytH/The-WuBor-Patch/tree/dev/fighters/common/src/status
- C10: WuBor changelog: https://wuboyth.github.io/The-WuBor-Patch/print.html
- C11: ssbexo trump status setup: https://github.com/Armasher5872/ssbexo/blob/master/fighters/common/src/status/cliff/cliff_robbed.rs

SmashWiki:
- W1: https://www.ssbwiki.com/Edge
- W2: https://www.ssbwiki.com/Ledge_trump
- W3: https://www.ssbwiki.com/Ledge_grab_limit
- W4: https://www.ssbwiki.com/Air_dodge
- W5: https://www.ssbwiki.com/Edge_cancel
- W6: https://www.ssbwiki.com/Edge_slipping
- W7: https://www.ssbwiki.com/Teeter
- W8: https://www.ssbwiki.com/Tumble
- W9: https://www.ssbwiki.com/Tap_jump
- W10: https://www.ssbwiki.com/Super_Smash_Bros._Ultimate (its section on changes from SSB4)
- W11: https://www.ssbwiki.com/Edge_getup

Melee decompilation:
- M1: https://github.com/doldecomp/melee/blob/master/src/melee/ft/ftcliffcommon.c (mechanism only)

## 1. Rules and numbers

### 1.1 Grabbing a ledge

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| When a grab can happen | All of these must hold: the fighter is in the air with the ledge in reach; his current status allows ledge grabs; the stick is not held down past the cancel value; no lockout is running; and he has made fewer than 6 grabs since he last landed or was hit | [C7], [W3] | LIKELY |
| Direction of travel | Normal air statuses can grab only while moving down. Zero vertical speed is not enough: HDR lists allowing it as one of its own changes | [C4] | LIKELY |
| Holding down blocks the grab | The grab is blocked when stick y is below −0.66 (about 84/127) | [P1] `cliff_catch_cancel_stick_y`, [C7] | Value SURE. How it is used: LIKELY |
| Reach behind | 0.6 × the reach in front, which is 40 % shorter | [P1] `cliff_back_range_x_mul`, [W1] | SURE |
| Reach in front, above and below | Set per fighter in `cliff_hang_data`: the ledge corner must lie in the box from p2 to p1, x forward from his position, y up from his feet. Mario: (16, 21) and (−9.6, 7.5) u. Marth and Lucina: (16, 24) and (−9.6, 8) u. The 20 sword fighters: front 15 to 18 u, back 9 to 11 u, bottom 7 to 11 u, top 21 to 26.5 u | [P6], [P7] | Values SURE. Meaning LIKELY (read from the dump and the 0.6 back multiplier, not engine code) |
| Grab limit | 6 grabs. Landing or being hit resets the count | [P1] `cliff_max_count`, [W3] | SURE |
| Aerial attacks | No grab until the aerial's animation is over. HDR adds grabbing from 5 frames after the first actionable frame as its own change | [C4] | LIKELY |
| Directional air dodge | Can grab from frame 24 to the end of the dodge, for every fighter, moving up or down. Its ledge check is set to "always" | [A1] `EscapeAirSlide`, [W4] | SURE |
| Neutral air dodge | Cannot grab until the dodge ends: its script never turns the ledge check on | [A1] `EscapeAir` | LIKELY |
| Tumble | Can grab as usual | [W8] | SURE |
| Trumped fighter | Cannot grab during the trump status: its ledge check is off | [C11] | LIKELY |
| One fighter per ledge | When a second fighter grabs, he takes the ledge and the holder is trumped, intangible or not | [W2] | SURE |

### 1.2 Grab, hang and ledge intangibility

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Snap | The fighter moves to the hang point over 2 frames (`cliff_catch_move_frame` 2) and can be hit during them. This is the two-frame punish, present since SSB4 | [P1], [W1] | Value SURE. Meaning LIKELY |
| Grab animation | 19 frames. The first option is on frame 20 | [W1], [A1] `CliffCatch` (it sets a flag on frame 20) | SURE |
| The catch's look | The catch animation; the `sys_cliff_catch` effect on the hand on frame 2; the catch sound on frame 3; rumble. Ours: `fable-refine`'s 12-frame `ledge_catch` drawing from the grab and the `ledge_catch` effect on the corner from `state_frame` 1 (Ultimate's frame 2); no sound or rumble | [A1] `CliffCatch` | LIKELY |
| Grab animation on repeated grabs | Plays at rates 1, 1, 0.9375, 0.875, 0.8125, 0.75, 0.75, 0.75 by grab number. That is about 19, 19, 20, 22, 23, 25, 25 and 25 frames | [P2], [P3] `cliff_catch_motion_rate` | Values SURE. Meaning LIKELY |
| Ledge intangibility | 4 to 104 frames on top of the 19-frame grab, so 23 to 123 frames in all. The formula is in §1.6 | [C5], [P1], [W1] | SURE |
| Who gets it | Only the first grab since landing or being hit. A regrab gets none | [W1], [W3] | SURE |
| Dropping | Letting go (stick down or away) ends the intangibility at once. A getup option replaces it with the option's own | [W1]. [C1] and [C6] both list keeping it after a drop as their own change | SURE |
| Hang time | 6.5 s (390 frames) at any damage | [W1]: in the raw table, one cell spans both damage rows | SURE |
| Hang time runs out | The fighter lets go and tumbles (DamageFall) | [W1], [C1], [C5] | SURE |
| Ledge tethers (not in the MVP) | 3 tether grabs before landing (`air_lasso_catch_num`) | [P1] | SURE |

### 1.3 Ledge options

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Inputs | <ul><li>Jump button, or a tap up on the stick (even with tap jump off): ledge jump.</li><li>Attack or Special: ledge attack.</li><li>Shield: ledge roll.</li><li>Stick toward the stage: climb.</li><li>Stick down or away: drop.</li></ul> | [C1], [C5], [W9], [W11] | LIKELY. The exact stick sectors are in §3 |
| Order when several are ready | Timeout first. Then jump, attack, special, roll and climb. In HDR's copy the trump is checked after all of them | [C1], [C5] | LIKELY. Where the drop sits: UNSURE |
| Buffer | A jump, attack or roll pressed during the grab animation comes out on frame 20 and beats a trump. A climb or a drop cannot be buffered | [W2] | SURE |
| Getup intangibility on regrabs | The option's own intangible frames × 1, 0.8, 0.5 and 0 for grabs 1, 2, 3, and 4 or later. This applies at every ledge, not only to tethers. Landing resets it | [P2], [P3] `0x1dff572177`, [W1], [W10] | SURE |
| Climb | 34 frames for 79 of 89 fighters (31 to 34 across the cast). Mario is intangible on frames 1–33 | [F1], [F2] | SURE |
| Roll | 45 frames for every fighter. Mario is intangible on frames 1–25 (18 to 30 frames across the cast) | [F1], [F2] | SURE |
| Ledge attack frames | 55 frames for every fighter. It stays intangible until its hitbox ends, and the hitbox is out on the last 3 intangible frames. Mario: intangible 1–26, −22 on shield | [F1], [F2], [W10] | SURE |
| Ledge attack hitbox | <ul><li>9 % damage (Ike 10 %).</li><li>Angle 45°, BKB 90, KBG 20.</li><li>Radius 5 u.</li><li>Out for 3 frames: Mario 24–26, Marth 23–25, Ike and Fox 19–21.</li><li>Does not clank, launches forward, hits grounded and airborne fighters.</li></ul> | [A1] `CliffAttack`, for those four fighters | SURE |
| Ledge jump frames | 14 frames for 85 of 89 fighters (12 to 14 across the cast). Mario is intangible on frames 1–12 | [F1], [F2] | SURE |
| Ledge jump motion | Has its own statuses and params, not the double jump's. It rises `cliff_jump_y` (Mario 38.165 u = 79.8 px; about 29.9 to 42 u across the cast). Its `cliff_jump_x_speed` is 0.6 u/frame (1.26 px, 321 sub-px) for every fighter | [P5] | Values SURE. Meaning LIKELY |
| After a ledge jump | No aerial for 2 frames (`cliff_jump_disable_attack_frame`) | [P1] | LIKELY |

### 1.4 Leaving the ledge, lockouts and trumps

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Regrab lockout | 44 frames after leaving the ledge by a drop, the timeout or a trump | [P1] `cliff_no_catch_frame`, [C1], [C6] | Value SURE. Which exits set it: LIKELY |
| Lockout after a ledge jump | None in HDR's copy. 44 frames in WuBor's copy | [C1], [C6] | UNSURE |
| Lockout after a hit | 30 frames. Every hit that puts the fighter in a hurt status sets it, on or off the ledge | [P1] `damage_cliff_no_catch_frame`, [C8] | Value SURE. That every hit sets it: LIKELY |
| Fast fall after a drop | Needs the stick below −0.85 (108/127), reached within the last 2 frames. The normal fast-fall test does not apply. Once the grab count is above 7, there is no fast fall at all | [P1], [P2] `cliff_dive_cont_value`, `cliff_dive_flick_frame_value`, `0x189f0b0c96`, [C3] | LIKELY |
| Trump push | 0.9 u/frame away from the stage (1.88 px, 482 sub-px) | [P1] `cliff_robbed_speed_x` | SURE |
| Trump stun | 28 frames without control (`cliff_robbed_no_control_frame`). It is a hurt-type air status, its animation is stretched to end on frame 28, and its ledge check is off | [P1], [C2], [C11] | Value SURE. The rest LIKELY |
| Trump vertical motion | `cliff_robbed_speed_y` is 20. What it does was not found | [P1] | UNSURE |
| Who is trumped | The fighter already holding the ledge. The new grab keeps it | [W2], [C10] | SURE |

### 1.5 Edges on the ground

| Rule | Ultimate | Source | Confidence |
|---|---|---|---|
| Stops at the edge | <ul><li>Jabs and smash attacks (the attack kind of stop).</li><li>Tilts, grabs, shield (raising, holding and dropping it), rolls, spot dodge, jumpsquat, aerial landing lag.</li><li>By the mods' changelogs, also dash attack, initial dash, run brake, landings and taunts.</li></ul> | [C9], [C10], [C4] | LIKELY |
| Slides off | Grounded hitstun (the fighter becomes airborne). Shield stun on a normal shield; a perfect shield stops at the edge. Walking past the teeter threshold. Running | [C9], [W6], [W7] | LIKELY |
| Edge slip | Shield pushback or a weak grounded hit can push a fighter off the edge. If he faces out, he can act at once. With his back to the edge, he plays an edge-slip animation of about 26 frames (24 to 30 by fighter) and can drift from frame 8 | [W6] | SURE |
| Edge cancel | Only for specific special moves. Never for aerial landing lag, special-fall landings or air dodges | [W5], [W4] | SURE |
| Teeter | A fighter walking slowly into an edge stops there and teeters. A firmer push walks off. Any action ends the teeter | [W7], [A1] `Ottotto` | SURE. The threshold is in §3 |

### 1.6 Notes: algorithms and order of operations

**1. Ledge intangibility.** This is the vanilla formula as rebuilt in [C5], with params from [P1]. It uses float maths. `air_frames` is the fighter's frames-in-air counter; `percent` is his current damage, with decimals.

```
air_part    = min(60, 60 * air_frames / 300)
damage_part = clamp(44 - 44 * percent / 120, 0, 44)
ledge_xlu   = max(4, air_part + damage_part) * cliff_hang_invincible_frame   (a power-up multiplier, normally 1)
```

- The game asks for this value when the hang starts, after the grab animation. Adding the 19 grab frames gives SmashWiki's 23 to 123.
- **Example:** 150 frames in the air at 60 % gives 30 + 22 = 52, so 71 frames in all.
- Today's `ledge_intangibility()` truncates each term separately. At 100 frames in the air and 50 %, Ultimate's sum is 45.67 and ours is 46. Ours is one frame longer if Ultimate truncates the total; its rounding was not found.

**2. Each frame on the ledge.** [C1] and [C5] agree on this order except where noted:
   1. Back on the ground: go to idle. No longer on the ledge: go to fall.
   2. Hang timer out: go to tumble (DamageFall). Leaving this way sets the 44-frame lockout.
   3. From frame 20 on, check the options in this order:
      1. Jump button, then stick jump (tap up): ledge jump.
      2. Attack, then Special: ledge attack.
      3. Shield: roll.
      4. Climb stick: climb.
      5. Drop stick: fall. HDR checks the drop right after the jumps; WuBor checks it last.
      6. Trump: trumped. HDR checks it last, so an option ready on the same frame wins, which matches [W2]. WuBor moved the trump check first, as one of its changes [C10].
   4. Leaving the ledge sets the 44-frame lockout and clears ledge intangibility. The exceptions are climb, roll, attack and, in HDR's copy, the ledge jump.

**3. The grab test, each air frame [C7].** All of these must hold:
   - The fighter is in the air.
   - Collision offers a ledge he may enter. It offers one only while he is falling, unless his status set the "always" check, as the directional air dodge does from frame 24.
   - Stick y is above −0.66.
   - His status allows ledge grabs.
   - The lockout is 0.

   Then come a 2-frame snap status and the 19-frame grab. The 6-grab cap also applies [W3]; where it is checked in code was not found.

**4. Getup decay.** An option's intangible frames are multiplied by `[1, 0.8, 0.5, 0][min(grab_count, 4) - 1]`. Mario's climb goes 33, then 26, then 16 or 17, then 0. The rounding was not found.

**5. Trump [C2], [C11].**
   - The holder enters a hurt-type air status: a push of 0.9 u/frame outward, with no control and no ledge grab for 28 frames. Then he falls normally.
   - Leaving the ledge sets the 44-frame lockout, so a trumped fighter can regrab 44 frames after the trump, not 28 (LIKELY).

**6. Melee decompilation [M1], read for mechanism only.** It has the same shape:
   - collision offers a ledge;
   - a stick-down threshold vetoes the grab;
   - the fighter turns to face the ledge.

   Melee refuses a grab on an occupied ledge, whereas Ultimate trumps, so Melee's rule does not apply.

### 1.7 Where today's code differs (core/fighter.gd, core/sim.gd)

These gaps are in the code, not in MVP.md. But the MVP keeps today's ledge code, so they carry into the MVP.

| Area | Today's code | Ultimate |
|---|---|---|
| Hang timeout | `_hang()` calls `_let_go()`, a plain AIR fall | Tumble. The 44-frame lockout matches |
| Trump lockout | `trumped()` sets `ledge_cooldown = TRUMP_FRAMES` (28) | 44 frames from the trump (LIKELY). The vertical part is not modelled (UNSURE) |
| Getup decay | Climb, roll and jump keep full intangibility on regrabs | ×0.8, ×0.5, then 0 |
| Grab animation on regrabs | Always 19 frames | Slows on repeated grabs |
| Ledge jump | `vy = -AIR_JUMP` (36.33 u, the double jump); `vx` comes from the stick | Its own height (Mario 38.165 u, 79.8 px) and 0.6 u/frame toward the stage |
| Stick up at the ledge | Climbs (`_sy <= -PUSH`) | A tap up is a ledge jump (LIKELY) |
| Hold-down veto | `_sy < PUSH`: 64, which is 0.50 | 0.66, which is 84 |
| Grab with no vertical speed | Allowed (`vy >= 0`) | Falling only (LIKELY) |
| Climb or drop pushed during the grab animation | Fires on frame 20 (`x_age <= state_frame + 1`) | Not buffered [W2] |
| Ledge attack | Missing | When it is added, Special must trigger it too |
| Snap | Teleports to the hang point; the first 2 frames are hittable | Moves there over 2 frames. Same window, different path |
| `airtime` | Keeps counting while hanging | Counter rules not found. This matters only after a hit resets the grab count |
| Fast fall after a drop | The normal flick test (HARD 100 within FLICK 3) | 108 within 2 frames |
| `ledge_intangibility()` | Truncates each term | Float maths, so ours can be one frame long |

Already matching:
- the reach, since the ledge-feel fix: 16 u (33.47 px, `GRAB_FRONT` 8569) in front and 9.6 u (20.08 px, `GRAB_BACK` 5141) behind, Mario's and Marth's `cliff_hang_data` [P7]. Before it, the front reach was 20 px, Ultimate's back reach;
- 6 grabs;
- no ledge intangibility on a regrab;
- the 44-frame drop lockout;
- a drop ends intangibility;
- the 482 sub-px trump push;
- 390 frames of hang;
- climb 34/33, roll 45/25 and jump 14/12;
- the newest grab keeps the ledge.

### 1.8 Corrections for docs/research/smash_ultimate.md

- **§2 "Edge cancel" row.** It says landing lag can be edge-cancelled. In Ultimate it cannot: not aerial landings, special-fall landings or air dodges. Only a short list of special moves can be edge-cancelled [W5].
- **§3.** It labels the 0.8, 0.5, 0 getup decay as tether-only. The decay applies to every ledge grab [W1], [W10], [P2].
- **§3 and §11, hang time above 100 %.** It is 6.5 s, the same as below 100 % [W1]. This gap is closed.
- **§11, trump and regrab numbers.** These now have a vanilla source, the param dumps [P1] to [P3]: 28, 0.9, 44 and 30.

## 2. Where docs/MVP.md differs from Ultimate

| § | MVP says | Ultimate does | Confidence |
|---|---|---|---|
| 1.2 | Ledge attack and teeter wait for M2 | Both exist. Attack or Special at the ledge gives a 55-frame ledge attack, and walking slowly into an edge teeters. This gap is planned; it is listed so M2 picks it up | SURE |
| 4.2 TUMBLE (how it starts) | Only a hit starts TUMBLE. The ledge timeout stays today's plain fall | Running out of hang time drops the fighter into tumble | SURE |
| 4.2 TUMBLE (how it ends) | A sideways flick ends tumble | Ultimate has no sideways-flick exit; Melee and Brawl had one. This is outside the ledge topic, so it is flagged for whoever owns tumble | SURE |
| 4.2 AIR_DODGE | No ledge grab | A directional air dodge can grab from frame 24. A neutral one cannot until it ends | SURE (directional). LIKELY (neutral) |
| 4.2 ATTACK, and the 4.3 edge bullets | A ground move that slides off ends and gives AIR. Sliding off also ends shield, dizziness, knockdown and getup. Only a roll stops at the edge | Jabs, tilts, smashes, dash attack, grab, shield, spot dodge, rolls, jumpsquat and landings stop at the edge. Hitstun, normal shield stun, walking and running slide off | LIKELY |
| 4.3 (LANDING sliding off) | LANDING slides off into AIR, which ends the landing lag | Landing lag is never edge-cancelled: landings stop at the edge | SURE |
| 4.3 SHIELD_STUN, and HITSTUN sliding off | Shield stun that slides off becomes AIR at once. HITSTUN continues in the air | Edge slip. Facing out, the fighter acts at once. With his back to the edge, which is the usual case after shield pushback, he plays about 26 frames of edge-slip animation and can drift from frame 8. What a weak hit's hitstun does after the slip was not found | SURE (shield). UNSURE (hitstun) |
| 4.3 ledge grab test | `state == AIR or (state == TUMBLE and stun == 0)`, with `ldy <= 0`. This still allows a grab at zero vertical speed | A grab only while moving down. A grab is also allowed during a directional air dodge from frame 24 | LIKELY |
| 4.4 LEDGE_HANG | Attack: no (ledge attack later) | Attack or Special gives the ledge attack | SURE (planned gap) |
| 5 step 5.5 | `ledge_cooldown = 30` only if the fighter was on a ledge | Every hit that causes hitstun sets the 30-frame lockout, wherever the fighter is | LIKELY |

Checked and matching Ultimate:
- a roll stops at an edge (§4.3 and its test);
- the real % goes into `ledge_intangibility()` (§4.3);
- landing resets `ledge_grabs` (§4.3);
- a hit resets `ledge_grabs` (§5 step 5.5);
- jump, attack and roll go through the buffer at the ledge (§4.5);
- climbing toward the stage (§9 rule 3);
- fixed ledge numbers (§3.3).

## 3. Not found

**Stick and input rules**
- The exact stick sectors for climb, ledge jump and drop. The params are `cliff_climb_stick` 0.8727 rad (50°) and an unnamed 1.309 rad (75°) stored next to it [P1], plus `cliff_next_stick` 0.25. Their roles are not decoded.
- Whether holding the stick up (rather than tapping it) climbs or jumps.
- The teeter's stick threshold and how long it lasts.

**Ledge geometry and motion**
- The grab box's height. `cliff_hang_data` is decoded now (see the table; meaning LIKELY), but its height is per fighter (Mario 7.5 to 21 u, Marth 8 to 24 u), and none is ours. `GRAB_TOP` and `GRAB_BOTTOM` (16 to 48 px, 7.65 to 22.94 u) stay our pick inside the sword band.
- What `cliff_robbed_speed_y` = 20 does to the trump's vertical motion.
- The distances moved by the ledge roll and the climb.
- Drift and fast fall during the ledge jump.

**Ledge timing and intangibility**
- Whether the 6.5 s counts the grab animation. Also what `cliff_catch_time_quick` = 360 (6 s) is for.
- Whether the 2 snap frames come before the 19-frame grab or inside it. Today's code puts them inside.
- The rounding of the intangibility formula and of the getup decay.
- What resets the frames-in-air counter, and whether it counts while hanging.
- Whether a ledge jump sets the 44-frame lockout (the two mod copies disagree).
- Where in code the 6-grab cap is checked.
- A tie-break for two grabs of one ledge on the same frame.

**Hitstun and other statuses**
- Whether a fighter in hitstun (not tumble) can grab a ledge.
- What landing in the trump status does.
- `damage_speed_no_cliff_stop` 0.9, `damage_speed_no_cliff_stop_guard` 2 and `rebound_speed_no_cliff_stop` 0.48: whether a speed above or below each one stops the fighter at the edge.
- Edge behaviour while dizzy, knocked down or getting up from the floor.
- Whether a fighter flying from a shield break can grab a ledge.

[P1]: https://github.com/PropaSmike/clone_pack_workbench/blob/main/clone_pack_gui/data/params/fighter_common.tsv
[P2]: https://github.com/fudgepop01/amiibo_research/blob/master/research/paramDecoding/common/param/common.xml
[P3]: https://github.com/HDR-Development/HDR-Frame-Data-Site/blob/main/beta/attributes.json
[P4]: https://github.com/ultimate-research/skyline-smash/blob/master/src/params/common.rs
[P5]: https://github.com/fudgepop01/amiibo_research/blob/master/research/paramDecoding/common/param/fighter_param.xml
[P6]: https://github.com/fudgepop01/amiibo_research/blob/master/research/paramDecoding/pikachu/vl.xml
[A1]: https://github.com/WuBoytH/SSBU-Dumped-Scripts/tree/main/smashline
[F1]: https://ultimateframedata.com/stats
[F2]: https://ultimateframedata.com/mario
[C1]: https://github.com/HDR-Development/HewDraw-Remix/blob/pre-release/fighters/common/src/general_statuses/cliff.rs
[C2]: https://github.com/HDR-Development/HewDraw-Remix/blob/pre-release/fighters/common/src/general_statuses/cliffrobbed.rs
[C3]: https://github.com/HDR-Development/HewDraw-Remix/blob/pre-release/fighters/common/src/general_statuses/mod.rs
[C4]: https://github.com/HDR-Development/hdr-website/blob/main/src/engine/ledges.md
[C5]: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/cliff/cliff_wait.rs
[C6]: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/cliff.rs
[C7]: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/sub_transitions.rs
[C8]: https://github.com/WuBoytH/The-WuBor-Patch/blob/dev/fighters/common/src/status/damage/damage.rs
[C9]: https://github.com/WuBoytH/The-WuBor-Patch/tree/dev/fighters/common/src/status
[C10]: https://wuboyth.github.io/The-WuBor-Patch/print.html
[C11]: https://github.com/Armasher5872/ssbexo/blob/master/fighters/common/src/status/cliff/cliff_robbed.rs
[W1]: https://www.ssbwiki.com/Edge
[W2]: https://www.ssbwiki.com/Ledge_trump
[W3]: https://www.ssbwiki.com/Ledge_grab_limit
[W4]: https://www.ssbwiki.com/Air_dodge
[W5]: https://www.ssbwiki.com/Edge_cancel
[W6]: https://www.ssbwiki.com/Edge_slipping
[W7]: https://www.ssbwiki.com/Teeter
[W8]: https://www.ssbwiki.com/Tumble
[W9]: https://www.ssbwiki.com/Tap_jump
[W10]: https://www.ssbwiki.com/Super_Smash_Bros._Ultimate
[W11]: https://www.ssbwiki.com/Edge_getup
[M1]: https://github.com/doldecomp/melee/blob/master/src/melee/ft/ftcliffcommon.c

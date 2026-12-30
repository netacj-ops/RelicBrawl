# Combat: how the fight works, and how we make sure it's good

The fight *is* the PvP experience: every minute of a Warband Run that isn't spent in the Armoury is spent here. If fighting isn't good, loot can't save it. This file is the combat rulebook. PLAN §3 summarises it; where they differ, this file wins. The raw Ultimate numbers and their sources are in `docs/research/smash_ultimate.md`. The parity research (`docs/research/parity/`, 2026-12-07) corrects many of them, and wins where the two differ. For the MVP, `docs/MVP.md` wins; its §1.3 lists where it differs from this file.

**The short answer to "how will it be good":**
1. Copy the rules and timings of the best platform fighter there is, Smash Ultimate (§0).
2. Build the fight first, on placeholder boxes, before any art or loot.
3. Give it real tools (training mode, move editor, live tuning, replays), so tuning takes minutes.
4. Prove every rule with automated tests, and every milestone with human playtests that have pass marks, including side by side with Ultimate.

---

## 0. Smash Ultimate is the rulebook

**Owner's direction (2026-12-07): the combat works exactly like Super Smash Bros. Ultimate.** That covers movement, aerials, meteor smashes (spikes), ledge grabs ("stage grab"), shields, dodges, grabs, knockback, DI, teching and everything else. Where the Smash games differ from each other, we follow Ultimate. Where we don't know Ultimate's number, we look it up before inventing one; whatever is still unknown is listed in the reference's §11. Until it is found, we use a tunable starting value marked "unverified" (MVP §3.3).

**What we copy:** rules, formulas and frame timings, which are shared genre mechanics.

**What we never copy:** characters, moves' looks, names, art, sounds, music, stage designs or UI. Our warriors, weapons, stages and look are our own (PLAN §2).

**How numbers carry over:**
- **Frame counts and formulas** carry over unchanged.
- **Distances and speeds** are converted at **1 Ultimate unit = 2.092 px**: Mario's full hop (36.33 units) becomes our 76 px, 2 body heights.
- **Our average fighter moves like Ultimate's Mario.** Full hop 57 frames in the air (Ultimate 56), short hop 41 (40), short hop fast-falled 29 (28), full hop fast-falled 40 (39). The tests check all four.
- **Each warrior and weapon class** shifts from that baseline the way Ultimate's cast spreads out. Fox-like fast and floaty-or-heavy extremes are a later choice (PLAN §4).

**Our deliberate differences:** few, each with a reason. The owner can veto any of them.

| Difference | Why |
|---|---|
| Hit zones (head, torso, legs) and armour plating that breaks (PLAN §3.4) | The owner's Gladihoppers-style pitch: an extra damage multiplier applied before Ultimate's formulas. Ultimate's hurtboxes have parts too, but no general damage multiplier by part was found [09 §1.2], so this one is ours (M6; the MVP records the part hit and changes no damage) |
| Weapons, armour and relics change the numbers (PLAN §5) | The loot game. Stats change the inputs to Ultimate's formulas, never the formulas |
| Gold for KOs (PLAN §3.1) | The run's economy. Who gets the KO is Ultimate's rule: the last fighter to hit or grab you, cleared 3 minutes after you land [08 #12]. PLAN §3.1's 300-frame window differs; the owner decides |

The press-only buffer that used to be on this list is gone (2026-12-08): we keep Ultimate's hold buffer (§4.1). PLAN §3.6 still says "presses only" and is out of date.

## 1. What "good" means: six things we test

| # | Property | What the player feels | How we check it |
|---|---|---|---|
| 1 | **Responsive** | The fighter does what I pressed, on that frame (plus the input delay online). Nothing gets "eaten" | Actions start on their input frame; the buffer catches presses up to 9 frames early and keeps a held button until it can fire (tests) |
| 2 | **Moving is fun on its own** | Dash-dancing, short hops, fast falls, drifting and ledge play are fun on an empty stage | Ultimate-timing tests (§7); the owner's 15-minute empty-stage session |
| 3 | **Hits are heavy and readable** | Every hit freezes, shakes, sparks and sounds; you can see who hit whom | PLAN §3.7 checklist; blind on/off test of each effect |
| 4 | **Neutral has real decisions** | Every option beats something and loses to something; missing is punished | Frame-data rules test; how many different moves land KOs |
| 5 | **Getting hit isn't the end** | DI, SDI, teching, ledge options and recovery mixups leave a choice | Combo-graph test proves no infinites; comebacks counted |
| 6 | **Four at once stays fair and readable** | Third parties are fun, pile-ups make sense, nobody is locked out | Pile-up tests; KO review ("did you see what hit you?") |

## 2. The shape of a fight

Every exchange goes: **neutral** → someone lands a hit → **advantage** for one, **disadvantage** for the other → back to neutral, or a **KO**. Each phase needs tools on both sides:

| Phase | Attacker's tools | Defender's tools | Built in |
|---|---|---|---|
| Neutral | Walk, dash, dash dance; short-hop aerials; projectiles; grabs | Shield, parry, dodges, punishing a missed attack | M1, M2 |
| Advantage on the ground | Jab and tilt strings, grabs and throws, tech chasing, jab locks | DI, SDI, tech in place or rolling, getup options | M2 |
| Juggle (defender above) | Up air, up tilt, up smash, platform traps | Air dodge, air jump, fast fall, drift, landing mixups | M1, M2 |
| Edgeguard (defender off stage) | Ledge trump, off-stage aerials, **meteor smashes (spikes)** | High, low or ledge recovery; air dodge; up-special mixups; ledge getup options | **M1 (ledges, built)**, M2 |
| KO | Smash attacks, kill throws, spikes, back airs | DI and LSI for survival | M2 |

## 3. How a fighter works inside

A fighter is always in exactly one **state** with a frame counter. Both are integers in the sim state, so rollback copies them and a replay reproduces every frame (PLAN §12.2). Code: `core/fighter.gd`.

| Group | States | Milestone |
|---|---|---|
| Ground | idle, walk, dash (initial dash), run, run turn (skid), crouch, jumpsquat, landing | **M1, built** |
| Ground (Ultimate's own split) | standing turn, dash back, skid (the run brake, apart from the run turnaround), teeter [07] | MVP |
| Air | airborne (drift, fast fall, air jump), trumped (pushed off a ledge) | **M1, built** |
| Air (fighting) | air dodge, helpless (after up special) | M2 |
| Ledge | hang, climb, roll, jump | **M1, built** |
| Ledge (fighting) | ledge attack | M2 |
| Life | respawn platform, out of Lives | **M1, built** |
| Fighting | attack (plays a move's windows), hitlag, hitstun, tumble, tech, knockdown and getups, shield, shield stun, shield break, parry, rebound (clank), roll, spot dodge, grab, grabbed, thrown | M2 |

Each state has one function with all its exits in one place. Every button goes through the input buffer (§4.1). Each stick action has Ultimate's own threshold and window, counted from when the stick left neutral [01 §1.3]: dash past 0.85 within 2 frames (LIKELY), tap jump 0.7 within 3, fast fall −0.66 within 4, platform drop −0.6875 within 6, roll 0.7 within 4, spot dodge −0.7 within 4, crouch at −0.66, tilts at 0.25, smash attacks as in §4.3. Built: one flick (neutral to the edge within 3 frames) for dash, fast fall and platform drop; the MVP takes Ultimate's.

## 4. The rules, system by system

Values are Ultimate's (reference file, read 2026-12-07), corrected on 2026-12-08 from the parity research. A number in brackets, like [02], names the file in `docs/research/parity/` that holds the rule and its sources. Values are SURE unless marked LIKELY or UNSURE. "Check" marks one we couldn't confirm; it is looked up again before that system is built. The exact integer rules for the MVP are in `docs/MVP.md`; what waits for wave 2 is in its §1.2 and in `docs/PARITY.md`.

### 4.1 Movement (M1, built)

| Rule | Ultimate | Ours |
|---|---|---|
| Speeds and gravity | Mario: walk 1.155, dash 1.936, run 1.76, air 1.208, gravity 0.087, fall 1.5 / 2.4 | Same × 2.092 px |
| Jumpsquat | 3 frames | 3 |
| Full hop | Sped up for its first 4 frames (55 % of its height), then a normal rise | Same |
| Short hop | Let go of jump before leaving the ground; jump + attack = short-hop aerial; two jump buttons = short hop | Release built; the combos come with attacks (M2) |
| Double jump | As high as a full hop for an average fighter; the stick sets its direction | Same |
| Walk | Speed follows the stick: full walk speed only at full tilt. Walking starts past 0.18 (LIKELY) [07 §1.2] | Built: speed follows the stick |
| Standing turn | A push back past −0.2 turns a standing fighter; the facing flips after 1 frame (LIKELY) [07 §1.2] | MVP |
| Fast fall | While moving down, the stick to −0.79 within 3 frames (Ultimate −0.66 within 4; ours came by accident): fall speed jumps straight to fast-fall speed (about ×1.6). Starting an aerial ends it and uses up the flick; a new one can follow. None while tumbling (LIKELY) [07 §1.7, 01] | Built at or after the peak, with the 3-frame flick; the MVP takes Ultimate's |
| Dash | Initial dash 10 to 15 frames, from a flick past 0.85 within 2 frames (LIKELY). Full dash speed at once, held for 6 frames (LIKELY). A dash back can start on the dash's frames 1–6 and again from frame 13; it stands still 3 frames first (LIKELY). A new forward dash from frame 15. Held at 0.75 or more when the run opens: run; otherwise the dash ends standing, with no skid (LIKELY). No crouch or platform drop out of the dash itself (LIKELY) [07 §1.3] | Dash 10 frames; the MVP adds the rest |
| Run, skid, run turnaround | Run while the stick stays at 0.75 or more. Below 0.75 the run brakes: the skid (LIKELY). A skid that ends at an edge teeters. Back past −0.6 gives the run turnaround: the facing flips on its frame 1, and a jump then goes backward with the run's momentum (RAR). Shield is ignored during it [07 §1.4] | Built as one skid-and-turn state; the MVP splits it |
| Crouch | Stick at −0.66 or lower, from standing or walking, or at the end of a skid; not from a dash or a run (LIKELY) [07 §1.5] | Built; the MVP takes Ultimate's threshold |
| Teeter | Walking slowly into an edge stops there and teeters; a run goes off; any action ends it (LIKELY) [07 §1.5] | MVP |
| Landing | Light landing 2 frames of lag. A heavy landing costs 2 to 6 frames per fighter, after falling at top speed for a while (LIKELY; what the game's value means is UNSURE). An aerial that lands in its auto-cancel window gets a heavy landing (LIKELY) [07 §1.8] | 2; heavy landings come with the MVP |
| Buffer | A press counts for 9 frames (7 + 2). A held button waits as long as it is held (the hold buffer): a smash held in the air charges on landing [01 §1.4] | 9. Built press-only; the MVP adds the hold buffer (§0) |
| Platforms | Jump up through thin platforms. Drop with the stick at −0.6875 within 6 frames, from standing, walking or crouching, not from a run or the start of a dash (LIKELY). Holding down while landing on one falls through it (LIKELY). Never from shield [07 §1.9, 01] | Built with the 3-frame flick; the MVP takes Ultimate's |
| Waveland | An air dodge into the ground keeps ×0.85 of its sideways speed, at most 2.0 units/frame, then traction; it stops at edges [07 §1.9, 03] | MVP |
| Facing | Only turns on the ground and on ledges | Same |
| Edge cancel, footstool, wall jump | Exist in Ultimate. Only a few specials edge-cancel; aerial, air dodge and special-fall landings never do [06 §1.8, 07] | Wave 2 (`docs/PARITY.md`) |

### 4.2 Ledge, the "stage grab" (M1, built)

| Rule | Ultimate | Ours |
|---|---|---|
| Grab | Automatic near a ledge, facing either way, only while moving down (LIKELY); the box behind you is 40 % shorter. Holding the stick below −0.66 never grabs. The fighter moves to the hang point over 2 frames and can be hit during them [06 §1.1, §1.2] | 20 px in front, 12 behind. Built: also grabs at zero vertical speed, and snaps at once; the MVP takes Ultimate's |
| Grab animation | 19 frames; options from frame 20. Slower on repeated grabs: rates 1, 1, 0.9375, 0.875, 0.8125, 0.75, so about 19, 19, 20, 22, 23 and 25 frames [06 §1.2] | Built: always 19; the MVP slows it |
| Intangibility | 60 × airtime/300 + 44 − 44 × %/120 + 19 frames (23 to 123); the first 2 frames can be hit | Same (% joins the formula in the MVP) |
| Regrabs | No intangibility without landing or being hit in between; at most 6 grabs before landing or being hit. The getups' intangibility shrinks on repeated grabs, at every ledge: ×1, then ×0.8, ×0.5, then none [06] | Built: full every time; the MVP adds the shrink |
| Ledge trump | Grabbing a held ledge pushes the holder away at 0.9 units/frame; they act again on frame 28 (the param dumps [06 §1.4]) | Same: 28 frames, 482 sub-px/frame; tested |
| Regrab timer | 44 frames after leaving by a drop, the hang timeout or a trump (which exits set it: LIKELY). 30 frames after any hit that causes hitstun, on or off the ledge (LIKELY). After a ledge jump: none or 44 (UNSURE) [06 §1.4] | Built: 44 after a drop or the timeout, 28 after a trump; the MVP takes Ultimate's |
| Hang time | 6.5 s at any %, then you let go and tumble [06 §1.2] | 390 frames. Built as a plain fall; the MVP tumbles |
| Options | Climb (stick toward the stage), roll (shield), jump (jump, or a tap up even with tap jump off), attack (attack or special); drop (down or away) ends intangibility at once. A jump, attack or roll pressed during the grab animation comes out on frame 20; a climb or a drop can't be buffered. The inputs are LIKELY [06 §1.3] | Built except attack (wave 2); the MVP adds the tap up and stops buffering climb and drop |
| Getup timings | Climb 34 frames, intangible 1–33; roll 45, intangible 1–25; jump 14, intangible 1–12, then you act in the air; attack 55, intangible 1–26, hits on its last 3 intangible frames, 9 % (Mario). The ledge jump has its own rise (Mario 38.165 units, 80 px) and moves 0.6 units/frame toward the stage (values SURE, meaning LIKELY) [06 §1.3] | Built except attack; tested. Built: the ledge jump is a double jump; the MVP takes Ultimate's |
| Held stick | Doesn't climb by itself | A push after the grab is needed |

### 4.3 Attacks and aerials (M2)

| Rule | Ultimate |
|---|---|
| Moveset | Jab, 3 tilts, dash attack, 3 smash attacks, **5 aerials (neutral, forward, back, up, down)**, 4 specials, grab, pummel, 4 throws (PLAN §3.3) |
| Smash input | Attack with the stick flicked from neutral: up and down smash past 0.72 within 4 frames; forward smash within 6 frames (its threshold isn't among the published values: ours is 0.8, unverified). Smash-input side specials: 8 frames by SmashWiki, 4 in the game data (UNSURE). Slower is a tilt; tilts need 0.25. The right stick gives a smash 1 frame later than a flick, and holding it charges the smash. A stick-sensitivity setting (low, medium, high) moves each smash window by 1 frame and leaves dash, tap jump, fast fall and platform drop alone [01 §1.2, §1.3] |
| Smash charge | Up to 60 frames for ×1.4 damage, then can hold 2 more seconds with no gain |
| Short-hop aerials | ×0.85 damage and shieldstun |
| Aerial landing lag | Per aerial, low: typically 7 to 14 frames. Landing in the early or late auto-cancel window gives only the normal landing, a heavy one (LIKELY) [07 §1.8] |
| Up special | Helpless afterwards (drift, fast fall, ledge grab only) until landing, unless the move says otherwise. Landing lag from helpless is set by each up special (Marth's 24 frames), so it goes in the move data |
| Sweetspots | Each move can have a strong "critical" part and a weak part |
| Frame data | Sword fighters: jab 4–5, tilts 6–12, smashes 6–31, aerials 5–16 startup, grabs 6–11 (reference §4). PLAN §3.6 bands use these |

### 4.4 Damage, knockback and launch (M2)

| Rule | Ultimate |
|---|---|
| Knockback | `KB = ((((p/10 + p×d/20) × 200/(w+100) × 1.4) + 18) × s + b) × r`. p = % after the hit, without the 1-on-1 ×1.2; d = damage with only 0.3 of the stale or fresh change, D × (1 − 0.3 × (1 − S)), S = the stale factor (1.05 when fresh); w = weight; s = knockback growth / 100; b = base knockback; r = launch rate × crouch 0.85 × rage, applied last. Capped at 2500, and the vertical launch speed at 15 units/frame [02 §1.1] |
| Set knockback | Same launch at any %: p = 10 and d = the set value. Staling, rage, crouch and launch rate don't change it, and it gets no balloon speed-up [02 §1.1] |
| Rage | ×(1 + (p − 35)/115 × 0.1) for the attacker between 35 % and 150 %, up to ×1.1 |
| Stale moves | 9-slot queue of your last hitting moves, each copy cutting damage by its slot: 0.09, 0.08545, 0.07635, 0.0679, 0.05945, 0.05035, 0.04255, 0.03345, 0.025. A fresh move ×1.05. A move that hit a shield counts at 0.85 of its slot. Being KO'd clears your queue [02 §1.1] |
| Launch | KB × 0.03 units/frame (× 2.092 px), slowing 0.051 units/frame each frame along its own direction; the fighter's own gravity is a separate velocity on top. **Balloon knockback:** over 32 frames of hitstun, each real frame advances the launch and the hitstun by m frames, m starting at ×1 to ×6 and shrinking back to ×1 (the exact steps, which reproduce Ultimate's published examples, are in reference §5). Strong hits look explosive and end sooner without going further (the exact routine is LIKELY [02]). Tumbling launches outside 70°–110° get Smash 4's small gravity boost, 5 × (gravity − 0.075) (LIKELY). **Bounces:** a tumbling fighter who meets a floor at 0.8 units/frame or more bounces with ×0.9 of his speed; a wall or ceiling at 1 or more, ×0.95, held against it 2 to 20 frames (how the hold is worked out: UNSURE); each bounce cuts the hitstun to ×0.8. Slower, he stops against the wall or ceiling [05 §1.3]. **On the ground:** a hit that doesn't lift him slides him, slowed by his traction, at most 8.3 units/frame (LIKELY). A downward hit on a standing fighter bounces him off the floor only if it tumbles, with the knockback cut (×0.8 in the calculator; UNSURE); otherwise he isn't launched at all [02 §1.7] |
| Stacking | Only between different attackers or objects. A new launch under 0.5 × his current launch speed does nothing; 0.5 to 0.9 × adds to the old one's direction, keeping the old speed and hitstun, with no DI; anything stronger replaces it [02 §1.1] |
| Angles | Per hitbox. 361 (Sakurai angle): ground 0° up to 60 KB rising to 38° at 88 KB; air 38° |
| Weight | Average 100 (Ultimate's cast runs 62 to 135) |
| 1-on-1 | Damage ×1.2 when the match started with exactly 2 players and items off (Ultimate's duel rule). It changes the % only: knockback, hitstun, hitlag and shieldstun use the damage before it. Pummels get it too [02 §1.1, 04 §1.6]. Applies to our 2-player matches, not to a 4-player match that is down to 2 |

### 4.5 Hitlag, hitstun, DI and teching (M2)

| Rule | Ultimate |
|---|---|
| Hitlag | ⌊⌊⌊(d × 0.65 + 6) × h × e × s⌋ × p⌋ × c⌋ frames, the same for both fighters. d = damage after staling (not the 1-on-1 ×1.2); h = the hitbox's multiplier; e = 1.5 for electric hits; s = 0.67 on shield; c = 0.67 for crouch cancel. Capped at 30 before p (20 for a crouch-cancelling victim). p, the player count: only when the hitlag so far is over 10 frames, 1 − (H − 10)/20 × (1 − pc), with pc 1 for 2 players, 0.925 for 3 and 0.862 for 4; not for projectiles. A 15 % hit freezes 15 frames, a 30 % hit 25. The squeeze above 15 frames (⌊x × 0.3 + 10.5⌋) happens only with the Spirits rule on, and a minimum of 5 has a single source (UNSURE) [02 §1.4] |
| Hitstun | ⌊max(KB × 0.4, 5)⌋ − 1 frames, so at least 4. Landing in hitstun that doesn't tumble: the rest of the hitstun, plus 1 frame, replaces the landing lag (LIKELY) [02 §1.3, 05 §1.6] |
| Tumble | When ⌊KB × 0.4⌋ is 32 or more, counted before the −1: KB 80 and up, which leaves 31 frames of hitstun (LIKELY). Can tech out of it. No fast fall while tumbling (LIKELY). Once hitstun is over it ends by an aerial, jump, special, air dodge, tech or ledge grab; no sideways-flick exit was found for Ultimate (UNSURE) [02, 07 §1.7] |
| Hitstun cancel | Tumble only. Air dodge from frame 40 once launch speed is below 2.5; aerial from frame 45 below 2 (Ultimate, per SmashWiki, the param dumps and the community calculator's code) [02 §1.3] |
| DI | Tumbling launches only. The stick on the last hitlag frame bends the launch, most at right angles: up to 9.74° (0.17 rad), kept from Smash 4 [02 §1.5] |
| LSI | Tumbling launches only, after DI: launch speed × (1 + 0.095 × y) with the stick up and × (1 − 0.08 × y) with it down, y from 0 to 1 either way (×1.095 to ×0.92). None when the angle after DI is 65°–115° or 245°–295° [02 §1.5] |
| SDI | During hitlag, a stick push past 0.7 (LIKELY) moves you 2 units (4.2 px) × the hitbox's SDI multiplier; the next push is read 4 frames later. ×1.15 after every 5 hits in a row. A grounded hit that doesn't lift you drops the vertical part. Automatic SDI only for electric, paralyze, crumple and autoshift hits and 0-hitlag projectiles. On a shield: sideways only, ×0.66 [02 §1.5, 03 §1.1] |
| Screen shake and flash | A launch shakes the screen from 50 frames of hitstun (medium) and from 70 (large), only when it tumbles (values LIKELY, unit UNSURE; PLAN §3.7's 85 and 95 are wrong [08 N3]). A hit of 160 KB or more flashes the screen (LIKELY). The shake sizes weren't found [08 #27–#29] |
| Crouch cancel | Crouching victim: ×0.85 knockback, ×0.67 hitlag (attacker too) |
| Teching | While tumbling, a shield press counts if it came less than 12 frames before touching a floor, wall or ceiling (the contact frame and the 11 before it). It fails if the press before it came less than 28 frames earlier. These are the game's values; SmashWiki's 11 and 40 count differently or are Brawl's [05 §1.1]. A press during hitlag counts. Once hitstun is over, a held shield techs a floor landing. Checks start on launch frame 3 (LIKELY). Too fast to tech: 6 units/frame on walls and ceilings, about 3 on the floor (LIKELY). Floor: stick x 0.2 or more gives a tech roll (40 frames), otherwise a tech in place (26); both intangible 1–20. Wall tech: intangible 1–20, holds 5 frames, then pushes off at 0.5. Wall-jump tech (jump held, or stick up 0.7): no intangibility. Ceiling tech: 26 frames, intangible 1–17. A grounded meteor can never be teched [05 §1.1, §1.2] |
| Missed tech | A 25-frame bound with no actions. Then he lies there: he can be hit but not grabbed. He picks a getup attack (attack or special: 45 frames, 7 %), a getup roll (stick x 0.2: 35 frames), a neutral getup (stick up: 29 frames, intangible 1–22; shield does nothing, as in vanilla Ultimate) or waits. 220 frames after the bound (245 from the landing; LIKELY) a neutral getup starts by itself [05 §1.3, §1.4] |
| Lock (jab lock) | During the bound, a hit at 0° or 180° under 120 KB, or a downward hit that doesn't tumble, keeps him on the floor. A 0° or 180° hit of 120 KB or more turns to 32° and launches him. At most 2 locks. He keeps every getup option and is not forced up; Melee's jab reset doesn't exist in Ultimate [05 §1.5] |

### 4.6 Meteor smashes, the "spikes" (M2)

| Rule | Ultimate |
|---|---|
| What | Any hitbox angled downward: usually a down air, sometimes a sweetspot of another aerial or a special |
| Off stage | Sends the victim down to the bottom blast zone: the classic edgeguard KO |
| Meteor blast line | A meteor-smashed fighter launched at 3 units/frame or more is KO'd about 25 units below the camera's edge, before the bottom blast line, so spikes KO sooner (Ultimate only) [02 §1.7]. Wave 2 (`docs/PARITY.md`) |
| On stage | If the hit tumbles, the victim bounces off the ground and **can't tech** (knockback cut ×0.8 in the calculator; UNSURE). If it doesn't tumble, he isn't launched at all: hitstun only [02 §1.7, 05 §1.1] |
| Meteor cancel | **None.** Ultimate removed it: no jumping or up-special straight out of a spike |
| Feedback | Its own sound and spark, so the KO reads |

### 4.7 Clanking and priority (M2)

| Rule | Ultimate |
|---|---|
| Ground vs ground | Two ground attacks whose hitboxes meet clank if within 9 % damage: both rebound. More than 9 % stronger wins and keeps going |
| Rebound | ⌊(d + 4) × 15/8⌋ frames (max 58), with d the stronger hit's damage, the same for both fighters; after a freeze equal to the stronger hit's hitlag [09 §1.6] |
| Aerials | **Never clank** with ground attacks or other aerials; both hits land. They do clank with projectiles: the aerial freezes, then carries on, never a rebound [09 §1.6] |
| Projectiles | Clank with attacks and each other by the same 9 % rule |
| Grabs | Lose to any attack: the grabber takes the full hit, and a fighter he had caught is let go with 3 %. Two grabs meeting cancel each other: 1 % each, and both rebound [04 §1.4, 09 §1.6] |
| Clank frame | The two clankers can't hit each other on that frame. Until its rebound begins, a clanking attack can still hit bystanders [09 §1.6] |
| Same-frame hits | Both land (a trade). The order Ultimate applies them in wasn't found; the MVP follows Melee's (MVP §5) |

### 4.8 Shield, parry and dodges (M2)

| Rule | Ultimate |
|---|---|
| Shield | 50 HP; attacks deal ×1.19 to it; drains 0.15/frame held, regrows 0.08/frame released, after a 10-frame wait (LIKELY); breaks at 0. The bubble's radius is the fighter's own × (HP/50 × 0.85 + 0.15), so a weak shield can be poked: a hit that reaches a body part outside it is a normal hit. A slow stick push tilts it; a second shield button or special locks it, so pushes only tilt it. Hitlag on a shield ×0.67. Pushback can't push a shield off an edge (no edge slip since Smash 4) [03 §1.1] |
| Shield break | Flies straight up to a height per fighter (Mario 44.1 units), intangible for the flight. Then falls, is knocked down on landing, stands up, and is stunned 400 − % frames, with no minimum. Mashing cuts 3 frames per stick input and 5.4 per button. Any hit that makes him flinch ends the stun. Then a 33-frame wake-up; the shield comes back at 37.5 [03 §1.7] |
| Shield drop | Must be up 3 frames first; dropping takes 11 frames. Jump, up smash and up special cancel the drop at any time; a grab doesn't [03 §1.5] |
| Parry | Release shield and get hit in the first 5 frames of the drop: no shield damage, intangible; the attacker freezes 14 more frames, the defender 11, and the defender acts 3 frames sooner than after a normal block. A thrown weapon parried: the defender freezes 1 frame less than on a block, its thrower not at all. One per drop |
| Shieldstun | ⌊0.8 × d × t × m × p + 2⌋; d after staling and the short-hop ×0.85; t = 0.725 smash attacks, 0.33 aerials, 1 otherwise; m = the hitbox's own multiplier; p = 0.29 for projectiles (only when t and m are 1); cap 60. Hitting a shield stales the move. Several hits on one frame: the highest shieldstun counts. After 10 blocked hits in a row, a roll or spot dodge can cancel it [03 §1.2] |
| Pushback | Defender: min(0.09 × (the unrounded shieldstun + 1), 1.3) units/frame away from the attacker, then slowed by traction. Attacker: 0.04 × d + 0.025 backwards, with his traction ×1.1 until it ends [03 §1.3] |
| Out of shield | Jump, up smash, up special, grab (4 frames slower right after shieldstun), roll, spot dodge. No dropping through a platform from shield |
| Roll | Stick past 0.7 within 4 frames. Forward: 29 frames, intangible 4–15, and it turns you around. Back: 34, intangible 5–16. About 66 px either way (LIKELY). Stops at an edge [03 §1.8] |
| Spot dodge | Stick below −0.7 within 4 frames. Intangible 3–17 of 25. From frame 21 any ground attack, specials included, cancels it (so 20 frames if cancelled); not a grab or a dash attack [03 §1.9] |
| Dodge staling | One level, 0 to 5, shared by rolls, the spot dodge and both air dodges (not ledge rolls). Each level slows the animation (spot dodge and forward roll +0.06, back roll +0.1, air dodges not at all), moves the intangibility toward the stale values, and shortens the directional air dodge (×1 down to ×0.667 of its distance). It drops 1 level every 120 frames, and 1 more once 60 frames pass after the last dodge could act [03 §1.11] |
| Air dodge | Once per airtime (back after landing, being hit or a ledge grab); out of tumble once hitstun is over. **Never helpless afterwards.** Neutral: Mario 52 frames, intangible 3–29, keeps momentum, landing lag 10. Directional when the stick is past 0.66 (LIKELY): a 4-frame pull the other way, then 4.2 units/frame along the stick over 20 units, slowing to 1.3 (the curve: UNSURE); Mario 71 frames down, 86 sideways, 115 up; intangible 3–21; can grab a ledge from frame 24; landing lag 10 to 20, more the earlier you land. Into the ground it wavelands (§4.1) [03 §1.10] |

### 4.9 Grabs and the mash (M2)

| Rule | Ultimate |
|---|---|
| Grab | The grab button (L or R on a Pro Controller), shield + attack, or attack while shielding: standing, dash or pivot. Beats shield; loses to any hitbox (§4.7); can't grab a fighter lying down; doesn't catch one behind the grabber (LIKELY). Against airborne targets the grab box is half as thick, not shorter [04 §1.3, §1.4, 01 §1.1] |
| After a block | The fighter who hit a shield can't grab its owner for ⌊0.8 × (shieldstun + 11)⌋ frames (LIKELY) [03 §1.4] |
| Hold time | ⌊90 + 1.7 × %⌋ frames, with the % at the grab; at least 19 [04 §1.5] |
| **Mashing out** | Each stick direction cuts 8 frames, each button 14.4. The same input can't count on two frames in a row; same-action buttons count every 2 frames, alternating ones every 3. The victim flashes when 180 frames or fewer remain. At most one input counts per frame; the right stick and taunts don't count [04 §1.5] |
| Release | Ground or air release: both fighters stuck 29 frames. Holding jump or up just before forces an air release (not during a pummel). Then 60 frames before you can be grabbed again, after a throw too [04 §1.8, §1.11] |
| Pummel | About 1.3 %, 15 to 21 frames each, mostly hitlag; the victim can mash during it. Pummels stale like any move, and the 1-on-1 ×1.2 applies to them [04 §1.6] |
| Throws | 4 directions; can't be escaped once started; the thrower is **invincible, not intangible,** until the release: hits connect and cause hitlag but do nothing. The release itself has no hitlag (×0), so no SDI. Throws don't force tumble (LIKELY). Speed doesn't depend on weight; only earlier hits of a throw can hit bystanders. Typical release frames 13 to 44, totals 27 to 59 [04 §1.7] |
| Hits during a grab | Whenever the grabber and/or the victim enter knockback, the victim takes an extra 3 %. A third fighter's hits on the held victim are armoured up to 10 % in all; the hit that crosses 10 % launches him [04 §1.9] |

### 4.10 KO, respawn and the match end (M1, built)

| Rule | Ultimate | Ours |
|---|---|---|
| Platform | After a KO the fighter is gone for 60 frames; the platform then comes down for 60 frames and waits up to 240 more (the 5 s are descent plus wait). Intangible on it; leave by moving or attacking. Whether you can leave during the descent wasn't found; probably not [08 #14–#17] (times LIKELY) | Built: on the platform at once, may leave after 30 frames (no source found), forced off at 300. The MVP: leave from frame 120, forced off at 360 |
| After leaving | **Invincible, not intangible:** hits connect and the attacker freezes, but they do nothing. 60 to 120 frames, fewer the longer you stayed; the exact curve wasn't found [08 #18–#19, 09 §1.3] | Built: intangible, 120 shrinking to 60. The MVP: invincible, 120 shrinking evenly to 60 over the 240-frame wait (the straight line is our pick, unverified) |
| Top blast line | KOs only a fighter launched upward fast enough: 2.4 units/frame (LIKELY). Which speed is compared isn't stated; Melee compares the launch speed. Anyone else can go above it and come back [08 #20] | Built: anyone above it is KO'd. The MVP: KO only when the launch's upward speed is over 2.4, as Melee does |
| End of the match | The last KO ends it: Finish Zoom if the game predicted the winning hit, then "GAME!" (the time to "GAME!" wasn't found). If the last fighters lose their last Lives on the same frame, Sudden Death follows, not a draw [08 #11, #35] | Built: no match end yet. The MVP stops the fight at the last KO; a same-frame last KO is a draw until Sudden Death comes in wave 2 |

### 4.11 Hitboxes and hurtboxes (M2)

| Rule | Ultimate |
|---|---|
| Shapes | Spheres and capsules, for hitboxes and hurtboxes. Our move JSON stores them per frame window (PLAN §12.4) |
| Overlapping hitboxes of one move | Only the lowest ID counts that frame; a move hits each target once unless it's a multi-hit |
| Sweep | A hitbox covers last frame's position too and the line between, so fast swings can't skip a target; hurtboxes don't sweep. On a hitbox's first frame there is no last position, so presumably no sweep (UNSURE) [09 §1.1] |
| Glancing blow | A hitbox that reaches less than 0.1 units into a hurtbox doesn't connect: no damage, no freeze for the target, and the move can still hit on a later frame [09 §1.1] |
| Hurtboxes | Capsules on body parts, each tagged head, body or legs (our zones, PLAN §3.4). The part only limits which hitboxes can reach it; no general damage multiplier by part was found (ours: §0) [09 §1.2]. Intangibility or invincibility can cover one part. Intangible: no hit and no hitlag, and the hit isn't used up. Invincible: hitlag for the attacker but no damage or knockback, and the hit is used up. Training colours: intangible blue, invincible green [09 §1.3] |
| Angle flipper | Set per hitbox. Forward (the attacker's facing): every jab, nearly every dash attack, forward tilts, forward smashes and forward airs. Backward: back airs. The rest by position, away from the attacker (Mario's up and down tilts, up and down smashes, neutral, up and down airs) [02 §1.6, 09 §1.5] |
| Special angles | 361 Sakurai, 362 radial, 368 pull-in for multi-hits |
| Angle 0 | 32° at 120+ KB; angle 180 stays. Under that, a 0° hit on a grounded target slides him along the floor and never tumbles, whatever the hitstun [02 §1.6, §1.7] |
| Vertical launches | Tumbling launches at 70° to 110°: during hitstun, fall speed 1.8 and a lower gravity, 0.042 + 0.000336 × weight (0.0756 at weight 100) [02 §1.2] |
| Set knockback | p = 10 and d = the set value in the formula; weight counts, rage and staling don't |
| Per-hitbox fields | Damage, angle, BKB, KBG or set KB, hitlag, SDI and shieldstun multipliers, shield damage, clank, body zone, pull point, force KB, disable tech, critical |

## 5. Rules Ultimate doesn't settle for us

1. **Peaks and valleys, not average.** Sakurai's balance rule is to make fighters distinct ([Nintendo Life](https://www.nintendolife.com/news/2024/08/video-keep-your-peaks-and-valleys-sakurai-explains-fighter-balance-in-smash-bros)). A great axe is slow and launches far; a katana is fast and precise. Each class gets a real weakness.
2. **Four players is not 1v1.** Some moves useless in 1v1 are good in free-for-all ([Source Gaming](https://sourcegaming.info/2016/04/09/sakurai-on-balance/)). Each weapon class gets one "crowd" move.
3. **Commitment.** A missed smash attack must be punishable: the frame-data test checks every smash's end lag is longer than the fastest dash attack takes to arrive from mid-range.
4. **Readable at a glance.** Smash attacks flash on their first frame; armoured frames show a red outline; launch trails carry the attacker's colour.

## 6. Tools, because tuning is where fighting games are made

| Tool | What it does | When |
|---|---|---|
| **Training overlay** | State, frame counter, speeds (built); later hitboxes and hurtboxes (Ultimate has none; we add it), the intangibility colours (blue intangible, green invincible), damage with decimals, combo counter, frame-data readout | Started in M1 |
| **Training mode** | Ultimate's set: speeds 1×, 1.5×, 2/3×, 1/2×, 1/4× and frame advance; trajectory guide at 0, 50 and 100 %; fixed damage; stale-moves toggle; up to 3 dummies | M2 |
| **Live tuning panel** | Change movement and hit-feel numbers while playing. A plain Godot Control panel (not imgui-godot, a native add-on with its own export step): one slider per number, grouped ground, air and ledge, applied at once; named presets saved as JSON; reset to defaults and reset positions; game speed 1, 1/2, 1/4 and frame step. Ultimate's stick thresholds and windows (found in the param dumps [01 §1.3], MVP §2.3) go on it too. Only the dead zone (24 of 127) and the forward-smash threshold (102, 0.8) are our own, and unverified. The numbers move from constants into one tuning object that the sim owns, saves with replays and checks between online peers, so a tweak can never desync | M1 (next) |
| **Move editor** | Scrub a move frame by frame, drag hitboxes, edit windows; writes move JSON (PLAN §12.4) | M2 |
| **Replays** | Seed + inputs for the last 5 matches; scrub and step | M2 |
| **Training dummy** | Ultimate's behaviours (stand, walk, jump, evade, attack, controlled by a second player) plus ours: shield, random tech, mash; DI and SDI none, a little or a lot | M2 |
| **SyncTest, network-condition simulator** | The fight stays identical under rollback and bad connections. A forced-rollback setting rolls back every frame; on a checksum mismatch both sides write each frame's inputs and fields as JSON, and a diff names the first field that differs (the Log Inspector idea from Snopek's rollback addon) | M2, M3 |

## 7. How we prove it's good

**Automated, on every change** (`.\run_tests.ps1`, 34 tests passing):

| Test | Checks | Status |
|---|---|---|
| Ultimate timings | Run across the main platform in about 81 frames; full hop 76 px and about 56 frames in the air; short hop 37 px and about 40; fast-falled 28 and 39; double jump as high as a full hop | **Built, passing** |
| Movement and ledge rules | §4.1, §4.2, §4.10: dash dance, skid turn, walk speed, short hop by release, fast fall, platforms, buffer timing, ledge intangibility and its 2-frame gap, no auto-climb, hold down to skip, no regrab intangibility, 6-grab limit, drop, trump, Lives and respawn | **Built, passing** |
| Determinism | Same inputs, same result; rollback re-simulation matches; every state field survives save and load | **Built, passing** |
| Ultimate formulas | Hitlag, hitstun, knockback, shieldstun, stale moves, rage, grab hold and mash values match §4 at sample inputs | M2 |
| KO % | Every smash attack KOs a weight-100 target between 100 and 150 %, sideways from the ledge and upward from centre stage | M2 |
| Frame-data rules | Every move's startup in its band; smash attacks punishable on shield | M2 |
| Combo graph | No pair of moves loops forever at any %; flags any true combo longer than 5 hits | M2 |
| Budget | One sim step for 4 fighters under 1 ms (about 35 µs now) | **Built, passing** |

**Humans, every milestone** (written up in `docs/playtests/`):

| When | Test | Pass mark |
|---|---|---|
| M1 | 15 minutes moving on an empty stage; rate responsiveness, weight, air control and ledge feel 1 to 5 | Every score 4+; every "felt off" note gets a fix or a reason |
| M1, M2, M4 | **Side by side with Smash Ultimate**: 10 minutes of Ultimate (Mario or Marth), then 10 of ours, same controller | The 3 biggest differences go on the fix list; nobody says "this doesn't feel like Smash" |
| M2 | Blind A/B: hitstop and shake on, then off | Testers prefer "on" and can say why |
| M4 | 10 matches, 2 players, on the couch and online | They want an 11th; 9 of 10 KOs are "I saw what hit me" |
| M5 | 4 friends, 5 matches | Matches last 2 to 3 minutes; KOs come from 6+ different moves; nobody calls a KO unfair without a fixable reason |

**Logged from every playtest match** (replays are just inputs): match length, the % and move of every KO, third-party KOs, spikes, shield, parry and dodge use, ledge recoveries, grab escapes.

## 8. Build order

1. **M1 (built; tuning next):** the state machine and full movement kit on Ultimate's timings, thin platforms, Ultimate's ledge rules, Lives and respawn, the fixed-camera test stage, the overlay and the tests. Next: the live tuning panel, then the owner's 15-minute and side-by-side tests.
2. **M2:** fixed-point maths; hurtboxes and hitboxes from move data; a placeholder moveset with all 5 aerials and a spike; §4.3 to §4.9 in order; stale moves; the move editor; SyncTest; the formula, KO % and combo-graph tests.
3. **M3:** rollback netcode, so every later feel test also happens online.
4. **M4:** the Gladiator's full moveset, the feel checklist (sparks, shake, sounds) and the Ultimate side-by-side test again.

## 9. If it doesn't feel good

Compare it with Ultimate first: if Ultimate does it differently, do what Ultimate does. Then the levers, in the order they usually fix things: movement numbers, hitstop and shake strength, landing lag, launch speed against blast zones, shield strength. Each is one number, changed live and checked by the tests in minutes. If the M4 test still fails, nothing new gets added until feel passes (PLAN §14).

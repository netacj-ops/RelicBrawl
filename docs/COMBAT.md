# Combat: how the fight works, and how we make sure it's good

The fight *is* the PvP experience: every minute of a Warband Run that isn't spent in the Armoury is spent here. If fighting isn't good, loot can't save it. This file is the combat rulebook. PLAN §3 summarises it; where they differ, this file wins. The raw Ultimate numbers and their sources are in `docs/research/smash_ultimate.md`.

**The short answer to "how will it be good":**
1. Copy the rules and timings of the best platform fighter there is, Smash Ultimate (§0).
2. Build the fight first, on placeholder boxes, before any art or loot.
3. Give it real tools (training mode, move editor, live tuning, replays), so tuning takes minutes.
4. Prove every rule with automated tests, and every milestone with human playtests that have pass marks, including side by side with Ultimate.

---

## 0. Smash Ultimate is the rulebook

**Owner's direction (2026-12-07): the combat works exactly like Super Smash Bros. Ultimate.** That covers movement, aerials, meteor smashes (spikes), ledge grabs ("stage grab"), shields, dodges, grabs, knockback, DI, teching and everything else. Where the Smash games differ from each other, we follow Ultimate. Where we don't know Ultimate's number, we look it up before inventing one; whatever is still unknown is listed in the reference's §11.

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
| Only presses buffer. Ultimate's 9-frame window is kept, but holding a button through an animation doesn't fire it | Ultimate's held-button buffer causes actions players didn't mean; it's its most-criticised input rule ([SmashWiki: Buffer](https://www.ssbwiki.com/Buffer)) |
| Hit zones (head, torso, legs) and armour plating that breaks (PLAN §3.4) | The owner's Gladihoppers-style pitch: an extra damage multiplier applied before Ultimate's formulas |
| Weapons, armour and relics change the numbers (PLAN §5) | The loot game. Stats change the inputs to Ultimate's formulas, never the formulas |
| KO credit and Gold (PLAN §3.1) | The run's economy |

## 1. What "good" means: six things we test

| # | Property | What the player feels | How we check it |
|---|---|---|---|
| 1 | **Responsive** | The fighter does what I pressed, on that frame (plus the input delay online). Nothing gets "eaten" | Actions start on their input frame; the buffer catches presses up to 9 frames early (tests) |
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
| Air | airborne (drift, fast fall, air jump), trumped (pushed off a ledge) | **M1, built** |
| Air (fighting) | air dodge, helpless (after up special) | M2 |
| Ledge | hang, climb, roll, jump | **M1, built** |
| Ledge (fighting) | ledge attack | M2 |
| Life | respawn platform, out of Lives | **M1, built** |
| Fighting | attack (plays a move's windows), hitlag, hitstun, tumble, tech, knockdown and getups, shield, shield stun, shield break, parry, rebound (clank), roll, spot dodge, grab, grabbed, thrown | M2 |

Each state has one function with all its exits in one place. Every button press goes through the input buffer. Stick flicks share one definition (neutral to the edge within 3 frames): dash, fast fall and platform drop. Smash attacks use Ultimate's own, longer windows (§4.3).

## 4. The rules, system by system

Values are Ultimate's (reference file, read 2026-12-07). "Check" marks one we couldn't confirm; it is looked up again before that system is built.

### 4.1 Movement (M1, built)

| Rule | Ultimate | Ours |
|---|---|---|
| Speeds and gravity | Mario: walk 1.155, dash 1.936, run 1.76, air 1.208, gravity 0.087, fall 1.5 / 2.4 | Same × 2.092 px |
| Jumpsquat | 3 frames | 3 |
| Full hop | Sped up for its first 4 frames (55 % of its height), then a normal rise | Same |
| Short hop | Let go of jump before leaving the ground; jump + attack = short-hop aerial; two jump buttons = short hop | Release built; the combos come with attacks (M2) |
| Double jump | As high as a full hop for an average fighter; the stick sets its direction | Same |
| Fast fall | Tap down at or after the peak: fall speed jumps to ×1.6 at once | Same |
| Dash | Initial dash 10 to 15 frames; dash dance; run if held; reversing a run skids, then turns | Dash 10 frames |
| Landing | Light landing 2 frames of lag | 2 |
| Buffer | 9 frames | 9, press only (§0) |
| Platforms | Jump up through thin platforms; flick down to drop | Same |
| Facing | Only turns on the ground and on ledges | Same |
| Teeter, edge cancel, footstool, wall jump | Exist in Ultimate | M2 (they need attacks and walls) |

### 4.2 Ledge, the "stage grab" (M1, built)

| Rule | Ultimate | Ours |
|---|---|---|
| Grab | Automatic near a ledge, facing either way; the box behind you is 40 % shorter. Holding down never grabs | Same: 20 px in front, 12 behind |
| Grab animation | 19 frames; options from frame 20 | Same |
| Intangibility | 60 × airtime/300 + 44 − 44 × %/120 + 19 frames (23 to 123); the first 2 frames can be hit | Same (% joins the formula in M2) |
| Regrabs | No intangibility without landing or being hit in between; at most 6 grabs before landing | Same |
| Ledge trump | Grabbing a held ledge pushes the holder away at 0.9 units/frame; they act again on frame 28 (vanilla values in two mod changelogs) | Same: 28 frames, 482 sub-px/frame; tested |
| Regrab timer | 44 frames after dropping before the ledge can be grabbed again (same source) | Same |
| Hang time | 6.5 s, then you drop | 390 frames |
| Options | Climb, roll, jump, attack; drop (down or away) ends intangibility at once | Built except attack (M2) |
| Getup timings | Climb 34 frames, intangible 1–33; roll 45, intangible 1–25; jump 14, intangible 1–12, then you act in the air; attack 55, intangible 1–26, hits on its last 3 intangible frames, 9 % (Mario) | Built except attack; tested |
| Held stick | Doesn't climb by itself | A push after the grab is needed |

### 4.3 Attacks and aerials (M2)

| Rule | Ultimate |
|---|---|
| Moveset | Jab, 3 tilts, dash attack, 3 smash attacks, **5 aerials (neutral, forward, back, up, down)**, 4 specials, grab, pummel, 4 throws (PLAN §3.3) |
| Smash input | Stick from neutral to the edge within 6 frames (forward smash), 4 (up and down smash) or 8 (smash-input side specials), plus attack; slower is a tilt. A stick-sensitivity setting (low, normal, high) moves each window by 1 frame and leaves dash, tap jump, fast fall and platform drop alone |
| Smash charge | Up to 60 frames for ×1.4 damage, then can hold 2 more seconds with no gain |
| Short-hop aerials | ×0.85 damage and shieldstun |
| Aerial landing lag | Per aerial, low: typically 7 to 14 frames. Landing in the early or late auto-cancel window gives only normal landing lag |
| Up special | Helpless afterwards (drift, fast fall, ledge grab only) until landing, unless the move says otherwise. Landing lag from helpless is set by each up special (Marth's 24 frames), so it goes in the move data |
| Sweetspots | Each move can have a strong "critical" part and a weak part |
| Frame data | Sword fighters: jab 4–5, tilts 6–12, smashes 6–31, aerials 5–16 startup, grabs 6–11 (reference §4). PLAN §3.6 bands use these |

### 4.4 Damage, knockback and launch (M2)

| Rule | Ultimate |
|---|---|
| Knockback | `KB = ((((p/10 + p×d/20) × 200/(w+100) × 1.4) + 18) × s + b) × r`. p = % after the hit, d = damage, w = weight, s = knockback growth / 100, b = base knockback, r = rage × crouch |
| Set knockback | Same launch at any %; rage and crouch don't change it |
| Rage | ×(1 + (p − 35)/115 × 0.1) for the attacker between 35 % and 150 %, up to ×1.1 |
| Stale moves | 9-slot queue of your last hitting moves, each copy cutting damage by its slot: 0.09, 0.08545, 0.07635, 0.0679, 0.05945, 0.05035, 0.04255, 0.03345, 0.025. A fresh move ×1.05 |
| Launch | KB × 0.03 units/frame (× 2.092 px), slowing 0.051 units/frame each frame along its own direction; the fighter's own gravity is a separate velocity on top. **Balloon knockback:** over 32 frames of hitstun, each real frame advances the launch and the hitstun by m frames, m starting at ×1 to ×6 and shrinking back to ×1 (the exact steps, which reproduce Ultimate's published examples, are in reference §5). Strong hits look explosive and end sooner without going further. Tumbling launches outside 70°–110° get Smash 4's small gravity boost, 5 × (gravity − 0.075); bounces keep ×0.95 off walls and ×0.9 off floors. A grounded launch starts no faster than 8.3; a ground bounce keeps ×0.8 of the knockback |
| Angles | Per hitbox. 361 (Sakurai angle): ground 0° up to 60 KB rising to 38° at 88 KB; air 38° |
| Weight | Average 100 (Ultimate's cast runs 62 to 135) |
| 1-on-1 | Damage ×1.2 when a match has only 2 players (Ultimate's duel rule); knockback and hitlag of the hit itself use the damage before it. Applies to our 2-player matches, not to a 4-player match that is down to 2 |

### 4.5 Hitlag, hitstun, DI and teching (M2)

| Rule | Ultimate |
|---|---|
| Hitlag | ⌊(d × 0.65 + 6) × h × e × s⌋, above 15 compressed to ⌊x × 0.3 + 10.5⌋, at least 5. With 4 players, beyond 10 frames it scales toward ×0.862. A 15 % hit freezes 15 frames, a 30 % hit 18 |
| Hitstun | ⌊KB × 0.4⌋ − 1 frames; at least 4 |
| Tumble | 32+ frames of hitstun. Can tech out of it |
| Hitstun cancel | Air dodge from frame 40 once launch speed is below 2.5; aerial from frame 45 below 2 (Ultimate, per SmashWiki and the community calculator's code) |
| DI | The stick on the last hitlag frame bends the launch, most at right angles: up to 9.74° (0.17 rad), kept from Smash 4 |
| LSI | Up ×1.095 / down ×0.92 launch speed, not for near-vertical launches |
| SDI | Each new stick push during hitlag moves you 2 units (4.2 px), at most one per 4 frames |
| Crouch cancel | Crouching victim: ×0.85 knockback, ×0.67 hitlag (attacker too) |
| Teching | Shield within 11 frames before hitting ground, wall or ceiling while tumbling; sideways stick = tech roll; 40-frame lockout after a press (SmashWiki; game data quoted by two mods says 12 and 28, so the side-by-side test decides before M2 ships); no tech at launch speed 6+. A press during hitlag counts. On the ground a held shield still techs after the 11 frames (how long: check), the one place a held button beats our press-only buffer |
| Missed tech | Knockdown, then stand, roll or getup attack; auto-stand after a few seconds (timings check) |
| Jab lock | A jab on a downed fighter forces a getup; at most 2 locking hits; full getup options kept |

### 4.6 Meteor smashes, the "spikes" (M2)

| Rule | Ultimate |
|---|---|
| What | Any hitbox angled downward: usually a down air, sometimes a sweetspot of another aerial or a special |
| Off stage | Sends the victim down to the bottom blast zone: the classic edgeguard KO |
| Meteor blast line | A fighter falling faster than 3 units/frame is KO'd at a second, higher bottom line, so spikes KO sooner (Ultimate only) |
| On stage | The victim bounces off the ground and **can't tech** |
| Meteor cancel | **None.** Ultimate removed it: no jumping or up-special straight out of a spike |
| Feedback | Its own sound and spark, so the KO reads |

### 4.7 Clanking and priority (M2)

| Rule | Ultimate |
|---|---|
| Ground vs ground | Two ground attacks whose hitboxes meet clank if within 9 % damage: both rebound. More than 9 % stronger wins and keeps going |
| Rebound | ⌊(d + 4) × 15/8⌋ frames (max 58), after a freeze equal to the stronger hit's hitlag |
| Aerials | **Never clank** with ground attacks or other aerials; both hits land |
| Projectiles | Clank with attacks and each other by the same 9 % rule |
| Grabs | Lose to any attack; two grabs meeting cancel each other |
| Clank frame | Nobody can be hit by a clanking hitbox on that frame |
| Same-frame hits | Both land (a trade); hits are processed in player order |

### 4.8 Shield, parry and dodges (M2)

| Rule | Ultimate |
|---|---|
| Shield | 50 HP; attacks deal ×1.19 to it; drains 0.15/frame held, regrows 0.08/frame released; breaks at 0 |
| Shield break | Launched upward, then stunned 400 − % frames; mashing cuts 3 frames per stick input, 5.4 per button (check); shield returns at 37.5 |
| Shield drop | Must be up 3 frames first; dropping takes 11 frames |
| Parry | Release shield and get hit in the first 5 frames of the drop: no shield damage, intangible; the attacker freezes 14 more frames, the defender 11, and the defender acts 3 frames sooner than after a normal block. One per drop |
| Shieldstun | ⌊0.8 × d × t × m × p + 2⌋; t = 0.725 smash attacks, 0.33 aerials, 1 otherwise; p = 0.29 for projectiles; cap 60 |
| Out of shield | Jump, up smash, up special, grab (4 frames slower right after shieldstun), roll, spot dodge. No dropping through a platform from shield |
| Roll | Forward intangible frames 4–15 of 29; back 5–16 of 34 |
| Spot dodge | Intangible 3–17 of 25 (20 if cancelled) |
| Dodge staling | Repeated dodges get longer and lose early intangibility; resets after about 1 s |
| Air dodge | Once per airtime (back after landing, being hit or a ledge grab). Neutral keeps momentum, landing lag 10. Directional moves about 20 units, landing lag 11 to 19 (more if you land early). **Never helpless afterwards** |

### 4.9 Grabs and the mash (M2)

| Rule | Ultimate |
|---|---|
| Grab | Grab button, or shield + attack: standing, dash or pivot. Beats shield; loses to any hitbox; can't grab a fighter lying down. Halved range against airborne targets |
| Hold time | 90 + 1.7 × % frames, at least 19 |
| **Mashing out** | Each stick direction cuts 8 frames, each button 14.4. The same input can't count on two frames in a row; same-action buttons count every 2 frames, alternating ones every 3. The victim flashes when 180 frames or fewer remain |
| Release | Ground or air release: both fighters stuck 29 frames. Holding jump or up just before forces an air release (not during a pummel). Then 60 frames before you can be grabbed again |
| Pummel | About 1.3 %, 15 to 21 frames each, mostly hitlag; the victim can mash during it |
| Throws | 4 directions; can't be escaped once started; thrower intangible until release; speed doesn't depend on weight; only earlier hits of a throw can hit bystanders. Typical release frames 13 to 44, totals 27 to 59 |
| Grabber hit | The held victim takes an extra 3 % |

### 4.10 Respawn (M1, built)

| Rule | Ultimate | Ours |
|---|---|---|
| Platform | Intangible on it; leave by moving or attacking, or it vanishes after 5 s | Same (300 frames; leaving needs 30 frames first) |
| After leaving | 120 frames intangible, less the longer you waited (minimum 60) | Same: 120 shrinking evenly to 60 over the 5 s |

### 4.11 Hitboxes and hurtboxes (M2)

| Rule | Ultimate |
|---|---|
| Shapes | Spheres and capsules, for hitboxes and hurtboxes. Our move JSON stores them per frame window (PLAN §12.4) |
| Overlapping hitboxes of one move | Only the lowest ID counts that frame; a move hits each target once unless it's a multi-hit |
| Sweep | A hitbox covers last frame's position too and the line between, so fast swings can't skip a target; hurtboxes don't sweep |
| Hurtboxes | Capsules on body parts, each tagged head, body or legs (our zones, PLAN §3.4). Intangibility or invincibility can cover one part: intangible means no hit and no hitlag; invincible means hitlag for the attacker but no damage or knockback |
| Angle flipper | Jabs, dash attacks, forward tilts, smashes and airs launch forward; back airs backward; others away from the attacker |
| Special angles | 361 Sakurai, 362 radial, 368 pull-in for multi-hits |
| Angle 0 | 32° at 120+ KB; on the ground with 32+ hitstun frames the target slides instead of tumbling |
| Vertical launches | 70° to 110°: fall speed held at 1.8 during hitstun |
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
| **Live tuning panel** | Change movement and hit-feel numbers while playing. A plain Godot Control panel (not imgui-godot, a native add-on with its own export step): one slider per number, grouped ground, air and ledge, applied at once; named presets saved as JSON; reset to defaults and reset positions; game speed 1, 1/2, 1/4 and frame step. Our own stick values (dead zone 24, push 64, flick 100 within 3 frames, out of 127) go on it too, since Ultimate's aren't published. The numbers move from constants into one tuning object that the sim owns, saves with replays and checks between online peers, so a tweak can never desync | M1 (next) |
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

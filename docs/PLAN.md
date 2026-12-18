# RELIC BRAWL — Build Plan v1

*Working title, change any time.* A **multiplayer-first** 4-player free-for-all platform fighter (Smash-style knockback combat) wrapped in a roguelike run you play with friends, online or on one couch. Everyone starts as one warrior. Each match you place in earns you loot chests. What comes out of them is your build: armour, weapons, special moves and relics. Ancient warriors of history: samurai, vikings, knights, gladiators, hoplites and more.

**Priority order (the owner's call, 2026-12-07):** 1. the **PvP** multiplayer experience, 2. buildcrafting, 3. the combat mechanics. When two goals conflict, the higher one wins. Every fight in the main mode is players against players; there are no PvE bosses in it. Bots exist only to fill empty seats and for practice.

This file is the single source of truth. Claude, Grok and the owner all work from it. Sections are numbered so tasks can point at them ("see §5.3"). The reviews and research behind it are in `docs/research/` (§20).

---

## 0. Pillars

1. **Built to be played together.** The main mode is a run shared by 2 to 4 friends, online or on one couch, or both mixed (two on a couch plus two online). Online play is part of v1, built early on rollback netcode, so it feels as good as playing side by side. Every system is designed for a group first: shared moments (everyone sees your Legendary drop), rivalries, catch-up for whoever is behind, nobody ever sits out waiting, and everyone can still win the run until the last match (§8).
2. **Your build is your moveset.** Loot changes how you fight, not just your numbers. A new weapon swaps your normal attacks. A new ability swaps a special move. Two friends who started as the same samurai end a run as very different fighters, and the fun is in how their builds clash.
3. **Hits feel heavy.** Every hit has hitlag, screen shake, a sound and a launch you can read. Combat depth comes from movement and spacing, not button mashing.
4. **Earn, buy, open, equip.** Every round pays Gold. You spend it on the loot boxes you choose (what kind, how good), every item lands in your inventory, and you equip your warrior between rounds. Openings are an event (a slow reveal, a rarity flash, a sound) and the whole lobby sees your Legendary.
5. **Readable chaos.** Four fighters on screen at once must stay readable: clear silhouettes, player colours, clean hit effects.

**Out of scope for v1:** ranked matchmaking with strangers (friends, invite codes and open lobbies only), real-money purchases, a story mode, more than 8 stages.

---

## 1. Originality and legal rules (read first)

- **Gladihoppers is a reference for feel only.** We borrow the *kind* of style (chunky pixel-art fighters on a layered, papercraft-looking stage, armour you can see on the body, bouncy hopping movement). We never copy its sprites, characters, UI, sounds, names or exact look.
- **Smash Bros is a reference for mechanics only.** Percent damage, knockback, stocks, ledges and specials are genre mechanics. No Nintendo names, characters, stages, sounds or menu layouts. Our terms: "Wounds %" for damage, "Lives" for stocks.
- **Historical warriors are fair game**, but avoid real named people for the playable warriors (use archetypes: "Ronin", "Huscarl"). Bosses can be legends with invented names.
- **Loot boxes are in-run only.** They cost nothing real and can never be bought with money. This keeps the game clear of the paid-loot-box laws in several countries and keeps the design honest.
- **AI-made assets are logged.** Every asset made with an AI tool goes in `docs/ai_assets.md` (tool, date, what a human changed). Steam asks developers to disclose AI content that players see or hear, and in the US only the human-made part of an AI-assisted asset is protected by copyright (`docs/research/claude_r2.md` §C). Every AI asset we ship gets a real human pass.

---

## 2. Art direction

### 2.1 Look

- **Fighters:** pixel art, about 90 px tall on the 960 x 540 view, in a 3/4 view facing right, matching the Gladiator style key (`art/reference/gladiator/concept_b.png`). Each fighter is a *paper doll*: separate sprites for head, torso, pelvis, upper arms, forearms (hands included), thighs and shins (feet included), animated by rotating those parts (cut-out animation). This is the key technical choice: any helmet, chest piece or weapon fits any warrior on any animation, without redrawing frames.
- **Armour is visible.** Every armour item has its own sprite for each body part it covers. A knight's great helm really sits on the samurai's head.
- **Stages:** layered parallax backgrounds with a low-poly, folded-paper look (flat-shaded facets, 3 to 5 depth layers), behind a crisp pixel-art playfield. This gives the "pop-up book" depth without a 3D pipeline.
- **Player colours:** P1 red, P2 blue, P3 yellow, P4 green, on a cloth part (sash, plume, tabard) and the name tag. Armour colours never use these four as their main colour, so players are always readable.
- **Effects:** hit sparks scale with knockback. Big hits get a 2 to 4 frame white flash on the victim, a screen shake and a slash streak. Launch trails show the launch angle.

### 2.2 Specs

| Item | Value |
|---|---|
| Internal resolution | 960 x 540, scaled x2 to 1920 x 1080 (integer scaling, nearest filtering; F11 toggles fullscreen). The simulation keeps its 480 x 270 world; the view draws the world x2 and the fighter art at its native size (changed 2026-12-07 so fighters keep the reference art's detail) |
| Fighter height | about 90 px with the helmet crest (head and helmet about 30 px); the hurtbox stays 14 x 40 world px (28 x 80 on screen) |
| Fighter art | **Drawn animation frames** (changed 2026-12-07, owner: "it needs a walk animation not a simulated walk", then "Yes, drawn frames"): every move of every warrior is a short run of drawn frames, as in Smash or Brawlhalla, made from Higgsfield sheets (§2.4) and shown by `view/frame_player.gd`. A frame is a 192 x 160 px cell with the fighter's ground point at (96, 144). The first route, an 11-part paper doll cut from one standing picture and turned at its joints (`view/doll.gd`, `art/rig.json`), read as a stiff puppet and is kept only as a stand-in for moves whose frames are not drawn yet |
| Armour on the fighter | **Open (§19 question 8).** A drawn frame is one finished picture, so armour pieces can no longer be swapped on it freely. Each warrior is drawn in his own armour and with his own weapon. The paper-doll items already cut (`art/parts/`) stay usable for loot cards and the Armoury screen |
| Weapon sprites | Attached to the hand bone. One sprite per weapon, plus an optional "swing smear" sprite |
| Palette | One shared palette (target 48 colours) for everything, plus 4 reserved player colours. Not built yet: each cut item still carries its own 22-colour palette; the shared one will be derived from all the references |
| Animation | 60 fps simulation. Each move has 1 to 8 drawn frames; `at` gives the game frame each one starts on, so poses are held the way the move's frame data says (wind-up, a 1 to 2 frame swing, the hit pose on the active frames, follow-through, recovery). Procedural "wobble" (§2.3) is now only a small squash, shake and hit flash on the whole sprite |

### 2.3 The "hopping" feel

Gladihoppers-style bounce comes from procedural secondary motion layered on top of authored animation:

- The torso and head sit on a spring, so they lag and overshoot on landing, jumping and getting hit.
- Heavy armour (high weight) makes that spring stiffer and the landing squash shorter.
- On a final KO, the doll goes fully ragdoll (pure visual, no gameplay effect) as it flies off screen.

**The rule:** gameplay never reads the procedural motion. Hitboxes and hurtboxes come from authored frame data only (§3), so combat stays exact and repeatable.

### 2.4 Who makes the art

- **The real game's art is paid for with Higgsfield credits** (owner, 2026-12-07: "the real game should use higgsfeild credits"; of the free 3D test body: "if he looks bad just for testing thats fine"). Test stand-ins may be free and rough; shipped art is made on Higgsfield. For fighters this is route D of `docs/research/anim_tools.md`: Higgsfield's image-to-3D with auto-rigging makes a textured model of each warrior from his reference, each gear piece is its own model on a bone, and Blender renders the moves to pixel frames. The owner confirmed 3D models the same evening ("Yes, 3D models"); drawn frames (below) are the fallback. The free plain-shape trial (`tools/art/trial3d/`, `art/previews/trial3d/`) showed the moves read and gear swaps with no animation change. Next: one paid sample, the Gladiator with two helmets and two weapons doing walk, run, jab 1 and forward smash, approved by the owner before the other 14. The account had about 0.5 credits and a trial ending 2026-12-10 with renewal off, so the owner buys a plan first (Starter, $19 for 270 credits, should cover the sample; Higgsfield's price per 3D job is not known yet).
- **Fighters, armour and weapons: the Higgsfield route** (owner's call, 2026-12-07: "Use any skill or higsfeild to help make all the art for the game"). An image model on Higgsfield (Nano Banana 2.1) draws pixel art on a 100 x 100 grid. Warriors and armour sets are *edits of the style key*, so they keep its exact pose and fit the same rig; weapons and off-hands come as item sheets on magenta at the same pixel scale. `tools/art/depixelate.py` recovers the native pixels, and `tools/art/cut_doll.py` cuts them into rig parts and checks itself: the rest pose must rebuild the source image pixel for pixel. Every reference and its job id is in `art/reference/catalog.json`, with contact sheets in `art/reference/sheet_*.png`. A hand pass (Aseprite or Pixelorama) fixes what a cut can't, and every shipped asset gets one (§1).
- **Everything else** (effects, stages, icons, UI) follows the table below. Gameplay never depends on the art: the fight is still built and tuned first (COMBAT.md), and the paper doll only draws it.
- **Motion references and the animations** (owner, 2026-12-07: "ask higsfeild for photos at every stage of muvment for every warrior", "Give every characters poses there own style and flare"). Each warrior has 5 Higgsfield key-pose sheets (GPT Image 2.6, made from his own reference): ground attacks, smashes and aerials, movement with taunt and victory, wind-ups and follow-throughs, and guard and special-move bodies; 75 sheets in `art/reference/poses/`. They are matched by eye only, never traced or shipped. The animations themselves are keyed on the rig as data (`art/anims/<warrior>/`), each warrior in his own style, to his weapon class's frame timings (`art/anims/timings.json`); `tools/art/anim_preview.py` draws every move as a frame strip with its active frames marked and checks timing, ground contact, start and end stance and tip speed. How-to for agents: `docs/art/cutting_guide.md`, `docs/art/animation_guide.md`.
- **Drawn frames (the route from 2026-12-07; the fallback since the Higgsfield-credits call above).** A trial showed the image model can draw a real run cycle and a real overhead smash of the Gladiator, 8 frames a sheet, keeping the character (`art/reference/frames/`). The pipeline: (1) every move is broken down frame by frame as data (`art/frames/moves/`: one file per weapon class for the 15 normal attacks, `common.json` for movement and reactions, `grab.json` for grabs, throws and special-move bodies, `warriors.json` for each warrior's idle, taunt, victory and his own three smash finishers); (2) `tools/art/frame_prompts.py` packs a warrior's moves into 8-figure sheets, writes the prompts and the cutting spec (`art/frames/specs/`); (3) Higgsfield draws each sheet from the warrior's reference picture; (4) `tools/art/frames.py` cuts the sheet, re-pixels each figure onto the warrior's own colours at game size (the model's "pixel art" has no true pixel grid), lines the frames up on a ground point and times them from `art/anims/timings.json` by role; (5) a person or agent looks at the strip and the GIF it writes and fixes the spec (nudges, a redraw). About 25 sheets a warrior. The pose sheets above stay as references. Cost and the armour question: §19.

**Agent Sprite Forge: what it is good for here, and what it is not.** It turns one approved character still into full-frame animations (image → video clip → keyed, pixel-finished frames → Godot `SpriteFrames`). That is perfect for things with **one fixed look**, but it cannot make our swappable paper-doll parts, because every armour combination would need its own animation set.

| Asset | Route |
|---|---|
| The Crown and other fixed-look animated props (and Solo bosses later) | Sprite Forge full-frame (`generate2dsprite` + `video2dsprite`, pixel finish, shared palette) |
| Hit sparks, slash smears, KO blasts, chest-opening effects | Sprite Forge (`generate2dmedia` / effect sheets), **or pixelfx** (owner, 2026-12-07: "You can also use pixelfx skill from GitHub for later"): coded pixel-art effects, to try in M3 for hit sparks, slash streaks and KO blasts. Not installed yet: the owner approves the install first (§12.6). The weapon trail is already drawn in code from the animation data (`view/doll.gd`) |
| Stage backgrounds and parallax layers | Sprite Forge (`generate2dmap`), then a hand pass for the playfield edge |
| Item icons for loot cards (about 145) | Sprite Forge asset sheets on the shared palette, checked by hand |
| Warrior style frames / master stills | Higgsfield: done 2026-12-07 for all 15 warriors (`art/reference/`) |
| Paper-doll body parts and armour pieces | Superseded on the fighter (above). The cut items (`art/parts/`, `tools/art/cut_doll.py`) remain for loot cards and the Armoury screen |
| Fighter animations | Higgsfield 3D models rendered to pixel frames (first bullet above), with drawn frames as the fallback; never traced from another game. Hurtboxes and hitboxes come from the move data (§12.4), never from the drawing (§3 must stay exact) |
| Key art, store capsule, title-screen intro, warrior intro cutscenes, trailer | **Higgsfield** (§12.6): cinematic image and video, used around the game |
| Extra source clips for effects and props | Higgsfield image-to-video, then Sprite Forge's `video2dsprite` for keying and pixel finish (check in M7 that it accepts outside clips) |

Rules: one shared palette for every route; nothing traced from or prompted with Gladihoppers, Smash or any other existing game's characters (Sprite Forge's own docs say the same); a spend cap on every generation run (`--budget-usd` for Sprite Forge, a credit cap for Higgsfield); every AI asset logged in `docs/ai_assets.md` (§1).

---

## 3. Combat (the Smash-style core)

**All combat and gameplay are a direct parallel to Smash Ultimate** (owner's direction, 2026-12-07; widened that evening from combat to all gameplay): its rules, formulas, frame timings, controls and match rules, with no simpler or invented stand-in where Ultimate has a rule, and Ultimate's own behaviour wherever a question comes up (so the input buffer is Ultimate's hold buffer). Never its characters, art, names, items or stages: our warriors, loot and relics run on its rules. How the engine works inside may be studied in the Melee decompilation (github.com/doldecomp/melee, owner's suggestion): read for mechanisms only, never copied, and Ultimate's numbers win where the two games differ. The full rulebook is `docs/COMBAT.md`; the raw Ultimate numbers and sources are in `docs/research/smash_ultimate.md`. This section summarises; where they differ, COMBAT.md wins.

### 3.1 Match rules

- 4-player FFA. Normal rounds: **2 Lives, 3-minute timer** (so a run stays short, §7.1). Crown Bouts and the Grand Final: 3 Lives, 4 minutes. When time runs out: most Lives wins, then lowest Wounds %; if still tied, Sudden Death (everyone at 300 %).
- **KO credit:** the last fighter to hit or grab you within 10800 frames (3 min, Ultimate) gets the KO, for Gold and bounties. A self-KO with no recent hit pays nobody.
- Damage builds **Wounds %** (0 to 999). Higher % means hits launch you further. You lose a Life by leaving the **blast zone** (the stage's outer edge).
- Respawn on a floating platform, 2 seconds of invincibility.
- Items (dropped on stage) are off in v1. Stage hazards can be on or off.
- A fighter outside the screen shows as a marker at the screen edge, with their colour and Wounds % (the camera follows the fight, §12.5).

### 3.2 Movement (all values are starting points; tune in M1)

Units: 1 px = 1 unit; speeds in px per frame at 60 fps. The simulation stores positions as integers in 1/256 px (§12.2).

**The average fighter moves like Ultimate's Mario**, converted at 1 Ultimate unit = 2.092 px (a full hop of 36.33 units becomes 76 px, 2 body heights). Frame counts carry over unchanged. Built in M1 (`core/fighter.gd`), and a test checks every target:

| Target | Ultimate (Mario) | Ours |
|---|---|---|
| Run across the 300 px main platform | | about 81 frames |
| Full hop: height, frames in the air | 36.33 units, 56 | 76 px, 57 |
| Short hop | 17.54 units, 40 | 37 px, 41 |
| Short hop, full hop with a fast fall | 28, 39 | 29, 40 |
| Double jump | as high as a full hop | 76 px |

| Action | Notes | Value (px/frame) |
|---|---|---|
| Walk | Analog: speed scales with the stick | 2.42 |
| Dash / run | Flick the stick: 10-frame initial dash, then run. Dash dance; reversing a run skids, then turns | dash 4.05, run 3.68 |
| Ground jump | 3 frames of jumpsquat; let go of jump during it for a short hop. A full hop's first 4 frames cover 55 % of its height (Ultimate's sped-up start) | short 3.76; full 10.45 for 4 frames, then 3.63 |
| Air jumps | 1 by default (some gear adds more); the stick sets its direction | 5.38 |
| Gravity | Per frame | 0.182 |
| Fall speed | Max; tap down at or after the peak to fast-fall | 3.14, fast 5.02 |
| Air speed | Max horizontal speed in the air | 2.53 |
| Air acceleration | Base + extra at full tilt | 0.02 + 0.146 |
| Traction | Ground slowdown per frame | 0.213 |
| Landing | Light landing lag | 2 frames |

Also (Ultimate's rules, COMBAT.md §4.1 and §4.2): crouch; platform drop (flick down on a thin platform); facing only turns on the ground. **Ledges:** auto-grab facing either way (the box behind is 40 % shorter), never while holding down; a 19-frame grab; intangibility from Ultimate's airtime and % formula, none on a regrab without landing, at most 6 grabs before landing; one fighter per ledge (a new grab trumps the holder); 6.5 s hang; climb, roll, jump, attack or drop. Teching (shield within 11 frames before hitting a surface in tumble), teeter, footstools and wall jumps (some warriors) come in M2.

### 3.3 Attacks: the full moveset

Every fighter has the same input map. The **weapon** decides the normal attacks; the **abilities** decide the specials (§5).

| Group | Moves | Comes from |
|---|---|---|
| Jab | Jab 1, 2, 3 or rapid jab | Weapon |
| Tilts | Forward, up, down | Weapon |
| Dash attack | 1 | Weapon |
| Smash attacks | Forward, up, down (chargeable for up to 60 frames, x1.4 damage at full charge) | Weapon |
| Aerials | Neutral, forward, back, up, down | Weapon |
| Specials | Neutral, side, up, down | 4 Ability slots |
| Grab and throws | Grab, pummel, forward / back / up / down throw | Off-hand (or bare hand) |
| Taunt | 1 (some relics give it effects) | Warrior |

The **up special must always help you recover**. Every ability that can go in the up slot is tagged `recovery` and gives height. If the player has no up ability, they get the default **Leap** (a 1-frame-startup vertical jump with a small hitbox).

### 3.4 Hits, launches and hitstun

**Damage** = move damage x (1 + Power bonus) x zone multiplier x (1 - zone armour), rounded to 0.1 %. All of this is integer maths (§12.2): Wounds % is stored in tenths, angles use an integer sine table.

**Knockback** (Smash-style, our tuning):

```
p   = target Wounds % after the hit
d   = damage dealt
w   = target weight (§5.4), 100 = average
KB  = (((p/10 + p*d/20) * 200/(w+100) * 1.4) + 18) * (KBG/100) + BKB
```

- `BKB` (base knockback) and `KBG` (knockback growth) are per hitbox. Some hitboxes use **set knockback** (same launch at any %), for multi-hits and combo starters.
- KB is then multiplied by **rage** (the attacker's %, up to x1.1) and **crouch cancel** (x0.85), as in Ultimate.
- Launch speed = KB x 0.03 Ultimate units per frame (x 2.092 px), slowing by 0.051 units per frame each frame, with Ultimate's **balloon knockback** (strong hits fly much faster for their first frames). Tune blast zones (§10) with the **KO % test**: every smash attack must KO a weight-100 target between 100 and 150 %, both sideways from the ledge and upward from centre stage.
- **Hitstun** = floor(KB x 0.4) - 1 frames. 32+ frames of hitstun puts the target in **tumble** (can tech).
- **Hitlag** (both fighters freeze) = floor((d x 0.65 + 6) x multipliers), compressed above 15 frames, scaled down a little with 4 players (Ultimate's formula, COMBAT.md §4.5). During hitlag the victim can **SDI**.
- **DI:** the victim's stick on the last hitlag frame bends the launch angle (about 10 degrees, Ultimate), plus LSI.
- **Launch angle** per hitbox, in degrees (0 = forward). Angle 361 = Sakurai angle: 0 to 38 degrees on the ground as KB rises from 60 to 88; 38 in the air. Downward angles are **meteor smashes (spikes)**: no meteor cancel, untechable on the ground.
- **Stale moves:** Ultimate's 9-slot queue (first slot 9 %, then 8.5 %, 7.6 %... most -47 %); a fresh move gets x1.05.
- **Clanking:** ground attacks within 9 % damage of each other clank and both rebound; aerials never clank (COMBAT.md §4.7).
- **Zones (from Gladihoppers' feel):** every hurtbox belongs to a zone. Head x1.2 damage, torso x1.0, legs x0.85. If a hitbox touches several zones, the highest multiplier wins (head, then torso, then legs). Head hits get their own spark so players learn them.
- **Armour plating breaks.** Each armour piece reduces damage on its zone by its Armour value (cap 30 %) until it has absorbed its **Plating** (the damage it can take). Then it cracks and flies off for the rest of that Life (the sprite hides, debris flies) and comes back on respawn. Heavy armour is a head start, not a wall: without this rule, armour also lowers Wounds % and so knockback, on top of its weight. Knockback resistance comes from weight.

### 3.5 Defence

| Option | How | Notes |
|---|---|---|
| Shield | Hold shield | 50 HP, attacks deal x1.19 to it, drains 0.15 per frame held, regrows 0.08 per frame released. Breaks at 0: launched up, then stunned |
| Parry | Release shield and be hit in the first 5 frames of the drop | No shield damage, act at once; the attacker freezes 14 more frames |
| Roll | Shield + left or right | Forward intangible frames 4 to 15 of 29; back 5 to 16 of 34 |
| Spot dodge | Shield + down | Intangible 3 to 17 of 25 (20 if cancelled) |
| Air dodge | Shield in the air | Once per airtime. Neutral keeps momentum, landing lag 10. Directional moves you, landing lag 11 to 19. **Never helpless afterwards** (Ultimate) |
| Dodge staling | Repeated dodges | Get longer and lose early intangibility; reset after about 1 s |
| Shield stun | floor(0.8 x damage x t + 2) | t = 0.725 smash attacks, 0.33 aerials, 1 otherwise |
| Out of shield | Jump, up smash, up special or grab | No shield-drop lag before these |
| Grab escape | Mash | Hold time 90 + 1.7 x %; each stick direction cuts 8 frames, each button 14.4 (COMBAT.md §4.9) |

### 3.6 Frame data rules

- Every move lists: total frames, hitbox windows, IASA (the frame you can act early), landing lag for aerials (and auto-cancel windows), movement, armour or invincible frames.
- **Input buffer:** 9 frames (Ultimate), presses only. **Jumpsquat:** 3 frames. **Stick flicks:** dash, fast fall and platform drop need neutral to the edge within 3 frames (ours; Ultimate's isn't published). **Smash input window** (Ultimate, normal stick sensitivity): 6 frames for forward smashes, 4 for up and down smashes, 8 for smash-input side specials; a stick-sensitivity option moves these by 1 either way.
- Target feel, from Ultimate's sword fighters: jabs out on frame 4 to 5, tilts 6 to 12, smashes 6 to 31, aerials 5 to 16, grabs 6 to 11, throws release on frames 13 to 44; aerial landing lag 7 to 14. Heavy weapons (axe, two-handers) sit at the slow end with more knockback.

### 3.7 Game feel checklist (M3 exit test)

Hitlag on both sides (the victim shakes, per Sakurai's hitstop videos, `claude_r2.md` §D), screen shake as in Ultimate (weak from 85 frames of hitstun, strong from 95), hit sparks, distinct sounds per weapon class, launch smoke trail, a white flash and extra shake on KO hits (>= 150 KB) instead of a camera zoom (§12.5), KO blast effect on the blast zone with player colour, slow motion for 0.3 s on the final KO of a match.

---

## 4. Warriors (who you start as)

Each warrior has a body (base weight, base movement), one **innate trait**, a starting weapon, a starting ability for each special slot and a starting armour set. Everything except the body and the trait can be replaced by loot.

### 4.1 Launch roster (5)

| Warrior | Base weight | Movement | Starting weapon | Innate trait |
|---|---|---|---|---|
| **Gladiator** (Rome) | 100 | Balanced | Gladius & Scutum | *Crowd's Favour*: landing a KO, a perfect parry or a taunt within 2 s of a hit fills a Favour meter; full meter = +15 % damage for 8 s |
| **Ronin** (Japan) | 85 | Fast, light, extra dash speed | Katana | *Iaijutsu*: perfect parry window 8 frames (not 5); a perfect parry makes your next attack +30 % damage |
| **Huscarl** (Norse) | 115 | Slow ground, good air | Dane Axe | *Berserkergang*: +1 % damage for every 10 % Wounds you have (max +15 %) |
| **Knight** (Medieval Europe) | 120 | Slow, heavy | Longsword | *Plate-trained*: armour weight counts half against your movement |
| **Hoplite** (Sparta) | 105 | Balanced, short jumps | Dory & Aspis | *Phalanx*: shield is 30 % larger and regenerates 25 % faster |

### 4.2 Later warriors (unlocked through meta progression, §7.6)

Shinobi, Mongol Horse Archer, Aztec Jaguar Warrior, Egyptian Medjay, Persian Immortal, Celtic Champion, Zulu Iklwa Warrior, Byzantine Varangian, Ottoman Janissary, Chinese Han Swordsman.

Until more weapon classes exist (§13), each later warrior starts with one of the six v1 classes, and his own stance, taunt, victory pose and styled moveset (`art/warriors.json` is the registry):

| Warrior | Starting weapon (class) | Off-hand | Style |
|---|---|---|---|
| Shinobi | Ninjato (short sword) | War fan | Low, quick, reverse grip |
| Mongol Horse Archer | Sabre (short sword) | Bow | Bow-legged rider's slashes |
| Aztec Jaguar Warrior | Macuahuitl (mace) | Round woven shield | Pouncing, clawing swings |
| Egyptian Medjay | Khopesh (short sword) | Cowhide shield | Hooking cuts |
| Persian Immortal | Spear | Wicker shield | Drilled, upright thrusts |
| Celtic Champion | Long sword (short sword) | Oval shield | Wild, boastful swings |
| Zulu Iklwa Warrior | Iklwa (spear) | Cowhide shield | Short stabbing spear behind the shield |
| Byzantine Varangian | Dane axe (great axe) | None (two hands) | Heavy guardsman's chops |
| Ottoman Janissary | Kilij (short sword) | None | Curved draw cuts |
| Chinese Han Swordsman | Jian (short sword) | None | Light, upright fencing |

A warrior holding a weapon of another class plays that class's lead warrior's attacks (Gladiator short sword, Ronin katana, Knight longsword, Huscarl great axe, Hoplite spear, Jaguar Warrior mace) and keeps his own idle, walk, run, taunt and victory.

---

## 5. Buildcrafting

### 5.1 Slots

| Slot | Count | What it changes |
|---|---|---|
| Weapon | 1 | All normal attacks (jab, tilts, dash attack, smashes, aerials), reach, attack speed, base damage, weight |
| Off-hand | 1 | Shield, grab and throws, and some passives. A two-handed weapon blocks this slot |
| Helmet | 1 | Head armour, weight, 0 to 3 affixes |
| Body | 1 | Torso armour, weight, 0 to 3 affixes |
| Legs | 1 | Leg armour, weight, movement affixes |
| Abilities | 4 (neutral, side, up, down special) | One special move each |
| Relics | up to 6 | Passive effects, can stack |

### 5.2 Weapon classes (v1: 6)

Each class is a full set of normal attacks with its own frame data. Each class has several items in different rarities (Rusty Gladius → Gladius of the Legion → Sword of the First Champion): same moveset, better stats and affixes. Higher rarities can add a **move mutation** (for example, the forward smash gains a second hit).

| Class | Hands | Speed | Reach | Power | Character |
|---|---|---|---|---|---|
| Short sword & shield | 1 + off-hand | Fast | Short | Low | Combos, pressure, safe on shield |
| Katana | 2 | Fast | Medium | Medium | Precise sweet spots at the tip (x1.3 KB) |
| Longsword | 2 | Medium | Long | Medium | Wide arcs, good anti-air |
| Great axe | 2 | Slow | Medium | Very high | Huge launches, weak on shield |
| Spear | 1 + off-hand | Medium | Very long | Medium | Pokes, spacing, a thrown-spear down smash |
| Mace / war hammer | 1 + off-hand | Slow | Short | High | Breaks shields 2x faster, stuns at high % |

Later: naginata, khopesh, flail, twin daggers, war fan, iklwa.

### 5.3 Abilities (special moves)

Abilities are built from shared **effect parts** so many can be made from data:

`projectile`, `dash_strike`, `multi_hit`, `counter`, `command_grab`, `charge`, `leap` (recovery), `buff`, `trap` (placed on stage), `summon` (short-lived helper), `stance` (holds and changes your next attack).

Each ability item: slot(s) it can go in, effect parts with parameters, cooldown (most have none, as in Smash; strong ones get 2 to 8 s), rarity, culture, tags.

Examples:
- **Throwing Pilum** (neutral or side): projectile, arcs, sticks in the floor for 2 s and can be picked up again.
- **Shield Bash Charge** (side): dash strike, armoured from frame 4 to 12.
- **Valkyrie's Ascent** (up, recovery): leap with a rising multi-hit, then a meteor slam if you press attack.
- **Iai Counter** (down): counter, 6-frame window, returns 1.3x the damage.
- **Greek Fire Pot** (neutral): projectile that leaves a burning patch for 3 s.
- **Grappling Chain** (up, recovery): tethers to a ledge, or pulls a hit enemy toward you.

### 5.4 Stats

| Stat | Base | What it does |
|---|---|---|
| Weight | Warrior base + armour + weapon | Knockback resistance; also faster falling and slower movement above 110 |
| Power | 0 % | Damage multiplier |
| Armour (head, torso, legs) | 0 | Damage reduction for hits on that zone, as a %, capped at 30, until the piece's Plating breaks (§3.4) |
| Speed | 0 % | Walk, run and air speed |
| Jumps | 1 air jump | Number of air jumps |
| Poise | 0 | Hits with less than this damage do not cause flinch (you still take damage). Capped at 6 |
| Attack speed | 0 % | Shortens startup and end lag (capped at 25 %) |
| Shield | 100 | Shield health |

**Caps** (applied after every bonus): Power +50 %, Speed +30 %, Attack speed 25 %, Armour 30 % per zone, Poise 6, Weight 60 to 180.

**Weight trade-off (the Gladihoppers lesson):** heavy armour makes you hard to KO but slow and easy to combo. Light gear makes you fast but you die early. This is the main build tension, and it shows on the build screen as a single dial: Light / Medium / Heavy / Juggernaut.

### 5.5 Tags and synergies

Every item has 1 to 3 tags. Relics and set bonuses key off tags, so builds can grow around a theme.

Tags: `bleed` (damage over time), `burn`, `stagger` (shield damage and stun), `parry`, `momentum` (bonuses while moving fast), `aerial`, `projectile`, `heavy`, `rage` (bonuses at high Wounds %), `honor` (bonuses for 1-on-1 hits on the same opponent), `crowd` (bonuses for KOs and flashy play), `fortify` (shield and armour), `trickster` (dodges and counters).

**Culture sets:** wearing 2 / 3 / 4 items of the same culture gives a set bonus. Example, Norse set: 2 = +10 % damage at above 60 % Wounds; 3 = your first KO each life heals 15 %; 4 = *Ragnarök*: at above 100 % Wounds, your smash attacks are armoured.

**Duo relics** (after Hades' duo boons): Legendary relics that need two tags, offered only once you own items with both (for example `bleed` + `parry`: parrying makes the attacker bleed). They reward building around two themes.

**Counterplay rule:** every item effect must have a visible counter (a tell, a way to dodge it, or a weakness). The biggest complaint about ROUNDS is upgrades that delete the other player's counterplay.

### 5.6 Example builds (design targets, so each style really works)

1. **Bleeding Ronin:** katana + bleed relics + Iai Counter. Fast, light, wins long fights by bleeding everyone, dies early.
2. **Iron Juggernaut:** full Knight plate + war hammer + Poise relics. Walks through jabs, breaks shields, slow and easy to juggle.
3. **Javelin Skirmisher:** spear + Throwing Pilum + projectile relics + light armour. Zones from range, keeps away.
4. **Crowd King:** Gladiator + `crowd` relics. Taunts and KOs snowball into big buffs; risky.
5. **Sky Viking:** great axe + extra air jump + aerial relics. Fights entirely in the air, spikes off stage.

### 5.7 Upgrades

- **Stars:** getting the same item again merges it in your inventory and raises it a star (★1 → ★2 → ★3). Each star: +10 % to its main numbers, and ★3 adds a bonus affix. This is the "duplicate" half of the gacha.
- **Forge (Camp offer):** spend Shards to star up an item without a duplicate or reroll one affix (§6.6).

---

## 6. Loot chests (the gacha)

### 6.1 Rarities

| Rarity | Colour | Affixes | Notes |
|---|---|---|---|
| Common | Grey | 0 | Basic version of a class or item |
| Rare | Blue | 1 | |
| Epic | Purple | 2 | Can carry a move mutation |
| Legendary | Gold | 3 | Has a unique named effect |
| Mythic | Red | 3 + unique | One per item family; run-defining |

### 6.2 The loop (owner's design, 2026-12-07)

```
Fight a round  ->  earn Gold (§7.3)  ->  ARMOURY PHASE: buy loot boxes with Gold, open them,
                                         items go into your inventory, equip what you want  ->  next round
```

- Everything you open stays in your **inventory** for the whole run. You can re-equip your warrior every Armoury phase, so a build is a choice you keep making, not something locked in.
- Gear is only changed in the Armoury phase (after each round), never during a match.
- The run starts with an Armoury phase and 100 Gold, so everyone opens a first box before round 1.
- The Armoury lasts 60 s (§8.4) and holds the round's **Camp** offer (§7.4) as a tab, so there is one stop between rounds, not two.

### 6.3 Loot boxes (the shop)

You choose two things when you buy a box: its **tier** (how good the odds are) and its **kind** (what sort of item comes out).

**Tiers:**

| Box | Price | Items | Common | Rare | Epic | Legendary | Mythic |
|---|---|---|---|---|---|---|---|
| Crate | 40 Gold | 1 | 75 % | 20 % | 5 % | 0 % | 0 % |
| Chest | 80 Gold | 1 | 25 % | 40 % | 25 % | 10 % | 0 % |
| War Chest | 170 Gold | 2 | 15 % | 38 % | 32 % | 13 % | 2 % |
| Royal Reliquary (from Act II) | 280 Gold | 2, one is always Epic or better | 0 % | 15 % | 48 % | 29 % | 8 % |

Value per Gold rises gently with tier (about 0.034, 0.036, 0.042 and 0.044, counting each rarity as worth double the one below), so saving up pays a little but buying now is never a trap. The old table made a Chest worth less than two Crates (`plan_review.md`, risk 2).

**Kinds:**

| Kind | Contains |
|---|---|
| Armoury | Weapons and off-hands |
| Smithy | Helmets, body armour, legs |
| Scroll Case | Abilities (special moves) |
| Reliquary | Relics |
| Mystery | Any kind, 15 % cheaper |
| Culture box (2 rotate each Armoury phase, e.g. "Norse Hoard", "Samurai Armoury") | Any kind, but only that culture's items, 20 % dearer. How you chase set bonuses (§5.5) |

- Inside a kind, odds lean (x1.5) toward tags you already own, so builds grow; 1 item in 3 ignores the lean, so surprises still happen.
- Bots buy boxes with the same rules, so their builds grow the same way.

### 6.4 Pity (bad luck protection)

- Every **400 Gold spent** without an Epic or better: the next item is Epic or better.
- Every **1,200 Gold spent** without a Legendary or better: the next item is Legendary.
- Pity counts Gold, not items, so cheap Crates don't reach it faster. Counters are per player, per run, across all boxes, and shown in the shop ("Legendary within 350 Gold").
- **Underdog bonus:** a player who placed 4th twice in a row gets their next box upgraded one tier for free.

### 6.5 Inventory

- The bag holds **24 items**; equipped items don't count. A full bag must sell or salvage before buying.
- **Duplicates** merge automatically into stars (§5.7). A duplicate of a ★3 item turns into Shards.
- **Sell** an item for Gold (Common 8, Rare 18, Epic 36, Legendary 72, Mythic 140) or **salvage** it into Shards (Common 1, Rare 2, Epic 5, Legendary 12, Mythic 30).
- **Lock** an item so it can't be sold by accident.
- **Two saved loadouts** you can swap between in the Armoury, to counter-build against what your friends are running.
- Filters by slot, tag, culture and rarity; a compare view shows stat changes and moveset changes before you equip.

### 6.6 Shards

Spent at the Forge and Shrine Camp offers (§7.4): star up an item by one star without a duplicate (Rare 6, Epic 12, Legendary 25, Mythic 50 Shards), reroll one affix (4), **banish** an item from your box pool for the run (5), or buy a **targeted item** (pick a tag, get a Rare or better with that tag, 15).

### 6.7 Opening a box (pillar 4)

The box sits on a table and shakes; the lid opens; the glow colour hints at rarity *before* the item is shown (a gold glow stretches the wait). Legendary and Mythic openings get a stop-frame, a light beam, a unique sound, and pop up on every player's screen. Then the item flies into its inventory slot with an "Equip now" button and a compare view. "Open all" skips the slow version for players in a hurry.

---

## 7. The run (roguelike loop)

### 7.1 Shape of a run

```
Pick warrior  ->  ACT I: Provincial Arena   ->  ACT II: Imperial Arena  ->  ACT III: Arena of Legends  ->  Grand Final
                 (2 rounds + Crown Bout)       (2 rounds + Crown Bout)     (2 rounds + Crown Bout)       (1 round)
Before round 1 and after every round: ARMOURY PHASE (buy boxes, open, equip, take the Camp offer), 60 s
```

A Full run is 10 matches, about 38 minutes; a Short run (2 Acts, §8.1) is 7 matches, about 26 minutes (estimates at 2.5 min per match; M5 measures real ones). The old shape (3 rounds per Act, 3 Lives, 90 s Armoury) came to about 70 minutes.

In a Warband Run **nobody is knocked out**: everyone plays every match, and whoever wins the Grand Final wins the run. Rounds pay Gold (§7.3) and decide who wears the Crown (§7.5); Crown Bouts give Laurels for the final. In a Solo Run you have 3 **Favour**: each 4th place costs one, and losing the last ends the run.

### 7.2 Match flow

1. Arena intro: the 4 fighters drop in, names and builds shown for 2 s.
2. Fight (§3.1).
3. Results: placements, KOs, damage dealt, highlights (biggest launch).
4. Gold paid out (§7.3), then the Armoury phase with its Camp offer (§6.2).

### 7.3 Gold by placement

Gold is the only currency for loot boxes. It is earned in the run only and can never be bought with real money (§1).

| Place | Gold |
|---|---|
| 1st | 120 |
| 2nd | 105 |
| 3rd | 95 |
| 4th | 85 |

The spread is narrow on purpose: winning pays more, but every PvP build game we studied keeps the trailing player in the game (`claude_r2.md` §A), and gear on top of a skill gap is how friend groups lose their weakest player (§8.4).

**Bounties:** +10 Gold per KO; +15 for KOing your Rival (§8.4); **Shutdown:** KOing the run leader (most round wins) pays +25, plus 10 for each round they have won in a row. Gold left unspent carries over, so saving up for a Royal Reliquary is a real choice. A Full run pays out about 1,400 Gold per player (about 17 items), a Short run about 1,000 (about 12 items); everyone also starts with a full kit (§4).

### 7.4 Camp offers (a tab in each Armoury phase: pick 1 of 2)

- **Forge:** star up items and reroll affixes with Shards (§6.6).
- **Black Market:** one random box at 30 % off, or a rare special box (for example a single-culture Royal Reliquary).
- **Shrine:** targeted item by tag (Shards), or a cursed relic (strong, with a downside).
- **Healer's Tent** (Solo Run only): restore 1 Favour (max 3).
- **Event:** a short choice with a historical flavour ("A Roman senator offers you his son's sword if you lose on purpose").

Wager (betting Gold on placing above a chosen player) moved to `docs/later.md`: fun, but more rules and UI than v1 needs.

### 7.5 Act finale: the Crown Bout (PvP, no bosses)

Each Act ends in a **Crown Bout** instead of a boss. The player with the most round wins in the Act wears the **Crown**: +1 Life and a visible glow, but every KO on the Crown-wearer pays +40 Gold to whoever lands it. The other three decide whether to gang up on the leader or fight each other for position. The Crown passes to whoever KOs its wearer. Whoever has it at the end of the bout earns a **Laurel**; everyone else gets +80 Gold. The leader gets standing, the rest get gear.

The **Grand Final** is a straight FFA between the players with everything they have built (bots fill empty seats). A player holding a Laurel starts it with +1 Life (Laurels don't stack). The winner wins the run.

PvE bosses are not in v1. They may come later for Solo Run only (ideas kept in `docs/later.md`).

### 7.6 Meta progression (between runs)

- **Renown** earned each run (more for wins, KOs, Acts cleared).
- Renown unlocks: new warriors, new items *added to the loot pool* (not given to you), new stages, cosmetics (palettes, banners, taunts).
- No permanent stat boosts. Power comes only from the run. This keeps runs fair in multiplayer.

### 7.7 Seeds

Every run has a seed. The same seed gives the same box contents and camp offers for the same choices. Seeds can be shared ("Daily Arena" later).

---

## 8. Modes and multiplayer

This section is the core of the game (priority 1). Every other system is checked against it: "does this make playing with friends better?"

### 8.1 Modes

| Mode | Players | How it works |
|---|---|---|
| **Warband Run** (the main mode) | 2 to 4 humans, online, couch or mixed; bots fill empty seats if the host allows | Everyone plays the same run together: same matches, own boxes, own build; nobody is knocked out (§7.1). The run's winner is whoever wins the Grand Final. Two lengths: **Short** (2 Acts, 7 matches, about 26 minutes) and **Full** (3 Acts, 10 matches, about 38 minutes) |
| **Quick Brawl** | 2 to 4 humans | One match with random builds of a chosen power level (Act I / II / III). For a fast fight, warming up, or a lobby waiting for a friend |
| **Solo Run** | 1 human + 3 bots | The same run, against bots. Practice for PvP and for when friends are offline. Lowest priority mode |
| **Training** | 1 + dummy | Hitbox view, frame advance, % control, dummy behaviour (stand, shield, jump, DI), build editor with everything unlocked |

### 8.2 Lobbies and joining

- The host makes a lobby and gets a short **invite code** (and a platform invite if on Steam). Lobbies are friends-only or open; no strangers matchmaking in v1.
- Each machine can bring up to 4 local players (couch), so "two on a couch + two online" works.
- **Drop-in:** a new friend can join at the next Armoury with a fresh build at the run's current power level (a catch-up chest).
- **Disconnects:** a bot takes over the player's fighter with their build at once, so the match continues; the player can rejoin at the next Armoury and gets their seat back. The bot runs on the host (§9); the host announces the frame it takes over from and sends neutral inputs up to it, so every peer agrees.
- Host leaves: any peer can become host, because the run is a log of choices every peer already has (§8.3). If that slips, v1 falls back to "the run is saved; it resumes when the host is back".
- **Same build only:** the lobby compares a hash of the game's code and content and refuses players on a different build (a different item file would desync the match).

### 8.3 Netcode (built early: milestone M3)

- **Rollback netcode** on the deterministic sim (§12.2): every peer runs the full simulation, sends only inputs, predicts missing inputs and re-simulates when real ones arrive.
- Input delay is set from the worst ping in the lobby: 0 frames up to 100 ms, 1 up to 180 ms, 2 above (GGXX's table), plus 1 frame with 3 or 4 peers, so 1 to 3 frames. Players can override it (0 to 4). Up to 8 frames of rollback; above that the game slows briefly rather than teleporting fighters (`claude_r1.md`, `claude_r2.md` §E).
- **SyncTest mode** (from GGRS): the sim rolls back and re-runs every frame locally and compares checksums. Every system must pass it from M2.
- **Performance budget:** one sim step for 4 fighters must take under 1 ms, so 8 re-simulated frames fit inside one 16.7 ms frame. Tested from M2.
- **Desync detection:** peers swap a checksum of the sim state every 30 frames. A mismatch saves both replays to a desync report for debugging.
- **The run is a lockstep log:** every Armoury action (buy, open, equip, sell, gift, camp pick) is a message every peer applies in the same order, with box contents rolled from the run's seed. Peers compare a run checksum at the end of each Armoury. Matches are peer-to-peer rollback.
- **Transport** sits behind one interface so it can change: ENet (LAN and direct connect) for development from M3. For internet play (decision in §19), **Steam networking** via GodotSteam is recommended: invites, NAT traversal and relays included; needs a Steam app. If we ever ship outside Steam: ENet with **netfox.noray** (open-source punch-through and relay) rather than WebRTC.
- **Before our netcode is ready** (M4), remote friends can playtest by streaming the host's couch game: Parsec with any build, or Steam Remote Play Together once the game has a Steam app.
- Target: 4 players at up to 120 ms ping feel close to local.

### 8.4 Designed for groups (the social layer)

- **Shared Armoury, no waiting:** everyone buys boxes, opens them, equips and takes the Camp offer at the same time, with a **60 s** timer and a ready button (the phase ends when all are ready). When all but one are ready, the last player has at most 15 s more. Ready players wait in a small practice pen, trying their new build on a dummy. Small panels show the others' openings live; a Legendary or Mythic pops on everyone's screen.
- **Scouting:** the match intro and the scoreboard show every build. Seeing a friend stack bleed lets you pick a counter (bleed resistance, a fast weapon) at the next chest. Builds clash on purpose.
- **Rivals:** whoever KOs you most becomes your Rival (shown on the HUD). KOing your Rival pays +15 Gold, and placing above them in a round pays another +25.
- **Catch-up:** a narrow Gold spread and the Shutdown bounty (§7.3), the Underdog bonus (§6.4) and Crown Bout Gold for everyone but the Crown holder (§7.5) keep the group close. Leaders win more, but never run away, and nobody is knocked out.
- **Gift:** once per Act, give one item from your inventory (or up to 100 Gold) to another player. Alliances, bribes and grudges are part of the fun.
- **Nobody is knocked out:** everyone plays every match and can win the run in the Grand Final. (Earlier drafts had Favour and Ghosts here; they left the weakest friend unable to win by mid-run, so Favour is now Solo Run only.)
- **Highlights:** the results screen replays the match's biggest launch for 3 seconds (free from the deterministic replay system), and each player sees a "KO'd by" card for their own KOs, so no death is a mystery.
- **Rematch:** one button on the run summary starts a new run with the same lobby.
- **Quick chat:** preset phrases and taunts only in v1 (no free text, so no moderation needed).

### 8.5 Controls

**Controls:** up to 4 gamepads (XInput / DS4 via Godot's input), plus keyboard for one player. Each player picks their own layout on the join screen: tap-jump on/off, shield button, attack on right stick (smash attacks), shoulder buttons configurable. Settings save per profile.

---

## 9. Bots (AI)

Bots serve the multiplayer game: they fill empty seats, take over for disconnected players, and power Solo Run and Training. Online, bots run on the host as local players: their inputs travel over the network like a human's, so the sim stays identical on every peer and bot code doesn't have to be rollback-safe. A simple v0 bot comes with the 4-player match (M5) so lobbies of 2 or 3 always have a full 4; the full AI below comes later (M8). They must play a real neutral game, not just walk at you.

- **Brain:** a utility-scored state machine, evaluated every 4 to 10 frames (faster at high difficulty): *Neutral* (space at a move's range), *Approach*, *Punish* (if an enemy is in end lag within reach), *Defend* (shield, dodge, parry), *Edgeguard*, *Recover*, *Juggle*, *Grab-loot-camp*... (no items in v1, so skip that one).
- **Reads frame data:** bots know each move's range and startup from the same move data the game uses, so a new weapon works for bots with no AI changes.
- **Reaction delay:** 30 frames (easy), 18 (normal), 10 (hard), 6 (Act III elite). Bots never react faster than a human could.
- **Targeting:** FFA-aware: prefer the closest, the most-damaged, or whoever is hitting them; sometimes "third-party" a fight between two others.
- **Builds:** bots get gear from the same loot tables at the run's current power budget, with a "personality" that biases them toward one tag (so each bot has a readable style).
- **Difficulty by Act:** Act I normal, Act II hard, Act III hard+ with better builds.

---

## 10. Stages

Each stage: main platform, 0 to 3 thin platforms, ledges, blast zones, spawn points, respawn platform positions, camera bounds, optional hazards, background layers, music track.

| Stage | Layout | Hazard (toggle) |
|---|---|---|
| **The Colosseum Floor** | Flat main + 3 platforms (the "standard" layout) | Lions released from a gate every 40 s |
| **Longship in the Storm** | Ship deck that tilts slowly; the mast as a high platform | A wave sweeps the deck every 30 s |
| **Castle Rooftops, Night** | Two stepped roofs with a gap | Arrows from the walls |
| **Siege of the Keep** | Wide, with a breakable wooden wall in the middle | Boulder from a trebuchet |
| **Steps of the Sun Temple** | Pyramid steps (sloped) | none |
| **Shield Wall Field** (training) | Flat, no platforms | none |

Size target: main platform about 300 px wide at 480 px screen width. The camera's widest view frames each stage's whole playfield (§12.5). Blast zones sit just off that view, at distances set so side and vertical KOs come at similar % (the KO % test, §3.4). The M0 test stage has the top blast zone twice as far as the sides; M1 fixes it.

---

## 11. UI and screens

Title → Profile → Mode Select → **Lobby** (invite code, online and local players, ready-up) → **Join screen** (press A to join, pick layout, colour) → **Warrior Select** → Run Map (Acts, current round) → **Match** (HUD: 4 player cards along the bottom with portrait, Wounds %, Lives, Gold, Rival marker, build icons) → Results (placements, Gold earned, highlight replay) → **Armoury** (one screen, four tabs: **Box Shop** with tier and kind; **Opening**; **Inventory and Equip** with the paper-doll preview, slots, stats, tags, set bonuses, compare view and 2 loadouts; **Camp** offer; plus small live panels of the other players, and the practice pen once ready) → ... → Run Summary (with Rematch) → Meta unlocks.

Training and Quick Brawl are reached from Mode Select. Pause menu: resume, controls, quit run (with confirm).

**UI style:** parchment, bronze and lacquered wood panels, pixel font, big readable numbers. Wounds % shakes and turns from white to red as it rises.

---

## 12. Technology

### 12.1 Engine: Godot 4 (latest stable 4.x), GDScript with static types

Why: free with no royalties, strong 2D with pixel-perfect scaling, easy 4-gamepad input, and scenes and resources are **text files** (`.tscn`, `.tres`) so Claude and Grok can read and write them directly. GDScript is quick to write and test. Not the .NET build; plain Godot is enough.

Testing: **GUT** (Godot Unit Test) addon, run headless from the command line, so agents can check their own work.

### 12.2 Simulation rules (so online can come later)

- **Fixed 60 Hz tick** in one place (`Sim.step(inputs)`), separate from drawing. Rendering only reads the sim's state.
- **No Godot physics bodies in combat.** Our own small kinematic system: fighters are boxes (environmental collision box, ECB) against platform segments; hitboxes and hurtboxes are capsules and circles we test ourselves. Platform fighters need only this, and it keeps the sim exact.
- **Integer positions** in 1/256 px (fixed point). No floats in sim state where order matters.
- **One seeded RNG** per sim (and a separate one per run for loot), never `randf()`.
- **Inputs are the only outside input.** Then a replay is just seed + inputs, and rollback netcode can later re-run frames. Replays are also our best debugging tool.
- Sim state must be copyable (`save_state()` / `load_state()`) from M2, even before online exists.
- **Fixed-point maths** in `core/fixed.gd` (M2): integer sine/cosine table, integer atan2 (for DI), Wounds % in tenths, knockback in fixed point with 16 fractional bits and explicit `mul` / `div` helpers (SG Physics 2D's convention; positions stay in 1/256 px). Float trig can differ between CPUs and builds.
- **Entities** (projectiles, traps, summons) are plain objects in a list inside the sim, saved by `save_state()` like fighters.
- `save_state()` starts with a layout version; replays store the build hash, so an old replay fails loudly instead of desyncing.
- **SyncTest** (§8.3) and the 1 ms step benchmark run in the test suite. If the full sim ever passes 1 ms, move hit detection to a C++ GDExtension; the integer design makes that safe.

### 12.3 Project layout

```
RelicBrawl/
  project.godot
  docs/                 PLAN.md, GROK_TASKS.md, decisions log
  addons/gut/
  core/                 the simulation: sim.gd, fighter.gd, fighter_states/, hitbox.gd, knockback.gd, ecb.gd, input_buffer.gd, rng.gd
  content/              data only
    schema/             JSON schemas for every content type
    warriors/  weapons/  armour/  abilities/  relics/  sets/  loot_tables/  moves/
  build/                stats.gd (stat stack and modifiers), effects/ (ability effect parts), events.gd (on_hit, on_hurt, on_ko... hooks for relics)
  run/                  run_state.gd, loot.gd (chests, pity, stars, shards), camp.gd, rewards.gd, meta.gd, save.gd
  ai/                   bot.gd, utility scorers, personalities
  stages/               one scene per stage + stage_data
  view/                 drawing: fighter_view.gd (paper doll), effects, camera.gd, hud
  ui/                   every menu screen
  art/  audio/
  tests/                GUT tests mirroring the folders above
```

### 12.4 Data formats

All content is data, so adding an item never needs code (except for unique legendary effects, which get a small script hooked by id).

- **Content items:** JSON files validated against JSON schemas in `content/schema/`, loaded into typed GDScript classes at startup. A validator script fails the build on any bad file.
- **Move data:** one JSON file per weapon class with every move's frame data (§3.6), split into **windows** as in the Rivals of Aether Workshop (`claude_r2.md` §D): `{ "id": "katana_fsmash", "iasa": 44, "windows": [ { "len": 13, "anim": "fsmash_wind" }, { "len": 3, "anim": "fsmash_swing" }, { "len": 32, "anim": "fsmash_end" } ], "hitboxes": [ { "window": 1, "frame": 0, "len": 3, "pos": [18, -20], "radius": 7, "damage": 150, "angle": 38, "bkb": 30, "kbg": 98, "hitlag": 100, "tags": ["sweetspot"] } ], "armour": [], "invuln": [], "movement": [] }`. Positions are whole pixels relative to the fighter, baked by the move editor (`pos` can be a list, one per active frame); the sim never reads bones or animations. Damage is in tenths of a %, multipliers in hundredths: no floats. A hitbox's place in the list is its ID, so the lowest ID wins when several touch (Ultimate's rule); every hitbox of a move hits a target once unless it has `rehit` frames (multi-hits). An up special carries its own helpless landing lag. A hitbox's values never change while it is out (the Rivals Workshop rule), so the sim state only needs the move and its frame.
- **Animations:** drawn frames (changed 2026-12-07). `art/frames/<warrior>/<warrior>.json` lists each move: `{png, frames, at, len, loop, active, charge, roles}`, and a walk or run cycle also gives `ground`, how far its planted foot moves back per animation frame in the cell's px, so the view can play it at the fighter's speed with the feet planted (`docs/art/animation_guide.md`, "Playback speed"); `<move>.png` is a strip of 192 x 160 cells. `at[i]` is the game frame drawn frame `i` starts on; `tools/art/frames.py` works it out from the frame roles (ready, windup, swing, hit, follow, recover) and the weapon class's timings in `art/anims/timings.json`, so the hit pose always sits on the active frames. `view/frame_player.gd` shows the right cell for a fighter's state frame; `view/move_viewer.tscn` plays any move frame by frame; `tests/view/test_frame_player.gd` checks the timing rule. The earlier keyframed paper-doll libraries (`art/anims/<library>/*.json`, `view/doll_anim.gd`, `view/doll_player.gd`) still play the moves that have no drawn frames yet and go when the frames are complete. Exported builds will need `*.json` in the export filter.

### 12.5 Other systems

- **Camera:** Ultimate's (changed 2026-12-09; the owner: "it should be like the smash ultimate camera"; MVP §1.3). It pans and zooms, up to 1.5 ×, to keep every fighter on screen with room round him, and eases there; its widest view frames the stage's whole playfield and is its range. It was fixed because a smooth zoom on a 960 x 540 pixel-art image gives uneven pixels; the stage's art and the drawn fighters are now drawn sharp bilinear, so each of their pixels stays an even square at any zoom (the paper doll and the effects are still nearest). The stage's layers follow it by their parallax. Off-screen fighters get an edge marker (§3.1); KO hits get flash and shake instead of a punch-zoom.
- **Save:** profiles, settings, meta unlocks, and a mid-run save at every Armoury (JSON in `user://`).
- **Debug overlay (F1):** hitboxes, hurtboxes, ECB, state name, frame counter, frame advance (F2), input display.

### 12.6 Agent tools and skills

The owner approved installing these on 2026-12-07 ("install them all"). Status is in the last column.

| Tool | What for | When | Install (owner runs or approves) |
|---|---|---|---|
| **Godot 4** (standard build) | The engine | M0 | **Installed:** Godot 4.7.2 via winget. Not on PATH; run `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe` for headless tests |
| **GUT** addon | Unit tests, headless | M0 | **Installed:** GUT 9.7.1 in `addons/gut` (from the bitwes/Gut GitHub release). Run all tests with `.\run_tests.ps1` |
| **Agent Sprite Forge** (0x0funky, MIT) | Effects, props, backgrounds, icons, master stills (§2.4). Works in both Claude Code and Grok | M9 (try in M4 for one warrior still) | **Installed 2026-12-07** in Claude Code (plugin 0.7.0, user scope) with numpy, Pillow, scipy; ffmpeg 9.1 already present. Grok: clone the repo, then `python tools/install_skills.py --apply --host grok` |
| **Higgsfield** (official hosted MCP) | The pixel-art references for every warrior, armour set and item, and the key-pose sheets for the animations (§2.4); later cinematic key art, intros, trailer and extra video clips | Now | **In use** (user scope, signed in). 2026-12-07: the style key, 2 base-body edits, 31 references (3 redone), 14 bare bodies and 75 pose sheets, about 157 credits; 2.5 left. Every image is logged in `docs/ai_assets.md` |
| Image/video provider for Sprite Forge | The actual generation | M9 | Either a signed-in Grok or Codex CLI (no key), or the owner's own API key (`XAI_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `FAL_KEY`) set by the owner. Always run with `--budget-usd` |
| **Grok Build CLI** (`grok`) | Lets Claude hand Grok tasks directly (GROK_TASKS.md) | On the back burner | **Installed** (1.0.104, signed in), but every run now stops at Grok's free usage limit, and the owner's plan ends 2026-12-13. Claude does Grok's tasks itself until the limit resets or the owner upgrades |
| **Godot Forge** MCP (npm `godot-forge`) | Godot API docs and GDScript checks for agents | M0 | **Installed** (user scope, connected) |
| **SpriteCook** plugin (Anthropic directory) | Alternative sprite / UI-kit / tileset generator with a Godot import skill | Optional, compare with Sprite Forge in M7 | Install from Claude's plugin directory |
| **Aseprite** | Hand clean-up of parts, palette, pivots | M7 | Paid app (or LibreSprite, free) |
| *Candidate:* **Pixel Art Animator** skill (willibrandon, uses the pixel-mcp server to drive Aseprite) | Lets an agent cut, pivot and tag paper-doll parts inside Aseprite | M7, if Aseprite is bought | Check the GitHub repo first |
| *Owner asked (2026-12-07):* **pixelfx** skill (patch-gg/pixelfx on GitHub, MIT) | Coded pixel-art effects: hit sparks, slash streaks, KO blasts (§2.4); Sprite Forge has an optional pixelfx route | M3 (game feel) | **Not installed:** the owner approves first. `npx skills add https://github.com/patch-gg/pixelfx --skill pixelfx`, or `/plugin marketplace add patch-gg/pixelfx` then `/plugin install pixelfx@pixelfx`. Keep its MIT credits |
| *Owner asked:* "Pixel Engine AI" | **Found:** Pixel Engine is SpriteCook's pixel-art animation model (v1.5, Aug 2026: 3 to 16 frames, canvases up to 320 px; [SpriteCook blog](https://www.spritecook.ai/blog/pixel-engine-v1-5-sprite-animation-model)). It comes with the SpriteCook plugin above | Compare with Sprite Forge in M4 | Install the SpriteCook plugin (owner approves the card) |
| *Candidate:* **PixelLab** | Pixel-art characters and skeleton-keyframe animation; MCP server `pixellab-mcp`, Aseprite plugin | Compare for part sheets in M4 | Paid subscription (commercial use per the vendor); owner signs up |
| *Candidate:* **Pixelorama** (MIT) | Free pixel-art editor with pixel-art rotation algorithms; an Aseprite alternative | M4 rig test, M9 | Free download |
| **GodotSteam** (MIT, now on Codeberg) | Steam lobbies, invites, relays | M5 | Pin one version |
| *Fallback:* **netfox.noray** (MIT) | NAT punch-through and relay for ENet | Only if we ship outside Steam | — |
| *Later:* **LimboAI**, **G.U.I.D.E**, **Aseprite Wizard**, **Sentry** Godot SDK, **Talo** | Bot behaviour trees (M8); controller remapping (M10); Aseprite import (M9); crash reports (M10); playtest analytics and feedback (M10) | See column 2 | Install at that milestone (`claude_r2.md` §B) |
| **ElevenLabs** sound effects | First-pass hit, whoosh and crowd sounds | M4 to M9 | Paid plan for commercial use; check its SFX terms cover games. No AI music in the shipped game (rights still unsettled) |

Already available to Claude in this setup: `animate` / `choreograph` (UI motion for the chest reveal and menus), `impeccable` (UI and HUD review), `media-use` / `hyperframes` (a trailer later), `superpowers` planning and debugging skills.

---

## 13. v1 content scope

| Content | Count |
|---|---|
| Warriors | 5 |
| Weapon classes (movesets) | 6, with 4 items each across rarities = 24 weapons |
| Off-hands | 8 |
| Armour | 5 cultures x 3 slots x 2 tiers = 30, plus 10 uniques = 40 |
| Abilities | 32 (8 per special slot type, some fit several) |
| Relics | 40 |
| Culture sets | 5 |
| Stages | 5 + training |
| Bosses | 0 (PvP focus; Solo bosses later) |
| Camp events | 12 |

Total loot pool for v1: about 145 items.

The 6 weapon classes arrive in two steps: 3 in M6 (short sword & shield, katana, great axe) and 3 in M8 (spear, longsword, mace). If time runs short, longsword and mace are the first cut (`plan_review.md` §5).

---

## 14. Milestones

Each milestone ends with something playable and a clear test. Do not start the next until the test passes.

**Status (2026-12-07):** **M0 done** by Claude: `project.godot` (480 x 270, integer scaling, 60 Hz), GUT 9.7.1 in `addons/gut`, `core/` (Rng, InputFrame, Fighter, Stage, Sim with save/load state and checksum), `view/` (4-device input reader, main scene, F1 debug overlay), 13 tests green via `.\run_tests.ps1` (sim step 13 µs for 4 fighters, budget 1,000 µs). Still to check by the owner: 4 real controllers each move a box. The content validator (`tools/check_content.py`, task G1) is now Claude's, since Grok is on the back burner. **Research loop (2026-12-07):** Claude did the plan review and two research rounds; the changes are listed in §20. **MVP playable (2026-12-08):** built to `docs/MVP.md`; start it with `play.cmd`, and `docs/HOW_TO_TWEAK.md` says how to play and tune it. One Gladiator with the 15 sword attacks, shield, rolls and dodges; 2 to 4 players on keyboard, gamepads or CPUs; Lives, KOs and a winner; the F4 tuning panel and F5 reload. 266 tests green (one sim step for 4 fighters 180 µs, 267 µs while they fight; budget 1,000 µs). The combat core was built and reviewed on Opus 5.5 at max effort, because Fable was at its limit (the owner allowed it; §14.1 names Fable); a Fable re-review of `core/` is offered once Fable is back. Still to check by the owner: real gamepads and the keyboard by hand, side by side with Ultimate, and the open questions in `docs/handoff/mvp-build.md`.

**Priority is not build order.** Multiplayer comes first in importance, but you cannot network a game that does not exist yet. So the bare simulation comes first (M0 to M2), then online play arrives at M3, *before* any content. From M3 on, every feature is built and playtested online and on the couch.

| # | Name | Delivers | Exit test |
|---|---|---|---|
| **M0** | Skeleton | Godot project, folders, GUT, input for 4 pads, fixed-tick sim loop, save/load state, debug overlay, content validator | `godot --headless` runs the tests green; 4 controllers each move a box |
| **M1** | Movement | All movement from §3.2 on Ultimate's timings, Ultimate's ledge rules, platforms, fixed camera, blast zones, Lives and respawn (**built 2026-12-07**); the paper doll is in: the Gladiator from the Higgsfield style key, drawn by `view/doll.gd` on the 960 x 540 view (37 tests passing); still to do: the live tuning panel | Tests check Ultimate's timings and rules; the owner plays 15 min and side by side with Ultimate, and movement feels like Smash |
| **M2** | Combat core | Fixed-point maths (§12.2), the **move editor** (writes windowed move JSON, §12.4), hitbox system, knockback, hitstun, hitlag, DI, SDI, shield, parry, dodges, tech, grabs, stale moves, armour plating, **SyncTest** mode | A replay of recorded inputs plays back identically; SyncTest passes; the KO % test (§3.4) passes; all §3 rules covered by unit tests; one sim step for 4 fighters under 1 ms |
| **M3** | **Online prototype** | Rollback netcode (§8.3) over ENet for 2 to 4 peers, local players per machine, input delay setting, desync checksums, a network-condition simulator (added ping, jitter, loss) for testing | 4 players on 2 or more PCs fight with 120 ms simulated ping and 2 % loss; no desync in 30 minutes; owner says it feels close to local |
| **M4** | First full fighter | Gladiator with short sword & shield: every move, game feel checklist §3.7; rig test with real pixel parts (runtime rotation vs pre-rotated parts, §2.4) | Two humans play 10 matches, online and on the couch, and want an 11th |
| **M5** | 4-player match, lobby and **thin loot loop** | Match rules, HUD, results, Colosseum stage, lobby with invite code and build check, mixed couch + online, bot v0 to fill seats, disconnect takeover, internet transport (Steam, §19); a first loop: Gold after each match, one box tier, stat-only items, an equip screen | 4 friends on different networks finish 5 matches *with the loot loop between them*; a player who drops is replaced by a bot and rejoins; real match lengths are measured to check §7.1 |
| **M6** | Buildcrafting | Stats, modifiers and caps, events, 3 weapon classes (short sword & shield, katana, great axe), 4 ability slots with effect parts (16 abilities), armour with plating, relics (half the content), build screen, scouting view | Swapping the weapon fully changes the moveset; the example builds (§5.6) that these classes allow each work and each beats at least one other in playtests; the Juggernaut loses to at least two of them |
| **M7** | The Warband Run | Full box shop, inventory and loadouts, pity, stars, shards, shared Armoury with Camp tab and practice pen, Acts, Crown Bout and Laurels, Rivals, Gift, the run as a lockstep log, host migration (or save and resume), mid-run save | 4 friends online finish a Short Run start to end in about 30 minutes, and nobody waited more than 60 s at any point |
| **M8** | Content, full bots and Solo | The other 3 weapon classes, all §13 content, all stages, sets, Duo relics, events, meta progression, full bot AI (§9), Solo Run with Favour | Balance sim (§15) shows no item over its power budget; 5 different winning builds in playtests |
| **M9** | Art pass | Real pixel art for 5 warriors, armour, weapons; 3 stage backgrounds; effects; UI skin (can start in parallel from M4) | Screenshot test: readable with 4 players at once |
| **M10** | Polish and playtest | Audio, music, tutorial, settings, controller remapping, performance, bug bash | 10 outside groups of 3 to 4 play a Warband Run; fix the top 20 issues |

Rough effort with agents doing most of the code and the owner playtesting: M0 to M3 about 6 to 8 weeks (netcode is the hardest part); M4 to M5 about 4 weeks; M6 to M7 about 6 to 8 weeks (the biggest block); M8 to M10 about 6 to 8 weeks; about 6 months in all. Art depends on the artist. The earlier 4-month estimate was too low (`plan_review.md` §5).

### 14.1 Build map: what comes next, and which model builds it

Claude Opus 5.5 is the default. **Claude Fable 5.2** is Anthropic's most capable model for hard reasoning and long agentic work; it costs twice as much per token and its turns run longer, so it is kept for the cores where a wrong design would cost days later. At each ⚑ Claude says "switch to Fable" before starting, and "switch back" once that core is built and its tests pass. The owner switches with the model picker in the message box (or asks Claude to).

| Order | System (milestone) | Model | Why |
|---|---|---|---|
| 1 | Live tuning panel (finishes M1) | Opus | A panel over values that already exist |
| 2 | ⚑ Combat core (M2): fixed-point maths, the move data format, hitboxes and hurtboxes, knockback and launch, hitlag, hitstun, DI and SDI, shield, parry, dodges, tech, grabs, stale moves, armour plating, SyncTest | **Fable** | The densest rules in the game; netcode, moves and items all sit on it, and its numbers must match Ultimate and stay deterministic |
| 3 | Move editor and the test moveset (M2) | Opus | A tool on top of the format from step 2 |
| 4 | ⚑ Rollback netcode (M3): prediction and rollback, input delay, desync checksums and logs, the network simulator | **Fable** | The hardest part of the plan; desync bugs are slow to find |
| 5 | The Gladiator's full moveset and game feel (M4) | Opus | Authoring and tuning in short loops with the owner's playtests |
| 6 | Match rules, HUD, lobby, couch + online, bot v0, Steam (M5) | Opus; ⚑ **Fable** for disconnect takeover and rejoin | Joining a running rollback match touches the netcode core |
| 7 | ⚑ Buildcrafting engine (M6): stats, modifiers and caps, events, ability effect parts, tags and synergies | **Fable** for the engine, then Opus for the items and abilities on it | Effects that stack and trigger each other are where balance and determinism break |
| 8 | ⚑ The Warband Run's core (M7): the run as a lockstep log, host migration, mid-run save | **Fable** | Shared state on 4 machines that must never disagree |
| 9 | Box shop, inventory, pity, Armoury screens (M7) | Opus | Data and screens |
| 10 | ⚑ Full bot AI (M8) | **Fable** to design (reads frame data, recovers, edge-guards, stays deterministic for rollback), then Opus to tune the personalities | Hard to make fun and fair |
| 11 | Content, balance sim, Solo Run (M8); polish (M10) | Opus | Volume work, checked by tests |
| any | ⚑ A desync, or a bug that two Opus sessions could not find | **Fable** | Long investigations |

**Art does not need Fable.** The look comes from Higgsfield, and the cutting work has a pixel-exact self-check, so Opus does it. The art work (M9) can run beside the milestones from now on: cut the 14 other warriors, split armour from the base body so sets swap, cut the weapon and off-hand sheets, and build the shared palette.

---

## 15. Balance

- **Power budget:** every item has a budget by rarity (Common 10, Rare 16, Epic 24, Legendary 34, Mythic 46 points). A sheet in `docs/balance/` sets a point cost per stat (+1 % Power = 1 point, +5 armour = 1 point...) and per effect. Tests fail any item over its budget by more than 10 %.
- **Bot-vs-bot sims:** a headless mode that runs 1,000 bot matches with random builds and reports each item's win rate when equipped. Items with a win rate outside 40 to 60 % get looked at.
- **Moveset safety:** a frame data report per weapon class (on-shield advantage, KO % at the edge of the Colosseum for each smash) to catch outliers.

---

## 16. Art and audio briefs (for M9)

**Pixel artist brief (summary; now only for a polish pass, since the Higgsfield route makes the parts, §2.4):** 11-part cut-out fighter rig at about 90 px tall; 5 base bodies; armour for 3 slots in 5 cultures (2 tiers each) drawn per body part; 24 weapons; hit sparks and slash smears; 5 parallax stage backgrounds in a folded-paper, flat-faceted style (3 to 5 layers each); UI frame kit (parchment, bronze, lacquered wood); 48-colour palette with 4 reserved player colours. Deliver as separate PNGs per part, named `<item>_<part>.png`, on a shared pivot sheet.

**Audio:** layered hit sounds per weapon class (light, medium, heavy, KO), shield and parry sounds, crowd reactions (swell on big hits, roar on KO), chest reveal stingers by rarity, a theme per culture for stages. Sources: CC0 libraries for the first pass, a composer for M9.

---

## 17. Who does what

| Owner | Work |
|---|---|
| **Claude** | M0 skeleton; the simulation core (movement, ECB, hitboxes, knockback, states, save/load state); **the rollback netcode, lobby and transport**; the first full fighter and game feel; integration of every Grok delivery (review, test, merge); keeping this plan current |
| **Grok Build** (on the back burner) | Well-bounded modules with clear inputs and tests: content data, loot and gacha logic, stat system, run logic, UI screens, stage blockouts, bot AI (after M5's API is fixed), balance tools, plan reviews, concept art. Briefs in `GROK_TASKS.md`. Grok hit its free usage limit on 2026-12-07, so Claude does these tasks until it is usable again |
| **Owner** | Controllers and a second PC (or a friend) for online tests; playtest at every milestone (the "feel" tests only humans can pass), ideally with 2 to 3 friends from M3; pick the art route, the final name and the online transport; approve each milestone |

**Integration rule:** each Grok task works in its own folder or files, with its own tests. Claude reviews against this plan before anything is merged into the shared code. When a task's output disagrees with this plan, the plan wins unless the owner decides otherwise, and then the plan is updated.

---

## 18. Risks

| Risk | Plan |
|---|---|
| Online play feels laggy or desyncs | Deterministic integer sim from M0, rollback at M3 before any content, desync checksums and replays, network-condition simulator, 1 ms sim budget |
| Friends wait around between matches | One shared 60 s Armoury with the Camp offer inside it, a 15 s cap for the last player, a practice pen for the ready ones (§8.4); M7 exit test measures waiting |
| One player snowballs and the others quit | Narrow Gold spread, Shutdown bounty, Underdog bonus, Crown Bout Gold for the rest, nobody knocked out of the run (§6.4, §7.3, §7.5, §8.4) |
| Combat doesn't feel good | It copies Smash Ultimate's rules and timings (`docs/COMBAT.md`), is built first (M1 to M4) on placeholders, with tests and side-by-side playtests against Ultimate, before any content |
| Copying Smash too closely | Copy only rules, formulas and timings (genre mechanics); characters, moves' looks, names, art, sounds, stages and UI are all our own (COMBAT.md §0) |
| Buildcrafting breaks balance | Power budget + bot sims (§15); caps on Attack speed, Armour and Power |
| 4 players + loot = unreadable chaos | Player colours, effect caps, camera rules, M7 screenshot test |
| Bots are boring | Bots read real frame data; personalities per tag; full AI in M8 (bot v0 fills seats from M5) |
| Two agents produce code that doesn't fit | Fixed folders and interfaces per task, tests, Claude integrates |
| Art takes longest | The Higgsfield route (§2.4) already put a real fighter in the build; gameplay never reads the art, and the paper-doll rig makes a new item a cut, not new animations |
| Scope creep | §13 is the v1 limit; new ideas go to `docs/later.md` |
| Runs take too long | Shape and timers set from computed estimates (§7.1); M5 measures real match lengths and §7.1 is retuned from them |
| A float or bone lookup slips into the sim and desyncs online play | Fixed-point maths, baked move data, SyncTest in the test suite (§12.2, §12.4) |
| Pixel art shimmers | Sharp bilinear drawing of the stage and the drawn fighters under the camera's zoom, so their pixels stay even (§12.5; the paper doll and the effects not yet); M4 rig test with real parts (§2.4) |
| Grok unavailable | Claude does its tasks; the briefs stay ready if it comes back (§17) |
| AI asset rights or store rules | AI asset log, a human pass on every AI asset, no AI music (§1, §12.6) |

## 19. Open questions for the owner

Claude's recommendation follows each question (reasons in `docs/research/plan_review.md` §6).

1. Final name? ("Relic Brawl" is a placeholder.) *Recommendation:* decide before the Steam page (M5); check Steam and a trademark search first.
2. ~~Art route for M9?~~ **Decided 2026-12-07 (owner: "Use any skill or higsfeild to help make all the art for the game"):** Higgsfield references, cut into rig parts by our tools, with a hand pass before shipping (§2.4). **Updated the same evening (owner: "the real game should use higgsfeild credits"):** shipped art is made with Higgsfield credits; fighters as Higgsfield 3D models rendered to pixels, after a paid sample the owner approves (§2.4).
3. Platform: Windows PC first (assumed). Consoles later? *Recommendation:* Windows and **Steam Deck** at launch; consoles later through the Godot Foundation's donated porting tools (`claude_r2.md` §C).
4. **Online transport (needed by M5):** Steam networking or a non-Steam route? *Recommendation:* Steam via GodotSteam. The $100 app fee is paid back after $1,000 in revenue, and invites, relays and Remote Play Together come with it. Outside Steam the fallback is ENet + netfox.noray.
5. Is one Gift per Act the right amount of item sharing, or do you want open trading? *Recommendation:* one Gift per Act, no trading.
6. Should Quick Brawl ever offer open lobbies with strangers, or friends only? *Recommendation:* friends only in v1, with a Discord channel for finding groups.
7. ~~Keep the review's run rules?~~ **Decided 2026-12-07 (owner: "Keep them"):** the Warband Run knocks nobody out (Favour is Solo Run only) and the Gold gap between places is narrow (§7.1, §7.3, §8.4).
8. ~~Armour and weapons on drawn fighters?~~ **Answered 2026-12-07 by the 3D route (owner: "Yes, 3D models"; §2.4):** each gear piece is its own model on a bone, so all of it shows on the fighter and the free swapping in §5.1 and §5.2 stands. Reopen only if the paid sample fails. The question as it stood, for drawn frames: Drawn frames cannot show freely mixed helmet, body and leg armour, or another weapon class in a warrior's hands. *Recommendation:* (a) each warrior fights with his own weapon class, like a Smash character, and loot weapons are better versions of that class (stats, affixes, move mutations), shown by a tint or glow and on the HUD; (b) armour shows on the HUD and loot cards, plus one drawn "ascended" look per warrior later if the budget allows (it doubles his sheets). The other route, a second full set of sheets per armour set, costs about 25 sheets per warrior per set. This would have changed §5.1 and §5.2.

---

## 20. Research loop and change log

The plan is checked by a review and research loop. Each round's notes, with sources, are in `docs/research/`:

| File | What |
|---|---|
| `claude_r1.md` | Netcode and transport, how other platform fighters were built, rig tools |
| `plan_review.md` | Critical review of this plan (task G0): the 10 biggest risks and their fixes |
| `claude_r2.md` | PvP build and economy design in shipped games, Godot addons, AI and production tools, how other games were made, a cross-check of round 1 |
| `smash_ultimate.md` | Smash Ultimate's rules and numbers (movement, ledges, attacks, hits, shield, grabs and the mash, respawn), the unit-to-pixel scale, and what is still missing |

**How other games make our build easier** (the short list):
- Design rollback in from the first line: Rivals of Aether 1 failed to add it later. We did it in M0.
- Describe moves as windows with hitboxes tied to them (the Rivals Workshop format), edited in a tool, not by hand.
- Share weapon movesets across characters (Brawlhalla), so new content is cheap and easy to learn.
- Keep the player who is behind in the game (ROUNDS, Super Auto Pets, TFT).
- Stay premium and playable offline; a live-service fighter can die with its servers (MultiVersus).
- Learn hitstop from Sakurai's "Creating Games" videos before M4.

**Changes from the 2026-12-07 loop:** shorter run: 2 rounds + Crown Bout per Act, 2 Lives in normal rounds, 60 s Armoury (§3.1, §7.1); new movement starting values and feel targets (§3.2); armour plating, the zone rule, KO credit and the KO % test (§3.1, §3.4); split air dodge and ledge trump (§3.2, §3.5); stat caps (§5.4); Duo relics and the counterplay rule (§5.5); new box prices and odds, pity by Gold (§6.3, §6.4); narrower Gold spread and the Shutdown bounty (§7.3); no Favour or Ghosts in the Warband Run, Laurels from Crown Bouts (§7.1, §7.5, §8.4); the Camp offer inside the Armoury, Wager moved to later (§7.4); input delay by ping, SyncTest, the run as a lockstep log, the build check, bots on the host (§8.2, §8.3, §9); fixed camera (§10, §12.5); fixed-point maths and windowed, baked move data (§12.2, §12.4); new tools, including the "Pixel Engine" answer (§12.6); weapon classes in two steps (§13); a thin loot loop in M5, the move editor in M2, a revised effort estimate (§14); Grok on the back burner (§17).

**Changes from the 2026-12-07 combat pass** (the owner asked to focus on the fighting, then to model the whole combat system exactly after Smash Bros): the combat rulebook `docs/COMBAT.md` (what "good" means, the state machine, Ultimate's rules system by system, tools, the test ladder); Smash Ultimate as the rulebook for every mechanic (§3); movement converted from Ultimate's Mario, including the sped-up full hop (§3.2); Ultimate's ledge rules (§3.2); Ultimate's knockback extras, hitlag, hitstun, DI, stale moves, spikes and clanking (§3.4); Ultimate's shield, parry, dodges, never-helpless air dodge and grab mash (§3.5); a 9-frame buffer and Ultimate's frame-data bands (§3.6); M1 built with 32 tests (§14); two new risks (§18).

**Changes from the 2026-12-07 art pass** (the owner asked for real art made with Higgsfield, then for references for everything planned, and for a build map that says when to switch to Fable): the Higgsfield route with the depixelate and cut tools (§2.4); fighters about 90 px on a 960 x 540 view, 11 parts, rest pose = the style key (§2.1, §2.2); the Gladiator paper doll in the match scene (§14); 31 references for every warrior, armour set, unique set, weapon and off-hand (`art/reference/`); the build map with model choice (§14.1); the art-route question closed (§19).

**Changes from the 2026-12-07 animation pass** (the owner asked for every warrior cut into the game and ready, pose references from Higgsfield for every stage of movement, and a styled, snappy moveset for each warrior): every warrior cut full and bare, with hair, armour sets, unique sets, weapon and off-hand sheets and the registries `art/warriors.json` and `art/items.json` (§2.2, §2.4); forearms belong to the Body slot and hair is its own layer (§2.2); 75 key-pose sheets (§2.4); JSON animation libraries with class timings instead of AnimationPlayer, two-hand grip IK, the preview and pose tools, the move viewer (§2.2, §12.4); starting weapons and styles for the 10 later warriors and the class-lead fallback (§4.2); pixelfx noted for effects (§2.4, §12.6).

**Changes from the 2026-12-07 drawn-frames decision** (the owner saw the paper-doll run, said "it needs a walk animation not a simulated walk" and "each thing is an animation with a hit box like smash or brawlhalla", then chose drawn frames after a two-sheet trial): fighters are drawn frame by frame from Higgsfield sheets, the paper doll is only a stand-in (§2.2, §2.4); the frames format, tool and player (§12.4); the armour and weapon question it opens (§19 question 8); the tools research the owner asked for is in `docs/research/anim_tools.md`.

**Changes from the 2026-12-08 3D decision** (the owner, through the supervisor session: "yes finish the mvp but use the complete 3d higsfeild ones for it"): the MVP's Gladiator is the 3D Higgsfield model, gear set A. The 3D session renders the §8.6 set (the movement, defence and reaction animations and the 15 attacks) into `art/frames/gladiator/` in the existing frames format, with no new credits. The view shows those frames first and the paper doll only for an animation that has none yet; there is no new paper-doll work. The MVP build moves no hitbox to fit the art: the move data wins and the art follows it (§2.4; MVP §12.1). Where a 3D blade misses its hitbox, the build lists it as a question for the owner (`tools/agents/mvp_build.js`, the integrator's step 2; `docs/research/parity/fix/boxes-data.md` D.6 item 3). A walk or run cycle records its ground per frame (`"ground"` in the frames manifest) so the view can plant its feet at every speed (`docs/art/animation_guide.md`, "Playback speed"). The owner's "Slow it to fit" (about 08:30) set `walk_speed` to 256 and the 3D walk was redrawn for it; that evening the owner took it back ("bring the old speed back"), so `walk_speed` is 618 again and the 3D walk is the one drawn for 618 (MVP §1.3).

**The loop continues** until the owner stops it: each round researches what the game needs next and how to make it, then revises and refines this plan and the docs it links to.

| Round | Date | Found | Changed |
|---|---|---|---|
| [1](research/loop_r01.md) | 2026-12-07 | Ultimate's respawn intangibility shrink, its hitbox system (shapes, lowest-ID rule, sweeping, angle flippers, set KB) and training mode | Respawn rule built and tested; COMBAT.md §4.10, §4.11, §6; reference §9 to §11 |
| [2](research/loop_r02.md) | 2026-12-07 | Ultimate's ledge getup, roll, jump and attack timings, spot dodge and per-move helpless landing lag; how Rivals Workshop, SG Physics 2D and Snopek's rollback addon structure moves, fixed point and desync logs | Getup timings and a ledge-jump state built (33 tests); COMBAT.md §4.2, §4.3, §4.8, §6; PLAN §3.5, §12.2, §12.4; reference §3, §4, §6, §11 |
| [3](research/loop_r03.md) | 2026-12-07 | Ultimate's tech details (held shield, hitlag press, walls), per-part hurtboxes and intangibility; tuning-panel tools (imgui-godot not chosen). Tech frames, trump timing, rehit, ECB still not found | No code; COMBAT.md §4.5, §4.11, §6 (tuning panel design); reference §3, §5, §8, §9, §11 |
| [4](research/loop_r04.md) | 2026-12-07 | Vanilla values from two Ultimate mods' changelogs (trump frame 28 and push 0.9, regrab 44, DI 9.74°); Ultimate's parry hitlag table, shield size, shieldstun projectile rule, meteor blast line; no stage sizes on SmashWiki | Trump and regrab timers built (34 tests); COMBAT.md §4.2, §4.5, §4.6, §4.8; reference legend, §3, §5, §6, §8, §11 |
| [5](research/loop_r05.md) | 2026-12-07 | HDR's changelog read in full: vanilla hitstun 0.40, tumble 32, hitlag minimum 5, grounded launch cap 8.3, ground bounce ×0.8, screen shake at 85 / 95 hitstun, tech 12 / 28; balloon knockback's formula; shield-break stun 400 − %; no Ultimate stage sizes anywhere | No code; COMBAT.md §4.4, §4.5, §4.8; PLAN §3.7; reference §5, §6, §11 |
| [6](research/loop_r06.md) | 2026-12-07 | Balloon knockback's exact steps, checked against Ultimate's two published examples (33 and 41 frames); no gravity in Ultimate's launch; 5 % bounce loss; grab, pummel, throw and release details; stopped looking for stage sizes (the KO % test tunes blast zones) | No code; COMBAT.md §4.4, §4.9; reference §5, §7, §9, §11 |
| [7](research/loop_r07.md) | 2026-12-07 | A community knockback calculator's code (MIT): launch decay split along the launch direction, gravity as a separate velocity, the balloon steps confirmed, hitstun-cancel speeds 2.5 / 2, bounces ×0.95 / ×0.9, gravity boost only outside 70°–110°, damage ×1.2 in 1-on-1; Mario and Marth throw frames | No code; COMBAT.md §4.4, §4.5, §4.9; PLAN §3.6; reference sources, §4, §5, §7, §11 |
| [8](research/loop_r08.md) | 2026-12-07 | Ultimate's smash input windows (6 forward, 4 up and down, 8 side specials, ±1 with the stick-sensitivity setting, which leaves dash and fast fall alone); a few vanilla stick thresholds from mod changelogs; no published dead zone or dash threshold; vanilla's hold buffer has no limit | No code; PLAN §3.6 (smash input); COMBAT.md §3, §4.3, §6; reference §2, §11 |
| MVP | 2026-12-08 | MVP playable: one Gladiator, 15 sword attacks, shield, rolls and dodges, 2 to 4 players with CPUs, Lives and a winner, the F4 tuning panel; 266 tests pass. The combat core was built and reviewed on Opus 5.5 at max effort, because Fable was at its limit (the owner allowed it; §14.1 names Fable); a Fable re-review of `core/` is offered once Fable is back | Built to [MVP.md](MVP.md); play and tune with [HOW_TO_TWEAK.md](HOW_TO_TWEAK.md); checks, weak spots and the owner's questions in [handoff/mvp-build.md](handoff/mvp-build.md) |

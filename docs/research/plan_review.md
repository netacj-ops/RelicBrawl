# Plan review (G0) — Claude, 2026-12-07

Grok was meant to write this review (GROK_TASKS G0) but hit its free usage limit, so Claude did it. It reviews `docs/PLAN.md` as it stood before the research loop. Every fix below has been written into the plan (see §20 there for the change list).

Numbers marked "computed" come from a short script run on the plan's own values. Run lengths are estimates until M5 measures real matches.

## 1. The 10 biggest risks, most serious first

| # | Where | Problem | Fix |
|---|---|---|---|
| 1 | §7.1, §8.1 | **A Full run is about 70 minutes, not 45.** 13 matches (3 Acts x (3 rounds + Crown Bout) + Grand Final) at about 3.5 min each with 3 Lives, plus 12 Armoury phases at 90 s, plus intros and results. A Short run is 9 matches, about 48 min, not 25 (computed). | 2 rounds + Crown Bout per Act. 2 Lives and a 3-minute timer in normal rounds; 3 Lives in Crown Bouts and the Grand Final. 60 s Armoury. Full = 10 matches, about 38 min; Short = 7 matches, about 26 min (computed at 150 s per match) |
| 2 | §6.3, §6.4 | **The Chest is a trap and pity can be farmed.** Per 100 Gold, two Crates give more value than one Chest, and the War Chest gives 2.8x the Epic-or-better items of a Chest (0.56 vs 0.20 per 100 Gold). Pity counts *items*, so spamming 40-Gold Crates reaches the 10-item Epic pity fastest: 0.31 Epic+ per 100 Gold, beating the Chest's 0.23, and the 30-item Legendary pity beats the Chest too (computed). Nobody should ever buy a Chest. | New prices and odds so value per Gold rises gently with tier (Crate 0.034, Chest 0.036, War Chest 0.042, Royal 0.044 value per Gold, computed), and **pity counted in Gold spent**, not items: Epic+ after 400 Gold without one, Legendary after 1,200 |
| 3 | §7.3, §8.4 | **The weakest friend drops out of contention.** 4th place costs 1 Favour; three 4th places make you a Ghost who "cannot win the run". In a group with one weaker player that happens by mid-run. Meanwhile a winner earns about 150 Gold a round (120 + 3 KOs) and 4th about 65, so gear widens the skill gap. This is the friends-quit loop §18 warns about, and pillar 1 comes first. | Everyone stays able to win until the Grand Final: no Favour or Ghosts in the Warband Run (Solo Run keeps Favour). Narrow the Gold spread (120/105/95/85). Crown Bout winners get a **Laurel** (+1 Life in the Grand Final, does not stack) instead of a free Royal Reliquary, so leaders get standing and everyone else gets gear. Leader bounty grows with the leader's streak (a "shutdown" bounty) |
| 4 | §12.4 | **Hitboxes on bones break determinism.** The move example uses `"bone": "r_hand", "offset": [18, 0]`, so the sim would need the animated skeleton's float transforms each frame. That puts visual code and floats inside the rollback sim. | The move editor (M2) bakes every hitbox and hurtbox to whole-pixel, fighter-local positions per frame. The sim never reads bones. Moves are split into **windows** (startup, active, end lag), as in the Rivals of Aether Workshop format |
| 5 | §3.4, §12.2 | **Floats hide in the combat maths.** Launch angles, the angle-361 rule, DI's 18-degree rotation and the knockback formula's decimals all need trig and division. Float `sin` / `cos` results can differ between CPUs and builds, which desyncs rollback. | `core/fixed.gd` at M2: integer sin/cos table, integer atan2 for DI, Wounds % stored in tenths, knockback in fixed point. A SyncTest mode (forced rollback every frame) checks every system |
| 6 | §12.5 vs §2.2 | **A smooth 1x to 1.6x camera zoom breaks pixel-perfect scaling.** Zooming a 480 x 270 nearest-filtered image by a non-whole factor gives uneven pixels and shimmer. | No zoom. Each stage has one fixed framing that shows the whole playfield; blast zones sit just off screen; off-screen fighters get an edge marker. The "punch" on KO hits comes from hitstop, flash and screen shake |
| 7 | §3.2, §10 | **Movement is slow and low for 40 px fighters.** Running across the 300 px main platform takes 150 frames (2.5 s); a full hop is 57 px (1.4 body heights); a short hop is 20 px (0.5 body heights) (computed from the M0 code's values). Blast zones are lopsided: 170 px past the ledge sideways but 360 px above the floor, so vertical KOs come far later than side KOs. | Tune to relative targets in M1: cross the main platform in about 85 frames, full hop about 2 body heights in about 43 frames, short hop about 1 body height in about 28 frames. Starting values that hit those targets are in PLAN §3.2. Add a headless **KO % test** in M2: every smash attack KOs a weight-100 target between 100 and 150 % sideways from the ledge and upward from centre stage |
| 8 | §14 | **The build loop isn't playable until M7, months in.** Priority 2 (buildcrafting) is first tested after the netcode, the first fighter, the lobby and all six weapon classes. If "earn, open, equip" isn't fun, we find out late. | Add a thin loop to M5: Gold after each match, one box tier, stat-only items, an equip screen. The M5 four-friends test then plays the real loop |
| 9 | §5.2, §13, §14 | **M6 is a six-character fighter in disguise.** Six weapon classes with about 20 normal moves each is about 120 moves of frame data and animation, plus 32 abilities, all balanced, in about two weeks. Brawlhalla shows the shared-weapon model works, but it is the biggest block of work in the plan. | M6 delivers 3 classes (short sword & shield, katana, great axe: fast, precise, heavy) and 16 abilities; M8 adds spear, longsword, mace and the rest. If time runs short, longsword and mace are the first cut |
| 10 | §8.4, §18, §14 | **The Armoury timer contradicts itself:** §8.4 says 90 s, §18 says 60 s, and the M7 test says nobody waits more than 60 s. A separate camp step after it adds a second wait. | 60 s Armoury. When all but one player are ready, the last one gets at most 15 s more. Ready players warm up on a dummy in a practice pen with their new build. The camp offer becomes a tab inside the Armoury |

## 2. Combat (§3)

- **Movement numbers:** see risk 7. The other values in §3.2 (air speed, traction) need the same relative check.
- **Launch numbers:** the formula's constants (launch speed = KB x 0.03, decay 0.051) are Smash's, used in pixels. Our gravity, fighter size and blast zones are on a different scale, so the raw numbers mean little. Tune them together with the KO % test (risk 7), not one at a time.
- **Armour double-dips.** Zone armour cuts damage, which also lowers Wounds % and so knockback; heavy armour adds weight on top. A Juggernaut with 40 % armour and high weight takes far longer to KO than the "reduces damage only" rule suggests. Fix: armour **plating breaks**. Each piece reduces damage on its zone (cap 30 %) until it has absorbed its plating value, then cracks and flies off for the rest of that Life (just hide the sprite and spawn debris). Heavy armour becomes a head start, not a wall, and armour flying off is a great readable moment.
- **Zone hits need a rule.** A hitbox often overlaps head and torso at once. Rule: the zone with the highest multiplier wins (head, then torso, then legs), so results are exact and repeatable. Show a distinct spark on head hits so players learn it.
- **KO credit is missing.** Gold and bounties pay per KO, so define it: the last fighter to hit you within 300 frames gets the KO; a self-KO with no recent hitter pays nobody.
- **Air dodge is long:** 27 invincible frames on a directional dodge. Split it: neutral air dodge keeps long invincibility; directional is shorter (about frames 3 to 15) with more landing lag. Tune in M2.
- **Ledges with 4 players:** one fighter per ledge; a new grab pops the holder off (ledge trump). Ledge invincibility only after touching the ground.
- **Caps are inconsistent:** §18 says Power is capped, but §5.4 caps only attack speed and armour. Add caps: Power +50 %, Speed +30 %, Weight 60 to 180, Poise 6.

## 3. Buildcrafting, loot boxes and economy (§5, §6, §7.3)

**Dominant build risk: the Juggernaut.** FFA rewards survival: in a four-way fight you get hit from more sides, so being hard to KO is worth more than in 1v1. Weight + armour + Poise stack into a wall. Plating that breaks (above), the weight cap, and Poise capped at 6 % handle it. The M6 test already requires each example build to beat another; add "the Juggernaut must lose to at least two of the other four".

**Box tiers** (risk 2), computed with a value scale that doubles per rarity (Common 1, Rare 2, Epic 4, Legendary 8, Mythic 16):

| Box | Price now | Value per Gold now | Price new | Odds new (C/R/E/L/M %) | Value per Gold new |
|---|---|---|---|---|---|
| Crate | 40 | 0.035 | 40 | 75 / 20 / 5 / 0 / 0 | 0.034 |
| Chest | 90 | **0.023 (trap)** | 80 | 25 / 40 / 25 / 10 / 0 | 0.036 |
| War Chest (2 items) | 160 | 0.043 | 170 | 15 / 38 / 32 / 13 / 2 | 0.042 |
| Royal Reliquary (2, one Epic+) | 300 | 0.037 | 280 | 0 / 15 / 48 / 29 / 8 | 0.044 |

**Income.** With the shorter run and Gold 120/105/95/85 plus KO bounties, a player earns about 125 Gold a match: about 1,400 in a Full run (about 17 items) and about 1,000 in a Short run (about 12 items). Everyone starts with a full kit, so that is enough to fill the 6 relic slots and replace most of the kit. Check it in the G9 economy sim.

**What to copy from shipped PvP build games** (sources in `claude_r2.md`): ROUNDS gives the round's loser the power pick, so power flows to whoever is behind. Super Auto Pets gives everyone the same gold every turn and makes winning about trophies, not income. TFT pays gold for both win and loss streaks. All three keep the trailing player in the game; our old Gold table did the opposite.

**Smaller points:**
- Stars mostly happen on Commons (duplicates of a given Legendary are rare in a ~145-item pool). That is fine: it gives Commons a use.
- Add **Duo relics** (from Hades' duo boons): a Legendary relic that is only offered once you own items with both of its tags. It rewards building around two tags.
- Rule for every item: it must have a visible counter. ROUNDS players complain about cards that remove the opponent's counterplay.

## 4. Multiplayer (§8, §7.5)

- **Netcode plan is sound** (rollback designed in from M0, SyncTest, checksums). Input delay should follow ping and lobby size, not a fixed 2 (see `claude_r1.md` and `claude_r2.md`).
- **Run state as a lockstep log.** Instead of the host rolling the run and replicating state, every Armoury action (buy, open, equip, sell, gift) is a message every peer applies in the same order with the run's seed. Peers compare a checksum at the end of each Armoury. Host migration and rejoining become "replay the log". Simpler and harder to desync than replicated state.
- **Bots in online matches run on the host as local players**, sending inputs like a human. Disconnect takeover: the host announces "from frame F, player P is a bot" and sends neutral inputs for P from the last confirmed frame up to F, so every peer agrees.
- **Peers must run identical code and content.** The lobby compares a build hash (code + content) and refuses mismatches; otherwise a different item file desyncs the match.
- **What keeps friends playing:** short runs, everyone able to win until the end, shared big moments (the Legendary pop-up), a one-button rematch with the same lobby, and fast loading.
- **What makes someone quit:** waiting, being out of contention, deaths they can't read ("what hit me?"), lag spikes. The KO replay and a "KO'd by" card on the results screen help with the third.
- **Gift:** keep once per Act; cap a Gold gift at 100 so two players can't fully bankroll a third.
- **Wager:** fun but extra UI and rules; move it to `docs/later.md` for v1.

## 5. Scope (§13, §14)

Most underestimated, in order: **M6** (risk 9), **M7** (economy, Armoury, social layer, host migration and save in one go), **M3** (4-peer rollback plus a network-condition simulator), **M9** (40 armour items drawn per body part).

Cut first if time runs short: Wager, host migration (replace with "the run is saved; it resumes when the host is back"), Black Market, the rotating culture boxes, stage hazards, longsword and mace classes, move mutations.

A realistic total is about 6 months to M10 with agents writing most of the code, not the 4 months the old estimate added up to.

## 6. Open questions (§19): recommendations

1. **Name:** not urgent until the Steam page (M5). Pick something searchable and check the Steam store and a trademark search first.
2. **Art route:** hybrid. A pixel artist draws the base body and one full armour set as the style key; generated part sheets (Sprite Forge or PixelLab) are cleaned to match; effects, backgrounds and icons are generated. Human editing also matters legally: the US Copyright Office's 2025 report says prompt-only AI output is not protected, but human modifications are.
3. **Platform:** Windows first, **Steam Deck at launch** (gamepad-first game; Steam Deck is the one console Godot supports officially, via the Linux export). Consoles later: in December 2026 W4 Games donated its console porting tech to the Godot Foundation, free for approved developers.
4. **Online transport:** Steam via GodotSteam for release. Steam Remote Play Together also works for any local-multiplayer Steam game (only the host owns it), which is a free way to playtest with remote friends before our own netcode is finished. If we ever need a non-Steam route, use ENet with netfox.noray (punch-through and relay) rather than WebRTC.
5. **Gift vs trading:** one Gift per Act, no open trading (trading inside a 60 s Armoury is slow and invites kingmaking).
6. **Open lobbies:** not in v1. Friends and invite codes only; strangers can find groups through a Discord channel.

## 7. Tech (§12)

- `core/fixed.gd` (risk 5) and baked, windowed move data (risk 4).
- Sim **entities** (projectiles, traps, summons) are plain objects in a list inside the sim, saved by `save_state()` like fighters.
- `save_state()` gets a layout version number, and replays store the build hash, so old replays fail loudly instead of desyncing.
- Keep the 1 ms step benchmark in the test suite. If the full GDScript sim ever exceeds it, move the hot loop (hit detection) to a C++ GDExtension; the integer design makes that safe.
- The repo has no commits yet. Commit M0 as the baseline (owner's go-ahead needed).

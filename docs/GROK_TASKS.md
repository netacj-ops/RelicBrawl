# Grok Build tasks

Each brief stands on its own: Grok has not seen the conversation, only the files. Two ways to run one:

- **Claude runs it (preferred):** once Grok Build is installed and signed in on this PC, Claude starts each ready task with `grok -p "<brief>"` from `C:\Users\netac\RelicBrawl`, then reviews the result. The owner has said Claude may use Grok as it sees fit.
  How Claude runs a task (learned 2026-12-07): `grok --prompt-file <brief> -m grok-4.7 --reasoning-effort high --cwd C:\Users\netac\RelicBrawl --allow "Write(<folder>/**)" --allow "Edit(<folder>/**)" --deny "Bash(git*)"`, one allow pair per folder the brief names. Don't add `-p` with `--prompt-file` (they conflict). `--permission-mode acceptEdits` does nothing in headless runs, so writes need explicit allow rules. Avoid `xhigh` effort: headless runs fail when one answer takes over 300 s.
- **Owner pastes it:** paste the brief into Grok Build started in `C:\Users\netac\RelicBrawl`, then tell Claude "G<n> done".

Either way Claude reviews the work against `docs/PLAN.md`, runs the tests, and fixes it or sends it back.

**On the back burner (2026-12-07):** every headless run now stops with "You've reached your free Grok Build usage limit for now", and the owner's Grok plan ends 2026-12-13. As the owner asked, Claude now does these tasks itself, in the same folders and with the same hand-off notes. The briefs stay here so Grok can take a task again if its limit resets or the owner upgrades.

**Game priorities every brief follows:** 1. PvP multiplayer (2 to 4 friends, online or couch; no PvE bosses), 2. buildcrafting (Gold → loot boxes → inventory → equip between rounds), 3. combat mechanics.

**Status**

| Task | What | Can start | Status |
|---|---|---|---|
| G0 | Review the plan | Now | Claude did it: `docs/research/plan_review.md` |
| G1 | Content schemas and the v1 item database | Parked: combat first (owner, 2026-12-07) | Claude (Grok hit its limit) |
| G2 | Camp events, quick chat and lore writing | Parked: combat first (owner, 2026-12-07) | Claude (Grok hit its limit) |
| G3 | Gold, loot boxes and inventory logic | After M0 (Claude sets up the Godot project) | waiting |
| G4 | Stats, modifiers and event hooks | After M0 | waiting |
| G5 | Run logic (Acts, Crown Bout, Laurels, Camp offers; Favour in Solo Run) | After G3 and G4 | waiting |
| G6 | Stage blockouts | After M1 (stage data format exists) | waiting |
| G7 | Lobby, menu and Armoury UI screens | After M5 | waiting |
| G8 | Bot AI | After M5 (fighter API fixed) | waiting |
| G9 | Balance and economy tools | After G1 and G4 | waiting |
| G10 | Style frames with Agent Sprite Forge | When Sprite Forge and an image provider are set up in Grok | waiting |

**Rules for every task** (each brief repeats the ones that matter):
- `docs/PLAN.md` is the source of truth. If you think it is wrong, say so in your hand-off note; do not quietly do something else.
- Work only in the files and folders the brief names.
- GDScript: Godot 4, static types everywhere (`var x: int`), no `randf()` / `randi()` in game logic (use the seeded RNG the brief names), no Godot physics nodes in combat code.
- No new dependencies, downloads or installs unless the brief says so.
- End every task by writing `docs/handoff/G<n>.md`: what you made, how you tested it, what is unfinished, and any questions.

---

## G0 — Review the plan (start now)

```
You are reviewing the design and build plan for a game. Read docs/PLAN.md in full.

The game: a PvP-first, 4-player free-for-all platform fighter with Smash-style percent and knockback combat, played online (rollback netcode) or on one couch. It is wrapped in a roguelike run: every round pays Gold, players buy loot boxes (an in-run gacha, never real money) that fill an inventory with armour, weapons, special-move abilities and relics, and they equip their warrior between rounds; the weapon and abilities change the moveset. Priorities: 1. PvP multiplayer, 2. buildcrafting, 3. combat mechanics. Ancient warriors theme. Godot 4, GDScript. Pixel art, paper-doll cut-out rig.

Write docs/handoff/G0.md with:
1. The 10 biggest risks or gaps you see, most serious first. For each: the section (§ number), the problem, and a concrete fix.
2. Combat (§3): anything in the movement or knockback numbers, frame data rules or defence options you expect to feel bad, with suggested values.
3. Buildcrafting, loot boxes and economy (§5, §6, §7.3): where a dominant build, a feel-bad loop or a snowballing player will appear in PvP, whether the Gold amounts and box prices work, and how to fix it.
4. Multiplayer (§8, §7.5): the netcode plan, lobbies, the shared Armoury phase, Ghosts, Rivals, Gift, Wager and the Crown Bout. What will make friends keep playing, and what will make someone quit?
5. Scope (§13, §14): which milestone you think is underestimated, and what you would cut first if time runs short.
6. Answers or recommendations for the open questions in §19.
7. Anything you would plan differently in the tech (§12), especially the deterministic simulation and data formats.

Be specific and critical; no praise needed. Do not edit PLAN.md or any other file.
```

---

## G1 — Content schemas and the v1 item database (start now)

```
Read docs/PLAN.md, especially §4 (warriors), §5 (buildcrafting: slots, weapon classes, abilities, stats, tags, sets), §6.1 (rarities), §13 (v1 counts) and §15 (power budget).

Make the data for every v1 item. Data only: no game code.

Create:
- content/schema/*.schema.json: a JSON Schema (draft 2020-12) for each content type: warrior, weapon, offhand, armour, ability, relic, set, tag list. Every item has: id (snake_case, unique across all content), name, culture, rarity, tags (1 to 3 from §5.5), description (one sentence, plain English, says exactly what it does with numbers), flavour (one short historical-flavour line), power_cost (number, §15).
  - weapon: class (one of the 6 in §5.2), hands, stat modifiers, affixes, optional move_mutation (text description for now; Claude will wire it to move data later).
  - armour: slot (helmet/body/legs), zone armour values, weight, affixes.
  - ability: allowed slots (neutral/side/up/down), effect parts from §5.3 with parameters, cooldown_s, and "recovery": true for any ability allowed in the up slot.
  - relic: effect described as trigger (on_hit, on_hurt, on_ko, on_parry, on_land, on_ledge, on_taunt, passive) + condition + effect with numbers.
  - set: culture, bonuses at 2/3/4 pieces.
- content/warriors/, content/weapons/, content/offhands/, content/armour/, content/abilities/, content/relics/, content/sets/: one JSON file per item, matching the schemas.
- Counts from §13: 5 warriors, 24 weapons (6 classes x 4), 8 off-hands, 40 armour, 32 abilities, 40 relics, 5 sets.
- tools/check_content.py: a checker using only the Python standard library (no jsonschema package). It must check: required fields and types, enums (rarity, tags, slots, classes, cultures, triggers), ids unique, every reference resolves, every up-slot ability has recovery true, every item's power_cost is within ±10 % of its rarity's budget (§15), and print the counts per type and rarity. Exit code 1 on any error.

Design rules:
- Spread rarities sensibly: most items Common/Rare, about 15 Legendary and 5 Mythic in total.
- Each of the 5 example builds in §5.6 must be buildable from your items; list the item ids for each build in your hand-off note.
- Cultures: roman, japanese, norse, medieval_european, greek for v1. Names must be original or generic-historical (no real named people, no names from existing games).
- Numbers must make sense against §3.4 and §5.4 (for example Power is a % bonus, zone armour caps at 40).

Run: python tools/check_content.py  (must pass with 0 errors)
Then write docs/handoff/G1.md (what you made, the build lists, anything in the plan you had to guess).
Only create files under content/ and tools/check_content.py and docs/handoff/.
```

---

## G2 — Camp events, quick chat and lore (start now)

```
Read docs/PLAN.md §0 (pillars and priorities: PvP first), §4, §6 (Gold, loot boxes, inventory), §7.4 (Camp offers), §8.4 (the social layer) and §1 (originality rules).

Write, as JSON under content/events/ and content/chat/ (create the folders), plus a short schema for each in content/schema/:

1. 12 camp events (§7.4 "Event"). Each: id, title, a 2-3 sentence scene with a historical flavour, 2 or 3 choices. Every choice has a clear cost and reward in game terms (Gold, Shards, a free box of a named tier and kind, a cursed relic, a Gold bet against another player), written so the player knows exactly what they get. At least 4 events must involve the other players (PvP drama: a bribe, a bounty on the leader, a duel challenge, a shared gamble). At least 3 should be real risks.
2. Quick chat (§8.4): 24 preset phrases for online play (greetings, taunts, "nice hit", "the leader is getting away", "truce?" and so on), friendly-competitive in tone, plus 1 culture-flavoured taunt line for each of the 5 warriors.
3. A one-paragraph intro blurb for each of the 5 warriors and each of the 5 cultures, for menus.

Rules: original names only, no real named people, no names or characters from existing games. Plain language. Nothing insulting or hateful in quick chat.
Write docs/handoff/G2.md when done. Only create files in content/events/, content/chat/, content/schema/ (new files only) and docs/handoff/.
```

---

## G3 — Gold, loot boxes and inventory logic (after M0)

```
Read docs/PLAN.md §6 (the loop, loot boxes, pity, inventory, Shards), §5.7 (stars) and §7.3 (Gold). The Godot 4 project already exists with the GUT test addon in addons/gut and a seeded RNG class in core/rng.gd (use it; never randf()/randi()).

Write, as pure logic with no scenes or UI:
- run/wallet.gd (class_name Wallet): Gold and Shards; spend() fails cleanly when the player can't afford it (never negative).
- run/inventory.gd (class_name Inventory): 24-slot bag plus equipped items (equipped don't count); add() merges duplicates into stars (max ★3; a ★3 duplicate becomes Shards per §6.5); sell() for Gold and salvage() for Shards (§6.5 values); lock/unlock (locked items can't be sold or salvaged); full-bag rule (buying is refused until space is made); two saved loadouts; filters by slot, tag, culture, rarity.
- run/box_shop.gd (class_name BoxShop): the 4 tiers (prices, item counts, odds, Royal Reliquary from Act II with one guaranteed Epic+) x the kinds (Armoury, Smithy, Scroll Case, Reliquary, Mystery at −15 %, 2 rotating Culture boxes at +20 % chosen by the seeded RNG each Armoury phase), all from §6.3. buy_and_open(player, tier, kind, rng) -> Array of items, which takes the Gold and puts the items in the inventory. The x1.5 lean toward owned tags, with 1 item in 3 ignoring it. Pity across all boxes per player (§6.4). Underdog free upgrade (§6.4). Banish (an item never drops again for that player) and Shrine targeted item (§6.6).
- Items come from content/content_db.gd if it exists; otherwise accept an Array of item Dictionaries in the constructor so tests can pass fake items.

Tests in tests/run/ (GUT):
- Same seed + same purchases = identical items.
- 100,000 War Chest items with pity off: each rarity's share within ±1 percentage point of §6.3.
- Pity counts Gold spent, not items (§6.4): 400 Gold with no Epic+ forces Epic+; 1,200 Gold with no Legendary forces Legendary.
- Gold never goes negative; full bag refuses purchase; stars merge and ★3 overflow becomes Shards; locked items can't be sold; banish works; Royal Reliquary locked in Act I; Culture box only drops that culture.
Run headless: godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/run -gexit
All must pass. Only touch run/wallet.gd, run/inventory.gd, run/box_shop.gd, tests/run/test_wallet.gd, tests/run/test_inventory.gd, tests/run/test_box_shop.gd and docs/handoff/G3.md.
```

---

## G4 — Stats, modifiers and event hooks (after M0)

```
Read docs/PLAN.md §5.4 (stats), §5.5 (tags and sets), §3.4 (damage formula) and §12.3/§12.4. The Godot 4 project exists with GUT.

Write, as pure logic:
- build/stats.gd (class_name StatBlock): base values per §5.4; add/remove modifiers by source id (flat, percent-add, multiply), recalculated deterministically in a fixed order; caps (Armour 40 per zone, Attack speed 25 %, Power cap 100 %). Weight class label Light/Medium/Heavy/Juggernaut.
- build/loadout.gd (class_name Loadout): the slots in §5.1 (weapon, offhand, helmet, body, legs, 4 abilities, up to 6 relics); equipping enforces two-handed weapons blocking the off-hand and up-slot abilities needing recovery; it produces a StatBlock from the warrior base + all items + set bonuses (count items per culture, §5.5).
- build/events.gd (class_name CombatEvents): a deterministic hook bus with on_hit, on_hurt, on_ko, on_parry, on_land, on_ledge, on_taunt, on_match_start, on_life_lost. Relics register handlers in a fixed, stable order (by slot, then id). Handlers receive a context Dictionary and may modify it (for example damage). No signals with unordered connections.
Tests in tests/build/ covering: modifier order and caps, removing a source restores the previous stats, set bonuses at 2/3/4, two-handed rule, recovery rule, hook order is stable.
Run: godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/build -gexit (all pass).
Only touch build/, tests/build/ and docs/handoff/G4.md.
```

---

## G5 — Run logic (after G3 and G4)

```
Read docs/PLAN.md §7 (the run), §6.2 (the Armoury phase) and §8 (Warband Run, Rivals, Gift). Wallet, Inventory and BoxShop (run/) and stats (build/) exist.

Write run/run_state.gd (class_name RunState) and run/camp.gd as pure logic:
- Run lengths: Full (3 Acts) and Short (2 Acts), each Act = 3 rounds + a Crown Bout (§7.5), then the Grand Final. The run starts with an Armoury phase and 100 Gold.
- Gold by placement, KO bounties, the Shutdown bounty (grows with the leader's streak), Rival bounty (§7.3, §8.4); Crown Bout rules (most round wins in the Act wears the Crown, +40 Gold per KO on the wearer, the Crown passes on KO, the holder at the end earns a Laurel: +1 Life in the Grand Final, no stacking; others +80 Gold); Favour in Solo Run only (start 3, −1 for 4th, Healer's Tent +1, 0 ends the run).
- Camp offers inside each Armoury phase (pick 1 of 2 from Forge, Black Market, Shrine, Event, plus Healer's Tent in Solo Run; seeded).
- Warband Run: up to 4 human players, each with their own RunState inside one shared WarbandRun; 2 rounds + Crown Bout per Act. Nobody is knocked out. Rivals (most KOs on you). Gift once per Act (an item or up to 100 Gold). Every Armoury action is a logged message applied in order (§8.3), so the run can be rebuilt from seed + log. The Grand Final winner wins the run.
- record_round_result(placements, kos) is the only way round results come in.
- to_dict() / from_dict() for saving at each Armoury phase and for host migration (§8.2), round-trip exact.
- Seeded: same seed + same choices = same run.
Tests in tests/run/test_run_state.gd: a full 4-player Warband Run with scripted placements reaches the Grand Final; Short Run has 2 Acts and 7 matches; Crown passing, payouts and Laurels; the Shutdown bounty grows with the streak; Rival and Gift rules; Solo Run ends at 0 Favour; rebuilding from seed + action log gives the same run state; save/load round trip mid-run; same seed reproduces offers.
Only touch run/run_state.gd, run/camp.gd, tests/run/test_run_state.gd, docs/handoff/G5.md.
```

---

## G6 — Stage blockouts (after M1)

```
Read docs/PLAN.md §10 (stages) and §2.2 (480 x 270 internal resolution). Claude has defined the stage format in stages/stage_data.gd and built one example stage; copy its structure exactly.

Build blockout scenes (grey boxes, no art) for: the_colosseum_floor, longship_in_the_storm, castle_rooftops_night, siege_of_the_keep, steps_of_the_sun_temple. Each with main platform, thin platforms, ledge markers, blast zones, 4 spawn points, respawn points and camera bounds as in the example. Hazards: add only a marker node and a short text spec in the scene's notes (Claude wires hazards later).
Keep the main platform near 300 px wide. Make each layout play differently, and say how in the hand-off note.
Only touch stages/<stage_id>/ folders and docs/handoff/G6.md.
```

---

## G7 — Lobby, menu and Armoury UI screens (after M5)

```
Read docs/PLAN.md §11 (UI and screens), §6 (Gold, box shop, opening, inventory), §8 (lobby, join screen, social layer, controls). Look at ui/ for the existing match HUD, lobby and theme Claude made; reuse its theme and fonts.

Build these screens as Godot scenes under ui/, all controllable with a gamepad (and keyboard), placeholder art only:
Title, Mode Select, Join screen (up to 4 local players press A to join, pick control layout and colour), Warrior Select, Run Map, Results (placements, Gold earned, highlight replay slot), the **Armoury** (one screen with four tabs: Box Shop choosing tier and kind with prices and pity counter; Opening with the rarity glow before the reveal, longer wait for gold, "Open all"; Inventory and Equip with paper-doll preview area, 24-slot bag, filters, slots, stats, tags, set bonuses, compare view and 2 loadouts; a Camp tab with the 2 offers; plus small live panels showing the other players, a 60 s timer with a Ready button (15 s cap for the last player) and a practice pen once ready), Run Summary, Pause, Quick-chat wheel.
In online play each player sees only their own Armoury; the other players' panels update from the network. Screens read and write only through RunState, Wallet, Inventory, BoxShop (run/) and Loadout (build/loadout.gd); no game rules in UI code.
Add one smoke test per screen in tests/ui/ that loads the scene and checks it builds without errors.
Only touch ui/, tests/ui/ and docs/handoff/G7.md.
```

---

## G8 — Bot AI (after M5)

```
Read docs/PLAN.md §9 (bots), §3 (combat) and core/fighter.gd's public API (Claude documents it at the top of the file). Bots act only by producing an input frame each tick, exactly like a controller: no direct access to fighter state changes.

Bots exist to serve PvP: they fill empty seats, take over a disconnected player's fighter (with that player's build) until they rejoin, and power practice. They also buy loot boxes and equip with the same rules as players (§6.3), guided by their personality.
Write ai/bot.gd and helpers in ai/: utility-scored states (Neutral, Approach, Punish, Defend, Edgeguard, Recover, Juggle), decisions every 4 to 10 frames by difficulty, reaction delays 30/18/10/6 frames (§9), FFA targeting, personalities biased by tag. Bots learn move ranges and startup from the move data files, so new weapons need no AI changes. Use the sim's seeded RNG only.
Tests in tests/ai/: a bot never acts faster than its reaction delay; a bot off-stage below the ledge uses its jump and up special to recover in 95 % of 200 seeded tries on the Colosseum stage; two bots fight a full match to the end without errors.
Only touch ai/, tests/ai/ and docs/handoff/G8.md.
```

---

## G9 — Balance and economy tools (after G1 and G4)

```
Read docs/PLAN.md §15 (balance), §6 and §7.3 (Gold and box prices) and the content files.
0. tools/economy_sim.py (standard library only): simulate 10,000 seeded 4-player Full and Short runs with random placements and simple buying strategies (always cheapest, always save for the best box, mixed). Report Gold earned per player, boxes bought by tier, how many Legendaries the 1st-place and the 4th-place player end with, and the gap between them. Flag if the winner ends with more than 1.6x the 4th player's total item value. Write docs/balance/economy.md.
1. docs/balance/costs.json: the point cost per stat and per effect part used by §15's budget, and tools/check_content.py updated to compute each item's cost from it instead of trusting power_cost (report any item whose stated cost differs by more than 10 %).
2. tools/balance_report.py (standard library only): a markdown report of every item's computed cost vs budget, the strongest 10 and weakest 10 per rarity, and tag coverage (how many items per tag per rarity).
3. Once the headless bot-match mode exists (Claude will add sim/headless_match.gd), a script that runs N seeded bot matches with random builds and writes per-item win rates to docs/balance/winrates.md.
Only touch docs/balance/, tools/ and docs/handoff/G9.md.
```

---

## G10 — Style frames (needs Agent Sprite Forge in Grok)

```
Setup (owner does this once): clone https://github.com/0x0funky/agent-sprite-forge, run python tools/install_skills.py --apply --host grok, and sign in to an image provider (Grok's own image generation, or an API key the owner sets).

Read docs/PLAN.md §1 (originality), §2 (art direction) and §2.4 (which assets use Sprite Forge).
Using the generate2dsprite skill with the pixel finish and one shared palette of at most 48 colours:
1. One master still for each of the 5 warriors (§4.1) in their starting armour, side view, about 40 px tall at 1x, on magenta. Readable silhouette at 1x is the main test.
2. The same Ronin wearing 3 different loot sets (a knight's helm, a Norse body piece, gladiator greaves), to prove mixed armour reads well on one body (§2.1).
3. One background mood frame for the Colosseum stage (§10) at 480 x 270, with 4 placeholder fighters in the 4 player colours to check readability.
Do NOT make animations yet. Do NOT prompt with or reference any existing game, its characters or its art (including Gladihoppers and Smash Bros). Cap spend with --budget-usd 10 (owner can change this).
Save under art/concept/ with the prompts used in art/concept/prompts.md. Write docs/handoff/G10.md with the takes you recommend and why.
```

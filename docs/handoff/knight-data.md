# The Knight: his data in the sim (hand-off)

2026-12-18. Branch `knight-data` (worktree `D:/RelicBrawl-work/worktrees/knight-data`), on origin/master `e7b6859`.
The owner approved the Knight's key poses and asked to "swarm it up". This is the moveset data stream.

## What is built

- `content/moves/longsword.json`: all 16 moves, the grab, the pummel and the four throws, entered from
  `docs/fighters/knight_moveset.md` ("The data" and "Hitboxes"). Id 0 is the edge, 1 the haft, 2 the late hit. The
  smashes' charge frames are the guards (9, 7, 6). The late floor hits of the forward smash and the dash attack are in.
- `content/fighters/knight.json`: weight 118 and the 20 other body values, exactly the doc's line.
- `art/anims/timings.json`, class `longsword`: set to the move file (the old placeholder numbers are gone; a
  `getup_attack` row was added).
- **He is a draft.** `knight.json` has `"draft": true`, and `Sim.fighter_list()` leaves a draft out. So the fighter
  select, the online picks, the HUD and every test that walks the fighter list are as before. `Sim.fighter_def("knight")`
  still reads him, so `Sim.new(..., PackedStringArray(["knight", "ronin"]))` runs his data. With no
  `art/frames/knight/knight.json` the view shows the stand-in (`FramePlayer.STAND_IN`), as it already did for a fighter
  without drawings. **To put him in the game: take the `"draft"` line out.** Three view tests then need his drawings
  (`test_frame_player.gd` twice, `test_hitfit.gd`), and `test_fighter_select.gd` line 60 expects the second tile to be
  the Ronin.
- **One line for Game to add at merge (`core/sim.gd` is held by Wave 2, so it is not in `knight-data.patch`).** In
  `Sim.fighter_list()`, the `if` becomes:
  `if file.ends_with(".json") and not '"draft": true' in FileAccess.get_file_as_string(FIGHTERS_DIR + file):`
  It is in `knight-data-sim-line.patch` beside the main patch. It runs at menu time, not per frame. **Without it the
  Knight is listed and 5 tests fail** (the three view tests above, `test_fighter_select.gd`, and
  `test_the_knight_is_a_draft_that_still_loads`). No other core change, no new Fighter field, no forbidden word. The
  golden replays are untouched and pass.
- Gates: the sweetspot band test (`test_every_sweetspot_can_land`) walks the fighter list, so it does not see a
  draft; it passed for him when he was listed (before the draft mark). `hitfit.py --check` needs his drawings.

## Tests

718 of 718 (709 on master `e7b6859`). New, none edited:

- `test_fighters.gd`: the draft loads but is not listed; his 21 body values; he flies less far from the same hit; his
  jumps are lower; the forward smash's edge hits once and the floor hit only lands when the arc missed; the forward
  smash holds its guard on frame 9; a rollback with him replays exactly.
- `test_content.gd`: `test_the_longsword_meets_the_same_checks` (loads, agrees with timings.json, well formed, inside
  the sword bands, with no exception list).
- `test_fuzz.gd`: `test_the_knight_in_fuzzed_fights` (four random fights with him, every state rule).

`tests/core/fuzz_lib.gd` was corrected in three places. These were gaps in the checker, not Knight bugs: with only the
Gladiator and the Ronin, 7 of 40 extra seeds tripped them.

- The fall-speed and the TURN, RUN_TURN and SKID limits read the shared tuning; they now read each fighter's own.
- A directional air dodge's pull may point down at 1680: allowed, as it already was sideways.
- A grab's catch moves the victim to 16 px in front of the grabber in one step (up to about 20 px): no longer counted
  as a "jump in place".

## One departure from the doc

- **jab3's hitlag is 150, not 100.** The doc says 100 everywhere, and also that every move sits in the bands; jab3's
  band is 150 to 220.

Values the doc does not give, chosen here: the jab links (`next_from` 10, `next_from_whiff` 16: the same gap after
the hit as the Gladiator's), the pummel's hitlag (210, as the others), the tags (edge = sweetspot, smash hafts =
sourspot), the down air's edge on frame 16 (17 %, launch 60, 30/70: the doc gives the meteor for frames 17 and 18
only), `iasa_hit` read as the field's value (ftilt 36, dash 44, fsmash 60, usmash 56, dsmash 58).

## What the first measurements say (the doc's numbers, unchanged)

`python tools/art/fighter_check/check.py knight gladiator --matches 0` ends with `CHECK FAILED 51` (19 checks fail on
his side). The file, reach, on-hit and on-shield parts are fine. Nothing below was tuned: balance is the designer's
and the owner's call, and he cannot be picked yet.

**1. He KOs far earlier than the design's targets.** Centre stage, against the Gladiator (against the Ronin: 2 to 6 %
sooner).

| Move | Measured KO % | Target | A growth (kbg) that gives the target, by the knockback formula |
|---|---|---|---|
| Forward smash, edge | 29 | 90 | 85 to about 43 |
| Forward smash, haft | 87 | 130 | 60 to about 44 |
| Forward tilt, edge | 84 | 150 | 80 to about 50 |
| Up smash, edge | 54 | 105 | 100 to about 63: under the band's 75. With the band's lowest (kbg 75, bkb 30) about 92 % |
| Down smash, front / back | 47 / 35 | 120 / 110 | 90 and 95 to about 46: under the band's 50 |
| Back air, edge | 67 | 115 | 90 to about 60 |
| Dash attack, haft | 148 | 190 | |

The kbg column is my estimate from `core/combat.gd`'s formula and the measured KO line, not a measurement. The doc's
rule of thumb ("10 % less kbg moves a KO about 10 % later") is wrong by a wide margin at these damages.

**2. The jab chain breaks (13 of 36 cases).** Held Attack gives jab1, jab3. Cause: jab1's haft launches at 180, so a
fighter touching him is pulled through to his back, where jab2 does not reach. On the Ronin the 180 is on the far tip.
At 120 % and up the edge also pushes past jab2's 28 px. Earlier links (7, 8, 9) do not help. One-value fixes to try:
the haft's angle 361, and jab2's edge 6 px further out.

**3. Short-hop forward air and back air miss a standing fighter** (0 or 1 frames; the rule wants 2). His short hop is
25.7 px against 34.0, and both arcs pass over a standing head. Wants lower arc ends, or the hitboxes fitted to the
drawings.

**4. The edge never lands first on a standing fighter for the dash attack.** The haft is out on the same frame and
nearer, so it always touches first: he gets 10.5 %, never 15 %.

**5. His full hop is 87 % of the others', not "about 77 %".** Short hop 76 %, double jump 79 %: as designed. The hold
part of a full hop has no gravity, so the doc's scaling overshoots; `full_hop_boost` about 1830 (now 2392) gives 77 %.
The doc calls these starting values to trim; I left them.

## Not done, not checked

- No CPU matches (`--matches`): the numbers above should be settled first, and the game's CPU only attacks from 34 px.
- No drawings, no rig, no `HEADS` entry in `view/hud.gd`, no title-screen entry: all wait on the art.
- The stage check for his lower jumps (platform heights, ledges: `multi_fighter_proposal.md`) was not run.
- Not played by hand.

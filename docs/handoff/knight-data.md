# The Knight: his data in the sim (hand-off)

2026-12-18. Branch `knight-data` (worktree `D:/RelicBrawl-work/worktrees/knight-data`), on origin/master `9f58725`. The data itself is on master since `36a6e7c`; the tuning below is one commit on top.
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
- `core/` change: the draft check in `Sim.fighter_list()` (Game added it at the merge, `36a6e7c`; it runs at menu
  time, not per frame). No other core change, no new Fighter field, no forbidden word. The golden replays have no
  Knight in them and pass.
- Gates: the sweetspot band test (`test_every_sweetspot_can_land`) walks the fighter list, so it does not see a
  draft; it passed for him when he was listed (before the draft mark). `hitfit.py --check` needs his drawings.

## Tests

765 of 765 with the tuning (764 on master `9f58725`). New, none edited:

- `test_fighters.gd`: the draft loads but is not listed; his 21 body values; he flies less far from the same hit; his
  jumps are lower; his jabs are three slashes that link from any range for 2.5, 2.5 and 4 %; the forward smash's edge hits once and the floor hit only lands when the arc missed; the forward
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

## Tuned to the doc's targets (2026-12-18, on the supervisor's call for the owner)

`python tools/art/fighter_check/check.py knight gladiator --matches 0` ends **`CHECK OK`**. As first entered (the
doc's numbers to the letter) it ended `CHECK FAILED 51`: forward smash edge KO at 29 % against a target of 90, the jab
chain dropping jab2, short-hop forward and back air missing a standing fighter.

Every value that now differs from the doc's text is in one table at the end of `docs/fighters/knight_moveset.md`
("Tuning pass 1"), each with the doc line it answers and the measured result. In short:

| Move | Target KO % (edge / haft) | Measured |
|---|---|---|
| Forward smash | 90 / 130 | 91 / 130 |
| Up smash | 105 / 140 | 106 / 142 |
| Down smash, front / back | 120 / 110 | 121 / 109 |
| Back air | 115 / 160 | 115 / 161 |
| Forward air | 140 | 139 |
| Forward tilt | 150 | 152 |
| Dash attack | 140 / 190 | 139 / 191 |

- Knockback growth on the edge hits (the doc's first knob) did most of it; three moves also lost base knockback
  because the bands stop the growth.
- The jab chain lands in 36 of 36 cases.
- **The jabs are a sword-jab string after Ike's** (the owner: "His jabs should be slashes"; details by the supervisor).
  Blade hitboxes along each slash, poses as the art audit's A3 to A5. Against the first pommel-and-hilt jabs:
  no frame changed (start on 6, same endings); reach 47 / 55 / 77 px (26 / 42 / 72); damage 2.5 / 2.5 / 4 (the
  finisher was 7); jab1's launch 15/10 (25/20) and `iasa_hit` 14 (20); the step moved from jab2 to jab3. The doc's
  "up close the haft is weak" is now "long but slow-ish jab: trades reach for damage".
  **Limit found:** at 51 px jab1 punished the Gladiator's down smash on hit at 0 %, so it stops at 47.
  `docs/fighters/knight_prompts.md` has the three new jab entries.
- Short-hop forward and back air touch a standing fighter: their haft boxes sit 16 and 10 px lower.
- The dash attack's haft comes out a frame after the edge, so the 15 % edge can land first.
- On hit he is free sooner (`iasa_hit`), so no ground move is punished on hit. A miss is as slow as written.
- Full hop is 77 % of the others' (`full_hop_boost` 2392 to 1830).
- jab3's hitlag is 150, not 100: its band starts at 150.

`check.py knight ronin` ends `CHECK FAILED 4`, all four on the Ronin's side and there without the Knight: three band
marks in `katana.json` and the Ronin's short-hop forward air at 40 px (`check.py ronin gladiator` fails it too).

**Left open for the designer (also in the doc's new section):**

- The up smash edge lost 2 % of damage (19.5 to 17.5). The doc says "damage stays" and also sets the 105 % target;
  inside the bands both could not hold. The target was kept.
- The on-hit endings are much earlier than the doc's (down smash 58 to 34, up smash 56 to 42).
- Values the doc does not give, chosen here: the jab links (`next_from` 10, `next_from_whiff` 16, the Gladiator's
  gap), the pummel's hitlag (210, as the others), the tags (edge = sweetspot, smash hafts = sourspot), the down air's
  edge on frame 16 (17 %, launch 60, 30/70; the doc gives the meteor for frames 17 and 18 only).
- His hitboxes are provisional: `hitfit` moves them onto the drawn blade, and the KO and short-hop numbers above
  must be measured again after that.

## Not done, not checked

- No CPU matches (`--matches`), so "near even against both" is not measured.
- No drawings, no rig, no `HEADS` entry in `view/hud.gd`, no title-screen entry: all wait on the art.
- The stage check for his lower jumps (platform heights, ledges: `multi_fighter_proposal.md`) was not run.
- Not played by hand.

# Proposal: loading a second fighter (for the Game session)

From the Ronin pipeline session. core/ and view/ are yours; this says what the Ronin needs from them and what
already exists on my side. Nothing here is urgent: the Ronin's art is still at the sample stage.

## What exists (mine, not wired into the game)

| File | What it is |
|---|---|
| `content/fighters/gladiator.json`, `content/fighters/ronin.json` | One file per fighter: `name`, `moves` (the move file's name in content/moves), `frames` (his manifest), `tuning` (overrides of content/tuning.json; `{}` for the Gladiator). A proposed format: change it as you like and tell me |
| `content/moves/katana.json` | His 15 normals + getup attack, same format as short_sword.json. Loads with `Moves.from_file` and no errors |
| `art/anims/timings.json`, class `katana` | His lengths and hit frames (the art's source). The class was there with placeholder values; all 16 entries are now his. I once changed short_sword's jab1 and jab2 hit frames there by mistake and put them back at once; you checked the diff on 2026-12-09 and short_sword is as it was |
| `tools/art/fighter_check/` | `python tools/art/fighter_check/check.py ronin gladiator --matches 40`: both fighters through the real rules in a scratch copy. Report: `docs/fighters/ronin_check.md` |
| `art/frames/ronin/ronin.json` (later) | Same format and the same animation names as gladiator.json, so the view needs no new cases |

## What I need from core/

1. **Each fighter reads his own moves and tuning.** `Fighter` already holds `_t` and `_moves`; `core/sim.gd`
   still reads the shared ones in three places. My check tool patches exactly these in its scratch copy
   (`tools/art/fighter_check/check.py`, PATCHES):
   - `var mv: Moves.Move = moves.get_move(f.move)` → `f._moves.get_move(f.move)` (two places)
   - `Combat.rage(r.a_percent), tuning)` → `Combat.rage(r.a_percent), target._t)` (the victim's weight)
   With those three, 80 CPU matches and every check ran clean. There may be more shared reads that only matter
   with different values (a grep for `tuning.` and `moves.` in sim.gd is worth it).
2. **A way to say who is who**: for example `Sim.new(..., fighters: Array[String])`, loading
   `content/fighters/<name>.json`, then `Moves.from_file("res://content/moves/<moves>.json")` and
   `Tuning.from_file()` plus `set_value` for each override. That is what `check.gd` `_def()` does today.
   The names belong in whatever a replay or a net match uses to start a sim.
3. **The Ronin's overrides**: `weight 90, walk_speed 750, dash_speed 1205, run_speed 1125, air_speed 589`.
   All are inside content/tuning.json's min and max. F5 (reload tuning) should apply them again on top.

## What I need from view/

4. `view/main.gd` `const WARRIOR := "gladiator"` → the player's fighter name; `FramePlayer.new(name)` then
   loads `art/frames/<name>/<name>.json`. His walk and run cycles carry their own `ground` values
   (5.859 and 8.789 art px a frame: his full walk and run speeds), so the playback-speed rule works unchanged.
5. A way to pick him (character select, or a key in the debug menu until then).

## Tests (yours: I do not edit tests)

6. `tests/core/test_content.gd` checks short_sword only. For a second fighter the same checks could loop over
   content/fighters. One constant is the Gladiator's: the punish window `K`. A general form that gives the
   same numbers for him: in the air `K = air_from + 1`; on the ground
   `K = jab_from + 1 + (max(gap - jab_reach, 0) + 3) / 4`, with `jab_from` = the defender's jab1 first hit
   frame (Gladiator 4), `jab_reach` = jab1's far edge + 5 px (36), `air_from` = his fastest aerial's first hit
   frame (5). `check.gd` uses exactly this for both fighters, and the Ronin's file passes against the Gladiator.

## Nice to have

7. `view/bot.gd` attacks from 34 px or nearer (the Gladiator's reach). With the Ronin it never uses his tip
   range (44 to 58 px for the forward tilt). If the CPU took its range from the fighter's move data, the
   Ronin's CPU would play like a Ronin. My check has a small "spaced" variant to compare.

## When

I will tell you when `art/frames/ronin/` and its manifest exist and the hitboxes are snapped to the drawings.
Until then nothing of mine is loaded by the game, and the test count is unchanged (326).

## Added 2026-12-10: the Ronin's frames are ready

`art/frames/ronin/ronin.json` and 48 strips exist, in the Gladiator's manifest format. Two things differ and are
stated in the manifest itself: `"cell": [256, 160]` and `"anchor": [112, 144]` (the Gladiator: 192 x 160, anchor
96, 144). `view/frame_player.gd` already reads both from the manifest, so nothing in the view should assume 192.
His move file is `content/moves/katana.json`; `content/moves/_template.json` is a template and is not a fighter.

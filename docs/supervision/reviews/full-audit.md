# Full audit: the whole game

2026-12-09. Code as of master `75c40e1`. Fixes are on the branch `audit-fixes` (worktree `C:\Users\netac\RelicBrawl-audit`), 33 commits, rebased onto master `1b5f66d` (the `controls` merge) at Game's request, not pushed and not merged. Nothing in the main checkout was edited.

The owner's words: "start a full fable max audit the whole game for bugs and possible improvments any fixes you find do them you dont need permision".

## Result

| | Count |
|---|---|
| Findings (84 from the reviewers, 8 of my own) | 92 |
| Fixed on `audit-fixes`, in whole or in the part named (30 fix commits) | 49 |
| The owner's decision (changes how the game feels, or costs money) | 9, and the rest of 3 fixed ones |
| For Game (files in flight: the menu, the controls, the lobby, `view/main.gd`, `view/hud.gd`) | 18 |
| For the art owner (ronin-pipeline) | 4 |
| Left open, low or improvement | 12 |

Of the fixed ones 3 were rated high and 18 medium; the rest are low or improvements.

Suite: 412 of 412 on `audit-fixes` after the rebase onto master `1b5f66d` (366 there; 46 new tests, no existing test edited or deleted). Before the rebase, on master `75c40e1`: 382 of 382. With the `players` branch (`22b227b`) merged on the pre-rebase branch: 422 of 422 after the conflicts below were resolved (see "Merging").

## How it was done

- Ten reviewers, one per area, each in a detached copy of `75c40e1`: combat, defence (shield, dodges, getups), movement and ledges, data and docs, the web build and the rooms Worker, the online layer, the view and menus, the drawings, the CPU, and a fuzz reviewer (random fights with 70 state rules checked every frame, rollback and mirror runs: about 1.5 million fighter-frames).
- Every finding rated medium or above, and several low ones, went to a second agent whose task was to refute it. It re-ran the probe, read the contract, tried the fix and wrote the failing test. In the second run 14 findings were checked this way: 11 confirmed, 3 confirmed in part (scope or severity corrected), none refuted. The first run's were checked the same way before their fixes.
- Each fix: the failing test first, then the smallest change, then the whole suite. One fix per commit.
- The fixed web build was played in real browsers against a local copy of the fixed rooms Worker (`tools/net/two_tab_test.mjs`): 2, 3 and 4 players, and 4 with one tab closed.
- The reviewers' probes and raw reports are kept outside the repo, in the supervisor's shared notes folder under `full-audit-probes/`.

## Fixed

Severity is the checker's where there was one. "Seen" is what a probe or test showed on `75c40e1`.

### Online play and the web build

| Id | Severity | What was wrong | Seen | Commit |
|---|---|---|---|---|
| WEB-1 | high | A player who came in by a `?join=` or `?host=1` link could never reach the menu: leaving joined the same room again | Enter after "No room with that code" joined again, for ever | `82fe75c` |
| DATA-1 | high | A slider moved in the F4 panel in a local fight went into the next online match; the same-build check cannot see it | Desync at frame 30 | `d31d6fb` |
| WEB-2 (parts 1, 2) | high | The rooms Worker paid for a TURN login before it checked the hello, once per message, and a hung TURN call held every hello | Mock run of `index.js`: a refused guest cost one TURN API call | `459e130` |
| own C | medium | A rematch could start on a win that was only predicted and then rolled back | Read of `Rollback.decided()`; test added | `b892cca` |
| own D | medium | The victory animation's clock was not reset after a predicted win was rolled back | Test added | `d16bc19` |
| own E, WEB-8 | medium | A room socket that closed after the seat was given was never noticed: the host waited on a dead code; in a match the others dropped a player whose game link was fine | Killing the local Worker left "Room code: …" on screen | `647a7df`, `d63014b` |
| WEB-3 | medium | A guest stayed on "Joining room…" for ever when the host left before the two were connected | Probe | `d63014b` |
| WEB-4 | medium | The desktop build gave a room code although it can never connect | Probe | `d63014b` |
| WEB-5 | medium | The room code from the server was put into JavaScript unchecked (with `?rooms=` a link could run a script on the game's page) | Read; the code is now checked against `^[A-Z0-9]{3,8}$` | `d63014b` |
| WEB-6, DATA-3 | medium | The release recipe built a game whose build id ignored the code, so an old tab and a new one were let into one match | The id file was missing after the documented steps | `d5829ad` |
| NET-1 | medium | With 3 or 4 players, one broken link between two guests ended the match for everyone | Probe, 3 and 4 players: every game "Everyone else left the game" | `5708098` |
| NET-3 (half) | medium | A friend still connecting when the host pressed start read "Waiting for the host to start…" for ever | Probe; he now reads "The match started without you" | `88b622e` |
| own | medium | After the fix to WEB-8 a closed tab was only noticed after 5 s of frozen game; now 1 s when the room also says he left | 4-player browser run | `6143247` |
| WEB-9 | low | A room member could forge the room's own messages (the game read them before looking at `from`); the room relayed any JSON | Mock run | `d63014b`, `459e130` |
| WEB-11 | low | The join timers counted time the page was not running (a link opened in a background tab failed) | Test | `d63014b` |
| WEB-12 | low | Worker: a hello after the host's lock was seated in a running match's room; sockets that never said hello held seats for ever; the text `null` threw | Mock run | `459e130` |
| WEB-13 | low | A freed seat was reused, so the player who was there first could be the one thrown out | Test | `d63014b` |
| WEB-14 | low | The browser test passed when games printed ERROR lines or stopped stepping; the Worker had no test | `two_tab_test.mjs` now fails on both; `net/worker/test/rooms.test.mjs` (`npm test`) | `459e130`, `d5829ad` |
| NET-8, DATA-11, WEB-15 | low | `docs/net/DESIGN.md` and `web-release.md` described a build that no longer exists (TURN, give-up times, a message that does not exist, the id file, the ack's type, the kept states) | Read against the code | `8500718`, `88b622e`, `5708098`, `d5829ad` |
| own | low | A probe folder left in the project went into the web build | Export listing | `a8f0d88` |

### Combat, defence and movement (`core/`)

| Id | Severity | What was wrong | Seen | Commit |
|---|---|---|---|---|
| FUZZ-1, BOT-3 | medium | A fighter hit near the edge slid off it and his launch died in the air: he dropped straight down beside the ledge. In tumble the same spot gave a bounce back at the stage | About 2 % of all hits in random fights; `kb_speed` 435 then 0 | `50395a2` |
| DEFENCE-1 | medium | A Shield press made while the shield was already up was never used up: jumping out of a held shield air-dodged at once | Probe | `6f4933c` |
| MOVE-6, FUZZ-2 | low | Every fighter started facing right: players 2 and 4 had their backs to the middle and their first dash came 2 frames late | P1 at dash speed on frame 2, P2 on frame 4 | `4504fe1` |
| COMBAT-1 | low | A second hit on the victim's last frozen frame ran the launch start twice (DI, the gravity boost) | Probe; new saved field `launched` | `62f2be8` |
| DEFENCE-3 | low | A flick made under the shield lock rolled him the moment Special was let go | Probe | `79934e0` |
| DEFENCE-5 | low | The step a lock ended on read no getup option: one dead frame | Probe | `652a969` |
| MOVE-3 | low | Frames on the respawn platform counted as time in the air: the next ledge grab was intangible up to 48 frames longer | Probe | `da7c7ac` |
| MOVE-4 | low | `boost_frames` at the panel's lowest value, 0, turned every full hop into a short hop | Probe; the lowest value is now 1 (shipped value 4 unchanged) | `abe38c3` |
| MOVE-7 | low | A raw input frame with stick byte 0 read as −128, one past the −127 every rule divides by | Run speed 950 where 943 is the top; same on both peers, no desync | `60bec2c` |
| FUZZ-4, COMBAT-4, DATA-4, DEFENCE-6 | improvement | No test checked state rules in random fights or saved and re-ran the ledge, lying, lock or shield-break states | `tests/core/test_fuzz.gd`, 5 s: two seeded matches, one rollback pass, one mirror run | `0e17482` |

### The CPU, the drawings, the screens, the docs

| Id | Severity | What was wrong | Seen | Commit |
|---|---|---|---|---|
| BOT-1 | medium | The CPU dropped its shield the frame after raising it, so it blocked nothing and was hit in the drop | 0 blocks; 3 to 19 % taken per attack it "shielded" | `9718393` |
| BOT-2 | medium | In the air the CPU chased a target off the stage and started aerials while drifting out: it lost Lives without being hit | Probe matches | `7565eaf` |
| VIEW-2 | medium | A click on a stage tile also pressed the F4 panel left open under the stage select | One click: `fast_fall` 1440 to 3364; the next fight ran with it | `2931747` |
| BOT-8 (confirmed in part) | low | The permanent CPU tests could see none of the CPU bugs: the only whole-match test asserts "a winner within 3 minutes" | Eight CPU tests added with the fixes here | `9718393`, `7565eaf`, `7fc0b67` |
| BOT-4, BOT-5 | improvement | The CPU swung at fighters on the respawn platform and through their invincible frames, and threw jabs and side smashes over a lying fighter | 3 of 50 swings at a lying fighter hit. Not put to a second checker; three tests added | `7fc0b67` |
| ANIM-1 | low | The winner's drawing kept the frozen fight state: not drawn at all if he was respawning, half see-through, trembling, or under his shield bubble, for the whole win screen | 5 of 5 probe cases | `5462fe7` |
| ANIM-2 (part) | low | A stale roll or spot dodge held its last, recovered-looking drawing for up to 17 frames while he still could not act | Held 0, 4, 4, 6, 7, 9 frames over six rolls. The air dodge is left: see the owner's list | `da49484` |
| DATA-5, DATA-9, DATA-10 | low | The tweak guide and the contract gave numbers from before the owner's late changes; the jab combo test stopped at 35 px though the jab reaches 37 | Script against the data files; a new test finds the reach itself | `1f71b86` |

## The owner's decisions

Each of these changes how the game feels, or costs money, so nothing was changed. The evidence is here so the choice can be made.

| Id | What happens now | Options |
|---|---|---|
| MOVE-5 (confirmed in part) | A ledge trump usually costs a Life. The trumped fighter falls 70 px in his 28 frames without control and comes out 28 px above the bottom line. He lives only with a Jump toward the stage inside a window of about 14 frames. The code matches the contract; the contract has no vertical rule for the trump (research 06 marks it unsure) | No gravity while TRUMPED: he comes out at hang height, and a fighter who presses nothing dies about 36 frames after he is free, not 9. One line in `core/fighter_physics.gd` |
| MOVE-2 (confirmed) | The Jump press that takes a fighter off the respawn platform is also his air jump one frame later: he has no double jump until he lands. An Attack press gives a neutral air, a Shield press spends his air dodge | (a) the press only drops him; (b) a free jump off the platform, the air jump kept. Only (b) gives Ultimate's outcome |
| DEFENCE-2 | A direction held from before he was free keeps its dodge flick: on a keyboard, crouch then Shield is always a spot dodge, walk then Shield a roll. It is the contract's rule and a test pins it | Keep the flick only while Shield is held too. One line in `core/fighter_input.gd` |
| DEFENCE-4 | A launch that reaches the floor or the stage's side on its first two frames does not bounce: a meteor on a fighter just above the floor lays him flat at once | Let frames 1 and 2 bounce like later ones (`BOUNCE_FROM`). Contract text and a pinned test change |
| COMBAT-2 | A meteor on a fighter in the open frames of the ledge roll knocks him down on the spot with no launch. Once in 108,000 random frames | Treat him as grounded for the hit |
| COMBAT-3 | A shield close to a lying fighter is hit by the getup attack's back strike only; the front strike then passes through it | A new hit for the second strike. A fighter within 9 px in front could then take both |
| FUZZ-3 | A fall that crosses the platform's top inside its last 4 px but ends past the edge does not land: he is moved 6 px out. 6 times in 1.5 million fighter-frames | Land by the crossing point, or accept a 4 px lip |
| ANIM-2 (rest) | An air dodge with a direction lasts 71 to 115 frames on a 52-frame drawing, so its last drawing is held 7 to 18 frames in common cases | Stretching plays the tuck at about half speed. Wants a moving sample first |
| BOT-6 | One repeated move beats the CPU: side tilt whenever it walks into range wins 10 of 10, side smash 8 of 10. It walks into the 35 to 45 px band where none of its ground rules attacks | A reach rule (measured: 10 to 6 and 8 to 1). Makes the CPU harder |
| BOT-7 | CPU against CPU, 27 matches: a match lasts about 98 s (the target is 2 to 4 minutes), the middle KO is at 136 % (target 90 to 130), and 66 of 126 Lives go to the up smash | Tuning, or how often the CPU up-smashes from 90 % |
| WEB-7 (part) | In a normal browser window on a 1080p screen the game is a 960 × 540 picture in a black page until F11; under 960 × 540 the picture is cut off. Whole-number scaling is the plan's choice | Fractional scaling on the web when the window is small |
| WEB-2 (parts 3 to 5) | Anyone on the internet can still ask the rooms Worker for a 4-hour login to the metered TURN relay. Parts 1 and 2 (no cost for a refused hello, one per socket, a 3 s limit) are fixed in code | An allow-list of the game's own pages, a rate limit, a billing alert in the Cloudflare dashboard |

Note on the CPU fixes: BOT-1 makes the CPU harder to hit with a raw smash (the reviewer's "smash it from 50 px" script went from 8 wins in 10 to 1). The dice band in rule 10 (35) is the knob.

## For Game (files in flight; nothing here was edited)

| Id | Severity | What | Where |
|---|---|---|---|
| VIEW-1 (confirmed) | medium | A gamepad cannot pick a line of the first menu: no pad button is `ui_accept`. The `controls` branch already has `Menu.pad_confirm`; check it covers the first menu | `view/menu.gd` |
| NET-3 (other half) | medium | The lobby does not know a friend who has his seat but is still connecting: it offers "Press Enter to start with 2 players". The checker's working copy holds the start and shows "Player N is connecting…": `full-audit-probes/probe_v_net_2/net_game_fixed.gd` (needs a `joining()` on the transport; `players()` should list him as not ready) | `net/net_game.gd`, the lobby panel |
| DATA-2 | medium | The key hint's 10 seconds run out behind the menu and the stage select. Move `_ticks += 1` to the first line of `_after_step()` | `view/main.gd` |
| VIEW-3 | low | F2's pause is never reset: a rematch or a new stage starts frozen, and a pause carried online leaves the hint on for the whole session. `paused = false` in `_confirm()`, the stage pick and `_go_online()` | `view/main.gd` |
| VIEW-4 | low | After leaving online, a pad in seat 3 or 4 has no fighter, and F9 and F6 are back to their defaults (the scene reloads; `InputReader.seats` is static, the rest is not). The `players` branch reads the seats at start: check it | `view/main.gd` |
| VIEW-5 | low | With 3 or 4 fighters the off-screen arrow of a fighter falling beside the ledge is drawn under his own meter. Draw all meters, then all arrows. The pad hint line is 1031 px wide with 4 pads | `view/hud.gd` |
| VIEW-6 | low | The last fight's win banner stays painted behind the menu | `view/main.gd`, `view/hud.gd` |
| VIEW-7 | low | The Join field cuts a pasted invite link to "HTTPS" (5 characters), and a short code gets no message | `view/menu.gd` |
| VIEW-8 | improvement | No way out of a local fight until someone wins. The `controls` branch's pause panel has a Menu line: covered if it merges | `view/main.gd` |
| VIEW-10 | improvement | A key tap that starts and ends inside one drawn frame never reaches the sim (the keyboard is polled once per tick); matters when the frame rate dips | `view/input_reader.gd` |
| VIEW-11 | low | No permanent test reads a real key or pad through `InputReader.read()`. Four ready tests: `full-audit-probes/probe_view/test_view_input_reader.gd` | `tests/view/` |
| WEB-7 (rest) | medium | F11 is not in the hint and does nothing at the menu and the stage select | `view/hud.gd`, `view/main.gd` |
| WEB-10 | low | "Refresh the page" cannot be done with F5 (the game takes the key); Ctrl as keyboard 2's modifier with W or T closes or opens a tab; the key bar lists keys that are off online | `view/main.gd`, the export's page |
| NET-6 | improvement | A match that stands still says only "waiting" in the corner. From 30 frames on: "Waiting for the other players… Esc: leave" | `view/main.gd` |
| own G2, G3, G4 | low | Online, Esc leaves at once with no question; a pad-only player cannot leave after an online win (Back does nothing online); a join code with a symbol or of the wrong length gets "Could not reach the room server" | `view/main.gd`, `view/menu.gd` |
| own G5 | note | The `controls` branch sets `InputReader.tuning = tuning` in `_ready`; online sims now use a fresh Tuning (DATA-1). Inputs are local, so no desync: be aware when merging | `view/main.gd` |
| BOT-9 | low | MVP §9 says the CPU "starts in OFF when a second gamepad is plugged in" and plays "fighter 2 unless the mode is OFF"; the code does neither. The Players screen now decides: update the paragraph to what it does | `docs/MVP.md` §9 |

Two lines of `docs/HOW_TO_TWEAK.md` are wrong but sit in hunks the `controls` branch rewrites, so they were left: line 79 (thin platform advice: no stage has one) and line 10 (no word of Host online and Join).

## For the art owner (ronin-pipeline)

| Id | What |
|---|---|
| ANIM-3 | TEETER and SHIELD_BREAK still show the paper doll: no drawn strip for either |
| ANIM-6 | The ledge climb and ledge roll end with the feet 4 and 7 screen px above the floor; the next frame drops him onto it |
| ANIM-7 | Every sideways attack hits 4 to 19 world px beyond anything drawn (fair: hits to 38 px, drawn to 19). Lengthen the blade's trail; do not shorten the hitboxes. Check: `full-audit-probes/probe_anim/reach.py` |
| ANIM-8 | Two strips are wider than 8192 px (victory 9408, dsmash 8832), past some GPUs' limit, and all 48 strips (127 MB as RGBA8) load at start. Not seen to fail on this PC |

## Left open

| Id | Severity | What | Why not fixed |
|---|---|---|---|
| NET-2 | low | The player in charge vanishing while a drop is being settled can leave two players standing still for ever (7 of 60 probe runs with lost messages; 0 of 60 with clean leaves) | The fix is known (answer a `lost` about a seat the CPU already plays with `bot` again) but the suite's pretend network cannot lose one link's messages, so it could not be tested here (NET-7) |
| NET-4 | low | The input delay is picked before a ping has come back if the host starts within about half a second, and with 3 or 4 players only the host's own pings count | Touches `can_start()`, the lobby's |
| NET-5, ANIM-9 | improvement | Online, a hit or block that happens only in a re-stepped frame gets no spark or shake; at 100 to 166 ms ping a third to a half of shield blocks show as hits on the attacker's screen | About 15 lines in `net/rollback.gd` and `view/main.gd`; the design note declares it a shortcut |
| NET-7 | low | The suite's pretend network cannot break one link, closes a dropped link on one side only, and lets reliable messages overtake each other | 90 lines exist in `full-audit-probes/probe_net/probe_transport.gd` |
| ANIM-4 | low | A ledge jump plays the jump strip twice (14 frames, then again from its start) | `view/main.gd`; not checked by a second agent |
| ANIM-5 | low | DIZZY_END restarts the dizzy loop instead of playing on; RUN starts on the run's second drawing | Same |
| ANIM-10 | low | No test ties the drawn strips to the move file. Three ready tests: `full-audit-probes/probe_anim/test_keep_view_contract.gd` | Would also cover the Ronin the day it lands; left for that work |
| VIEW-9 | improvement | Each cursor move on the stage select reads the stage's layers from disk again (19 to 33 ms) | A cache in `view/stage_view.gd`; not checked by a second agent |
| DATA-7, DATA-8 | low | Two tests assert wall-clock time (a busy PC can turn them red); no test for the build id or for a data file that is not valid JSON | Existing tests are not to be edited; new ones are cheap but were not written |
| DATA-10 (rest) | low | Six KO percentages in MVP §3.2 and §14 are 1 % above what the reviewer measured on `75c40e1` (fsmash 127 not 128, dsmash 65, 139, 62) | Not re-measured after the fixes on this branch, so the text was left |

Not doing: DATA-6 (`test_rng.gd` makes 71,027 of the suite's asserts; it is an existing passing test).

## Things to check by hand

- **Deploy.** The rooms Worker changes take effect only when the Worker is deployed. Nothing was deployed and no live Worker was called. Until then the live room server still has WEB-2's parts 1 and 2 and WEB-12.
- **Idle room socket.** Host a room, wait 10 minutes, join from a second tab. Whether Cloudflare closes an idle room socket could only be tested against the live Worker.
- **A real gamepad** on the menu, once `controls` is in.
- **By eye:** the win screen with a winner who was respawning, and with one who held his shield (`5462fe7`); six rolls in a row (`da49484`); a weak hit on a fighter standing at the edge (`50395a2`).
- **The browser test with 3 or 4 players: run it again on a quiet PC before a release.** On the final build, in order: 2 players passed; then four runs in a row with 3 or 4 players failed (every page slowed, tick 2 ms to 40 ms and ping 20 ms to 130 ms, then each guest dropped everyone as silent; one run hung); then 2 players, 3 players, 4 players with a drop and 4 players all passed, with no change in between. The same inputs run natively through `NetGame` for 2,900 frames with no drop, and the same tests passed earlier in the session on the build before the core fixes. Other sessions' Godot jobs were on the PC (load samples of 76 and 99 %). I take the failures for the test setup (four software-rendered pages on a shared PC), not the game. That is a judgement, not a proof: nothing I changed explains them, and nothing I measured rules a rare real fault out.

## Checked and found sound

- Determinism: the fuzz reviewer's rollback runs (load into a used and a fresh sim, re-step) and mirror runs found no difference; no desync line in any browser run.
- The moves file against MVP §3.2 and §3.3: every row equal.
- The key tables, debug keys, start words and error messages in `HOW_TO_TWEAK.md`.
- The rollback wire format against hostile bytes (the reviewer's probe: no crash, no state change).
- No soft-lock, crash or eaten input in the movement, ledge and respawn code.

## Not checked

- The live site and the live Worker. Real networks, real TURN relaying, phones.
- Sound (the game has almost none yet).
- A real gamepad. Every pad finding is from pushed events.
- The Ronin's art and data, `tools/art/`, `.blend` files.
- The step time in the browser against the rollback budget (only native: 0.17 to 0.35 ms a step for 2 to 4 fighters).

## Merging

- Branch `audit-fixes`, 33 commits, each one fix with its test, rebased onto master `1b5f66d`: a fast-forward. The last commit adds a test that a Smash press on the step a lock ends still gives the getup attack a step later (the `controls` Smash hold next to DEFENCE-5). One conflict in the rebase (`docs/MVP.md`, two jab lines: the `controls` wording with 37 px). The branch as it was on master `75c40e1` is kept as `audit-fixes-before-rebase` (`0784b97`); the commit ids in this file are from before the rebase, the subjects are the same.
- Commit trailers say `Co-Authored-By: Claude Fable 5.2`, as the harness asked (the brief said Opus 5.5).
- `50395a2` (the launch at the stage's corner) and `4504fe1` (the start facing) are the two core commits a player can see. Each stands alone and can be left out.
- A new saved Fighter field, `launched` (`62f2be8`): old and new builds do not match online, as with any sim change. Every export now gets a new build id (`d5829ad`), so they refuse each other cleanly.
- `.import` files show as changed in the worktree (line endings): none is committed.
- With `players` (`22b227b`), after the rebase: two conflicts. `view/main.gd`: keep their comment and this branch's `_go_online(code, link)` signature. `tests/view/test_stages.gd`: their file, then this branch's `_click` helper and click test, with `game.players.fight.emit()` added before `game.picker.chosen.emit("swamp")`. One more line, no conflict but a failing test without it: the same `game.players.fight.emit()` in `test_the_victory_counts_from_the_win_that_stands` (`tests/view/test_game_flow.gd`). The resolved files are in the shared notes folder under `full-audit-merge/`; the combined tree passed 422 of 422 (measured before the rebase).
- `online-rollback` (`f59fa9d`) merges with no conflict.

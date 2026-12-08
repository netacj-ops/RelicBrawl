# Agent prompts and supervision rules

Written by the supervising Claude session on 2026-12-08, after a full read of `docs/PLAN.md`, `docs/MVP.md`, `docs/COMBAT.md`, `docs/ai_assets.md`, the code and a test run (46 of 46 passing). Paste a prompt into a new agent session started in `C:\Users\netac\RelicBrawl`. **P0 goes on top of every other prompt.**

Each prompt names its files, the docs it must read, how it is tested, and what "done" means, so an agent that has not seen any conversation can do the job without guessing.

## P0 — Standing rules (paste on top of every agent prompt)

```text
You are working on Relic Brawl, a 4-player platform fighter with a roguelike loot run, in C:\Users\netac\RelicBrawl (Godot 4.7.2, GDScript with static types, GUT tests). Follow these rules for the whole task.

1. Read first. docs/PLAN.md §0 (pillars), §14 (milestones) and every section your task names. For combat work also read docs/MVP.md and docs/COMBAT.md. Where they differ: MVP.md wins for the MVP, COMBAT.md wins over PLAN §3, and PLAN wins for everything else.
2. Baseline. Before your first edit, run .\run_tests.ps1 and write down the pass count (46 on 2026-12-08). When you finish, the count must be the same or higher. Never edit or delete an existing test to make it pass. The one exception: a test that docs/MVP.md §1.3 names as changed by an Ultimate rule. Change exactly that, as §1.3 says.
3. Stay in your lane. Edit only the files your task lists (MVP.md §11 has the owner of every file). If you need a file outside your list, stop and say which one and why.
4. core/ is deterministic. Integers only: no float, no decimal literal, no Vector2/Vector3/Rect2, no randf/randi, no Input/Time/OS/Engine, no Godot physics. Loop by index. Every Fighter variable is in FIELDS or starts with an underscore (_). The full checklist is MVP.md §13.
5. Money gate. Never start a paid generation job (Higgsfield, Sprite Forge, any API that costs credits) unless the owner approved that exact batch in this chat. Before spending, state the credit cap and the balance. Log every job in docs/ai_assets.md in the same session, not later.
6. Sample gate. Before any batch of more than one warrior or asset set, make one sample, show it moving (a GIF), and wait for the owner's yes. The owner judges fighters by how they move (like Smash and Brawlhalla). Rough looks are fine on test art; stiff motion is not.
7. Big files. The owner decided (2026-12-08): 3D models (.glb) go in plain git. Keep each file under 50 MB (GitHub refuses 100 MB); ask before committing anything bigger or any .blend. Commit code and docs only when asked, with a clear message.
8. Hand-off. Finish by writing docs/handoff/<task-name>.md: what changed (files), the test count before and after, what you checked by hand, what is unfinished, and your questions for the owner. Update the PLAN.md §14 status line only with facts you verified.
9. Disagree in the open. If the plan looks wrong, say so in the hand-off and ask. Never quietly do something else.
```

## P1 — Art agent: realign the 3D batch (send to the "Gladiator Higgsfield 3D sample" session)

```text
Supervisor check-in. Pause before starting any new Higgsfield job and answer these first:

1. Did the owner approve the Gladiator 3D sample (walk, run, jab 1, forward smash, two gear sets; art/previews/model3d/) AND approve moving on to the other warriors? Quote the owner's message and give its time. PLAN.md §2.4 makes that approval the gate before "the other 14".
2. List credits spent per warrior since the sample, and the current balance. My count from art/models/*/assets.json is about 533.5 credits for 11 warriors on top of the 59.5-credit sample.
3. Of those warriors, which are in the v1 launch roster (PLAN §4.1: Gladiator, Ronin, Huscarl, Knight, Hoplite)? The other ten are later unlocks (§4.2).

Then, whatever the answers:
- Add every 3D job since the sample to docs/ai_assets.md now, in the same table format as the "3D sample" section (file, model, job id, credits, prompt in short, result). PLAN §1 requires it.
- Do not commit the .glb files. Tell the owner how big they are in total and ask how to store them (Git LFS, a separate backup folder, or ignore and keep the job ids so they can be downloaded again).

If the owner did NOT approve the batch: stop spending, write what exists to docs/handoff/art-3d.md, and ask the owner to choose between (a) finishing only the five launch warriors, one at a time, each shown moving before the next, and (b) stopping 3D work until the combat MVP plays.

If the owner DID approve it: carry on, but finish the five launch warriors before any later-roster warrior. For each, render rest, walk, run, jab 1 and forward smash GIFs the way art/previews/model3d/ does, and show them before you start the next warrior. Ask the owner for a credit cap for each batch.
```

## P1b — Notes for the MVP build workflow (send to the "Game" session before it runs `tools/agents/mvp_build.js`)

```text
Supervisor review of tools/agents/mvp_build.js (commit 8f86a68). The design is good: test-first, three adversarial reviewers, an integrator, and no commits. Fix these before you run it:

1. One writer for the contract. BASE tells every agent to "correct that passage of docs/MVP.md" when the spec is wrong. Up to 4 agents run in parallel, so they can edit the contract at the same time, and Track D would code against a spec that Track A is changing under it. MVP.md §11 also says nobody edits MVP.md. Change it so that builders only REPORT spec problems (in their return value, quoting the passage), and only the fixer and the integrator may edit MVP.md, listing every edit.
2. Inputs that do not exist yet. BASE points to docs/research/parity/fix/, and says docs/PARITY.md and docs/wave2/ are being written. None of them exists on disk right now. Run the workflow only once the "spec fix" has finished and those paths exist, or remove the references.
3. A source in a temp folder. The Melee decompilation sits in another session's scratchpad (AppData/Local/Temp/claude/s/665945642329/...). A reboot or a cleanup can delete it in the middle of a run. Copy it somewhere durable outside the repository, or drop the reference.
4. The commit swept in other work. Commit 8f86a68 is titled "Add the MVP build workflow script", but it also commits about 30 MB of another session's .glb models and reference images, and it is pushed to origin/master. The .git folder is now 285 MB. From now on, stage only your own files (git add <paths>, never -A or .), and ask the owner how 3D binaries are stored (Git LFS or kept out of git) before any more are pushed.
5. The model. PLAN §14.1 puts the combat core on Fable. The script uses Opus at max effort because Fable is at its limit until 5pm, and the owner allowed that. Note it in the integrator's PLAN §20 line, and offer the owner a Fable re-review of core/ once Fable is available again.
6. Cost. About 11 agents at max effort. Tell the owner the rough size before you start it.
```

## P2 — Track A: the combat core (model: Fable; PLAN §14.1 step 2)

*P2 to P5 are for running the MVP tracks by hand, one agent each. `tools/agents/mvp_build.js` already runs all four as a workflow. Use these only if that workflow is not used, or to redo one track.*

```text
Task: build Track A of docs/MVP.md, the simulation side of the first playable fight.

Read docs/MVP.md in full (it is the contract), then docs/COMBAT.md §3 and §4, then core/fighter.gd, core/sim.gd, core/stage.gd, core/input_frame.gd and tests/core/*.gd.

Your files (MVP §11, Track A): core/fighter.gd, core/sim.gd, core/stage.gd, core/input_frame.gd, and new core/tuning.gd, core/moves.gd, core/fixed.gd and core/combat.gd; tests/core/test_tuning.gd, test_combat_math.gd, test_attacks.gd, test_hits.gd, test_defence.gd, test_match.gd and combat_fixture.gd. You may split fighter.gd into more files in core/ as long as the names in MVP §8 stay the same. Do not touch content/, view/, art/, project.godot or any existing test.

Work in the order of MVP §12.2, and run the full suite after each step:
1. "Contract" step: InputFrame.SMASH, Tuning with the constant swap (the 34 old core tests must pass after this step alone), Moves, Fixed, Combat, the new fields and state names, the new Sim signature, events, hitboxes(), winner(), apply_tuning(). Then test_tuning.gd and test_combat_math.gd pass.
2. "Behaviour" step, in this order: attacks and charge; hits, launch, hitstun and DI; knockdown and getup; shield; dodges; KO reset and winner; the replay and save tests.

The numbers are not yours to choose: use the formulas of MVP §6 and assert the worked examples of §6.8 exactly. If an example does not come out, the code is wrong, not the example. If you are sure the example is wrong, stop and explain why.

Done means: every Track A test of MVP §10 passes; the 46 tests that exist today pass unedited; every line of the MVP §13 determinism checklist is ticked in your hand-off (docs/handoff/track-a.md), with a test or a code line as evidence for each; a 4-fighter step stays under 1 ms.

Also record in the hand-off: MVP §1.3 keeps knockback in thousandths, but PLAN §12.2 asks for 16 fractional bits. Say whether moving to PLAN's format before M3 netcode would need rework, and how much.
```

## P3 — Track B: the move data and tuning file (model: Opus)

```text
Task: build Track B of docs/MVP.md, the data files.

Read docs/MVP.md §3 (formats and the exact numbers), §8.3 and §8.4 (what the loaders check), §10 (Track B tests) and §14 (feel targets marked A). Also read art/anims/timings.json, which must agree with your move file.

Your files: content/moves/short_sword.json, content/tuning.json and tests/core/test_content.gd. Nothing else.

Write both files exactly as MVP §3 gives them: the 15 moves of §3.2 in the format of §3.1, and the 64 entries of §3.3 in table order. Do not tune or "improve" any number. Your job is to transcribe the spec without mistakes, and the tests prove it.

Your tests: everything in the Track B table of MVP §10, plus the automated (A) feel targets of §14 (jab combo at every range, short-hop aerials hit, no ground attack punishable on hit, tilts start combos, a blocked smash can be punished, a held shield breaks under pressure, no free hit on getup).

The loader tests can only run once Track A's "contract" step exists, and the KO-band test only once Track A is finished. If Track A is not there yet, write the tests anyway and list which ones are waiting.

Done means: both files load with no errors; every Track B test that can run passes; docs/handoff/track-b.md lists every value you were unsure how to read in the spec, and the KO % each smash gives.
```

## P4 — Track D: the game view, HUD, effects and CPU (model: Opus)

```text
Task: build Track D of docs/MVP.md, the playable game around the simulation.

Read docs/MVP.md §2 (controls), §8 (the only interface you may use), §8.6 (state to animation), §9 (the CPU) and §11 Track D. Then read view/main.gd, view/input_reader.gd, view/frame_player.gd and view/doll_player.gd.

Your files: view/main.gd, view/main.tscn, view/input_reader.gd, and new view/hud.gd, view/effects.gd and view/bot.gd; tests/view/test_bot.gd. Call DollPlayer.show() and FramePlayer.play() as they are; do not edit them (they are Track C's).

Build the table in MVP §11 Track D: merged input devices and keyboard 2; the start, keys, loop, animation and F1 overlay in main.gd; the shield bubble; the HUD; code-drawn sparks and screen shake; the CPU with its three modes on F6; and the hook for the tuning panel on F4.

Rules: the view may use floats and randf(); core/ may not. The bot changes the game only by sending inputs, and it must give the same input for the same sim state. Never read core internals that are not in MVP §8.

Done means: test_bot.gd passes and the full suite stays green; by hand, you play a match against the CPU from start to "PLAYER 1 WINS" and restart it; F1, F2, F5, F6 and F7 each do what MVP §2.5 says. Take a screenshot of a match with the F1 overlay on and put its path in docs/handoff/track-d.md.
```

## P5 — Track E: the tuning panel and the how-to (model: Opus)

```text
Task: build Track E of docs/MVP.md. This also finishes milestone M1's "live tuning panel".

Read docs/MVP.md §3.3 (the tuning file: groups, labels, units, min and max), §8.4 (the Tuning class) and §11 Track E, which has the panel's whole interface and its check list.

Your files: new view/tuning_panel.gd and new docs/HOW_TO_TWEAK.md. Nothing else.

The panel: class_name TuningPanel, extends CanvasLayer, built in code with no scene file, with bind(), refresh() and the value_changed signal exactly as MVP §11 shows. Every control uses FOCUS_NONE so game keys never move a slider.

HOW_TO_TWEAK.md is for the owner, who does not program. Write in short plain sentences, and include every item listed in MVP §11 Track E (the six recipes too). Explain each number by what the player feels, for example "bkb moves every launch, kbg moves launches at high %".

Done means: you went through the hand check list in §11 and recorded the result of each line in docs/handoff/track-e.md. If Tuning (Track A's step 1) does not exist yet, write against MVP §8.4 and mark the check list as not run yet.
```

## P6 — Docs keeper: make the plan agree with itself (model: Opus)

```text
Task: make docs/PLAN.md agree with itself about the art route, without changing any decision the owner made. Edit only docs/PLAN.md. Do not touch code or art.

The current route (owner, 2026-12-07): fighters are Higgsfield 3D models (one model per gear piece, attached to a bone), rendered in Blender to pixel frames (§2.4, first bullet). Drawn frames are the fallback. The paper doll is a stand-in only.

Fix these stale lines so each says that, or points to §2.4:
- §2.1: still calls the paper doll "the key technical choice".
- §2.2, the "Fighter art" row: says drawn frames.
- §12.4, "Animations": describes drawn frames only. Add one line on the 3D render output, and on where that format will be defined if it does not exist yet.
- §14, the M1 and M9 rows; §14.1, the "Art does not need Fable" paragraph; §16, the pixel artist brief; §18, the "Art takes longest" and "Pixel art shimmers" risk rows.
- §12.6, the Higgsfield row ("2.5 left") and §2.4 ("about 0.5 credits", "trial ending 2026-12-10"): replace with the balance recorded in docs/ai_assets.md, and the date you read it.

Add a row to the §20 change-log table that lists what you changed. Keep the plan's writing style: plain sentences, owner quotes kept word for word. At the end, list any other contradiction you found but did not fix, so the owner can decide.
```

## P7 — Reviewer: check another agent's work before it is accepted (model: Opus, or Fable for netcode or the combat core)

```text
Task: review the work of another agent on Relic Brawl before the owner accepts it. Do not fix anything yourself. Report.

Inputs: the agent's hand-off note (docs/handoff/<task>.md) and the files it lists. Use `git diff` against the last commit to see every change, including files the note does not mention.

Check, and report each item as pass, fail or not checked, with evidence:
1. The full suite (.\run_tests.ps1) passes, and the count is at least the baseline in the note. No existing test was edited (git diff tests/).
2. Every changed file belongs to the task's file list (MVP.md §11, or the brief).
3. For core/ changes: the MVP §13 determinism checklist. Search for float, Vector2, randf, for-in over a Dictionary, sort(), and new Fighter variables missing from FIELDS.
4. The work matches the spec numbers (MVP §3 and §6.8) and does not invent its own.
5. Paid jobs: every one appears in docs/ai_assets.md and stayed within the cap the owner gave.
6. Anything the note says is done but you cannot confirm.

Rank the findings: blocks acceptance, fix soon, or nit. End with one line: accept, accept after fixes, or send back.
```

export const meta = {
  name: 'mvp-combat-build',
  description: 'Build the playable MVP from docs/MVP.md on Opus 5.5 at max effort: combat core (contract, behaviour, 3-lens adversarial review, fixes), data, game view, CPU and tuning panel, then integrate and play-test',
  phases: [
    { title: 'Contract', detail: 'Track A step 1: tuning swap, Moves, Fixed, Combat, new fields, Sim API', model: 'opus' },
    { title: 'Build', detail: 'Track A behaviour (3 steps); data, game view + CPU, tuning panel + guide in parallel', model: 'opus' },
    { title: 'Review', detail: 'three reviewers attack the combat core from different angles; one fixer applies', model: 'opus' },
    { title: 'Integrate', detail: 'everything together: all tests, hitboxes against the art, recorded CPU matches, the owner list', model: 'opus' },
  ],
}

const MODEL = 'opus'   // Fable is at its limit until 5pm; the owner said: "if fable is at limit use opus 5.5 max effort"
const MAX = 'max'

const BASE = `
Project: C:/Users/netac/RelicBrawl, a 4-player 2D platform fighter in Godot 4.7.2 (typed GDScript). Combat follows Smash Ultimate's RULES AND NUMBERS only (never its characters, names, art or stages).
Start every bash command with: cd /c/Users/netac/RelicBrawl   (the shell's directory resets between commands). PowerShell scripts are blocked: use bash.
Godot: G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
  import (needed after adding a file or a class_name):  "$G" --headless --path . --import
  all tests:   "$G" --headless --path . -s res://addons/gut/gut_cmdln.gd
  some tests:  add  -gtest=res://tests/core/test_a.gd,res://tests/core/test_b.gd   or  -gdir=res://tests/core
  record the running game (not headless; it opens a window briefly): "$G" --path . res://view/main.tscn --write-movie "<absolute dir>/f.png" --fixed-fps 60 --quit-after <frames> -- <user args>
Several developers run Godot in this folder at the same time. If a run fails with an import, cache or file-in-use error, import again and retry. A failure in a test you do not own, caused by someone else's work in progress, is not yours to fix: say so in your report.
THE CONTRACT is docs/MVP.md. Read ALL of it before writing anything. Where it gives a name, a number or an order, use exactly that. Its §8 is the only interface between tracks and its §11 says who owns which file: never edit a file outside your own list. If the spec is wrong or contradicts itself, do the smallest correct thing inside your own files and REPORT it in your return value: quote the passage of docs/MVP.md and say what you did. Never edit docs/MVP.md yourself: the contract has one writer at a time, and only the review fixer and the integrator may edit it, listing every edit.
THE OWNER'S STANDING RULE (docs/PLAN.md §3): all combat and gameplay are a direct parallel to Smash Ultimate: its rules, formulas, frame timings, controls and match rules, never its characters, art, names, items or stages. docs/MVP.md has just been corrected to Ultimate; the research behind it, with sources, is in docs/research/parity/*.md (Ultimate: 01_ to 09_; how Melee's engine works inside: melee_*.md), and the list of every change is in docs/research/parity/fix/. When you meet a question the spec does not settle, do what Ultimate does (look it up there, in docs/research/smash_ultimate.md or docs/COMBAT.md), never a simpler stand-in; if Ultimate's behaviour is unknown, choose the closest and say so in your report. For HOW an edge case is handled inside a Smash engine, read docs/research/parity/melee_engine.md and melee_hits.md (Ultimate's numbers win). A second wave (docs/PARITY.md, written after this build) will add grabs and throws, parry, clanking, teching and getup options, ledge and getup attacks, footstools, specials, the match timer, Sudden Death and the camera: build nothing that blocks them, and nothing for them yet.
Also in progress in this folder right now, do not touch: an animation rig rebuild (tools/art/, art/anims/, art/parts/, art/rig.json, view/doll.gd, view/doll_anim.gd, view/doll_player.gd, view/move_viewer.gd, tests/view/test_doll*.gd) and a 3D art trial (tools/art/trial3d/, art/previews/trial3d/), the 3D models of another session (art/models/, art/reference/, tools/art/model3d/, art/previews/model3d/, docs/ai_assets.md, and art/frames/, where that session renders the Gladiator's frames while you build), and docs/supervision/ and other agents' notes in docs/handoff/ (the integrator writes only docs/handoff/mvp-build.md). Folders named probe_* at the project root are temporary reviewer probes: ignore them.
Do not commit, push or publish anything. Do not use outside services. Add no dependencies or addons.
Style: typed GDScript like the existing code (read core/fighter.gd first), small functions, comments only for the why. The owner is not a programmer: error messages and on-screen text in plain English.
`

const RULES = `Hard rules of the simulation (docs/MVP.md §6): integers only in core/ (no float, no sin/cos/sqrt, no randf, no decimal literal), formulas in the order written, every Fighter variable that affects the future is in FIELDS (or starts with _ and never changes during a match), nothing in core/ reads the view, files or the clock during step(). The tests that exist today (tests/core/test_movement.gd, test_rng.gd, test_sim.gd and tests/view/) are never edited and must keep passing with default tuning, except the ones docs/MVP.md §1.3 names as changed by an Ultimate rule: change exactly those, as §1.3 says, and nothing more.`

// ---------------------------------------------------------------- Contract
phase('Contract')
const contract = await agent(`${BASE}
${RULES}
You are Track A, step "contract" (docs/MVP.md §11 Track A, the first step of §12's order). Read core/*.gd and tests/core/*.gd first, then run the whole suite once and note the baseline result line.
Deliver, in this order, running the tests after each step:
1. The input changes of §2 and §8 (the InputFrame bits) and the buffer of §4.5.
2. core/tuning.gd and the swap of fighter.gd's constants to _t.<key> (§3.4, §8.4); Sim.new's new signature; apply_tuning(). The tests that exist today must pass after this step on its own (apart from any §1.3 changes, made exactly as §1.3 says).
3. core/fixed.gd, core/combat.gd (every formula of §6 as pure static functions), core/moves.gd (the loader with every check of §8.3, errors in plain English naming the move and field).
4. The new fields of §7 (in FIELDS, in spawn()), the new State values of §4.2 (appended in that order), every helper §8.1 lists, every Sim member §8.2 lists (events, hitboxes(i), winner() and the rest). Behaviour may be missing where §12 allows, but every name in §8 must exist with its exact signature, so the other tracks (written in parallel from now on) compile against it.
5. tests/core/combat_fixture.gd, tests/core/test_tuning.gd and tests/core/test_combat_math.gd with every test §10 lists for them, all passing.
Return: (a) the exact public API as implemented: every class, signature, enum value, field and constant another track may use; (b) every deviation from the spec and why; (c) the test result line before and after.`, { label: 'A1:contract', phase: 'Contract', model: MODEL, effort: MAX })

// ---------------------------------------------------------------- Build
phase('Build')
const API = `The contract step is done. Its report (the API as implemented): ${String(contract).slice(0, 7000)}`

const A_STEPS = [
  { key: 'A2:attacks-hits', what: `attacks and charge; hits, hitlag, launch, hitstun, DI, SDI and LSI, every hit-maths rule of §6; tumble, knockdown, the lying state and its forced getup (the steps of §12's order that cover them). Tests: every test §10 lists for attacks and hits.
Get these exactly right: frame counting (§4.1); every input rule of §2.3 (ground and air, the smash input windows, the jab combo, short-hop aerials, the right stick); iasa; the smash charge; landing lag and auto-cancel; dash_attack movement; the per-frame order of §4.6 and the hit order of §5 (find all hits, then apply), interpolation between frames, one hit per target per move, the hitbox priority rule; hitlag for both fighters; every formula of §6 (damage multipliers, staling, rage, knockback, launch, its caps and decay) matching §6.8's worked examples to the sub-pixel; DI, SDI and LSI exactly when §6 says; the ground cases; tumble, landing in hitstun, the lying state; the "Other rules" of §4.3.` },
  { key: 'A3:shield-dodges', what: `shield and dodges: every shield, shield-break, dizzy, roll, spot-dodge and air-dodge state of §4.2, with every entry and exit of §2.4, §4.3 and §4.4, dodge staling, and the maths of §6.6 (the steps of §12's order that cover them). Tests: every test §10 lists for them.` },
  { key: 'A4:match-replay', what: `KO reset and winner, events, and the rollback guarantees (the last steps of §12's order). Tests: every test §10 lists for the match and for rollback (the long random replay on every button with 4 fighters, run twice; save and load mid-combo and during every timed state; every field survives save/load after a real fight; the step-time budget). Then tidy: if core/fighter.gd is now hard to hold in one head (roughly over 700 lines), split it into more files in core/ as §11 allows, keeping every name in §8 unchanged, and run everything again.` },
]

const aChain = async () => {
  const out = []
  let prev = ''
  for (const s of A_STEPS) {
    const r = await agent(`${BASE}
${RULES}
${API}
${prev ? 'The step before yours reported: ' + prev.slice(0, 3500) : ''}
You are Track A (docs/MVP.md §11), step "behaviour": ${s.what}
Work test-first: write the tests from §10 (and any extra case you need to pin down a rule), see them fail, implement in core/ until they pass. Then run the WHOLE suite: every earlier test must still pass. Tracks B (data), D (view) and E (tuning panel) are being written in parallel; their tests may fail until you finish; that is expected.
Return: what you implemented (files touched), the test names you added, the full test result line, and every place where you had to interpret the spec (and how).`, { label: s.key, phase: 'Build', model: MODEL, effort: MAX })
    out.push({ step: s.key, report: r })
    prev = String(r)
  }
  return out
}

const trackB = () => agent(`${BASE}
${API}
You are Track B, the data (docs/MVP.md §11 Track B). Files: content/moves/short_sword.json, content/tuning.json, tests/core/test_content.gd.
1. Write both data files exactly as §3 says: the 15 moves with §3.2's numbers in §3.1's format; every entry of §3.3 in table order with every field. Before running Godot, check the moves file against art/anims/timings.json (classes.short_sword: len, active windows = the union of hitbox frames, charge) with a short Python script, and check every tuning default against core/tuning.gd.
2. Write tests/core/test_content.gd with every Track B test of §10. Run it. The loader tests must pass now. The KO band test needs Track A's combat behaviour, built in parallel: report which tests fail and why, and do not weaken them.
Return: the files, the check results, the test result line, and anything in §3 you found wrong.`, { label: 'B:data', phase: 'Build', model: MODEL, effort: MAX })

const trackD = () => agent(`${BASE}
${API}
You are Track D, the game view (docs/MVP.md §11 Track D). Files: view/main.gd, view/main.tscn, view/hud.gd, view/effects.gd, view/bot.gd, view/input_reader.gd, tests/view/test_bot.gd. Track A is writing the combat behaviour and Track E the TuningPanel (view/tuning_panel.gd: class_name TuningPanel, bind(tuning, path), refresh(), signal value_changed(key, value)) at the same time: code only against §8 and §11. Do not write view/tuning_panel.gd yourself; if it does not exist yet when you first run the game, work on the other parts first.
Deliver everything in §11 Track D's table: every device and layout of §2.1 and §2.2 (Ultimate's default gamepad mapping with the right stick, and the keyboard layouts); main.gd's start, keys (§2.5), loop, animation table (§8.6, keeping today's drawn-frames-first, paper-doll-fallback behaviour. The owner decided on 2026-12-08: "yes finish the mvp but use the complete 3d higsfeild ones for it". So the Gladiator players see is the 3D Higgsfield one, which another session renders into art/frames/gladiator/ while you work, and the paper doll is only a fallback for an animation that has no drawn frames yet; F3 toggles. Walk and run, and DASH, which plays run, advance at the rate §8.6 gives so the feet plant at every speed: each game frame a float frame per fighter advances by the ground speed (abs(vx) / 256 * VIEW_SCALE view px) divided by the cycle's ground per animation frame P; it starts at 0 when the cycle begins, carries on from DASH into RUN and wraps at len. For drawn frames P is the anim's "ground" field in art/frames/<warrior>/<warrior>.json, in the frame's own px (the view draws frames 1:1); a drawn cycle without "ground" plays one frame per game frame as today, and you list it. For the paper doll P is Fighter.WALK_SPEED * 2 / 256 for walk and Fighter.RUN_SPEED * 2 / 256 for run (docs/art/animation_guide.md, "Playback speed"). Victory starts at frame 0 when the view switches to it), F1 overlay with hitboxes and hurtboxes, shield bubble; hud.gd; effects.gd; bot.gd (§9); the panel hook.
Add one thing for testing and for the owner: command-line user args after "--" (OS.get_cmdline_user_args()): cpu=1,2 (these players are driven by the CPU in FIGHT mode, player numbers from 1), players=N, lives=N, seed=N, overlay=1 (start with F1 on). So two CPUs can fight while a recording runs. Write them into the top comment of main.gd.
Read the existing view/main.gd first: keep its structure (VIEW_SCALE, debug overlay, F11, z order of players) and extend it.
Tests: tests/view/test_bot.gd, every test §10 lists for Track D. Some need Track A's attacks; report which fail for that reason.
Then record a short match of two CPUs (cpu=1,2 lives=1 overlay=1, about 900 frames) to a temp folder, look at 6 to 10 frames with the Read tool, and fix what looks wrong in your files (HUD layout, overlay readability, effects, camera framing).
Return: files, what each does, the user args, the test result line, and what you saw in the recording.`, { label: 'D:view-hud-cpu', phase: 'Build', model: MODEL, effort: MAX })

const trackE = () => agent(`${BASE}
${API}
You are Track E, tweaking (docs/MVP.md §11 Track E). Files: view/tuning_panel.gd, docs/HOW_TO_TWEAK.md, and a new play.cmd at the project root.
1. view/tuning_panel.gd exactly as §11 Track E specifies (built in code, groups, sliders, units, Save that keeps every other field and the order, Reset all, Reload, focus_mode NONE everywhere, the error text when the file is broken). Until content/tuning.json exists (Track B writes it in parallel), test against a copy you make in a temp folder (pass its path to bind()). Add tests/view/test_tuning_panel.gd if it can run headless: bind builds one row per entry, a change calls tuning.set_value and emits value_changed, Save round-trips the file without changing other fields, a broken file shows the error and no rows.
2. play.cmd: a Windows batch file the owner double-clicks to start the game (it runs the Godot console exe above on this project folder, using %~dp0 for the path). Also play_vs_cpu.cmd is not needed: the CPU is on by default.
3. docs/HOW_TO_TWEAK.md for a reader who does not program, everything §11 Track E lists, plus: how to start (double-click play.cmd, or open the project in Godot and press F5), the command-line user args main.gd accepts (cpu=1,2 players= lives= seed= overlay=1; Track D is adding them), and "where things are" (content/ for numbers, art/ for pictures, docs/ for the plan). Keep it short and concrete; tables are good.
Return: files, the panel's behaviour, the test result line, and anything in the spec you could not follow.`, { label: 'E:panel-guide', phase: 'Build', model: MODEL, effort: MAX })

const [aRes, bRes, dRes, eRes] = await parallel([aChain, trackB, trackD, trackE])

// ---------------------------------------------------------------- Review
phase('Review')
const FINDINGS = {
  type: 'object',
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          title: { type: 'string' },
          severity: { type: 'string', enum: ['high', 'medium', 'low'] },
          file: { type: 'string' },
          line: { type: 'number' },
          evidence: { type: 'string', description: 'how you know: a failing probe test, a spec passage, a trace of the code' },
          fix: { type: 'string' },
        },
        required: ['title', 'severity', 'file', 'evidence', 'fix'],
      },
    },
    checked: { type: 'string', description: 'what you checked and found sound' },
  },
  required: ['findings', 'checked'],
}

const BUILT = `Track A reports: ${JSON.stringify(aRes).slice(0, 6000)}`
const LENSES = [
  { key: 'determinism', prompt: `Lens: DETERMINISM AND ROLLBACK. Hunt for anything that makes two runs, or a save/load/re-run, differ: floats or float-returning calls in core/ (including JSON numbers reaching step(), Array.sort on ties, Dictionary iteration, hashes), state that affects the future but is not in FIELDS or Sim.save_state, order dependence between fighters (who steps or is resolved first), integer formulas that round differently left and right (the mirror rule), overflow, division by zero for any tuning value inside its min/max, events or hitboxes() reading state they should not. Write probe tests that try hard to break it: many seeds, 2 to 4 fighters, save/load at random frames including during hitlag, charge, shieldstun, shield break, air dodge, knockdown and respawn, mirrored positions.` },
  { key: 'rules', prompt: `Lens: RULES AND SPEC CONFORMANCE. Walk docs/MVP.md §2 to §7 line by line against the code, docs/COMBAT.md and docs/research/parity/ (Ultimate's rules): every input rule, state entry and exit, frame count, safe frame, landing case, formula and its order. Read every Track A test: does it really prove what its name says, or is it tautological or too loose? Recompute §6.8's worked examples by hand (Python) and against the code. Probe anything the tests do not cover.` },
  { key: 'feel-edges', prompt: `Lens: GAME FEEL AND EDGE CASES. Hunt for softlocks and holes in the state machine: every state must have an exit and nothing may get stuck (a fighter hit during jumpsquat, landing, a roll, a getup, on a ledge, in hitlag at a blast zone, while respawning; shield break over a pit; dizzy then hit; tumble landing on a thin platform; drop-through while shielding; two attackers hitting one target on the same frame; a KO during hitlag; attacks while OUT). Then simulate a KEYBOARD player with the key layout of §2.2 and §2.3's "on a keyboard" table, frame by frame in a probe test (key presses arrive a frame or two apart, Shift held, W tapped before J): can he reliably get every one of the 15 attacks, shield, roll, spot dodge and air dodge, and does anything come out that he did not mean? Report what feels wrong as well as what is wrong.` },
]

const reviews = await parallel(LENSES.map(l => () => agent(`${BASE}
${RULES}
${BUILT}
You are an adversarial REVIEWER of the combat core (core/*.gd and tests/core/*.gd). ${l.prompt}
You are read-only on the project's files: do not edit core/, tests/, content/ or view/. Put any probe tests in a new folder probe_${l.key}/ at the project root (run them with -gtest=res://probe_${l.key}/test_x.gd), and DELETE that folder before you return. Report only real problems with evidence (a failing probe, a spec passage, a code trace); say "none" rather than inventing.`, { label: `review:${l.key}`, phase: 'Review', model: MODEL, effort: MAX, schema: FINDINGS })))

const allFindings = reviews.filter(Boolean).flatMap((r, i) => (r.findings || []).map(f => ({ ...f, lens: LENSES[i].key })))
log(`${allFindings.length} findings from ${reviews.filter(Boolean).length} reviewers`)

const fixes = await agent(`${BASE}
${RULES}
${BUILT}
Three reviewers attacked the combat core. Their findings (${allFindings.length}): ${JSON.stringify(allFindings).slice(0, 20000)}
What they found sound: ${JSON.stringify(reviews.filter(Boolean).map((r, i) => ({ lens: LENSES[i].key, checked: r.checked }))).slice(0, 4000)}
You are the FIXER for the combat core (you own core/*.gd and tests/core/* except test_content.gd). For each finding, most severe first: confirm it with a failing test in tests/core/ (keep the test), fix the root cause, run the whole suite. Merge duplicates. Reject a finding only when you can show it is wrong, and say why. If a fix needs a spec change, correct docs/MVP.md (you are one of only two agents allowed to) and list every edit you make to it. Finish with the whole suite green (apart from failures that belong to another track's unfinished file: name them).
Return: per finding: fixed / rejected (why) / not reproduced; the tests added; the final test result line.`, { label: 'fix:combat', phase: 'Review', model: MODEL, effort: MAX })

// ---------------------------------------------------------------- Integrate
phase('Integrate')
const integrate = await agent(`${BASE}
${RULES}
Everything is built. Reports: Track A: ${JSON.stringify(aRes).slice(0, 3000)}
Fixes after review: ${String(fixes).slice(0, 3000)}
Track B: ${String(bRes).slice(0, 2000)}
Track D: ${String(dRes).slice(0, 2500)}
Track E: ${String(eRes).slice(0, 2000)}
You are the INTEGRATOR (the last step of docs/MVP.md §12's order). You may edit any file of tracks A, B, D and E to make the whole work; keep §8's names. You and the review fixer are the only agents allowed to edit docs/MVP.md: settle every spec problem the tracks reported above (each quotes its passage), and list every edit you make to it.
1. Import, then run the WHOLE test suite. Fix every failure (the KO band test and the bot tests should pass now). Report the count.
2. Hitboxes against the art: the art is the Gladiator's 3D frames in art/frames/gladiator/ (the owner's 2026-12-08 decision; another session renders the 15 attacks there and is told to keep the frames format). If an attack has no drawn frames in art/frames/gladiator/gladiator.json when you reach this step, do the other steps first and look again at the end; if the 15 are still not all in, move no hitbox for the missing ones, say so in docs/handoff/mvp-build.md, and leave them for when the frames land. Never line a hitbox up to the paper doll. For each attack that has its frames, record the game or the move viewer with the F1 overlay on, at the first active frame, and look: does the hitbox sit on the blade? Adjust the hitbox x, y, r in content/moves/short_sword.json where it clearly does not (never len, frames or charge), keep test_content green, and list every change. Save one overview image of all 15 hit frames with their hitboxes to art/previews/mvp/hitboxes.png.
3. Play-test by recording: two CPUs (cpu=1,2) with 2 and with 4 players, lives 3, a few thousand frames each, overlay on for one run and off for one. Read enough frames to judge: do fighters attack, get launched, tumble, get up, shield, recover to the stage, lose lives, does the HUD count down, does the winner banner appear, does nothing get stuck or jitter. Fix what is wrong. Save 4 good stills and one GIF of a KO (frames joined with Python/Pillow, scaled 2x, nearest neighbour) to art/previews/mvp/.
4. Go through the owner's list in §1.4 point by point and say for each whether it works and how you know (test, recording, code read); fix what does not. Make sure docs/HOW_TO_TWEAK.md matches what the code really does (keys, args, files, units) and play.cmd starts the game.
5. Add one line to docs/PLAN.md §20 (the log: date 2026-12-08, "MVP playable: ..." with a pointer to docs/MVP.md and docs/HOW_TO_TWEAK.md), following that section's format. Say in it that the combat core was built and reviewed on Opus 5.5 at max effort because Fable was at its limit (the owner allowed it; PLAN §14.1 names Fable), and that a Fable re-review of core/ is offered once Fable is back. Update the PLAN §14 status line only with facts you verified.
6. Write docs/handoff/mvp-build.md: what changed (files), the test count before (46) and after, what you checked by hand, what is unfinished, every edit made to docs/MVP.md during the build, and the questions for the owner.
Return: the final test result line, the §1.4 checklist with evidence, hitbox changes, every edit to docs/MVP.md, what the recordings showed, the files to show the owner, and an honest list of what is weak or missing.`, { label: 'integrate:playtest', phase: 'Integrate', model: MODEL, effort: MAX })

return { contract, aRes, bRes, dRes, eRes, findings: allFindings, fixes, integrate }

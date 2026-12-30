# Relic Brawl ("Bloodlines"): start here (for Cursor, Grok Build or any coding agent)

Written 2026-12-11 by the supervisor session, from master `322b2ef` (581 tests pass).
Read this first, then the docs it points to. Every task you take should end with a short hand-off note (see "How to hand work back").

## 1. What the game is

A 2D platform fighter in the style of Super Smash Bros. Ultimate, for 2 to 8 friends: couch play, online in the browser, or both in one match.
- **Engine:** Godot 4.7.2 (GDScript, static types everywhere). Web export served from Cloudflare.
- **Live link (anyone can play):** https://relic-brawl-mvp.scratch-2026-11-27-0a6e7c.workers.dev
- **Code:** private GitHub repo `netacj-ops/RelicBrawl` (branch `master`). The repo holds everything. The hand-off zip (`master` at `322b2ef`) leaves out `art/reference/` (1.8 GB of redraw sources) and `art/models/` (121 MB of 3D models): the game runs and exports without them, so clone the repo if you need them.
- **Fighters:** the Gladiator (bronze, short sword and shield) and the Ronin (samurai, katana). Both are fully animated from drawn frames.
- **Stages (7):** colosseum, fjord, temple, castle, pyramid, causeway (walk-off), swamp.
- **Done:**
  - Ultimate-style movement, attacks, shield, parry, dodges, grab and throws, ledges, footstool
  - KO close-up
  - CPU players, level 1-9
  - Fighter and stage select, title, pause, controls remapping, results
  - Online rollback for up to 8 players on up to 4 computers (WebRTC)
  - Dynamic recorded sound (CC0)
  - HUD with portraits and stock heads

## 2. Run it

- **Play:** double-click `play.cmd`, or open the folder in Godot 4.7.2 and press F5. Install Godot with `winget install GodotEngine.GodotEngine`.
- **Options:** `play.cmd -- cpu=1,2 players=3 lives=1 stage=fjord overlay=1`. The full list is in `docs/HOW_TO_TWEAK.md`.
- **Debug keys:** F1 shows the hitbox overlay, F4 opens the tuning panel, F5 in-game reloads `content/*.json`.
- **Tests (must pass before any hand-back):** `.\run_tests.ps1` runs all GUT tests headless. Today that is 581/581. Run one folder with `.\run_tests.ps1 -gdir=res://tests/core`.
- **Web build and deploy:** `docs/handoff/web-release.md` covers it: `tools/net/export_web.sh`, the gzip trick for the 25 MiB Cloudflare limit, the `cf` CLI and the online test gate. Don't deploy yourself (see section 6).

## 3. Where things are

| Folder | What |
|---|---|
| `core/` | **The deterministic simulation.** Integer-only fighter state machine, hits, knockback, stage. Rollback depends on it. |
| `view/` | Everything drawn or heard: frame player, camera, HUD, menus, effects, sound (`effects.gd`, `sfx.gd`), CPU bot (`bot.gd`), `main.gd`. |
| `net/` | Rollback (`rollback.gd`), transports (WebRTC, loopback), `net_game.gd`, and `net/worker/` (the signalling Worker). |
| `content/` | Tunable data: `tuning.json`, `moves/*.json`, `fighters/*.json`. No code needed to change numbers. |
| `art/` | Frames (`art/frames/<fighter>/<anim>.png` strips), fx, stages, ui, sfx (with `art/sfx/SOURCES.md`). `art/reference/` holds redraw sources and is excluded from exports. |
| `tests/` | GUT tests by area: core, view, net. |
| `tools/` | Art pipeline (`tools/art/`), web export (`tools/net/`), supervision audit (`tools/supervision/audit.py`). |
| `docs/` | Specs and notes (section 4). |

## 4. Docs to read, in order

1. `docs/MVP.md`: **the spec of the built game.** Controls (section 2), data formats (3), state machine (4), hit resolution (5), integer maths (6), what the view reads (8), CPU (9), tests (10), file ownership (11), **determinism checklist (13)**, feel targets (14).
2. `docs/COMBAT.md`: combat rules in short.
3. `docs/HOW_TO_TWEAK.md`: how to play and change numbers.
4. `docs/PLAN.md`: the long-term design. It includes the full game beyond the MVP: buildcrafting with Gold, loot boxes and inventory, runs and Acts. `docs/later.md` holds the ideas kept out of v1.
5. `docs/net/DESIGN.md`: the online and rollback design.
6. `docs/pipeline/NEW_FIGHTER.md`: how a new fighter is made: art pipeline, manifest, moves JSON, checks.
7. `docs/fighters/ronin_moveset.md`: an example of a full moveset write-up.
8. `docs/handoff/*.md`: one note per finished work stream: what was built, how it was tested, and what was left open.
9. `docs/GROK_TASKS.md`: older stand-alone briefs (G1-G10) for the buildcrafting layer. Most are parked: the owner said "combat first".
10. `docs/supervision/STATE.md`: the decision log, with the owner's words and dates. `docs/supervision/polish_plan_2026-12-15.md` is the current polish list.

## 5. Hard rules (break one and the online game desyncs or the build fails)

- **Determinism in `core/`** (MVP section 13):
  - No floats at all: no decimal literals, `sin`/`cos`/`sqrt`/`lerp`/`randf`/`randi`, or `Vector2`/`Rect2`. Use the `i` forms only for storage, never for products.
  - Use integer maths only through `Fixed` (`core/fixed.gd`) and `mini`/`maxi`/`clampi`/`absi`/`signi`.
  - Randomness only from the seeded `core/rng.gd`.
  - No `static var`, and `Sim` gets no new variables.
  - Every fighter variable that must survive a frame is in `FIELDS`. The tests `test_core_uses_no_floats`, `test_every_public_fighter_variable_is_a_saved_field` and `test_rollback_on_every_frame` enforce this.
  - The one `sort()` in `core/sim.gd` near line 99 is known and allowed.
- **Nothing in `view/` may change the sim.** Sounds and effects must be safe when rollback re-steps frames: play once per event, keyed by frame, fighter and slot. Look at `view/sfx.gd`.
- **GDScript:** Godot 4 syntax, static types (`var x: int`), no Godot physics nodes in combat code, and scripts kept small.
- **The web download** has no size limit: it never cuts fighters, drawings or detail (the owner, 2026-12-21). Cloudflare refuses any single file over 25 MiB, so `tools/net/export_web.sh` cuts `index.pck` into pieces and the loading page joins them. Always export with that script. Folders the game never loads still go in the export preset's `exclude_filter`.
- **Licences:** only CC0 or properly licensed assets. Log every outside asset in `art/sfx/SOURCES.md` or `CREDITS.md`.
- **No new dependencies, downloads or paid generations** (Higgsfield credits) without the owner's OK.

## 6. How to hand work back

- Work on a **branch of your own** (for example `cursor/<task>` or `grok/<task>`), never directly on `master`, and don't deploy.
  - A Claude coordinator session reviews each branch, merges it to `master`, runs the full tests and the online gate, and deploys.
- Finish with `.\run_tests.ps1` all green. Add a test for any new logic.
- Write `docs/handoff/<task>.md`, covering:
  - what you changed (files)
  - how you tested it
  - what is unfinished
  - questions for the owner

  Use short sentences and plain words: the owner reads these.
- Looks, new features, rule changes and spending need the owner's yes first. **Show a short sample first**, such as a GIF, a video or a screenshot sheet. Bug fixes are pre-approved.

## 7. The owner's taste (learned over the project)

- **Feel matters more than looks.** It should play like Smash Ultimate: same frame data, same knockback model, same options. When unsure, match Ultimate.
- **Show a moving sample before a big art batch.** Rough test art is fine.
- **Effects stay subtle.** Use real drawn effect frames, with no loud flashes, spokes or extra props.
- A new fighter must look as detailed as the Gladiator.

## 8. Open work (pick from here)

| Item | State | Notes |
|---|---|---|
| Stage background sound (crowd, wind, water per stage) | Waiting on the owner's choice of source | The `view/sfx.gd` ambience slot is planned and not built. It needs CC0 loops. |
| Victory poses and win animation on the results screen | Not started | Polish plan item 5. Show a sample first. |
| Hurtboxes that follow the pose | Not started | `docs/later.md`. Smallest version: a per-move forward shift of the body capsule on active frames, in `core/` (keep it deterministic). |
| Third fighter: the Knight | Not started | Follow `docs/pipeline/NEW_FIGHTER.md`. The master still comes first, for the owner's approval. |
| Buildcrafting layer (Gold, loot boxes, inventory, runs) | Parked: the owner said "combat first" | `docs/GROK_TASKS.md` G3-G9 and `docs/PLAN.md`. |
| Small known items | Open | The supervision audit's MED findings: stale lines in `docs/PLAN.md` (sections 2.1, 2.4, 12.6, 18), and the `.git` size (1.9 GB of art history). |

## 9. Tools that already exist

- **Art pipeline:** `tools/art/`. It covers frames, manifests, `fighter_check` (frame and hitbox sheets) and fx.
- **Supervision audit:** `python tools/supervision/audit.py` writes a report to `docs/supervision/audits/`.
- **Headless video and screenshots:** Godot's movie maker, `--write-movie out.avi --fixed-fps 60`, driven by a SceneTree script that calls `main.gd`'s menus directly.

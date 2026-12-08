# Hand-off: GitHub backup, work split, build script review

Coordinator session, 2026-12-08, about 01:30 to 02:20.

The owner asked: "split up the work to or find out a solution to bloat and make sure you are using github to backup what we have".

## What changed

| File or setting | Change |
|---|---|
| `.gitignore` | Leaves out `.godot/`, `art/previews/`, `*.blend`, `*.blend1`, `__pycache__/`, `*.pyc`, `probe_*/` and two stray root captures (`0_r0_*.png`). The tools remake all of these. |
| Git | Uses the `.git` folder that already existed (no commits before this). The repo's local identity is GitHub's no-reply address, so the owner's email stays out of commits. Remote `origin` is the private repo `netacj-ops/RelicBrawl`, branch `master`. |
| `tools/agents/mvp_build.js` | New: the wave-1 build workflow, moved here from a temp folder. Revised after the supervisor's review (`docs/supervision/AGENT_PROMPTS.md`, P1b), see below. |
| Sessions | The MVP build has its own session, `mvp-build`. It starts the build when the spec fix ends. The 3D models stay in `gladiator-3d`. This session only passes messages and does the backups. |

## Commits

- `3987e55`: the first backup, 1,631 files (code, specs, tools, paid Higgsfield art).
- `8f86a68`: **the title is wrong.** It says "Add the MVP build workflow script", but `git add -A` also took about 30 MB of the other session's new `.glb` models and reference pictures. It is pushed. From now on this session stages only its own paths.
- The commit carrying this note stages only `tools/agents/mvp_build.js` and this file.

## Build script changes after the supervisor's review (P1b)

1. **One writer for the spec.** Builders no longer edit `docs/MVP.md`. They report spec problems, quoting the passage. Only the review fixer and the integrator may edit it, and they list every edit.
2. **Missing inputs.** Removed the references to `docs/PARITY.md` and `docs/wave2/`; wave 2 is written after the MVP. `docs/research/parity/fix/` stays, because the build only starts after the spec fix writes it.
3. **Temp-folder source.** Removed the reference to the Melee decompilation in a temp folder. Agents read `docs/research/parity/melee_*.md` instead.
4. **Model note.** The integrator's PLAN §20 line says the combat core was built on Opus 5.5 at max effort because Fable was at its limit, and offers a Fable re-review of `core/`.
5. **Hand-off.** The integrator writes `docs/handoff/mvp-build.md`.

Size: 12 agents at max effort (contract 1, behaviour 3, data, view and panel 3, reviewers 3, fixer 1, integrator 1). It takes several hours and a large share of the 5-hour usage limit.

## Checked by hand

- No secrets, keys or tokens in the project (pattern scan). The owner's email appears in no file.
- The repo is private (`gh repo view`: PRIVATE). Both pushes succeeded.
- Tests: 46 of 46 pass (`Scripts 6, Tests 46, Passing Tests 46`) before and after. This work touched no game code.

## Unfinished

- **3D binaries.** No more `.glb` models or pictures are pushed until the owner decides how they are stored (plain git, Git LFS, or kept out of git). `.git` is 285 MB now.
- **Spec fix.** The workflow correcting `docs/MVP.md` to Smash Ultimate is still running in this session. When it ends, this session tells `mvp-build` to start the build.
- **Rig reviews.** The review of the 15 attack animations, plus the walk and run remade for game speed, is still running in this session.
- **Sample gate.** The 14-warrior 3D batch started before the Gladiator sample was shown to the owner moving. The owner had asked for every model ("make all the models for every character and use higgsfeild to the best you can") and later for all background work to resume. The gate in PLAN §2.4 and the supervisor's P0 rule 6 was still skipped. The supervisor's P1 asks the 3D session about it.

## Questions for the owner

1. How should the 3D models and reference pictures be backed up: plain git (simple; about 0.5 to 0.6 GB when all 15 warriors are done), Git LFS (needs history rewritten), or out of git?
2. Once Fable is back (after 5pm), should Fable re-review the combat core that Opus built?

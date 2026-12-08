# Coordination state

Kept by the coordinator session ("Game"). Last updated 2026-12-08 06:20. Read this first after a compaction, or if you take over from the coordinator.

## Owner decisions in force

- **2026-12-08, about 04:16, relayed by the supervisor:** "yes finish the mvp but use the complete 3d higsfeild ones for it". The MVP's Gladiator is the 3D Higgsfield model, gear set A. `gladiator-3d` renders the §8.6 set into `art/frames/gladiator/` in the existing frames format, with no new credits. The view shows those frames first, and the paper doll is a fallback only, with no new doll work. The MVP build lines hitboxes up to the 3D frames, never the doll; if the frames aren't in when its integrator gets there, it skips those moves and says so in `docs/handoff/mvp-build.md`. Walk and run carry a `"ground"` field so the view plants their feet. Recorded in PLAN §20, `tools/agents/mvp_build.js` and `docs/research/parity/fix/movement-ledge.md`.
- **2026-12-08, about 04:15, relayed by the supervisor:** "Start when ready". `mvp-build` launches as soon as the spec fix is done, without waiting for the 05:40 reset. If a run stops at the 5-hour limit, it resumes after the reset with `resumeFromRunId`.
- **2026-12-08, about 04:28, relayed by the supervisor, on the weekly limit (74% used at 04:11, resets 5pm):** "Keep Opus max". The MVP build keeps Opus 5.5 at max effort. If the weekly limit runs out, every session pauses until 5pm, and the runs resume with `resumeFromRunId` then.
- **2026-12-08, about 06:10, relayed by the supervisor:** "git", to how the 3D files are stored (in the supervisor's session the owner also wrote "use git"). Models and pictures go in plain git like any other file. Keep each file under 50 MB, since GitHub refuses 100 MB. `*.blend` and `art/previews/` stay ignored, and a `.blend` needs the owner's OK first (P0 rule 7). The 46 models went up in 4f49ed7.

## Running now

| What | Where | Does | Waits for | When it ends |
|---|---|---|---|---|
| Spec fix, workflow `wf_b8536d56-b7a` (mvp-spec-to-ultimate, all Opus 5.5 max) | Coordinator | 6 proposers write `docs/research/parity/fix/<part>.md`, then 1 editor applies them to `docs/MVP.md`, 4 checkers attack the result, and 1 fixer finishes. The scope-rest proposer also edits `docs/COMBAT.md` and `docs/research/smash_ultimate.md` §11. At 04:03, five of the six proposers had finished; scope-rest was still running, and the editor had not started, so `docs/MVP.md` was untouched. At 04:10 the coordinator corrected the walk and run facts in `fix/movement-ledge.md`, because the rig run had already redrawn both cycles. The original is in the scratchpad as `movement-ledge.orig.md`. At 05:56 the editor had merged the six proposals into `docs/MVP.md` (2814 lines, was 1456), and the four checkers were running. | Nothing | The coordinator sends `mvp-build` its go, with the fixer's open questions. Then it backs up `docs/` (named paths only). |
| Session `mvp-build` (local_b0ae8169-1e8a-4d44-ba23-4937d0df52ba) | Its own | Idle, waiting. On the go it tells the owner the size, then runs `tools/agents/mvp_build.js` (12 agents at Opus max, several hours). It never runs git. | The coordinator's go message, after the spec fix. The go also carries the rig's four items for Track D (`docs/handoff/rig.md`, "For the view"). The go goes out as soon as the spec fix is done ("Start when ready", above). `mvp-build` also watches for the end itself: once `docs/MVP.md` has the "Corrected to Smash Ultimate" line, the six proposal files exist and the run has written its end file, it checks that the last step (fix:MVP.md) finished, asks the coordinator once, and launches. | It reports to the owner (play-test stills, KO GIF, `docs/handoff/mvp-build.md`). The coordinator backs up. |
| Session `gladiator-3d` (local_0b1952c0-2a1c-406d-8b04-0ca6aa60ec63) | Its own | Gladiator 3D sample (workflow `wf_d246d56b-e5b`) and the 14-warrior models (`wf_a6950481-9c6`). The owner had the supervisor stop its turn at 02:16 (666.5 credits spent). The supervisor's P1 (`docs/supervision/AGENT_PROMPTS.md`) runs there. At about 05:50 it finished the Gladiator's §8.6 set for the MVP: all 37 moves (the 15 attacks included), 3D gear A, in `art/frames/gladiator/`, 0 credits. The drawn run and fsmash it replaced are in `art/frames/_drawn_backup/`. Tests 46/46 (rechecked by the coordinator at 05:56). Its code and notes are backed up in 5eff78c. At 06:11 it rewrote the frames with `"ground"` on walk (4.83) and run (7.37), as the coordinator asked at 05:58. At 06:20 it was still checking, and its report was due. | The supervisor and the owner | The coordinator passes the frames on to `mvp-build` with the go. It never runs git. Its models (4f49ed7) and the frames as of 06:15, with `"ground"` (fa66403), are backed up. The coordinator commits its changed tools, and any later frame change, once it reports the ground fix done. |
| Session supervisor (local_9d70c827-d0f0-4af6-b8e4-099c8b8ab00d) | Its own | The owner's supervision: rules P0 to P7 in `docs/supervision/AGENT_PROMPTS.md`, and stall checks. | The owner | |

## Finished or dead (nobody waits on these)

- `wf_d6ccfc1e-de9` (ultimate-parity-research): its 11 research files in `docs/research/parity/` are done. Its correct and check steps died on the Fable limit at 01:19. **`wf_b8536d56-b7a` replaces them.**
- `wf_2cbe1206-393` (wave2-parity-spec): all 9 agents died on the Fable limit at 01:17, and none had finished. **Parked until the MVP is built.** It then runs in a new session on Opus. A run can only be resumed in the session that started it, and nothing in this one finished, so a fresh run loses nothing. Script: `C:\Users\netac\.claude\projects\C--Users-netac-WastelandTheme\8dfc1bfc-9396-4a73-bd04-573c620b67ef\workflows\scripts\wave2-parity-spec-wf_2cbe1206-393.js`. Change `FABLE` to `opus` there, and since `docs/MVP.md` will be final, drop its "being corrected right now" lines.
- `wf_53bece62-1c8` (base-fighter-rig): finished at about 04:00 and backed up in 4e8d519. It reviewed the 15 attacks and remade walk and run so the feet plant at game speed. The hand-off is `docs/handoff/rig.md`. Its four items for the view go to `mvp-build` with the go.
- `wf_7567b85c-686` (trial-3d-to-pixels): finished. The verdict is in `art/previews/trial3d/VERDICT.md`.

## If a usage limit stops a run

Status at 02:33: the 5-hour window was 52% used (it resets at 05:40), the weekly all-models limit 67%, and Fable 100% until 5pm. When a run stops at a limit, resume it after the reset **in the same session**, with `resumeFromRunId`; don't start it fresh:
- Spec fix: `Workflow({scriptPath: "C:\Users\netac\.claude\projects\C--Users-netac-WastelandTheme\8dfc1bfc-9396-4a73-bd04-573c620b67ef\workflows\scripts\mvp-spec-to-ultimate-wf_b8536d56-b7a.js", resumeFromRunId: "wf_b8536d56-b7a"})`
- Rig: `Workflow({scriptPath: "C:\Users\netac\.claude\projects\C--Users-netac-WastelandTheme\8dfc1bfc-9396-4a73-bd04-573c620b67ef\workflows\scripts\base-fighter-rig-wf_53bece62-1c8.js", resumeFromRunId: "wf_53bece62-1c8"})`
- MVP build: `mvp-build` resumes its own run.

## Backups

The private repo `netacj-ops/RelicBrawl` (branch `master`). Only the coordinator runs git. It stages named paths only, never `-A`, and every message says everything the commit holds. 3D models and pictures go in plain git (the owner's "git", above). Godot's import by-products in `art/models/` (the `.import` files and the textures it pulls out of the models) are git-ignored, since Godot remakes them and nothing in the game loads them. The record so far is in `docs/handoff/github-backup-and-split.md`. Later backups: 4e8d519 (the rig run) c04a4fe (the supervisor's files and the 3D session's code and notes, without models or pictures), 5eff78c (the 3D session's code and notes for the MVP frames, without the frames) and 05c7f67 (the supervisor's state and audits), 4f49ed7 (all 46 3D models, their job records and two reference files), 6a7bd9c (the storage decision recorded, by-products ignored, the supervisor's rule 7) and fa66403 (the Gladiator's 37 MVP frame strips and manifest).

## Owner's open questions

1. Answered at about 06:10: the 3D models and pictures, frame strips included, go in plain git ("git", above).
2. Should Fable re-review the Opus-built combat core after 5pm?
3. The 3D batch (supervisor's P1): what the five launch warriors need next, and a credit cap for each batch.

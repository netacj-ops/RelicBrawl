# Supervisor state (2026-12-08 04:56)

Kept by the supervisor session (local_9d70c827). Read this after a compaction.

## Role
The owner asked for supervision of the Relic Brawl agents ("make sure there are less mistakes"), the game's outline, prompts for the other agents, regular audits, and "make sure no one is stuck". Never stop, message or redirect another session without the owner's yes. Relaying the owner's own answers word for word is fine.

## Tools
- Prompts P0 to P7: `docs/supervision/AGENT_PROMPTS.md`.
- Audit: `python tools/supervision/audit.py [--tests]`. Reports go to `docs/supervision/audits/`, `last.json` holds the baseline, and `ignore.json` lists the workflows that are known to be stopped or dead.
- A session cron runs the audit at :23 and :53 (job b450b99b, session-only).
- Owner page: artifact ca7b05c4-209a-46d6-8aa5-4a95ec8a94f3 ("Relic Brawl Supervision").
- The coordinator's state: `docs/handoff/coordination.md`.

## Owner decisions (word for word)
- "Yes, send both" (P1 and P1b were sent); "Yes, stop it" (the 3D session's turn was stopped at 02:16).
- "Gladiator moving first", then "Fix motion first" (walk, run and the axe jab).
- "yes finish the mvp but use the complete 3d higsfeild ones for it": the MVP uses the 3D Gladiator, gear A, rendered to `art/frames/gladiator/`; the paper doll is a fallback only; hitboxes line up to the 3D frames.
- "Start when ready" (the MVP build doesn't wait for the usage reset); "Keep Opus max".

## Sessions
- Game (coordinator), local_b7644215: it runs git and the spec fix workflow wf_b8536d56.
- gladiator-3d, local_0b1952c0: the motion fixes, then the full 3D MVP set, no credits. Credits stay at 652.5 for the warriors (balance 2293).
- mvp-build, local_b0ae8169: idle. It launches tools/agents/mvp_build.js when the spec fix ends.

## Open with the owner
How to store the 3D files; a Fable re-review after 5pm; a credit cap for the next warriors; PLAN's stale art lines (P6 not sent).

- 05:40 MVP.md review (owner said ok): 2814 lines/325 KB, 0 repeated lines; growth is concrete Ultimate numbers and test cases (e.g. Track A 170 test rows with exact frames). Verdict: real rules, not padding; no tightening needed.
- 06:10 Owner decided 3D storage: "git" (plain git). 46 GLBs, 107 MB, none over 50 MB. Relayed to Game; P0 rule 7 and audit updated.
- 07:35 Owner: "If u need higs for MVP just use it". Credits pre-approved for the MVP Gladiator refinement (gladiator-3d) only; relayed. Audit: a rise in credits from gladiator jobs is approved; any other warrior is not.
- 08:20 Owner rejected the Gladiator quality pass ("no just use the old ones"). The 37 anims stay as committed in fa66403. Do not redo it without a new ask.
- 08:30 Owner: "Slow it to fit". walk_speed 618 -> ~256 subpx (2 px/frame) for a real walk; departs from Ultimate parity by choice. Relayed to Game (spec, new walk strip, build).
- 13:40 Owner approved the 2 px walk ("yes"); relayed to gladiator-3d to write art/frames.
- 16:40 Owner: "when the firstversion is avalible lemme try it". When wf_40d1c8b3 (mvp-build) finishes: run the tests, check the play-test notes, then tell the owner how to launch it (the command, the keys) right away.

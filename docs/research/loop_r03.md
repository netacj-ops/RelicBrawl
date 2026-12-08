# Research loop, round 3 (2026-12-07)

What the round looked for: the Ultimate timings still missing after round 2 (tech, missed tech, ledge trump, hang time above 100 %, respawn delay, rehit), how Ultimate builds hurtboxes and the ECB, and how to build M1's live tuning panel.

## Found: Ultimate rules

| What | Finding | Source |
|---|---|---|
| Tech window | 11 frames in Ultimate (up from 8) | [/Tech](https://www.ssbwiki.com/Tech) |
| Tech lockout | 40 frames after a press (page intro; Ultimate implied, not stated) | same |
| Held shield | Can be held well past the 11 frames and a ground tech still comes out | same |
| Tech details | A press during hitlag counts again; walls and ceilings can be teched; no ground tech while already touching the ground; grounded meteor smashes can't be teched | same |
| Jab lock | At most 2 locking hits; the locked fighter keeps every getup option; every jab can lock | [/Lock](https://www.ssbwiki.com/Jab_lock) |
| Respawn platform | Disappears after 5 s (matches what is built) | [/Revival_platform](https://www.ssbwiki.com/Revival_platform) |
| Hurtboxes | Spheres and capsules on body parts (head, body, legs); a hitbox's collision part can limit which it hits; hurtboxes don't interpolate | [/Hitbox](https://www.ssbwiki.com/Hitbox) |
| Intangible vs invincible | Both can cover single parts. Intangible: no hit, no hitlag. Invincible: hitlag for the attacker, no damage, knockback or hitstun | [/Intangibility](https://www.ssbwiki.com/Intangibility), [/Invincibility](https://www.ssbwiki.com/Invincibility) |

Not found again: tech and tech-roll frames, missed-tech timings, trump timing and push, hang time at 100 %+ (the table cell doesn't parse), respawn delay, rehit timers, ECB, fighter size. `/Missed_tech`, `/Rehit_rate`, `/ECB` and `/Size` are 404s on SmashWiki, so the next attempt needs another source (datamined parameter dumps or frame-by-frame video).

## Found: tuning-panel tools

- **imgui-godot** ([GitHub](https://github.com/pkdawson/imgui-godot), MIT): Dear ImGui for Godot 4, usable from GDScript through a GDExtension; badges show Godot 4.2 to 4.4; release builds need a separate export step to leave it out. Not chosen: a native binary per platform for a debug panel isn't worth it when a Godot Control panel does the job.
- **Godot Asset Library** ([debug filter](https://godotengine.org/asset-library/asset?filter=debug)): Debug Panel, LiveDebugger, Runtime Debug Tools, CopperDC console (all MIT or Apache-2.0). Features not checked.
- **Ultimate's training mode** ([/Training_mode](https://www.ssbwiki.com/Training_mode)): speeds, frame advance, fixed damage, trajectory guide, intangibility colours, reset positions. Already the target in COMBAT.md §6.

## Changed

- No code: nothing built changed. M1's ledge trump (30 frames) and hang time stay our values until a source gives Ultimate's.
- `docs/research/smash_ultimate.md` §3, §5, §8, §9, §11; `docs/COMBAT.md` §4.5 (teching), §4.11 (hurtboxes and per-part intangibility), §6 (the tuning panel's design: a Control panel, presets as JSON, and the numbers moved into one tuning object the sim owns, so a tweak can't desync online play).

## Next round

- Datamined sources for the missing numbers (parameter dumps of Ultimate's common params, if any are public), or frame counts from video.
- Shield, parry and shield-break details for M2 (reference §6), checked against a second source.
- Stage sizes in Ultimate units, to check our 300 px main platform and blast zones.

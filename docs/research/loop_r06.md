# Research loop, round 6 (2026-12-07)

What the round looked for: the exact balloon-knockback formula (round 5 only had a summary), whether Ultimate's launch has a gravity term, and the grab system's details for M2. It also settled the stage-size search.

## Balloon knockback, pinned down

[/Hitstun](https://www.ssbwiki.com/Hitstun), read verbatim, gives the pieces but not the whole curve: a frame-speed multiplier between ×1 and ×6 set by where the first actionable frame (FAF) falls between 30 and 80; a per-frame factor (0.3 F₀ − F) / (0.3 F₀ − F₀) with F the FAF minus the previous multiplier; and two Ultimate results: 90 KB gives 33 frames of hitstun and 145 KB gives 41 (Smash 4: 36 and 58).

Two readings of "multiplied by" fit the page's 2nd-frame example (×2 → ×1.857). A short simulation decided between them:

| KB | Hitstun (0.4 KB − 1) | F₀ | m₀ | Real frames, factor × m₀ | Real frames, factor × last m | Page (Ultimate) |
|---|---|---|---|---|---|---|
| 90 | 35 | 36 | 1.6 | 34 → **33** hitstun | 35 → 34 | **33** |
| 145 | 57 | 58 | 3.8 | 42 → **41** hitstun | 50 → 49 | **41** |

Only "factor × m₀, never below 1" matches, and it matches both. With the linear 30-to-80 mapping (which also gives the page's ×2 at FAF 40), the steps are now in reference §5, marked sure. M2 builds them in `core/fixed.gd` integer maths with these two cases as tests.

## Other findings

| What | Finding | Source |
|---|---|---|
| Gravity in the launch | Ultimate dropped it: "the additional launch speed from the gravity formula is no longer applied". HDR's gravity lines are probably unused parameters | [/Knockback](https://www.ssbwiki.com/Knockback) |
| Bounces | 5 % loss in Ultimate (20 % in Melee and Smash 4) | same |
| Caps | KB 2500 in every game; Ultimate's vertical launch cap is 15 (500 KB) | same |
| Fall speed in vertical launches | 1.8 for launch angles 70° to 110° (confirms) | same |
| Grabs | Standing, dash, pivot; can't grab a fighter lying down; a hitbox beats a grab; grab vs grab: both cancel (1 % or 1.2 %, pages disagree); shield grab waits 4 more frames after shieldstun | [/Grab](https://www.ssbwiki.com/Grab), [/Shield_grab](https://www.ssbwiki.com/Shield_grab) |
| Hold | 90 + 1.7 × % at grab time, at least 19; mash 8 per stick input, 14.4 per button (confirms); pummels don't lengthen it (summary) | /Grab, [/Button_mashing](https://www.ssbwiki.com/Button_mashing) |
| Pummel | 1 to 1.6 % (most 1.3); 15 to 21 frames, mostly hitlag; the victim can mash during it | [/Pummel](https://www.ssbwiki.com/Pummel) |
| Throws | Can't be escaped once started; thrower intangible until release; no weight effect on speed; only pre-release hits touch bystanders. Release frames not found | [/Throw](https://www.ssbwiki.com/Throw) |
| Release | 29 frames each side; holding jump or up just before forces an air release, except during a pummel; 60 frames of grab immunity | [/Grab_release](https://www.ssbwiki.com/Grab_release) |

`/Grab_escape` is a 404.

## Decided

**Stage sizes:** four rounds found no Ultimate stage or blast-zone measurements (only Smash 4's, on Smashboards). The search stops: our stage's blast zones are tuned by the KO % test (PLAN §3.4), which checks the thing that matters, the % at which hits KO.

## Changed

- No code: everything here is M2.
- `docs/research/smash_ultimate.md` §5 (balloon steps, launch speed, gravity, bounces), §7 (grabs, hold, release, pummel, throws), §9 (caps), §11.
- `docs/COMBAT.md` §4.4 (balloon, gravity, bounces), §4.9 (grabs, release, pummel, throws).

## Next round

- M1's live tuning panel: what Godot 4 offers for a runtime panel (Control nodes, `Range`, theme), and how a tuning object can stay deterministic.
- Hitstun-cancel launch-speed thresholds in Ultimate (not on SmashWiki).
- Throw release frames from frame-data sites.

# Research loop, round 7 (2026-12-07)

What the round looked for: Ultimate's hitstun-cancel launch-speed conditions (not on SmashWiki), a second check of the balloon-knockback steps, how launch speed and gravity combine frame by frame, and throw release frames for M2.

## A calculator's code as a source

rubendal's [SSBU-Calculator](https://github.com/rubendal/SSBU-Calculator) (MIT; default branch `gh-pages`; `js/formulas.js`, `js/knockback.js`, part of `js/global.js`) is a community knockback calculator. Its code holds the formulas and constants players have worked out from the game (it credits dataminers). Its README says KO results can be off by a small margin. The reference marks its values **calc**.

## Found

| What | Finding | Confidence |
|---|---|---|
| Hitstun | ⌊max(0.4 KB, 5)⌋ − 1, so flinch hits get at least 4 (confirms) | calc + SmashWiki |
| Hitstun cancel | Air dodge from frame 40 once launch speed (after that frame's decay) is below 2.5; aerial from 45 below 2; one frame later for electric hits | calc (SmashWiki gives these only for Smash 4) |
| Launch decay | The launch velocity shrinks 0.051 per frame along its own direction (x by 0.051 cos θ, y by 0.051 sin θ), each part stopping at 0 | calc |
| Gravity | The fighter's own gravity and fall speed are a separate velocity, added on top of the launch | calc |
| Gravity boost | 5 × (gravity − 0.075) added to vertical launch speed for tumbling launches, but not between 70° and 110° and not for set-weight hits. SmashWiki's "no longer applied" sentence sits in its 70°–110° passage, so the sources agree | calc + SmashWiki, likely |
| Balloon knockback | Same steps as found in round 6: F₀ = hitstun + 1 + the move's hitstun bonus, m₀ = lerp(1, 6, (F₀ − 30)/50), factor (0.3 F₀ − F)/(0.3 F₀ − F₀), F −= m while m > 1. The angle parameters (base 90, ±45, rate 100) cancel out | calc (confirms) |
| Bounces | Tumbling into a wall or ceiling keeps ×0.95 of launch speed, a floor ×0.9; a meteor's ground bounce keeps ×0.8 of vertical speed | calc |
| 1-on-1 | Damage ×1.2 when the match has 2 players; the hit's own knockback and hitlag use the damage before it | calc |
| Other constants | DI 0.17 rad, LSI 1.095 / 0.92 (none for 65°–115° and 245°–295°), short-hop aerials ×0.85, crouch cancel ×0.85 KB and ×0.67 hitlag, hitlag ⌊(0.65 d + 6) × …⌋ capped at 30, shieldstun ⌊0.8 d m + 3⌋ − 1 (the same as + 2 then floor), shield damage ×1.19 against 50: all confirm the docs | calc |
| Throws | Release (startup column) and total frames, Mario / Marth: forward 13 / 18 of 27 / 34, back 44 / 19 of 59 / 44, up 18 / 13 of 39 / 44, down 18 / 20 of 39 / 46. Pummel 19 frames with 13 to 14 of hitlag, 1.3 % | [ufd Mario](https://ultimateframedata.com/mario), [ufd Marth](https://ultimateframedata.com/marth) |

The calculator reads the DI stick as value / 120 with a 24 deadzone. Our stick is out of 127 with a 24 deadzone; nothing built uses DI yet, so this is a note for M2, not a change.

## Changed

- No code: everything here is M2.
- `docs/research/smash_ultimate.md`: sources (the calculator), §4 (grab and throw table), §5 (launch decay, gravity boost, balloon cross-check, bounces, 1-on-1, hitstun cancel), §7 (throw release), §11.
- `docs/COMBAT.md` §4.4 (launch, gravity, bounces, a 1-on-1 rule), §4.5 (hitstun cancel), §4.9 (throw frames); `docs/PLAN.md` §3.6 (throw release band).

## Next round

- M1's live tuning panel: move `Fighter`'s movement constants into one tuning object the sim owns, and sketch the panel (COMBAT.md §6), checked against Godot 4.7's Control nodes.
- The stick scale question (out of 120 or 127?) before M2's DI and tilt thresholds.
- Remaining misses: tech and missed-tech frames, respawn delay, rehit.

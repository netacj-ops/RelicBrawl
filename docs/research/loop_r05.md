# Research loop, round 5 (2026-12-07)

What the round looked for: Ultimate's launch and hitstun details for M2's knockback (launch speed, balloon knockback, hitstun cancel), the shield-break stun, the tech conflict from round 4, and Ultimate stage sizes.

## Found

| What | Finding | Source | Confidence |
|---|---|---|---|
| Hitstun | 0.40 × KB, −1 in Ultimate; per-move hitstun bonuses exist | [/Hitstun](https://www.ssbwiki.com/Hitstun); [HDR](https://hdr-development.github.io/hdr-website/print.html) confirms 0.40 | sure |
| Tumble | 32 frames of hitstun; HDR also lists a tumble knockback threshold of 90 | HDR | likely (the 90: check) |
| Launch speed | KB × 0.03, slowing 0.051 per frame (general, not Ultimate-specific on the page) | [/Knockback](https://www.ssbwiki.com/Launch) | sure |
| Balloon knockback | Above 32 frames of hitstun: the first launch frame is sped up ×1 to ×6 (from the first actionable frame, 30 to 80), shrinking frame by frame; above 200 KB hitstun grows by (KB − 200) × 0.25 | /Hitstun | summary |
| Hitstun cancel | Ultimate keeps the 40 (air dodge) and 45 (aerial) frame windows; Ultimate's launch-speed conditions aren't published. A player's measurements found no exact formula | /Hitstun, [DrakRoar's table](https://www.ssbwiki.com/User:DrakRoar/SSBU_tumble_hitstun) | sure / missing |
| Launch caps | Grounded initial launch speed at most 8.3; ground bounce ×0.8 of the knockback; traction in hitstun ×1.0 | HDR | likely |
| Gravity in the launch | SmashWiki says Ultimate removed the gravity boost; HDR lists vanilla gravity terms | /Knockback, HDR | conflict |
| Hitlag | Minimum 5 frames; 0.65, ×1.5 electric, ×0.67 shield confirmed | HDR | likely |
| Screen shake | Weak from 85 frames of hitstun, strong from 95 | HDR | likely |
| Tech | HDR, read verbatim this round, starts from a 12-frame window and a 28-frame lockout, as WuBor does; SmashWiki says 11 and 40 | HDR, [/Tech](https://www.ssbwiki.com/Tech) | conflict |
| Shield break | Stun 400 − % frames (the rule from Brawl on); mash 3 frames per stick input, 5.4 per button (the same page also says 6 and 10.8); launch not found | [/Stun](https://www.ssbwiki.com/Stun) | sure / check |
| Air dodge landing | Vanilla landing lag listed as 20 / 10, landing speed at most 2.0 | HDR | likely |
| Grab immunity after a release, buffer, parry hitlag | 60 frames, 9 frames, 14 frames: all match the docs | HDR | confirms |
| Stage sizes | SmashWiki's stage table has only names and pictures; Smashboards has measured blast zones for Smash 4, not Ultimate | [stage table](https://www.ssbwiki.com/Template:SSBU_stage_table), [Smashboards](https://smashboards.com/threads/comprehensive-blast-zone-data-for-every-legal-stage-in-smash-for-wii-u.405483) | missing |

HDR's per-character lines (landing lag, hitlag and hitstun multipliers, rehit rates) are about Nintendo's characters, so none of them are copied; they only show that rehit rate is a per-hitbox number (0 means once per move).

## Changed

- No code: nothing here is built yet (all M2).
- `docs/research/smash_ultimate.md` §5 (balloon knockback formula, launch caps, gravity conflict, hitlag minimum, hitstun, tumble, hitstun cancel, screen shake, tech), §6 (shield break, air dodge landing), §11.
- `docs/COMBAT.md` §4.4 (launch caps), §4.5 (hitlag minimum, hitstun cancel, teching), §4.8 (shield break); `docs/PLAN.md` §3.7 (Ultimate's screen-shake thresholds).

## Next round

- Measure stage proportions ourselves from Ultimate footage, or decide to tune our blast zones with the KO % test alone (PLAN §3.4) and stop looking.
- The full balloon-knockback formula, read from the /Hitstun page directly rather than a summary.
- Grabs and throws for M2: throw release frames, grab boxes, pummel timing.

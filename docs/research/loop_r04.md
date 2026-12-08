# Research loop, round 4 (2026-12-07)

What the round looked for: a datamined source for the numbers SmashWiki doesn't have (trump, regrab, tech, missed tech, rehit, respawn delay), a second check of the shield rules for M2, and Ultimate stage sizes to check our stage's proportions.

## Where datamined numbers live

Ultimate's mods document their changes as "vanilla → mod" lines, and the vanilla side comes from the game's parameter files. Two mods were readable: [HDR](https://hdr-development.github.io/hdr-website/print.html) and [WuBor](https://wuboyth.github.io/The-WuBor-Patch/print.html). A third (the Exo data site) needs a Google login, and [a param dump gist](https://gist.github.com/benhall-7/fc8029bea991569f0cc63893ca5233d7) is one fighter's raw values with few of our topics. Where both mods give the same vanilla value, the reference now marks it **likely**.

## Found

| What | Vanilla value | Source | Confidence |
|---|---|---|---|
| Ledge trump | First actionable frame 28; pushed at 0.9 units/frame | HDR and WuBor both start from 28; push from HDR | likely |
| Ledge regrab timer | 44 frames after dropping, 30 after a hit | HDR; WuBor agrees on 44 | likely |
| DI | 9.74° (0.17 rad), as in Smash 4 | HDR and WuBor | likely (closes a missing item) |
| SDI | 2 units per push, 4 frames apart; ASDI ×0.65 | HDR | likely / check |
| Tech | Window 12, lockout 28 in both changelogs, against SmashWiki's 11 and 40 | HDR, WuBor, [/Tech](https://www.ssbwiki.com/Tech) | conflict |
| Buffer, jumpsquat, ledge grab | 9 frames, 3 frames, actionable on 20: match what is built | HDR, WuBor | confirms |
| Shield | 50 HP, 0.15 drain, 0.08 regrow, 11-frame drop, 3-frame minimum: match; size (HP/50) × 0.85 + 0.15; 5.56 s to break a full shield by holding | [/Shield](https://www.ssbwiki.com/Shield), HDR | sure |
| Parry | Extra hitlag attacker / defender: 14 / 11 direct, 14 / 2 indirect, 0 / 8 projectile; shieldstun unchanged but the defender acts 3 frames sooner (1 if indirect); earliest 4 frames after shielding | [/Perfect_shield](https://www.ssbwiki.com/Perfect_shield), [/Shieldstun](https://www.ssbwiki.com/Shieldstun) | sure |
| Shieldstun | The projectile ×0.29 only applies when t and m are both 1 | /Shieldstun | sure |
| Out of shield | A grab right after shieldstun has 4 extra startup frames; no platform drop from shield | /Shield, HDR | sure |
| Meteor blast line | Ultimate only: moving down faster than 3 units/frame KOs at a second, higher bottom line | [/Blast_line](https://www.ssbwiki.com/Blast_line) | sure |
| Stage sizes | None: the Battlefield, Final Destination and blast-line pages give no numbers | SmashWiki | missing |
| Shield break stun, respawn delay, missed tech, rehit | Not found again (`/Shield_breaking` is a 404) | — | missing |

## Changed

- `core/fighter.gd`: `TRUMP_FRAMES` 30 → 28, and the trumped fighter now acts on that frame; `TRUMP_PUSH` 512 → 482 (0.9 units/frame); `LEDGE_REGRAB` 30 → 44. New test: `test_a_trumped_fighter_acts_on_frame_28` (34 tests, all passing).
- `docs/research/smash_ultimate.md`: a "likely" confidence mark for mod-changelog values; §3 trump and regrab, §5 DI, SDI, tech conflict, §6 shield, parry, shieldstun, out of shield, §8 meteor blast line, §11.
- `docs/COMBAT.md` §4.2, §4.5, §4.6, §4.8; `docs/PLAN.md` §14 and §20.

## Next round

- The tech conflict (11/40 vs 12/28): a frame-data video or a third mod.
- Shield-break stun and launch in Ultimate.
- Stage proportions from another source (a competitive stage-data sheet), and whether our 300 px platform and blast zones fit.
- Hitstun cancel and launch speed decay in Ultimate, for M2's knockback.

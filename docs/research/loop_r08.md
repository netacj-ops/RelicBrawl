# Research loop, round 8 (2026-12-07)

What the round looked for: Ultimate's control-stick thresholds (dead zone, dash, walk, tilt against smash, fast-fall flick, platform drop), to check the stick values built in M1 and to set up M2's smash attacks and DI.

## Found

| What | Finding | Source | Confidence |
|---|---|---|---|
| Smash input window | Neutral to the edge within 6 frames for a forward smash, 4 for up and down smashes, 8 for smash-input side specials, at normal stick sensitivity | [/Control_stick](https://www.ssbwiki.com/Control_stick) | sure |
| Stick sensitivity setting | Low and high take 1 frame off or add 1 to those windows (5 / 6 / 7, 3 / 4 / 5, 7 / 8 / 9). It does not change dash, tap jump, fast fall or platform drop | same | sure |
| Spot dodge | Stick y past −0.75 | [HDR](https://hdr-development.github.io/hdr-website/print.html) (vanilla side) | likely |
| Tech roll | Stick x past 0.2 | [WuBor](https://wuboyth.github.io/The-WuBor-Patch/print.html) (vanilla side) | likely |
| Shield platform drop | Stick y past −0.9875, so in practice it never happens (matches "no shield drop in Ultimate") | HDR | likely |
| Hold buffer | Unlimited in vanilla (WuBor caps it at 24); tap buffer 9 (confirms) | WuBor | likely |
| Walk speeds | Per fighter in units/frame; our walk (618 sub-px = 1.154 units) matches Mario's 1.155 | [/Walk](https://www.ssbwiki.com/Walk) | sure |
| Dash speed cap | Initial dash at most 3 units/frame; ours is 1.94 | [/Dash](https://www.ssbwiki.com/Dash) | sure |
| Not found | Dead zone, the dash threshold and its frame window, walk linearity or minimum, the fast-fall flick, the tap-jump threshold. `/Drop-through` is a 404 | SmashWiki | missing |

## Checked against what is built

M1's stick values (out of 127: dead zone 24, push 64, flick 100 reached within 3 frames, walk peaking at 90) have no Ultimate source to check against, so they stay ours. They join the live tuning panel (COMBAT.md §6) so they can be tuned by feel. The 3-frame flick was also meant for smash attacks; Ultimate's smash windows are longer and different by direction, so smash attacks get their own windows in M2.

The hold buffer: Ultimate buffers a held button with no limit; ours buffers presses only. That is one of COMBAT.md §0's deliberate differences, which the owner can veto.

## Changed

- No code.
- `docs/PLAN.md` §3.6 (stick flicks and Ultimate's smash input windows); `docs/COMBAT.md` §3 (flick definition), §4.3 (a smash input row with the sensitivity setting), §6 (stick values on the tuning panel); `docs/research/smash_ultimate.md` §2, §11.

## Next round

- DI and SDI stick handling for M2: how Ultimate reads the stick angle (8 directions or full analogue, the DI dead zone), from the calculator's code and SmashWiki's DI page.
- Remaining misses: tech and missed-tech frames, respawn delay, rehit.

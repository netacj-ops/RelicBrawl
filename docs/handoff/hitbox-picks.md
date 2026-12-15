# Hand-off: the owner's six hitbox-audit picks (2026-12-10)

The owner approved all six (relayed by the supervisor: "Yes, all six"). Game applies and deploys; no further OK is
needed. Built on master 5fd3fa0. The files to copy are in the side-session notes folder, under
`hitbox_audit/approved6/`, which also holds the check report (`check.md`) and the build script (`approved6.py`).

## Already in the working tree (art and docs, mine): please commit

- `art/frames/{gladiator,ronin}/getup_attack.png`: the back-hit cell (Gladiator cell 5, Ronin cell 6) now shows the blade
  sweeping low behind him on frames 18-19, where the back hitbox is. Before, both drawings had the blade in front.
- `art/fx/{gladiator,ronin}/getup_attack.png`: trail frames 0-4 (game frames 17-21) are mirrored behind him to follow
  the back cut.
- `art/reference/{gladiator,ronin}/getup_back/`: the new drawings and cells.
- `art/models/{gladiator,ronin}/assets.json`, `docs/ai_assets.md`: the two image jobs, 1.25 credits each (2.5 of the
  25 cap).
- `docs/later.md`: pick 5, hurtboxes that follow the pose.
- `tools/art/fighter_check/check.gd`: the on-hit table now uses `iasa_hit` when a move has one.

## Copy from `hitbox_audit/approved6/` over the repo

| File | sha256 |
|---|---|
| content/moves/katana.json | 1481ce7c119524ef8d24297e4a1117288007a06df43af12c50ce2e6296a201dc |
| content/moves/short_sword.json | cf3540bd2c508e7d721746ca7eee7942a66559456956bf6a719c059d60b0af93 |
| art/anims/timings.json | da81ed8d881a12f3b1d99e0a21ccc5926b6ecb6b871907d75a58e837cbfcffc4 |
| art/frames/gladiator/gladiator.json | 8364583cb230f67fad7e740762073383a5d064442fb966c0569a2cd9b1183484 |
| art/frames/ronin/ronin.json | cd3f1786224520ae7ddf2517bee8b0c03c2b62f37e3af9a0f873a88a99b3b6b9 |
| art/fx/gladiator/slash.json | 811af4024dc87052840ce2498546fed542a260fe71f76b9146f16e612ce186f2 |
| art/fx/ronin/slash.json | 6b341cc79ab76eb3b0a23c2fbee99da75f9a63ed5b38e5e9b79b6359a6292a9e |

And apply `hit_ending.patch`, which touches core/moves.gd, core/fighter_attack.gd and core/fighter_air.gd.
`git apply --check` passes on 5fd3fa0. The move files, timings.json and the two manifests must land together:
test_content compares the moves with timings.json, and the strips are re-timed to the new lengths.

**What changes:**
- **Pick 2, Gladiator fsmash:** the boxes are cut to the drawn low stab. The sweetspot is at the blade tip (20,-5) r 9,
  then (17,-3) r 8; the sourspot runs from the shield to the hand. His reach drops from 52 px to about 29.
- **Pick 3, Gladiator bair:** id 0 is on the drawn chest-high thrust at (-17,-33), r 11. id 1 runs from the shoulder to
  the drawn back knee, (-7,-30) to (-14,-16), r 9.
- **Pick 4, frame data:** iasa is set to the lower of Marth's and Roy's total, len moves with it, and the strips are
  re-timed (the same drawings, recovery stretched).

  | Moves | iasa |
  |---|---|
  | utilt, ftilt (Gladiator) | 33 |
  | dash attack | 45, startup 13 |
  | fsmash | 51 |
  | usmash | 58 |
  | dsmash | 55 |
  | nair | 45 |
  | uair | 41 |
  | dair | 51 |

  - Dash attack hitboxes start 3 frames later on the Ronin (frame 12) and 4 later on the Gladiator (frame 12). The
    run-in lasts until then, at a lower vx so it covers the same distance. The slash trail starts later by the same
    amount.
  - Jabs, fair and bair are unchanged: they were already inside the band.
  - **Hits keep the old ending:** each slowed move has `"iasa_hit"`, the old iasa. `hit_ending.patch` makes a move
    that hit someone end at `iasa_hit` (and len earlier by the same amount); a whiff plays the whole new length.
    Without the patch, the field is ignored and the smashes become punishable even on hit: 44 more fighter_check
    FAILs.
  - The patch checks `hit_mask` without the QUEUED bit. A shield hit sets `hit_mask` too, so a blocked smash ends at
    `iasa_hit`. If you want shields to count as whiffs, test the victim's state there instead (your call).
- **Pick 6, Ronin bair:** a low late box, id 2, on frames 11-12 along the downward blade, (-11,-24) to (-11,-6), r 7,
  6 %, angle 40, tag late. timings.json's katana bair active is now [[8, 12]].

## Checked

fighter_check, ronin vs gladiator, on a copy of 5fd3fa0 with these files and the patch (`check.md`):
- **FAILs:** 5, the same count as before.
  - 3 are the known owner band items: the bair meteor angle and getup r 12 (×2).
  - New: the Gladiator's short-hop bair misses a standing Ronin at -40 px (it still lands at -15 and -25). The drawn
    thrust is chest high.
  - New: the Gladiator's fsmash sweetspot at 0 % is punished on hit by 7 frames. The shorter reach (pick 2) sends him
    less far. A higher bkb would fix it, but that is a design change, not made.
  - Fixed: the Ronin's short-hop bair now lands (pick 6).
- **CPU matches, Ronin–Gladiator:** both plain 14–26 (was 13–27); Ronin spacing 21–19 (same).
- **Not run:** GUT. Tests that read the real move files may need new numbers: dash attack timing, smash lengths, the
  Gladiator's fsmash and bair positions.

## Pick 5

Hurtboxes that follow the pose are in `docs/later.md`.

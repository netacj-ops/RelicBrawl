# Hand-off: hitbox audit fixes (2026-12-10)

The owner asked to "audit all hitboxes". This also folds in attack audit items #25, #26, #56 and #59
(docs/supervision/audits/attack20_2026-12-10.md). The supervisor says these fixes need no owner OK.

The full report, contact sheets and frame-data table are in the side-session notes folder under
`hitbox_audit/` (REPORT.md). Scratch and tools: `D:/RelicBrawl-work/scratch/hitaudit/`.

## 1. Move data: copy over content/moves/

From the notes folder `hitbox_audit/proposed_moves/`, built on master 4414b9d:

| File | sha256 |
|---|---|
| katana.json | e5ea9553ddc324facc3d82b4f758e95f980482b2b5a58d1cb817590111016f65 |
| short_sword.json | f26f94dbb694254e3654a228cea0d4078ae3bad6fb8fd8eb7ace185510f64bfd |

If either file has changed on master since 4414b9d, tell me and I'll rebuild: `bladefit.py`, then `fixes.py`.

**What changes:**
- **Hitboxes onto the drawn blade:** 86 box points, listed in `bladefit.log`. A box whose drawing changes during
  its active frames becomes one entry per drawing, with the same id, so it still hits once. Size, damage, angle
  and timing are untouched.
- **Left as they are:** the moves where fitting cost gameplay in fighter_check, or where the drawing cannot carry
  the box:
  - Ronin: fair, bair, dash_attack, getup_attack.
  - Gladiator: jab1, jab2, fair, bair, fsmash, dsmash, getup_attack.
- **#25:** both down smash back hits reach a lying opponent.
  - Ronin id 2 is now (-8,-14) to (-16,-8), r 7; id 3 is at y -11, r 8.
  - Gladiator id 1 is at (-22,-10), r 10.
  - A lying fighter's top is y -12.
- **#26:** the point-blank gaps.
  - The Ronin's dsmash sourspot now starts at x 8, and fsmash's at x 3.
  - His jab1, jab2 and jab3 inner boxes now start at x 4-6. Held Attack from 0 px now lands the whole chain.
  - jab2's inner box r goes from 10 to 9, inside the band.

**Checked** with fighter_check, ronin vs gladiator, on a copy of master with these files (`check_ronin_prop.md`):
- **Failures:** 5, down from 10 on master. All 5 are design-band items:
  - the bair meteor angle 280;
  - getup_attack r 12 (both boxes);
  - the Ronin's short-hop bair, which cannot touch a standing fighter with the approved spike.

  These go into the band and test change below.
- **CPU matches:** both plain, Gladiator 27, Ronin 13 (master: 29, 11). Ronin spacing: 21 to 19 (master: 17 to 23).
- **Not run:** the GUT suite, which is yours to run after the copy.

**Suggested tests** (the audit's own suggestions):
- dsmash hits a KNOCKDOWN victim on both sides;
- every smash hits dx 1 to 20 in front;
- test_content over katana.json as well (audit #57), with the bair meteor and the getup r 12 as listed exceptions.

## 2. view/main.gd: the air dodge strip (#59)

Play the air dodge strip over the dodge's real length, as the rolls already do. One line, at about line 708:

```diff
-		S.ROLL_F, S.ROLL_B, S.SPOT_DODGE:  # a stale dodge is longer: its strip slows with it, as Ultimate's does (MVP §8.6)
+		S.ROLL_F, S.ROLL_B, S.SPOT_DODGE, S.AIR_DODGE:  # a stale dodge is longer: its strip slows with it, as Ultimate's does (MVP §8.6); an air dodge's strip spans its own length (47 neutral, 64-103 with a direction)
```

`Fighter._dodge_frames()` already returns the air dodge's length (`_air_dodge_length()` for a directional one).

Also update the AIR_DODGE row of docs/MVP.md (§ animation table, about line 2260) to: "Stretched to the dodge's
own length (47 frames neutral, 64 to 103 with a direction), like the rolls."

## 3. tools/art/fighter_check/check.py (#56), already edited, please commit

| File | sha256 |
|---|---|
| tools/art/fighter_check/check.py | 12cfdaa90aef3aa4f0aa0840587a7160127f2d9e4fcb595165093893cd6fe63b |

The patch skip test was `count(new) == 1`. It is now `new in text and old not in text`, because core/sim.gd
reads each fighter's moves in two places.

## 4. Left for the owner or later (REPORT.md has the details)

- **Getup attacks:** the back hit is not drawn on either fighter. Redraw, or drop the back hit.
- **Gladiator fsmash:** the drawn hit reaches about 21 px, against the data's 42. Redraw, or shrink the boxes.
- **Gladiator bair:** the boxes sit low behind him while the drawn thrust is at chest height. Place them by hand.
- **Frame data:** whiffs end 10 to 25 % sooner than Marth, Roy and Ike, and dash attack starts on frame 9-10
  against their 13-15. This is the owner's call.
- **Hurtboxes:** they do not follow the pose (core/fighter.gd HURT_STAND).
- **Ronin short-hop bair:** with the spike it cannot hit a standing fighter. The owner chooses between keeping it
  and a band change, or adding a low late box.

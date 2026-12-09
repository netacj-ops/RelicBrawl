# Knockdown and getup: the frames the Gladiator's drawings are made for (from the art session, 2026-12-09)

The owner: "the nocked out resting thing when you get hit hard is kind aclunky and your rested for to long".
Six new animations are in `art/frames/gladiator/gladiator.json`. The lengths are Ultimate's
(docs/research/parity/05_knockdown_tech.md, Mario's numbers where it is per fighter). Frame numbers count the way
content/moves does (the forward smash is active 14 to 17).

| Animation | Length | Loop | Rule it is drawn for |
|---|---|---|---|
| `knockdown` | 25 | no | The bound, frames 0-24: no actions. Its last drawing is the lying pose |
| `down_wait` | 80 | yes | Lying, from frame 25. Starts on the lying pose. Forced getup after 220 frames (`down_frames`) |
| `getup` | 29 | no | Intangible on 0-21 |
| `getup_roll_f` | 35 | no | Intangible on 0-20. Drawn in place; the sim moves him. Facing kept |
| `getup_roll_b` | 35 | no | Intangible on 0-21. The same, backward |
| `getup_attack` | 45 | no | Active 18-19 behind him, then 23-24 in front. Intangible 0-24 |

All frames here count from 0, as gladiator.json and content/moves do (final numbers from the coordinator,
research-checked: Ultimate, Mario face up; an earlier version of this note had Ultimate's count from 1).

Notes for the rules and the view:
- `getup_attack`'s timings are in art/anims/timings.json (short_sword), and its manifest entry has
  `"active": [[18, 19], [23, 24]]` and roles; every active frame shows a hit drawing. The first strike's drawings
  (frames 14 to 19) are drawn facing back, inside the art: do not flip him in the sim. Hitboxes (the
  coordinator's, world px, facing right, y up negative from the feet): two capsules, r 10, at y -10; behind
  x -25 to -8, in front x 8 to 25.
- In the rolls he is a tucked ball from about frame 5 to 20 and on his feet from 21. The art does not travel.
- He lies face up with his head behind him. There is one lying pose (no face-down set).
- A shield break's landing (BREAK_DOWN) can use `knockdown` then `getup` as it does now.
- If a length changes, tell the art session: `view/main.gd` can scale an animation over a different length, but
  the hit frames of `getup_attack` would move with it.

# Knockdown and getup: the frames the Gladiator's drawings are made for (from the art session, 2026-12-09)

The owner: "the nocked out resting thing when you get hit hard is kind aclunky and your rested for to long".
Six new animations are in `art/frames/gladiator/gladiator.json`. The lengths are Ultimate's
(docs/research/parity/05_knockdown_tech.md, Mario's numbers where it is per fighter). Frame numbers count the way
content/moves does (the forward smash is active 14 to 17).

| Animation | Length | Loop | Rule it is drawn for |
|---|---|---|---|
| `knockdown` | 25 | no | The bound: no actions. Its last drawing is the lying pose, so holding it still works |
| `down_wait` | 80 | yes | Lying, breathing. Starts on the lying pose. Forced getup after 220 frames (`down_frames`) |
| `getup` | 29 | no | Intangible on 1-22 (today's `getup_frames` 29 and `getup_invuln` 22) |
| `getup_roll_f` | 35 | no | Intangible on 1-19. Drawn in place; the sim moves him. He ends facing the way he faced |
| `getup_roll_b` | 35 | no | The same, backward |
| `getup_attack` | 45 | no | Active 19-20 behind him, then 24-25 in front. Intangible 1-25. Ultimate: 7 %, angle 48, BKB 80, KBG 48 |

Notes for the rules and the view:
- `getup_attack`'s manifest entry has `"active": [[19, 20], [24, 25]]` and roles; every active frame shows a hit
  drawing. The first hit's drawings (frames 15 to 20) are drawn facing back, inside the art: do not flip him in the
  sim. Hitbox places, in sim px from his ground point, facing forward: behind about x -22, y -12, r 9; in front
  about x 24, y -12, r 9 (the blade's tip is near the ground at about 30 px out on both). Measure them in the
  game before trusting them.
- In the rolls he is a tucked ball from about frame 5 to 20 and on his feet from 21. The art does not travel.
- He lies face up with his head behind him. There is one lying pose (no face-down set).
- A shield break's landing (BREAK_DOWN) can use `knockdown` then `getup` as it does now.
- If a length changes, tell the art session: `view/main.gd` can scale an animation over a different length, but
  the hit frames of `getup_attack` would move with it.

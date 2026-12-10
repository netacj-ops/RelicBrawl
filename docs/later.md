# Later: ideas kept out of v1

Ideas that are good but not in v1 (PLAN §13 is the v1 limit). Each says where it came from.

- **PvE bosses for Solo Run:** legends with invented names as Act finales in Solo Run only. The Warband Run stays PvP (PLAN §7.5).
- **Wager** (from PLAN §7.4, cut 2026-12-07): bet up to 100 Gold that you will place above a chosen player in the next round; win and get double back. Cut for v1 because it adds rules and UI to a 60 s Armoury.
- **Ghosts** (from PLAN §8.4, cut 2026-12-07): a knocked-out player keeps fighting as a Ghost who steals Gold from the leader. Cut because the Warband Run no longer knocks anyone out; could return as a mode variant.
- **Open trading** between players (PLAN §19 question 5): v1 has one Gift per Act instead.
- **Ranked matchmaking with strangers** (PLAN §0): would need dedicated servers or a strangers' lobby, moderation and reporting.
- **Interest on saved Gold** (TFT style, `docs/research/claude_r2.md` §A): a deeper economy decision, too slow for a 60 s Armoury.
- **Hurtboxes that follow the pose** (hitbox audit 2026-12-10, owner: "Yes, all six", pick 5 "later"): the fixed capsules in `core/fighter.gd` (`HURT_STAND`, `HURT_CROUCH`, `HURT_LIE`) do not move with the drawing, so a lunge's drawn front leg can be swept through without a hit and a sword can reach past the drawn body. Smallest version: a per-move forward shift of the body capsule on the active frames. Details: the audit's REPORT.md item 8 (side-session notes, `hitbox_audit/`).

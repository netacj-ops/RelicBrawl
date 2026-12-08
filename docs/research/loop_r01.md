# Research loop, round 1 (2026-12-07)

The loop: research what the game needs next and how to make it, then revise the plan, the rulebook and any built code. It runs until the owner stops it (PLAN §20).

This round looked for:
- the gaps in `smash_ultimate.md`: ledge getups, trump timing, missed techs, respawn, helpless landing lag, the DI angle;
- what M2's hit system needs from Ultimate: hitboxes, hurtboxes, angles, set knockback, projectiles, training mode.

## Found

All sources are SmashWiki, paraphrased.

- **Respawn** (`/Revival_platform`): after leaving the platform you are intangible for 120 frames, shrinking in proportion to how long you waited on it, to a minimum of 60. The platform lasts 5 s.
- **Hitboxes** (`/Hitbox`):
  - spheres and capsules;
  - when several hitboxes of one move touch, only the lowest ID counts;
  - each hitbox sweeps from last frame's position, so fast swings can't skip through a target; hurtboxes don't sweep;
  - Ultimate gives every hitbox a fixed set of properties (`smash_ultimate.md` §9).
- **Angles** (`/Angle`):
  - an angle flipper makes jabs, dash attacks, forward tilts, smashes and airs launch forward, and back airs backward;
  - angle 0 becomes 32° at 120+ KB, and slides grounded targets instead of tumbling them;
  - 368 is the pull-in angle for multi-hits.
- **Knockback** (`/Knockback`):
  - set knockback puts p = 10 and d = the set value into the formula;
  - launches between 70° and 110° hold fall speed at 1.8 during hitstun;
  - knockback is capped (summary).
- **Ledge attacks** (`/Edge_attack`): in Ultimate they are intangible until their hitboxes end.
- **Training mode** (`/Training_mode`): speeds including 1/4× and frame advance, a trajectory guide at 0, 50 and 100 %, fixed damage, a stale toggle, intangibility colours, CPU DI and SDI levels. No hitbox display.
- **DI:** Ultimate reuses Smash 4's DI (0.17 rad, about 10°). Taken as our value.

## Not found: next round tries other sources

- **Ledge getup frame data, trump stun, hang time above 100 %:** ultimateframedata keeps these in tabs a page fetch can't read. Try its raw data, other frame-data sites, or the per-move SmashWiki pages.
- **Helpless landing lag, missed-tech timings, rehit timers, respawn delay.**
- **Hurtbox sizes, stage sizes and blast zones in units.**

## Changed

- `core/fighter.gd`: respawn intangibility shrinks with time waited (`respawn_intangibility`), with a test. 32 tests pass.
- `COMBAT.md`:
  - §4.10: respawn;
  - §4.11: hitboxes and hurtboxes (new);
  - §6: training mode and dummy, from Ultimate's feature list.
- `smash_ultimate.md`:
  - §8: respawn;
  - §9: hitboxes (new);
  - §10: training mode (new);
  - §11: the updated missing list.

## Next round

1. Fill the missing list from other sources.
2. Research how to build the M1 live tuning panel in Godot, and the M2 hitbox pipeline: capsule tests in integer maths, the move-data format, the editor.
3. Look for tools that speed this up.

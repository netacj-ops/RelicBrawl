# Research loop, round 2 (2026-12-07)

What the round looked for: the Ultimate numbers round 1 left missing (ledge getups, helpless landing lag, tech), and how other platform-fighter tools structure move data, fixed point and rollback debugging, for M2.

## Found: Ultimate numbers

| What | Value | Source |
|---|---|---|
| Neutral getup from a ledge | 34 frames, intangible 1–33 (Mario and Marth) | [ufd stats](https://ultimateframedata.com/stats), Ledge Stats |
| Ledge roll | 45 frames, intangible 1–25 (Mario), 1–27 (Marth) | same |
| Ledge jump | 14 frames, intangible 1–12 | same |
| Ledge attack | 55 frames, intangible 1–26 (Mario) or 1–25 (Marth), −22 / −23 on shield; hits on the last 3 intangible frames (page note, so the frames are inferred); 9 % | same; damage from [SmashWiki Mario](https://www.ssbwiki.com/Mario_(SSBU)) |
| Getup attacks from the floor | 7 % front and back, 5 % trip; no frame data found | SmashWiki Mario and [Marth](https://www.ssbwiki.com/Marth_(SSBU)) |
| Helpless landing lag | Per up special: Marth 24 (raised from 20), Mario probably 30 (unlabeled column) | SmashWiki Marth, [ufd Marth](https://ultimateframedata.com/marth), [ufd Mario](https://ultimateframedata.com/mario) |
| Up special intangibility | Mario 3–6; Marth 4–5 per ufd, frame 1 per SmashWiki (conflict) | same |
| Rolls | Forward 4–15 of 29, back 5–16 of 34: confirmed | ufd stats |
| Spot dodge | Intangible 3–17 of 25, or 20 when cancelled; replaces 3–16 of 24 | ufd stats |
| Tech and missed tech timings | Still not found | — |

## Found: how other tools do it

- **Rivals of Aether Workshop** ([attack grid](https://www.rivalsofaether.com/workshop/attack-grid-indexes/), [hitbox grid](https://www.rivalsofaether.com/workshop/hitbox-grid-indexes/)): data in two scopes, the attack (category, landing lag, window count) and each window (length, speed, invulnerability, cancel frame, whiff lag). Each hitbox is a record naming its window, a start frame in that window and a lifetime, with a shape, priority, group (one hit per group per target) and an optional parent hitbox it copies fields from. Values set this way only apply when the hitbox is created. Our move JSON (PLAN §12.4) already uses windows; we take the fixed-at-creation rule and keep Ultimate's ID rule and once-per-move hits instead of Rivals' priority numbers.
- **SG Physics 2D** ([GitLab](https://gitlab.com/snopek-games/sg-physics-2d), MIT): a Godot 4 GDExtension for deterministic 2D collision; rectangles, circles, capsules and convex polygons; fixed point as 64-bit integers with 16 fractional bits, add and subtract as plain integers, `mul` / `div` helpers, no float conversion during play. We don't adopt it (our collision is a few capsule tests in GDScript and a native binary per platform adds risk), but `core/fixed.gd` copies its 16-bit convention.
- **Godot Rollback Netcode** ([GitLab](https://gitlab.com/snopek-games/godot-rollback-netcode), MIT): the main README still shows Godot 3 calls (round 1 found a Godot 4.2 port in the Asset Library). Useful ideas: a debug setting that forces rollbacks every tick, and a Log Inspector that records each frame's state and inputs and jumps to the first mismatch. Our SyncTest gets the same: a JSON log per frame and a diff that names the first differing field.
- **FrayTools** (Fraymakers): every documentation URL failed (404 or DNS). Not read.
- **Fixed-point GDScript libraries**: the Godot Asset Library lists none.

## Changed

- `core/fighter.gd`: getups use Ultimate's timings (climb 34, roll 45) and set their own intangibility (33, 25); the ledge jump is a new `LEDGE_JUMP` state, 14 frames with 12 intangible, then the fighter acts in the air; a finished getup acts on its last counted frame, like landing lag. New test: `test_getups_take_ultimates_frames_and_are_intangible_for_them` (33 tests, all passing).
- `docs/research/smash_ultimate.md` §3, §4, §6, §11; `docs/COMBAT.md` §4.2, §4.3, §4.8, §6, §7; `docs/PLAN.md` §3.5, §12.2, §12.4, §14, §20.

## Next round

- Tech and missed-tech timings, trump timing, hang time above 100 %, rehit timers, respawn delay (reference §11).
- What M1's live tuning panel should look like, from other games' debug tools.
- Hurtbox sizes and fighter height in Ultimate units, for M2 hurtboxes.

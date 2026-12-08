# boxes-data: Ultimate parity fixes for docs/MVP.md

Proposal of the boxes-data part. It owns §3.1, §3.2, §8.3 and §8.6, the hit-detection parts of §5 (as notes for the hits part), the hurtbox helpers of §8.1, and Track B's tests in §10. One editor applies every part's file to `docs/MVP.md`.

Sources, by short name:
- **09**: `docs/research/parity/09_boxes_clank.md` (hitboxes, hurtboxes and protection; SmashWiki pages and Ultimate's script constants).
- **02**: `docs/research/parity/02_hit_maths.md` (the corrected hit maths that the hits part brings).
- **01**: `docs/research/parity/01_controls_input.md`.
- **Bands**: my scan of 20 sword fighters in a public datamine of Ultimate 13.0.1 (github.com/rubendal/ssbu: each fighter's move scripts and motion list). The fighters: Byleth, Chrom, Cloud, Corrin, Dark Pit, Hero, Ike, Link, Lucina, Marth, Meta Knight, Mii Swordfighter, Mythra, Pit, Pyra, Roy, Sephiroth, Shulk, Toon Link, Young Link. Launching hitboxes only. A radius in px is Ultimate's size × 2.092. The data is SURE; reading the motion's cancel frame as the FAF is LIKELY (it may be off by 1).
- **Model**: my reference model of 02's rules. It uses floats; with the old rules it gives MVP's old columns within 1. Every KO % and frame figure below comes from it.

Units: 1 u = 2.092 px = 535.6 sub-pixels. Ultimate's frame N is our frame N − 1. Ultimate's first actionable frame (FAF) is our `iasa` + 1.

No existing test changes: none of the 46 reads a hitbox or a hurtbox.

---

## A. Owned subsections

### A.1 §3.1: replace the whole subsection with this

### 3.1 `content/moves/short_sword.json`

| Field | Where | Meaning |
|---|---|---|
| `class` | top | `"short_sword"` |
| `version` | top | `1` |
| `moves` | top | One entry per move name. Exactly the 15 names in §1.1 |
| `kind` | move | `"jab"`, `"tilt"`, `"dash"`, `"smash"` or `"aerial"`. Decides ground or air, and the shieldstun factor |
| `len` | move | Total frames. The move shows frames 0 to `len − 1` |
| `iasa` | move | The first frame on which you can act instead. After the last hitbox frame, at most `len`. Ultimate's first actionable frame (FAF) is `iasa + 1` |
| `hitboxes` | move | A list, in `id` order, and by `from` within one `id` |
| `charge` | smash only | The frame the move waits on while charging. Before the first hitbox frame |
| `next`, `next_from` | jab1, jab2 | The move that a waiting Attack or Smash press, or Attack held, starts, and from which frame, once this jab has hit a fighter or a shield |
| `next_from_whiff` | jab1, jab2, optional | The same frame for a jab that has hit nothing yet (`hit_mask == 0`). Ultimate opens the combo later after a miss. Missing: `next_from` |
| `landing_lag` | aerial only | Landing lag in frames when you land during the move |
| `autocancel_before`, `autocancel_from` | aerial only | Landing on a frame below the first, or at or above the second, gives normal landing lag |
| `movement` | optional | A list of `{from, to, vx}`. On those frames the fighter's ground speed is set to `vx` forward, in sub-pixels per frame (256 = 1 px per frame). After the last of them the fighter slows by traction, as in any attack |

| Hitbox field | Meaning |
|---|---|
| `id` | 0 to 7. When several of the move's hitboxes touch one fighter on the same frame, the lowest `id` wins. Two entries may share an `id` if their frames do not overlap: the later one is the same hitbox, changed (a late hit, written the way Ultimate writes it). It sweeps on from the earlier one |
| `from`, `to` | First and last frame it is out, counting from 0 |
| `x`, `y`, `r` | Centre and radius in whole pixels, from the fighter's feet. `x` is forward (mirrored when facing left). `y` is negative upward |
| `x2`, `y2` | Optional, both or neither. A second centre: the hitbox is then a capsule, every point within `r` of the line from (`x`, `y`) to (`x2`, `y2`). Ultimate's stretched hitbox. It never sweeps |
| `damage` | Tenths of a percent. 150 = 15.0 % |
| `angle` | Degrees, relative to the direction that `flip` picks: 0 forward, 90 up, 180 backward, 270 down. 361 = the Sakurai angle |
| `bkb`, `kbg` | Base knockback and knockback growth, as in Ultimate |
| `hitlag` | Hitlag multiplier in hundredths. 100 = ×1 |
| `flip` | Which way is forward for `angle` (Ultimate's flipper). `"F"`: the way the attacker faces. `"B"`: the other way. `"POS"`: away from the attacker, by where the two fighters stand; the way he faces when both stand at the same `x` |
| `tags` | Words for the view only (`sweetspot`, `sourspot`, `late`, `meteor`, `back`). The sim ignores them |

**Shape and sweep.** A hitbox is a circle, or a capsule when it has `x2` and `y2`. On each frame it also covers the line from where it was on the attacker's previous frame of the same move to where it is now. This is Ultimate's hitbox interpolation: a fast hitbox cannot jump past a fighter between two frames. A hitbox does not sweep on its first frame, and a stretched one never does. Hurtboxes never sweep. §5 gives the exact rules.

**The file must agree with `art/anims/timings.json`** for `classes.short_sword`, because the animations were made to those numbers:
- `len` is the same.
- The frames covered by the hitboxes, joined together, are exactly the `active` windows.
- `charge` is the same.

`tests/core/test_content.gd` checks this for every move (§10). To change a timing, change `timings.json` first, then this file, then the animation.

Frame numbers count from 0. Ultimate counts from 1. So `"from": 14` is "frame 15" in Ultimate's words, and `"iasa": 44` is Ultimate's FAF 45.

**Full example** (four moves written out; they show every field except `x2` and `y2`, which no shipped move uses):

```json
{
  "class": "short_sword",
  "version": 1,
  "_note": "Frames count from 0. Damage in tenths of a percent. x forward, y up is negative, whole pixels from the feet. Hitboxes in id order; the lowest id wins. Must agree with art/anims/timings.json.",
  "moves": {
    "jab1": {
      "kind": "jab", "len": 18, "iasa": 18, "next": "jab2", "next_from": 8, "next_from_whiff": 13,
      "hitboxes": [
        {"id": 0, "from": 4, "to": 5, "x": 12, "y": -24, "r": 8, "damage": 25, "angle": 361, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []},
        {"id": 1, "from": 4, "to": 5, "x": 22, "y": -24, "r": 7, "damage": 25, "angle": 180, "bkb": 25, "kbg": 15, "hitlag": 100, "flip": "F", "tags": []}
      ]
    },
    "dash_attack": {
      "kind": "dash", "len": 36, "iasa": 34,
      "movement": [{"from": 0, "to": 9, "vx": 900}],
      "hitboxes": [
        {"id": 0, "from": 8, "to": 9, "x": 18, "y": -20, "r": 10, "damage": 90, "angle": 55, "bkb": 60, "kbg": 50, "hitlag": 100, "flip": "F", "tags": []},
        {"id": 0, "from": 10, "to": 11, "x": 18, "y": -20, "r": 9, "damage": 60, "angle": 60, "bkb": 40, "kbg": 50, "hitlag": 100, "flip": "F", "tags": ["late"]}
      ]
    },
    "fsmash": {
      "kind": "smash", "len": 46, "iasa": 44, "charge": 6,
      "hitboxes": [
        {"id": 0, "from": 14, "to": 17, "x": 30, "y": -22, "r": 9, "damage": 150, "angle": 361, "bkb": 30, "kbg": 58, "hitlag": 100, "flip": "F", "tags": ["sweetspot"]},
        {"id": 1, "from": 14, "to": 17, "x": 15, "y": -22, "r": 9, "damage": 120, "angle": 361, "bkb": 45, "kbg": 44, "hitlag": 100, "flip": "F", "tags": ["sourspot"]}
      ]
    },
    "nair": {
      "kind": "aerial", "len": 40, "iasa": 38, "landing_lag": 7, "autocancel_before": 4, "autocancel_from": 30,
      "hitboxes": [
        {"id": 0, "from": 5, "to": 8, "x": 0, "y": -20, "r": 16, "damage": 80, "angle": 361, "bkb": 30, "kbg": 60, "hitlag": 100, "flip": "POS", "tags": []},
        {"id": 0, "from": 9, "to": 20, "x": 0, "y": -20, "r": 14, "damage": 50, "angle": 361, "bkb": 20, "kbg": 50, "hitlag": 100, "flip": "POS", "tags": ["late"]}
      ]
    }
  }
}
```

### A.2 §3.2: replace the whole subsection with this

### 3.2 The short sword's numbers (Track B writes exactly these)

Every number sits inside the band of Ultimate's 20 sword fighters for that move. §10 (`test_moves_sit_in_the_sword_bands`) lists the bands and their source. Where a value sits inside its band is our pick, never one fighter's set. The class is fast, short and light-hitting (PLAN §5.2).

| Move | kind | len | iasa | FAF (Ultimate) | charge | next / next_from / next_from_whiff | landing_lag | autocancel before / from | Hits on (Ultimate's count) |
|---|---|---|---|---|---|---|---|---|---|
| jab1 | jab | 18 | 18 | 19 | | jab2 / 8 / 13 | | | 5 |
| jab2 | jab | 20 | 18 | 19 | | jab3 / 8 / 13 | | | 5 |
| jab3 | jab | 30 | 30 | 31 | | | | | 6 |
| ftilt | tilt | 30 | 26 | 27 | | | | | 9 |
| utilt | tilt | 28 | 25 | 26 | | | | | 7 |
| dtilt | tilt | 24 | 19 | 20 | | | | | 7 |
| dash_attack | dash | 36 | 34 | 35 | | | | | 9 |
| fsmash | smash | 46 | 44 | 45 | 6 | | | | 15 |
| usmash | smash | 44 | 42 | 43 | 5 | | | | 12 |
| dsmash | smash | 46 | 41 | 42 | 4 | | | | 9 |
| nair | aerial | 40 | 38 | 39 | | | 7 | 4 / 30 | 6 |
| fair | aerial | 36 | 34 | 35 | | | 9 | 5 / 28 | 8 |
| bair | aerial | 36 | 34 | 35 | | | 10 | 6 / 28 | 9 |
| uair | aerial | 34 | 30 | 31 | | | 8 | 4 / 26 | 7 |
| dair | aerial | 46 | 44 | 45 | | | 14 | 6 / 36 | 13 |

`jab1`'s FAF is 19, one frame under the sword fighters' lowest (20). Its `len` of 18 is fixed by `timings.json`, and `iasa` cannot pass `len`. A `len` of 20 is the owner's call: it means two more animation frames.

`movement`, three moves:
- `dash_attack`: `[{"from": 0, "to": 9, "vx": 900}]` (the slide).
- `jab2`: `[{"from": 0, "to": 2, "vx": 256}]` and `jab3`: `[{"from": 0, "to": 3, "vx": 256}]` (a small step in, 3 and 4 px, so the combo follows the target).

`fsmash`'s `iasa` is 44, `usmash`'s 42 (FAF 43, the sword fighters' lowest) and `dsmash`'s 41. A missed smash leaves 27, 27 and 23 frames after its last hitbox frame, so it stays punishable. `usmash`'s sweetspot has `bkb` 40 and its sourspot `kbg` 75, so a landed `usmash` still leaves the attacker free before the fighter he hit can answer (§14, target 4). `utilt` has `bkb` 48 for the same reason: with its `iasa` of 25 it keeps the 6 free frames of §14, target 5.

Hitboxes, in file order. `hitlag` is 100 for all but `jab3` (150). The last two columns are for information, from the reference model with the hit maths of §6: knockback on a weight-100 fighter at 0, 50 and 100 % before the hit, and the lowest % that KOs with no input from the victim (hit at centre stage / hit 5 px in from the ledge, toward the near blast zone).

| Move | id | from-to | x | y | r | damage | angle | bkb | kbg | hitlag | flip | tags | KB at 0 / 50 / 100 % | KO % centre / ledge |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| jab1 | 0 | 4-5 | 12 | -24 | 8 | 25 | 361 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab1 | 1 | 4-5 | 22 | -24 | 7 | 25 | 180 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab2 | 0 | 4-5 | 9 | -24 | 9 | 25 | 361 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab2 | 1 | 4-5 | 20 | -24 | 8 | 25 | 180 | 25 | 15 | 100 | F | | 28 / 30 / 33 | never |
| jab3 | 0 | 5-7 | 10 | -24 | 10 | 50 | 361 | 50 | 55 | 150 | F | | 61 / 75 / 89 | 296 / 149 |
| jab3 | 1 | 5-7 | 25 | -24 | 8 | 50 | 361 | 50 | 55 | 150 | F | | 61 / 75 / 89 | 296 / 149 |
| ftilt | 0 | 8-10 | 27 | -22 | 8 | 90 | 361 | 40 | 55 | 100 | F | | 54 / 75 / 97 | 206 / 112 |
| ftilt | 1 | 8-10 | 13 | -22 | 8 | 90 | 361 | 40 | 55 | 100 | F | | 54 / 75 / 97 | 206 / 112 |
| utilt | 0 | 6-10 | 4 | -46 | 10 | 65 | 88 | 48 | 70 | 100 | POS | | 63 / 85 / 106 | 252 (top) |
| utilt | 1 | 6-8 | 14 | -32 | 8 | 65 | 88 | 48 | 70 | 100 | POS | | 63 / 85 / 106 | 252 (top) |
| dtilt | 0 | 6-8 | 13 | -6 | 7 | 60 | 70 | 40 | 60 | 100 | POS | | 53 / 70 / 87 | 365 / 301 |
| dtilt | 1 | 6-8 | 26 | -5 | 7 | 60 | 70 | 40 | 60 | 100 | POS | | 53 / 70 / 87 | 365 / 301 |
| dash_attack | 0 | 8-9 | 18 | -20 | 10 | 90 | 55 | 60 | 50 | 100 | F | | 73 / 92 / 112 | 241 / 121 |
| dash_attack | 0 | 10-11 | 18 | -20 | 9 | 60 | 60 | 40 | 50 | 100 | F | late | 51 / 65 / 79 | never / 273 |
| fsmash | 0 | 14-17 | 30 | -22 | 9 | 150 | 361 | 30 | 58 | 100 | F | sweetspot | 51 / 86 / 121 | **130 / 72** |
| fsmash | 1 | 14-17 | 15 | -22 | 9 | 120 | 361 | 45 | 44 | 100 | F | sourspot | 58 / 80 / 102 | 192 / 100 |
| usmash | 0 | 11-15 | 5 | -46 | 13 | 130 | 88 | 40 | 80 | 100 | POS | sweetspot | 66 / 109 / 151 | **122 (top, anywhere)** |
| usmash | 1 | 11-13 | 16 | -28 | 9 | 110 | 80 | 45 | 75 | 100 | POS | sourspot | 66 / 101 / 136 | 152 (top) |
| dsmash | 0 | 8-10 | 22 | -6 | 9 | 110 | 30 | 50 | 52 | 100 | POS | | 65 / 89 / 113 | 148 / 68 |
| dsmash | 1 | 16-18 | -22 | -6 | 9 | 120 | 30 | 50 | 50 | 100 | POS | back | 65 / 90 / 115 | 142 / 65 |
| nair | 0 | 5-8 | 0 | -20 | 16 | 80 | 361 | 30 | 60 | 100 | POS | | 44 / 66 / 87 | 230 / 136 |
| nair | 0 | 9-20 | 0 | -20 | 14 | 50 | 361 | 20 | 50 | 100 | POS | late | 30 / 43 / 55 | never / 289 |
| fair | 0 | 7-10 | 24 | -16 | 12 | 95 | 361 | 30 | 65 | 100 | F | | 47 / 73 / 100 | 180 / 104 |
| fair | 1 | 7-10 | 11 | -22 | 9 | 95 | 361 | 30 | 65 | 100 | F | | 47 / 73 / 100 | 180 / 104 |
| bair | 0 | 8-11 | -24 | -15 | 12 | 110 | 38 | 30 | 72 | 100 | B | | 51 / 84 / 117 | 138 / 78 |
| bair | 1 | 8-11 | -11 | -22 | 9 | 110 | 38 | 30 | 72 | 100 | B | | 51 / 84 / 117 | 138 / 78 |
| uair | 0 | 6-10 | 2 | -48 | 11 | 80 | 85 | 30 | 75 | 100 | POS | | 48 / 75 / 101 | 230 (top) |
| dair | 0 | 12-13 | 4 | 6 | 9 | 120 | 270 | 20 | 80 | 100 | POS | meteor | 44 / 84 / 124 | spikes off stage from about 40 |
| dair | 1 | 12-16 | 4 | -2 | 9 | 90 | 60 | 30 | 70 | 100 | POS | | 48 / 75 / 102 | 238 / 148 |

What this gives in play (every figure is from the reference model; §14 lists the ones a playtest checks):
- **Jabs.** The near hitbox of `jab1` and `jab2` uses the Sakurai angle. On the ground at this knockback that is 0, so the target slides 8 to 12 px away. The tip (id 1) uses 180 and pulls him in by as much, as many of Ultimate's sword jabs do. `jab2` and `jab3` step in. So J, J, J lands all three hits from every distance at which the first jab touches (0 to 35 px), at 0 to 180 %. A jab leaves 10 to 13 frames of hitstun, and the next jab hits 8 or 9 frames later. After a jab that hit nothing, the next one starts only from frame 13 (`next_from_whiff`).
- **Tilts** pop the target up a little. `dtilt` leaves you free 8 frames before the target at 0 %, 12 at 30 %, 16 at 60 %; `utilt` 6, 11 and 16; and by then the hit has carried the target less than 20 px sideways. So `dtilt` → jab or `utilt`, `utilt` → `utilt`, and from 30 % `utilt` → jump → `uair` are real combos. `utilt` and `usmash` reach a fighter standing on a low platform.
- **Aerials** are the main way in. `nair` is out on frame 6 and lasts, `fair` reaches furthest, `bair` is the strong one, `uair` juggles, `dair` spikes on its first two frames. `fair` and `bair` sit low (centre 15 or 16 px above the feet, radius 12), so a rising short-hop aerial, the thing Jump + Attack gives, hits a standing fighter (§14, target 2).
- **Smashes** are the KO moves and cost 23 or more frames if they miss. `usmash`'s sweetspot catches a standing fighter up to 19 px in front; further out the sourspot hits.
- **Low %.** Almost no hit leaves the attacker open to the fighter he just hit. The exception is `fsmash` at 0 to 5 %: the slide of §6 carries the target only 26 to 33 px, so he can dash back and jab before the attacker is free. That is an owner decision (§14, target 4). The next worst cases on a fresh fighter: the `usmash` sweetspot and sourspot (free 5 frames after the target, who is in the air beside him and needs 6 for his fastest aerial), the late hit of `dash_attack` (4 frames, target 24 px further away) and `dsmash` front (8 frames, 68 px).

**About KO %.** With no input from the victim:

| Move | Centre stage | 5 px from the ledge | With the best DI |
|---|---|---|---|
| `fsmash` sweetspot | 130 | 72 | 140 / 80 |
| `fsmash` sweetspot, full charge | 86 | 43 | |
| `usmash` sweetspot (off the top) | 122 from the floor, 108 from a low platform, 91 from the top platform | same | 125 |
| `dsmash` front / back | 148 / 142 | 68 / 65 | 162 / 156 and 78 / 75 |
| `bair` | 138 | 78 | 149 / 86 |
| `dair` spike on a fighter off stage | from about 40 (under 20 he can still jump back). Not re-run with §6's corrected maths; its knockback moved by 1 or 2 points | | |

"The best DI" is the DI and LSI of §6, which work on tumble launches only. The CPU and a new player do not DI, so the first columns are what the owner will see: a Life usually ends between 65 and 150 %, around 105 on average. `docs/COMBAT.md` §7 asks for 100 to 150 % "sideways from the ledge" too. On this stage that cannot hold together with the centre: the ledge is half as far from the blast zone as the centre, so a ledge KO always comes at a bit over half of the centre's %. The centre is the one this spec meets (and what the test of §10 checks). To make every KO later, lower `launch_rate` or move the blast zones out, both on the panel; the off-screen arrows (§2.5) keep a fighter readable out there.

**Example 2 of §6.8** uses a hitbox with angle 361, bkb 25, kbg 20. It is a correct example of a weak Sakurai-angle hit that slides, but it is **not a shipped hitbox** (`jab1`'s near hitbox has kbg 15). A test that needs it (`test_jab_slide_matches_example_2`) builds it in the test: copy the fixture's dictionary and give `jab1`'s hitboxes those numbers. Examples 1 and 3 use `fsmash` id 0 as shipped. Example 4 used `usmash` id 0 with bkb 35; the shipped one now has 40, so Example 4 uses 40 or builds its hitbox the same way (the hits part's call).

### A.3 §5: hit detection (notes for the hits part to paste into §5)

These replace the second and third bullets under step 4's "For each other fighter T", and the paragraphs "Hurtbox" and "Overlap test". Applying a hit (step 5) stays the hits part's. "Timing of one hit" does not change.

Step 4, under "For each other fighter T (never A himself), player 1 first":
- Skip if A's `hit_mask` already has T's bit (one hit per target per move).
- Skip if T is OUT or RESPAWN.
- Take `hitboxes(A)` in order (lowest `id` first). For each, try T's hurtboxes (`T.hurtboxes()`) in order: body, legs, head. Skip an intangible one (status 2). The first hitbox that touches one (`Combat.touches()`, below) is the hit, and that hurtbox is the hit's `part`. At most one hit per pair per frame. A glancing touch is no touch: the next pair is tried, and nothing is used up.
- **Record everything the hit needs from A, now** (as today), plus the `part`.

**Hurtboxes.** Every fighter has three: body, legs and head. Each is a capsule (every point within `r` of a line) with its own status. (Ultimate gives every fighter several hurtboxes, each with a part and a status: 09.) Pixels from the feet, `x` forward (mirrored when facing left), `y` negative upward:

| Posture | body | legs | head | r | Used in |
|---|---|---|---|---|---|
| Stand | (0, −14) to (0, −26) | (0, −7) to (0, −14) | (0, −26) to (0, −33) | 7 | Every state not below |
| Crouch | (0, −11) to (0, −20) | (0, −7) to (0, −11) | (0, −20) to (0, −25) | 7 | CROUCH |
| Lie | (−9, −6) to (4, −6) | (4, −6) to (15, −6) | (−17, −6) to (−9, −6) | 6 | KNOCKDOWN (his head behind him) |

- Standing, the three fill the old 14 × 40 body box, with rounded corners. Crouching he is 32 px tall. Lying he is 12 px tall and 44 px long.
- The sizes are our pick, on the drawn body: Ultimate's hurtbox sizes were not found (09).
- Status: 0 normal, 1 invincible, 2 intangible. In wave 1 all three share one: 2 when `intangible()`; 1 when `invincible()`, if §4.2 has it; else 0. What a touched invincible hurtbox does is step 5's (09: the hit connects, the attacker gets his hitlag, the hit is used up, nothing else happens).
- Hurtboxes never sweep.

**Hitboxes.** `hitboxes(A)` gives each hitbox that is out on A's `state_frame`, in file order, as a capsule from (ax, ay) to (bx, by) with radius `r × 256`, in sub-pixels, world space:
- (ax, ay) is its centre now: `A.x + A.facing × x × 256`, `A.y + y × 256`.
- With `x2`, `y2`: (bx, by) is that second centre, worked out the same way.
- Else, if it sweeps, (bx, by) is the centre it had on A's previous frame. That is the entry with the same `id` that was out on frame `_f0`, placed with `_x0`, `_y0` and `_facing0` (§4.6, step 0). It sweeps only if `_move0 == move`, `state_frame − _f0` is 0 or 1, such an entry exists (so never on its first frame), that entry is not stretched, and the two centres are at most `SWEEP_MAX` = 32768 sub-pixels (128 px) apart on each axis (so a teleport draws no line).
- Else (bx, by) = (ax, ay): a circle.
- A frozen attacker has the same centre twice, so his hitboxes are circles. They stay out.

**Touch test** (`Combat.touches(hit, hurt) -> bool`), in integers:
1. Grow each capsule's line box by its radius. If the two boxes do not overlap: no touch.
2. Work relative to the hurtbox's first point, in units of 8 sub-pixels: take every difference in sub-pixels first, then divide it by 8 (cutting toward zero, so left and right mirror).
3. `R = (hit.r + hurt.r − 54) / 8`. 54 sub-pixels is 0.1 u. A touch shallower than that is a **glancing blow** (Ultimate): it counts as no touch.
4. They touch if the two lines cross, or if an end of either line is within `R` of the other line.
   - "Within", for a point P and the line from A to B: `d = B − A`, `w = P − A`, `t = w·d`, `L2 = d·d`. If `L2 == 0` or `t <= 0`: `w·w <= R²`. If `t >= L2`: `|P − B|² <= R²`. Else: `w·w × L2 − t² <= R² × L2`. No division, no square root.
   - "Cross": the two ends of each line lie strictly on opposite sides of the other line (their cross products have opposite signs).
5. Every product in plain `int`. With the loader's limits (§8.3) and `SWEEP_MAX`, the largest is under 10^18.

**Touch point** (the hit event's `x`, `y`): the hitbox's centre now, clamped into the touched hurtbox's box (its line's box grown by its radius).

### A.4 §8.1: the hurtbox rows

Replace the `hurtbox()` row with:

| Name | Type | Meaning |
|---|---|---|
| `hurtboxes()` | Array[PackedInt32Array] | Three capsules, in the order body, legs, head: `[ax, ay, bx, by, r, part, status]`, sub-pixels, world space. `part` 0 body, 1 legs, 2 head. `status` 0 normal, 1 invincible, 2 intangible. The posture follows the state (§5, Hurtboxes). Reads saved fields only |

Only if the hits part takes invincibility (D.1, question 3), add:

| Name | Type | Meaning |
|---|---|---|
| `invincible()` | bool | Hits on him connect and freeze the attacker, and do nothing else (§5). True in the respawn protection after he leaves the platform (Ultimate) |

### A.5 §8.3: replace the whole subsection with this

### 8.3 `Moves` (`core/moves.gd`)

```gdscript
class_name Moves
const PATH := "res://content/moves/short_sword.json"
const NAMES: PackedStringArray = ["jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack",
    "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair"]   # the index is the move id
enum Kind { JAB, TILT, DASH, SMASH, AERIAL }
enum Flip { F, B, POS }           # "F", "B", "POS" in the JSON

var list: Array[Move]             # 15 moves by id, or empty
var errors: PackedStringArray     # empty = good

static func from_file(path: String = PATH) -> Moves    # never crashes; problems go in errors
static func from_dict(data: Dictionary) -> Moves       # the parsed JSON; tests use this
static func id_of(move_name: String) -> int            # -1 if unknown
func is_empty() -> bool
func get_move(id: int) -> Move

class Move:
    var id: int; var name: String; var kind: int; var len: int; var iasa: int
    var charge: int             # -1 if none
    var next: int               # move id, -1 if none
    var next_from: int          # after this jab hit a fighter or a shield
    var next_from_whiff: int    # after a miss; equals next_from when the file has none
    var landing_lag: int; var autocancel_before: int; var autocancel_from: int
    var hitboxes: Array[Hitbox] # file order: by id, then by first
    var movement: Array[Vector3i]   # (from, to, vx)

class Hitbox:
    var id: int                     # 0 to 7; the lowest wins; repeats for a late hit
    var first: int; var last: int   # "from" and "to" in the JSON
    var x: int; var y: int; var r: int
    var x2: int; var y2: int        # the second centre of a stretched hitbox; equal to x, y if none
    var damage: int; var angle: int; var bkb: int; var kbg: int; var hitlag: int
    var flip: int                   # Flip
    var tags: PackedStringArray
```

The loader checks, and names the move and field in each error:
- all 15 names and no others; whole numbers;
- `0 ≤ from ≤ to < len`; last hitbox frame `< iasa ≤ len`; `angle` 0 to 359 or 361; `charge` before the first hitbox; aerials have the three landing fields;
- `next` is a known move and `next_from < iasa`; `next_from_whiff` only with `next`, and `next_from ≤ next_from_whiff < iasa`;
- every hitbox has an `id` from 0 to 7 and a `flip` of `"F"`, `"B"` or `"POS"`;
- the list is in `id` order, and by `from` within one `id`; two entries with the same `id` share no frame;
- `x2` and `y2` come together, and are not both equal to `x` and `y`.

If `errors` is not empty, `list` is empty.

It also keeps every number inside these limits, so no formula of §5 or §6 can overflow or divide by zero, whatever the owner types: `len` 1 to 300; `damage` 0 to 999; `bkb` 0 to 300; `kbg` 0 to 300; `hitlag` 0 to 300; `x`, `y`, `x2` and `y2` −200 to 200; `r` 1 to 100; `landing_lag` 1 to 60; `movement` `vx` −4000 to 4000.

A `Moves` object never changes after it is loaded. Several sims may share one.

### A.6 §8.6: replace the whole subsection with this

### 8.6 State to animation

Names are from `art/anims/timings.json` (`warrior_anims`, `shared_anims`, `grab_anims`). The frame to show is `state_frame` unless noted. A missing animation shows the rest pose, as today.

| State | Animation | Note |
|---|---|---|
| IDLE | `idle` | `victory` instead when `sim.winner()` is this fighter |
| WALK | `walk` | |
| DASH, RUN | `run` | |
| RUN_TURN | `skid` | |
| CROUCH | `crouch` | |
| JUMPSQUAT | `jumpsquat` | |
| AIR | `jump` rising, `fall` falling | `double_jump` when rising with no air jump left |
| LANDING | `landing_lag` when `land_lag > tuning.landing_frames` (an aerial's or an air dodge's landing lag), else `land` | `landing_lag`: frame = `state_frame × 12 / land_lag` |
| TRUMPED | `tumble` | |
| LEDGE_HANG | `ledge_hang` | |
| LEDGE_CLIMB | `ledge_climb` | |
| LEDGE_ROLL | `ledge_roll` | |
| LEDGE_JUMP | `jump` | |
| RESPAWN | `idle` | |
| OUT | (hidden) | |
| ATTACK, AIR_ATTACK | `Moves.NAMES[f.move]` | Pass `f.charging()` as the players' `charging` argument |
| SHIELD, SHIELD_STUN | `shield` | Plus the shield bubble (§11, Track D) |
| SHIELD_DROP | `idle` | |
| SHIELD_BREAK | `shield_break` | Frame = `mini(state_frame, 39)`: its last frame, a limp hang, holds until he lands |
| DIZZY | `dizzy` | |
| ROLL_F | `roll_f` | |
| ROLL_B | `roll_b` | |
| SPOT_DODGE | `spot_dodge` | |
| AIR_DODGE | `air_dodge` | |
| HITSTUN | `hit` | While `hitlag > 0`, shake the sprite 1 px side to side |
| TUMBLE | `tumble` | Same shake |
| KNOCKDOWN | `knockdown` | A loop of 30; its first pass is the settle after the fall |
| GETUP | `getup` | Frame = `state_frame × 30 / getup_frames`: stretched to the state's length |

If another part adds these states, they show:

| State | Animation | Note |
|---|---|---|
| TEETER | `teeter` | A loop |
| A helpless fall | `helpless` | A loop |
| GRABBED (held, pummelled or thrown) | `grabbed` | A loop |
| The grab, the pummel, the four throws | `grab`, `pummel`, `fthrow`, `bthrow`, `uthrow`, `dthrow` | |
| Any other new state | `idle` on the ground, `fall` in the air | Until it gets its own row |

The 15 move names are `jab1 jab2 jab3 ftilt utilt dtilt dash_attack fsmash usmash dsmash nair fair bair uair dair`.

### A.7 §10, Track B: replace the table and the KO paragraph with this

### Track B

| File | Test | Proves |
|---|---|---|
| test_content.gd | `test_moves_file_loads_without_errors` | |
| | `test_every_move_agrees_with_timings_json` | For all 15: same `len`; hitbox frames joined = `active`; same `charge` |
| | `test_every_move_is_well_formed` | The loader's checks of §8.3 (with `id`, `flip`, `x2`/`y2` and `next_from_whiff`), plus `kind` right for each name, aerials only in the `air` list of `timings.json`, and each move's `flip` as Ultimate sets it: `"F"` on every hitbox of `jab1`, `jab2`, `jab3`, `ftilt`, `dash_attack`, `fsmash` and `fair`; `"B"` on `bair`; `"POS"` on the rest |
| | `test_moves_sit_in_the_sword_bands` | Every move inside its band (the table below) |
| | `test_tuning_file_has_every_key_once` | The 64 keys of `Tuning.KEYS`, no others; every field present; `min ≤ value ≤ max`, `min ≤ default ≤ max` |
| | `test_tuning_defaults_equal_the_code` | Each `default` = `Tuning.new()`'s value |
| | `test_forward_smash_kos_between_90_and_140_at_centre_stage` | See below |
| | `test_a_missed_smash_can_be_punished` | Every smash has `iasa` − last hitbox frame ≥ 20 |

**The bands** (`test_moves_sit_in_the_sword_bands`). Source: a public datamine of Ultimate 13.0.1 (github.com/rubendal/ssbu), the move scripts and motion lists of 20 sword fighters: Byleth, Chrom, Cloud, Corrin, Dark Pit, Hero, Ike, Link, Lucina, Marth, Meta Knight, Mii Swordfighter, Mythra, Pit, Pyra, Roy, Sephiroth, Shulk, Toon Link, Young Link. Launching hitboxes only. Frames are in Ultimate's count (our frame + 1). Numbers are in our file's units: damage in tenths, hitlag in hundredths, `r` in px (Ultimate's size × 2.092). Both ends are inside. For each move:
- "First hit": its earliest `from` + 1.
- "FAF": `iasa` + 1, with 1 frame of slack at each end (reading the cancel frame as the FAF may be off by 1, and `jab1`'s FAF is 19 because `timings.json` fixes its `len` at 18).
- Every hitbox: `damage`, `bkb`, `kbg`, `hitlag` and `r` inside their columns; `angle` in "Angles" where that column is filled.
- Smashes: `charge` + 1 inside "Hold".
- Aerials: `landing_lag` 7 to 14 (MVP's band; Marth's and Ike's fit; the scan did not read landing lag); `autocancel_before` + 1 and `autocancel_from` + 1 inside the last column.

| Move | First hit | FAF | damage | bkb | kbg | hitlag | r | Angles | Hold | Autocancel before + 1 / from + 1 |
|---|---|---|---|---|---|---|---|---|---|---|
| jab1 | 2–7 | 20–30 | 15–75 | 15–55 | 10–60 | 70–180 | 3–10 | 38, 62, 69, 180, 361 | | |
| jab2 | 3–6 | 17–34 | 15–60 | 10–62 | 10–75 | 100–170 | 5–9 | 45, 180, 361 | | |
| jab3 | 3–7 | 31–45 | 30–70 | 50–75 | 50–160 | 150–220 | 5–15 | 30 to 70, 361 | | |
| ftilt | 6–15 | 26–45 | 20–135 | 20–55 | 20–105 | 60–130 | 4–13 | | | |
| utilt | 4–11 | 26–52 | 40–140 | 20–80 | 30–140 | 60–160 | 3–18 | 65 to 108 | | |
| dtilt | 3–13 | 20–43 | 30–110 | 15–90 | 25–90 | 70–130 | 2–11 | | | |
| dash_attack | 6–21 | 33–57 | 30–150 | 35–100 | 50–160 | 70–170 | 3–15 | | | |
| fsmash | 10–31 | 42–84 | 60–360 | 20–80 | 12–122 | 60–200 | 3–13 | | 3–25 | |
| usmash | 6–25 | 43–78 | 50–320 | 30–85 | 75–148 | 70–200 | 4–15 | 60 to 100 | 3–13 | |
| dsmash | 4–21 | 38–83 | 40–260 | 10–85 | 50–113 | 70–200 | 2–19 | 27 to 78, 361 | 1–9 | |
| nair | 4–13 | 36–60 | 30–110 | 10–105 | 30–150 | 70–180 | 5–27 | | | 2–10 / 16–54 |
| fair | 5–18 | 34–54 | 30–140 | 20–68 | 26–147 | 70–220 | 3–17 | | | 0–9 / 20–53 |
| bair | 6–19 | 25–55 | 40–150 | 10–80 | 60–198 | 70–200 | 3–17 | 28 to 72, 361 | | 0–7 / 26–47 |
| uair | 5–16 | 27–60 | 40–160 | 10–90 | 60–143 | 70–200 | 4–14 | 50 to 106 | | 2–11 / 16–56 |
| dair | 4–22 | 28–80 | 60–190 | 0–97 | 55–108 | 70–150 | 5–14 | | | 2–13 / 26–65 |

The KO test, exactly: 2 fighters, `Tuning.from_file()`, `Moves.from_file()`, Lives 9. Spawn the attacker at (215, 200) and the victim at (240, 200). Run 10 neutral frames so both stand. Then set the victim's `percent` to p × 10 (after the spawn, because `spawn()` clears it). The attacker presses Smash with the stick fully right for one frame, then nothing. The victim gets neutral input. Run 300 frames. It counts as a KO if a `ko` event for the victim has `x` beyond the right blast zone or `y` above the top one. Falling off the bottom does not count. Find the lowest p from 50 to 200. Assert `90 ≤ p ≤ 140`. With the numbers of §3.2 the model gives 130.

---

## B. Additions to shared parts

### B.1 §1.2 (Out)

Remove these two rows:
- "Per-body-part hurtboxes, hit zones (head, torso, legs), armour plating | M2 (boxes), M6 (armour)"
- "Hitbox sweep between frames, capsule shapes, multi-hit moves, set knockback | M2"

Add these rows:

| Left out | PLAN milestone |
|---|---|
| Hit zones that change damage (head ×1.2, legs ×0.85; PLAN §3.4) and armour plating | M6 |
| Hitboxes that follow the weapon frame by frame (bone positions, PLAN §12.4) | wave 2, docs/PARITY.md |
| Clanking, rebound and transcendent hitboxes, with a `clank` field (unless the hits part takes it into wave 1) | wave 2, docs/PARITY.md |
| Ground and air masks on hitboxes, and the bit that lets a hitbox miss a lying fighter | wave 2, docs/PARITY.md |
| Hurtbox-part masks on hitboxes | wave 2, docs/PARITY.md |
| Intangibility or invincibility on single parts inside a move (an intangible head in an up tilt) | wave 2, docs/PARITY.md |
| Multi-hit moves, rehit rates and part groups | wave 2, docs/PARITY.md |
| Set knockback and set weight | wave 2, docs/PARITY.md |
| Extra shield damage and unblockable hitboxes | wave 2, docs/PARITY.md |
| Per-hitbox SDI, hitstun and shieldstun multipliers | wave 2, docs/PARITY.md |
| Attack height, and the flinch animation it picks | wave 2, docs/PARITY.md |
| Hitbox effects (an electric hit adds hitlag), flinchless hitboxes and trip chance | wave 2, docs/PARITY.md |
| Autolink angles 362 to 368 | wave 2, docs/PARITY.md |
| Ultimate's armour: super armour, damage and knockback thresholds | wave 2, docs/PARITY.md |
| Exact hurtbox sizes per warrior, and hurtboxes that follow the animation | wave 2, docs/PARITY.md |
| Glancing-blow sparks and sound | wave 2, docs/PARITY.md |
| Projectile flags on hitboxes (direct or indirect, reflectable, absorbable) | wave 2, docs/PARITY.md |
| `jab1` `len` 20, so its FAF reaches the sword fighters' 20 (owner; `timings.json`) | wave 2, docs/PARITY.md |

### B.2 §1.3 (decisions that differ from the other docs)

| Decision | Why |
|---|---|
| Hurtboxes are three capsules per fighter (body, legs, head) in three postures. PLAN's art table says the hurtbox stays 14 × 40 | Ultimate gives every fighter several hurtboxes, each with a part and a status (09). Standing, ours fill the old 14 × 40 box with rounded corners. Their sizes are our pick |
| A hit's part is the first touched hurtbox in the order body, legs, head. PLAN §3.4 says the highest multiplier wins, head first | The capsules overlap, so head first would make most chest hits head hits. In wave 1 the part changes no damage |

### B.3 §3.3 (tuning)

No new rows. None of my unsure numbers is a feel number: the hurtbox sizes and `next_from_whiff` are per-character data (our pick, in code or in the moves file), and `SWEEP_MAX` is an engine guard. They are listed in E.

### B.4 §4 (states)

§4.2, §4.3, §4.4: nothing new.

§4.6: add this before "**A. OUT:**":

**0. Every step, first** (before A, B and C): `_x0 = x`, `_y0 = y`, `_f0 = state_frame`, `_move0 = move`, `_facing0 = facing`. The sweep (§5) reads them later in the same `Sim.step()`.

### B.5 §7 (fields)

No new saved field. Add this bullet:
- Five scratch variables for the sweep (§5): `_x0`, `_y0`, `_f0`, `_move0`, `_facing0`. They start with `_`, so they are not saved. §4.6 step 0 writes them before anything reads them. `_init()` and `load_state()` set `_move0 = −1`, so the view's overlay draws no sweep until the next step.

### B.6 §8.2 and §8.5

§8.2, replace the `hitboxes(i)` row:

| Name | Type | Meaning |
|---|---|---|
| `hitboxes(i: int)` | Array[PackedInt32Array] | Fighter i's hitboxes that are out now, in file order (lowest `id` first): `[ax, ay, bx, by, r, n]`, sub-pixels, world space. A capsule from its centre now (ax, ay) to (bx, by): its centre on the previous frame (the sweep), its second centre (stretched), or the same point (a circle). `n` = its index in `Move.hitboxes`. Empty if none. Hit resolution uses this same function (§5) |

§8.2, events: the `hit` row gets `part` after `y`: "`attacker`, `target` (player numbers from 0), `x`, `y`, `part` (0 body, 1 legs, 2 head), `damage` (tenths), `kb` (whole points), `angle` (world), `hitlag`, `tumble` (bool), `move` (id), `tags` (PackedStringArray)". The sentence above the table becomes: "`x`, `y` of a hit = the hitbox's centre now, clamped into the touched hurtbox's box (the touch point)."

§8.5, add to `Combat`:

```gdscript
static func touches(hit: PackedInt32Array, hurt: PackedInt32Array) -> bool   # §5 touch test, glancing blows included
```

### B.7 §10, Track A tests (for the hits part's `test_hits.gd` and `test_combat_math.gd`)

| File | Test | Setup and exact assertion |
|---|---|---|
| test_hits.gd | `test_hurtboxes_follow_the_posture` | A fighter at (100, 200) px, facing right. IDLE: `hurtboxes()` is `[25600, 47616, 25600, 44544, 1792, 0, 0]`, `[25600, 49408, 25600, 47616, 1792, 1, 0]`, `[25600, 44544, 25600, 42752, 1792, 2, 0]`. CROUCH: the body is `[25600, 48384, 25600, 46080, 1792, 0, 0]`. KNOCKDOWN facing left: the head is `[29952, 49664, 27904, 49664, 1536, 2, 0]`. ROLL_F at `state_frame` 5: status 2 on all three |
| test_combat_math.gd | `test_touch_is_capsule_distance_less_the_glance` | `Combat.touches([0, 0, 0, 0, 2048, 0], [D, 0, D, 0, 1792, 0, 0])` is true for D = 3776 and false for D = 3800 (reach 3840 less 54), and the same for −D. A swept hit `[−20000, −3776, 20000, −3776, 256, 0]` against `[0, 1792, 0, −1792, 1792, 0, 0]`: true; at y −3800: false. Two lines that cross, `[−20000, 0, 20000, 0, 256, 0]` against `[0, −20000, 0, 20000, 256, 0, 0]`: true |
| test_hits.gd | `test_a_glancing_blow_is_not_a_hit` | Fixture moves; the attacker faces right in `jab1`. On frame 4 the target's line stands 3560 sub-pixels past the tip's centre (the attacker's x + 5632): no hit, no hitlag, `hit_mask` 0. Before frame 5, move the target to 3456 past it: a hit on frame 5, from id 1 |
| test_hits.gd | `test_a_hitbox_sweeps_between_frames` | Fixture moves, `jab1`'s hitboxes replaced by `{id 0, from 4, to 4, x −40, y −24, r 2}` and `{id 0, from 5, to 5, x 40, y −24, r 2}` (other fields as today's id 0). The target stands 20 px in front. Frame 4: no hit. Frame 5: a hit, `part` 0, and the event's `x` is the attacker's x + 27 × 256. The same with the second entry's `id` 1: no hit. The same with the second entry stretched (`x2` 41, `y2` −24): no hit |
| test_hits.gd | `test_flips_pick_the_launch_side` | Fixture moves, `jab1`'s id 0 given `angle` 45, `bkb` 100, `r` 30, and each flip in turn; the attacker faces right. Target 10 px behind him: F gives `kb_angle` 45, B 135, POS 135. Target 10 px in front: F 45, B 135, POS 45. Target at the same x: POS 45, and 135 with the attacker facing left. Read `kb_angle` on the frame of the hit |
| test_hits.gd | `test_the_hit_event_names_the_part` | Fixture moves, a standing target. `jab1`'s near hit: `part` 0. `jab1`'s id 0 moved to `y` −1, `r` 2, with the target's line 4 px from its centre: `part` 1. Moved to `y` −38 the same way: `part` 2 |

If the hits part takes invincibility, `test_intangible_fighters_are_not_hit` drops "respawn after the platform", and a test `test_an_invincible_target_freezes_only_the_attacker` checks 09's rule: the attacker gets his hitlag, the target gets no damage, no launch and no freeze, and the attacker's mask bit is set.

### B.8 §11 (deliverables)

- Track A, "Delivers" item 4: "... hit resolution (§5) with the three hurtboxes, the sweep and `Combat.touches()`, the flips (§6.3), events with `part`, `hitboxes()`, `hurtboxes()`, `winner()`, `apply_tuning()` (§8.1, §8.2)."
- Track A: `combat_fixture.gd`'s frozen copy of §3.2 carries `id`, `flip` and `next_from_whiff` on every move that has them.
- Track B, "Delivers": "both files exactly as §3 says (the 15 moves of §3.2 in the format of §3.1, every hitbox with its `id` and `flip`; ...)".
- Track D, the overlay row becomes: "Hurtboxes from `hurtboxes()` as capsules: outlined in the player's colour, blue when intangible, green when invincible (Ultimate's training colours). Hitboxes from `sim.hitboxes(i)` as red capsules, so a sweep shows as a band. The shield state. Per fighter: device, state, frame, %, move name, hitlag, stun, shield HP, launch speed".
- Track E, `HOW_TO_TWEAK.md`, "how to read one move": also `id` (the lowest wins; repeat it for a late hit), `flip` (F, B, POS), `x2` and `y2` (a stretched hitbox), `next_from_whiff`, and that every number should stay inside the sword bands (`test_moves_sit_in_the_sword_bands` names the one that left).

### B.9 §12.1 (risks)

| Risk | What we do |
|---|---|
| The sweep reads last frame's place from `_` scratch fields; one read before it is written breaks rollback | §4.6 step 0 writes them first, before the OUT and frozen branches. `load_state()` sets `_move0 = −1`. `test_a_fresh_sim_loaded_mid_fight_stays_in_step` catches a leak |
| The capsule maths overflows 64 bits and wraps silently | A box cull first, then units of 8 sub-pixels. The loader's limits and `SWEEP_MAX` keep every product under 10^18 (§5) |
| Our hurtbox sizes are not Ultimate's (its data was not found) | Standing, their union is the old box. Exact sizes are wave 2 |
| The drawn sword does not follow several hitboxes | The data follows Ultimate's bands; the art follows the data after the art rework (PLAN §3: boxes never come from the drawing). The list is in `docs/research/parity/fix/boxes-data.md`, D.6 |

### B.10 §13 (determinism checklist)

Under **Numbers**:
- [ ] The touch test (§5) uses integers only: a box cull in sub-pixels, then differences divided by 8 toward zero, and squared distances compared without division or square root. Every product is in plain `int` and under 10^18.

Under **State**:
- [ ] The sweep's scratch fields `_x0`, `_y0`, `_f0`, `_move0`, `_facing0` are written in §4.6 step 0, before the OUT and frozen branches, and read only by `hitboxes()` later in the same `Sim.step()` (and by the view after it). `_init()` and `load_state()` set `_move0 = −1`.
- [ ] No sweep when the two centres are more than `SWEEP_MAX` (128 px) apart on either axis.

Under **Order**:
- [ ] Hitboxes are tried in file order (ids ascending), hurtboxes in the order body, legs, head. No sort.

Under **Left and right**:
- [ ] Every hitbox and hurtbox point is `x + facing × dx`. The POS flip uses the attacker's facing when both fighters stand at the same `x`.

### B.11 §14 (feel targets): cells that change

- **Target 1**, "Check": "A: `test_jab_combo_connects_at_every_range` (distances 0 to 32 px in steps of 4, and 35). P: 10 of 10". "The model gives": "All three hit from 0 to 35 px at every %. DI does nothing to a jab (DI works on tumble only); SDI can still move the victim out, as in Ultimate."
- **Target 2**, "The model gives": "`nair` within 21 px either side, `fair` 0 to 40 px, `bair` 10 to 40 px behind, each on 2 or more frames, with no drift. A rough model: the rounded top of the hurtbox trims reach near the top of the hop, which `fair` and `bair` at `r` 12 make up."
- **Target 4**, "The model gives": "The corrected slide of §6 makes `fsmash` punishable on hit at low %: the sweetspot at 0 and 5 % (free 10 and 9 frames late, 40 and 43 px apart, needs 7 and 8), the sourspot at 0 % (7 late, 33 px, needs 6). Safe from 10 %. Everything else holds: the `usmash` sweetspot and sourspot 5 late with the target in the air beside the attacker (needs 6); the late hit of `dash_attack` 4 late at 24 px; `dsmash` front 8 late at 68 px; `jab3` 1 late at 65 px. Checked at 0, 30, 60, 100 and 150 %, and `fsmash` every 5 % up to 30." The owner decides the target (D.6).
- **Target 5**, "The model gives": "`dtilt` +8, +12, +16 frames at 0, 30, 60 % (target 12 to 18 px further, 16 to 32 px up). `utilt` +6, +11, +16 (target straight above, 23 to 58 px up)."
- **Target 6**, "The model gives": "Centre / 5 px from the ledge: `fsmash` 130 / 72, `usmash` 122 / 122, `dsmash` 148 / 68 and 142 / 65, `bair` 138 / 78. With the best DI 3 to 14 higher. Full-charge `fsmash` 86 / 43. Spike off stage from about 40 (not re-run)."
- **Target 7**, "The model gives": "Missed: `fsmash` 27, `usmash` 27, `dsmash` 23 frames. Blocked, with §6.6's shieldstun as written: `fsmash` 8, `usmash` 10, `dsmash` 13 (front) and 5 (back), `dash_attack` 5, `jab3` 7. A full-charge `fsmash` leaves 4. Tilts leave the attacker free 0 to 5 frames before a defender who drops his shield (`utilt` 0, `ftilt` 3, `dtilt` 5)." The rest of the cell stays.
- **Target 10**: `jab3` now freezes both fighters about 13 frames (hitlag ×1.5, by §6.5). The other figures are the hits part's.
- **§10 KO test**: "the model gives 130" (in A.7).

---

## C. Change log

One line each: old → new | source | confidence.

§3.1, the format
1. A hitbox's place in the list is its id → an explicit `id` 0 to 7; the lowest wins; an id may repeat on later frames (a late hit) | Ultimate's hitbox command and its late hits (09; the sword scripts) | SURE
2. none → `flip` on every hitbox: `F`, `B` or `POS` | Ultimate's flipper (09, N4) | SURE (the POS tie: our pick)
3. `angle` relative to the attacker's facing → relative to the direction `flip` picks | same | SURE
4. none → optional `x2`, `y2`: a stretched capsule that never sweeps | Ultimate's two-point hitboxes (09) | SURE
5. none → hitboxes sweep from last frame's centre (not on the first frame, not stretched, not across moves) | Ultimate's hitbox interpolation (09) | SURE
6. none → `next_from_whiff` on `jab1` and `jab2`, 13 | Ultimate's separate no-hit combo flag (sword scripts: frames 12 to 18 where it is set) | LIKELY (rule) / our pick (13)
7. `next`, `next_from`: an Attack press → a waiting Attack or Smash press, or Attack held, once the jab has hit | the controls part (01 §1.6), plus 6 | SURE / LIKELY
8. none → "FAF = `iasa` + 1" in the `iasa` row | Ultimate counts from 1 | SURE (reading the cancel frame as FAF: LIKELY, ±1)

§3.2, the numbers
9. "invented inside the bands" → inside the 20 sword fighters' bands, the place our pick | Bands | SURE
10. `jab1` `iasa` 16 → 18 | jab1 FAF 20 to 30; `len` 18 caps it | SURE (still 1 under)
11. `jab1` id 0: angle 80, bkb 30 → 361, 25 | jab1 angles 38, 62, 69, 180, 361; bkb 15 to 55. The old 80 was a stand-in against the old slide | SURE (band) / our pick
12. `jab1` id 1: angle 80, bkb 30 → 180, 25 | the pull-in tip of sword jabs | SURE (angle) / our pick
13. `jab2` id 0: r 10, angle 80, bkb 30 → r 9, 361, 25 | jab2 r 5 to 9 px; angles 45, 180, 361 | SURE (band) / our pick
14. `jab2` id 1: angle 80, bkb 30 → 180, 25 | same | SURE (band) / our pick
15. `jab3` bkb 45 → 50 | jab3 bkb 50 to 75 | SURE
16. `jab3` hitlag 100 → 150 | jab3 hitlag ×1.5 to ×2.2 | SURE
17. `jab3` `iasa` 28 → 30 | jab3 FAF 31 to 45 | SURE
18. `utilt` `iasa` 22 → 25 | utilt FAF 26 to 52 | SURE
19. `utilt` bkb 42 → 48 (both ids) | keeps target 5's +6 at 0 % with the longer `iasa`; band 20 to 80 | our pick
20. `dash_attack` late hit: id 1 → 0 | Ultimate's late hits reuse the id | SURE
21. `dash_attack` late hit: kbg 45 → 50 | dash attack kbg 50 to 160 | SURE
22. `usmash` `iasa` 40 → 42 | usmash FAF 43 to 78 | SURE
23. `usmash` id 0 bkb 35 → 40 | keeps target 4 at 0 % with `iasa` 42; band 30 to 85 | our pick
24. `usmash` id 1 kbg 66 → 75 | usmash kbg 75 to 148 | SURE
25. `dsmash` id 1: angle 150 → 30 with flip POS | Ultimate's position flipper; the same launch | SURE
26. `nair` late hit: id 1 → 0 | Ultimate's late hits reuse the id | SURE
27. `fair` id 0 r 11 → 12 | keeps target 2 at 40 px with the rounded hurtbox top; band 3 to 17 px | our pick
28. `bair` angle 142 → 38 with flip B | Ultimate's backward flipper; the same launch | SURE
29. `bair` id 0 r 11 → 12 | as 27 | our pick
30. none → flips: F on `jab1` to `jab3`, `ftilt`, `dash_attack`, `fsmash`, `fair`; B on `bair`; POS on `utilt`, `dtilt`, `usmash`, `dsmash`, `nair`, `uair`, `dair` | 09, N4 | SURE
31. Knockback and KO columns → recomputed with 02's maths (`fsmash` 133 / 75 → 130 / 72, `usmash` 124 → 122, `dsmash` 150 / 144 → 148 / 142, `bair` 141 → 138, best DI "about 17 higher" → 3 to 14) | Model | model (±1)
32. `usmash` sweetspot reach 23 px → 19 px | the capsule hurtbox | model
33. "What this gives in play", "About KO %" and the Example 2 note → the new figures; Example 4 flagged (usmash bkb 40) | Model | model

§5, hit detection (notes for the hits part)
34. One 14 × 40 box in every state → body, legs and head capsules in three postures (stand, crouch, lie) | 09 (parts and a status per hurtbox); sizes our pick | SURE (rule) / our pick (sizes)
35. A circle against a box, touching counts → capsule against capsule, deeper than 54 sub-pixels (0.1 u) | 09 (glancing blow) | SURE
36. Skip an intangible fighter → skip an intangible hurtbox; status 0, 1, 2 per hurtbox | 09 | SURE (rule) / LIKELY (constants)
37. The first hitbox touching the box → the first hitbox touching a hurtbox, tried body, legs, head | 09 (the lowest id wins); the part order is our pick | SURE / our pick
38. Touch point: the centre clamped into the body box → into the touched hurtbox's box | our pick | n/a

§8, interfaces
39. `hurtbox() -> Rect2i` → `hurtboxes() -> Array[PackedInt32Array]` | follows 34 | n/a
40. `hitboxes(i) -> Array[Vector3i]` → `Array[PackedInt32Array]`, `[ax, ay, bx, by, r, n]` | follows 4, 5 | n/a
41. `hit` event → plus `part` | follows 34 | n/a
42. `Moves` → `Flip` enum; `Move.next_from_whiff`; `Hitbox.id`, `x2`, `y2`, `flip`; the new loader checks; limits for `x2`, `y2` | follows 1 to 6 | n/a
43. none → `Combat.touches()` | follows 35 | n/a
44. §8.6 KNOCKDOWN: `crouch`, held → `knockdown`, a loop | `art/anims/shared/mvp.json` now has it | SURE (file)
45. §8.6 GETUP: `land` stretched × 8 → `getup` stretched × 30 | same | SURE (file)
46. §8.6 SHIELD_BREAK: `tumble` → `shield_break`, held on its last frame | same | SURE (file)
47. §8.6 LANDING: `land` → `landing_lag` when the lag is long, stretched | same | SURE (file)
48. §8.6: none → rows for teeter, helpless, grabbed, grab, pummel and throws, and a fallback | `reactions.json`, `grab_anims` | SURE (names)

§10, tests
49. Band test: first hit only → first hit, FAF, damage, bkb, kbg, hitlag, r, angles, hold, landing lag, autocancel | Bands | SURE
50. Well-formed test → plus `id`, `flip`, `x2`/`y2`, `next_from_whiff`, and each move's flip | 09 | SURE
51. KO test: "the model gives 133" → 130 | Model | model
52. Target 1's test distances 0 to 36 → 0 to 32 in steps of 4, and 35 | the capsule and the glance | model

§1.2
53. "Per-body-part hurtboxes, hit zones, armour plating: M2, M6" → hurtboxes are in; zones and plating stay M6 | 09 | SURE
54. "Hitbox sweep, capsule shapes, multi-hit, set knockback: M2" → sweep and capsules are in; the rest are wave 2 lines | 09 | SURE

---

## D. Questions for other parts, and the owner's decisions

### D.1 To the hits part (§5, §6, `test_hits.gd`)

1. Please paste A.3 into §5. It replaces step 4's second and third bullets, "Hurtbox" and "Overlap test".
2. Flips: §6.3 "To world space" becomes: F mirrors the angle by the attacker's facing (today's rule); B by the opposite; POS by `sign(T.x − A.x)` from the record, and by the attacker's facing on a tie. The tie is our pick: Ultimate's was not found.
3. Invincibility: 09 says the 60 to 120 frames after leaving the respawn platform are invincibility, not intangibility. If you take it: add `Fighter.invincible()`, set hurtbox status 1 from it, and apply 09's rule (the attacker gets his hitlag, the hit is used up, nothing else). The A.4 row and the B.7 test come with it.
4. Clanking: I list it as wave 2. If you take it into wave 1, I add a `clank` field (normal, no rebound, transcendent) to §3.1.
5. SDI: nearly every sword hitbox has Ultimate's SDI multiplier 1.0, so I add no field. Please use ×1.
6. Set knockback: no move uses it, so it is wave 2. Tell me if you want the field now.
7. Your traction slide makes a landed `fsmash` punishable at 0 to 5 % (target 4). Please confirm the slide rule is final.
8. Example 4 of §6.8 used `usmash` id 0 with bkb 35; it is now 40. Use 40, or build its hitbox in the test as Example 2 does.
9. `Combat.touches()` goes in your `core/combat.gd` (§8.5). The B.7 tests are for your files.

### D.2 To the defence part (shield)

1. If the shield becomes a bubble (Ultimate), test it before the hurtboxes: a hitbox that touches the bubble hits the shield; one that misses the bubble but touches a hurtbox pokes through (09). Tell me the bubble's function, and I add it to the overlay line. If not, keep "the shield covers the whole body".

### D.3 To the controls and state part (§2.3, §4.6)

1. `next_from_whiff`: a jab that has hit nothing (`hit_mask == 0`) continues from `next_from_whiff` (13), not `next_from` (8). Please use it in your §2.3 jab combo rule. If you reject it, I drop the field.
2. §4.6 needs step 0 (B.4). Whoever owns §4.6: please add it.
3. A.1 uses your wording for `next` and `next_from`, plus "once this jab has hit a fighter or a shield".
4. Your `test_jab_combo_by_pressing_or_holding` presses at `next_from` with nobody in reach. With `next_from_whiff` the buffer holds that press until frame 13, so the moves come in the same order, 5 frames later each. Only an assertion on the exact frame changes.

### D.4 To the knockdown, ledge, movement and grab parts

1. Postures: a new lying state (a jab lock, a missed tech) uses the Lie posture, a new crouching one the Crouch posture. Every other state stands. Tell me if yours differ.
2. Lying, he is 12 px tall: `dtilt`, `dsmash`, `dash_attack`, the low aerial hitboxes and `dair` reach him; jabs, `ftilt`, `utilt`, `fsmash` and `usmash` pass over. Tell me if your knockdown rules need otherwise.
3. §8.6: if you add TEETER, a helpless fall, GRABBED, a grab, a pummel or throws, A.6 names their animations. If KNOCKDOWN lasts longer than 30 frames, `knockdown` loops; if `getup_frames` changes, `getup` stretches.

### D.5 To whoever owns §14 and §9

1. The cells in B.11 change with this proposal. Target 4 needs the owner (D.6, item 2).
2. §9's "Ranges" line: with the capsules and the glance, a jab reaches 35 px, `ftilt` 41, `dtilt` 39 and `fsmash` 45 (each 1 less than today). The CPU's rule 11 (`abs(dx) <= 34`) still fits.

### D.6 Only the owner can decide

1. `jab1`'s `len` 18 → 20 in `timings.json` (two more animation frames), so its FAF can reach the sword fighters' 20. Until then the band test allows 1 frame.
2. Target 4 at 0 to 5 %. (a) Accept it: Ultimate has the same slide, so a smash that lands at 0 % can likely be punished there too (unverified). Then target 4 reads "from 10 %". (b) Raise `fsmash`'s bkb so the hit lifts at 0 %: a sweetspot with bkb 45 and kbg 52 is safe (target lifted, 75 px away, free 5 frames before the attacker) but KOs at 124 at centre, one under target 6's 125.
3. The art against the hitboxes, after the Gladiator's art rework. The data wins (PLAN §3), so the art should follow it. Today, in world px from the feet:
   - `jab2`: the sword stays behind the body (a shield bash?); the hitboxes are in front, at 9 and 20.
   - `jab3`: the sword rises to 32 to 44 up; the hitboxes are at 24 up.
   - `utilt` and `nair`: the sword sweeps an arc; the hitboxes stay still.
   - `dtilt`: id 1 reaches about 14 px past the drawn tip.
   - `dash_attack`: the sword is at x 24 to 35; the hitbox centre is at 18.
   - `fsmash`: the sword chops down to 3 up and its tip reaches only x 21 to 27; the sweetspot sits at x 30, 22 up.
   - `usmash`: the sword is behind him (x −8 to −13); the sweetspot is at +5.
   - `dsmash` back: the drawn sword reaches 6 px further back.
   - `bair`: the drawn sword sits 12 to 15 px higher.
   - `dair`: the sword is at x −4 with its tip 2 px up; the spike hitbox is at x 4, 6 px under the feet.
4. PLAN §3.4's zone multipliers (head ×1.2, legs ×0.85) are not Ultimate's. Wave 1 records the part but changes no damage. Keep the zones for M6, or drop them?

---

## E. Still unverified (for the list)

1. Hurtbox sizes, placement and postures: our pick on the drawn body; Ultimate's data was not found.
2. Reading Ultimate's motion cancel frame as the FAF, so `iasa` = it − 1: may be off by 1.
3. `next_from_whiff` 13 and its rule: only 8 of 19 sword fighters' jab scripts set the no-hit flag (frames 12 to 18); what the others do on a miss was not read.
4. The POS flip when both fighters stand at the same `x`: our pick (the attacker's facing).
5. The part order (body, legs, head) and the touch point: our picks.
6. `SWEEP_MAX` 128 px: our pick; Ultimate's rule for a hitbox that teleports was not found.
7. The hurtbox status constants (normal 0, invincible 1, intangible 2): LIKELY.
8. The `dair` spike's KO % off stage: not re-run with the corrected maths.
9. Target 2's reach under the rounded hurtbox: a rough model of the short hop, no drift.

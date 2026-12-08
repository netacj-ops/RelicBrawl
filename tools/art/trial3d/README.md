# Route D trial: the Gladiator as a 3D body rendered to pixels (free pass)

One skeleton, a body of plain shapes on its bones (rigid parts, no skinning), two gear sets as separate meshes on the
hand and head bones, rendered side-on with no anti-aliasing and flat toon bands, then cut to 192 x 160 game cells in
the Gladiator's palette with a 1 px dark outline. Background: `docs/research/anim_tools.md` sections 2D, 4 and 5.

## Run it

Everything, from scratch (3 to 4 min on this PC: build 12 s, then 5 to 20 s per action and gear set, mostly Blender
start-up and the pixel step, then 16 s for compare.py):

    sh tools/art/trial3d/run_all.sh            # every anims/*.json, gear A and B, the rest comparison, compare.py
    sh tools/art/trial3d/run_all.sh walk jab1  # only these actions (rest must have been rendered once for the comparison)
    TRIAL3D_OUT=<empty dir> TRIAL3D_BLEND=<empty dir>/gladiator.blend sh tools/art/trial3d/run_all.sh
                                               # the same into another folder: a clean re-run proof that
                                               # leaves art/previews/trial3d and gladiator.blend alone

The steps it runs (from the project root; `B` is Blender 5.3):

    "$B" -b --factory-startup --python tools/art/trial3d/build.py -- tools/art/trial3d/gladiator.blend
    "$B" -b tools/art/trial3d/gladiator.blend --factory-startup --python tools/art/trial3d/render.py -- \
        --anim tools/art/trial3d/anims/walk.json --gear A --out art/previews/trial3d/raw [--only 0 3]
    python tools/art/trial3d/pixelize.py --raw art/previews/trial3d/raw --anim walk --gear A --out art/previews/trial3d
    python tools/art/trial3d/pixelize.py --compare --out art/previews/trial3d
    python tools/art/trial3d/compare.py           # full runs only

The attack checks are separate (they exit 1 on a strict sandal-edge count): `python tools/art/trial3d/check_attack.py`.

| File | Does |
|---|---|
| `build.py` | Makes `gladiator.blend`: armature, body meshes, gear A and B (each gear object has `obj["gear"] = "A"/"B"`), materials as palette bands. Shapes and colours live here. |
| `apply.py` | Turns an action file into a Blender action (one key per drawing, constant interpolation). Imported by render.py. |
| `render.py` | Camera, toon shading, renders each drawing at 4x (768 x 640) plus a depth pass, for one gear set. |
| `pixelize.py` | Palette vote 4x4 -> 1 px (palette from `tools/art/frames.py palette_of`, plus 3 iron greys), `despeckle`, dark inner lines where a nearer part covers a farther one (depth pass; a jump beyond the surface's own slope, so tilted and curved surfaces get none), 1 px outline, enclosed background holes of up to 6 px closed. Writes the strip, the GIF and a 4x contact sheet; `--compare` writes the rest comparison. |
| `compare.py` | The owner's side by side: old puppet, rebuilt puppet (today's `tools/art/doll.py`), drawn frames (`art/frames/gladiator/`), 3D gear A and B, same 3x scale, real game speed. Writes `compare_<move>.gif` and `overview.png`. |
| `check_attack.py` | The section-4 checks for jab1 and fsmash (runs itself inside Blender to measure the tip and soles). |
| `anims/*.json` | The actions. `rest.json` is the reference stance, `idle.json` a two-drawing example. |

Output in `art/previews/trial3d/`: `<anim>_<gear>.png` (strip, 192 px a drawing, one cell per drawing, not per game
frame), `<anim>_<gear>_x3.gif` (60 fps game timing, 3x, each drawing held for its frames), `<anim>_<gear>_sheet.png`
(4x, each drawing labelled with its first game frame, hold and HIT if it starts in an active window),
`frames/<anim>_<gear>_<i>.png`, `raw/` (the 4x renders, depth passes and a timing json), `rest_A.png`,
`rest_B.png`, `rest_A_x4.png`, `rest_B_x4.png`, `rest_vs_reference.png`; from compare.py `compare_run.gif`,
`compare_walk.gif`, `compare_jab.gif`, `compare_fsmash.gif`, `overview.png`; `VERDICT.md` (written by hand).

## Space, units, camera

- 1 Blender unit = 1 game pixel. The world origin is the **ground point**; it lands on x = 96 of the cell, and a sole
  planted there ends (with its outline) on row 143, the last row above the ground line, as `tools/art/frames.py`
  places frames (`pixelize.py --compare` asserts this).
- He faces **+X** (screen right). **Up is +Z.** His right side is **-Y**, the side nearer the camera. The camera is
  orthographic, turned 32 degrees toward his front and looking down 5 degrees (`AZIM`, `ELEV` in render.py).
- Because the camera looks down a little, a point on the ground in front of the ground point shows slightly lower:
  20 px forward is about 1 px lower, 20 px back about 1 px higher. Keep planted feet within about 20 px of x = 0.
- Height: about 89 px from the soles to the top of the gear A crest, 76 px with gear B.

## Bones

All rest directions are in the rest pose: standing straight, legs together, arms hanging at his sides, sword pointing
straight forward from the fist, shield lying face-down under the left fist (so the left forearm must be raised about
90 degrees to hold the shield up). Heights are approximate, in px above the ground.

| Bone | Parent | Rest: from -> to |
|---|---|---|
| `root` | - | ground point, up. Moved by the pose's `root`; do not rotate. |
| `hips` | root | 34.5 -> 40.5, up |
| `spine` | hips | 40.5 -> 48.5, up |
| `chest` | spine | 48.5 -> 57.5, up |
| `neck` | chest | 57.5 -> 61.5, up |
| `head` | neck | 61.5 -> 73.5, up (helmets ride on it) |
| `upperarm.R` / `.L` | chest | shoulder 54.5 -> elbow 42, down; y = -13 / +13 |
| `forearm.R` / `.L` | upperarm | elbow 42 -> wrist 30.4, down |
| `hand.R` / `.L` | forearm | wrist 30.4 -> knuckles 25, down (a big fist) |
| `weapon` | hand.R | through the fist (27.5), pointing **forward** (+X); every weapon lies along it |
| `offhand` | hand.L | through the fist, pointing down the hand; every shield faces along it |
| `thigh.R` / `.L` | hips | hip 33.5 -> knee 18.3, down; y = -5 / +5; 15.2 long |
| `shin.R` / `.L` | thigh | knee 18.3 -> ankle 4, down; 14.3 long |
| `foot.R` / `.L` | shin | ankle (0, 4) -> ball of the foot (7, 1.2): the heel wedge |
| `toe.R` / `.L` | foot | ball (7, 1.2) -> toe tip (10.8, 1.2) |

`.R` is his right: the sword arm (with the manica) and the back leg, nearer the camera. `.L` is the shield arm and the
lead leg (with the greave). Gear follows `hand.R`, `hand.L` and `head` only, so an action never names a piece of gear;
keying `weapon` or `offhand` (to cant the blade or tilt the shield) moves whatever is held.

## Rotation signs

A bone entry is either one number (`ccw`) or `[ccw, side, twist]`, in degrees, relative to the rest pose, in the
parent's frame (forward kinematics: a child turns with its parent).

- **ccw**: counter-clockwise **as the camera sees it** (about the bone's rest axis that points at the camera side).
  - a hanging limb (`upperarm`, `forearm`, `hand`, `thigh`, `shin`): **+ swings it forward**, - back.
    So a knee bend is `shin` negative, an elbow bend is `forearm` positive.
  - an upright bone (`hips`, `spine`, `chest`, `neck`, `head`): **+ leans back**, - leans forward (bows).
  - `foot`: + lifts the toe (heel strike), - lifts the heel (push-off). `toe`: + bends the toes up.
  - `weapon`: + raises the tip (with no twist on the hand).
- **side**: `.R`/`.L`/`weapon`/`offhand`: **+ outward**, away from the body's middle (for `.R` that is toward the
  camera, which shows as a move to screen left; for `.L`, away from it). Upright bones: + tilts the top toward the
  camera. `foot`: rolls the foot about its length (small values, 5 to 15, read as a natural stance).
- **twist**, about the bone's own length: `.R`/`.L`: + turns the front outward. Upright bones: **+ turns the front
  (chest, face) toward the camera**, - away.
- Order: twist first, then ccw, then side, each about the bone's rest axes (Blender Euler `YXZ`), so `ccw` stays a
  rotation in the screen plane whatever the twist.

## Action file

`anims/<name>.json`:

```json
{
 "name": "jab1", "len": 18, "loop": false, "active": [[4, 5]], "charge": null,
 "poses": {
  "ready":  { "root": [0, -5.5], "bones": {...}, "ik": {"leg.R": [-14, 4.1, 0], "leg.L": [15, 4.1, 0]} },
  "wind":   { "from": "ready", "bones": {"upperarm.R": [-40, 16, 0]} },
  "strike": { "from": "ready", "root": [3, -6], "bones": {...} },
  "half":   { "mix": ["strike", "ready", 0.5] }
 },
 "drawings": [ {"at": 0, "pose": "ready"}, {"at": 2, "pose": "wind"}, {"at": 4, "pose": "strike"},
               {"at": 10, "pose": "half"}, {"at": 14, "pose": "ready"} ]
}
```

- `len`: game frames (60 fps). `drawings`: each drawing is shown from its game frame `at` until the next drawing's
  `at` (the last one until `len`). The first must be at 0. There is **no in-betweening**: keys are constant, so a
  drawing you do not list does not exist. Snap = a new drawing on the next frame; hold = a later `at`.
- `active`, `charge`, `loop`: copied to the timing json; `active` windows are marked HIT on the contact sheet.
- A pose: `root` = `[dx, dz]` in px, moves everything (hips up) from the ground point; `bones` as above; `ik`;
  `from` = start from another pose and override; `mix` = `[pose a, pose b, t]`, a straight blend of their numbers
  (use it to make an in-between drawing, not as a tween).
- Bones not named are at rest (0). A pose without `ik` drives the legs with `bones` like any other limb.

### Planting a foot (leg IK)

`"ik": {"leg.R": [x, z, foot]}` puts that ankle at world `(x, z)` px from the ground point, knee bent forward, and
sets the foot to `foot` degrees from its rest angle (0 = sole flat, + toe up). It overrides the leg's `thigh`, `shin`
and `foot` ccw (their side and twist from `bones` still apply). The targets are in world space, not relative to the
root: move `root` and the feet stay put.

- Flat on the ground: `[x, 4.0, 0]` (the ankle is 4 px up). Hold the same `[x, 4.0, 0]` across drawings and the
  foot does not slide. For a walk in place, a planted foot's `x` moves back by the walk speed each game frame of
  the contact phase, root stays near x = 0 and bobs in `dz`.
- Heel up on the ball of the foot (push-off): `foot` negative and raise the ankle so the ball stays down: about
  `z = 1.2 + 7.5 * sin(a + 22)` and `x = ball_x - 7.5 * cos(a + 22)` for a heel lift of `a` degrees, plus `toe` ccw
  `+a` in `bones` to keep the toes flat.
- The leg reaches about 29 px from the hip (hip at 33.5 + root dz); a target out of reach is clamped (straight leg).
- The IK works in the side (XZ) plane. A hips twist turns the leg plane with it; keep hips twist small (about 10)
  or feet will drift sideways in the picture.

### Worked example: the rest stance (`anims/rest.json`)

```json
"rest": {
 "root": [0, -5.5],
 "bones": {
  "hips": [0, 0, 10], "spine": -4, "chest": [-4, 0, 12], "neck": 4, "head": [4, 0, -4],
  "upperarm.R": [-6, 16, 0], "forearm.R": 66, "hand.R": [-85, 0, -40],
  "upperarm.L": [14, 22, 0], "forearm.L": 74, "hand.L": [4, 12, 0],
  "foot.R": [0, 15, 0], "foot.L": [0, 5, 0]
 },
 "ik": {"leg.R": [-14, 4.1, 0], "leg.L": [15, 4.1, 0]}
}
```

Read: body down 5.5 px so both knees bend; hips and chest turned 22 degrees toward the camera so the chest shows,
torso bowed 8 degrees; head turned back 4 degrees so the crest still shows in profile. Sword arm: upper arm 6 back
and 16 out, forearm 66 forward, hand -85 so the gladius points forward and down 25 degrees (-6 + 66 - 85), twisted 40
outward so the blade lies across the picture. Shield arm: forward 14 and out 22, forearm 74 forward (88 in all: the
shield stands upright), hand out 12 to turn the shield's face forward, edge-on to the camera. Back foot 14 px behind
the ground point, lead foot 15 px in front, both flat, rolled out a little.

## Limits known now

- Pixels that sit on a part boundary can flip between drawings (Dead Cells never fully solved this either). Thin
  parts (crest slats, grille bars, straps) are the most likely to flicker. Two rules keep a part that should not
  change (the helmet in walk and run) steady: move `root` by whole screen pixels only (screen x = 0.848 dx, screen
  up = 0.996 dz - 0.046 dx), and give the head the side/twist that holds its world orientation when the chest turns
  under it (twist on a leaning chest also rolls the head). With both, the helmet changes 0 to 15 px per drawing
  instead of 50 to 200 (`anims/walk.json`, `anims/run.json`).
- The leg IK solves in the XZ plane, so a hips twist of t degrees shortens the ankle's x offset by cos(t): 0.2 px at
  10 degrees on a 15 px stance, 0.9 px at 20.
- The palette has only about 20 distinct colours (10 of its 30 are near-black outline shades), so bronze and the
  light skin share a tone; bronze is kept to its mid colour by its band cuts in `build.py` `MATS`.

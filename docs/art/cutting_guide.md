# Cutting guide: from a Higgsfield reference to paper-doll items

How to turn one 100 x 100 reference image into items the game can draw (PLAN §2.2). Tools: `tools/art/cut_doll.py` (bodies, armour, held weapons), `tools/art/cut_sheet.py` (weapon and off-hand sheets), `tools/art/registry.py` (the registries). Worked example: `art/cuts/gladiator.json` and `art/cuts/bare_gladiator.json`.

No pixel is drawn by hand. Every item is Higgsfield art, recovered at its native pixels and cut by these tools. Say so wherever the art is described.

## What exists

- `art/reference/native/*.png`: every reference at 100 x 100. All of them share the Gladiator style key's stance, so one rig fits all: `art/rig.json`, whose `origin` [49, 94] is the ground point under the pelvis.
- `warrior_<w>.png`: the warrior fully dressed, holding his weapon in the far hand (the arm further from the viewer) and his off-hand item, if he has one, in the near hand.
- `bare_<w>.png`: the same warrior with no armour, no weapon, hair showing.
- `armour_<culture>_t2.png`, `unique_set_<x>.png`: an armour set drawn on the Gladiator's bare body (`art/reference/gladiator/base_nano_native.png`), fists empty.
- `weapons_<class>.png` (4 weapons each), `offhands_a.png`, `offhands_b.png` (4 items each).

## The parts

Eleven bones and two hand joints. `_b` = far side (drawn behind), `_f` = near side (drawn in front).

| Part | Holds | z (bigger = in front) |
|---|---|---|
| `off` | the off-hand item (shield, fan, bow), not the hand | 80 |
| `farm_f`, `uarm_f` | near forearm with its hand, near upper arm | 71, 70 |
| `head` | head, neck, helmet, hair, beard | 60 |
| `farm_b`, `uarm_b` | far forearm with its hand, far upper arm | 51, 50 |
| `main` | the weapon, not the hand | 45 |
| `pelvis` | hips, belt, loincloth or skirt | 40 |
| `shin_f`, `thigh_f` | near shin with its foot, near thigh | 31, 30 |
| `torso` | chest, belly, shoulders, a cloak | 20 |
| `shin_b`, `thigh_b` | far shin with its foot, far thigh | 11, 10 |

The Gladiator's body alone also has `foot_f` and `foot_b` parts (z 32 and 12): `python tools/art/legs.py`, run after his cut, re-cuts his legs into thigh, shin and foot with round joints and a darker far leg (`--undo` puts the first cut back from `art/parts/_old_gladiator_legs/`). Every other body keeps its foot inside the shin part and draws as before; a foot bone without a part draws nothing.

Item slots: `body_base` (all 11 bones), `hair` (head), `helmet` (head), `body` (torso, upper arms, forearms), `legs` (pelvis, thighs, shins), `main`, `off`.

Item names are fixed, because `registry.py` finds items by name:

| Item | Slot | Cut from |
|---|---|---|
| `<w>` | body_base | `warrior_<w>.png`, the dressed warrior as one body |
| `<w>_main`, `<w>_off` | main, off | `warrior_<w>.png` |
| `bare_<w>` | body_base | `bare_<w>.png` |
| `hair_<w>` | hair | `bare_<w>.png`, only if he has hair a helmet should hide |
| `<w>_helmet`, `<w>_body`, `<w>_legs` | helmet, body, legs | `warrior_<w>.png` minus `bare_<w>.png` |
| `<set>_helmet`, `<set>_body`, `<set>_legs` | helmet, body, legs | an armour-set reference minus the Gladiator's bare body |
| `<class>_t1` to `<class>_t4`, named off-hands | main, off | the sheets |

## A cut spec

`art/cuts/<name>.json`. Coordinates are source pixels, x right and y down; a polygon is a list of [x, y] corners and includes its edge.

```json
{
 "_note": "what this is",
 "src": "art/reference/native/warrior_ronin.png",
 "art_source": "higgsfield nano_banana_2_1 reference (job <id from art/reference/catalog.json>), native pixels recovered, quantized and cut by tools/art/cut_doll.py",
 "colours": 22,
 "joint_radius": 2,
 "items": {"ronin": ["head", "torso", "pelvis", "uarm_f", "uarm_b", "farm_f", "farm_b", "thigh_f", "thigh_b", "shin_f", "shin_b"], "ronin_main": ["main"]},
 "slots": {"ronin": "body_base", "ronin_main": "main"},
 "meta": {"ronin_main": {"class": "katana", "tip": [x, y], "grip2": [x, y], "trail": [0.3, 1.0]}},
 "parts": {
  "farm_f": {"z": 71, "poly": [[57, 50], [66, 50], [66, 60], [57, 60]], "fill": [[[62, 52], [68, 52], [68, 59], [62, 59]]]},
  "...": {}
 },
 "overlay": {"base": "art/reference/native/bare_ronin.png", "check_with": ["bare_ronin"], "tol": 60, "min_px": 4,
  "items": {"ronin_helmet": {"slot": "helmet", "parts": ["head"]},
            "ronin_body": {"slot": "body", "parts": ["torso", "uarm_f", "uarm_b", "farm_f", "farm_b"]},
            "ronin_legs": {"slot": "legs", "parts": ["pelvis", "thigh_f", "thigh_b", "shin_f", "shin_b"]}}}
}
```

Rules the tool applies:

- **Never give a `pivot`** (and never `"rig": true`): pivots come from the rig. Only the Gladiator's own spec sets them. Keep each part's `z` exactly as in the table above.
- **Who gets a pixel.** `first` polygons claim before anything else. After that, parts are tried in the order they are written in `"parts"`, and the first part whose `poly` holds the pixel takes it. So write the parts front to back (`off`, `farm_f`, `uarm_f`, `head`, `farm_b`, `uarm_b`, `main`, `pelvis`, `shin_f`, `thigh_f`, `shin_b`, `thigh_b`, `torso`), and let polygons of back parts be generous: a front part's polygon has already taken what is its own.
- **`only`**: a list of hex colours (read them from the label image's quantized panel or the printed palette). The part takes only pixels near those colours, plus its own outline. Use it for a thin thing that crosses other parts: a sword blade lying over a leg, a spear shaft crossing the body.
- **`fill`**: polygons over areas where a part in front hides this part at rest. The part grows its nearest colours into them, so no hole opens when the front part moves away. Every part that another part overlaps needs fills: the torso under both arms and under the head and pelvis, the pelvis under the thighs, thighs under the pelvis and shins, upper arms under forearms, the far arm under the weapon and torso. The tool also fills a small disc (`joint_radius`) at each joint by itself.
- **Outlines** are added only where a part is hidden at rest or the source already has outline, so the rest pose rebuilds the source exactly.
- **`meta`**: extra manifest fields per item. For a weapon: `class`, `tip` (the far end of the blade or head, a source pixel on the weapon), `grip2` (for two-handed weapons, the place on the grip for the second hand: a few px from the grip pivot, away from the blade), `trail` (the stretch of the grip-to-tip line that leaves a swing streak; [0.3, 1.0] for blades, [0.75, 1.0] for an axe or club head, [0.8, 1.0] for a spear point). For a helmet that leaves hair showing (a headband, a hat that is not a helmet): `"hides_hair": false`.
- **`hair`** (in a bare body's spec): `{"item": "hair_<w>", "skull": poly}`. Head pixels outside the skull polygon become the hair item; draw the skull polygon around the face, ears, neck and the bald scalp line. Use it when the warrior has hair that a full helmet from another set should hide. Leave it out for shaved or fully covered heads.
- **`overlay`**: armour is whatever differs from the bare body by more than `tol`. `keep` polygons force pixels into the armour (armour the same colour as skin), `drop` polygons force them out (AI noise on skin, a shadow). Specks smaller than `min_px` are dropped. `"extra": {"pelvis": [poly]}` on an item claims pixels of a part outside its slot (a body item's surcoat skirt hanging over the pelvis). `"cross": ["bare_<other>"]` adds a preview row with the armour on another body.

## The loop

```
python tools/art/cut_doll.py art/cuts/bare_ronin.json --labels art/previews/cut/bare_ronin_labels.png --preview art/previews/cut/bare_ronin.png
python tools/art/cut_doll.py art/cuts/ronin.json      --labels art/previews/cut/ronin_labels.png      --preview art/previews/cut/ronin.png
```

Cut the bare body first; the overlay check needs it. Then read both pictures:

- **Labels** (3 panels at x6 with a 10 px grid and coordinates): the quantized source; the parts in flat colours (red = an opaque pixel no part took, white dots = the rig's joints, white area = hair); and with an overlay the armour mask (bright = armour, dim = bare body). Read polygon corners off the grid.
- **Preview**: the loadout in seven stress poses on a checker (`rest`, `windup`, `thrust`, `arms_up`, `kick`, `crouch`, `spin`). Rows: `full`, then `bare + armour`.

It is done when:

1. The tool prints `differs from the source in 0 of N pixels` for the full cut, and no `opaque pixels in no part` warning. Red in the label image shows what is missing.
2. The overlay line is small: under about 60 pixels at colour tolerance 90, and no `armour pixels belong to parts no overlay item lists` warning that matters (weapon and off-hand pixels are fine).
3. In every stress pose: no hole or checker showing through at a shoulder, elbow, hip or knee; no stray pixels of one part travelling with another (a bit of chest on the arm, a hand on the weapon, the weapon's hand guard on the forearm); the weapon is whole and turns about the hand; the head carries its whole helmet, crest and beard.
4. `bare + armour` looks like `full` in every pose, and the bare row alone has no armour left on it (check the bare body's own preview).

Typical fixes: a hole at a joint = add or widen a `fill` on the part behind; a stray chunk = move the polygon edge between the two parts (it should cross the limb at the joint, the white dot); weapon pixels on the leg = tighten `only`, or add a `first` polygon for the weapon where it crosses; skin read as armour = `drop`; armour missed = `keep` or a lower `tol`.

Then run `python tools/art/registry.py`; it lists what each warrior still lacks.

## Sheets

```
python tools/art/cut_sheet.py art/cuts/weapons_katana.json --labels art/previews/cut/weapons_katana_labels.png --preview art/previews/cut/weapons_katana.png
```

Spec: `{"src", "art_source", "colours": 18, "slot": "main", "class": "katana", "items": {"katana_t1": {"box": [x0, y0, x1, y1], "grip": [x, y], "tip": [x, y], "grip2": [x, y], "trail": [0.3, 1.0], "name": "Rusty katana"}}}`. `box` holds the whole item and nothing of its neighbours. `grip` is the middle of the handle where the hand closes; it becomes the pivot. The tool turns each weapon so it sits in the hand at the angle its class's lead warrior holds his own (so cut the six lead warriors first and run `registry.py`). The preview shows each item in the lead warrior's hand in the stress poses: the hand must sit on the handle and the weapon must point the way his own does. For an off-hand (`"slot": "off"`, no class), `grip` is where the near fist holds it: the middle of a shield's back.

## Rules that are not about pixels

- Player colours P1 `#d94040`, P2 `#4070d9`, P3 `#e0c030`, P4 `#40b050` are reserved; if a reference uses one as an armour's main colour, report it, do not recolour by hand.
- Log every reference used in `docs/ai_assets.md` (tool, date, what the tools changed). A human pass is still needed before any of it ships (PLAN §1).

"""Redraw route, last step: a fighter's cells (redraw.py cells) -> art/frames/<fighter>/<move>.png strips and <fighter>.json.

  python tools/art/model3d/strips.py ronin [content/moves/katana.json]
  python tools/art/model3d/strips.py --wrap ronin gladiator     re-wraps the strips already in art/frames into rows

A strip is a grid of COLS cells a row (the manifest's "cols"): drawing i is at column i % COLS, row i // COLS, so no
strip passes MAX_W (4096, the size every GPU takes). A strip of COLS drawings or fewer is one row, as before.

With a moves file, every drawing on screen while a hitbox is out gets a slash trail from the drawing out to each hitbox
centre that sits off it (audit ANIM-7: "Lengthen the blade's trail; do not shorten the hitboxes"), except a move with
its own slash-effect sheet in art/fx/<fighter>/<move>.png, whose effect covers the hitboxes. Check with hitfit.py.

Reads tools/art/model3d/anims_<fighter>/<move>.json (timing) and art/reference/<fighter>/<move>_a/cell_NN.png (the drawn
drawings; a move may have drawn only some of the rig's drawings). A first drawing that was not drawn because it is the
same pose as another move's first drawing is taken from that move (SAME). Checks itself before writing anything.
"""
import glob
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from redraw import sword  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
CELL, ANCHOR, MAX_W = (256, 160), (112, 144), 4096
COLS = MAX_W // CELL[0]
# moves that start in the stance and were not given their own first drawing
SAME = {**{m: "idle" for m in ("jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "usmash", "dsmash")},
        **{m: "nair" for m in ("fair", "bair", "uair", "dair")}}
# moves that end standing on the stage: the last drawing is moved down onto the floor, the two before it part of the way,
# so the next animation does not drop him (audit ANIM-6)
LAND = ("ledge_climb", "ledge_roll")
# lying poses: each drawing is raised so nothing sinks under the floor (the review of 2026-12-15: knees and backs
# were drawn 5 to 16 art px into the stage); raise only, so a bounce in the air stays in the air
LIE = ("knockdown", "down_wait", "getup", "getup_attack", "getup_roll_f", "getup_roll_b")
FLOOR = ANCHOR[1] - 1   # the standing feet's lowest row ends here (box bottom 143)
EXTRA = ("teeter", "shield_break")   # drawn after the Gladiator's first strips, so not in its old manifest


def wrap(strip, cell=CELL):
    """One row of drawings -> rows of COLS (the game's layout). A strip of COLS drawings or fewer comes back as is."""
    n = strip.width // cell[0]
    if n <= COLS:
        return strip
    out = Image.new("RGBA", (COLS * cell[0], -(-n // COLS) * cell[1]))
    for i in range(n):
        out.paste(strip.crop((i * cell[0], 0, (i + 1) * cell[0], cell[1])), (i % COLS * cell[0], i // COLS * cell[1]))
    assert out.width <= MAX_W and out.height <= MAX_W, f"{n} drawings do not fit {MAX_W} px"
    return out


def cell_box(man, i):
    """Drawing i's box in its strip, for any reader: (left, top, right, bottom). Old manifests (no "cols") are one row."""
    (cw, ch), cols = man["cell"], man.get("cols", 1 << 30)
    return (i % cols * cw, i // cols * ch, i % cols * cw + cw, i // cols * ch + ch)


def rewrap(fighter):
    """Wraps art/frames/<fighter>'s strips into rows in place and writes "cols"; checks every drawing kept its pixels."""
    out = ROOT / "art/frames" / fighter
    man = json.loads((out / f"{fighter}.json").read_text("utf-8"))
    assert man.get("cols", COLS) == COLS and tuple(man["cell"]) == CELL, f"{fighter}: already wrapped another way"
    old = {**man, "cols": 1 << 30}
    for name, e in man["anims"].items():
        im = Image.open(out / e["png"]).convert("RGBA")
        if im.width <= MAX_W and im.height == CELL[1]:
            continue                                     # one row that fits: left as it is
        new = wrap(im)
        for i in range(e["frames"]):
            assert new.crop(cell_box(man | {"cols": COLS}, i)).tobytes() == im.crop(cell_box(old, i)).tobytes(), (name, i)
        new.save(out / e["png"])
        print(f"{fighter} {name}: {im.size} -> {new.size}")
    man = {k: man[k] for k in ("warrior", "cell", "anchor")} | {"cols": COLS} | {k: v for k, v in man.items() if k not in ("warrior", "cell", "anchor", "cols")}
    (out / f"{fighter}.json").write_text(json.dumps(man, indent=1) + "\n", "utf-8")


def lift(strip):
    """Raises each cell of a strip whose drawing reaches below the floor until its lowest pixel is on the floor."""
    out = Image.new("RGBA", strip.size)
    for x in range(0, strip.width, CELL[0]):
        c = strip.crop((x, 0, x + CELL[0], CELL[1]))
        box = c.getbbox()
        dy = min(0, FLOOR - box[3]) if box else 0
        assert not box or box[1] + dy >= 0, "a raised drawing leaves the cell"
        out.paste(c, (x, dy))
    return out


def source(fighter, name):
    """The drawings' folder and its action: art/reference/<fighter>/dense/<name>/ with its action.json when the dense
    redraw made one, else <name>_a/ with tools/art/model3d/anims_<fighter>/<name>.json."""
    dense = ROOT / "art/reference" / fighter / "dense" / name
    if (dense / "action.json").exists():
        return dense, json.loads((dense / "action.json").read_text("utf-8"))
    return (ROOT / "art/reference" / fighter / f"{name}_a",
            json.loads((ROOT / f"tools/art/model3d/anims_{fighter}/{name}.json").read_text("utf-8")))


TRAIL = ((150, 170, 190, 255), (235, 240, 245, 255))   # edge, core: pale steel, flat colours like the drawings
GAP = 4                                                  # art px; hitfit.py allows 5


def trails(strip, a, moves):
    """Draws a slash smear for every off-drawing hitbox centre: from the sword's tip, sweeping around the hands (radius and
    angle both eased) out to the centre, thickest in its middle. With no sword found it starts at the nearest drawn pixel."""
    cw, ch = CELL
    for hb in moves.get("hitboxes", []):
        for f in range(hb["from"], hb["to"] + 1):
            i = max(k for k, t in enumerate(a["at"]) if t <= f)
            cell = strip.crop((cw * i, 0, cw * i + cw, ch))
            arr = np.array(cell)
            ys, xs = np.nonzero(arr[..., 3])
            try:
                _, c, u, along = sword(arr)
                hands, tip = c + u * along.min(), c + u * along.max()          # (y, x)
            except AssertionError:
                hands = tip = None
            dr = ImageDraw.Draw(cell)
            for x, y in [(hb["x"], hb["y"])] + ([(hb["x2"], hb["y2"])] if "x2" in hb else []):
                px, py = ANCHOR[0] + 2 * x, ANCHOR[1] - 1 + 2 * y
                if np.hypot(xs - px, ys - py).min() <= GAP:
                    continue
                h0, t0 = hands, tip
                if tip is None or np.hypot(py - hands[0], px - hands[1]) < 0.7 * np.hypot(*(tip - hands)):
                    k = int(np.hypot(xs - px, ys - py).argmin())    # no sword, or a centre inside the blade's reach
                    h0 = t0 = np.array([ys[k], xs[k]], float)
                r0, a0 = np.hypot(*(t0 - h0)), np.arctan2(*(t0 - h0))
                r1, a1 = np.hypot(py - h0[0], px - h0[1]), np.arctan2(py - h0[0], px - h0[1])
                da = (a1 - a0 + np.pi) % (2 * np.pi) - np.pi
                n = max(int(abs(da) * max(r0, r1) + abs(r1 - r0)), 1)
                pts = []
                for j in range(n + 1):
                    t = j / n
                    r, ang = r0 + (r1 - r0) * t, a0 + da * t
                    pts.append((h0[1] + r * np.cos(ang), h0[0] + r * np.sin(ang), 1 + 2.5 * np.sin(np.pi * min(t * 0.8 + 0.2, 1))))
                for grow, col in ((1, TRAIL[0]), (0, TRAIL[1])):
                    for qx, qy, w in pts:
                        w = w + grow - 1
                        dr.ellipse((round(qx - w), round(qy - w), round(qx + w), round(qy + w)), fill=col)
            strip.paste(cell, (cw * i, 0))


def build(fighter, moves_path=None):
    ref, out = ROOT / "art/reference" / fighter, ROOT / "art/frames" / fighter
    names = dict.fromkeys([*json.loads((ROOT / "art/frames/gladiator/gladiator.json").read_text("utf-8"))["anims"], *EXTRA])
    anims, strips = {}, {}
    for name in names:
        folder, act = source(fighter, name)
        cells = {int(re.findall(r"cell_(\d+)\.png", p)[0]): p for p in glob.glob(f"{folder}/cell_*.png")}
        if 0 not in cells and name in SAME:
            cells[0] = f"{source(fighter, SAME[name])[0]}/cell_00.png"
        ns = sorted(cells)
        assert ns and ns[0] == 0, f"{name}: no first drawing"
        assert -(-len(ns) // COLS) * CELL[1] <= MAX_W, f"{name}: {len(ns)} drawings make a strip taller than {MAX_W}"
        at = [act["drawings"][n]["at"] for n in ns]
        assert at[0] == 0 and at == sorted(set(at)) and at[-1] < act["len"], f"{name}: bad frame starts {at}"
        strip = Image.new("RGBA", (CELL[0] * len(ns), CELL[1]))
        for i, n in enumerate(ns):
            c = Image.open(cells[n]).convert("RGBA")
            assert c.size == CELL, f"{cells[n]}: {c.size}"
            assert c.getbbox(), f"{cells[n]}: empty"
            dy = 0
            if name in LAND and i >= len(ns) - 3:
                last = Image.open(cells[ns[-1]]).convert("RGBA").getbbox()[3]
                dy = (ANCHOR[1] - last) * (i - (len(ns) - 4)) // 3
            strip.paste(c, (CELL[0] * i, dy))
        e = {"png": f"{name}.png", "frames": len(ns), "at": at, "len": act["len"], "loop": bool(act["loop"])}
        if act.get("active"):
            e["active"] = act["active"]
            # every active game frame shows a drawing made for the hit (ANIM-7: nothing hits with no blade drawn)
            if len(act.get("roles", [])) == len(act["drawings"]):
                e["roles"] = [act["roles"][n] for n in ns]
        if act.get("charge") is not None:
            e["charge"] = act["charge"]
        if act.get("ground") is not None:
            e["ground"] = act["ground"]
        e["art_source"] = (f"Redraw route: rig poses tools/art/model3d/anims_{fighter}/{name}.json, drawn by an image model "
                           f"(docs/ai_assets.md), cut by tools/art/model3d/redraw.py, packed by strips.py")
        anims[name], strips[name] = e, lift(strip) if name in LIE else strip
    if moves_path:
        fx = ROOT / "art/fx" / fighter                   # a move with its own slash-effect sheet needs no baked trail
        for name, mv in json.loads((ROOT / moves_path).read_text("utf-8"))["moves"].items():
            if not (fx / f"{name}.png").exists():
                trails(strips[name], anims[name], mv)
    for name in LAND:
        w = strips[name].width
        assert strips[name].crop((w - CELL[0], 0, w, CELL[1])).getbbox()[3] == ANCHOR[1], f"{name}: does not end on the floor"
    out.mkdir(parents=True, exist_ok=True)
    for name, strip in strips.items():
        wrap(strip).save(out / f"{name}.png")
    (out / f"{fighter}.json").write_text(json.dumps({"warrior": fighter, "cell": list(CELL), "anchor": list(ANCHOR), "cols": COLS, "anims": anims}, indent=1) + "\n", "utf-8")
    print(f"{fighter}: {len(anims)} strips, {sum(a['frames'] for a in anims.values())} drawings -> {out}")


if __name__ == "__main__":
    if sys.argv[1] == "--wrap":
        for f in sys.argv[2:]:
            rewrap(f)
    else:
        build(*sys.argv[1:3])

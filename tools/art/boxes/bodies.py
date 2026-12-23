"""Bakes the body that can be hit from a fighter's drawings: content/boxes/<fighter>.json, version 2 (update 14).

  python tools/art/boxes/bodies.py knight [chief huscarl monk shinobi]     bake and write
  python tools/art/boxes/bodies.py knight --sheet out.png [anim ...]       the capsules over the drawings, to be looked at

Head, trunk, arms and legs count; weapons, cloak, feather crown and loose cloth do not. A drawing is brought to the size it is
shown at (2 px a game px), what is not body is taken off by its colour (BODY) and everything thinner than a limb by an opening,
and the rest is covered with at most MOST capsules that lie inside it. Whole numbers in the file: [ax, ay, bx, by, r], half game
px from the feet, x ahead. A corner drawing's (the ledge) are from the stage's corner, with the manifest's own offset added.
STEADY animations get one set for all their drawings: the sim does not keep where in them he is. Bake again when a drawing changes
(tests/core/test_boxes.gd compares the timing). Hand corrections: tools/art/boxes/fix/<fighter>_body.json, {anim: {drawing: rows}}.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[3]
MOVES = {"knight": "longsword", "chief": "tomahawks", "huscarl": "dane_axe", "monk": "staff", "shinobi": "kusarigama"}
STEADY = {"idle": 0.5, "walk": 0.35, "run": 0.35, "jump": 0.5, "fall": 0.5, "fastfall": 0.5, "double_jump": 0.4, "helpless": 0.5,
          "teeter": 0.5, "dizzy": 0.5, "grab_hold": 0.5}  # the share of the time a px is body
STATES = """dash turn turn_run turn_dash skid crouch jumpsquat land landing_lag special_land footstool_jump ledge_catch ledge_hang ledge_climb
 ledge_roll ledge_jump shield shield_stun shield_break dizzy_out knockdown down_wait getup getup_roll_f getup_roll_b roll_f roll_b spot_dodge
 air_dodge hit hurt_high hurt_low hurt_air hurt_spike hurt_heavy tumble grab grab_dash grab_pivot grab_pull grab_pummel grab_release throw_f
 throw_b throw_u throw_d thrown held held_hit stooled tread_fall parry taunt""".split()
W, H, GX, GY = 360, 360, 170, 250  # the px a drawing is laid on
MOST, LEAST = 7, 45  # capsules a drawing, and the px a further one must add
OPEN = 3.0
SIDE = 15  # px: the widest capsule's radius


def disk(r):
    n = math.ceil(r)
    y, x = np.mgrid[-n:n + 1, -n:n + 1]
    return x * x + y * y <= r * r + 0.5


def biggest(m, least=0):
    lab, n = ndimage.label(m, np.ones((3, 3)))
    if n == 0:
        return m
    size = ndimage.sum(m, lab, range(1, n + 1))
    return np.isin(lab, [k + 1 for k in range(n) if size[k] == size.max()])


def not_body(who, a):
    """The px of his cloak or crown, by colour."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 0
    if who == "chief":    # cream feathers, their red and black tips fall to the opening
        cream = on & (np.minimum(np.minimum(r, g), b) > 120) & (r - b < 95) & (r >= g)
        cream = ndimage.binary_opening(ndimage.binary_closing(cream, disk(3)), disk(3))
        return ndimage.binary_dilation(cream, disk(1)) & on
    if who == "huscarl":  # the green cloak
        green = on & (g > r + 2) & (g > b + 4)
        green = ndimage.binary_opening(ndimage.binary_closing(green, disk(2)), disk(1.5))
        return green & on
    return np.zeros(on.shape, bool)


class Art:
    def __init__(self, who):
        self.who, self.dir = who, ROOT / "art/frames" / who
        self.man = json.loads((self.dir / f"{who}.json").read_text("utf-8"))
        self.sheets = [Image.open(self.dir / s).convert("RGBA") for s in self.man["sheets"]]

    def cell(self, name, i):
        s, x, y, w, h, left, top = self.man["anims"][name]["rects"][i]
        z = self.man["zoom"]
        a = np.array(self.sheets[s].crop((x, y, x + w, y + h)))
        a[a[..., 3] < 128] = 0
        im = Image.fromarray(a).resize((max(1, round(w * z)), max(1, round(h * z))), Image.NEAREST)
        out = Image.new("RGBA", (W, H))
        out.paste(im, (round(GX + left * z), round(GY + top * z)))
        return np.array(out)

    def body(self, name, i):
        a = self.cell(name, i)
        m = (a[..., 3] > 0) & ~not_body(self.who, a)
        line = self.man["anims"][name].get("blades")
        if line and line[i]:
            d = ImageDraw.Draw(img := Image.new("1", (W, H)))
            b = line[i]
            d.line([GX + b[0], GY + b[1], GX + b[2], GY + b[3]], fill=1, width=7)
            cut = m & ~np.array(img)
            m = cut if cut.sum() > 0.7 * m.sum() else m
        core = biggest(ndimage.binary_opening(m, disk(OPEN)))
        return core


def fit(m):
    """Capsules inside mask m, the one that covers most of what is left first."""
    if m.sum() < 60:
        return []
    ys, xs = np.nonzero(m)
    y0, x0 = max(ys.min() - 4, 0), max(xs.min() - 4, 0)
    m = m[y0:ys.max() + 5, x0:xs.max() + 5]
    dt = ndimage.distance_transform_edt(m)
    ys, xs = np.nonzero(m)
    px = np.stack([xs, ys], 1).astype(np.float32)
    ridge = m & (dt >= ndimage.maximum_filter(dt, 3) - 0.35) & (dt >= OPEN)
    cand = np.argwhere(ridge)[:, ::-1].astype(np.float32)
    if len(cand) == 0:
        return []
    pts = [int(np.argmax(dt[ridge]))]     # far apart along the middle lines
    far = np.hypot(*(cand - cand[pts[0]]).T)
    while len(pts) < 56 and far.max() > 2.5:
        pts.append(int(far.argmax()))
        far = np.minimum(far, np.hypot(*(cand - cand[pts[-1]]).T))
    p = cand[pts]
    caps = []
    for i in range(len(p)):
        for j in range(i, len(p)):
            n = max(int(np.hypot(*(p[j] - p[i]))), 1)
            t = np.linspace(0, 1, n + 1)[:, None]
            q = np.rint(p[i] + (p[j] - p[i]) * t).astype(int)
            along = dt[q[:, 1], q[:, 0]]
            if along.min() < OPEN:
                continue
            for r in {round(min(along.min() + 0.5, SIDE)), round(min(np.percentile(along, 35) + 0.5, SIDE))}:
                caps.append((*p[i], *p[j], r))
    c = np.array(caps, np.float32)
    d = c[:, 2:4] - c[:, :2]
    ll = np.maximum((d * d).sum(1), 1e-6)
    cover = np.zeros((len(c), len(px)), bool)
    for k in range(0, len(c), 400):
        w = px[None] - c[k:k + 400, None, :2]
        t = np.clip((w * d[k:k + 400, None]).sum(2) / ll[k:k + 400, None], 0, 1)[..., None]
        cover[k:k + 400] = ((w - t * d[k:k + 400, None]) ** 2).sum(2) <= c[k:k + 400, None, 4] ** 2
    area = 2 * c[:, 4] * np.sqrt((d * d).sum(1)) + math.pi * c[:, 4] ** 2
    spill = np.maximum(area - cover.sum(1), 0)
    left = np.ones(len(px), bool)
    rows = []
    while len(rows) < MOST:
        gain = (cover & left).sum(1) - 1.2 * spill
        k = int(gain.argmax())
        if gain[k] < LEAST:
            break
        rows.append([int(c[k, 0]) + x0 - GX, int(c[k, 1]) + y0 - GY, int(c[k, 2]) + x0 - GX, int(c[k, 3]) + y0 - GY, int(c[k, 4])])
        left &= ~cover[k]
    return rows


def names(who, man):
    mv = json.loads((ROOT / f"content/moves/{MOVES[who]}.json").read_text("utf-8"))
    own = [n for part in (mv, mv.get("moves", {}), mv.get("specials", {})) for n, v in part.items() if isinstance(v, dict) and "kind" in v]
    want = set(STATES) | set(STEADY)
    for n in own:
        want |= {n} | {n + s for s in ("_charge", "_release", "_hold", "_hit", "_air", "_land", "_up", "_down", "_up_land", "_down_land")}
    return [n for n in man["anims"] if n in want]


def bake(who):
    art = Art(who)
    fixp = Path(__file__).parent / "fix" / f"{who}_body.json"
    fix = json.loads(fixp.read_text("utf-8")) if fixp.exists() else {}
    anims = {}
    for name in names(who, art.man):
        a = art.man["anims"][name]
        n, own = a["frames"], fix.get(name, {})
        masks = [art.body(name, i) for i in range(n)]
        if name in STEADY:
            time = np.diff(a["at"] + [a["len"]])
            share = sum(m * float(t) for m, t in zip(masks, time)) / sum(time)
            m = biggest(ndimage.binary_opening(share >= STEADY[name], disk(2)))
            cells = [fit(m)]
        else:
            cells = [fit(m) for m in masks]
        cells = [own.get(str(i), c) for i, c in enumerate(cells)]
        for i, c in enumerate(cells):
            if not c:
                print(f"{who} {name} drawing {i}: no body")
        e = {"at": [0] if name in STEADY else a["at"], "len": a["len"], "static": name in STEADY, "loop": bool(a.get("loop")), "cells": cells}
        if "corner" in a:
            e["corner"] = [math.floor(v + 0.5) for v in a["corner"][:2]] + [math.ceil(v) for v in a["corner"][2:]]
        anims[name] = e
    return {"version": 2, "fighter": who, "scale": 2, "anims": anims}


def dumps(side):
    def plain(v):  # numpy's own whole numbers
        return int(v)

    lines = ['{"version": 2, "fighter": "%s", "scale": 2,' % side["fighter"], ' "anims": {']
    todo = list(side["anims"].items())
    for k, (name, a) in enumerate(todo):
        head = json.dumps({x: v for x, v in a.items() if x != "cells"})[:-1]
        lines.append(f'  "{name}": {head}, "cells": [')
        lines += ["   " + json.dumps(c, separators=(",", ":"), default=plain) + ("," if i + 1 < len(a["cells"]) else "") for i, c in enumerate(a["cells"])]
        lines.append("  ]}" + ("," if k + 1 < len(todo) else ""))
    return "\n".join(lines + [" }", "}"]) + "\n"


def outline(d, row, col, z, ox, oy):
    x, y, x2, y2, r = (v * z for v in row)
    x, x2, y, y2 = x + ox, x2 + ox, y + oy, y2 + oy
    g = math.degrees(math.atan2(y2 - y, x2 - x))
    p, q = -math.sin(math.radians(g)) * r, math.cos(math.radians(g)) * r
    d.line([x + p, y + q, x2 + p, y2 + q], fill=col)
    d.line([x - p, y - q, x2 - p, y2 - q], fill=col)
    d.arc([x - r, y - r, x + r, y + r], g + 90, g + 270, fill=col)
    d.arc([x2 - r, y2 - r, x2 + r, y2 + r], g - 90, g + 90, fill=col)


def sheet(who, side, path, only, cols=12, z=1):
    art = Art(who)
    tiles, cw, ch = [], 200, 190
    for name, a in side["anims"].items():
        if only and name not in only:
            continue
        for i in range(art.man["anims"][name]["frames"]):
            t = Image.new("RGB", (W, H), (150, 165, 140))
            im = Image.fromarray(art.cell(name, i))
            t.paste(im, (0, 0), im)
            d = ImageDraw.Draw(t)
            for row in a["cells"][0 if a["static"] else i]:
                outline(d, row, (255, 30, 30), 1, GX, GY)
            t = t.crop((GX - 100, GY - 150, GX - 100 + cw, GY - 150 + ch))
            ImageDraw.Draw(t).text((2, 1), f"{name} {i}", fill=(0, 0, 0))
            tiles.append(t)
    out = Image.new("RGB", (cw * cols, ch * -(-len(tiles) // cols)))
    for k, t in enumerate(tiles):
        out.paste(t, (k % cols * cw, k // cols * ch))
    out.save(path)


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--sheet" in args:
        k = args.index("--sheet")
        sheet(args[0], json.loads((ROOT / f"content/boxes/{args[0]}.json").read_text("utf-8")), args[k + 1], args[k + 2:])
    else:
        for who in args:
            (ROOT / f"content/boxes/{who}.json").write_text(dumps(bake(who)), "utf-8", newline="\n")
            print("wrote", who)

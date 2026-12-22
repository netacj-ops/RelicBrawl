"""ronin_slash.py: the Ronin's katana slash arcs for all his attacks, art/fx/ronin/<move>.png + slash.json.

Code-drawn, no image model. Each arc follows his own drawn blade: ronin-pipeline measured the hilt and tip of every
drawing (tools/art/fx/ronin_blades.json, a copy of its shared note, from tools/art/model3d/redraw.py's sword()). Over the swing (the drawings from
just before the first active frame to the last), the arc is the band the blade's outer part sweeps: from the tip in
toward the hilt, thickest at the head (the blade now), thin at the tail; after the hit its tail runs in to the head and it
thins away. On active frames every hitbox centre (content/moves/katana.json) the arc and blade do not reach within GAP
gets a tapered reach stroke out to it (audit ANIM-7), so strips.py's baked trails can go. The look: a thin pale-steel
crescent, white edge, deep blue inner rim, unlike the Gladiator's bronze swoosh. One cell a game frame from `start`, in his
own cell (256x160, anchor 112,144, facing right; flip with facing). Run: python -B tools/art/fx/ronin_slash.py [blades.json]
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / "art/fx/ronin"
BLADES = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "tools/art/fx/ronin_blades.json"   # ronin-pipeline's
W, H, ANCHOR = 256, 160, (112, 144)
RAMP = [(44, 74, 140), (84, 134, 206), (150, 196, 245), (214, 236, 255), (255, 255, 255)]   # inner rim to edge
LEAD = 4          # game frames of swing drawn before the first active frame
FADE = 6          # game frames after the last active frame
DEPTH = 0.24      # the band's depth at its head, as a share of the blade from the tip in
TAIL = 14         # samples of swing the band keeps behind its head (2 to 3 drawings): a short, clean crescent
STEP = 8          # samples between two drawings
GAP = 4           # art px: a hitbox centre this close to the arc or the blade counts as reached (hitfit.py allows 5)


def drawing_at(at, g):
    return max(i for i, t in enumerate(at) if t <= g)


def path(blades, first, last):
    """(tip, hilt) samples along the swing from drawing `first` to `last`, STEP a step; idx[k] is drawing first+k's sample."""
    keys = [(np.array(b["tip"], float), np.array(b["hilt"], float)) if b and b.get("tip") else None
            for b in blades[first:last + 1]]
    pts, idx = [], []
    prev = None
    for k, key in enumerate(keys):
        if key is None:
            idx.append(max(len(pts) - 1, 0))
            continue
        if prev is not None:
            (t0, h0), (t1, h1) = prev, key
            # the tip swings round the hilt: hilt, blade angle and length eased, so the arc curves (no kinks)
            a0, a1 = np.arctan2(*(t0 - h0)[::-1]), np.arctan2(*(t1 - h1)[::-1])
            da = (a1 - a0 + np.pi) % (2 * np.pi) - np.pi
            l0, l1 = np.hypot(*(t0 - h0)), np.hypot(*(t1 - h1))
            for s in np.linspace(0, 1, STEP, endpoint=False)[1:]:
                h = h0 + (h1 - h0) * s
                a, ln = a0 + da * s, l0 + (l1 - l0) * s
                pts.append((h + ln * np.array([np.cos(a), np.sin(a)]), h))
        pts.append(key)
        idx.append(len(pts) - 1)
        prev = key
    return pts, idx


def band(d, pts, depth_head, k):
    """One ramp layer of the swept band over `pts` (tail first), its depth tapering from 0 to depth_head."""
    n = len(pts)
    if n < 2:
        return
    outer, inner = [], []
    for i, (tip, hilt) in enumerate(pts):
        dep = depth_head * (i / (n - 1)) ** 0.8 * (1 - k / len(RAMP))
        outer.append(tuple(tip))
        inner.append(tuple(tip + (hilt - tip) * dep))
    d.polygon(outer + inner[::-1], fill=RAMP[k] + (255,))


def reach(d, a, b, width):
    """A tapered stroke from a (the tip) out to b (a hitbox centre)."""
    a, b = np.array(a, float), np.array(b, float)
    v = b - a
    nrm = np.array([-v[1], v[0]]) / max(np.hypot(*v), 1e-6)
    for k in range(len(RAMP)):
        w = width * (1 - k / len(RAMP)) + 0.5
        d.polygon([tuple(a + nrm * w), tuple(b + v / max(np.hypot(*v), 1e-6) * 2), tuple(a - nrm * w)],
                  fill=RAMP[k] + (255,))


def centres(move, g):
    # a centre past the cell (dair's reaches 25 px under his feet) is taken at the cell's edge: nothing draws past it
    # a capsule hitbox (x2, y2) has a centre at each end: both are reached
    return [np.clip(np.array((ANCHOR[0] + 2 * hb[kx], ANCHOR[1] - 1 + 2 * hb[ky]), float), 0, (W - 1, H - 1))
            for hb in move["hitboxes"] if hb["from"] <= g <= hb["to"]
            for kx, ky in (("x", "y"), ("x2", "y2")) if kx in hb]


def nearest(img, c, blade):
    ys, xs = np.nonzero(np.array(img)[..., 3])
    n = [np.hypot(xs - c[0], ys - c[1]).min()] if len(xs) else []
    if blade and blade.get("tip"):
        h, t = np.array(blade["hilt"], float), np.array(blade["tip"], float)
        n += [np.hypot(*(h + (t - h) * s - c)) for s in np.linspace(0, 1, 32)]
    return min(n) if n else 1e9


def sheet(name, b, move):
    at, blades, act = b["at"], b["blades"], b["active"]
    start = max(0, act[0][0] - LEAD)
    end = min(b["len"] - 1, act[-1][1] + FADE)
    cells, misses = [], []
    for g in range(start, end + 1):
        img = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(img)
        for a0, a1 in act:                             # each active range has its own swing
            g0 = max(0, a0 - LEAD)
            if not g0 <= g <= a1 + FADE:
                continue
            first, last = drawing_at(at, g0), drawing_at(at, a1)
            pts, idx = path(blades, first, last)
            if len(pts) < 1:
                continue
            head = idx[drawing_at(at, min(g, a1)) - first]
            fade = max(0, g - a1) / FADE               # 0 through the hit, to 1 at the end
            tail = max(0, head - TAIL) + int(min(head, TAIL) * fade ** 0.7)
            dep = DEPTH * (1 - fade) * (0.55 if g < a0 else 1.0)
            for k in range(len(RAMP)):
                band(d, pts[tail:head + 1], dep, k)
            if a0 <= g <= a1:
                for c in centres(move, g):
                    if nearest(img, c, blades[drawing_at(at, g)]) > GAP:
                        reach(d, pts[head][0], c, 1.2)
        for a0, a1 in act:                             # check: every centre reached on an active frame
            if a0 <= g <= a1:
                for c in centres(move, g):
                    n = nearest(img, c, blades[drawing_at(at, g)])
                    if n > GAP + 0.5:
                        misses.append((name, g, c.tolist(), round(float(n), 1)))
        cell = np.array(img)
        fall = np.clip((H - 1 - np.arange(H)) / 8, 0, 1)   # fade out over the cell's last 8 rows: no hard cut at its edge
        cell[..., 3] = (cell[..., 3] * fall[:, None]).astype(np.uint8)
        cells.append(cell)
    Image.fromarray(np.concatenate(cells, axis=1)).save(OUT / f"{name}.png")
    return {"file": f"{name}.png", "cell": [W, H], "anchor": list(ANCHOR), "frames": len(cells), "ticks": 1,
            "start": start}, misses


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    blades = json.loads(BLADES.read_text(encoding="utf-8"))["moves"]
    moves = json.loads((ROOT / (sys.argv[2] if len(sys.argv) > 2 else "content/moves/katana.json")).read_text(encoding="utf-8"))["moves"]
    man = {"_note": "The Ronin's slash arcs, one sheet a move: `frames` cells of `cell` in a row, drawn in his own cell "
                    "(anchor on his ground point, facing right; flip with facing), one cell a game frame (`ticks`) from "
                    "the move's state_frame `start`. Over his frame, under the hit effects. Made by "
                    "tools/art/fx/ronin_slash.py (code-drawn, fitted to his drawn blade, reaching every hitbox centre).",
           "slash": {}}
    misses = []
    for name in blades:
        e, m = sheet(name, blades[name], moves[name])
        man["slash"][name] = e
        misses += m
    for f in OUT.glob("*.png"):
        if f.stem not in man["slash"]:
            f.unlink()
    (OUT / "slash.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    __import__("wrap_slash").crop(OUT)  # the empty space off every sheet (wrap_slash.py, beside this file)
    assert not misses, misses
    print("RONIN SLASH OK", len(man["slash"]), "moves", {m: s["frames"] for m, s in man["slash"].items()})

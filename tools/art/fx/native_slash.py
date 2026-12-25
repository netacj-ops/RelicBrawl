"""native_slash.py: weapon trails from pixelfx's own rendered sword-slash frames (the owner: "make the sword trails with
pixlefx"), not a redraw. Per move a pixelfx melee effect is rendered (fx_pixelfx.py via build_pfx.render), recoloured
to the approved muted steel/bronze, and laid on the swing by a similarity transform (rotate, scale, mirror) that puts
the crescent's two ends on the blade tip at the first and last active drawing, bulging the way the tip path bulges.
It grows over the active frames and fades over FADE frames after, at OPACITY. Output has slash.json's format.

  python -B tools/art/fx/native_slash.py <out dir> [moves,comma,separated, or all] [fighter ...]

The Knight's crescent is bent onto the blade's path through his drawings (on_blade). After a swap (tools/art/keys.py) run it
again: python -B tools/art/fx/native_slash.py art/fx all knight
"""
import json
import os
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import build_pfx as bp  # noqa: E402
import pfx_trail as pt  # noqa: E402
import wrap_slash  # noqa: E402

FX = {  # pixelfx id: (frames while the edge is out, frames for the fade); picked per move by MOVE_FX
    "melee/sword-slash": ((1, 2, 3), (5, 7, 9)),
    "melee/scythe-reap": ((6, 9, 12), (24, 27, 30)),
    "melee/spin-slash": ((3, 5, 6), (8, 10, 12)),
}
MOVE_FX = {"fsmash": "melee/scythe-reap", "nair": "melee/spin-slash"}   # the rest: sword-slash
OPACITY, FADE = 0.68, 3   # the leading edge's; the body is EDGE_LO of it (about 0.37), so the whole reads about 0.42
EDGE_LO = 0.55
LEAD = 4                 # drawings before the hit frames count toward the swing (the blade coming through)
SWEEP = np.radians(75)   # the shortest arc laid behind the blade
MAXSWEEP = np.radians(110)   # and the longest: a longer trail hangs over the body (the Ronin fsmash)
MINR = 34                # px: the arc's least radius, tip to pivot
HITS = {w: json.loads((bp.ROOT / "content/moves" / f).read_text(encoding="utf-8"))["moves"]
        for w, f in (("ronin", "katana.json"), ("gladiator", "short_sword.json"))}
HEAVY = ("fsmash", "usmash", "dsmash", "dash_attack")   # the Knight's: the trail covers more of the blade
SPIKE = {("dair", 16): 1, ("dair", 17): 2, ("dash_attack", 14): 2, ("dash_attack", 15): 3, ("dash_attack", 16): 4}   # frames of his two stabs -> the thrust's frame


EDGE = {tuple(pt.STEEL_BLUE[0]): (214, 222, 234), tuple(pt.BRONZE[0]): (248, 226, 184)}   # each blade's highlight
LIFT = {tuple(pt.STEEL_BLUE[0]): 0.15, tuple(pt.BRONZE[0]): 0.75}   # how far each ramp moves toward it


def frames(pid, ramp):
    """The effect's frames, recoloured by luminance rank onto the trail ramp (no white top), sparks dropped."""
    bp.SRC = pathlib.Path("D:/RelicBrawl-work/scratch/fable-refine/natslash/src")
    bp.SRC.mkdir(parents=True, exist_ok=True)
    hexr = ",".join("#%02x%02x%02x" % c for c in ramp)
    opts = {"sparks": ["#%02x%02x%02x" % ramp[0]] * 4}
    out = bp.render(pid.replace("/", "_") + str(ramp[0][0]), pid, hexr, False, opts)  # rendered in the ramp, remapped below
    ims = [np.array(Image.open(f).convert("RGBA")) for f in sorted((out / "frames").glob("*.png"))]
    # a cut, not dust: only the ramp's upper steps (its dark ones read brown at this opacity on sand), and a leading
    # edge a little brighter, toward the blade's own highlight
    hi = np.array(EDGE[tuple(ramp[0])], float)
    r = np.array(ramp[2:], float)
    r = r * (1 - LIFT[tuple(ramp[0])]) + hi * LIFT[tuple(ramp[0])]   # bronze darker than sand reads as mud: lift it
    r[-1] = r[-1] * 0.6 + hi * 0.4
    for a in ims:
        on = a[..., 3] > 0
        lum = a[..., :3].astype(float) @ [0.299, 0.587, 0.114]
        top = max(1.0, lum[on].max()) if on.any() else 1.0   # the effect's brightest step lands on the ramp's top
        k = np.clip((lum / top * (len(r) - 1)).round().astype(int), 0, len(r) - 1)
        a[..., :3][on] = r[k[on]].astype(np.uint8)
        a[..., 3][on] = (255 * (EDGE_LO + (1 - EDGE_LO) * (k[on] / (len(r) - 1)) ** 2)).astype(np.uint8)
    return ims


def ends(a):
    """The crescent's two ends (farthest pair of drawn pixels) and its bulge point (farthest from that chord)."""
    ys, xs = np.nonzero(a[..., 3])
    p = np.stack([xs, ys], 1).astype(float)
    s = p[:: max(1, len(p) // 400)]
    d = ((s[:, None] - s[None]) ** 2).sum(-1)
    i, j = np.unravel_index(d.argmax(), d.shape)
    e0, e1 = s[i], s[j]
    n = np.array([-(e1 - e0)[1], (e1 - e0)[0]]) / np.hypot(*(e1 - e0))
    off = (p - e0) @ n
    lum = a[ys, xs, :3].astype(float) @ [0.299, 0.587, 0.114]
    near = lambda e: lum[np.hypot(*(p - e).T) < 10].sum()   # the head is the thick bright end: it goes on the tip
    if near(e0) > near(e1):
        e0, e1 = e1, e0
    return e0, e1, p[np.abs(off).argmax()]


def side(a, b, c):
    return np.sign((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) or 1.0


def place(img, src, A, t, size):
    """Paste src transformed by x' = A x + t (2x2, 2) into img (H, W, 4 float), nearest, alpha over."""
    H, W = size[1], size[0]
    Ai = np.linalg.inv(A)
    ys, xs = np.mgrid[0:H, 0:W]
    q = np.stack([xs + 0.5, ys + 0.5], -1) - t
    s = q @ Ai.T
    sx, sy = np.floor(s[..., 0]).astype(int), np.floor(s[..., 1]).astype(int)
    ok = (sx >= 0) & (sy >= 0) & (sx < src.shape[1]) & (sy < src.shape[0])
    c = np.zeros((H, W, 4))
    c[ok] = src[sy[ok], sx[ok]] / 255
    al = c[..., 3:] * OPACITY
    under = img[..., 3:] * (1 - al)
    out = al + under                                   # straight (not premultiplied) alpha, as the sheet stores it
    img[..., :3] = np.where(out > 0, (c[..., :3] * al + img[..., :3] * under) / np.maximum(out, 1e-6), 0)
    img[..., 3:] = out


def fit(past, hilt, tip, e0, e1, eb):
    """The similarity (x' = A x + t) putting the effect's crescent (ends e0, e1, bulge eb) round the hilt, from where the
    tip was (past[0]) to the tip now, at least SWEEP wide, bulging away from the hilt."""
    r0 = max(float(np.hypot(*(tip - hilt))), 1.0)
    r = max(r0, MINR)
    hilt = tip - (tip - hilt) / r0 * r   # a short blade (the gladius) swings on the arm: pivot further back, MINR from the tip
    ang = np.unwrap(np.arctan2(past[:, 1] - hilt[1], past[:, 0] - hilt[0]))
    th1 = float(np.arctan2(tip[1] - hilt[1], tip[0] - hilt[0]))
    ang = ang + (th1 - ang[-1])                       # unwrap relative to the tip now
    d = th1 - ang[0]
    th0 = ang[0] if abs(d) >= SWEEP else th1 - (np.sign(d) or 1.0) * SWEEP
    th0 = th1 - np.clip(th1 - th0, -MAXSWEEP, MAXSWEEP)
    s0 = hilt + r * np.array([np.cos(th0), np.sin(th0)])
    s1 = tip.astype(float)
    sb = hilt + r * np.array([np.cos((th0 + th1) / 2), np.sin((th0 + th1) / 2)])
    k = complex(*(s1 - s0)) / complex(*(e1 - e0))
    R = np.array([[k.real, -k.imag], [k.imag, k.real]])
    A = R
    if side(e0, e1, eb) != side(s0, s1, sb):   # reflect across the effect's chord first
        u = (e1 - e0) / np.hypot(*(e1 - e0))
        A = R @ (2 * np.outer(u, u) - np.eye(2))
    return A, s0 - A @ e0


def fill(blades):
    """Drawings where no blade was found (behind the shield, edge-on): the blade between the nearest found before and
    after, so an arc never falls back on a drawing from earlier in the swing."""
    known = [i for i, b in enumerate(blades) if b]
    if not known:
        return blades
    out = []
    for i, b in enumerate(blades):
        if b:
            out.append(b)
            continue
        lo = max([k for k in known if k < i], default=None)
        hi = min([k for k in known if k > i], default=None)
        if lo is None or hi is None:
            out.append(blades[lo if hi is None else hi])
            continue
        u = (i - lo) / (hi - lo)
        out.append({key: [blades[lo][key][j] * (1 - u) + blades[hi][key][j] * u for j in (0, 1)] for key in ("hilt", "tip")})
    return out


# A spin seen from the side: which way each drawing's blade points, degrees from his front through the viewer's side, by its first frame
YAW = {"nair": {2: -180, 7: -20, 8: 0, 10: 20, 11: 150, 13: 180, 14: 200, 16: 340, 17: 360}}
GROWN = {"knight": json.loads((bp.ROOT / "tools/art/atlas/knight_fine.json").read_text(encoding="utf-8")).get("size", 1)}  # how much bigger he stands than his strips
RING = (11, -66, 76, 0.22)     # the ring its point runs on: middle (art px from the anchor), radius, how flat


CANVAS, GROUND = (288, 184), (126, 163)   # the Knight's trails: a cell in art px and his ground point on it


def figure(who, m, e, g):
    """Where his drawing of game frame g covers the cell."""
    n = max(i for i, f in enumerate(e["at"]) if f <= g)
    on = np.array(Image.open(bp.ROOT / f"tools/art/boxes/strips/{who}/{m}.png").convert("RGBA"))[n // 16 * 160:][:160, n % 16 * 256:][:, :256, 3] > 0
    (w, h), (ax, ay), s = CANVAS, GROUND, GROWN[who]
    row, col = (np.floor((np.arange(h) - ay) / s + 143).astype(int), np.floor((np.arange(w) - ax) / s + 112).astype(int))
    out = np.zeros((h, w), bool)
    ok = np.ix_((row >= 0) & (row < 160), (col >= 0) & (col < 256))
    out[ok] = on[np.ix_(row[(row >= 0) & (row < 160)], col[(col >= 0) & (col < 256)])]
    return out


def on_blade(who, m, cache):
    """The Knight's trail: pixelfx's own crescent bent onto the path his blade takes from drawing to drawing (tools/art/keys.py
    stores the blades), its rim on the point and its bright end on the blade as drawn now. It starts again each time the
    blade has moved and goes out while he holds still. The heavy moves' covers more of the blade."""
    e, size = json.loads((bp.ROOT / f"art/frames/{who}/{who}.json").read_text(encoding="utf-8"))["anims"][m], CANVAS
    ax, ay = GROUND
    blades = [(np.array(b["hilt"], float), np.array(b["tip"], float)) for b in
              fill([b and {"hilt": [ax + b[0], ay + b[1]], "tip": [ax + b[2], ay + b[3]]} for b in e["blades"]])]
    lean = lambda i: np.arctan2(*(blades[i][1] - blades[i][0])[::-1])   # noqa: E731
    turn = lambda i, j: (lean(j) - lean(i) + np.pi) % (2 * np.pi) - np.pi   # noqa: E731
    if "arc" not in cache:
        cache["arc"] = frames("melee/sword-slash", pt.STEEL_BLUE)
    (grow, fade), depth = FX["melee/sword-slash"], 0.85 if m in HEAVY else 0.55
    moved = [0]                # the drawings the blade has clearly moved in
    for i in range(1, len(blades)):
        if abs(turn(moved[-1], i)) > np.radians(12) or np.hypot(*(blades[i][1] - blades[moved[-1]][1])) > 10:
            moved.append(i)
    start, end = e["active"][0][0] - 2, min(e["len"] - 1, e["active"][-1][1] + FADE)
    cells = []
    for g in range(start, end + 1):
        cell = np.zeros((size[1], size[0], 4), np.uint8)
        cells.append(cell)
        now = max(i for i in moved if e["at"][i] <= min(g, end - FADE))   # none starts in the fade
        age, path, swept = g - e["at"][now], [now], 0.0
        if m in YAW:
            yaw = YAW[m]
            now = max(f for f in yaw if f <= g)
            age = g - now
        if m == "dash_attack":     # a stab straight ahead: only pixelfx's thrust, behind him, its point on his
            if (m, g) in SPIKE:
                dart = cache.setdefault("dart", frames("melee/thrust", pt.STEEL_BLUE))[SPIKE[m, g]][30:54, 20:92].copy()
                tx, ty = np.round(blades[max(i for i, f in enumerate(e["at"]) if f <= g)][1]).astype(int)
                dart[..., 3] = dart[..., 3] * OPACITY * ~figure(who, m, e, g)[ty - 12:ty + 12, tx - 72:tx]
                cell[ty - 12:ty + 12, tx - 72:tx] = dart
            continue
        if age > len(fade) or (m not in YAW and e["blades"][now] is None):
            continue
        while m not in YAW and path[0] > 0 and e["at"][now] - e["at"][path[0]] < LEAD and abs(swept + turn(path[0] - 1, path[0])) <= MAXSWEEP:
            swept += turn(path[0] - 1, path[0])
            path.insert(0, path[0] - 1)
            if abs(swept) >= SWEEP:
                break
        if len(path) < 2 and m not in YAW:
            continue
        k, u = np.meshgrid(np.linspace(0, 1, 500), np.linspace(1 - depth, 1.02, 160))
        at = k * (len(path) - 1)
        i = np.clip(at.astype(int), 0, max(len(path) - 2, 0))
        part = at - i
        hilts, longs = np.array([blades[j][0] for j in path]), np.array([np.hypot(*(blades[j][1] - blades[j][0])) for j in path])
        turns = lean(path[0]) + np.concatenate([[0], np.cumsum([turn(x, y) for x, y in zip(path, path[1:])])])
        mix = lambda v: v[i] * (1 - part) + v[np.minimum(i + 1, len(v) - 1)] * part   # noqa: E731, B023
        if m in YAW:
            cx, cy, ring, flat = [v * GROWN[who] for v in RING[:3]] + [RING[3]]
            way = np.radians(yaw[now] - 150 * (1 - k))
            x, y = ax + cx + np.cos(way) * ring * u, ay + cy + np.sin(way) * ring * u * flat
        else:
            x = mix(hilts[:, 0]) + np.cos(mix(turns)) * mix(longs) * u
            y = mix(hilts[:, 1]) + np.sin(mix(turns)) * mix(longs) * u
        # the same place on the crescent: its ellipse's numbers are in pixelfx src/fx/melee/sword-slash.js (create)
        a, rad = -2.55 + 3.5 * k, 42.5 - (1.02 - u) / depth * 15
        lx, ly = np.cos(a) * rad, np.sin(a) * rad * 0.6
        fx = (44 + 6 + lx * np.cos(-0.38) - ly * np.sin(-0.38)).astype(int)
        fy = (92 - 26 + lx * np.sin(-0.38) + ly * np.cos(-0.38)).astype(int)
        col = cache["arc"][grow[-1] if age == 0 else fade[age - 1]][fy, fx].copy()
        col[..., 3] = (col[..., 3] * OPACITY).astype(np.uint8)
        px, py = np.floor(x).astype(int), np.floor(y).astype(int)
        ok = (px >= 0) & (px < size[0]) & (py >= 0) & (py < size[1]) & (col[..., 3] > 0)
        if m in YAW:           # the half of the ring behind him is hidden by him
            ok &= (np.sin(way) > 0) | ~figure(who, m, e, g)[py.clip(0, size[1] - 1), px.clip(0, size[0] - 1)]
        cell[py[ok], px[ok]] = col[ok]
        if (m, g) in SPIKE:    # the down air's spike: pixelfx's thrust, turned to fall with the point, without its star
            dart = np.rot90(cache.setdefault("dart", frames("melee/thrust", pt.STEEL_BLUE))[SPIKE[m, g]][30:54, 20:92], -1).repeat(2, 1)
            tx, ty = np.round(blades[now][1]).astype(int)
            h, w = dart.shape[:2]
            y0, x0 = ty - h, tx - w // 2
            part = dart[max(0, -y0):]
            here = cell[max(0, y0):ty, x0:x0 + w]
            on = (part[..., 3] > 0) & (here[..., 3] == 0)
            here[on] = part[on] * np.array([1, 1, 1, OPACITY])
    return start, cells, size


def move_cells(who, m, cache):
    if who == "knight":
        return on_blade(who, m, cache)
    blades, at, active, length, size = pt.ronin(m) if who == "ronin" else pt.gladiator(m)
    blades = fill(blades)
    ramp = pt.BRONZE if who == "gladiator" else pt.STEEL_BLUE   # the approved subtle trail colours
    pid = MOVE_FX.get(m, "melee/sword-slash")
    if (pid, who) not in cache:
        cache[(pid, who)] = frames(pid, ramp)
    ims = cache[(pid, who)]
    grow, fade = FX[pid]
    e0, e1, eb = ends(ims[grow[-1]])
    start = max(0, active[0][0] - 1)
    end = min(length - 1, active[-1][1] + FADE)
    cells = [np.zeros((size[1], size[0], 4)) for _ in range(start, end + 1)]
    for a0, a1 in active:
        for pad in (LEAD, LEAD + 4, LEAD + 8):   # the blade edge-on in every active drawing: widen to the drawings round it
            span = [blades[pt.rs.drawing_at(at, g)] for g in range(max(0, a0 - pad), a1 + 1)]
            span = [b for b in span if b]
            if span:
                break
        if not span:   # no blade drawn at all (the Gladiator's bair): sweep through the hitbox centres from the chest
            hb = [h for h in HITS[who][m]["hitboxes"] if h["from"] <= a1 and h["to"] >= a0]
            span = [{"tip": [112 + 2 * h["x"], 143 + 2 * h["y"]], "hilt": [112, 100]} for h in hb]
        assert span, (who, m, "no blade or hitbox")
        drawn = {}   # game frame -> the blade drawn then (a held or edge-on drawing keeps the last one found)
        last = span[0]
        for g in range(max(0, a0 - LEAD - 8), a1 + 1):
            b = blades[pt.rs.drawing_at(at, g)] if blades and pt.rs.drawing_at(at, g) < len(blades) else None
            last = b or last
            drawn[g] = last
        if not any(blades or []):   # no blade at all: the hitbox sweep, one fit for every frame
            drawn = {g: span[-1] for g in drawn}
        A = t = None
        for g in range(a0, a1 + FADE + 1):
            if g <= a1:   # the arc fitted to the blade as drawn at g: it ends on the tip, it began where the tip was
                b = drawn[g]
                past = [drawn[q]["tip"] for q in sorted(drawn) if q <= g and q >= a0 - LEAD]
                if not any(blades or []):
                    past = [x["tip"] for x in span]
                A, t = fit(np.array(past, float), np.array(b["hilt"], float), np.array(b["tip"], float), e0, e1, eb)
                f = grow[min(len(grow) - 1, int(len(grow) * (g - a0) / max(1, a1 - a0 + 1)))]
            else:         # the fade: the last fit stays put
                f = fade[g - a1 - 1]
            if start <= g <= end:
                place(cells[g - start], ims[f], A, t, size)
    return start, [(np.clip(c, 0, 1) * 255).astype(np.uint8) for c in cells], size


def build(out, moves=None, fighters=("ronin", "gladiator")):
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    cache = {}
    for who in fighters:
        d = pathlib.Path(out) / who
        d.mkdir(parents=True, exist_ok=True)
        names = [m for m in json.loads(pt.rs.BLADES.read_text(encoding="utf-8"))["moves"] if not moves or m in moves]
        man = {"_note": f"The {who.capitalize()}'s weapon trails from pixelfx's own sword-slash frames (native_slash.py); "
                        "same format as pfx_trail.py's.", "slash": {}}
        for m in names:
            start, cs, size = move_cells(who, m, cache)
            assert any(c[..., 3].any() for c in cs), (who, m)
            img, cols = wrap_slash.sheet(cs)
            img.save(d / f"{m}.png")
            man["slash"][m] = {"file": f"{m}.png", "cell": list(size), "anchor": [GROUND[0], GROUND[1] + 1] if who == "knight" else [112, 144], "frames": len(cs),
                               "ticks": 1, "start": start}
            if cols:
                man["slash"][m]["cols"] = cols
        (d / "slash.json").write_text(json.dumps(man, indent=1) + chr(10), encoding="utf-8")
        wrap_slash.crop(d)  # the empty space off every sheet
        print("NATIVE SLASH OK", who, {m: e["frames"] for m, e in man["slash"].items()})


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] != "all" else None,
          sys.argv[3:] or ("ronin", "gladiator"))

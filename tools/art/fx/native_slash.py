"""native_slash.py: weapon trails from pixelfx's own rendered sword-slash frames (the owner: "make the sword trails with
pixlefx"), not a redraw. Per move a pixelfx melee effect is rendered (fx_pixelfx.py via build_pfx.render), recoloured
to the approved muted steel/bronze, and laid on the swing by a similarity transform (rotate, scale, mirror) that puts
the crescent's two ends on the blade tip at the first and last active drawing, bulging the way the tip path bulges.
It grows over the active frames and fades over FADE frames after, at OPACITY. Output has slash.json's format.

  python -B tools/art/fx/native_slash.py <out dir> [moves,comma,separated, or all] [fighter ...]

The Knight's are laid on his hitboxes instead (by_hitboxes): he is a few key drawings a move, so the trail is the swing,
and a move's art can be swapped without touching it: python -B tools/art/fx/native_slash.py art/fx all knight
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
        for w, f in (("ronin", "katana.json"), ("gladiator", "short_sword.json"), ("knight", "longsword.json"))}
RISING = ("jab2",)        # one held blade that comes from below; the other single-line cuts come from above
BLADE = 46               # px: the Knight's blade, guard to point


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


def by_hitboxes(who, m):
    """The swing as his hitboxes make it, one blade a game frame: the line of the hitbox out furthest from his chest, and
    before each window LEAD frames of swing-in, from the side the window's own turn (or RISING) says."""
    mv = HITS[who][m]
    blades, active = [None] * mv["len"], []
    for g in range(mv["len"]):
        out = [h for h in mv["hitboxes"] if h["from"] <= g <= h["to"] and "x2" in h]
        if not out:
            continue
        ends = lambda h: sorted(((h["x"], h["y"]), (h["x2"], h["y2"])), key=lambda p: np.hypot(p[0], p[1] + 28))   # noqa: E731
        near, far = ends(max(out, key=lambda h: np.hypot(ends(h)[1][0], ends(h)[1][1] + 28)))
        a, tip = (np.array([112 + 2 * p[0], 143 + 2 * p[1]], float) for p in (near, far))
        blades[g] = {"tip": tip, "hilt": tip - (tip - a) / np.hypot(*(tip - a)) * BLADE}
        if active and active[-1][1] == g - 1:
            active[-1][1] = g
        else:
            active.append([g, g])
    for a0, a1 in active:
        ang = np.unwrap([np.arctan2(*(b["tip"] - b["hilt"])[::-1]) for b in blades[a0:a1 + 1]])
        turn = ang[-1] - ang[0]
        way = np.sign(turn) if abs(turn) > np.radians(12) else (1.0 if np.cos(ang[0]) >= 0 else -1.0) * (-1 if m in RISING else 1)
        b = blades[a0]
        for k in range(1, LEAD + 1):
            th = ang[0] - way * SWEEP * k / LEAD
            if a0 - k >= 0 and blades[a0 - k] is None:
                blades[a0 - k] = {"hilt": b["hilt"], "tip": b["hilt"] + BLADE * np.array([np.cos(th), np.sin(th)])}
    return blades, list(range(mv["len"])), active, mv["len"], (256, 160)


def move_cells(who, m, cache):
    blades, at, active, length, size = pt.ronin(m) if who == "ronin" else pt.gladiator(m) if who == "gladiator" else by_hitboxes(who, m)
    blades = fill(blades)
    ramp = pt.BRONZE if who == "gladiator" else pt.STEEL_BLUE   # the approved subtle trail colours
    pid = "melee/sword-slash" if who == "knight" else MOVE_FX.get(m, "melee/sword-slash")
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
            man["slash"][m] = {"file": f"{m}.png", "cell": list(size), "anchor": [112, 144], "frames": len(cs),
                               "ticks": 1, "start": start}
            if cols:
                man["slash"][m]["cols"] = cols
        (d / "slash.json").write_text(json.dumps(man, indent=1) + chr(10), encoding="utf-8")
        print("NATIVE SLASH OK", who, {m: e["frames"] for m, e in man["slash"].items()})


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] != "all" else None,
          sys.argv[3:] or ("ronin", "gladiator"))

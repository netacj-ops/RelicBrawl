"""The Warchief's weapon trails: pixelfx's own sword-slash crescent (native_slash.py's frames, colours and strength) bent onto
the way each axe head goes through his drawings. Writes art/fx/chief/<move>.png and slash.json.

  python -B tools/art/fx/axe_trails.py [moves,comma,separated]

SWINGS names each arc by its drawings and which head it follows there: f the one furthest ahead, b furthest behind, u the
highest, l the lowest, or a point "9=42,-62" (px of the 960x540 screen from his ground point) where none is drawn. The heads
are found by their steel, so a repack (tools/art/atlas/pack.py) needs only another run. `weak` is a second, fainter arc;
"~" before a swing lays it behind his body. Look at the result with every change of his drawings.
"""
import ast
import json
import os
import pathlib
import re
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import native_slash as ns  # noqa: E402
import pfx_trail as pt  # noqa: E402
import wrap_slash  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[3]
WHO = "chief"
SIZE, ANCHOR = (256, 160), (112, 144)
PIVOT = np.array([2.0, -58.0])  # his chest: the arms swing round it
LIGHT, HEAVY = 0.30, 0.46       # how much of the arm's length the arc covers, from the head inward
SWINGS = {
    "jab1": (LIGHT, ["3f 4f 5f 6f 7f"]),
    "jab2": (LIGHT, ["4u 5f 6f 7f 8f"]),
    "jab3": (HEAVY, ["3f 4f 5f 6f 7f", "~3b 4b 5b 6b 7b"]),
    "ftilt": (LIGHT, ["2u 3f 4f 5f", "6u 7u 8u 9u 10f"]),
    "utilt": (LIGHT, ["3f 4f 5u 6u 7u 8u 9b"]),
    "dtilt": (LIGHT, ["3b 4l 5l 6f 7f"]),
    "dash_attack": (HEAVY, ["5f 6f 7f 8f 9f", "6u 7u 8l 9f"]),
    "fsmash": (HEAVY, ["9u 10u 11u 12u 13f 14f", "14u 15u 16u 17u 18f 19f"]),
    "usmash": (HEAVY, ["6f 7u 8u 9u 10u", "10f 11f 12b 13b"]),
    "dsmash": (HEAVY, ["3f 4f 5f 6f 7f", "3u 4u 5u 6l 7l", "10b 11u 12u 13u 14u", "~10b 11l 12l 13l 14l"]),
    "getup_attack": (LIGHT, ["~5b 7b 8b", "7f 9f 10f 11f"]),
    "nair": (LIGHT, ["1f 3f 4f", "~1b 2b 3b 4b", "5f 6f 7f 8f", "5b 6b 7b 8b"]),
    "fair": (HEAVY, ["3u 4u 5f 6f 7f"]),
    "bair": (HEAVY, ["2b 3b 4b 5b 6b 7b"]),
    "uair": (LIGHT, ["1f 2f 3u 4u", "8=30,-70 9u 10u"]),
    "dair": (HEAVY, ["2u 3u 4u 5u 6u 7f", "2l 3l 4l 5l 6l 7l"]),   # not 8: the axes rest there, after the hit
    "chop": (HEAVY, ["3u 4u 5u 6u 7f 8f", "3b 4b 5f 6f 7l 8l"]),
    "chop_air": (HEAVY, ["1u 2u 3f", "1f 2f 3l"]),
    "over": (HEAVY, ["6u 7u 8f 9f"]),   # not 10: the axe rests there, after the hit
    "nspecial": (HEAVY, ["6u 7u 8u 9=42,-62"]),
    "nspecial_air": (HEAVY, ["3b 4u 5=32,-60"]),
    "throw_f": (LIGHT, ["4f 5u 6f 7f"]),
    "throw_b": (LIGHT, ["5b 7b 8b"]),
    "throw_u": (LIGHT, ["4f 5u 6b 7b 8b"]),
    "throw_d": (LIGHT, ["3f 4u 5f 6f"]),
    "grab": (LIGHT, ["2u 3f 4f 5f"]),
    "grab_dash": (LIGHT, ["3f 4f 5f 6f"]),
    "grab_pivot": (LIGHT, ["2f 3f 4f 5f"]),
    "ledge_attack": (HEAVY, ["6u 7u 8u 9f"]),
}
FAINT = {  # half as strong: his somersault, and the touch of his bare hand (its points by hand)
    "double_jump": ["~1f 2f 3l 4b 5b 6b 7u 8u 9f", "~1b 2b 3u 4f 5f 6f 7l 8b 9b"],
    "touch": ["1=26,-34 2=36,-42 3=46,-53"],
    "touch_air": ["1=16,-40 2=34,-64"],
}
PLACES = {"ledge_attack": ((256, 208), (112, 192), np.array([5.0, -112.0]))}  # he ends up on the ledge, high over his ground point
USUAL = SIZE, ANCHOR, PIVOT
CLUB = {  # the ancestor's, a pale ramp: the club's point by hand (redesigns/chief/FX_PLAN.md 63, 64)
    "anc_fsmash": ["2=-42,-88 3=-20,-85 4=23,-83 5=44,-82 6=63,-53 7=47,-13"],
    "anc_usmash": ["1=-34,-20 2=-10,-19 3=48,-35 4=5,-105 5=-32,-88"],
    "anc_dsmash": ["1=10,-30 2=-35,-31 3=-49,-20 4=-58,-45 5=-43,-67"],
    "anc_answer": ["3=-40,-86 4=-6,-84 5=45,-84 6=59,-53 7=47,-13"],
}
PALE = [(56, 72, 88), (112, 132, 152), (143, 164, 184), (180, 198, 212), (216, 228, 236)][::-1]
CLUB_OPACITY = 0.5

ATTACKS = json.loads((ROOT / "content/moves/tomahawks.json").read_text(encoding="utf-8"))["moves"]

MAN = json.loads((ROOT / f"art/frames/{WHO}/{WHO}.json").read_text(encoding="utf-8"))
Z = MAN["zoom"]
_sheets = {}


def use(who, weapon):
    """Another fighter with swings alone (jarl_trails.py): his drawings and his moves, none of the Warchief's own effects."""
    global WHO, MAN, Z, ATTACKS, CLUB, FAINT
    WHO, CLUB, FAINT = who, {}, {}
    ATTACKS = json.loads((ROOT / f"content/moves/{weapon}.json").read_text(encoding="utf-8"))["moves"]
    MAN = json.loads((ROOT / f"art/frames/{WHO}/{WHO}.json").read_text(encoding="utf-8"))
    Z = MAN["zoom"]


def drawing(move, i):
    s, x, y, w, h, left, top = MAN["anims"][move]["rects"][i]
    if s not in _sheets:
        _sheets[s] = np.asarray(Image.open(ROOT / f"art/frames/{WHO}" / MAN["sheets"][s]).convert("RGBA")).astype(int)
    return _sheets[s][y:y + h, x:x + w], left, top


def heads(move, i):
    """The axe heads of a drawing, at most two: their middles in screen px from his ground point."""
    a, left, top = drawing(move, i)
    r, g, b, al = (a[..., k] for k in range(4))
    steel = (al > 200) & (b > r + 6) & (b >= g - 2) & (b - r < 60) & (r > 45) & (r < 215) & (g > r - 4)
    lab, n = ndimage.label(ndimage.binary_closing(steel, iterations=2))
    out = []
    for k in range(1, n + 1):
        ys, xs = np.nonzero((lab == k) & steel)
        if len(ys) >= 120:
            out.append((len(ys), np.array([(xs.mean() + left) * Z, (ys.mean() + top) * Z])))
    return [p for _, p in sorted(out, key=lambda q: -q[0])[:2]]


def body(move, i):
    """Where the drawing covers the cell."""
    a, left, top = drawing(move, i)
    ys, xs = np.mgrid[0:SIZE[1], 0:SIZE[0]]
    u, v = ((xs + 0.5 - ANCHOR[0]) / Z - left).astype(int), ((ys + 0.5 - ANCHOR[1]) / Z - top).astype(int)
    ok = (u >= 0) & (v >= 0) & (u < a.shape[1]) & (v < a.shape[0])
    out = np.zeros((SIZE[1], SIZE[0]), bool)
    out[ok] = a[v[ok], u[ok], 3] > 128
    return out


def path(move, swing):
    out = []
    for token in swing.split():
        if "=" in token:
            n, p = token.split("=")
            out.append((int(n) - 1, np.array([float(v) for v in p.split(",")])))
            continue
        i, how = int(token[:-1]) - 1, token[-1]
        found = heads(move, i)
        assert found, f"{move}: no axe head in drawing {i + 1}"
        key = {"f": lambda p: -p[0], "b": lambda p: p[0], "u": lambda p: p[1], "l": lambda p: -p[1]}[how]
        out.append((i, min(found, key=key)))
    return out


def arc(cell, pts, depth, src, strength, hide, pivot):
    """The crescent along `pts`, its bright end on the last: from the pivot, angle and length go evenly from point to point."""
    rel = np.array(pts) - pivot
    ang = np.unwrap(np.arctan2(rel[:, 1], rel[:, 0]))
    far = np.hypot(rel[:, 0], rel[:, 1]) + 5  # the head's own half width: the rim is its edge
    if pivot is PIVOT:
        far = np.maximum(far, ns.MINR)
    if abs(ang[-1] - ang[0]) < ns.SWEEP / 2:  # a short way: the arc still reads as one
        ang = np.concatenate([[ang[-1] - (np.sign(ang[-1] - ang[0]) or 1) * ns.SWEEP / 2], ang[-1:]])
        far = far[[0, -1]]
    k, u = np.meshgrid(np.linspace(0, 1, 700), np.linspace(1 - depth, 1.02, 200))
    way = np.concatenate([[0], np.cumsum(np.abs(np.diff(ang)) + 1e-6)])
    a, r = np.interp(k * way[-1], way, ang), np.interp(k * way[-1], way, far) * u
    x, y = pivot[0] + ANCHOR[0] + np.cos(a) * r, pivot[1] + ANCHOR[1] + np.sin(a) * r
    # the same place on the crescent, as native_slash.on_blade()
    t, rad = -2.55 + 3.5 * k, 42.5 - (1.02 - u) / depth * 15
    lx, ly = np.cos(t) * rad, np.sin(t) * rad * 0.6
    fx = (50 + lx * np.cos(-0.38) - ly * np.sin(-0.38)).astype(int)
    fy = (66 + lx * np.sin(-0.38) + ly * np.cos(-0.38)).astype(int)
    col = src[fy, fx].copy()
    col[..., 3] = (col[..., 3] * strength).astype(np.uint8)
    px, py = np.floor(x).astype(int), np.floor(y).astype(int)
    ok = (px >= 0) & (px < SIZE[0]) & (py >= 0) & (py < SIZE[1]) & (col[..., 3] > 0)
    if hide is not None:
        ok &= ~hide[py.clip(0, SIZE[1] - 1), px.clip(0, SIZE[0] - 1)]
    cell[py[ok], px[ok]] = col[ok]


def cells(move, depth, swings, src, strength):
    e = MAN["anims"][move]
    grow, fade = ns.FX["melee/sword-slash"]
    begin = [int(a) for a in e["at"]]  # as FramePlayer.frame_at()
    out = {}
    for swing in swings:
        way = path(move, swing.lstrip("~"))
        last = begin[way[-1][0]]
        for g in range(begin[way[1][0]], last + 1 + ns.FADE + 1):
            now = max(k for k, (i, _) in enumerate(way) if begin[i] <= g)
            age = g - begin[way[now][0]]
            if age > len(fade) or g >= e["len"] or now == 0:
                continue
            first, ang = now, 0.0
            while first > 0 and ang < ns.MAXSWEEP:  # back along the way, as far as a trail may reach
                first -= 1
                p, q = way[first][1] - PIVOT, way[first + 1][1] - PIVOT
                ang += abs((np.arctan2(p[1], p[0]) - np.arctan2(q[1], q[0]) + np.pi) % (2 * np.pi) - np.pi)
            shown = max(i for i, b in enumerate(begin) if b <= g)
            cell = out.setdefault(g, np.zeros((SIZE[1], SIZE[0], 4), np.uint8))
            arc(cell, [p for _, p in way[first:now + 1]], depth, src[grow[-1] if age == 0 else fade[age - 1]], strength,
                body(move, shown) if swing[0] == "~" else None, PIVOT)
    start, end = min(out), max(out)
    return start, [out.get(g, np.zeros((SIZE[1], SIZE[0], 4), np.uint8)) for g in range(start, end + 1)]


def spin(src):
    """The axe in flight (anim axe_spin): a streak behind the head of each of its turning drawings, and a fainter one
    behind the end of the haft."""
    out, turn = [], np.radians(np.linspace(-100, 0, 6))
    for i in range(len(MAN["anims"]["axe_spin"]["rects"])):
        cell, head = np.zeros((SIZE[1], SIZE[0], 4), np.uint8), heads("axe_spin", i)[0]
        for end, strength in ((head, ns.OPACITY), (-head, ns.OPACITY / 2)):
            a, far = np.arctan2(end[1], end[0]), max(np.hypot(*end), 9)
            arc(cell, [np.array([np.cos(a + d), np.sin(a + d)]) * far for d in turn], LIGHT, src[ns.FX["melee/sword-slash"][0][-1]], strength, None, np.zeros(2))
        out.append(cell)
    return out


def hook(move, src):
    """The hook turning at his hand before the throw, where view/fighter_props.gd (HANDS, SWING, SWING_SEEN, _line()) has it."""
    props = (ROOT / "view/fighter_props.gd").read_text(encoding="utf-8")
    hands = ast.literal_eval(re.search(r"const HANDS := (\{.*?\n\})", props, re.S)[1])[move]
    a, b = ast.literal_eval(re.search(r"const SWING := (\[.*?\])", props)[1])
    first = max(a + 1, ast.literal_eval(re.search(r"const SWING_SEEN := (\{.*?\})", props)[1])[move])
    begin, out = [int(v) for v in MAN["anims"][move]["at"]], []
    for g in range(first, b):
        cell, hand = np.zeros((SIZE[1], SIZE[0], 4), np.uint8), np.array(hands[max(i for i, v in enumerate(begin) if v <= g)], float)
        turn = 2 * np.pi * np.linspace(max(g - 3, first - 1) - a, g - a, 6) / (b - a)
        arc(cell, [hand + np.array([np.sin(t), np.cos(t)]) * 15 for t in turn], HEAVY, src[ns.FX["melee/sword-slash"][0][-1]], ns.OPACITY, None, hand)
        out.append(cell)
    return first, out


def main(only):
    global SIZE, ANCHOR, PIVOT
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    steel = ns.frames("melee/sword-slash", pt.STEEL_BLUE)
    ns.EDGE[PALE[0]], ns.LIFT[PALE[0]] = (236, 244, 248), 0.15
    pale = ns.frames("melee/sword-slash", PALE)
    out = ROOT / "art/fx" / WHO
    out.mkdir(parents=True, exist_ok=True)
    man = json.loads((out / "slash.json").read_text(encoding="utf-8")) if only else {"_note": "His weapon trails from pixelfx's "
           "sword-slash frames (tools/art/fx/axe_trails.py); same format as native_slash.py's.", "slash": {}}
    jobs = [(m, d, s, steel, ns.OPACITY) for m, (d, s) in SWINGS.items()] + [(m, HEAVY, s, pale, CLUB_OPACITY) for m, s in CLUB.items()]
    jobs += [(m, LIGHT, s, steel, ns.OPACITY / 2) for m, s in FAINT.items()] + [(m, 0, None, steel, 0) for m in ("uspecial", "uspecial_air") if WHO == "chief"]
    for m, depth, swings, src, strength in jobs:
        if only and m not in only:
            continue
        SIZE, ANCHOR, PIVOT = PLACES.get(m, USUAL)
        start, cs = cells(m, depth, swings, src, strength) if swings else hook(m, src)
        assert all(c[..., 3].any() for c in (cs[0], cs[-1])), m
        img, cols = wrap_slash.sheet(cs)
        img.save(out / f"{m}.png")
        man["slash"][m] = {"file": f"{m}.png", "cell": list(SIZE), "anchor": list(ANCHOR), "frames": len(cs), "ticks": 1, "start": start}
        if cols:
            man["slash"][m]["cols"] = cols
        if m not in ATTACKS:
            man["slash"][m]["any"] = True  # shown outside an attack too (view/frame_player.gd)
    SIZE, ANCHOR, PIVOT = USUAL
    if not only and WHO == "chief":
        cs = spin(steel)
        wrap_slash.sheet(cs)[0].save(out / "axe_spin.png")
        man["slash"]["axe_spin"] = {"file": "axe_spin.png", "cell": list(SIZE), "anchor": list(ANCHOR), "frames": len(cs), "ticks": 2, "start": 0, "any": True}
    (out / "slash.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")
    wrap_slash.crop(out)  # the empty space off every sheet
    print("AXE TRAILS OK", {m: (e["start"], e["frames"]) for m, e in man["slash"].items()})


if __name__ == "__main__":
    main(sys.argv[1].split(",") if len(sys.argv) > 1 else None)

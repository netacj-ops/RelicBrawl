"""knight_specials.py: the pictures of the Knight's specials that are not his body, from the approved clips' parts
(redesigns/knight_specials: nb.py, ub.py, and pixelfx's fire/torch, impacts/ground-slam and impacts/heavy-landing).

  python tools/art/fx/knight_specials.py <redesigns/knight_specials>

His body is read from his own sheets (art/frames/knight), and the flames are made on the same grid. It writes
  art/fx/knight/nspecial_*.png and their slash.json entries: the heat of his blade and the flames on it, laid over his body.
    Each is the clip's picture less his plain body, so they must be made again when his sheets are.
    "rects" as in his manifest, [x, y, w, h, left, top]: a cell of one size would be five times the memory.
  art/fx/kn_*.png and art/fx/layers/KNB.png with their fx.json entries: the crack, the fire on the floor, the broken floor
    under the slam and the landing, and the ribbon of the climb. These do not depend on his cells.
"""
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path[:0] = [str(ROOT / "tools/art"), str(ROOT / "tools/art/atlas")]
import keys  # noqa: E402
import knight_specials_cells as table  # noqa: E402
import pack  # noqa: E402

SRC, HIS = Path(sys.argv[1]), ROOT / "art/frames/knight"
MAN = json.loads((HIS / "knight.json").read_text("utf-8"))
Z = MAN["zoom"] / json.loads((ROOT / "tools/art/atlas/knight_fine.json").read_text("utf-8")).get("size", 1)  # everything here is measured at the strips' size
F = 1 / Z  # texels an art px
SHOWN = {}  # (drawing, lean) -> its box on his sheets
for n in ("nspecial", "nspecial_hold"):
    assert len(table.TABLE[n]) == len(MAN["anims"][n]["rects"]), n
    SHOWN |= {(step[1][3:], step[4:6]): r for step, r in zip(table.TABLE[n], MAN["anims"][n]["rects"])}
SHEETS = [Image.open(HIS / f).convert("RGBA") for f in MAN["sheets"]]
W, H, AX, AY = 256, 230, 112, 213  # the canvas, art px, and his ground point on it (the cells' own is 70 higher)
RED, FIRE, HOT, MAX = 15, 60, 105, 150  # ticks held, as nb.py
UP = 15  # ticks he lifts it; held = UP + charge
CUT_AT = [("hold", 3), ("push", 7), ("top", 1), ("over", 1), ("level", 1), ("low", 1)]
REST = [("hit", 16), ("heave", 14), ("up2", 8), ("up3", 5), ("up4", 5), ("up5", 6)]
HIT = UP + 14
TRAILS = {"warm": 12, "red": 30, "kindled": 49, "flames": 75, "hot": 118}  # the charge each trail is drawn for (Effects.BURN_TRAILS)
HEAT = [(0, None), (.25, (96, 44, 40)), (.5, (158, 42, 28)), (.75, (214, 74, 30)), (1., (246, 132, 48)), (1.4, (255, 196, 96)), (1.8, (255, 236, 176))]

BL = json.loads((SRC / "cut/NB.json").read_text())
for b in BL.values():
    if b and math.hypot(b[2] - b[0], b[3] - b[1]) < 43:
        n = math.hypot(b[2] - b[0], b[3] - b[1])
        b[0], b[1] = round(b[2] - (b[2] - b[0]) * 44 / n), round(b[3] - (b[3] - b[1]) * 44 / n)


def over(dst, src, x, y):
    """src laid on dst with its corner at x, y (art px)."""
    x, y = round(x * F), round(y * F)
    im = Image.fromarray(dst)
    box = (max(0, -x), max(0, -y))
    if x < im.width and y < im.height and box[0] < src.width and box[1] < src.height:
        im.alpha_composite(src, (max(0, x), max(0, y)), box)
    dst[...] = np.asarray(im)


def doubled(a):
    """Scale2x: twice the px, the steps of a slanting edge halved, no new colour."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
    up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    same = lambda q, r: (q == r).all(-1)  # noqa: E731
    edge = ~same(up, down) & ~same(left, right)
    out = a.repeat(2, 0).repeat(2, 1)
    for y, x, v, h in ((0, 0, up, left), (0, 1, up, right), (1, 0, down, left), (1, 1, down, right)):
        out[y::2, x::2] = np.where((edge & same(v, h))[..., None], v, a)
    return out


@lru_cache(None)
def big(im_id):
    im = KEEP[im_id]
    if F == 1:
        return im
    size = [im.width, im.height]
    if im_id[2] in WIDER:  # a lick: twice as much of the flame at half the size, so its px are as fine as his
        size[0] *= WIDER[im_id[2]]
        im = KEEP[*im_id, "whole"]
    a = np.asarray(im).copy()
    lit = a[..., 3] > 0
    a[~lit] = 0
    a[lit, :3] = TONES[im_id[0]][((a[lit, None, :3].astype(int) - TONES[im_id[0]]) ** 2).sum(-1).argmin(1)]
    return Image.fromarray(doubled(doubled(a))).resize((max(1, round(size[0] * F)), max(1, round(size[1] * F))), Image.NEAREST)


KEEP, TONES = {}, {}  # the licks; the few colours a flame has on his grid
WIDER = {6: 1., 9: 1., 13: 1., 18: 1.}  # how much wider a fine lick is drawn, so that it covers as much as the coarse one (licks())


def licks(path, who):
    im = Image.open(path).convert("RGBA")
    out, seen = [], []
    for f in range(60):
        a = np.asarray(im.crop((f % 10 * 72, f // 10 * 120, f % 10 * 72 + 72, f // 10 * 120 + 120))).copy()
        fire = (a[..., 3] > 120) & (a[..., 0] > 150) & (a[..., 0].astype(int) >= a[..., 2])
        a[..., 3] = np.where(fire, 255, 0)
        a[77:] = 0
        seen.append(a[a[..., 3] > 0][:, :3])
        row = np.nonzero(a[40:77, 26:48, 3].sum(1) > 510)[0]
        top = 40 + (row[0] if len(row) else 30)
        for h in (6, 9, 13, 18):
            KEEP[who, f, h] = Image.fromarray(a[top:min(77, top + h), 26:48])
            KEEP[who, f, h, "whole"] = Image.fromarray(a[top:min(77, top + 2 * h), 26:48])
        KEEP[who, f, "sparks"] = Image.fromarray(np.where((np.arange(120)[:, None, None] < top - 3), a, 0).astype("uint8")[:77])
    few = Image.fromarray(np.concatenate(seen)[None]).quantize(6, kmeans=2)
    TONES[who] = np.array(few.getpalette()[:18]).reshape(-1, 3)
    return out


licks(SRC / "fx/px/fire/torch/torch.png", "warm")
licks(SRC / "fx/px_hot/fire/torch/torch.png", "pale")
for h in WIDER:
    full = lambda *key: np.mean([(np.asarray(KEEP["warm", f, h, *key])[..., 3] > 0).mean() * KEEP["warm", f, h].height for f in range(60)])  # noqa: E731
    WIDER[h] = full() / full("whole")


def tongue(c, x, y, f, h, pale, flip=False):
    """A lick whose foot stands at x, y from his ground point."""
    im = big(("pale" if pale else "warm", f % 60, h))
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    over(c, im, AX + x - im.width / F / 2, AY + y - im.height / F)


def sparks(c, x, y, f, pale, alpha=1.0):
    im = big(("pale" if pale else "warm", f % 60, "sparks"))
    if alpha < 1:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    over(c, im, AX + x - 36, AY + y - 75)


@lru_cache(None)
def body(name, heat, lean):
    """His drawing, the blade `heat`/20 hot: (RGBA, left, top), texels from his ground point."""
    sheet, x, y, w, tall, left, top = SHOWN[name, lean]
    a, h = np.asarray(SHEETS[sheet].crop((x, y, x + w, y + tall))).copy(), heat / 20
    if h and BL.get(name):
        (x0, y0), (x1, y1) = (keys.leaned(*p, *lean) for p in (BL[name][:2], BL[name][2:]))
        n = math.hypot(x1 - x0, y1 - y0)
        ux, uy = (x1 - x0) / n, (y1 - y0) / n
        yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
        px, py = (xx + left + .5) * Z - .5, (yy + top + .5) * Z + .5
        al = px * ux + py * uy - (x0 * ux + y0 * uy)
        ac = np.abs(-(px - x0) * uy + (py - y0) * ux)
        lum = a[..., :3] @ np.array([.299, .587, .114])
        steel = (a[..., 3] > 0) & (lum > 34) & (al > 4) & (al < n + 4) & (ac < 4.6) & (np.abs(a[..., 0].astype(int) - a[..., 2]) < 26)
        for y, x in zip(*np.nonzero(steel)):
            k = round(min(1.8, max(0, h - .35 * (1 - min(1, h)) * (1 - al[y, x] / n))) * 8) / 8
            g = a[y, x, :3].astype(float)
            for (p, cp), (q, cq) in zip(HEAT, HEAT[1:]):
                if k <= q:
                    u = (k - p) / (q - p)
                    break
            lo = g if cp is None else np.array(cp, float)
            a[y, x, :3] = np.clip((lo + (np.array(cq, float) - lo) * u) * (.62 + .5 * lum[y, x] / 190), 0, 255)
    return a, left, top


def blade_at(name, lean):
    b = BL[name]
    return b[0] + lean[0], b[1] + lean[1], b[2] + lean[0], b[3] + lean[1]


def fire(c, bl, n, grow, pale, front):
    x0, y0, x1, y1 = bl
    m = 7
    for i in range(m):
        if (i % 2 == 0) != front or (grow < .25 and i % 3):
            continue
        u = (i + 1.3) / (m + .6)
        g = grow * (1.15 if 1 < i < 6 else .8)
        h = 6 if g < .45 else 9 if g < .8 else 13 if (g < 1.35 or i % 3) else 18
        tongue(c, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + 1.5, n // 2 + i * 17, min(h, 9) if front else h, pale, i % 4 > 1)


def hold_pose(charge):
    c, held = charge % 52, charge + UP
    lean = (0, 1) if c < 9 else (0, -1) if 26 <= c < 34 else (0, 0)
    q = 5 if held >= HOT else 9 if held >= FIRE else 0
    if q and charge // q % 2:
        lean = (lean[0] + 1, lean[1])
    return "breath" if 18 <= c < 38 else "hold", (-1, 1) if held > MAX - 14 else lean


def fall_pose(frame):
    """Drawing and lean on move frame 15 to 82."""
    t = frame - UP
    for name, d in CUT_AT + REST:
        if t < d:
            break
        t -= d
    if name == "hold" or (name == "push" and frame - UP > 5) :
        return name, (-1, 1)
    return name, (1, 1) if name == "hit" and t < 4 else (0, 0)


def heat_of(held):
    if held < RED:
        return 0
    if held < FIRE:
        return (held - RED) / (FIRE - RED)
    return 1 + .8 * min(1, max(0, (held - HOT) / 25)) + .15 * (held < HOT)


def grow_of(held):
    return 0 if held < FIRE else min(1, .15 + (held - FIRE) / 16) if held < HOT else 1.25


def layer(name, lean, heat, grow, pale, n, up, past=None, burnt=0):
    """The clip's picture of him less his plain body."""
    hot = np.zeros((round(H * F), round(W * F), 4), np.uint8)
    ground = np.array((round(AX * F), round((AY + 1) * F)))

    def lay(dst, heat):
        a, left, top = body(name, heat, lean)
        im = Image.fromarray(dst)
        im.alpha_composite(Image.fromarray(a), (int(ground[0]) + left, int(ground[1]) + top))
        dst[...] = np.asarray(im)

    bl = blade_at(name, lean) if BL.get(name) else None
    if grow and bl:
        if past:  # flames left behind along the blade's way
            way = [(name, lean)] + past[:3]
            for j in range(len(way) - 1):
                a, b = blade_at(*way[j]), blade_at(*way[j + 1])
                if a == b:
                    continue
                aa, ab = math.atan2(a[3] - a[1], a[2] - a[0]), math.atan2(b[3] - b[1], b[2] - b[0])
                m = max(2, int(abs(aa - ab) / .11))
                for i in range(m):
                    u = (i + .5) / m
                    an, age = aa + (ab - aa) * u, j + u + burnt
                    hx, hy = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u
                    for r in (43, 37, 30):
                        if age < 2.4 - (43 - r) * .06:
                            tongue(hot, hx + r * math.cos(an), hy + r * math.sin(an) + 4, n + i * 13 + j * 7 + r, 13 if age < .8 else 9 if age < 1.6 else 6, pale)
        fire(hot, bl, n, grow, pale, False)
    lay(hot, round(heat * 20))
    if grow and bl:
        fire(hot, bl, n, grow, pale, True)
        if grow > .9 and up:
            sparks(hot, (bl[0] + bl[2]) / 2, (bl[1] + bl[3]) / 2, n // 2, pale)
    plain = np.zeros_like(hot)
    lay(plain, 0)
    hot[(hot == plain).all(-1)] = 0
    return hot


def main_blade():
    folder = ROOT / "art/fx/knight"
    path = folder / "slash.json"
    raw = path.read_bytes()
    man = json.loads(raw)
    sheets = {"nspecial_hold": (1, 2, [layer(*hold_pose(c), heat_of(UP + c), grow_of(UP + c), UP + c >= HOT + 8, UP + c, True) for c in range(1, 136, 2)])}
    for name, charge in TRAILS.items():
        held, cells, past = UP + charge, [], [hold_pose(charge)]
        for f in range(UP, HIT + 34):
            pose = fall_pose(f)
            t = f - HIT
            heat, grow = heat_of(held), grow_of(held)
            if t >= 0:
                c = max(0, 1 - t / 34)
                heat, grow = min(1, max(0, (held - RED) / (FIRE - RED))) * c + (.5 * c if held >= HOT else 0), (held >= FIRE) * max(0, 1 - t / 16)
            sweeps = pose[0] in ("top", "over", "level", "low") or 0 <= t < 5
            cells.append(layer(*pose, heat, grow, held >= HOT + 8, held + f, False, past if sweeps else None, max(t, 0)))
            past = [pose] + past[:5]
        while not cells[-1][..., 3].any():
            cells.pop()
        sheets["nspecial_" + name] = (UP, 1, cells)
    for name, (start, ticks, cells) in sheets.items():
        arts, ids, shown = [], {}, []  # a picture shown twice is stored once
        for c in cells:
            ys, xs = np.nonzero(c[..., 3]) if c[..., 3].any() else ([0], [0])
            x0, y0 = min(xs), min(ys)
            art = c[y0:max(ys) + 1, x0:max(xs) + 1]
            key = (x0, y0, art.shape, art.tobytes())
            if key not in ids:
                ids[key] = len(arts)
                arts.append((art, int(x0) - round(AX * F), int(y0) - round((AY + 1) * F)))
            shown.append(ids[key])
        spots, pages = pack.place([a.shape[1::-1] for a, _, _ in arts])
        assert len(pages) == 1, (name, pages)
        img = np.zeros((*pages[0][::-1], 4), np.uint8)
        for (_, x, y), (a, _, _) in zip(spots, arts):
            img[y:y + a.shape[0], x:x + a.shape[1]] = a
        img = Image.fromarray(img)
        img.save(folder / f"{name}.png", optimize=True)
        rects = [[*spots[i][1:], arts[i][0].shape[1], arts[i][0].shape[0], *arts[i][1:]] for i in shown]
        e = {"file": f"{name}.png", "rects": rects, "frames": len(cells), "ticks": ticks, "start": start, "zoom": MAN["zoom"]}
        man["slash"][name] = e
        print(name, len(cells), "frames,", len(arts), "pictures", img.size)
    write(path, raw, man)


def write(path, raw, man):
    path.write_bytes((json.dumps(man, indent=1) + "\n").replace("\n", "\r\n" if b"\r\n" in raw else "\n").encode())


def row_sheet(rows, file):
    """Rows of cells, cropped to the box they share: (cell, corner cut off)."""
    ys, xs = np.nonzero(np.max([c[..., 3] for r in rows for c in r], 0))
    x0, y0, x1, y1 = max(xs.min() - 1, 0), max(ys.min() - 1, 0), xs.max() + 2, ys.max() + 2
    img = Image.fromarray(np.concatenate([np.concatenate([c[y0:y1, x0:x1] for c in r], 1) for r in rows], 0))
    assert img.width <= 4096, (file, img.size)
    img.save(file, optimize=True)
    return [img.width // len(rows[0]), img.height // len(rows)], (int(x0), int(y0))


def main_floor():
    """The effects that lie in the world, at 1 art px a sheet px."""
    global F
    F = 1.0
    big.cache_clear()
    out = {}
    crack = Image.open(SRC / "fx/px/impacts/ground-slam/ground-slam.png").convert("RGBA")
    for step, half in enumerate((10, 14, 22, 32)):  # only what lies in the ground, a short piece of it; its pale rim out, the rest dark stone
        cells = []
        for f in range(22, 84):
            a = np.asarray(crack.crop((f % 9 * 288, f // 9 * 208, f % 9 * 288 + 288, f // 9 * 208 + 208)).crop((144 - half, 165, 144 + half, 182))).copy()
            v = a[..., :3].astype(int)
            ember = (v[..., 0] > 150) & (v[..., 0] - v[..., 2] > 70)
            a[..., :3] = np.where(ember[..., None], (178, 70, 34), (44, 54, 42))
            a[..., 3] = np.where(~ember & (v.sum(-1) > 330), 0, a[..., 3] * .85)
            cells.append(np.pad(a, ((1, 1), (1, 1), (0, 0))))
        cell, (x, y) = row_sheet([cells], ROOT / f"art/fx/kn_crack_{step}.png")
        out[f"kn_crack_{step}"] = dict(cell=cell, frames=62, ticks=2, anchor=[half + 1 - x, 1 - y], use="the Knight's burning sword: the crack where it meets the floor, by its heat", source="pixelfx impacts/ground-slam")
    for step, (m, life, last) in enumerate(((0, 0, 0), (2, 12, 40), (5, 26, 40), (8, 38, 40))):
        cells = []
        for b in range(0, last, 2):
            c = np.zeros((H, W, 4), np.uint8)
            for i in range(m):
                a, n = b - abs(i - m // 2) * 1.5, life - abs(i - m / 2) * 4
                if 0 <= a < n:
                    h = (18 if step == 3 and i % 3 == 1 and a < n * .5 else 13) if 3 < a < n * .6 and step > 1 else 9 if a < n * .8 and step > 1 else 6
                    tongue(c, (i - (m - 1) / 2) * 8.5, 1, b // 2 + i * 19, h, step == 3 and a < 9, i % 2 > 0)
            sparks(c, 2, -2, b * 2 // 3, step == 3, 1 - b / 40)
            cells.append(c)
        if cells:
            cell, (x, y) = row_sheet([cells], ROOT / f"art/fx/kn_fire_{step}.png")
            out[f"kn_fire_{step}"] = dict(cell=cell, frames=len(cells), ticks=2, anchor=[AX - x, AY - y], use="the Knight's burning sword: the small fire on the floor, by its heat", source="pixelfx fire/torch")
    man = json.loads((SRC / "fx/px/impacts/heavy-landing/heavy-landing.json").read_text())["frames"]
    boxes = [f["frame"] for f in (man if isinstance(man, list) else man.values())][4:]
    im = Image.open(SRC / "fx/px/impacts/heavy-landing/heavy-landing.png").convert("RGBA")
    cells = [np.asarray(im.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"]))) for f in boxes]
    cells = [c * (1, 1, 1, min(1, (29 - i) / 7)) for i, c in enumerate(cells[:29])]  # a texture is at most 4096 px wide: its last seven fade
    cells = [c.astype(np.uint8) for c in cells]
    cell, (x, y) = row_sheet([cells], ROOT / "art/fx/kn_slam.png")
    out["kn_slam"] = dict(cell=cell, frames=len(cells), ticks=2, alpha=.8, anchor=[88 - x, 60 - y], use="the Knight's landing on his feet; his slam from its fifth cell", source="pixelfx impacts/heavy-landing from its fifth picture on")
    front, back = ribbon()
    cell, (x, y) = row_sheet(front, ROOT / "art/fx/kn_cork.png")
    out["kn_cork"] = dict(cell=cell, frames=len(front[0]), rows=len(front), ticks=2, alpha=.95, anchor=[RIB[0] - x, RIB[1] - y - 82], use="the Knight's climb: the ribbon in the air, a row a piece of it", source="Drawn by an image model (UB_trail)")
    cell, (x, y) = row_sheet(back, ROOT / "art/fx/layers/KNB.png")
    path = ROOT / "art/fx/layers/fx.json"
    raw = path.read_bytes()
    man = json.loads(raw)
    man["fx"]["KNB"] = {"file": "KNB.png", "cell": cell, "anchor": [RIB[0] - x, RIB[1] - y], "frames": len(back[0]), "rows": len(back), "angles": [0] * len(back)}
    write(path, raw, man)
    path = ROOT / "art/fx/fx.json"
    raw = path.read_bytes()
    man = json.loads(raw)
    for name, e in out.items():
        man["fx"][name] = {"file": f"{name}.png", **e}
    write(path, raw, man)
    print({n: (e["cell"], e["frames"]) for n, e in out.items()})


RIB = (80, 130)  # his ground point on a ribbon cell


def ribbon():
    """The drawn trail in CORK_PIECES pieces of CORK_EVERY ticks of his climb, each row of it aging from the tick the hilt
    passed there: (front rows, back rows), a cell every 2 ticks."""
    rise, grav, hilt = 130, .492, 108
    v0 = (2 * grav * rise) ** .5
    a = np.asarray(Image.open(SRC / "raw/UB_trail.png").convert("RGB")).astype(float)
    w = a.shape[1] // 4
    bg = np.median(a.reshape(-1, 3), 0)
    pics = []
    for k in (1, 2, 3):
        c = a[:, k * w:(k + 1) * w]
        t = np.clip((np.minimum(c[..., 0], c[..., 2]) - c[..., 1]) / (min(bg[0], bg[2]) - bg[1]), 0, 1)
        g = c[..., 1]
        for front in (1, 0):
            m = np.where(t < .45, 255, 0) * ((g > 165) if front else (g <= 165))
            p = np.dstack([g * .98 * m / 255, g * m / 255, np.minimum(255, g * 1.03 + 4) * m / 255, m]).astype("float32")
            s = 209 / (.86 * a.shape[0])
            size = (round(round(w * s) * 1.35 * MAN["zoom"] / Z), round(a.shape[0] * s))
            p = np.dstack([np.asarray(Image.fromarray(p[..., i]).resize(size, Image.BOX)) for i in range(4)])
            p[..., :3] *= 255 / np.maximum(p[..., 3:], 1)
            p[..., 3] = np.where(p[..., 3] > 70, 255, 0)
            pics.append(p.clip(0, 255).astype("uint8"))
    h, w = pics[0].shape[:2]
    risen = lambda t: v0 * t - grav * t * t / 2
    out = ([], [])
    for piece in range(6):
        for front in (1, 0):
            row = []
            for age0 in range(0, 34, 2):
                c = np.zeros((160, 160, 4), np.uint8)
                for r in range(h):
                    up = 60 + (h - r) - hilt
                    if up > rise:
                        continue
                    t = (v0 - max(0, v0 * v0 - 2 * grav * max(0, up)) ** .5) / grav
                    age = age0 - (t - 4 * piece)
                    if min(int(t // 4), 5) != piece or not 0 <= age <= 30:
                        continue
                    y = round(RIB[1] - (up + hilt) + risen(4 * piece))
                    if 0 <= y < 160:
                        line = pics[(0 if age < 10 else 1 if age < 19 else 2) * 2 + (0 if front else 1)][r].copy()
                        line[:, 3] = line[:, 3] * (1 if age < 20 else 1 - (age - 20) / 10)
                        x = RIB[0] - w // 2
                        c[y, max(x, 0):x + w] = line[max(-x, 0):max(-x, 0) + 160 - max(x, 0)] if w > 160 else line
                row.append(c)
            out[1 - front].append(row)
    return out


if __name__ == "__main__":
    main_blade()
    main_floor()

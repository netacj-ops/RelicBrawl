"""The hits' blood: art/fx/gore_jet.png, gore_splat.png (pixelfx's water-jet and splash, MIT, art/fx/CREDITS_pixelfx.txt) and gore_bits.png.

    python tools/art/fx/gore.py <folder with water-jet.png/.json and splash.png/.json, rendered by pixelfx>

gore_jet: a blade's long spray to the right, three lengths in rows, breaking off from the wound. gore_splat: an axe's short
heavy one, upward. gore_bits: 0-5 scraps, 6-7 a tooth, 8-9 spit, 10-11 a foot's print. gore_marks: what lies on the floor (without a folder only these two are made). Hard-edged, in the drawn blood's reds.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "art", "fx")
RAMP = np.array([[44, 2, 6], [74, 3, 9], [106, 6, 13], [138, 12, 18], [168, 26, 26]])


def load(folder, name):
    j = json.load(open(os.path.join(folder, name + ".json")))
    a = np.asarray(Image.open(os.path.join(folder, name + ".png")).convert("RGBA")).astype(float)
    return [a[:, k * j["w"]:(k + 1) * j["w"]] for k in range(j["n"])], j["origin"]


def reds(c, top=230):
    out = np.zeros(c.shape, np.uint8)
    out[..., :3] = RAMP[np.clip((c[..., :3] @ [.5, .3, .2] / top * 5).astype(int), 0, 4)]
    out[..., 3] = (c[..., 3] > 120) * 255
    out[out[..., 3] == 0] = 0
    return out


def jet(folder):
    fr, (ox, oy) = load(folder, "water-jet")
    rng, rows = np.random.default_rng(5), []

    def soft(shape, down, along=None):
        z = nd.gaussian_filter(rng.normal(size=shape), (0 if shape[0] == 1 else down, along or down))
        return z / z.std()
    for far in (58, 96, 150):
        row = []
        for k, (start, end) in enumerate([(0, .45), (0, .85), (.06, 1), (.25, 1), (.48, 1), (.70, 1)]):
            c = np.roll(reds(fr[3 + k * 3]), -(ox + 7), 1)
            c[:, -(ox + 7):] = 0
            shift = fr[0].shape[1] - ox - 7 - far  # its broken end, not its nozzle: the last `far` texels, narrowing to the wound
            c = np.roll(c, -shift // 2, 1) if far < 120 else c
            h, w = c.shape[:2]
            yy, xx = np.mgrid[:h, :w]
            mid = oy + xx * 0.08
            on = (xx >= start * far) & (xx <= end * far)
            wide = np.minimum(1.2 + xx * .07, 6) * (1 - .11 * k) + 1.6 * soft((1, w), 3)
            mid = mid + 1.5 * np.sin(xx / far * 5 + k * .4)  # not a ruler's line
            on &= (abs(yy - mid) <= wide) | (xx > .72 * far)
            on &= soft((h, w), 1.1, 2.6) > -2.2 + .55 * k + 1.1 * (xx / far)  # it tears into strands and drops
            on = nd.binary_opening(on, np.ones((1, 2)))
            c[~on] = 0
            row.append(c)
        rows.append(row)
    al = np.max([c[..., 3] for r in rows for c in r], 0)
    ys, xs = np.nonzero(al)
    y0, y1, x1 = ys.min(), ys.max() + 1, xs.max() + 1
    Image.fromarray(np.concatenate([np.concatenate([c[y0:y1, :x1] for c in r], 1) for r in rows])).save(os.path.join(HERE, "gore_jet.png"))
    return {"cell": [int(x1), int(y1 - y0)], "frames": 6, "rows": 3, "ticks": 2, "anchor": [0, int(oy - y0)], "use": "a blade's hit: a long spray along the blow, to the right, by its strength (view/gore.gd)", "source": "pixelfx water/water-jet, tools/art/fx/gore.py"}


def splat(folder):
    fr, (ox, oy) = load(folder, "splash")
    cells = []
    for k in (9, 11, 13, 16, 19, 23):
        c = reds(fr[k])
        c[oy - (3 if k < 11 else 9):] = 0  # not its rings
        if k > 11:
            c[oy - 30:, ox - 3:ox + 4] = 0  # nor its jet
        cells.append(c)
    al = np.max([c[..., 3] for c in cells], 0)
    ys, xs = np.nonzero(al)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    Image.fromarray(np.concatenate([c[y0:y1, x0:x1] for c in cells], 1)).save(os.path.join(HERE, "gore_splat.png"))
    return {"cell": [int(x1 - x0), int(y1 - y0)], "frames": 6, "ticks": 2, "anchor": [int(ox - x0), int(y1 - y0)], "use": "an axe's hit: short and heavy, upward; turned along the blow (view/gore.gd)", "source": "pixelfx water/splash, tools/art/fx/gore.py"}


BITS = ["..21...|.2341..|1233211|.12222.|..111..", ".11....|12321..|.123321|..1222.|....1..", "...12..|.12331.|1222321|.11221.|.......", ".......|.121...|.2331..|..121..|.......", ".......|..11...|.1232..|..21...|.......", ".......|...1...|..121..|...1...|.......",
        ".......|..ww...|..wwv..|..v.2..|.......", ".......|...w...|..wvv..|...2...|.......", ".......|..s....|.sS.s..|...s...|.......", ".......|...s...|..Ss...|.s.....|.......", ".......|.1221..|.12222.|..111..|.......", ".......|..112..|1122221|...11..|......."]
INK = {".": (0, 0, 0, 0), "1": (*RAMP[0], 255), "2": (*RAMP[1], 255), "3": (*RAMP[2], 255), "4": (*RAMP[3], 255), "w": (232, 222, 196, 255), "v": (176, 160, 130, 255), "s": (150, 160, 158, 255), "S": (206, 214, 208, 255)}


def bits():
    a = np.array([[INK[v] for b in BITS for v in b.split("|")[y]] for y in range(5)], np.uint8)
    Image.fromarray(a).save(os.path.join(HERE, "gore_bits.png"))
    return {"cell": [7, 5], "frames": len(BITS), "ticks": 1, "anchor": [3, 2], "use": "scraps, a tooth, spit, prints of a bloody foot (view/gore.gd)", "source": "tools/art/fx/gore.py"}


MARKS = [("drop", 5, 3), ("drop", 9, 4), ("drop", 14, 5), ("splash", 18, 6), ("splash", 27, 8), ("pool", 36, 9), ("pool", 48, 12), ("pool", 66, 16),
         ("tail", 14, 3), ("tail", 24, 4), ("tail", 38, 6), ("smear", 20, 3), ("smear", 33, 5), ("smear", 50, 5), ("smear", 66, 7)]  # Gore.POOL, TAIL, SMEAR


def marks():
    """what lies on the floor, seen as flat as the deck: rows are how far it has spread; tails and smears run to the right"""
    W, H, cells = 88, 22, []
    y, x = np.mgrid[:H, :W]
    for n, (kind, w, h) in enumerate(MARKS):
        rng = np.random.default_rng(40 + n)

        def soft(a, b):
            z = nd.gaussian_filter(rng.normal(size=(H, W)), (a, b))
            return z / z.std()
        rough, hair, fine = soft(1.2, 3.5), soft(.45, 7), soft(.6, 1.6)
        X, Y = (x - W / 2 + .5) / (w / 2), (y - H / 2 + .5) / (h / 2)
        spots = [(rng.uniform(1.15, 1.6) * rng.choice([-1, 1]), rng.uniform(-.9, .9), rng.integers(1, 3 + w // 14)) for _ in range({"drop": n // 2, "splash": 6, "pool": 4, "tail": 2, "smear": 0}[kind])]
        hairs, col = rng.uniform(-.5, 1, H), []
        for grown in (.5, .7, .87, 1.0):
            X1, Y1 = X / grown, Y / grown ** .7
            if kind == "tail":  # a round head, then thinner the way it flew
                X1 = -X1
                lie = np.clip((X1 + 1) / 1.75, 0, 1) ** 1.3
                d = 1 - np.abs(Y1) / np.maximum(lie, .02) + .16 * rough
                d = np.where(X1 > .75, 1 - np.hypot((X1 - .75) / .25, Y1), d)
                d[np.abs(X1) > 1] = -1
            elif kind == "smear":  # a little where it began, then hairs that break off
                d = .55 - np.hypot((X1 + .82) / .2, Y1 * .8) + .2 * rough
                for row in range(H // 2 - h // 2, H // 2 + h // 2 + 1):  # each hair of it as long as it likes
                    far = hairs[row] * (1 - .35 * abs(row - H // 2) / (h / 2))
                    d[row] = np.maximum(d[row], np.where((X1[row] > -.9) & (X1[row] < far) & (hair[row] > -1.1 + 1.5 * (X1[row] + .9) / (far + .95)), .3, -1))
                d[np.abs(X1) > 1] = -1
            else:
                a = np.arctan2(Y1, X1)
                rim = {"drop": .05, "splash": .24, "pool": .13}[kind]
                star = sum(np.sin(a * f + n * f) for f in ((5, 8, 13) if kind == "splash" else (2, 3, 5))) / 2
                d = 1 + rim * star + rim * .5 * rough - np.hypot(X1, Y1)
                if kind == "pool":  # drops that ran together
                    for sx, sy, r in ((-.62, .3, .42), (.6, -.25, .46)):
                        d = np.maximum(d, (1 - np.hypot((X1 - sx) / r, (Y1 - sy) / (r * 1.25))) * .5 + .06 * rough)
            on = d > .06
            for sx, sy, r in spots if grown > .6 else []:
                on |= (np.abs(X - sx * grown) * w / 2 < r / 2 + .3) & (np.abs(Y - sy) * h / 2 < .6)
            edge = on & ~nd.binary_erosion(on, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]))
            c = np.zeros((H, W, 4), np.uint8)
            c[on] = (*RAMP[2], 255)
            c[on & (fine + rough * .5 > .9)] = (*((RAMP[2] + RAMP[3]) // 2), 255)
            c[on & (fine < -1.1)] = (*((RAMP[1] + RAMP[2]) // 2), 255)
            c[edge] = (*((RAMP[1] + RAMP[2]) // 2 if h < 5 else RAMP[1]), 255)
            wet = on & ~edge & (np.abs(Y1 + .45) < 1 / h) & (hair > .7) & (X1 < .3)
            if h > 5:
                c[wet] = (*RAMP[4], 255)
            col.append(c)
        cells.append(np.concatenate(col))
    Image.fromarray(np.concatenate(cells, 1)).save(os.path.join(HERE, "gore_marks.png"))
    return {"cell": [W, H], "frames": len(MARKS), "rows": 4, "ticks": 1, "anchor": [W // 2, H // 2], "use": "the fight's blood on the floor: drops, splashes, pools, tails, smears, four sizes each as it spreads (view/gore.gd)", "source": "tools/art/fx/gore.py"}


if __name__ == "__main__":
    made = {"gore_marks": marks(), "gore_bits": bits()}
    if len(sys.argv) > 1:
        made |= {"gore_jet": jet(sys.argv[1]), "gore_splat": splat(sys.argv[1])}
    path = os.path.join(HERE, "fx.json")
    raw = open(path, encoding="utf8", newline="").read()
    nl = "\r\n" if "\r\n" in raw else "\n"
    for n, e in made.items():
        text = ('"%s": ' % n + json.dumps({"file": n + ".png", **e}, indent=2).replace("\n", "\n    ") + ",").replace("\n", nl)
        if n in json.loads(raw)["fx"]:
            i = raw.index('"%s": {' % n)
            raw = raw[:i] + text + raw[raw.index("},", i) + 2:]
        else:
            k = raw.index('"fx": {') + 7
            raw = raw[:k] + nl + "    " + text + raw[k:]
    json.loads(raw)
    open(path, "w", encoding="utf8", newline="").write(raw)

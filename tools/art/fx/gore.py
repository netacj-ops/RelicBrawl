"""The hits' blood: art/fx/gore_jet.png, gore_splat.png (pixelfx's water-jet and splash, MIT, art/fx/CREDITS_pixelfx.txt) and gore_bits.png.

    python tools/art/fx/gore.py <folder with water-jet.png/.json and splash.png/.json, rendered by pixelfx>

gore_jet: a blade's long spray to the right, three lengths in rows, breaking off from the wound. gore_splat: an axe's short
heavy one, upward. gore_bits: 0-5 scraps, 6-7 a tooth, 8-9 spit, 10-11 a foot's print. gore_smear: a mark drawn out. Hard-edged, in the drawn blood's reds.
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


def smear():
    rng, cells = np.random.default_rng(9), []
    for _ in range(4):  # a puddle drawn out along the floor, to the right: hairs of blood, thinner and shorter outward from its middle row
        c = np.zeros((7, 64, 4), np.uint8)
        for y in range(7):
            x, end = int(rng.integers(0, 6)), int(62 - 7 * abs(y - 3) - rng.integers(0, 12))
            while x < end:
                run = int(rng.integers(8, 26) * (1 - .6 * x / 64)) + 2
                c[y, x:min(x + run, end)] = (*RAMP[1 if (y + x) % 3 else 0], 255)
                x += run + int(rng.integers(1, 3 + x // 8))
        cells.append(c)
    Image.fromarray(np.concatenate(cells, 1)).save(os.path.join(HERE, "gore_smear.png"))
    return {"cell": [64, 7], "frames": 4, "ticks": 1, "anchor": [4, 3], "use": "a mark someone slid through, drawn out to the right (view/gore.gd)", "source": "tools/art/fx/gore.py"}


if __name__ == "__main__":
    made = {"gore_smear": smear(), "gore_jet": jet(sys.argv[1]), "gore_splat": splat(sys.argv[1]), "gore_bits": bits()}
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

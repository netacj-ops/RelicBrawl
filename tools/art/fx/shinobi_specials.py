"""What the Shinobi's specials show in the air, from the drawings the owner approved in the clips of 23 Dec 2026 (shinobi_build/special_clips3.py
and ub_118.py), into art/fx/move/: python -B tools/art/fx/shinobi_specials.py  (after move/cut.py; needs what shinobi_pfx.py needs)
sh_pot: the bomb turned eight ways, three sparks on its fuse each; sh_blast; sh_streak: the four stages of a piece of the teleport's shadow,
its front end the anchor; sh_return; sh_wind: the gust that goes up with his blows (A8); px_burst: the clods and grit that pixelfx's
explosions/dirt-explosion throws up, in his colours, without its cloud, ring and hole."""
import json
import os
import pathlib
import sys
import tempfile

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "atlas")]
from shinobi_pfx import OUT, SHADOW, render, sheet  # noqa: E402

RAW = "C:/RelicBrawl-work2/fx_raw/"
POT = "D:/RelicBrawl-work/redesigns/shinobi/raw/p_pot_spark.png"
ART = 0.2216 * 2            # art px in a texel of his sheets, the clips' measure


def cutout(file, box, key=None):
    """A piece of a drawing without its ground, RGBA, and none of the green on its edges."""
    a = np.asarray(Image.open(file).convert("RGB").crop(box)).astype(float)
    if key is None:
        on = a[..., 1] - np.maximum(a[..., 0], a[..., 2]) < 40
        a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))
    else:
        on = np.abs(a - key).sum(-1) > 90
    ys, xs = np.nonzero(on)
    return np.dstack([a, on * 255])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def shrink(a, f):
    im = Image.fromarray(a.clip(0, 255).astype("uint8"))
    size = (max(1, round(im.width * f)), max(1, round(im.height * f)))
    w = a[..., 3:] / 255
    g = np.dstack([np.asarray(Image.fromarray((a[..., i:i + 1] * (w if i < 3 else 1))[..., 0].astype("float32")).resize(size, Image.BOX)) for i in range(4)])
    g[..., :3] /= np.maximum(g[..., 3:], 2) / 255
    g[..., 3] = (g[..., 3] > 110) * 255
    return g.clip(0, 255).astype("uint8")


def few(cells, n):
    """The same n colours in all of them."""
    on = np.concatenate([c[c[..., 3] > 0][:, :3] for c in cells])
    q = Image.fromarray(on[None]).quantize(n, method=Image.Quantize.MEDIANCUT, kmeans=3)
    pal = np.array(q.getpalette()[:3 * n]).reshape(-1, 3)
    for c in cells:
        c[..., :3] = pal[np.abs(c[..., None, :3].astype(int) - pal).sum(-1).argmin(-1)]
        c[c[..., 3] == 0] = 0
    return cells


def lay(cells, ax, ay):
    """All of them on one size, each one's own point ax, ay (0 to 1) at the same place."""
    h, w = (max(c.shape[i] for c in cells) * 2 + 4 for i in (0, 1))
    out = []
    for c in cells:
        o = np.zeros((h, w, 4), "uint8")
        y, x = round(h / 2 - c.shape[0] * ay), round(w / 2 - c.shape[1] * ax)
        o[y:y + c.shape[0], x:x + c.shape[1]] = c
        out.append(o)
    return out, w // 2, h // 2


def soft(a):
    """The drawn cloud was cut flat below: its own upper part, upside down, lies under it (ub_118.py)."""
    im = Image.fromarray(a)
    w, h = im.size
    t = im.crop((0, 0, w, round(h * .62))).transpose(Image.FLIP_TOP_BOTTOM)
    o = Image.new("RGBA", (w + round(w * .07), h + round(h * .38)))
    o.paste(t, (0, h - round(h * .24)), t)
    o.paste(im, (w * 7 // 100, 0), im)
    return np.asarray(o)


def pots():
    key = np.array([197, 88, 172])
    body = cutout(POT, (110, 280, 245, 460), key)
    spark = [cutout(POT, b, key) * (.8, .5, .45, 1) for b in ((650, 330, 740, 425), (870, 310, 1015, 445), (1150, 320, 1255, 445))]
    cells = []
    for k in range(8):
        for s in spark:
            o = Image.new("RGBA", (440, 440))
            b = Image.fromarray(body.astype("uint8"))
            o.paste(b, (220 - b.width // 2, 220 + b.width // 2 - b.height), b)      # its round body's middle in the middle
            p = Image.fromarray(s.astype("uint8"))
            o.paste(p, (220 - 36 - p.width // 2, 220 - 118 - p.height // 2), p)
            cells.append(shrink(np.asarray(o.rotate(-45 * k, Image.BICUBIC)).astype(float), .22 * ART))
    return sheet("sh_pot", few(cells, 12), cells[0].shape[1] // 2, cells[0].shape[0] // 2)


def main():
    os.environ.setdefault("PIXELFX_DIR", str(pathlib.Path.home() / "pixelfx"))
    man = json.loads((OUT / "fx.json").read_text(encoding="utf-8"))
    fx = man["fx"]
    fx["sh_pot"] = pots()
    big = .36 * 4 / 3 * ART
    blast = [shrink(cutout(RAW + "X8_bomb_burst.png", b), big) for b in ((0, 0, 195, 768), (205, 0, 500, 768), (515, 0, 925, 768), (955, 0, 1376, 768))]
    cells, x, y = lay(few(blast + [shrink(cutout(RAW + "X0a_melt_c.png", (688, 384, 1376, 768)), .4 * ART)], 10), .5, .5)
    fx["sh_blast"] = sheet("sh_blast", cells, x, y)
    streak = [soft(shrink(cutout(RAW + n + ".png", b), f * ART)) for n, f, b in
              (("X0a_melt_d", .19, (0, 0, 1376, 206)), ("X0a_melt_d", .19, (0, 208, 1376, 392)), ("X0a_melt_c", .3, (0, 384, 688, 768)))]
    cells, x, y = lay(few([np.array(c) for c in streak] + [shrink(cutout(RAW + "X0a_melt_c.png", (688, 384, 1376, 768)), .3 * ART)], 10), 1, .5)
    fx["sh_streak"] = sheet("sh_streak", cells, x, y)
    row = np.asarray(Image.open(RAW + "X0b_return.png").convert("RGB")).astype(int)
    parts, n = nd.label(nd.binary_dilation((row[..., 1] - np.maximum(row[..., 0], row[..., 2]) < 40).any(0), iterations=6))
    at = [o[0] for o in nd.find_objects(parts)]
    while len(at) > 3:                                              # the narrowest gap closes
        k = min(range(len(at) - 1), key=lambda i: at[i + 1].start - at[i].stop)
        at[k:k + 2] = [slice(at[k].start, at[k + 1].stop)]
    cells, x, y = lay(few([shrink(cutout(RAW + "X0b_return.png", (s.start, 0, s.stop, 768)), .36 * ART) for s in at], 10), .5, .5)
    fx["sh_return"] = sheet("sh_return", cells, x, y)
    wind = np.asarray(Image.open(RAW + "A8_wind_up.png").convert("RGB")).astype(float)
    on = wind.min(-1) < 235
    up = [np.dstack([wind, on * 255])[:, a:b] for a, b in ((0, 260), (260, 530), (530, 810), (810, 1130), (1130, 1376))]
    foot = max(np.nonzero(on.any(1))[0])
    cells = [c for c in few([shrink(c[: foot + 1], 100 / foot) for c in up], 5)]
    middle = [int(np.nonzero(c[..., 3].any(0))[0][[0, -1]].mean()) for c in cells]
    w = max(c.shape[1] for c in cells) * 2
    cells = [np.pad(c, ((0, 2), (w // 2 - m, w - w // 2 + m - c.shape[1]), (0, 0))) for c, m in zip(cells, middle)]
    fx["sh_wind"] = sheet("sh_wind", cells, w // 2, cells[0].shape[0] - 3)
    with tempfile.TemporaryDirectory() as tmp:
        f, _ = render(tmp, "explosions/dirt-explosion", SHADOW, {})
        cells = []
        for c in (f[i] for i in (6, 10, 15, 20, 26, 33)):
            spots, n = nd.label(c[..., 3] > 0, np.ones((3, 3)))
            size = nd.sum(c[..., 3] > 0, spots, range(1, n + 1))
            wide = np.array([o[1].stop - o[1].start for o in nd.find_objects(spots)])
            c[np.isin(spots, 1 + np.nonzero((size > 60) | (wide > 12))[0]), 3] = 0
            c[188:, :, 3] = 0                    # its ring on the floor
            cells.append(c)
        fx["px_burst"] = sheet("px_burst", cells, 120, 205)
    with open(OUT / "fx.json", "w", newline="\n") as o:
        json.dump(man, o, indent=1)
        o.write("\n")


if __name__ == "__main__":
    main()

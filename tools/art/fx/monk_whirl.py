"""The light of the Shaolin's whirl: python -B tools/art/fx/monk_whirl.py, after monk_trails.py (a full run of that forgets it).

The strips and the rim as the clip the owner chose draws them (redesigns/shaolin/chi/tornado.py: heights, widths, turns, strengths),
on the game's own size of him: "nspecial" one turn of 14 ticks, over and over; "nspecial_hold" the three steps as he gathers, the
last over and over; each once before him and once behind ("_back"). Written to art/fx/monk with their slash.json entries.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import wrap_slash

CUT = Path("D:/RelicBrawl-work/redesigns/shaolin/chi/cut")
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[3] / "art/fx/monk"
ZOOM = 0.5  # view px a sheet px
K = 0.195 / ZOOM  # sheet px a px of his canvas (monk.json "height"); its ground point is 384,680
FIT = K / (0.52 * 0.4432 * 2)  # the clip drew him, and the strips round him, a little larger
SIZE, ANCHOR = (400, 320), (200, 280)
SPIN, HOLD, STEP = [f"spin_{i}" for i in range(1, 8)], ["tg_2", "tg_3", "tg_4", "tg_3"], 30
LEVELS = [(.04, .42), (.15, .52), (.27, .62), (.40, .74), (.53, .86), (.67, .99), (.81, 1.13), (.96, 1.28)]  # height on him, width


def shrink(im: Image.Image, k: float) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    size = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    b = np.stack([np.asarray(Image.fromarray(a[..., c].astype("float32")).resize(size, Image.BOX if k < .7 else Image.BICUBIC)) for c in range(4)], 2)
    b[..., :3] *= 255 / np.maximum(b[..., 3:], 1)
    return Image.fromarray(np.clip(b, 0, 255).round().astype("uint8"))


def put(cell: Image.Image, im: Image.Image, x: float, y: float, alpha: float) -> None:
    im = im.copy()
    im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    cell.alpha_composite(im, (round(ANCHOR[0] + x), round(ANCHOR[1] + y)))


def light(cell: Image.Image, t: int, turn: int, levels: list, alpha: float, back: bool, trail: int) -> None:
    for n, (h, w) in enumerate(levels):
        for j in range(trail, -1, -1):  # fainter copies just behind each
            i = int((t / turn + n * .382 - j * .07) % 1 * 16)
            if (i >= 8) != back:
                continue
            im = shrink(Image.open(CUT / f"strip{'_back' if back else ''}_{(15 - i if back else i) + 1}.png"), w * FIT)
            y = 2 * FIT * (-86 * h) + 2 * (-4 if back else 3) * w
            put(cell, im, -im.width / 2, y - im.height / 2, alpha * (.72 if back else 1) * (1, .6, .36, .18)[j])


def rim(name: str) -> tuple[Image.Image, Image.Image]:
    a = np.asarray(shrink(Image.open(CUT / f"{name}.png"), K))[..., 3]
    m = np.zeros((SIZE[1], SIZE[0]), bool)
    x, y = round(ANCHOR[0] - 384 * K), round(ANCHOR[1] - 680 * K)
    m[y:y + a.shape[0], x:x + a.shape[1]] = a[:SIZE[1] - y, :SIZE[0] - x] > 110
    out = []
    for rgb, on in (((255, 196, 84), np.clip(nd.gaussian_filter(m.astype(float), 9) * ~m * 1.7, 0, 1)), ((255, 222, 130), nd.binary_dilation(m, iterations=2) & ~m)):
        out.append(Image.fromarray(np.dstack([np.full(m.shape, c) for c in rgb] + [on * 255]).astype("uint8")))
    return out[0], out[1]


def cells(rows: list, back: bool) -> list:
    out = []
    for name, t, turn, levels, bright, glow, trail in rows:
        cell = Image.new("RGBA", SIZE)
        soft, line = rim(name)
        if back:
            light(cell, t, turn, levels, bright[0], True, trail)
            put(cell, soft, -ANCHOR[0], -ANCHOR[1], .35 * glow)
        else:
            put(cell, line, -ANCHOR[0], -ANCHOR[1], .7 * glow)
            light(cell, t, turn, levels, bright[1], False, trail)
        out.append(np.asarray(cell))
    return out


def held(h: int) -> tuple:
    steps, a = min(3, 1 + h // STEP), min(1, h / 8)
    return (HOLD[h // (9 if steps < 3 else 6) % 4], h, 46 - 10 * steps, [(.18 + .26 * k, .80 + .06 * k) for k in range(steps)], (.75 * a, .6 * a), a * (.3 + .25 * steps), 1)


man = json.loads((OUT / "slash.json").read_text(encoding="utf-8"))
for move, rows, timing in (("nspecial", [(SPIN[t // 2], t, 14, LEVELS, (.95, .85), .8, 3) for t in range(14)], {"ticks": 1, "start": 10, "len": 108, "loop": 14}),
        ("nspecial_hold", [held(h) for h in range(0, 108, 2)], {"ticks": 2, "start": 0, "len": 211, "loop": 24})):
    for back in (False, True):
        got = cells(rows, back)
        ys, xs = np.nonzero(np.max([c[..., 3] for c in got], 0))
        y0, x0, y1, x1 = ys.min() - 2, xs.min() - 2, ys.max() + 3, xs.max() + 3
        img, cols = wrap_slash.sheet([c[y0:y1, x0:x1] for c in got])
        name = move + ("_back" if back else "")
        img.save(OUT / f"{name}.png")
        man["slash"][name] = {"file": f"{name}.png", "cell": [int(x1 - x0), int(y1 - y0)], "anchor": [int(ANCHOR[0] - x0), int(ANCHOR[1] - y0)],
            "frames": len(got), **timing, "any": True, "zoom": ZOOM, **({"cols": cols} if cols else {})}
        print("MONK WHIRL OK", name, img.size)
(OUT / "slash.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")

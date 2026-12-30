"""knight_rings.py: art/fx/knight/ring.png and ring.json, the light flames along the path of the Knight's blade in his side special
(view/sword_fire.gd).

  python -B tools/art/fx/knight_rings.py <folder with FL_far.png and FL_near.png>

Two halves of a ring of flames, drawn by an image model (docs/ai_assets.md), six cells each on black: a thin line, it catches,
full, it breaks up, single flames (and the last sparks, too dark to keep: the game has its own). Read on their own grid as in knight_fire.py, their steps halved twice, so a
px is as fine as his. "flat": the ring seen from the side, for a level cut.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import knight_fire as fire  # noqa: E402

CELL = (1264 / 3, 424)
MIDDLE = {"far": (208, 278), "near": (208, 150)}  # of the ring, in a cell
WIDE, FLAT = 181, 0.32                             # half the ring's width in a cell's px; how flat it lies
HALF = 100                                         # and in sheet px as it is kept


def main():
    arts, where = [], []
    for part, (mx, my) in MIDDLE.items():
        a = np.asarray(Image.open(Path(sys.argv[1]) / f"FL_{part}.png").convert("RGB"))
        (sx, ox), (sy, oy) = fire.grid(a)
        for k in range(5):
            x0, y0 = k % 3 * CELL[0] + 4, k // 3 * CELL[1] + 4             # clear of the lines between the cells
            xs, ys = [np.arange(o + (np.ceil((c - o) / s) + 0.5) * s, c + n - 10, s) for o, s, c, n in ((ox, sx, x0, CELL[0]), (oy, sy, y0, CELL[1]))]
            small = a[ys.astype(int)][:, xs.astype(int)]
            alpha = np.where(small.max(-1) > (45 if k == 0 else 80), 255, 0)
            small = np.dstack([small, alpha]).astype(np.uint8)
            small[alpha == 0] = 0
            big = fire.doubled(fire.doubled(small))
            left, top = (x0 - 4 + mx - xs[0] + sx / 2) / sx * 4, (y0 - 4 + my - ys[0] + sy / 2) / sy * 4   # the ring's middle on it
            z = WIDE / sx * 4 / HALF
            for kind, flat in (("", 1.0), ("_flat", FLAT)):
                w, h = int(big.shape[1] / z), int(big.shape[0] / z * flat)
                cut = big[(np.arange(h) * z / flat + z / flat / 2).astype(int).clip(0, big.shape[0] - 1)][:, (np.arange(w) * z + z / 2).astype(int).clip(0, big.shape[1] - 1)]
                yy, xx = np.nonzero(cut[..., 3])
                box = (xx.min(), xx.max() + 1, yy.min(), yy.max() + 1)
                arts.append(cut[box[2]:box[3], box[0]:box[1]])
                where.append((part + kind, round(float(box[0] - left / z), 1), round(float(box[2] - top / z * flat), 1)))
    spots, pages = fire.pack.place([a.shape[1::-1] for a in arts])
    assert len(pages) == 1, pages
    img = np.zeros((*pages[0][::-1], 4), np.uint8)
    out = {}
    for (_, x, y), a, (name, left, top) in zip(spots, arts, where):
        img[y:y + a.shape[0], x:x + a.shape[1]] = a
        out.setdefault(name, {"zoom": 1.0, "ring": True, "rects": []})["rects"].append([int(x), int(y), a.shape[1], a.shape[0], left, top])
    Image.fromarray(img).save(fire.OUT / "ring.png", optimize=True)
    note = f"The flames along the Knight's blade in his side special (tools/art/fx/knight_rings.py): `rects` as in fire.json; a ring is {HALF} px from its middle to its side."
    (fire.OUT / "ring.json").write_text(json.dumps({"_note": note, "parts": out}) + "\n", encoding="utf-8", newline="\n")
    print(img.shape, out)


if __name__ == "__main__":
    main()

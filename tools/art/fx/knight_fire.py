"""knight_fire.py: art/fx/knight/fire.png and fire.json, the fire of the Knight's burning sword (view/sword_fire.gd).

  python -B tools/art/fx/knight_fire.py <folder of the drawn sheets>

Drawn by an image model (docs/ai_assets.md): NBF_small, NBF_full, NBF_hot (the flames on the blade), NBT (the trail on the way
down) and NBB_b (the burst on the floor), six cells each on black. Each is read back on its own grid, black taken out, and its
steps halved (Scale2x). From pixelfx's core (MIT, art/fx/CREDITS_pixelfx.txt), by dyn/fx/burn.js: strike, smoke, lick, puff.
`rects`: [x, y, w, h, left, top] a picture, left and top from its point, in sheet px; `zoom`: view px a sheet px.
"""
import json
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path[:0] = [str(HERE / "dyn"), str(ROOT / "tools/art/atlas")]
import build_dyn  # noqa: E402
import pack  # noqa: E402

OUT = ROOT / "art/fx/knight"
CELL = (1376 / 3, 384)
# the sheet, which of its cells, px of the drawing a view px, its point in a cell (the blade's middle; his ground point; the
# floor under the blade). NBF_small is two loops of three, with gaps and closed; of NBF_hot only the pale three
ON = (4.4, (229, 252))
DRAWN = {"catch": ("NBF_small", range(3, 6), *ON), "small": ("NBF_small", range(3), *ON), "full": ("NBF_full", range(6), *ON),
         "hot": ("NBF_hot", range(3, 6), *ON), "trail": ("NBT", range(6), 2.6, (229 - 104, 344)), "burst": ("NBB_b", range(6), 3.2, (229, 324))}
FX = {"strike": (1, 2, 3), "smoke": (1, 2, 3), "lick": (1, 2, 3), "puff": (1, 2)}


def grid(a):
    """How many px of the picture one drawn pixel is, and where the first begins, each way: where its colours change."""
    out = []
    for ax in (1, 0):
        d = np.abs(np.diff(a.astype(int), axis=ax)).sum(-1).sum(1 - ax).astype(float)
        best = max(((sum(d[int(round(o + k * s)) - 1] for k in range(1, int((len(d) - o) / s))) / ((len(d) - o) / s), s, o)
                    for s in np.arange(3.0, 9.0, 0.02) for o in np.arange(0, s, 0.5)))
        out.append(best[1:])
    return out


def drawn(name, which, scale, point):
    a = np.asarray(Image.open(Path(sys.argv[1]) / f"{name}.png").convert("RGB"))
    (sx, ox), (sy, oy) = grid(a)
    xs = np.arange(ox + sx / 2, a.shape[1], sx)
    ys = np.arange(oy + sy / 2, a.shape[0], sy)
    small = a[ys.astype(int)][:, xs.astype(int)]
    alpha = np.where(small.max(-1) > 70, 255, 0)
    small = np.dstack([small, alpha]).astype(np.uint8)
    small[alpha == 0] = 0
    big = doubled(small)
    print(name, "drawn px", round(sx, 2), round(sy, 2), "a sheet px is", round(sx / 2 / scale, 3), "view px")
    cells = []
    for k in which:
        x0, y0 = k % 3 * CELL[0], k // 3 * CELL[1]
        i, j = [int(np.searchsorted(xs, x)) * 2 for x in (x0, x0 + CELL[0])], [int(np.searchsorted(ys, y)) * 2 for y in (y0, y0 + CELL[1])]
        px, py = (x0 + point[0] - ox) / sx * 2, (y0 + point[1] - oy) / sy * 2
        cells.append((big[j[0]:j[1], i[0]:i[1]], px - i[0], py - j[0]))
    return cells, sx / 2 / scale


def doubled(a):
    """Scale2x: twice the px, the steps of a slanting edge halved, no new colour."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)))
    up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    same = lambda q, r: (q == r).all(-1)  # noqa: E731
    edge = ~same(up, down) & ~same(left, right)
    out = a.repeat(2, 0).repeat(2, 1)
    for y, x, v, h in ((0, 0, up, left), (0, 1, up, right), (1, 0, down, left), (1, 1, down, right)):
        out[y::2, x::2] = np.where((edge & same(v, h))[..., None], v, a)
    return out


def main():
    parts = {n: drawn(*d) for n, d in DRAWN.items() if (Path(sys.argv[1]) / f"{d[0]}.png").exists()}
    with tempfile.TemporaryDirectory(prefix="rb_burn_") as tmp:
        sheets = {f"{p}_{s}": {"rows": [("burn", {"part": p, "step": 2 if p in ("lick", "puff") else s, "seed": s})]} for p, all_ in FX.items() for s in all_}
        build_dyn.render(sheets, tmp)
        for name, sh in sheets.items():
            d = sh["dirs"][0]
            ox, oy = json.loads((d / "meta.json").read_text())["origin"]
            cells = [(build_dyn.cut(np.array(Image.open(f).convert("RGBA"))), ox, oy) for f in sorted((d / "frames").glob("*.png"))]
            while cells and not cells[-1][0][..., 3].any():
                cells.pop()
            parts[name] = (cells, 0.5)
    arts, where = [], []
    for name, (cells, _) in parts.items():
        for a, ox, oy in cells:
            ys, xs = np.nonzero(a[..., 3])
            box = (0, 1, 0, 1) if not len(xs) else (xs.min(), xs.max() + 1, ys.min(), ys.max() + 1)
            arts.append(a[box[2]:box[3], box[0]:box[1]])
            where.append((name, round(float(box[0] - ox), 1), round(float(box[2] - oy), 1)))
    spots, pages = pack.place([a.shape[1::-1] for a in arts])
    assert len(pages) == 1, pages
    img = np.zeros((*pages[0][::-1], 4), np.uint8)
    out = {n: {"zoom": round(z, 4), "rects": []} for n, (_, z) in parts.items()}
    for (_, x, y), a, (name, left, top) in zip(spots, arts, where):
        img[y:y + a.shape[0], x:x + a.shape[1]] = a
        out[name]["rects"].append([int(x), int(y), a.shape[1], a.shape[0], left, top])
    Image.fromarray(img).save(OUT / "fire.png", optimize=True)
    note = "The fire of the Knight's burning sword (tools/art/fx/knight_fire.py): `rects` a picture [x, y, w, h, left, top]."
    (OUT / "fire.json").write_text(json.dumps({"_note": note, "parts": out}) + "\n", encoding="utf-8", newline="\n")
    print(img.shape, {n: len(p["rects"]) for n, p in out.items()})


if __name__ == "__main__":
    main()

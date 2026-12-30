"""knight_tongues.py: art/fx/knight/tongues.png and tongues.json, the tongues the fire of the Knight's slashes is laid of
(view/sword_fire.gd): pixelfx's flame (MIT, art/fx/CREDITS_pixelfx.txt) by dyn/fx/tongue.js, white, coloured in the game.

  python -B tools/art/fx/knight_tongues.py

A cell for every size, shape, way (16, from the right on round by the bottom) and layer, in that order; `rects`: [x, y, w, h, left, top], px from its root.
"""
import json
import math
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

LONG = [5, 8, 12, 17, 23, 30, 38]
SHAPES, WAYS, LAYERS = 3, 16, 4


def main():
    rows = [("tongue", {"all": [[2 * math.pi * d / WAYS, n, 1.7 + n * 0.19, (s - 1) * n * 0.22, 1 + s + 5 * i] for s in range(SHAPES) for d in range(WAYS)]})
            for i, n in enumerate(LONG)]
    sheet = {"rows": rows}
    cells = []
    with tempfile.TemporaryDirectory() as tmp:
        build_dyn.render({"tongues": sheet}, tmp)
        for d in sheet["dirs"]:
            ox, oy = json.loads((d / "meta.json").read_text())["origin"]
            shots = sorted((d / "frames").glob("*.png"))
            assert len(shots) == SHAPES * WAYS * LAYERS, len(shots)
            for f in shots:
                a = build_dyn.cut(np.array(Image.open(f).convert("RGBA")))
                ys, xs = np.nonzero(a[..., 3])
                x0, y0 = (xs.min(), ys.min()) if len(xs) else (ox, oy)
                cells.append((a[y0:ys.max() + 1, x0:xs.max() + 1] if len(xs) else a[oy:oy + 1, ox:ox + 1], int(x0 - ox), int(y0 - oy)))
    spots, pages = pack.place([(c.shape[1], c.shape[0]) for c, _, _ in cells])
    assert len(pages) == 1
    pic = np.zeros((pages[0][1], pages[0][0], 4), np.uint8)
    rects = []
    for (c, left, top), (_, x, y) in zip(cells, spots):
        h, w = c.shape[:2]
        pic[y:y + h, x:x + w] = c
        rects.append([int(v) for v in (x, y, w, h, left, top)])
    out = ROOT / "art/fx/knight"
    Image.fromarray(pic).save(out / "tongues.png", optimize=True)
    (out / "tongues.json").write_text(json.dumps({"_note": "Tongues of flame (tools/art/fx/knight_tongues.py): a cell for every size, shape, way and layer; `rects` [x, y, w, h, left, top].",
                                                  "long": LONG, "shapes": SHAPES, "ways": WAYS, "layers": LAYERS, "rects": rects}) + "\n", encoding="utf-8", newline="\n")
    print(pic.shape, len(rects))


if __name__ == "__main__":
    main()

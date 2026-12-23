"""The faint picture of himself the Shinobi leaves where he vanishes, art/fx/move/sm_echo.png: python -B tools/art/fx/shinobi_echo.py  (after shinobi_smoke.py)
His own first drawing of the melting (tools/art/atlas/shinobi.py cuts it), in the three greys of his smoke, see-through, coming apart from the feet up in three stages."""
import json
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path[:0] = [str(pathlib.Path(__file__).resolve().parent)]
from shinobi_pfx import OUT  # noqa: E402
from shinobi_smoke import SMOKE  # noqa: E402

CUT = pathlib.Path("C:/RelicBrawl-work2/shinobi_build/cut/ub_melt_01.png")
GROUND, TEXEL = (360, 400), 0.4432      # his ground point in the cut drawing; art px a texel


def main():
    im = Image.open(CUT)
    left, top, right, low = im.getbbox()
    im = im.crop((left, top, right, low)).convert("RGBa")
    size = [round(v * TEXEL) for v in im.size]
    a = np.asarray(im.resize(size, Image.BOX).convert("RGBA"))
    on, light = a[..., 3] > 127, a[..., :3].max(-1)
    y, x = np.indices(on.shape)
    cells = []
    for stage in range(3):
        gone = np.clip(y / size[1] * 1.2 + stage * .45 - .75, 0, 1)            # how much of him is gone, more at his feet
        grain = ((x // 2 * 13 + y // 3 * 29) * 7919 % 97) / 97                  # little upright flakes, not a net of dots
        c = np.zeros((*on.shape, 4), "uint8")
        c[..., :3] = SMOKE[np.digitize(light, (45, 90))]
        c[..., 3] = on * (grain >= gone) * (150, 120, 90)[stage]
        c[c[..., 3] == 0] = 0
        cells.append(c)
    Image.fromarray(np.concatenate(cells, 1)).save(OUT / "sm_echo.png", optimize=True)
    man = json.loads((OUT / "fx.json").read_text(encoding="utf-8"))
    man["fx"]["sm_echo"] = {"file": "sm_echo.png", "anchor": [round((GROUND[0] - left) * TEXEL), round((GROUND[1] - top) * TEXEL)], "cell": size, "frames": 3, "rows": 1}
    with open(OUT / "fx.json", "w", newline="\n") as o:
        json.dump(man, o, indent=1)
        o.write("\n")


if __name__ == "__main__":
    main()

"""dust_clean.py: strip the pebbles and floor cracks pixelfx's heavy-landing draws into the dust sheets, keeping the soft
dust. With two fighters close they stacked into a grey cluster at the feet (owner screenshot
art/reference/bug_camera_mirror_fx.png; the owner: "Yes, strip them"). Edits art/fx in place; run after build_pfx.py.

  python -B tools/art/fx/dust_clean.py
"""
import json
import pathlib

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[3]
SHEETS = ("land_dust", "dash_dust", "footstool_puff", "edge_slip")
DARK = 75    # pebble and crack outlines are darker than any dust shade
SPECK = 14   # what is left of a pebble once its outline goes


def clean(sheet, cw):
    out = sheet.copy()
    for i in range(sheet.shape[1] // cw):
        c = out[:, cw * i:cw * (i + 1)]
        lum = c[..., :3].astype(float) @ [0.299, 0.587, 0.114]
        c[(lum < DARK) & (c[..., 3] > 0)] = 0
        lab, n = ndimage.label(c[..., 3] > 0, np.ones((3, 3)))
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        for k, size in enumerate(sizes, 1):
            if size < SPECK:
                c[lab == k] = 0
    return out


if __name__ == "__main__":
    fx = json.loads((ROOT / "art/fx/fx.json").read_text(encoding="utf-8"))["fx"]
    for name in SHEETS:
        p = ROOT / "art/fx" / fx[name]["file"]
        a = np.array(Image.open(p).convert("RGBA"))
        b = clean(a, fx[name]["cell"][0])
        assert b.shape == a.shape and (b[..., 3] > 0).sum() > 0.5 * (a[..., 3] > 0).sum(), name   # dust kept
        Image.fromarray(b).save(p)
        print(name, int((a[..., 3] > 0).sum()), "->", int((b[..., 3] > 0).sum()), "px")

"""The drifting mist bands of the maps (mist.png, foot.png) without straight edges: their steps run into each other, and
the whole band goes gently up and down. Run it once on the pictures build_maps6.py made; it changes them in place.

  python -B tools/art/stages/soft_mist.py <map>/<picture> ...
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

STAGES = Path(__file__).resolve().parents[3] / "art/stages"
SWAY = 9.0  # px the band goes up and down


def soft(png: Path) -> None:
    p = np.asarray(Image.open(png).convert("RGBA")).astype(float)
    h, w = p.shape[:2]
    a = np.pad(p[..., 3], ((h, h), (0, 0)))
    colour = (p[..., :3] * p[..., 3:]).sum((0, 1)) / p[..., 3].sum()
    x, y = np.arange(w), np.arange(3 * h)[:, None]
    wave = sum(s * np.sin(2 * np.pi * (n * x / w + s)) for n, s in ((2, 0.5), (5, 0.33), (9, 0.17)))  # whole waves: the picture wraps
    a = map_coordinates(a, [y + SWAY * wave, np.broadcast_to(x, (3 * h, w))], order=1)
    a = gaussian_filter(a, (4, 9), mode=("constant", "wrap"))[h:2 * h]
    rim = np.clip(np.minimum(np.arange(h), np.arange(h)[::-1]) / 14.0, 0, 1)[:, None]
    a *= rim * rim * (3 - 2 * rim)  # nothing at the picture's own edges
    out = np.dstack([np.broadcast_to(colour, (h, w, 3)), a]).round().astype(np.uint8)
    out[out[..., 3] == 0] = 0
    Image.fromarray(out).save(png, optimize=True)


for name in sys.argv[1:]:
    soft(STAGES / name)

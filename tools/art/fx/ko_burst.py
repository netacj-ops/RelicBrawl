"""The knockout's bursts of blood (view/ko_blast.gd) from their drawn stages.
python tools/art/fx/ko_burst.py ko_burst <nine raws>   the round one in the picture
python tools/art/fx/ko_burst.py ko_edge <eight raws>   the fan over the screen's edge, its root on the picture's left edge
Each raw square, on flat blue, flying to the right. Row 0 of art/fx/<name>.png is the blood, row 1 its few loose drops in grey, which the game gives the player's colour."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

SIDES = {"ko_burst": (172, 172), "ko_edge": (236, 160)}  # art px a drawing's side is in the game, and how much of its width is kept
REDS = np.array([(26, 1, 8), (52, 2, 12), (84, 8, 18), (112, 14, 22), (146, 24, 30), (182, 44, 46), (212, 78, 76)], float)


def cut(im, side):
    a = np.asarray(im.convert("RGB")).astype(float)
    solid = ~((a[..., 2] > a[..., 0] + 40) & (a[..., 2] > 90))
    cell = lambda v: np.asarray(Image.fromarray(v.astype("float32")).resize((side, side), Image.BOX))
    cover = cell(solid)
    bright = np.stack([cell(a[..., k] * solid) for k in range(2)], 2).max(2) / np.maximum(cover, 0.01)
    on = cover >= 0.38
    rgb = REDS[np.abs(bright[..., None] - REDS[:, 0]).argmin(2)]  # back to a few flat reds: crisp again
    bits, n = ndimage.label(on, np.ones((3, 3)))
    size = np.bincount(bits.ravel(), minlength=n + 1)
    mid = ndimage.center_of_mass(on, bits, range(1, n + 1))
    loose = sorted((i for i in range(1, n + 1) if 4 <= size[i] <= 40 and mid[i - 1][1] > side * 0.3), key=lambda i: -size[i])[:9]
    drop = np.isin(bits, loose)
    grey = np.repeat((rgb.max(2) / 170.0).clip(0, 1)[..., None] * 255, 3, 2)
    layer = lambda c, m: np.dstack([c * m[..., None], m * 255]).astype("uint8")
    return np.vstack([layer(rgb, on & ~drop), layer(grey, drop)])


if __name__ == "__main__":
    name, raws = sys.argv[1], sys.argv[2:]
    side, wide = SIDES[name]
    Image.fromarray(np.hstack([cut(Image.open(f), side)[:, :wide] for f in raws])).save(f"art/fx/{name}.png")

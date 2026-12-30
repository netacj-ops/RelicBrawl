"""The torn insides a finishing blow throws about: art/fx/finish/guts.png; it prints their cells (Finisher.GUTS).

    python tools/art/fx/guts.py

Lumps, strips and short coils, lit from the upper left, in the drawn blood's reds; a few wet glints, a little fat and bone.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "art", "fx", "finish")
RAMP = np.array([[26, 1, 4], [44, 2, 6], [74, 3, 9], [106, 6, 13], [134, 18, 22], [164, 44, 42]])
WET, FAT, BONE = (214, 148, 138), (168, 112, 84), (206, 190, 158)


def soft(rng, shape, r):
    z = nd.gaussian_filter(rng.normal(size=shape), r)
    return z / z.std()


def shade(rng, high, on, rough=.55):
    """a height map as wet flesh"""
    gy, gx = np.gradient(high + rough * soft(rng, high.shape, 1.1))
    light = gx * .6 + gy * .8
    edge = nd.distance_transform_edt(on)
    v = np.clip(2.6 + light * 2.4 + .5 * soft(rng, high.shape, 1.6) - 1.5 * (edge < 1.5), 0, 5)
    out = np.zeros((*high.shape, 4), np.uint8)
    out[on, :3], out[on, 3] = RAMP[v.round().astype(int)][on], 255
    glint = on & (edge > 2) & (light > np.quantile(light[on], .965))
    out[glint, :3] = WET
    fat = on & (edge > 1) & (soft(rng, high.shape, 1.3) > 1.75)
    out[fat, :3] = FAT
    return out


def lump(rng, w, h, bone):
    y, x = np.mgrid[:h, :w]
    d = 1 - np.hypot((x - w / 2 + .5) / (w / 2), (y - h / 2 + .5) / (h / 2)) + .24 * soft(rng, (h, w), 2.2)
    on = nd.binary_opening(d > .12)
    n, _ = nd.label(on)
    on = n == np.bincount(n[n > 0]).argmax()
    out = shade(rng, np.sqrt(np.clip(d, 0, 1)) * 5, on)
    if bone:  # the end of one sticks out
        a, c = rng.uniform(-.6, .6), (h // 2, w // 2)
        for t in range(2, w // 2 + 1):
            for s in range(-2, 2):
                q = int(c[0] + np.sin(a) * t + s), int(c[1] + t)
                if 0 <= q[0] < h and q[1] < w:
                    out[q] = (*(BONE if s < 1 else RAMP[3] if t % 3 else (150, 128, 100)), 255)
    return out


def coil(rng, w, h, thick, bends):
    y, x = np.mgrid[:h, :w]
    t = np.linspace(0, 1, 160)
    px = thick + 1 + (w - 2 * thick - 3) * t
    py = h / 2 + (h / 2 - thick - 1.5) * np.sin(t * bends * np.pi + rng.uniform(0, 6)) * (.6 + .4 * np.sin(t * 5 + 1))
    d = np.min(np.hypot(x[..., None] - px, y[..., None] - py), -1)
    along = px[np.argmin(np.hypot(x[..., None] - px, y[..., None] - py), -1)]
    r = thick * (1 + .13 * np.sin(along * 1.1))
    return shade(rng, np.sqrt(np.clip(r ** 2 - d ** 2, 0, None)) * 1.3, d < r, .3)


if __name__ == "__main__":
    rng = np.random.default_rng(11)
    made = [lump(rng, 26, 20, False), lump(rng, 22, 24, True), lump(rng, 18, 15, False), lump(rng, 30, 17, True), lump(rng, 14, 12, False), lump(rng, 12, 13, False),
            coil(rng, 40, 18, 3.6, 2.6), coil(rng, 30, 20, 3.2, 2.0), coil(rng, 34, 11, 2.2, 1.6), coil(rng, 24, 9, 1.8, 1.2)]
    whole = np.zeros((max(c.shape[0] for c in made) + 2, sum(c.shape[1] + 2 for c in made), 4), np.uint8)
    cells, x = [], 1
    for c in made:
        whole[1:1 + c.shape[0], x:x + c.shape[1]] = c
        cells.append(["guts.png", x, 1, c.shape[1], c.shape[0], 0])
        x += c.shape[1] + 2
    Image.fromarray(whole).save(os.path.join(HERE, "guts.png"))
    print(cells)  # Finisher.GUTS

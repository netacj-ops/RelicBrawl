"""The dark edge of one drawing of the newer fighters, measured on the older ones: about 0.4 game px of near black round his
outline, half of it drawn 1 px outward, and darker lines between the parts of his body where the drawing has lines already.
Faces and hands get less of it, close patterns (mail, fur) hardly any, and a blade stays bright with a thin edge."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

INK = np.array([18.0, 14.0, 20.0])
LUM = np.array([0.299, 0.587, 0.114])
ROUND = np.ones((3, 3))
SCRAP = 40  # px: a loose piece smaller than this (dust, a drop) gets no edge


def skin(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return (r > 70) & (r > g * 1.22) & (g > b * 1.08) & (r - b > 30) & (r - b < 125) & (g > 38)


def pieces(m, least):
    """What of `m` hangs together in at least `least` px."""
    lab, _ = nd.label(m, ROUND)
    size = np.bincount(lab.ravel())
    size[0] = 0
    return size[lab] >= least


def has_edge(im: Image.Image) -> bool:
    """Whether edge() has been over it: his outermost px are all ink."""
    a = np.pad(np.asarray(im.convert("RGBA")), ((1, 1), (1, 1), (0, 0)))
    m = a[..., 3] > 127
    rim = pieces(m, SCRAP) & ~nd.binary_erosion(m)
    return bool(rim.any()) and (a[rim][:, :3] == INK).all(1).mean() > 0.95


def edge(im: Image.Image) -> Image.Image:
    """The drawing with its edge, 2 px larger on every side. The alpha stays px by px: 254 and 253 mark his cloth (cloth.py)."""
    a = np.pad(np.array(im.convert("RGBA")).astype(float), ((2, 2), (2, 2), (0, 0)))
    m = a[..., 3] > 127
    big, c = pieces(m, SCRAP), a[..., :3].copy()
    v, far = c @ LUM, nd.distance_transform_edt(m)
    grey = (m & (c.max(2) - c.min(2) < 26) & (v > 75)).astype(float)
    steel = np.clip(nd.uniform_filter(grey, 7) / np.maximum(nd.uniform_filter(m.astype(float), 7), 0.1) * 2 - 0.7, 0, 1) * (nd.maximum_filter(far, 11) < 9.5)
    # a blade before his body: bright grey, many times longer than wide (as light_map.py finds it)
    lab, n = nd.label(grey, ROUND)
    ids = np.arange(n + 1)
    wide = np.maximum(nd.maximum(nd.distance_transform_edt(grey), lab, ids), 1)
    long = (nd.sum(grey, lab, ids) > 14 * (wide * wide + 1)) & (wide < 9)
    long[0] = False
    blade = nd.binary_closing(nd.binary_opening(long[lab], iterations=2), ROUND, iterations=3)
    # the lines inside him: thin and darker than what is round them, the darker the more (the folds of pale cloth stay folds)
    q = np.where(m, v, v[m].mean())
    w = np.clip((nd.grey_closing(q, size=(5, 5)) - q - 7) / 18, 0, 1) * np.clip((110 - q) / 45, 0, 1) * nd.binary_erosion(m, iterations=2)
    w *= pieces(w > 0.25, 9)
    w *= np.clip(1.5 - nd.uniform_filter((w > 0.25).astype(float), 13) * 2.6, 0.15, 1)  # a close pattern
    w *= np.clip((nd.maximum_filter(far, 7) - 3) / 2.5, 0, 1)  # a ribbon or cord: its own dark middle is no line
    w *= 1 - 0.6 * np.clip(nd.uniform_filter((skin(c) & m).astype(float), 11) * 2.2 - 0.5, 0, 1)
    w = 0.9 * (w * (1 - steel) * ~blade)[..., None]
    c = c * (1 - w) + INK * w
    # his outline: the first px inward dark, the next a little; what is thin (a finger, a cord) only a little
    thick = nd.maximum_filter(far, 7)
    for on, k in (((far <= 1) & (thick > 2.5), 0.72), ((far > 1) & (far <= 1.5) & (thick > 4), 0.25), ((far <= 1) & (thick <= 2.5), 0.4)):
        on = on & big
        k = (k * (1 - 0.75 * steel[on]))[:, None]
        c[on] = c[on] * (1 - k) + INK * k
    out = nd.binary_dilation(big) & ~m
    c[out] = INK
    o = np.dstack([c, np.where(m, a[..., 3], 0)])
    o[out, 3] = 255
    return Image.fromarray(o.clip(0, 255).astype("uint8"))

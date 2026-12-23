"""Makes a finely sampled drawing of the Knight pixel art again (the owner: "Still keep him a little pixely"): a hard edge,
an outline of one dark texel, a few clear steps a material and his mail as one calm check that stands still on him.
fine.py calls it for a fighter whose <fighter>_fine.json says "stepped". nearest() is the plainer way for any other fighter."""
import numpy as np
from scipy import ndimage as nd

LUM = np.array([0.299, 0.587, 0.114])
INK = np.array([16, 15, 22], float)
STEEL = np.array([(40, 40, 43), (64, 64, 66), (92, 92, 93), (123, 123, 123), (157, 157, 156), (196, 196, 193)], float)
CLOTH = np.array([(112, 92, 68), (150, 129, 100), (190, 170, 137), (221, 203, 172), (240, 226, 198)], float)
LEATHER = np.array([(48, 34, 29), (78, 56, 44), (104, 77, 58)], float)   # value under 0.42: view/main.gd ALTS "tones" leaves it out of his player colours
CROSS = nd.generate_binary_structure(2, 1)


def mail(a):
    """Where a big drawing (RGBA 0 to 1, colour times alpha) shows mail: dark grey that goes up and down all the time, both ways."""
    ys, xs = np.nonzero(a[..., 3])
    at = np.s_[max(ys.min() - 40, 0):ys.max() + 41, max(xs.min() - 40, 0):xs.max() + 41]
    c = a[at]
    al = c[..., 3] > 0.9
    rgb = np.where(al[..., None], c[..., :3] / np.maximum(c[..., 3:], 1e-6), 0) * 255
    lum = rgb @ LUM
    wave = lum - nd.gaussian_filter(lum, 6)
    near = np.maximum(nd.uniform_filter(al.astype(float), 31), 0.2)
    turns = [nd.uniform_filter((np.abs(np.diff(np.sign(wave), axis=ax, append=0)) > 0).astype(float), 31) / near for ax in (0, 1)]
    light = nd.gaussian_filter(lum * al, 10) / np.maximum(nd.gaussian_filter(al.astype(float), 10), 0.1)
    full = nd.uniform_filter((rgb.max(-1) - rgb.min(-1)) * al, 31) / near
    strong = np.sqrt(np.maximum(nd.uniform_filter(wave * wave * al, 31), 0) / near)
    his = nd.binary_opening(al & (turns[0] > 0.13) & (turns[1] > 0.13) & (light < 95) & (full < 34) & (strong > 9), iterations=9)
    out = np.zeros(a.shape[:2], bool)
    out[at] = nd.binary_dilation(his, iterations=9) & al & (light < 105)
    return out


def stepped(art, left, top, rings):
    """`art` (sample()'s RGBA) in steps; `rings`: how much of each texel is mail, 0 to 255. left, top: its place from the
    ground point, so the check of the mail lies on the same texels in every drawing."""
    a = art.astype(float)
    on = a[..., 3] > 127
    rgb = np.where(on[..., None], a[..., :3], 0)
    w = on.astype(float)
    rgb = np.clip(rgb + 0.3 * (rgb - nd.gaussian_filter(rgb * w[..., None], (1, 1, 0)) / np.maximum(nd.gaussian_filter(w, 1), 0.05)[..., None]), 0, 255)
    lum, warm = rgb @ LUM, rgb[..., 0] - rgb[..., 2]
    ink = lum < np.where(warm > 9, 19, 25)
    cloth = ~ink & (warm > 24) & (lum > 95)
    leather = ~ink & ~cloth & (warm > np.where(lum < 60, 9, 17))
    out = np.full(rgb.shape, INK)
    for his, ramp in ((~ink & ~cloth & ~leather, STEEL), (cloth, CLOTH), (leather, LEATHER)):
        v = nd.gaussian_filter(np.where(his, lum, 0), 0.8) / np.maximum(nd.gaussian_filter(his.astype(float), 0.8), 0.05)
        v = np.where((np.abs(v - lum) < 14) & (ramp is not LEATHER), v, lum)      # shading without speckle, lines as they are
        out[his] = ramp[np.abs(v[his] - (ramp @ LUM)[:, None]).argmin(0)]
    link = (rings > 140) & on & (lum < 130)
    yy, xx = np.indices(on.shape)
    shade = np.where(nd.gaussian_filter(lum * link, 2) / np.maximum(nd.gaussian_filter(link.astype(float), 2), 0.05) > 62, 2, 1)
    out[link] = STEEL[shade - (yy + top + xx + left) % 2][link]
    edge = on & ~nd.binary_erosion(on, CROSS)
    dark = (out == INK).all(-1)
    good = on & ~edge & ~dark
    if good.any():                                             # a second ring of ink inside the outline: the material's darkest step
        second = nd.binary_dilation(edge, CROSS) & on & ~edge & dark
        near = tuple(nd.distance_transform_edt(~good, return_distances=False, return_indices=True))
        out[second] = np.where(cloth[near][..., None], CLOTH[0], np.where(leather[near][..., None], LEATHER[0], STEEL[0]))[second]
    thin = edge & ~nd.binary_dilation(on & ~edge, np.ones((3, 3)))                 # a point with no inside keeps its steel
    out[edge & ~thin] = INK
    out[thin & dark] = STEEL[2]
    key = out @ [1, 256, 65536]
    alike = nd.generic_filter(key, lambda v: (v == v[4]).sum(), 3, mode="constant", cval=-1)
    lone = (alike == 1) & on & ~edge & ~link & (out != INK).any(-1)                # a single stray texel
    ring = np.stack([nd.median_filter(out[..., c], 3) for c in range(3)], -1)
    known = np.concatenate([INK[None], STEEL, CLOTH, LEATHER])
    out[lone] = known[np.abs(ring[lone][:, None] - known).sum(-1).argmin(1)]
    return np.dstack([np.where(on[..., None], out, 0), on * 255]).astype(np.uint8)


def nearest(art, palette):
    """`art` (sample()'s RGBA) with a hard edge, an outline of one dark texel and each texel in the nearest colour of `palette`."""
    on = art[..., 3] > 127
    rgb = art[..., :3].astype(float)
    known = np.concatenate([INK[None], palette])
    out = known[(np.abs(rgb[:, :, None] - known) @ [1, 1.3, 0.9]).argmin(-1)]
    inner = nd.binary_erosion(on, CROSS)
    thin = on & ~inner & ~nd.binary_dilation(inner, np.ones((3, 3)))               # a point with no inside keeps its colour
    out[on & ~inner & ~thin] = INK
    return np.dstack([np.where(on[..., None], out, 0), on * 255]).astype(np.uint8)


def settle(art, soft, before, soft_before, dx, dy):
    """Where the soft drawing is as it was in the drawing before, `art` keeps that one's step (in place): else single texels
    of a part that stands still flip between two steps. dx, dy: how far `before` lies right of and below `art`."""
    y0, x0 = max(dy, 0), max(dx, 0)
    y1, x1 = min(dy + before.shape[0], art.shape[0]), min(dx + before.shape[1], art.shape[1])
    if y1 <= y0 or x1 <= x0:
        return
    now, was = np.s_[y0:y1, x0:x1], np.s_[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
    same = (np.abs(soft[now].astype(int) - soft_before[was]).max(-1) < 14) & (art[now][..., 3] > 0) & (before[was][..., 3] > 0)
    same &= (art[now][..., :3] != INK).any(-1) & (before[was][..., :3] != INK).any(-1)    # the outline and the lines stay as cut
    art[now][same] = before[was][same]


if __name__ == "__main__":                                     # python tools/art/atlas/pixels.py: checks settle()
    a, b = np.full((3, 3, 4), 255, np.uint8), np.full((4, 4, 4), 255, np.uint8)
    a[..., :3], b[..., :3] = STEEL[2], STEEL[3]
    a[2, 2, :3] = INK
    s, t = np.full((3, 3, 4), 107, np.uint8), np.full((4, 4, 4), 108, np.uint8)
    s[1, 1] = 150
    settle(a, s, b, t, 1, 0)
    assert (a[0, 1:, :3] == STEEL[3]).all() and (a[:, 0, :3] == STEEL[2]).all() and (a[1, 1, :3] == STEEL[2]).all() and (a[2, 2, :3] == INK).all()
    print("ok")

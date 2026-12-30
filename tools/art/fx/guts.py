"""What a finishing blow leaves of a body: art/fx/finish/guts.png; it prints the cells (Finisher.GUTS and GoreRush.GUT).

    python tools/art/fx/guts.py

Flesh, muscle, gut, organs, meat on ribs and spine, splinters (the bones are bones.png's own, bloodied), lit from the
upper left in the drawn blood's reds, with a dark rim, a few wet glints and a little yellowish fat. One picture: one draw.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "art", "fx", "finish")
RIM = (20, 1, 4)
RAMP = np.array([[34, 1, 5], [54, 2, 8], [80, 4, 10], [108, 7, 13], [136, 18, 20], [162, 38, 34]])
LIVER = np.array([[28, 3, 5], [42, 6, 8], [60, 10, 11], [78, 15, 14], [98, 25, 20], [122, 42, 32]])
FAT = np.array([[110, 66, 30], [140, 92, 44], [166, 120, 62], [186, 144, 80], [202, 166, 100], [214, 184, 120]])
WET = (208, 146, 128)
INSIDE = [(116, 50, 42), (144, 76, 62), (196, 140, 120)]  # of a gut, dull pinkish brown, and the wet along it
BONE = np.array([[92, 66, 44], [128, 100, 68], [160, 132, 94], [188, 164, 124], [208, 190, 152], [224, 210, 178]])


def soft(rng, shape, r):
    z = nd.gaussian_filter(rng.normal(size=shape), r)
    return z / z.std()


def whole(on):
    n, many = nd.label(on)
    return n == np.bincount(n[n > 0]).argmax() if many else on


def shade(rng, high, on, ramp=RAMP, rough=.4, glints=.03, fat=0.):
    """A height map as wet flesh; what is not `on` stays empty."""
    gy, gx = np.gradient(nd.gaussian_filter(high, .6) + rough * soft(rng, high.shape, 1.0))
    light = gx * .65 + gy * .85
    v = np.clip(2.5 + light * 1.9 + .35 * soft(rng, high.shape, 1.5), 0, 5)
    out = np.zeros((*high.shape, 4), np.uint8)
    out[on, :3], out[on, 3] = ramp[v.round().astype(int)][on], 255
    deep = nd.distance_transform_edt(np.pad(on, 1))[1:-1, 1:-1]
    if fat:
        yellow = on & (deep > 1) & (soft(rng, high.shape, 1.4) > fat)
        out[yellow, :3] = FAT[np.clip(v - .6, 0, 5).round().astype(int)][yellow]
    if glints and (on & (deep > 2)).any():
        lit = on & (deep > 2)
        out[lit & (light > np.quantile(light[lit], 1 - glints)), :3] = WET
    out[on & (deep <= 1), :3] = RIM
    return out


def grid(w, h):
    y, x = np.mgrid[:h, :w]
    return x, y, (x - w / 2 + .5) / (w / 2), (y - h / 2 + .5) / (h / 2)


def lump(rng, w, h, fat=2.0, ragged=.26):
    _, _, u, v = grid(w, h)
    d = 1 - np.hypot(u, v) + ragged * soft(rng, (h, w), max(1.0, min(w, h) / 9))
    on = whole(d > .12)
    return shade(rng, np.sqrt(np.clip(d, 0, 1)) * min(w, h) / 3.4, on, fat=fat)


def strip(rng, w, h):
    """a torn muscle: long fibres, frayed at both ends"""
    x, y, u, v = grid(w, h)
    bend = .3 * np.sin(u * 2.2 + rng.uniform(0, 6))
    fray = rng.uniform(.55, 1.0, h)[:, None] * np.ones(w)
    r = np.sqrt(np.clip(1 - u ** 2, 0, 1)) * .75 + .1
    on = whole((np.abs(v - bend) < r) & (np.abs(u) < fray))
    lines = np.sin((v - bend) * h * 1.5 + .4 * soft(rng, (h, w), 2))
    return shade(rng, np.sqrt(np.clip(1 - ((v - bend) / r) ** 2, 0, 1)) * h / 3 + .5 * lines, on, rough=.15, glints=.04)


def tube(rng, w, h, thick, px, py, ramp=RAMP, fat=0.):
    """a gut along the points px, py: what comes later lies on top"""
    x, y, _, _ = grid(w, h)
    out = np.zeros((h, w, 4), np.uint8)
    lay = np.full((h, w), -99)
    along = np.concatenate([[0], np.cumsum(np.hypot(np.diff(px), np.diff(py)))])
    for k in range(len(px)):
        r = thick * (1 + .16 * np.sin(along[k] * 5.2 / thick))
        d = np.hypot(x - px[k], y - py[k])
        rim = (d < r + .8) & (d >= r - .2) & (lay < k - 6 * thick)  # not over what it has just come from
        out[rim] = (*RIM, 255)
        ball = d < r - .2
        lay[ball] = k
        lit = 2.6 - ((x - px[k]) * .5 + (y - py[k]) * .85) / thick * 2.4 + .75 * np.sin(along[k] * 5.2 / thick)
        out[ball, :3], out[ball, 3] = ramp[np.clip(lit, 0, 5).round().astype(int)][ball], 255
        if k % 9 == 4:
            q = int(round(py[k] - thick * .45)), int(round(px[k] - thick * .3))
            if 0 <= q[0] < h and 0 <= q[1] < w and thick > 2:
                out[q] = (*WET, 255)
    return out


def coil(rng, w, h, thick, bends):
    t = np.linspace(0, 1, 5 * w)
    px = thick + 1 + (w - 2 * thick - 3) * t
    return tube(rng, w, h, thick, px, h / 2 + (h / 2 - thick - 1.5) * np.sin(t * bends * np.pi + rng.uniform(0, 6)) * (.6 + .4 * np.sin(t * 5 + 1)))


def knot(rng, w, h, thick, turns):
    """guts in a heap"""
    t = np.linspace(0, 1, 260)
    a, b = rng.uniform(0, 6, 2)
    px = w / 2 + (w / 2 - thick - 1.5) * np.sin(t * turns * 6.1 + a) * (.55 + .45 * np.cos(t * 9 + b))
    return tube(rng, w, h, thick, px, h / 2 + (h / 2 - thick - 1.5) * np.cos(t * turns * 4.3 + b))


def organ(rng, w, h, cut, ramp, stubs=()):
    """smooth and heavy: `cut` bites a hollow into its lower edge; stubs: [x, y, thick] of torn vessels"""
    _, _, u, v = grid(w, h)
    d = 1 - np.hypot(u, v * 1.05) - cut * np.clip(1 - np.hypot(u * 1.9, (v - 1) * 1.4), 0, 1) + .07 * soft(rng, (h, w), 2.5)
    out = shade(rng, np.sqrt(np.clip(d, 0, 1)) * min(w, h) / 2.4, whole(d > .1), ramp, rough=.1, glints=.05)
    for sx, sy, r in stubs:
        ball = tube(rng, w, h, r, np.linspace(sx, w / 2, 8)[:4], np.linspace(sy, h / 2, 8)[:4])
        out = np.where(ball[..., 3:] > 0, ball, out)
        out[int(sy), int(sx)] = (*RIM, 255)
    return out


def bone(at, w, h, rng, wet=.9):
    """one of bones.png's, its ends and edges bloody"""
    c = np.array(Image.open(os.path.join(HERE, "bones.png")).convert("RGBA"))[at[1]:at[1] + h, at[0]:at[0] + w].copy()
    c[..., 3] = np.where(c[..., 3] > 100, 255, 0)
    on = c[..., 3] > 0
    lum = c[..., :3].mean(-1)
    red = RAMP[np.clip(lum / 55, 0, 5).astype(int)]
    much = np.clip((soft(rng, (h, w), 2.2) - wet + .5) * 1.4, 0, 1)
    c[..., :3] = np.where(on[..., None], c[..., :3] * (1 - much[..., None] * .95) + red * much[..., None] * .95, 0)
    edge = on & (nd.distance_transform_edt(np.pad(on, 1))[1:-1, 1:-1] <= 1)
    c[edge, :3] = (54, 22, 16)  # its own rim is violet
    return c


def over(low, high, x, y):
    part = low[y:y + high.shape[0], x:x + high.shape[1]]
    take = high[:part.shape[0], :part.shape[1]]
    part[take[..., 3] > 0] = take[take[..., 3] > 0]
    return low


def ribs(rng, w, h, many):
    """a torn piece of the chest: ribs standing out of meat"""
    out = np.zeros((h, w, 4), np.uint8)
    x, y, _, _ = grid(w, h)
    for k in range(many):
        cx, r = 5 + k * (w - 10) / many, h * (.86 - .1 * k)
        d = np.hypot(x - cx - r * .15, (y - h) * 1.0) - r
        end = y < h * (.8 - .05 * k)
        on = (np.abs(d) < 1.6) & (x > cx) & end & (x < cx + r * .75)
        out[(np.abs(d) < 2.5) & (x > cx - 1) & end & (x < cx + r * .75 + 1) & (out[..., 3] == 0)] = (*RIM, 255)
        out[on, :3], out[on, 3] = BONE[np.clip(3.4 - d * 1.2, 0, 5).round().astype(int)][on], 255
    return over(out, lump(rng, w - 4, h // 2 + 3, 1.7, .34), 0, h - h // 2 - 3)


def jaw(rng):
    """half a lower jaw with some teeth"""
    w, h = 17, 11
    x, y, _, _ = grid(w, h)
    d = np.abs(np.hypot(x - 15, (y + 3) * 1.25) - 12.5)
    on = (d < 2.4) & (y > 2)
    out = shade(rng, 3 - d, on, BONE, rough=.2, glints=0)
    for k, tx in enumerate([6, 8, 11, 13]):
        out[4 + k // 2:7 + k // 2, tx] = (*BONE[5], 255)
    out[on & (soft(rng, (h, w), 1.4) > .8), :3] = RAMP[3]
    return out


def shell(rng, w, h):
    """a splinter of the skull, bowed, its broken edge pale"""
    _, _, u, v = grid(w, h)
    d = 1 - np.hypot(u * .95, v * 1.05) + .3 * soft(rng, (h, w), 1.6)
    on = whole((d > .15) & (v < .55 + .3 * u))
    out = shade(rng, np.sqrt(np.clip(d, 0, 1)) * 5, on, BONE, rough=.1, glints=0)
    out[on & (soft(rng, (h, w), 1.5) > .9), :3] = RAMP[2]
    return out


def ball(thick, layer):
    """GoreRush stamps a flying gut out of these, layer over layer: its rim, its dark red skin, the paler inside, its wet edge"""
    n = 2 * int(np.ceil(thick)) + 3
    out = np.zeros((n, n, 4), np.uint8)
    y, x = np.mgrid[:n, :n] - n // 2
    d, up = np.hypot(x, y), -(x * .5 + y * .85) / thick
    if layer == 0:
        out[d < thick + .9] = (*RIM, 255)
    elif layer == 1:
        out[d < thick] = (*RAMP[2], 255)
        out[(d < thick) & (up > -.3)] = (*RAMP[3], 255)
    elif layer == 2:
        on = np.hypot(x + .5, y + .7) < thick * .62
        out[on] = (*INSIDE[0], 255)
        out[on & (up > .05)] = (*INSIDE[1], 255)
    else:
        out[(d < thick - .2) & (d >= thick - 1.3) & (up > .72)] = (*INSIDE[2], 255)
    return out


def pieces():
    rng = np.random.default_rng(23)
    spine = bone((225, 0), 34, 34, rng, .5)
    return [  # the big ones first; there is far more of the small
        lump(rng, 27, 20), knot(rng, 29, 21, 3.2, 1.6), ribs(rng, 28, 24, 3), over(np.pad(spine, ((0, 0), (0, 4), (0, 0))), lump(rng, 17, 13, 1.6), 1, 19),
        organ(rng, 27, 17, .7, LIVER), lump(rng, 21, 17, 1.6), coil(rng, 38, 17, 3.2, 2.6), strip(rng, 31, 10),
        organ(rng, 15, 17, 0., RAMP, [(4, 1, 1.9), (9, 1, 1.5)]), organ(rng, 14, 10, 1.1, LIVER), knot(rng, 19, 15, 2.5, 1.2), coil(rng, 27, 13, 2.4, 1.9),
        strip(rng, 24, 9), strip(rng, 19, 7), strip(rng, 13, 6), lump(rng, 16, 12, 1.5), lump(rng, 13, 12), lump(rng, 11, 9), ribs(rng, 17, 15, 2),
        jaw(rng), shell(rng, 14, 11), shell(rng, 9, 8), lump(rng, 9, 8, .3), lump(rng, 8, 7), lump(rng, 7, 5), lump(rng, 6, 6), lump(rng, 5, 4, 9.), lump(rng, 4, 4, 9.),
        coil(rng, 20, 9, 1.7, 1.4),
        bone((92, 0), 34, 36, rng), bone((198, 0), 26, 28, rng), bone((166, 0), 32, 36, rng, .6), bone((261, 0), 28, 28, rng, .5),
        bone((290, 0), 21, 24, rng, .4), bone((312, 0), 19, 22, rng, .5), bone((332, 0), 17, 18, rng, .5), bone((350, 0), 17, 18, rng, .5)]


def trim(c):
    ys, xs = np.nonzero(c[..., 3])
    return c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


if __name__ == "__main__":
    made = [trim(c) for c in pieces()]
    balls = [ball(t, layer) for t in (3.4, 2.6) for layer in range(4)]
    width, x, y, row, cells = 256, 1, 1, 0, []
    sheet = np.zeros((256, width, 4), np.uint8)
    for c in made + balls:
        h, w = c.shape[:2]
        if x + w + 1 > width:
            x, y, row = 1, y + row + 2, 0
        sheet[y:y + h, x:x + w] = c
        cells.append([x, y, w, h])
        x, row = x + w + 2, max(row, h)
    Image.fromarray(sheet[:y + row + 1]).save(os.path.join(HERE, "guts.png"))
    print("GUTS", cells[:len(made)])
    print("GUT", cells[len(made):])

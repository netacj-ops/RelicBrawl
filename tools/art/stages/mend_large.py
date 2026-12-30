"""mend_large.py: the drawn pictures of the large maps where a stage or a trunk does not stand on the layout: it is cut out, set on its place, and
what that uncovers is closed from the same picture. Coordinates are px of the 1376 x 768 drawings. The result is build_maps6.py's W<n>_<id>.png.
Usage: python -B tools/art/stages/mend_large.py <folder with the drawings> <raw folder>
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage, sparse
from scipy.sparse import linalg as splinalg

ROW, COL = np.mgrid[:768, :1376]
DICE = np.random.default_rng(2)


def shape(*outlines):
    im = Image.new("1", (1376, 768))
    for o in outlines:
        ImageDraw.Draw(im).polygon(o, fill=1)
    return np.asarray(im)


def box(x0, x1, y0, y1):
    return (COL >= x0) & (COL < x1) & (ROW >= y0) & (ROW < y1)


def misty(a, hole, shut=None):
    """Mist or dark over the hole: as even as a skin stretched from its rim, with a fine grain; nothing is taken from `shut` (the deck under it)."""
    y, x = np.where(hole)
    at = slice(y.min() - 6, y.max() + 7), slice(x.min() - 6, x.max() + 7)
    h, p = hole[at], a[at].astype(float)
    free = np.ones_like(h, float) if shut is None else (~shut[at]).astype(float)
    known = ((free > 0) & ~h)[..., None] * 1.0
    rim = ndimage.uniform_filter(p * known, (5, 5, 1)) / np.maximum(ndimage.uniform_filter(known, (5, 5, 1)), 1e-6)  # its rim without the drawing's grain
    p = rim.copy()
    # each px of the hole is the mean of its free neighbours: one sparse system
    n = np.full(h.shape, -1)
    n[h] = np.arange(h.sum())
    y, x = np.where(h)
    rows, cols, values, right, count = [], [], [], np.zeros((len(y), 3)), np.zeros(len(y))
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        to = n[y + dy, x + dx]
        inside, beside = to >= 0, (to < 0) & (free[y + dy, x + dx] > 0)
        rows.append(np.where(inside)[0]), cols.append(to[inside])
        right[beside] += rim[y + dy, x + dx][beside]
        count += inside | beside
    rows, cols = np.concatenate(rows), np.concatenate(cols)
    system = sparse.csc_matrix((np.full(len(rows), -1.0), (rows, cols)), (len(y), len(y))) + sparse.diags(count)
    solve = splinalg.factorized(system.tocsc())
    p[h] = np.stack([solve(right[:, c]) for c in range(3)], axis=1)
    grain = DICE.uniform(-3, 3, ((h.shape[0] + 1) // 2, (h.shape[1] + 1) // 2)).repeat(2, 0).repeat(2, 1)[:h.shape[0], :h.shape[1], None]
    a[at] = np.where(h[..., None], np.clip(p + grain, 0, 255), a[at])


def closed(a, hole, slope=6):
    """Each px of the hole takes the nearest clean one's colour, sooner one beside it than one over it: snow, bricks and turf lie in rows."""
    near = ndimage.distance_transform_edt(hole, sampling=(slope, 1), return_distances=False, return_indices=True)
    a[hole] = a[near[0][hole], near[1][hole]]


def put(a, was, piece, aside, lift=0, longer=None):
    """`piece` of the old picture set `aside` px to the right and `lift` up; `longer` = (first, foot): its rows between them are stretched,
    so that its foot stays on the ground."""
    if longer:
        first, foot = longer
        for y in range(first - lift, foot):
            s = round(foot - 1 - (foot - 1 - y) * (foot - 1 - first) / (foot - 1 - first + lift))
            x = np.where(piece[s])[0]
            a[y, x + aside] = was[s, x]
        piece = piece & (ROW < first)
    y, x = np.where(piece)
    a[y - lift, x + aside] = was[y, x]


def hohenwerfen(a):
    """No battlements and no stairs behind and beside the timber stage; it stands 13 world px higher, in the middle."""
    was = a.copy()
    p = was.astype(int)
    red, lum = p[..., 0] - p[..., 1], p.mean(axis=2)
    timber = box(534, 860, 474, 506) & ((red > 6) | (lum < 45)) | box(534, 860, 506, 540) & ((p[..., 0] > p[..., 2]) | (lum < 70))
    timber = ndimage.binary_opening(ndimage.binary_closing(timber & (lum < 125), np.ones((5, 3))), np.ones((3, 3)))
    top = shape([(566, 441), (829, 441), (866, 469), (866, 486), (530, 486), (530, 469)])
    snow = box(322, 1056, 506, 545)
    misty(a, box(322, 1056, 438, 506), shut=ROW >= 506)
    hole = snow & (ROW < 541) & (box(330, 1050, 506, 541) & ((red > 6) & (lum < 160) | (lum < 118)))
    closed(a, ndimage.binary_dilation(hole, iterations=4) & snow & (ROW < 541))
    put(a, was, timber & (ROW >= 487) | top, -9, 27, (487, 538))
    return a


def malbork(a):
    """Both timber stages narrower by what stands between two posts, 13 world px higher and clear of the ledges; the fire's light goes on along
    the deck to about two thirds of it."""
    was = a.copy()
    left = shape([(294, 492), (525, 492), (522, 508), (498, 513), (497, 527), (266, 527), (261, 511)]) | box(500, 519, 505, 566)
    left |= box(274, 295, 527, 579) | box(476, 498, 527, 579) | box(309, 329, 527, 566) | box(395, 415, 527, 566)
    old = left | box(363, 385, 527, 579)
    right = shape([(857, 492), (1097, 492), (1123, 511), (1119, 527), (890, 527), (888, 513), (859, 507)]) | box(865, 886, 505, 562)
    right |= box(893, 915, 527, 579) | box(1091, 1112, 527, 579) | box(1057, 1077, 527, 565)
    old |= right | box(1000, 1022, 527, 579) | box(969, 990, 527, 565)
    old = ndimage.binary_dilation(old, iterations=2)
    deck = ROW >= 557
    misty(a, old & ~deck, shut=deck)
    closed(a, old & deck & (ROW < 581))
    top = shape([(284, 556), (1104, 556), (1124, 580), (264, 580)]).astype(float)
    # no longer under a stage: as bright as the free bricks, in steps so that no smooth ramp shows
    bright = 1 + 1.3 * np.clip((322 - COL) / 24, 0, 1) + 0.5 * np.clip((COL - 1068) / 24, 0, 1)
    p = a * (1 + (bright - 1) * top)[..., None]
    fire = np.clip((880 - COL) / 200, 0, 1) * top
    lum = p.mean(axis=2, keepdims=True)
    fire = np.round(fire * 12)[..., None] / 12 * 0.85
    p = p * (1 - fire) + lum * np.array((218, 116, 56)) / 130 * fire
    a[:] = np.clip(p, 0, 255)
    front = box(274, 295, 0, 768) | box(476, 498, 0, 768) | box(893, 915, 0, 768) | box(1091, 1112, 0, 768)
    for piece, cut, width, aside in ((left, 340, 48, 34), (right, 966, 56, 17)):
        for part, foot in ((piece & ~front, 566), (piece & (front | (ROW < 527)), 579)):  # the far posts stand farther up
            put(a, was, part & (COL < cut), aside, 27, (527, foot))
            put(a, was, part & (COL >= cut + width), aside - width, 27, (527, foot))
    return a


def grove(a):
    """The trunk cut to 140 world px and set 21 in from its old place, a little higher, its two boulders with it."""
    was = a.copy()
    p = was.astype(int)
    r, g, b = p[..., 0], p[..., 1], p[..., 2]
    trunk = box(252, 645, 487, 532) & ((np.maximum(r, g) - b > 24) | (p.mean(axis=2) < 46) | (r >= g)) | box(262, 632, 495, 528)
    trunk = ndimage.binary_opening(ndimage.binary_fill_holes(ndimage.binary_closing(trunk, iterations=2)), np.ones((3, 3)))
    twigs = shape([(338, 464), (346, 464), (384, 494), (350, 494)], [(434, 528), (458, 528), (434, 552), (427, 552)])
    one = shape([(283, 527), (364, 527), (375, 550), (381, 568), (376, 579), (362, 590), (330, 592), (285, 591), (271, 578), (270, 560), (282, 547)])
    two = shape([(540, 527), (596, 527), (611, 550), (617, 570), (611, 585), (590, 591), (545, 591), (528, 578), (533, 550)])
    old = ndimage.binary_dilation(trunk | twigs | one | two, iterations=2)
    turf = shape([(243, 592), (270, 572), (380, 563), (528, 558), (620, 556), (620, 600), (243, 600)])
    misty(a, old & ~turf, shut=turf)
    closed(a, old & turf)
    for piece, aside in ((one, 36), (two, -23)):
        put(a, was, piece & (ROW < 592), aside, 12, (529, 592))
    put(a, was, trunk & (COL < 302), 53, 10)
    ragged = 401 + np.round(4 * np.sin(np.arange(768) * 1.9)).astype(int)[:, None]  # no straight cut through the bark
    put(a, was, trunk & (COL >= ragged), -49, 10)
    put(a, was, trunk & (COL < 315) & (COL >= 302) & (COL + 53 < ragged - 49), 53, 10)
    return a


MENDS = {"hohenwerfen": ("H2_hohenwerfen_b", hohenwerfen), "malbork": ("H3_malbork_c", malbork), "grove": ("H4_grove_b", grove)}

if __name__ == "__main__":
    import build_maps6 as b
    for sid, (name, mend) in MENDS.items():
        made = mend(np.asarray(Image.open(Path(sys.argv[1]) / (name + ".png")).convert("RGB")).copy())
        Image.fromarray(made).save(b.path(sys.argv[2], "W", sid))

"""The newer fighters' drawings made as bold and clear as the older ones', after edge.py: a firmer dark outline drawn inward,
dark lines where two parts of him meet, his small patterns (scales, lamellae, mail) calmer, and the colours between lighter.

  python -B tools/art/outline/clear.py <fighter> <drawing.png> [<more.png> ...] [--to <folder>]

One drawing or many, each written over itself, or into the folder. A drawing without its edge gets that first (2 px larger on
every side); one that has been through here already is left as it is. The alpha stays px by px: 254 and 253 mark his cloth.
How much lighter is one number per fighter, never measured on the single drawing: else he would flicker as he moves."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from edge import INK, LUM, ROUND, SCRAP, edge, has_edge, pieces, skin  # noqa: E402

# how much lighter, how much fuller his colours, how much of his small patterns goes; (1, 1, 0): the outline alone, he stays as drawn
LOOK = {"ronin": (1.3, 1.3, 0.15), "han_vanguard": (1.37, 1.15, 0.6), "immortal": (1, 1, 0), "legionary": (1.27, 1.1, 0.45), "impi": (1.25, 1.1, 0.3)}


def is_clear(im: Image.Image) -> bool:
    """Whether clear() has been over it: where he is thick, the second px of his outline is ink too."""
    a = np.pad(np.asarray(im.convert("RGBA")).astype(float), ((1, 1), (1, 1), (0, 0)))
    m = a[..., 3] > 127
    far = nd.distance_transform_edt(m)
    on = pieces(m, SCRAP) & (far > 1.5) & (far <= 2.3) & (nd.maximum_filter(far, 13) > 7.5)
    return bool(on.any()) and (a[on][:, :3] == INK).all(1).mean() > 0.4


def steps(c, m, blade):
    """The lines where two calm areas of different colour meet, 1 px, on the darker side: an arm before the body, a belt, a leg."""
    q = np.sqrt(np.dstack([nd.median_filter(np.where(m, c[..., i], c[m][:, i].mean()), 5) for i in range(3)]).clip(0, 255) * 255)
    gy, gx = (np.stack([nd.sobel(q[..., i], k) / 8 for i in range(3)]) for k in (0, 1))
    most = (gx**2 + gy**2).argmax(0)[None]
    gx, gy = np.take_along_axis(gx, most, 0)[0], np.take_along_axis(gy, most, 0)[0]
    g = np.hypot(gx, gy)
    b, a = gx / np.maximum(g, 1e-6), gy / np.maximum(g, 1e-6)
    y, x = np.indices(m.shape)
    at = [nd.map_coordinates(g, [y + a * s, x + b * s], order=1, mode="nearest") for s in (1, -1)]
    lab, n = nd.label((g >= at[0]) & (g >= at[1]) & (g > 5.5) & nd.binary_erosion(m, iterations=3), ROUND)
    keep = (np.bincount(lab.ravel(), minlength=n + 1) >= 11) & (np.asarray(nd.maximum(g, lab, np.arange(n + 1))) > 11)
    keep[0] = False
    t = keep[lab].astype(float)
    t *= np.clip(1.6 - nd.uniform_filter(t, 15) * 5, 0, 1)
    v, w = c @ LUM, np.zeros(m.shape)
    for i, j in zip(*np.nonzero(t)):
        near = [p for p in ((i, j), (round(i + a[i, j]), round(j + b[i, j])), (round(i - a[i, j]), round(j - b[i, j]))) if not blade[p]]
        if near:
            p = min(near, key=lambda p: v[p])
            w[p] = max(w[p], t[i, j])
    return w


def dots(c, m, far):
    """Dark px that stand alone or nearly: no line, a speck."""
    v = np.where(m, c @ LUM, 0)
    dark = m & (v < nd.median_filter(v, 5) - 14)
    lab, _ = nd.label(dark, ROUND)
    return dark & (np.bincount(lab.ravel())[lab] < 6) & (far > 3.2)


def clear(im: Image.Image, who: str) -> Image.Image:
    light, full, calm = LOOK[who]
    im = im.convert("RGBA")
    if is_clear(im):
        return im
    if not has_edge(im):
        im = edge(im)
    a = np.pad(np.asarray(im).astype(float), ((2, 2), (2, 2), (0, 0)))
    m, c = a[..., 3] > 127, a[..., :3].copy()
    if not m.any():
        return im
    v, far, big = c @ LUM, nd.distance_transform_edt(m), pieces(m, SCRAP)
    thick = nd.maximum_filter(far, 13)
    # a blade: bright grey, many times longer than wide, as edge.py finds it
    lab, n = nd.label(m & (np.ptp(c, axis=2) < 26) & (v > 75), ROUND)
    ids = np.arange(n + 1)
    wide = np.maximum(nd.maximum(nd.distance_transform_edt(lab > 0), lab, ids), 1)
    size = nd.sum(lab > 0, lab, ids)
    long = (size > 14 * (wide * wide + 1)) | (size > 6 * (wide * wide + 1)) & (size > 150) & (nd.mean(far, lab, ids) < 5)  # or a short broad one, free of his body
    long &= wide < 9
    long[0] = False
    blade = nd.binary_closing(nd.binary_opening(long[lab], iterations=2), ROUND, iterations=3) & m
    by_blade = nd.binary_dilation(blade, ROUND, iterations=2)
    face = np.clip(nd.uniform_filter((skin(c) & m).astype(float), 9) * 2.2 - 0.5, 0, 1)
    plain = LOOK[who] == (1, 1, 0)
    parts = np.zeros(m.shape) if plain else steps(c, m, blade) * (1 - 0.55 * face)

    # his small patterns: where many thin dark gaps lie close together they fill up toward what is round them
    inner = m & (far > 2) & ~by_blade
    q = np.where(m, v, 0)
    gap = nd.grey_closing(q, size=(5, 5)) - q
    close = np.clip(nd.uniform_filter((gap > 12) * inner.astype(float), 15) / np.maximum(nd.uniform_filter(inner.astype(float), 15), 0.2) * 4 - 0.5, 0, 1)
    near = np.stack([np.where(np.roll(inner, (i, j), (0, 1)), np.roll(v, (i, j), (0, 1)), 0) for i in range(-2, 3) for j in range(-2, 3)])
    pick = np.argsort(near, 0)[-7][None]  # the colour of a lighter px beside it, not the lightest: sharp, and no new colour
    beside = np.stack([np.take_along_axis(np.stack([np.roll(c[..., n], (i, j), (0, 1)) for i in range(-2, 3) for j in range(-2, 3)]), pick, 0)[0] for n in range(3)], -1)
    k = calm * close * inner * (1 - face) * (1 - np.clip(parts * 2, 0, 1)) * np.clip((gap - 6) / 14, 0, 1) * (np.take_along_axis(near, pick, 0)[0] > v)
    c = c * (1 - k[..., None]) + beside * k[..., None]

    # the middle tones and the lights up, near black stays; less on skin, none on the blade, pale things keep their drawing
    v = c @ LUM
    up = np.clip((v - 22) / 26, 0, 1) * np.clip((215 - v) / 110, 0, 1) * ~by_blade * (1 - 0.6 * face)
    grey = np.clip(1 - (np.ptp(c, axis=2) / np.maximum(v, 20) - 0.12) / 0.15, 0, 1)  # steel: its grey stays grey, its glints do not glare
    up *= 1 - 0.35 * grey * np.clip((v - 60) / 50, 0, 1)
    c = v[..., None] + (c - v[..., None]) * (1 + (full - 1) * up * (1 - grey))[..., None]
    c *= (1 + (light - 1) * up)[..., None]

    k = np.maximum(0.8 * parts, 0.3 * nd.maximum_filter(parts, footprint=nd.generate_binary_structure(2, 1)) * (far > 2) * ~blade)[..., None]
    c = c * (1 - k) + INK * k
    for _ in range(0 if plain else 2):  # a dark speck that was none in the drawing: as what is round it
        speck = dots(c, m, far) & (~dots(a[..., :3], m, far) | (calm * close > 0.15))
        c[speck] = np.dstack([nd.median_filter(c[..., i], 3) for i in range(3)])[speck]
    # his outline: its first px is ink already; two more and most of a third, but hardly on a blade, a spear, a finger, a face
    for least, most, k in ((1, 1.5, 1), (1.5, 2.5, 1), (2.5, 3.2, 0.5)):
        k = k * np.where(thick > 5.5, 1, np.where(thick > 3.8, 0.55, 0)) * np.where(by_blade, 0.35, 1) * (1 - (0.35 if most < 3 else 0.8) * face)
        k = (k * ((far > least) & (far <= most) & big))[..., None]
        c = c * (1 - k) + INK * k
    return Image.fromarray(np.dstack([c, a[..., 3]])[2:-2, 2:-2].clip(0, 255).round().astype("uint8"))


if __name__ == "__main__":
    args = sys.argv[1:]
    to = Path(args.pop(args.index("--to") + 1)) if "--to" in args else None
    who, *files = [x for x in args if x != "--to"]
    for f in map(Path, files):
        done = clear(Image.open(f), who)
        assert is_clear(done) or max(done.size) < 40, f"{f}: his outline did not take"
        done.save((to or f.parent) / f.name, optimize=True)

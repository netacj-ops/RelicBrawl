"""Marks a fighter's cloth in his own sheets, for his other colours (view/main.gd ALTS, art/shaders/fighter_light.gdshader).
python tools/art/atlas/cloth.py <fighter> [<fighter> ...]    after every cut or repack of his sheets; twice does no harm.
python tools/art/atlas/cloth.py --check <fighter> ...        says whether his sheets carry the marks this would set.
A cloth px has alpha 254 where the others have 255: no second picture to load, and as drawn nobody sees it. Colour
alone cannot tell a brown robe from a brown arm, so each drawing is looked at for itself: `seed` is what is surely
cloth and lies in a patch `thick` px across, from there the mark spreads `grow` px over `body`, what may be cloth.
`skin` is the same for what must stay. `piece`: what dark lines close in goes whole or not at all.
A new fighter: measure his cloth, skin and leather (hue in degrees, fullness, brightness), write his line in WORN, look
at all his drawings, then "cloth" and three colours in ALTS."""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[3]
MARK = 254
BLOCK = np.ones((3, 3))
# hue from, to, fullness from, to, brightness from, to
WORN = {
    "gladiator": dict(seed=(5, 24, .4, .68, .27, .46), body=(0, 24, .38, .75, .22, .47), thick=4, grow=6, least=95, rim=(24, 38, .6, .75, .5, .9, 22)),  # his shield's face
    "knight": dict(seed=(18, 60, .105, .5, .42, 1.01), body=(10, 60, .105, .55, .40, 1.01), thick=3, grow=5, least=6),  # his surcoat
    "chief": dict(seed=(18, 42, .40, .75, .19, .82), body=(4, 50, .36, .95, .12, .80), skin=(-10, 20.5, .50, .95, .52, .9), skin_body=(-10, 21, .5, .95, .3, .9),
                  skin_least=12, skin_grow=12, thick=6, grow=14, least=40, close=2, piece=.17, piece_hue=19.5, pale=(.48, .6), stick_hue=40,
                  far=(-18, 24, .27, .50, .19, .41, 8), belt=(20, .50, .33)),  # his buckskin
    "huscarl": dict(cape=True, thick=4, grow=14, least=130, close=1, piece=.105),  # his cloak, near black: by which of red, green and blue leads
    "monk": dict(seed=(9, 42, .555, .80, .20, .75), body=(-20, 44, .46, .95, .09, .80), skin=(5, 25, .35, .57, .56, .9), skin_body=(-5, 21.5, .35, .61, .3, .9),
                 skin_least=25, skin_grow=25, thick=3, grow=16, least=25, close=1, piece=.14, piece_hue=14, stick_hue=19, full=.518),  # his robe
}


def hsv(rgb):
    top, low = rgb.max(-1), rgb.min(-1)
    span = np.maximum(top - low, .001)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(r == top, (g - b) / span, np.where(g == top, 2 + (b - r) / span, 4 + (r - g) / span)) * 60
    return (hue + 180) % 360 - 180, (top - low) / np.maximum(top, 1e-6), top


def within(h, s, v, box):
    return (h > box[0]) & (h < box[1]) & (s > box[2]) & (s < box[3]) & (v > box[4]) & (v < box[5])


def disc(across):
    r = (across - 1) / 2
    y, x = np.ogrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r + .5


def at_least(m, px):
    lab, _ = nd.label(m, BLOCK)
    size = np.bincount(lab.ravel())
    size[0] = 0
    return (size >= px)[lab]


def cloth(drawing, w):
    """The mask of one drawing's cloth."""
    solid = drawing[..., 3] > 250
    rgb = drawing[..., :3] / 255.
    if solid.sum() < 200 or np.median((rgb[..., 2] - rgb[..., 0])[solid]) > .08:  # a spirit, a bird, a wind: pale blue, no cloth
        return np.zeros(solid.shape, bool)
    h, s, v = hsv(rgb)
    if "cape" in w:
        lit = solid & (v > .125)
        n = np.maximum(nd.uniform_filter(lit.astype(float), 5), 1e-6)
        r, g, b = [nd.uniform_filter(np.where(lit, rgb[..., i], 0), 5) / n for i in range(3)]
        mean, square = [nd.uniform_filter(np.where(lit, a, 0), 5) / n for a in (v, v * v)]
        hood = (mean < .24) & (square - mean ** 2 < .065 ** 2) & (g - b > -.031) & (g - r > -.009) & (g - r < .0045)  # bluer; his mail is as blue, but lighter and rough
        body = solid & (v > .09) & (v < .32) & (g - r > -.0165) & ((g - b > -.010) | hood)
        seed = body & (g - r > -.015) & (g - b > .004) & (v > .12)
        seed |= nd.binary_opening(body & (v < .2) & (g - r > -.009) & (g - b > -.008), disc(7))  # its dark inside
        seed |= nd.binary_opening(body & hood & (mean > .15), disc(9))
    else:
        if "full" in w:  # some drawings came out fuller of colour than the others: measured on his skin
            skin = solid & (h > 5) & (h < 26) & (s > .35) & (v > .62)
            if skin.sum() > 60:
                s = s - np.clip(np.median(s[skin]) - w["full"], -.03, .09)
        seed = within(h, s, v, w["seed"]) & solid
        body = (within(h, s, v, w["body"]) | seed) & solid
        if "pale" in w:  # the feathers of his bonnet
            pale = (s < w["pale"][0]) & (v > w["pale"][1])
            body &= ~pale
            seed &= ~pale
        if "belt" in w:  # redder than his buckskin, in a pattern of both
            around = [nd.median_filter(np.where(solid, ch, 0), 7) for ch in (h, s, v)]
            belt = (around[0] < w["belt"][0]) & (around[1] > w["belt"][1]) & (around[2] > w["belt"][2])
            body &= ~belt
            seed &= ~belt
    if "skin" in w:
        skin = at_least(within(h, s, v, w["skin"]) & solid, w["skin_least"])
        skin = nd.binary_dilation(skin, iterations=w["skin_grow"], mask=(within(h, s, v, w["skin_body"]) & solid) | skin)
        body &= ~skin
        seed &= ~skin
    if "close" in w:
        seed = nd.binary_closing(seed, BLOCK, iterations=w["close"]) & solid & (v > .14 if "cape" not in w else v > .1)
    seed = nd.binary_opening(seed, disc(w["thick"]))
    if "far" in w:  # the leg and the coat's tail on his far side, drawn in dark
        dark = nd.binary_closing(within(h, s, v, w["far"]) & solid, BLOCK) & solid
        dark = nd.binary_dilation(nd.binary_opening(dark, disc(w["far"][6])), iterations=5, mask=dark)
        seed |= dark
        body |= dark
    m = nd.binary_dilation(seed, iterations=w["grow"], mask=body)
    may = body
    if "piece" in w:
        may = body | (solid & (v > .1) & (nd.uniform_filter(m.astype(float), 5) > .6))  # a speck of its own shading
    m |= nd.binary_closing(m, BLOCK) & may
    if "piece" in w:
        lab, n = nd.label(solid & (v > w["piece"]) & body)
        share = np.bincount(lab.ravel(), m.ravel(), n + 1) / np.maximum(np.bincount(lab.ravel(), minlength=n + 1), 1)
        share[0] = 0
        if "piece_hue" in w and n:  # his belt and the axes' wood are redder than his buckskin
            each = np.arange(1, n + 1)
            share[1:][(nd.median(h, lab, each) < w["piece_hue"]) & (nd.median(v, lab, each) > .33)] = 0
        if "far" in w:
            share[lab[dark]] = 1
            share[0] = 0
        m = (m & ~((lab > 0) & (share[lab] < .35))) | ((share[lab] >= .4) & body)
        m |= nd.binary_closing(m, BLOCK) & may
    if "cape" in w:  # a dark fold the cloth closes in all round
        lab, n = nd.label(solid & ~m & (v > .1) & (v < .32) & (g - r > -.022) & (g - b > -.027))
        if n:
            ring = nd.grey_dilation(lab, footprint=BLOCK) * (lab == 0) * (solid & (v > .1))
            share = np.bincount(ring.ravel(), m.ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
            share[0] = 0
            m |= (share[lab] > .6) & (np.bincount(lab.ravel(), minlength=n + 1)[lab] < 500)
        m &= ~((nd.uniform_filter((solid & (v > .33) & (s < .25)).astype(float), 7) > .14) & (g - b < .004))  # his mail in the cloak's shade
        m &= ~((mean > .165) & (g - r < -.007) & (g - b < .001))  # shaded, it leans to purple
    if "stick_hue" in w:
        m &= ~sticks(m, h, w["stick_hue"])
    if "pale" in w:  # between the feathers
        lab, n = nd.label(m, BLOCK)
        ring = nd.grey_dilation(lab, size=(5, 5)) * (lab == 0) * solid
        share = np.bincount(ring.ravel(), pale.ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
        share[0] = 0
        m &= (share[lab] < .35) & (nd.uniform_filter(pale.astype(float), 9) < .25)  # nor among the bones on his chest
    if "rim" in w:  # a sliver of the shield counts beside its bronze rim; his belt has none
        lab, n = nd.label(m, BLOCK)
        ring = nd.grey_dilation(lab, size=(5, 5)) * (lab == 0) * solid
        share = np.bincount(ring.ravel(), (within(h, s, v, w["rim"]) & solid).ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
        share[0] = 0
        return at_least(m, w["least"]) | at_least(m & (share[lab] > .3), w["rim"][6])
    return at_least(m, w["least"])


def sticks(m, h, hue):
    """What is long, straight, thin and of a wood's colour: an axe's handle, a staff."""
    lab, n = nd.label(m, BLOCK)
    out = np.zeros(n + 1, bool)
    for i, at in enumerate(nd.find_objects(lab), 1):
        ys, xs = np.nonzero(lab[at] == i)
        if len(ys) > 40:
            thin, long = np.sqrt(np.maximum(np.linalg.eigvalsh(np.cov(ys, xs)), 0))
            out[i] = thin < 2.4 and long > max(4.5, 2.2 * thin) and np.median(h[at][ys, xs]) < hue
    return out[lab]


def drawings(fighter):
    """file -> the rects of the drawings on it"""
    home = ROOT / "art/frames" / fighter
    man = json.loads((home / (fighter + ".json")).read_text(encoding="utf-8"))
    out = {}
    for e in man["anims"].values():
        if e.get("rects"):
            for r in e["rects"]:
                out.setdefault(home / man["sheets"][r[0]], set()).add(tuple(r[1:5]))
        elif "png" in e:
            w, h = man["cell"]
            out.setdefault(home / e["png"], set()).update((k % man["cols"] * w, k // man["cols"] * h, w, h) for k in range(e["frames"]))
    glass = ROOT / "art/fx/ko_glass" / (fighter + ".png")
    if glass.exists():
        out[glass] = {(0, 0) + Image.open(glass).size}
    return out


def mark(fighter, check=False):
    stale = 0
    for file, rects in sorted(drawings(fighter).items()):
        im = Image.open(file)
        assert im.mode == "RGBA", file
        a = np.array(im)
        was = a.copy()
        a[..., 3][a[..., 3] == MARK] = 255
        for x, y, w, h in sorted(rects):
            cell = a[y:y + h, x:x + w]
            on = cloth(cell, WORN[fighter])
            cell[..., 3][on] = MARK
        if (a != was).any():
            stale += 1
            if not check:
                Image.fromarray(a).save(file, optimize=True)
    print(fighter, "%d of %d files %s" % (stale, len(drawings(fighter)), "are out of date" if check else "marked"), flush=True)
    return stale


if __name__ == "__main__":
    names = [n for n in sys.argv[1:] if n != "--check"]
    assert names and all(n in WORN for n in names), "which fighter? " + ", ".join(WORN)
    sys.exit(int(sum(mark(n, "--check" in sys.argv) for n in names) > 0 and "--check" in sys.argv))

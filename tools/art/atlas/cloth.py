"""Marks a fighter's cloth in his own sheets, for his other colours (view/main.gd ALTS, art/shaders/fighter_light.gdshader).
python tools/art/atlas/cloth.py <fighter> [<fighter> ...]    after every cut or repack of his sheets; twice does no harm.
python tools/art/atlas/cloth.py --check <fighter> ...        says whether his sheets carry the marks this would set.
A cloth px has alpha 254 where the others have 255: no second picture to load, and as drawn nobody sees it. Colour
alone cannot tell a brown robe from a brown arm, so each drawing is looked at for itself: `seed` is what is surely
cloth and lies in a patch `thick` px across, from there the mark spreads `grow` px over `body`, what may be cloth.
`skin` is the same for what must stay. `piece`: what dark lines close in goes whole or not at all.
`learnt`: where no such rule holds, a small network taught on some 60 of his drawings, coloured in by hand, says it px by px
from what lies around each (near()); it was taught turned to all four sides, for his rolls.
`gold`: his second cloth or trim in the same way, alpha 253, the second colour of a line in ALTS.
A new fighter: measure his cloth, skin and leather (hue in degrees, fullness, brightness), write his line in WORN, look
at all his drawings, then what colour it is in its lit folds ("base") and seven dyes in ALTS."""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import ConvexHull

ROOT = Path(__file__).resolve().parents[3]
MARK = 254
GOLD = 253
BLOCK = np.ones((3, 3))
# hue from, to, fullness from, to, brightness from, to
WORN = {
    "gladiator": dict(seed=(5, 24, .4, .68, .27, .46), body=(0, 24, .38, .75, .22, .47), thick=4, grow=6, least=95, rim=(24, 38, .6, .75, .5, .9, 22)),  # his shield's face
    "knight": dict(seed=(18, 60, .105, .5, .42, 1.01), body=(10, 60, .105, .55, .40, 1.01), thick=3, grow=5, least=6, stray=(70, .32)),  # his surcoat; the brown cross-guard of his sword is none
    "chief": dict(learnt="chief_cloth.npz"),  # his vest, flaps and leggings; his boots are the same buckskin, so no rule of colour parts them
    "huscarl": dict(learnt="huscarl_cloth.npz", may=(-181, 181, -1, .62, .055, .34)),  # his cloak, near black
    "shinobi": dict(learnt="shinobi_cloth.npz", may=(-181, 181, -1, .75, .045, .34), trim=True,  # his suit
                    gold=dict(learnt="shinobi_gold.npz", may=(-181, 181, -1, .36, .27, 1.01), least=6)),
    "medjay": dict(learnt="medjay_kilt.npz", may=(-181, 181, -1, .66, .075, .47), glass=2, kept=True,  # his kilt; second colour: the red cloth before it. Found on his drawings before they were brightened, so on his finished sheets the marks are kept and the red one only filled out (panel())
                   gold=dict(learnt="medjay_panel.npz", may=(-30, 24, .45, 1.01, .16, .85), least=12)),
    "jaguar": dict(quilt=True,  # his quilted cotton (quilt()); second colour: nothing else on him is green or blue: belt, its cloth, feathers
                   gold=dict(seed=(74, 160, .2, 1.01, .16, 1.01), body=(66, 166, .12, 1.01, .07, 1.01), thick=1, grow=3, least=4),
                   blue=dict(seed=(166, 222, .38, 1.01, .28, 1.01), body=(158, 232, .22, 1.01, .14, 1.01), thick=1, grow=3, least=5)),
    "celtic_champion": dict(seed=(70, 165, .2, 1.01, .13, 1.01), body=(56, 248, .12, 1.01, .05, .3), thick=1.5, grow=12, least=40, whole=True),  # his cloak
    # shortcut: his waistcoat and head scarf only, his coat has the colour of his boots and beard; teach it (`learnt`) once all of him is drawn
    "pirate": dict(seed=(-24, 9, .4, 1.01, .12, .5), body=(-30, 12, .34, 1.01, .08, .55), thick=1, grow=3, least=15, apart=80,
                   skin=(4, 35, .25, .9, .5, 1.01), skin_least=8, skin_grow=4, skin_body=(-30, 40, .25, 1.01, .12, 1.01)),
    "ronin": dict(seed=(-30, 8, .36, 1.01, .13, .62), body=(-34, 10, .32, 1.01, .09, .66), thick=1, grow=3, least=6,  # his sash and the cords of his armour
                  gold=dict(hakama=True)),  # his hakama
    "han_vanguard": dict(seed=(-32, 8, .42, 1.01, .13, .8), body=(-40, 10, .36, 1.01, .08, .85), thick=1, grow=4, least=30, boots=200),  # his trousers, sleeves, scarf, plume and tassel; less than that is a cord of his armour, an eye, a glint on a boot
    "legionary": dict(seed=(-14, 9, .55, 1.01, .16, .6), body=(-32, 12, .35, 1.01, .1, .66), thick=1, grow=8, least=30, board=True, folds=(-40, 19, .35, 1.01, .1, .45)),  # his cloak, tunic and crest; his shield is as red (board())
    "immortal": dict(seed=(74, 170, .2, 1.01, .11, .6), body=(56, 204, .12, 1.01, .05, .65), thick=1, grow=8, least=12, hem=17),  # his coat and the green in his turban; his cloak is olive and stays
    "impi": dict(zulu=0, gold=dict(zulu=1)),  # the brown of his shield's hide; his headband, loincloth and tufts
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
    if box[1] > 181:  # blue: hue goes on past 180
        h = h % 360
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
    if "learnt" in w:
        return learnt(solid, rgb, h, s, v, w)
    if "quilt" in w:
        return quilt(drawing, solid, h, s, v)
    if "zulu" in w:
        return zulu(drawing, solid, h, s, v)[w["zulu"]]
    if "hakama" in w:
        return hakama(drawing, solid, rgb, h, s, v)
    if "full" in w:  # some drawings came out fuller of colour than the others: measured on his skin
        skin = solid & (h > 5) & (h < 26) & (s > .35) & (v > .62)
        if skin.sum() > 60:
            s = s - np.clip(np.median(s[skin]) - w["full"], -.03, .09)
    seed = within(h, s, v, w["seed"]) & solid
    body = (within(h, s, v, w["body"]) | seed) & solid
    if "skin" in w:
        skin = at_least(within(h, s, v, w["skin"]) & solid, w["skin_least"])
        skin = nd.binary_dilation(skin, iterations=w["skin_grow"], mask=(within(h, s, v, w["skin_body"]) & solid) | skin)
        body &= ~skin
        seed &= ~skin
    if "close" in w:
        seed = nd.binary_closing(seed, BLOCK, iterations=w["close"]) & solid & (v > .14)
    seed = nd.binary_opening(seed, disc(w["thick"]))
    m = nd.binary_dilation(seed, iterations=w["grow"], mask=body)
    if "hem" in w:  # his run came out greyer: beside the red hem, so many px, what is green on the whole is coat; specks of green in his olive cloak are none
        full = np.maximum(nd.uniform_filter(solid * 1., 5), 1e-6)
        r, g, b = [nd.uniform_filter(np.where(solid, rgb[..., i], 0), 5) / full for i in range(3)]
        steel = (rgb[..., 2] >= rgb[..., 1]) & (s < .12) & (v > .24)
        hem = at_least(nd.binary_opening(within(h, s, v, (-14, 16, .3, .7, .14, .42)) & solid, BLOCK), 60)
        near = nd.binary_dilation(hem, disc(w["hem"] * 2 + 1)) if hem.any() else hem
        more = solid & near & ~steel & (g > r * .985) & (g > b * 1.01) & (rgb[..., 1] >= rgb[..., 0] * .94) & (v > .09) & (v < .36)
        m = (m | at_least(nd.binary_opening(more, BLOCK), 14)) & ~steel
        m |= nd.binary_closing(np.pad(m, 5), disc(7))[5:-5, 5:-5] & near & solid & ~steel & (v < .36) & (rgb[..., 1] >= rgb[..., 0] * .92)
        lab, n = nd.label(m, BLOCK)
        olive = solid & (r > g * .97) & (g > b * 1.08) & (s < .4) & (v < .3) & ~m
        ring = nd.grey_dilation(lab, size=(7, 7)) * (lab == 0)
        count = np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
        lone = np.bincount(ring.ravel(), (olive | ~solid).ravel(), n + 1) / count
        m &= ~((np.bincount(lab.ravel(), minlength=n + 1) < 150) & (np.bincount(lab.ravel(), near.ravel(), n + 1) == 0) & (lone > .45))[lab]
        return at_least(m, w["least"])
    may = body
    if "piece" in w:
        may = body | (solid & (v > .1) & (nd.uniform_filter(m.astype(float), 5) > .6))  # a speck of its own shading
    m |= nd.binary_closing(m, BLOCK) & may
    if "piece" in w:
        lab, n = nd.label(solid & (v > w["piece"]) & body)
        share = np.bincount(lab.ravel(), m.ravel(), n + 1) / np.maximum(np.bincount(lab.ravel(), minlength=n + 1), 1)
        share[0] = 0
        if "piece_hue" in w and n:  # wood is redder than his robe
            each = np.arange(1, n + 1)
            share[1:][(nd.median(h, lab, each) < w["piece_hue"]) & (nd.median(v, lab, each) > .33)] = 0
        m = (m & ~((lab > 0) & (share[lab] < .35))) | ((share[lab] >= .4) & body)
        m |= nd.binary_closing(m, BLOCK) & may
    if "stick_hue" in w:
        m &= ~sticks(m, h, w["stick_hue"])
    if "whole" in w:  # specks left in the cloak are of it; a cold grey patch is the pommel before it
        lab, n = nd.label(solid & ~m)
        size = np.bincount(lab.ravel())
        size[0] = 99
        m |= size[lab] < 14
        m &= ~nd.binary_dilation(at_least(m & (rgb[..., 2] - rgb[..., 1] > .016) & (v > .16), 9), iterations=2, mask=rgb[..., 2] - rgb[..., 1] > 0)
    if "rim" in w:  # a sliver of the shield counts beside its bronze rim; his belt has none
        lab, n = nd.label(m, BLOCK)
        ring = nd.grey_dilation(lab, size=(5, 5)) * (lab == 0) * solid
        share = np.bincount(ring.ravel(), (within(h, s, v, w["rim"]) & solid).ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
        share[0] = 0
        return at_least(m, w["least"]) | at_least(m & (share[lab] > .3), w["rim"][6])
    if "stray" in w:  # a small patch of fuller colour
        lab, n = nd.label(m, BLOCK)
        full = np.r_[0, nd.median(s, lab, np.arange(1, n + 1))] if n else np.zeros(1)
        m &= ~((np.bincount(lab.ravel(), minlength=n + 1) < w["stray"][0]) & (full > w["stray"][1]))[lab]
    if "apart" in w:
        m = at_least(m, w["least"])
        m &= ~specks(m, solid, h, s, v, w["apart"])
    if "boots" in w:  # a red glint set in the brown leather of a boot: in his lowest quarter, so never his plume or tassel
        lab, n = nd.label(m, BLOCK)
        ring = nd.grey_dilation(lab, size=(5, 5)) * (lab == 0) * solid
        brown = np.bincount(ring.ravel(), within(h, s, v, (8, 40, .25, 1.01, .1, .55)).ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
        rows = np.flatnonzero(solid.any(1))
        for k in np.flatnonzero((np.bincount(lab.ravel(), minlength=n + 1) < w["boots"]) & (brown > .35)):
            if np.nonzero(lab == k)[0].min() > rows[0] + .78 * (rows[-1] - rows[0]):
                m &= lab != k
    if "folds" in w:  # browner glints in the cloak, cloth on nearly all sides
        lab, n = nd.label(at_least(solid & ~m & within(h, s, v, w["folds"]), 2), BLOCK)
        ring = nd.grey_dilation(lab, size=(3, 3)) * (lab == 0) * solid
        share = np.bincount(ring.ravel(), m.ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
        m |= (lab > 0) & ((np.bincount(lab.ravel(), minlength=n + 1) < 45) & (share > .7))[lab]
    if w.get("board"):
        m &= ~board(solid, h, s, v)
    return at_least(m, w["least"])


def board(solid, h, s, v):
    """The Legionary's shield: one flat board, so all the red inside the outline of its gold drawing. A shield half behind him is mended by hand."""
    red = solid & within(h, s, v, (-22, 14, .42, 1.01, .17, .66))
    bright = solid & within(h, s, v, (29, 50, .42, .85, .46, 1.01))
    gold = solid & (within(h, s, v, (30, 50, .42, .9, .4, 1.01)) | within(h, s, v, (25.5, 50, .45, .75, .52, 1.01)))
    gold = at_least(gold & (nd.uniform_filter(red * 1., 15) > .12), 6)
    lab, n = nd.label(red)
    count = lambda where, what: np.bincount(where.ravel(), what.ravel(), n + 1)
    ring, size = nd.grey_dilation(lab, size=(9, 9)) * (lab == 0) * solid, count(lab, red)
    share = count(ring, bright) / np.maximum(count(ring, solid), 1)
    warm = count(lab, (h > 5) & (h < 9)) / np.maximum(size, 1)
    sure = ((share > .2) | ((share > .09) & (warm > .45))) & (size > 40)
    sure[0] = False
    gold |= sure[lab]
    lab, n = nd.label(nd.binary_dilation(gold, disc(13)))
    size = np.bincount(lab.ravel(), gold.ravel(), n + 1)
    out = Image.new("1", solid.shape[::-1])
    for i in np.flatnonzero(size >= max(90, size.max() * .25)):
        at = np.argwhere(gold & (lab == i))[:, ::-1]
        ImageDraw.Draw(out).polygon([tuple(map(int, at[k])) for k in ConvexHull(at).vertices], fill=1)
    return nd.binary_dilation(np.array(out), BLOCK, 2) & red


def specks(m, solid, h, s, v, px):
    """Red shadows on a fist, a pistol's grip or lips: small patches away from the largest one, lighter than a head scarf under its hat or, fuller in colour, set in skin."""
    lab, n = nd.label(m, BLOCK)
    size = np.bincount(lab.ravel())
    size[0] = 0
    out = np.zeros_like(m)
    if n < 2:
        return out
    far = nd.distance_transform_edt(lab != size.argmax())
    skin = solid & ~m & within(h, s, v, (2, 40, .25, 1.01, .42, 1.01))
    for k in np.flatnonzero((size > 0) & (size < px)):
        one = lab == k
        ring = nd.binary_dilation(one, BLOCK, 2) & solid & ~m
        bare, gone = skin[ring].mean() if ring.any() else 0, far[one].min()
        if gone > 18 and (v[one].mean() > .265 and (bare > .17 or gone < 40) or s[one].mean() > .5 and bare > .12 and v[one].mean() > .17):
            out |= one
    return out


def quilt(drawing, solid, h, s, v):
    """The Jaguar's armour of quilted cotton: tan between his fur's gold, his fur's pale rim and his skin. Some drawings came
    out redder than the others: measured on his fur."""
    green = cloth(drawing, WORN["jaguar"]["gold"])
    fur = nd.binary_opening(solid & (h > 12) & (h < 45) & (s > .62) & (v > .62), BLOCK)
    middle = np.median(h[fur]) if fur.sum() > 40 else 33.
    h = h - (np.clip(middle - 33., -3, 0) if middle > 28 else 0.)
    fur = at_least(nd.binary_opening(solid & (h > 18) & (h < 48) & (s > .55) & (v > .6), BLOCK), 30)
    pale = solid & (v > .72) & (s < .5)
    seed = (within(h, s, v, (21, 40, .27, .50, .33, .73)) | within(h, s, v, (24.5, 38, .27, .57, .33, .6))) & solid & ~green
    body = within(h, s, v, (4, 42, .22, .60, .12, .76)) & solid & ~green & ~fur
    core = nd.binary_opening(nd.binary_opening(seed, disc(3)) & ~nd.binary_dilation(fur | pale, BLOCK), disc(3))
    m = nd.binary_dilation(core, iterations=6, mask=body)
    m |= nd.binary_closing(m, BLOCK, iterations=2) & solid & ~green & ~fur & (v < .76)
    lab, n = nd.label(m, BLOCK)
    if not n:
        return m
    count = lambda what: np.bincount(lab.ravel(), what.ravel(), n + 1)
    size = np.maximum(count(m), 1)
    belts, _ = nd.label(nd.binary_dilation(green, iterations=2))
    belt = (belts == np.bincount(belts.ravel())[1:].argmax() + 1) if green.any() else green
    by_fur = count(nd.binary_dilation(fur | pale, disc(5))) / size
    broad = count(nd.binary_opening(m, disc(11))) > 0  # his sandals' straps are as tan, but narrow
    keep = ((size >= 290) & broad & (by_fur < .75)) | ((count(nd.binary_dilation(belt, iterations=9)) > 0) & (size >= 25))
    keep[0] = False
    return keep[lab]


def zulu(drawing, solid, h, s, v):
    """The Impi's: (the brown of his shield's hide, the leopard's skin on brow and hips with the tufts on arms and legs). His own skin
    is redder than all of it; the hide's cream stays as drawn."""
    plume = at_least(solid & within(h, s, v, (-150, -60, .05, .45, .08, .36)), 60)
    dark = solid & within(h, s, v, (13, 27, .36, .62, .15, .265))
    core = at_least(nd.binary_opening(dark & ~nd.binary_dilation(plume, BLOCK, 2), disc(3)), 60)
    cream = solid & within(h, s, v, (24, 52, .1, .4, .5, 1.01))
    lab, n = nd.label(nd.binary_dilation(core, disc(15)))
    size = np.bincount(lab.ravel(), core.ravel(), n + 1)
    size[0] = 0
    core &= (size > 150)[lab]
    out = Image.new("1", solid.shape[::-1])

    def fill(m):
        at = np.argwhere(m)[:, ::-1]
        if len(at) > 40:
            ImageDraw.Draw(out).polygon([tuple(map(int, at[k])) for k in ConvexHull(at).vertices], fill=1)

    pale = core & False
    for _ in range(4):  # the pale ends of the hide lie outside of its brown
        for i in np.flatnonzero(size > 150):
            fill((core & (lab == i)) | (pale & nd.binary_dilation(lab == i, BLOCK, 8)))
        found, k = nd.label(cream)
        share = np.bincount(found.ravel(), nd.binary_dilation(np.array(out), BLOCK, 2).ravel(), k + 1) / np.maximum(np.bincount(found.ravel(), minlength=k + 1), 1)
        share[0] = 0
        pale = (share > .15)[found]
    front = np.array(out)
    if (cream & front).sum() < .12 * front.sum():  # its inner side: what is pale before it is his arm, a small dark patch his heel
        core = front = at_least(core, 100)
    hide = nd.binary_dilation(core, BLOCK, iterations=2, mask=dark | core) | at_least(dark & front, 4)
    free = solid & ~nd.binary_dilation(front, BLOCK, 2) & ~hide
    may = free & (v > .13) & ~plume & within(h, s, v, (14, 55, .15, .72, .13, 1.01)) & ((h > 21.7) | (v < .3) | (s < .42))
    leopard = at_least(nd.binary_opening(free & within(h, s, v, (21.9, 42, .33, .64, .4, .95)), np.ones((2, 2))), 8)
    white = free & within(h, s, v, (24, 52, .1, .36, .5, 1.01))
    tufts = at_least(nd.binary_opening(white, np.ones((2, 2))), 25)
    spots = at_least((leopard | (may & (nd.uniform_filter(leopard * 1., 9) > .13))) & ~(nd.uniform_filter(tufts * 1., 7) > .45), 40)
    far, band = nd.distance_transform_edt(~plume), spots & False
    lab, n = nd.label(nd.binary_dilation(spots, disc(3)))
    if plume.any() and n:  # the headband: at the plume's foot
        off, size = nd.minimum(far, lab, range(1, n + 1)), np.bincount(lab.ravel(), spots.ravel(), n + 1)[1:]
        off = np.where((off < 30) & (size >= 70), off, 999)
        if off.min() < 999:
            band = spots & (lab == 1 + off.argmin()) & (far < 60)
    fur = free & within(h, s, v, (21.7, 52, .1, .66, .22, 1.01))
    core = nd.binary_opening(nd.uniform_filter(fur * 1., 5) > .55, disc(5)) & fur & ~nd.binary_dilation(band, BLOCK, 3)
    m = nd.binary_dilation(core, BLOCK, iterations=4, mask=may) | at_least(spots & ~band & (far > 45), 50)
    m = nd.binary_closing(np.pad(m, 3), disc(3))[3:-3, 3:-3] & may
    core = nd.binary_opening(m, disc(4))
    m = at_least((core | (m & nd.binary_dilation(core, BLOCK, 2))) & ~nd.binary_dilation(band, BLOCK, 3), 70)
    lab, n = nd.label(m, BLOCK)
    size = np.maximum(np.bincount(lab.ravel(), minlength=n + 1), 1)
    pale = np.bincount(lab.ravel(), white.ravel(), n + 1) / size
    spotted = np.where(pale < .35, np.bincount(lab.ravel(), leopard.ravel(), n + 1) + size / 1000, 0)
    spotted[0] = 0
    by = nd.distance_transform_edt(lab != spotted.argmax()) if spotted.max() > 0 else m * 0.
    for i in range(1, n + 1):
        one = lab == i
        thin, long = np.sqrt(np.maximum(np.linalg.eigvalsh(np.cov(*np.nonzero(one))), 0))
        if (spotted[i] > 0 and size[i] < 270 and by[one].min() > (60 if size[i] > 95 and pale[i] > .08 else 9)) or (long > 13 and thin < long / 5):
            m &= ~one  # neither tuft nor loincloth: rings on his wrists, the shield's knob, its edge seen from the side
    return hide, m | band


def hakama(drawing, solid, rgb, h, s, v):
    """The Ronin's wide trousers: smooth cloth, a little cooler than the rest of him. Each drawing has its own tint, so it is
    measured against that drawing's middle; what lies nearer to his helmet's horns than his middle is a sleeve or a shoulder."""
    lit = solid & (v > .13) & (v < .5)
    full = np.maximum(nd.uniform_filter(lit * 1., 5), 1e-6)
    r, g, b = [nd.uniform_filter(np.where(lit, rgb[..., i], 0), 5) / full for i in range(3)]
    green, blue = np.median((g - r)[lit]), np.median((b - r)[lit])
    line = nd.uniform_filter((solid & (v < .13)) * 1., 9) / np.maximum(nd.uniform_filter(solid * 1., 9), 1e-6)
    busy = nd.uniform_filter(nd.gaussian_gradient_magnitude(np.where(solid, v, 0), 1.), 7)
    body = solid & (v > .1) & (v < .56)
    lab, n = nd.label(solid & within(h, s, v, (26, 50, .34, 1.01, .45, 1.01)), BLOCK)  # his horns: large, and yellower than wood or a hand
    each = range(1, n + 1)
    horns = np.argwhere(lab == 1 + np.argmax([(lab == i).sum() * max(np.median(h[lab == i]) - 34, .2) for i in each])).mean(0) if n else None
    middle = np.median(np.argwhere(body), 0) - horns if n else None
    if n and abs(middle[0]) > abs(middle[1]):  # upright, on his feet or his head: what counts is how high it is
        middle[1] = 0

    def low(m):  # nearer to his feet than his middle is, or None: a sleeve, a shoulder, or in a roll his knees at his chin, which stay as drawn
        lab, n = nd.label(m, BLOCK)
        for i in range(1, n + 1):
            if horns is not None and np.dot(np.argwhere(lab == i).mean(0) - horns, middle) < np.dot(middle, middle) * .95:
                m[lab == i] = False
        return m

    m = np.zeros(solid.shape, bool)
    for k, thick, least in ((1, 5, 40), (.5, 4, 30), (.25, 4, 30)):  # with his legs together little of it shows, and it is darker
        cool = lit & (full > .5) & (g - r - green > .016 * k) & (b - r - blue > .035 * k) & (b - r > .012 * k) & (line < .3 / k ** .5) & (busy < .06 / k ** .5)
        core = at_least(nd.binary_opening(cool, disc(thick)), least)
        m = nd.binary_dilation(core, BLOCK, iterations=10, mask=(body & (rgb[..., 1] - rgb[..., 0] - green > .004 * k) & (rgb[..., 2] - rgb[..., 0] - blue > .012 * k)) | core)
        m = nd.binary_opening(m, disc(3)) | core
        m = at_least(m | (nd.binary_closing(m, disc(5)) & body), 60) & (drawing[..., 3] != MARK)
        found = m.sum()
        m = low(m)
        if m.sum() > 700 or found - m.sum() > 250:
            break
    if m.sum() > 150:  # the other leg is often a little darker or warmer: what is as smooth and nearly of the colour found
        like = lit & (full > .5) & (line < .42) & (busy < .075)
        for a, room in ((g - r, .016), (b - r, .024), (b, .13)):
            like &= np.abs(a - np.median(a[m & lit])) < room
        core = at_least(nd.binary_opening(like, disc(5)), 60)
        more = nd.binary_dilation(core, BLOCK, iterations=5, mask=(body & (np.abs(rgb[..., 2] - rgb[..., 0] - np.median((b - r)[m & lit])) < .05)) | core)
        more = nd.binary_opening(more, disc(3)) | core
        m |= low(at_least(more | (nd.binary_closing(more, disc(5)) & body), 100) & (drawing[..., 3] != MARK))
    return m


def panel(drawing):
    """The Medjay's red cloth from what is marked of it, its dark folds too."""
    h, s, v = hsv(drawing[..., :3] / 255.)
    on = drawing[..., 3] == GOLD
    red = (drawing[..., 3] > 250) & (drawing[..., 3] != MARK) & within(h, s, v, (-16, 15, .64, 1.01, .17, .95))
    return nd.binary_dilation(on, iterations=0, mask=red | on) if on.sum() > 11 else on


def near(solid, rgb, h, s, v, may=None):
    """What may be cloth, and for each px of it: its own colour, then how much of each kind of thing lies around it.
    `may`: the hue, fullness and brightness of a dark cloth; None: the Warchief's buckskin."""
    pale = solid & (s < .45) & (v > .6)
    teal = solid & (h > 60) & (h <= 180) & (s > .12) & (v > .2)
    skin = solid & (h > 4) & (h < 19) & (s > .5) & (v > .52)
    step = [np.abs(np.diff(v, axis=i, prepend=0)) * solid * 4 for i in (1, 0)]
    if may:
        may = within(h, s, v, may) & solid
        r, g, b = [rgb[..., i] * solid for i in range(3)]
        skin = solid & (h > 5) & (h < 35) & (s > .25) & (v > .55)
        steel = solid & (s < .25) & (v > .33)
        kinds = [solid, r * 2, g * 2, b * 2, solid & (v < .1), steel, skin] + step
        own, middles = [r[may] * 4, (g - r)[may] * 20, (g - b)[may] * 20], (solid, steel, skin)
    else:
        may = solid & (h > -20) & (h < 48) & (s > .24) & (v > .13) & (v < .86) & ~pale
        own, middles = [h[may] / 40, s[may] * 2, v[may] * 2], (solid, pale, teal, skin)
        kinds = [solid, teal, pale, solid & (v < .2), solid & (h < 8) & (h > -40) & (s > .55) & (v > .2), skin,
                 solid & (s < .25) & (v > .25) & (v < .8), solid & (h > 17) & (h < 44) & (s > .4) & (v > .3)] + step
    ys, xs = np.nonzero(may)
    high, wide = v.shape
    out = own
    for kind in kinds:
        kind = kind.astype(np.float32)
        out += [nd.gaussian_filter(kind, soft)[may] for soft in (1, 2.5, 6)]
        for soft, rings in ((4, (11, 24)), (9, (46,))):
            blur = nd.gaussian_filter(kind, soft)
            for far in rings:
                for turn in np.arange(8) * np.pi / 4:
                    y, x = np.rint(ys + far * np.sin(turn)).astype(int), np.rint(xs + far * np.cos(turn)).astype(int)
                    out.append(np.where((y >= 0) & (y < high) & (x >= 0) & (x < wide), blur[np.clip(y, 0, high - 1), np.clip(x, 0, wide - 1)], 0))
    for kind in middles:
        cy, cx = nd.center_of_mass(kind) if kind.any() else (high / 2, wide / 2)
        out += [(ys - cy) / 80, (xs - cx) / 80]
    return may, np.stack(out, 1).astype(np.float32)


def learnt(solid, rgb, h, s, v, w):
    """The mean of three small networks, evened out over neighbouring px."""
    net = np.load(Path(__file__).with_name(w["learnt"]))
    may, x = near(solid, rgb, h, s, v, w.get("may"))
    votes = 0
    for i in range(3):
        a = np.maximum(x @ net["a%d" % i].astype(np.float32) + net["b%d" % i], 0)
        a = np.maximum(a @ net["c%d" % i] + net["d%d" % i], 0)
        votes = votes + (a @ net["e%d" % i] + net["f%d" % i])[:, 0] / 3
    field = np.zeros(may.shape, np.float32)
    field[may] = np.clip(votes, -6, 6)
    m = at_least(may & (nd.gaussian_filter(field, 1.) > 0), w.get("least", 25))
    lab, n = nd.label(may & ~m)  # a speck left in the cloth
    ring = nd.grey_dilation(lab, footprint=BLOCK) * (lab == 0) * may
    count = np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
    share = np.bincount(ring.ravel(), m.ravel(), n + 1) / count
    m = m | ((lab > 0) & (share[lab] > .9) & (count[lab] > 5) & (np.bincount(lab.ravel())[lab] < 15))
    return trimmed(solid, rgb, h, s, v, m) if "trim" in w else m


def trimmed(solid, rgb, h, s, v, m):
    """The Shinobi's suit: up to the belt along its folds, and off his skin, his eyes and the chain before it."""
    lit = solid & (v > .115) & (v < .34)
    n = np.maximum(nd.uniform_filter(lit * 1., 5), 1e-6)
    top, low, r, b = [nd.uniform_filter(np.where(lit, a, 0), 5) / n for a in (v, rgb.min(-1), rgb[..., 0], rgb[..., 2])]
    fold = lit & (((h > -70) & (h < 115)) | (s < .07)) & (s < .16) & (r - b > .004) & ((top - low) / np.maximum(top, .01) < .135)
    m = nd.binary_dilation(m, BLOCK, iterations=12, mask=m | fold)
    m |= nd.binary_closing(m, BLOCK) & solid & (v > .09) & (v < .34) & ~((h < -70) & (s > .12))
    skin = solid & (h > -25) & (h < 35) & (s > .3) & (v > .2)
    m &= ~nd.binary_closing(np.pad(skin, 3), BLOCK, iterations=2)[3:-3, 3:-3]  # his eyes lie between skin
    steel = solid & (v > .36) & (s < .3)
    m &= ~(nd.binary_dilation(steel, BLOCK) & (v > .22) & ~within(h, s, v, (40, 115, -1, 1.01, .2, .3)))
    lab, n = nd.label(m, BLOCK)  # a small patch with steel round it is the sickle's blade, as dark as his suit
    ring = nd.grey_dilation(lab, size=(5, 5)) * (lab == 0) * solid
    share = np.bincount(ring.ravel(), steel.ravel(), n + 1) / np.maximum(np.bincount(ring.ravel(), minlength=n + 1), 1)
    return m & ~((np.bincount(lab.ravel())[lab] < 110) & (share[lab] > .2))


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


def enlarged(cell, w, k):
    """The mask found on the drawing `k` times as large: the glass picture is smaller than what the networks were taught on."""
    on = cloth(cell.repeat(k, 0).repeat(k, 1), w)[::k, ::k]
    return at_least(on, 25) if k > 1 else on


def drawings(fighter):
    """file -> the rects of the drawings on it"""
    home = ROOT / "art/frames" / fighter
    man = json.loads((home / (fighter + ".json")).read_text(encoding="utf-8"))
    out = {}
    for name, e in man["anims"].items():
        if name.startswith("pet_"):  # Blackbeard's monkey wears nothing
            continue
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


def by_hand(fighter):
    """Corner points of the second cloth (the Legionary's: of his only one) where the finder fails (cloth_hand.json), by sheet and place: "only" replaces what it found, "add" and "off" mend it."""
    man = json.loads((ROOT / "art/frames" / fighter / (fighter + ".json")).read_text(encoding="utf-8"))
    out = {}
    for name, hand in json.loads(Path(__file__).with_name("cloth_hand.json").read_text(encoding="utf-8")).get(fighter, {}).items():
        anim, k = name.split()
        r = [int(n) for n in man["anims"][anim]["rects"][int(k)]]
        if r[3:5] == hand["size"]:
            out[(man["sheets"][r[0]],) + tuple(r[1:5])] = hand
        else:
            print("drawn anew, its marks by hand no longer fit:", fighter, name)
    return out


def mend(cell, gold, on, hand, red=True):
    def inside(mode):
        im = Image.new("1", (cell.shape[1], cell.shape[0]))
        for points in hand.get(mode, []):
            ImageDraw.Draw(im).polygon([tuple(p) for p in points], fill=1, outline=1)
        return np.array(im)
    v = cell[..., :3].max(-1)
    cloth = (inside("only") | inside("add")) & (cell[..., 3] > 0) & (v > 25) & (v < 143) & ~on & red  # not its black lines, nor the blade before it
    return cloth if "only" in hand else (gold | cloth) & ~inside("off")


def mark(fighter, check=False):
    stale = 0
    worn = WORN[fighter]
    hands = by_hand(fighter)
    for file, rects in sorted(drawings(fighter).items()):
        im = Image.open(file)
        assert im.mode == "RGBA", file
        a = np.array(im)
        was = a.copy()
        if "kept" not in worn:
            a[..., 3][(a[..., 3] == MARK) | ((a[..., 3] == GOLD) & ("gold" in worn))] = 255
        k = worn.get("glass", 1) if file.parent.name == "ko_glass" else 1
        for x, y, w, h in sorted(rects):
            cell = a[y:y + h, x:x + w]
            if "kept" in worn:
                cell[..., 3][panel(cell)] = GOLD
                continue
            on = enlarged(cell, worn, k)
            if "hakama" in worn.get("gold", ()):
                cell[..., 3][on] = MARK  # it looks where his sash is
            gold = enlarged(cell, worn["gold"], k) if "gold" in worn else None
            if "blue" in worn:
                gold = gold | enlarged(cell, worn["blue"], k)
            if "board" in worn and (file.name, x, y, w, h) in hands:
                on = mend(cell, on, on & False, hands[file.name, x, y, w, h], cloth(cell, dict(worn, board=False)))
            elif (file.name, x, y, w, h) in hands:
                gold = mend(cell, gold, on, hands[file.name, x, y, w, h])
            cell[..., 3][on] = MARK
            if gold is not None:
                cell[..., 3][gold] = GOLD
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

"""The fight display's pictures (view/hud.gd), for each playable fighter and the Medjay, in art/ui/portraits/hud/:
    <fighter>_head.png  head and shoulders cut out, 3 cells of 100 x 66: as he is, the blood on him over 100 %, grey for when he is out
    <fighter>_sign.png  his stock sign, 3 cells of 22 x 22: whole, and its two halves
and in art/ui/fx/: hud_figures.png (the number's figures in two sizes), hud_blade.png (the line under him), hud_whirl.png (a whirl he has, one he spent).
    python -B tools/art/ui/hud_busts.py <folder of warrior_<picture>.png>
The heads are not redrawn or recoloured: the owner's own pictures (200 x 200 drawn pixels shown at 1024) and, for the Knight
and the Gladiator, their approved busts (art/ui/raw/portraits), each read once per drawn pixel. All stand on one eye
line with the face's front edge on one column, so the display puts each picture down at the same place. Run from the repo root.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

SIZE, FRONT, EYES = (100, 66), 70, 43  # the picture; the column the face ends on; the row the eyes are on
RAW, OUT = Path("art/ui/raw/portraits"), Path("art/ui/portraits/hud")
FACE = {"pirate": "pirate_face", "impi": "iklwa"}  # his approved face; pirate.png is the old roster's
SIGN = {"impi": "impi_sign"}  # his shield and blade out of his own drawings, on the roster's plum
# source picture, its px for one drawn pixel, the face's front edge and the eyes' row in drawn pixels, what is cut away (a weapon beside him)
WHO = {
    "knight": ("", 6.25, 51, 28, []),
    "chief": ("chief", 5.12, 126, 56, []),
    "huscarl": ("danish_warlord", 5.12, 117, 36, []),
    "monk": ("monk", 5.12, 114, 36, [(119, 0), (150, 0), (150, 80), (124, 49), (119, 49)]),
    "shinobi": ("shinobi", 5.12, 117, 43, [(60, 40), (82, 40), (82, 57), (77, 57), (72, 61), (60, 61)]),
    "medjay": ("medjay_elite", 5.12, 118, 34, []),
    "jaguar": ("jaguar_aztec", 5.12, 122, 44, []),  # his nose, the cat's; his own eyes. His sign is set by hand
    "celtic_champion": ("", 4.375, 70, 38, []),
    "pirate": ("", 8.2, 100, 31, []),
    "gladiator": ("", 6.1, 39, 26, [(41, 24), (69, 20), (69, 69), (36, 69), (39, 40)]),
    "ronin": ("nodachi_samurai", 5.12, 113, 44, []),
    "han_vanguard": ("", 5.84, 46, 30, []),
    "legionary": ("", 3.65, 79, 49, [(87, 69), (115, 60), (115, 115), (91, 115)]),
    "immortal": ("", 5.84, 50, 31, [(54, 14), (62, 14), (62, 34), (54, 34)]),
    "impi": ("", 5.9, 50, 41, []),
}


def drawn(im, px):
    """im read once per drawn pixel."""
    at = ((np.arange(int(im.width / px)) + 0.5) * px).astype(int)
    return np.asarray(im)[at][:, at]


def finer(im, px):
    """The Knight's bust is drawn finer than the others: brought down to their pixel, sharpened once, in 28 flat tones."""
    n = int(im.width / px)
    small = im.resize((n, n), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1, 60, 0))
    return np.asarray(small.quantize(28, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))


def backdrop(a, grey):
    """What touches the picture's edge and has its backdrop's colour: the owner's grey, or the roster's plum dusk."""
    i = a.astype(int)
    r, g, b = i[..., 0], i[..., 1], i[..., 2]
    back = (np.abs(i - (146, 146, 151)).max(-1) < 22) if grey else ((b > g * 1.25) & (r > g * 1.1) & (r + g + b > 60) & (b > r * 0.72))
    back |= (r > 170) & (b > 170) & (g < 90)  # the magenta the Pirate is drawn on
    parts, _ = ndimage.label(back)
    return np.isin(parts, np.setdiff1d(np.r_[parts[0], parts[:, 0], parts[:, -1]], [0]))


def head(name, folder):
    pic, px, front, eyes, away = WHO[name]
    im = Image.open(folder / f"warrior_{pic}.png" if pic else RAW / f"{FACE.get(name, name)}.png").convert("RGB")
    a = drawn(im, px)
    if name in ("knight", "pirate", "legionary", "impi"):  # the Pirate's head is drawn larger than the others'
        a = np.asarray(im).copy()
        if name != "knight":
            a[backdrop(a, False)] = (18, 10, 12)  # no magenta in his edge
        a = finer(Image.fromarray(a), px)
        n = len(a)  # his edge from the fine drawing: half of the pixel is him
        him = np.asarray(Image.fromarray((~backdrop(np.asarray(im), False) * 255).astype(np.uint8)).resize((n, n), Image.BOX)) > 110
    else:
        him = ~backdrop(a, bool(pic))
    if away:
        m = Image.new("1", (a.shape[1], a.shape[0]))
        ImageDraw.Draw(m).polygon(away, fill=1)
        him &= ~np.asarray(m)
    w, h = SIZE
    x, y = front - FRONT, eyes - EYES
    grid = np.pad(np.dstack([a, him * np.uint8(255)]), ((h, h), (w, w), (0, 0)))[y + h:y + 2 * h, x + w:x + 2 * w].copy()
    parts, n = ndimage.label(grid[..., 3], np.ones((3, 3)))
    grid[parts != 1 + np.argmax(ndimage.sum_labels(grid[..., 3], parts, range(1, n + 1)))] = 0  # him alone: no sliver of his shield
    if name == "shinobi":  # his picture ends at the hood, which doubles its outline there: one row of it is enough
        grid[np.flatnonzero(grid[..., 3].any(1))[0]] = 0
    return Image.fromarray(grid)


def cells(ims):
    w, h = ims[0].size
    out = Image.new("RGBA", (w * len(ims), h))
    for k, im in enumerate(ims):
        out.paste(im, (k * w, 0))
    return out


# where the blood lies on the head's picture: (sheet in art/fx, the cut in it, where it goes): thin runs and a few drops
BLOOD = [("gore_runs", (83, 6, 86, 24), (53, 38)), ("gore_runs", (99, 3, 104, 22), (63, 45)), ("gore_burst", (52, 0, 70, 28), (45, 30)), ("gore_burst", (92, 2, 118, 28), (47, 31))]


def blood(im):
    """The game's own blood, only where he is and not on his outline, as dark as he is under it, so it lies on him."""
    out = Image.new("RGBA", im.size)
    for sheet, box, at in BLOOD:
        out.alpha_composite(Image.open(f"art/fx/{sheet}.png").convert("RGBA").crop(box), at)
    a, him = np.asarray(out).copy(), np.asarray(im).astype(float)
    under = him[..., :3] @ [0.299, 0.587, 0.114]
    a[..., :3] = (a[..., :3] * (0.6 + 0.5 * np.clip(under / 170, 0, 1))[..., None]).clip(0, 255)
    a[(him[..., 3] == 0) | (him[..., :3].sum(-1) < 90)] = 0
    return Image.fromarray(a)


def grey(im):
    a = np.asarray(im).copy()
    a[..., :3] = (a[..., :3] @ [0.299, 0.587, 0.114] * 0.5 + 10)[..., None]
    return Image.fromarray(a.astype(np.uint8))


# the stock signs: six drawn for it, whole and broken (redesigns/hud/raw/signs_1.png, signs_2.png: each thing's cut on its
# grey tile, and what of the broken one is its left part), and two helms from the approved busts (cut, outline round the helm)
DRAWN = {
    "knight": ((82, 40, 406, 356), [(82, 40), (232, 40), (225, 95), (240, 120), (246, 170), (268, 200), (268, 295), (286, 315), (288, 356), (82, 356)]),
    "chief": ((530, 40, 848, 356), [(530, 190), (610, 205), (668, 250), (668, 356), (530, 356)]),
    "huscarl": ((970, 40, 1294, 356), [(970, 180), (1050, 212), (1112, 250), (1112, 356), (970, 356)]),
    "monk": ((82, 412, 406, 728), [(82, 412), (344, 412), (344, 470), (240, 520), (243, 590), (262, 625), (310, 635), (310, 728), (82, 728)]),
    "shinobi": ((530, 412, 848, 728), [(530, 480), (668, 480), (690, 540), (760, 540), (760, 728), (530, 728)]),
    "medjay": ((970, 412, 1294, 728), [(970, 412), (1100, 540), (1150, 560), (1150, 728), (970, 728)]),
    "pirate": ((188, 40, 502, 345), [(188, 48), (502, 298), (502, 345), (188, 345)]),  # out of pirate_1.png, pirate_2.png
    "ronin": ((427, 102, 937, 652), [(427, 102), (550, 102), (937, 489), (937, 652), (427, 652)]),  # out of sign_ronin_1.png, _2.png
}
HELMS = {
    "impi": ((0, 0, 462, 462), [(0, 0), (462, 0), (462, 462), (0, 462)]),
    "legionary": ((150, 25, 330, 245), [(0, 140), (0, 90), (20, 45), (50, 20), (90, 2), (135, 15), (178, 42), (155, 68), (138, 84), (146, 105), (155, 118), (148, 146), (86, 146), (84, 158), (92, 176), (102, 206), (88, 214), (62, 192), (52, 178), (8, 184), (6, 168), (38, 156), (38, 124), (8, 140)]),
    "immortal": ((100, 0, 330, 300), [(105, 0), (120, 0), (165, 45), (225, 110), (225, 185), (205, 185), (205, 292), (188, 292), (188, 196), (96, 196), (94, 292), (60, 270), (0, 252), (30, 180), (12, 165), (12, 110), (50, 50)]),
    "han_vanguard": ((85, 0, 295, 260), [(20, 95), (60, 0), (130, 0), (130, 55), (205, 95), (207, 175), (186, 175), (186, 150), (98, 150), (98, 220), (88, 260), (0, 252), (0, 220), (35, 165)]),
    "gladiator": ((70, 0, 290, 215), [(20, 60), (40, 0), (160, 0), (160, 80), (215, 125), (215, 142), (172, 150), (166, 214), (100, 172), (0, 178), (0, 145)]),
    "celtic_champion": ((115, 10, 325, 250), [(0, 0), (208, 0), (208, 142), (165, 142), (165, 190), (143, 190), (140, 145), (92, 145), (100, 235), (80, 240), (36, 215), (34, 145), (0, 145)]),
}
CELL = 22


def shaped(size, shape):
    m = Image.new("1", size)
    ImageDraw.Draw(m).polygon(shape, fill=1)
    return np.asarray(m)


def solid(im, keep):
    """im where `keep` is, without specks."""
    parts, n = ndimage.label(keep)
    keep = np.isin(parts, 1 + np.flatnonzero(ndimage.sum_labels(keep, parts, range(1, n + 1)) > 300))
    return Image.fromarray(np.dstack([np.asarray(im), keep * np.uint8(255)]))


def off_tile(name, im):
    """A drawn sign off its tile and out of its own thick outline: it gets one a pixel wide in small()."""
    a = np.asarray(im).astype(int)
    if name == "ronin":  # his tile is darker
        parts, _ = ndimage.label(np.abs(a - 86).max(-1) < 14)
        out = ndimage.binary_dilation(parts == parts[0, 0], iterations=6, mask=(parts == parts[0, 0]) | (a.max(-1) < 60))
        im = solid(im, ~out)
        guard = np.asarray(im.crop((117, 357, 197, 437))).copy()  # its gold guard, twice as large, or it is lost at this size
        guard[(guard[..., 0].astype(int) - guard[..., 2] < 40) | (guard[..., 0] < 110)] = 0
        guard = Image.fromarray(guard).resize((160, 160), Image.NEAREST)
        im.alpha_composite(guard, (77, 317))
        return im
    grey = (np.abs(a - (175, 177, 182)).max(-1) < 14) | ((a.min(-1) > 195) & (np.ptp(a, -1) < 10) & (name != "knight"))  # the tile, or the light in a break
    parts, n = ndimage.label(grey)
    size = ndimage.sum_labels(grey, parts, range(1, n + 1))
    out = np.isin(parts, np.setdiff1d(parts[0], [0]) if name == "knight" else 1 + np.flatnonzero(size > 60))  # also what shows of the tile through the beads and the chain; the helm's steel is as grey
    out = ndimage.binary_dilation(out, iterations=5 if name != "shinobi" else 2, mask=out | (a.max(-1) < 60) | ndimage.binary_dilation(out, iterations=2))
    if name == "knight":  # his eye slit is a pixel high at this size: a little wider before it is brought down, or it blurs away
        slit = (110, 148, 275, 188)
        im.paste(im.crop(slit).filter(ImageFilter.MinFilter(9)), slit)
    return solid(im, ~out)


def small(im, box, lit):
    """What `box` of im shows, brought down to a cell; `lit`: brighter where the light from the upper left meets a dark thing."""
    im = im.crop(box)
    k = min((CELL - 4) / im.width, (CELL - 4) / im.height)  # room for the dark line round it
    size = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    a = np.asarray(im).astype(float)
    on = np.asarray(im.getchannel("A").resize(size, Image.BOX)) > 90
    flat = [np.asarray(Image.fromarray((a[..., c] * a[..., 3] / 255).astype(np.uint8)).resize(size, Image.LANCZOS)).astype(float) for c in range(3)]
    rgb = np.stack(flat, -1) / np.maximum(np.asarray(im.getchannel("A").resize(size, Image.LANCZOS)) / 255.0, 0.3)[..., None]
    rgb = Image.fromarray(rgb.clip(0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1, 130, 0))
    rgb = np.asarray(rgb.quantize(16, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")).astype(float)
    if lit:
        wide = np.pad(on, 1)
        edge = on & ~(wide[:-2, 1:-1] & wide[1:-1, :-2])
        rgb[edge] = rgb[edge] * 1.35 + 20
    out = np.zeros((CELL, CELL, 4), np.uint8)
    x, y = (CELL - size[0]) // 2, (CELL - size[1]) // 2
    out[y : y + size[1], x : x + size[0]] = np.dstack([rgb.clip(0, 255).astype(np.uint8), on * np.uint8(255)])
    return outlined(out)


def outlined(a):
    a[a[..., 3] == 0] = 0
    line = ndimage.binary_dilation(a[..., 3] > 0) & (a[..., 3] == 0)
    a[line] = (18, 10, 12, 255)
    return Image.fromarray(a)


def sign(name, folder):
    if name in DRAWN:
        box, shape = DRAWN[name]
        whole, broken = [Image.open(folder / f"../hud/raw/{ {'pirate': 'pirate', 'ronin': 'sign_ronin'}.get(name, 'signs')}_{k}.png").convert("RGB").crop(box) for k in (1, 2)]
        left = shaped(whole.size, [(x - box[0], y - box[1]) for x, y in shape])
        whole, broken = off_tile(name, whole), off_tile(name, broken)
        if name == "shinobi":  # his came back whole: the ball cracks and the chain tears at its second link
            ImageDraw.Draw(broken).line([(72, 138), (104, 172), (92, 204), (128, 232), (118, 268)], fill=(8, 6, 10, 255), width=16)
            broken.paste((0, 0, 0, 0), (112, 34, 152, 82))
        a = np.asarray(broken).copy()
        parts = []
        for side in (left, ~left):
            p = a.copy()
            p[~side, 3] = 0
            parts.append(Image.fromarray(p))
        frames = [whole.getbbox()] + [p.getbbox() for p in parts]
        box = (*np.min(frames, 0)[:2], *np.max(frames, 0)[2:])  # one scale and one place for all three
        return cells([small(im, box, name in ("chief", "shinobi")) for im in [whole] + parts])
    box, shape = HELMS[name]
    im = Image.open(RAW / f"{SIGN.get(name, FACE.get(name, name))}.png").convert("RGB").crop(box)
    im = solid(im, ~backdrop(np.asarray(im), False) & shaped(im.size, shape))
    a = np.asarray(small(im, im.getbbox(), False))
    seam = np.array([CELL // 2 + (3 - y) // 6 + (0, 1, 2, 1, 0, -1)[y % 6] + 1 for y in range(CELL)])
    left = np.arange(CELL)[None] < seam[:, None]
    out = [Image.fromarray(a)]
    for side in (left, ~left):
        p = a.copy()
        p[~side | (a[..., :3] == (18, 10, 12)).all(-1)] = 0
        out.append(outlined(p))
    return cells(out)


FIGURES = "0123456789.%+-×HPNDRTSOU"  # what the number, the place, the score and HP need
SIZES = (40, 20)


def figures():
    """Cinzel cut on hard pixels, lighter at the head and at the edges toward the light, on its own dark: white here,
    coloured by the display. A row a size, a cell of z + 8 square a figure; and how far each one steps on."""
    steps, sheet, y = [], Image.new("RGBA", ((SIZES[0] + 8) * len(FIGURES), sum(z + 8 for z in SIZES))), 0
    for z in SIZES:
        face = ImageFont.truetype("art/ui/fonts/cinzel/Cinzel.ttf", z)
        face.set_variation_by_axes([700])
        steps.append([round(face.getlength(ch)) for ch in FIGURES])
        for k, ch in enumerate(FIGURES):
            g = Image.new("1", (z + 8, z + 8))
            d = ImageDraw.Draw(g)
            d.fontmode = "1"
            d.text((3, z), ch, fill=1, font=face, anchor="ls")
            m, moved = np.asarray(g), lambda dx, dy: np.roll(m, (dy, dx), (0, 1))
            high = z * 0.7
            tone = np.array([1.0, 0.93, 0.86, 0.72])[np.clip((np.mgrid[: z + 8, : z + 8][0] - (z - high)) / high * 4, 0, 3).astype(int)]
            tone = np.where(m & ~moved(-1, -1), tone * 0.72, tone)
            tone = np.where(m & ~moved(1, 1), np.minimum(tone * 1.15 + 0.05, 1.0), tone)
            o = np.zeros((*m.shape, 4), np.uint8)
            for to in ((1, 1), (1, 2), (2, 2), (-1, 0), (0, -1), (1, 0), (0, 1)):
                o[moved(*to)] = (18, 10, 12, 235)
            o[m] = np.dstack([tone * 255] * 3 + [np.full(m.shape, 255)]).astype(np.uint8)[m]
            sheet.paste(Image.fromarray(o), (k * (z + 8), y))
        y += z + 8
    return sheet, steps


def whirls():
    """A whirl he has, in the blue of the stripes on his arm, and a spent one."""
    out = []
    for c in ((104, 190, 255), (58, 60, 72)):
        im = Image.new("RGBA", (7, 12))
        d = ImageDraw.Draw(im)
        d.polygon([(2, 0), (6, 0), (4, 11), (0, 11)], fill=(18, 10, 12))
        d.polygon([(3, 1), (5, 1), (3, 10), (1, 10)], fill=c)
        out.append(im)
    return cells(out)


def blade(w=176):
    """The line under him, white here: a lit edge, its body, its foot and the dark under it, thinning out to the right."""
    a = np.zeros((4, w, 4), np.uint8)
    fade = 1 - (np.arange(w) / w) ** 3
    for y, (tone, strength) in enumerate(((255, 1), (205, 1), (120, 1), (12, 0.7))):
        on = np.arange(w) < w * (1 - 0.12 * abs(y - 1))
        a[y, on] = np.column_stack([np.full((on.sum(), 3), tone), (fade * 255 * strength)[on]])
    return Image.fromarray(a)


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    for name in WHO:
        im = head(name, folder)
        a = np.asarray(im)[..., 3] > 0
        assert a[-1].any() and not a[0].all() and 0.12 < a.mean() < 0.8, (name, a.mean())  # he reaches the blade and his backdrop is gone
        cells([im, blood(im), grey(im)]).save(OUT / f"{name}_head.png")
    for name in [*DRAWN, *HELMS]:
        im = sign(name, folder)
        assert all(im.crop((k * CELL, 0, k * CELL + CELL, CELL)).getbbox() for k in range(3)), name
        im.save(OUT / f"{name}_sign.png")
    sheet, steps = figures()
    sheet.save("art/ui/fx/hud_figures.png")
    display = Path("view/hud.gd").read_text(encoding="utf-8")
    assert f'FIGURES := "{FIGURES}"' in display and all(str(row) in display for row in steps), steps  # its FIGURE_STEPS
    whirls().save("art/ui/fx/hud_whirl.png")
    blade().save("art/ui/fx/hud_blade.png")
    print("HUD PICTURES OK", len(WHO), len(DRAWN) + len(HELMS))

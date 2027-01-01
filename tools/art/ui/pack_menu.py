"""pack_menu.py: the pictures of the main menu (view/menu_scene.gd), art/ui/menu/: the dark under the words (shade.png), the words in stone and in metal (words.png,
.json)
and the few drawings of the fighters it shows, cut from their own sheets (men.png, .json) with their light maps (men_light.png, a quarter
of it): the menu loads no fighter's whole art.
The Causeway from close by, its shine and the blade: pack_close.py, for the win screen too.
A fighter drawn larger for the menu alone has his drawings in tools/art/ui/menu_<fighter>/, laid out as in art/frames/<fighter>/ (menu_knight.py); he has no light map.
Usage: python -B tools/art/ui/pack_menu.py   (again after a fighter's drawings changed)
"""
import functools
import json
import re
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "art/ui/menu"
SHOWN = {  # fighter: {animation: the drawings shown}
    "chief": {"idle": None, "victory": None},
    "huscarl": {"idle": None, "lose": None},
    "knight": {"idle": None},
    **{who: {"idle": None} for who in ("ronin", "immortal", "legionary", "han_vanguard", "impi", "pirate", "jaguar")},
    "monk": {"idle": None, "idle2": None, "taunt": None}}
GAP = 7  # empty px round each drawing: the light looks 6 px beside it
SHADOW = 21, 5  # game px round the ground point kept free for the contact shadow
SHADE = 18, 10, 12
RAMPS = {
    "stone": [(196, 178, 170), (190, 171, 163), (178, 158, 151), (160, 139, 133)],
    "metal": [(255, 240, 200), (252, 229, 172), (246, 215, 146), (228, 188, 112)],
    "cream": [(239, 230, 214)] * 3 + [(214, 200, 184)],
    "dim": [(128, 108, 104)] * 2 + [(106, 88, 86)] * 2}


def pack(cuts, wide):
    """Places for pictures of these sizes, the tallest first: ([(x, y)], height)."""
    at, x, y, row = [None] * len(cuts), GAP, GAP, 0
    for k in sorted(range(len(cuts)), key=lambda k: -cuts[k].height):
        im = cuts[k]
        if x + im.width + GAP > wide:
            x, y, row = GAP, y + row + GAP, 0
        at[k], x, row = (x, y), x + im.width + GAP, max(row, im.height)
    return at, y + row + GAP


def save(name, cuts, wide, text):
    at, high = pack(cuts, wide)
    high += -high % 4  # a light map is a quarter of it
    out = Image.new("RGBA", (wide, high))
    for im, p in zip(cuts, at):
        out.paste(im, p)
    out.save(OUT / (name + ".png"), optimize=True)
    (OUT / (name + ".json")).write_text(json.dumps(text(at), separators=(",", ":")), encoding="utf-8", newline="\n")
    print("%s: %d pieces, %d x %d, %d kB" % (name, len(cuts), wide, high, (OUT / (name + ".png")).stat().st_size // 1024))
    return at, high


def men():
    cuts, maps, cells, anims, zooms = [], [], [], {}, {}
    for who, wanted in SHOWN.items():
        home = Path(__file__).parent / ("menu_" + who)
        home = home if home.is_dir() else ROOT / "art/frames" / who
        man = json.loads((home / (who + ".json")).read_text(encoding="utf-8"))
        sheets, lights, zooms[who], seen = {}, {}, man["zoom"], {}
        for anim, some in wanted.items():
            e = man["anims"][anim]
            ids = []
            for i in some or range(len(e["rects"])):
                r = tuple(e["rects"][i])
                if r not in seen:
                    s, x, y, w, h, ox, oy = r
                    if s not in sheets:
                        sheets[s] = Image.open(home / man["sheets"][s]).convert("RGBA")
                        form = home / man["sheets"][s].replace(".png", "_light.png")
                        form = Image.open(form) if form.exists() else Image.new("RGBA", (4, 4), (128, 128, 0, 0))
                        lights[s] = form.resize(sheets[s].size, Image.BILINEAR)
                    dx, dy = (n / man["zoom"] for n in SHADOW)
                    box = min(ox, int(-dx)), min(oy, int(-dy)), max(ox + w, int(dx) + 1), max(oy + h, int(dy) + 1)
                    im = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]))
                    im.paste(sheets[s].crop((x, y, x + w, y + h)), (ox - box[0], oy - box[1]))
                    form = Image.new(lights[s].mode, im.size)
                    form.paste(lights[s].crop((x, y, x + w, y + h)), (ox - box[0], oy - box[1]))
                    maps.append(form)
                    seen[r] = len(cuts)
                    cuts.append(im)
                    cells.append([im.width, im.height, -box[0], -box[1], oy + h])
                ids.append(seen[r])
            until = e["len"] if some is None else e["at"][len(ids)]
            anims["%s/%s" % (who, anim)] = {"cells": ids, "at": e["at"][:len(ids)], "len": until}
    at, high = save("men", cuts, 2048, lambda at: {"cells": [[*p, *c] for p, c in zip(at, cells)], "anims": anims, "zoom": zooms})
    light = Image.new(maps[0].mode, (2048, high))
    for im, p in zip(maps, at):
        light.paste(im, p)
    light.resize((512, high // 4), Image.BOX).save(OUT / "men_light.png", optimize=True)


@functools.cache
def face(z):
    f = ImageFont.truetype(str(ROOT / "art/ui/fonts/cinzel/Cinzel.ttf"), z)
    f.set_variation_by_axes([700])
    return f


def width(t, z, gap=0):
    return round(sum(face(z).getlength(c) for c in t)) + gap * (len(t) - 1)


def word(t, z, state, gap=0):
    """Free-standing letters on hard pixels, cut like stone or bright like metal, over their own dark: from (20, 110) on, in a 960 x 160 picture."""
    g = Image.new("1", (960, 160))
    q = ImageDraw.Draw(g)
    q.fontmode = "1"
    x = 20.0
    for c in t if gap else [t]:
        q.text((round(x), 110), c, fill=1, font=face(z), anchor="ls")
        x += face(z).getlength(c) + gap
    m = np.asarray(g)
    up = lambda dx, dy: np.roll(m, (dy, dx), (0, 1))
    high = max(4, round(z * 0.7))
    v = np.clip((np.mgrid[:160, :960][0] - (110 - high)) / high, 0, 1)
    c = np.array(RAMPS[state], float)[np.minimum((v * 4).astype(int), 3)]
    big = z >= 24
    if big:  # the edges toward the light and away from it
        lo, hi = m & ~up(-1, -1), m & ~up(1, 1)
        c[lo] *= 0.7 if state == "metal" else 0.74
        c[hi] = np.minimum(c[hi] * (1.1 if state == "metal" else 1.22) + 8, 255)
    halo = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5 if big else 3)))
    o = np.zeros((160, 960, 4), np.uint8)
    o[..., :3] = SHADE
    o[..., 3] = np.minimum(halo // 12 * 12, 150 if big else 130)
    for d in ((1, 1), (1, 2), (2, 2), (2, 3), (-1, 0), (0, -1), (1, 0), (0, 1)) if big else ((1, 1),):
        o[up(*d)] = (*SHADE, 235)
    o[m] = np.dstack([c, np.full((160, 960), 255)]).astype(np.uint8)[m]
    return Image.fromarray(o)


def words():
    oath = re.search(r'LINEUP_NAME := "(.+?)"', (ROOT / "view/rules_screen.gd").read_text(encoding="utf-8")).group(1).upper()
    names, cuts, cells = [], [], []

    def add(name, im, wide):  # wide: how far the letters reach, for the blade under them
        box = im.getbbox()
        names.append(name)
        cuts.append(im.crop(box))
        cells.append([box[2] - box[0], box[3] - box[1], box[0] - 20, box[1] - 110, wide])
    z, gap = 36, 2  # air between the letters and, at the menu's 54 px a line, more than a letter's height between the lines
    for t in ("LOCAL PLAY", "CONQUEST", "TRAINING", "HOST", "JOIN", "ONLINE", "PROFILE", oath, "ON THIS SCREEN", "RANDOM MATCH", "FRIENDS"):
        add(t, word(t, z, "stone", gap), width(t, z, gap))
        add(t + "+", word(t, z + 4, "metal", gap), width(t, z + 4, gap))
    for t in ("ONLINE", "HOST", "JOIN"):
        add(t + "-", word(t, z, "dim", gap), width(t, z, gap))
    name = word("BLOODLINES", 30, "cream", 6)
    wide = width("BLOODLINES", 30, 6)
    sub = word("THE TEMPEST", 15, "cream", 2)
    name.alpha_composite(sub.crop((0, 60, 900, 136)), (46, 84))  # 24 px under the name
    d = ImageDraw.Draw(name)
    for a, b in ((0, 34), (46 + width("THE TEMPEST", 15, 2) + 12, wide)):
        d.line((20 + a, 128, 20 + b, 128), fill=(176, 156, 140, 200))
        d.line((21 + a, 129, 21 + b, 129), fill=(*SHADE, 190))
    add("NAME", name, wide)
    save("words", cuts, 1024, lambda at: {n: [*p, *c] for n, p, c in zip(names, at, cells)})


def shade():
    """The dark beside and below the words."""
    y, x = np.mgrid[:540, :960]
    a, u = 0.66 * np.clip((540 - x) / 400, 0, 1) ** 0.8, np.clip((y - 425) / 95, 0, 1)
    f = 0.88 * u * u * (3 - 2 * u)  # up from the foot without an edge
    a = (1 - (1 - a) * (1 - f)) * 40  # in flat tones, one woven into the next on the pixel grid
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
    a = np.floor(a + bayer[y % 4, x % 4]) / 40
    dark = np.dstack([np.full((540, 960, 3), (20, 11, 14), np.uint8), (a * 255).astype(np.uint8)])
    Image.fromarray(dark).save(OUT / "shade.png", optimize=True)
    print([(q.name, q.stat().st_size // 1024) for q in sorted(OUT.glob("*.png"))])


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    men()
    words()
    shade()

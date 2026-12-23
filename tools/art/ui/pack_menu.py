"""pack_menu.py: the pictures of the main menu (view/menu_scene.gd), art/ui/menu/: the Causeway from close by (plate.png), the shine on its wet stones (shine.png), the dark under the words (shade.png), the words in stone and in metal (words.png,
.json), the blade under the chosen one (blade.png),
and the few drawings of the fighters it shows, cut from their own sheets (men.png, .json): the menu loads no fighter's whole art.
Raw folders: V_causeway_sides.png, the title's drawing (as tools/art/stages/build_old3.py), which gives the colours; and causeway_deep.png, the
same place with a deeper deck.
A fighter drawn larger for the menu alone has his drawings in tools/art/ui/menu_<fighter>/, laid out as in art/frames/<fighter>/ (menu_knight.py).
Usage: python -B tools/art/ui/pack_menu.py <raw folder> <deep raw folder>   (again after a fighter's drawings changed; without folders only words and men)
"""
import functools
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "art/ui/menu"
CUT = 372, 122  # where the screen lies in the 1744 px wide drawing; the title shows the same drawing at 0.5928
BACK, EDGE = 430, 495  # the back and the front edge of the bridge's deck on the screen
SHOWN = {  # fighter: {animation: the drawings shown}
    "chief": {"idle": None, "victory": None},
    "huscarl": {"idle": None, "lose": None},
    "knight": {"idle": None},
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
    out = Image.new("RGBA", (wide, high))
    for im, p in zip(cuts, at):
        out.paste(im, p)
    out.save(OUT / (name + ".png"), optimize=True)
    (OUT / (name + ".json")).write_text(json.dumps(text(at), separators=(",", ":")), encoding="utf-8", newline="\n")
    print("%s: %d pieces, %d x %d, %d kB" % (name, len(cuts), wide, high, (OUT / (name + ".png")).stat().st_size // 1024))


def men():
    cuts, cells, anims, zooms = [], [], {}, {}
    for who, wanted in SHOWN.items():
        home = Path(__file__).parent / ("menu_" + who)
        home = home if home.is_dir() else ROOT / "art/frames" / who
        man = json.loads((home / (who + ".json")).read_text(encoding="utf-8"))
        sheets, zooms[who], seen = {}, man["zoom"], {}
        for anim, some in wanted.items():
            e = man["anims"][anim]
            ids = []
            for i in some or range(len(e["rects"])):
                r = tuple(e["rects"][i])
                if r not in seen:
                    s, x, y, w, h, ox, oy = r
                    if s not in sheets:
                        sheets[s] = Image.open(home / man["sheets"][s]).convert("RGBA")
                    dx, dy = (n / man["zoom"] for n in SHADOW)
                    box = min(ox, int(-dx)), min(oy, int(-dy)), max(ox + w, int(dx) + 1), max(oy + h, int(dy) + 1)
                    im = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]))
                    im.paste(sheets[s].crop((x, y, x + w, y + h)), (ox - box[0], oy - box[1]))
                    seen[r] = len(cuts)
                    cuts.append(im)
                    cells.append([im.width, im.height, -box[0], -box[1], oy + h])
                ids.append(seen[r])
            until = e["len"] if some is None else e["at"][len(ids)]
            anims["%s/%s" % (who, anim)] = {"cells": ids, "at": e["at"][:len(ids)], "len": until}
    save("men", cuts, 2048, lambda at: {"cells": [[*p, *c] for p, c in zip(at, cells)], "anims": anims, "zoom": zooms})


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


def blade(n, thick=3):
    """A thin blade n px long, its bright edge over a dark one, running out to a point on the right."""
    o = np.zeros((9, n, 4), np.uint8)
    for i in range(n):
        w = min(1, (n - i) / 125)
        h = thick * w
        o[4, i] = (*((255, 246, 220) if h > 0.55 else (226, 178, 110)), int(255 * min(1, 0.35 + w)))
        if h > 1.5:
            o[5, i] = 214, 158, 84, 255
        if h > 2.4:
            o[6, i] = 120, 72, 44, 255
        if h > 0.8:
            o[7 if h > 2.4 else 6 if h > 1.5 else 5, i] = (*SHADE, 190)
    return Image.fromarray(o)


def words():
    names, cuts, cells = [], [], []

    def add(name, im, wide):  # wide: how far the letters reach, for the blade under them
        box = im.getbbox()
        names.append(name)
        cuts.append(im.crop(box))
        cells.append([box[2] - box[0], box[3] - box[1], box[0] - 20, box[1] - 110, wide])
    for t, z in (("LOCAL PLAY", 42), ("SOLO", 42), ("TRAINING", 42), ("HOW TO PLAY", 42), ("HOST", 42), ("JOIN", 42), ("ONLINE", 28)):
        add(t, word(t, z, "stone"), width(t, z))
        add(t + "+", word(t, z + 4, "metal"), width(t, z + 4))
    add("ONLINE-", word("ONLINE", 28, "dim"), width("ONLINE", 28))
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
    blade(560).save(OUT / "blade.png", optimize=True)


def place(title, deep):
    sys.path.insert(0, str(ROOT / "tools/art/stages"))
    import build_old3 as old
    import build_maps6 as b
    far = Image.open(Path(title) / "V_causeway_sides.png").convert("RGB")
    im = Image.open(Path(deep) / "causeway_deep.png").convert("RGB").resize(far.size, Image.NEAREST)
    im = old.veiled(b.matched(im, far)).crop((*CUT, CUT[0] + 960, CUT[1] + 540)).filter(ImageFilter.UnsharpMask(1, 70, 4))
    flat = im.quantize(200, dither=0)
    flat.save(OUT / "plate.png", optimize=True)
    # over it: the wet stones' shine, rows BACK to EDGE, and the dark beside and below the words
    y, x = np.mgrid[:540, :960]
    p = np.asarray(flat.convert("RGB"), float)
    g = p.mean(axis=2)
    soft = np.asarray(Image.fromarray(g.astype(np.uint8)).filter(ImageFilter.BoxBlur(12)), float)
    k = np.clip((g - soft - 5) / 22, 0, 1) * np.clip(1 - np.abs(x - 560) / 420, 0, 1) ** 0.5
    k = np.round(k * 8) / 8
    shine = np.dstack([np.clip(p * 1.5 + 50, 0, 255), k * 160]).astype(np.uint8)
    shine[shine[..., 3] == 0] = 0
    Image.fromarray(shine[BACK:EDGE]).save(OUT / "shine.png", optimize=True)
    a, f = 0.62 * np.clip((470 - x) / 330, 0, 1) ** 0.8, 0.72 * np.clip((y - 494) / 24, 0, 1)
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
    if len(sys.argv) > 2:
        place(sys.argv[1], sys.argv[2])

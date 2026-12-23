"""pack_duel.py: the pieces a recorded title fight shows (build/duel_<pair>.json, tools/art/ui/record_duel.gd), cut from the fighters' and the
effects' own sheets into one small picture, art/ui/title/<pair>.png, with its .json: the title then loads no fighter's whole art.
Usage: python -B tools/art/ui/pack_duel.py [pair ...]
"""
import json
import re
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
FINE = 0.6  # the drawings finer than the game's px, kept at this: a little under what a 1920 px screen shows of men this small, and a third less to load
GAP = 3  # empty px round each piece: the light looks 2 px beside it
WIDE, HIGH = 2048, 2560  # the most a pair may be: tests/view/test_web_perf.gd
LOADED = re.compile(r"res://art/fx/((dyn|layers)/)?[^/]+$")  # the effects' sheets, which the game has read before its title: used as they are
SHADOW = 21, 5  # view px round the ground point kept free for the contact shadow


def cut(sheets, cell, texel=0.0):
    """One piece without its empty edges, no finer than `texel` view px a texel: (picture, ground x, ground y in it, view px a texel)."""
    path, x, y, w, h, gx, gy, zoom, lit = cell
    if path not in sheets:
        sheets[path] = Image.open(ROOT / path.removeprefix("res://")).convert("RGBA")
    im = sheets[path].crop((x, y, x + w, y + h))
    box = im.getbbox() or (0, 0, 1, 1)
    if lit:
        dx, dy = (s / zoom for s in SHADOW)
        box = min(box[0], int(gx - dx)), min(box[1], int(gy - dy)), max(box[2], int(gx + dx) + 1), max(box[3], int(gy + dy) + 1)
    im = im.crop(box)
    gx, gy = gx - box[0], gy - box[1]
    if zoom != 1.0:
        fine = min(FINE, zoom / texel) if texel else FINE
        size = max(1, round(im.width * fine)), max(1, round(im.height * fine))
        a = np.asarray(im, np.float32) / 255
        a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])  # no dark rim from the empty px
        a = np.dstack([np.asarray(Image.fromarray(a[..., c]).resize(size, Image.BOX)) for c in range(4)])
        a[..., :3] /= np.maximum(a[..., 3:], 1e-4)
        gx, gy, zoom = gx * size[0] / im.width, gy * size[1] / im.height, zoom / fine
        im = Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8), "RGBA")
    return im, gx, gy, zoom


def place_all(cuts):
    """Where each piece goes, the tallest first in rows, and how high that makes the picture."""
    at, x, y, row = [None] * len(cuts), GAP, GAP, 0
    for k in sorted(range(len(cuts)), key=lambda k: -cuts[k][0].height):
        im = cuts[k][0]
        if x + im.width + GAP > WIDE:
            x, y, row = GAP, y + row + GAP, 0
        at[k], x, row = (x, y), x + im.width + GAP, max(row, im.height)
    return at, y + row + GAP


def pack(pair):
    got = json.loads((ROOT / "build" / ("duel_%s.json" % pair)).read_text(encoding="utf-8"))
    sheets = {}
    old, new = got["cells"], [c for c in got["cells"] if not LOADED.match(c[0])]
    for texel in np.arange(0.6, 1.2, 0.02):  # the finest drawings give way first, and only until the pair fits
        cuts = [cut(sheets, c, texel) for c in new]
        at, high = place_all(cuts)
        if high <= HIGH:
            break
    assert high <= HIGH, "%s: %d px high even so: a shorter stretch" % (pair, high)
    out = Image.new("RGBA", (WIDE, high))
    for (im, *_), p in zip(cuts, at):
        out.paste(im, p)
    out.save(ROOT / "art/ui/title" / (pair + ".png"), optimize=True)
    # a finer piece is drawn larger by what it was made smaller: its scale is in the cell
    cells = [[*p, c[0].width, c[0].height, round(c[1], 1), round(c[2], 1), round(c[3], 4), round(c[3] / was[7], 4)] for c, p, was in zip(cuts, at, new)]
    place = iter(cells)
    cells = [[*c[1:7], 1, 1, c[0]] if LOADED.match(c[0]) else next(place) for c in old]
    text = json.dumps(got | {"cells": cells}, separators=(",", ":"))
    (ROOT / "art/ui/title" / (pair + ".json")).write_text(text, encoding="utf-8", newline="\n")
    print("%s: %d pieces, %d x %d, none finer than %.2f view px, %d kB and %d kB of text" % (pair, len(cells), WIDE, high, texel, (ROOT / "art/ui/title" / (pair + ".png")).stat().st_size // 1024, len(text) // 1024))


if __name__ == "__main__":
    for name in sys.argv[1:] or [p.stem.removeprefix("duel_") for p in sorted((ROOT / "build").glob("duel_*.json"))]:
        pack(name)

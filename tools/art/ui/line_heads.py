"""The small heads of a line-up match (view/line_row.gd): each art/ui/portraits/hud/<fighter>_head.png's first and third cell cut
to the head, with a dark rim. <fighter>_line.png: 28 x 26 in colour, the same in grey, then 37 x 35 for the fighter select.
python tools/art/ui/line_heads.py, after tools/art/ui/hud_heads.py."""
import glob
import os

import numpy as np
from PIL import Image, ImageFilter

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../art/ui/portraits/hud")
CELLS = ((0, 0, 28, 26), (2, 28, 28, 26), (0, 56, 37, 35))  # the head's cell, where it goes, how large


def spread(m):
    e = np.zeros_like(m)
    e[1:] |= m[:-1]
    e[:-1] |= m[1:]
    e[:, 1:] |= m[:, :-1]
    e[:, :-1] |= m[:, 1:]
    return e & ~m


for path in sorted(glob.glob(DIR + "/*_head.png")):
    sheet = Image.open(path).convert("RGBA")
    first = np.asarray(sheet.crop((0, 0, 100, 66)))[..., 3] > 40
    top = np.where(first.any(1))[0][0]
    high = 66 - top
    xs = np.where(first[top:top + int(high * 0.6)].any(0))[0]
    side = max(high * 0.98, min(xs[-1] - xs[0] + 3, high * 1.25))
    out = Image.new("RGBA", (93, 35))
    for cell, x, w, h in CELLS:
        mid, wide = (xs[0] + xs[-1]) / 2, side * w / h
        room = Image.new("RGBA", (300, 266))
        room.paste(sheet.crop((cell * 100, 0, cell * 100 + 100, 66)), (100, 100))
        box = (mid - wide / 2 + 100, 166 - side, mid + wide / 2 + 100, 166)
        head = room.convert("RGBa").transform((w * 4, h * 4), Image.EXTENT, box, Image.BICUBIC).resize((w, h), Image.BOX).convert("RGBA")
        r, g, b, a = head.split()
        rgb = Image.merge("RGB", (r, g, b)).filter(ImageFilter.UnsharpMask(1, 90, 0)).point(lambda v: min(255, int(v * 1.12 + 4)))
        m = np.asarray(a) > 105
        z = np.zeros((h, w, 4), np.uint8)
        z[..., :3] = np.asarray(rgb)
        z[..., 3] = m * 255
        z[spread(m)] = (20, 12, 12, 235)
        out.paste(Image.fromarray(z), (x, 0))
    out.save(path.replace("_head.png", "_line.png"), optimize=True)

"""The fighter select's words on a strip of the war banners' own cloth, hung on two ropes from the banners' poles.
Cut from art/ui/select/hold_left.png and lettered in Cinzel: python tools/art/ui/select_title.py -> hold_title.png, its place in camp.json."""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
DIR = os.path.join(ROOT, "art/ui/select")
WORDS = "CHOOSE YOUR FIGHTER"
WIDE, TOP, FOOT = 164, 37, 13  # the strip: px across, rows of the banner's head, rows of its foot
HANG = 48  # px of rope over it, from round the poles
AT = (398, 10)
THREAD = (214, 172, 104)

hold = Image.open(f"{DIR}/hold_left.png").convert("RGBA")
half = WIDE // 2


def piece(y, high):
    out = Image.new("RGBA", (WIDE, high))
    out.paste(hold.crop((19, y, 19 + half, y + high)), (0, 0))
    out.paste(hold.crop((379 - half, y, 379, y + high)), (half, 0))
    return out


img = Image.new("RGBA", (WIDE, HANG + TOP + FOOT))
img.paste(piece(41, TOP), (0, HANG))
img.paste(piece(207, FOOT), (0, HANG + TOP))
a = np.array(img).astype(float)
for k in range(6):  # the two pieces run into each other by dots
    y = HANG + TOP - 1 - k
    lower = np.array(piece(207 - 1 - k, 1)).astype(float)[0]
    dots = (np.arange(WIDE) * 5 + k * 3) % 7 >= k + 1
    a[y, dots] = lower[dots]
img = Image.fromarray(a.astype("uint8"))
d = ImageDraw.Draw(img)
for x0, x1 in ((9, 5), (WIDE - 11, WIDE - 7)):  # the ropes, from the poles' ends to its outer eyelets
    for y in range(HANG + 4):
        x = round(x0 + (x1 - x0) * y / (HANG + 3))
        d.point([(x - 1, y), (x + 2, y)], (16, 14, 18, 255))
        d.point([(x, y), (x + 1, y)], (92, 84, 78, 255) if (y + 0) % 4 < 2 else (58, 54, 56, 255))
font = ImageFont.truetype(os.path.join(ROOT, "art/ui/fonts/cinzel/Cinzel.ttf"), 12)
font.set_variation_by_axes([700])
mask = Image.new("L", img.size)
pen = ImageDraw.Draw(mask)
gap = -0.6
long = sum(font.getlength(c) + gap + 2 * (c == " ") for c in WORDS)
x = (WIDE - long) / 2
for c in WORDS:
    pen.text((round(x), HANG + 34), c, 255, font, anchor="ls")
    x += font.getlength(c) + gap + 2 * (c == " ")
m = np.array(mask) / 255.0
a = np.array(img).astype(float)
under = np.roll(np.roll(m, 1, 0), 1, 1)
for much, ink in ((under * 0.75, (20, 8, 12)), (m, THREAD)):
    grain = a[..., :3].sum(-1, keepdims=True) / 120.0  # the cloth's folds go on through the paint
    lit = np.array(ink) * (np.clip(0.82 + 0.18 * grain, 0.8, 1.15) if ink is THREAD else 1.0)
    w = (much * (a[..., 3] > 0))[..., None]
    a[..., :3] = a[..., :3] * (1 - w) + lit * w
Image.fromarray(a.clip(0, 255).astype("uint8")).save(f"{DIR}/hold_title.png", optimize=True)
places = json.load(open(f"{DIR}/camp.json"))
places["hold_title"] = list(AT)
json.dump(places, open(f"{DIR}/camp.json", "w", newline="\n"), separators=(",", ":"))

"""The Ronin's loose bits, one small sheet: art/fx/move/rn.png and its entries in art/fx/move/fx.json (run from the repo's root).
rn_core: the crescent of cut air his neutral special lets go, whole and then torn from behind, five drawings. rn_bits: a white
square, a feather in four turns, a flake of ash, a scale. When each shows and in what colours: content/move_fx.json."""
import json
import math
import random
import sys

from PIL import Image

PX = 0.4432  # art px a texel
HIGH, WIDE, BULGE = 62, 8, 15  # the crescent, art px
FRONT = 8  # art px its front runs ahead of the shot's place
BONE, STEEL, SLATE, DEEP, EMBER = (0xf1, 0xed, 0xe0), (0xb4, 0xbf, 0xc4), (0x6c, 0x7a, 0x85), (0x3e, 0x49, 0x53), (0xb8, 0x62, 0x34)
SMALL = [["##.", ".##", ".#."], [".##.", "####", ".##."]]  # ash, scale


def shreds(tall):
    """[first row, last row, how early it tears, its slant, ember]: strips of uneven height, the same in all five drawings"""
    dice, y, out = random.Random(11), 0, []
    while y < tall:
        high = dice.choice((1, 1, 1, 2, 2, 3, 4, 5))
        out.append((y, min(y + high, tall), dice.uniform(0.25, 1.25), dice.uniform(-0.08, 0.08), high < 3 and dice.random() < 0.3))
        y += high
    return out


def crescent(k):
    tall = round(HIGH / PX)
    im = Image.new("RGBA", (math.ceil((BULGE + WIDE) / PX) + 4, tall))
    p = im.load()
    for first, last, early, slant, ember in shreds(tall):
        gone = (0, 0.22, 0.5, 0.82, 1.1)[k] * early
        hole = k >= 2 and early > (0, 0, 1.1, 0.8, 0.45)[k]  # torn right through
        for y in range(first, last):
            u = (y + 0.5) / tall * 2 - 1
            front = (BULGE * (1 - u * u) + WIDE) / PX
            thick = WIDE * (1 - abs(u)) ** 0.8 / PX + 1.5
            for i in range(int(thick)):
                deep = i / thick
                if hole or deep > 1 - gone + slant * (y - first) * (k > 0):
                    continue
                c = BONE if deep < 0.2 else STEEL if deep < 0.42 else SLATE if deep < 0.72 else DEEP
                p[int(front - i), y] = (EMBER if ember and 0.36 < deep < 0.6 else c) + (255,)
    return im


def feather(turn):
    im = Image.new("RGBA", (17, 17))
    for y in range(17):
        for x in range(17):
            along = (x - 8) * math.cos(turn) + (y - 8) * math.sin(turn)
            across = (y - 8) * math.cos(turn) - (x - 8) * math.sin(turn)
            u = (along + 8) / 16  # 0: the quill, 1: the tip
            if 0 <= u <= 1 and abs(across) <= (0.6 if u < 0.2 else 3.1 * math.sin(math.pi * min(u * 1.1 - 0.1, 1)) ** 0.6 - 0.3 * (across > 0)):
                im.putpixel((x, y), ((150, 150, 150) if abs(across) < 0.6 else (255, 255, 255)) + (255,))
    return im.crop(im.getbbox())


def shape(rows):
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c == "#":
                im.putpixel((x, y), (255, 255, 255, 255))
    return im


def main():
    cores = [crescent(k) for k in range(5)]
    bits = [shape(["####"] * 4)] + [feather(math.radians(t)) for t in (-20, 30, 75, 130)] + [shape(r) for r in SMALL]
    sheet = Image.new("RGBA", (sum(c.width + 1 for c in cores), cores[0].height + 20))
    rects, x = {"rn_core": [], "rn_bits": []}, 0
    for c in cores:
        sheet.paste(c, (x, 0))
        rects["rn_core"].append([x, 0, c.width, c.height, round(FRONT / PX) - c.width, -c.height // 2])
        x += c.width + 1
    x = 0
    for b in bits:
        sheet.paste(b, (x, cores[0].height + 1))
        rects["rn_bits"].append([x, cores[0].height + 1, b.width, b.height, -b.width // 2, -b.height // 2])
        x += b.width + 1
    sheet.save("art/fx/move/rn.png", optimize=True)
    text = open("art/fx/move/fx.json", encoding="utf-8", newline="").read()
    end = "\r\n" if "\r\n" in text else "\n"
    text = [r for r in text.split(end) if not r.lstrip().startswith(('"rn_bits"', '"rn_core"'))]
    at = text.index(' "fx": {') + 1
    for name, r in rects.items():
        e = {"file": "rn.png", "anchor": [0, 0], "cell": [1, 1], "frames": len(r), "rows": 1, "px": PX, "who": "ronin", "rects": r}
        text.insert(at, '  "%s": %s,' % (name, json.dumps(e, separators=(",", ":"))))
    text = end.join(text)
    json.loads(text)
    open("art/fx/move/fx.json", "w", encoding="utf-8", newline="").write(text)


sys.exit(main())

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
BONE, STEEL, SLATE = (0xf6, 0xf3, 0xe8), (0xc6, 0xce, 0xd0), (0x7d, 0x8b, 0x95)
SMALL = [["##.", ".##", ".#."], [".##.", "####", ".##."]]  # ash, scale


def crescent(k):
    tall = round(HIGH / PX)
    im = Image.new("RGBA", (math.ceil((BULGE + WIDE) / PX) + 4, tall))
    p = im.load()
    for y in range(tall):
        u = (y + 0.5) / tall * 2 - 1
        front = (BULGE * (1 - u * u) + WIDE) / PX
        thick = WIDE * (1 - abs(u)) ** 0.8 / PX + 1.5
        gone = (0, 0.15, 0.45, 0.8, 1.15)[k] * (0.4 + 0.9 * random.Random(y // 2 * 7 + 1).random())
        for i in range(int(thick)):
            deep = i / thick
            if deep <= 1 - gone and random.Random(y // 2 * 991 + i // 3).random() >= (0, 0.08, 0.25, 0.45, 0.7)[k]:
                p[int(front - i), y] = (BONE if deep < 0.3 else STEEL if deep < 0.6 else SLATE) + (255,)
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
    text = [r for r in text.split(end) if not r.lstrip().startswith('"rn_')]
    at = text.index(' "fx": {') + 1
    for name, r in rects.items():
        e = {"file": "rn.png", "anchor": [0, 0], "cell": [1, 1], "frames": len(r), "rows": 1, "px": PX, "who": "ronin", "rects": r}
        text.insert(at, '  "%s": %s,' % (name, json.dumps(e, separators=(",", ":"))))
    text = end.join(text)
    json.loads(text)
    open("art/fx/move/fx.json", "w", encoding="utf-8", newline="").write(text)


sys.exit(main())

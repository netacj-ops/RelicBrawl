"""The menus' cloth and coin, drawn from code: art/ui/menu/cloth.png (the START ribbon, one piece of crimson cloth with soft
folds, frayed ends and a stitched gold edge) and art/ui/menu/stock.png (a stock: a struck coin with the tower on it, worn at the
rim, the fire's light on its right side), art/ui/menu/letters.png (the small letters of every menu, view/pixel_letters.gd: strokes two
dots wide; upper row the letters, lower row their dark edge) and the long cloth of a ribbon across the screen. A dot of any is 1.5 view px: whole pixels at 720p and 1080p.
python tools/art/ui/menu_kit.py [folder]"""
import sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "art/ui/menu"
RNG = np.random.default_rng(7)


def ramp(cols, v):
    """v 0..1 to the nearest of the hex colours, dithered a little so that no band shows."""
    c = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in cols], float)
    y, x = np.indices(v.shape)
    bayer = np.array([[0, 2], [3, 1]])[y % 2, x % 2] / 4.0 - 0.375
    return c[np.clip(np.round(v * (len(cols) - 1) + bayer * 0.7), 0, len(cols) - 1).astype(int)]


def smooth(n, step):
    """Soft noise along a line."""
    k = RNG.random(n // step + 3)
    x = np.arange(n) / step
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return k[i] * (1 - f) + k[i + 1] * f


def cloth(w=296, h=36):
    y, x = np.indices((h, w)).astype(float)
    top = 4 + np.round(1.6 * np.sin(np.arange(w) / 47.0 + 0.6) + 0.8 * np.sin(np.arange(w) / 19.0))
    low = h - 5 + np.round(1.6 * np.sin(np.arange(w) / 47.0 + 0.2) + 0.8 * np.sin(np.arange(w) / 21.0 + 1.0))
    u = (y - top) / (low - top)
    lean = x + (u - 0.5) * 16 + 3 * np.sin(u * 3.0)
    folds = np.interp(lean, np.arange(w), 0.55 * smooth(w, 26) + 0.3 * smooth(w, 11) + 0.15 * smooth(w, 5))
    slope = np.gradient(folds, axis=1) * 9
    v = 0.40 + 0.55 * (folds - 0.5) + slope * 0.55 + 0.16 * (0.45 - u) - 0.55 * np.clip(np.abs(u - 0.5) * 2 - 0.72, 0, 1)
    v += 0.02 * ((x + y) % 2)  # the weave
    rgb = ramp(["2a060d", "420a14", "5a0f1a", "721420", "8b1a27", "a5232f", "bf3239", "d5494a"], np.clip(v, 0, 1))
    gold = np.clip(0.52 + 0.7 * (folds - 0.5) + slope * 0.7, 0, 1)
    metal = ["5c3413", "8f5a22", "c08a3c", "e6bd66", "fbe8ae"]
    for edge, way in ((top, 1), (low, -1)):
        for d, dark in ((0, 0.0), (1, 0.18)):
            on = np.round(y) == np.round(edge + way * d)
            rgb[on] = ramp(metal, np.clip(gold - dark, 0, 1))[on]
        rgb[np.round(y) == np.round(edge + way * 2)] *= 0.55  # the hem's shadow
        stitch = (np.round(y) == np.round(edge + way * 4)) & (x % 5 < 3)
        rgb[stitch] = ramp(metal, np.clip(gold - 0.12, 0, 1))[stitch]
    a = (y >= top) & (y <= low)
    for left in (True, False):  # frayed: every thread ends where it likes, bundles together, a few long ones
        ends = np.round(9 * np.repeat(RNG.random(h // 3 + 1), 3)[:h] + 5 * RNG.random(h) + 4 * np.abs(np.arange(h) / h - 0.5))
        for row in RNG.choice(np.arange(6, h - 6), 4, replace=False):
            ends[row] = 0
        away = x if left else w - 1 - x
        a &= away >= ends[:, None]
        rgb[(away < 20) & (away - ends[:, None] < 4)] *= 0.72
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = np.clip(rgb, 0, 255)
    img[..., 3] = a * 255
    return shadowed(img)


def shadowed(img):
    """A dark edge of one dot round it, as round the letters."""
    a = img[..., 3] > 0
    p = np.pad(a, 1)
    round_ = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    img[round_ & ~a] = (20, 10, 12, 230)
    return img


TOWER = """
#.##.##.#
#########
#########
.#######.
.#######.
.##...##.
.##...##.
.##...##.
.##...##.
#########
"""


def coin(n=26):
    y, x = np.indices((n, n)).astype(float)
    c = (n - 1) / 2
    r = np.hypot(x - c, y - c)
    ang = np.arctan2(y - c, x - c)
    R = 11.9 - 0.9 * ((np.abs(ang - 0.9) < 0.12) | (np.abs(ang + 2.2) < 0.16))  # two nicks in the rim
    side = ((x - c) * 0.8 + (y - c) * 0.45) / 12  # the fire burns to the right and a little lower
    v = 3.0 + 1.1 * side  # the field
    rim = r > R - 2.1
    v[rim] = 4.6 + 1.6 * side[rim]
    groove = (r > R - 3.1) & ~rim
    v[groove] = 1.6 - 0.8 * side[groove]
    figure = np.zeros((n, n), bool)
    for j, row in enumerate(TOWER.split()):
        for i, ch in enumerate(row):
            figure[8 + j, 9 + i - (0 if n % 2 else 1)] = ch == "#"
    cast = np.roll(figure, (-1, -1), (0, 1)) & ~figure  # relief: dark on the side away from the light
    v[cast] = 1.0
    v[figure] = 4.6
    v[figure & ~np.roll(figure, (0, -1), (0, 1))] = 6.0  # its right edges catch it
    cols = ["4a2a12", "744619", "9a6826", "bb8535", "d8a64c", "efc874", "fff0bd"]
    rgb = np.array([[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in cols], float)[np.clip(np.round(v), 0, 6).astype(int)]
    img = np.zeros((n, n, 4), np.uint8)
    img[..., :3] = rgb
    img[..., 3] = (r <= R) * 255
    return shadowed(img)


GLYPHS = """A .####.|######|##..##|##..##|##..##|######|######|##..##|##..##|##..##
B #####.|######|##..##|##..##|#####.|#####.|##..##|##..##|######|#####.
C .####.|######|##..##|##....|##....|##....|##....|##..##|######|.####.
D #####.|######|##..##|##..##|##..##|##..##|##..##|##..##|######|#####.
E ######|######|##....|##....|#####.|#####.|##....|##....|######|######
F ######|######|##....|##....|#####.|#####.|##....|##....|##....|##....
G .####.|######|##..##|##....|##.###|##.###|##..##|##..##|######|.####.
H ##..##|##..##|##..##|##..##|######|######|##..##|##..##|##..##|##..##
I ##|##|##|##|##|##|##|##|##|##
J ....##|....##|....##|....##|....##|....##|....##|##..##|######|.####.
K ##..##|##..##|##.##.|##.##.|####..|####..|##.##.|##.##.|##..##|##..##
L ##...|##...|##...|##...|##...|##...|##...|##...|#####|#####
M ##....##|###..###|########|########|##.##.##|##.##.##|##....##|##....##|##....##|##....##
N ##..##|###.##|###.##|######|######|##.###|##.###|##..##|##..##|##..##
O .####.|######|##..##|##..##|##..##|##..##|##..##|##..##|######|.####.
P #####.|######|##..##|##..##|######|#####.|##....|##....|##....|##....
Q .####.|######|##..##|##..##|##..##|##..##|##..##|##.###|######|.#####
R #####.|######|##..##|##..##|######|#####.|####..|##.##.|##..##|##..##
S .####.|######|##..##|##....|#####.|.#####|....##|##..##|######|.####.
T ######|######|..##..|..##..|..##..|..##..|..##..|..##..|..##..|..##..
U ##..##|##..##|##..##|##..##|##..##|##..##|##..##|##..##|######|.####.
V ##..##|##..##|##..##|##..##|##..##|##..##|##..##|.####.|.####.|..##..
W ##....##|##....##|##....##|##....##|##.##.##|##.##.##|########|########|###..###|##....##
X ##..##|##..##|##..##|.####.|..##..|..##..|.####.|##..##|##..##|##..##
Y ##..##|##..##|##..##|##..##|.####.|.####.|..##..|..##..|..##..|..##..
Z ######|######|....##|...##.|...##.|..##..|.##...|##....|######|######
0 .####.|######|##..##|##..##|##..##|##..##|##..##|##..##|######|.####.
1 .##|###|###|.##|.##|.##|.##|.##|.##|.##
2 .####.|######|##..##|....##|...###|..###.|.###..|###...|######|######
3 #####.|######|....##|....##|.####.|.####.|....##|....##|######|#####.
4 ...###|..####|..####|.##.##|.##.##|##..##|######|######|....##|....##
5 ######|######|##....|#####.|######|....##|....##|##..##|######|.####.
6 .####.|#####.|##....|##....|#####.|######|##..##|##..##|######|.####.
7 ######|######|....##|....##|...##.|...##.|..##..|..##..|..##..|..##..
8 .####.|######|##..##|##..##|.####.|.####.|##..##|##..##|######|.####.
9 .####.|######|##..##|##..##|######|.#####|....##|....##|.#####|.####.
? .####.|######|##..##|....##|...###|..###.|..##..|......|..##..|..##..
! ##|##|##|##|##|##|##|..|##|##
- ....|....|....|....|####|####|....|....|....|....
. ..|..|..|..|..|..|..|..|##|##|
' ##|##|##|..|..|..|..|..|..|..
: ..|..|..|##|##|..|..|##|##|..
, ...|...|...|...|...|...|...|.##|.##|##.
/ ....##|....##|...##.|...##.|..##..|..##..|.##...|.##...|##....|##....
% ##...##|##..##.|....##.|...##..|...##..|..##...|..##...|.##....|.##..##|##...##
+ ......|......|..##..|..##..|######|######|..##..|..##..|......|......
( .##|##.|##.|##.|##.|##.|##.|##.|##.|.##
) ##.|.##|.##|.##|.##|.##|.##|.##|.##|##.
" ##.##|##.##|##.##|.....|.....|.....|.....|.....|.....|.....
= ......|......|######|######|......|......|######|######|......|......
& .###..|####..|##.##.|.###..|.###..|#####.|##.###|##.##.|######|.###.#
< ...##|..###|.###.|###..|##...|##...|###..|.###.|..###|...##
> ##...|###..|.###.|..###|...##|...##|..###|.###.|###..|##...
← ........|...##...|..##....|.##.....|########|########|.##.....|..##....|...##...|........
→ ........|...##...|....##..|.....##.|########|########|.....##.|....##..|...##...|........
↑ ...##...|..####..|.######.|##.##.##|...##...|...##...|...##...|...##...|...##...|...##...
↓ ...##...|...##...|...##...|...##...|...##...|...##...|##.##.##|.######.|..####..|...##...
✚ ...##...|...##...|...##...|########|########|########|########|...##...|...##...|...##...
× ........|##....##|###..###|.######.|..####..|..####..|.######.|###..###|##....##|........
○ ..####..|.######.|###..###|##....##|##....##|##....##|##....##|###..###|.######.|..####..
□ ........|########|########|##....##|##....##|##....##|##....##|########|########|........
△ ........|...##...|...##...|..####..|..#..#..|.##..##.|.#....#.|##....##|########|########"""


def letters():
    """Cells of 12 x 12 dots, a letter from dot (1, 1) on; prints the two constants of view/pixel_letters.gd."""
    all_ = [(line[0], line[2:].strip("|").split("|")) for line in GLYPHS.split("\n")]
    img = np.zeros((24, 12 * len(all_), 4), np.uint8)
    for k, (_, rows) in enumerate(all_):
        assert len(rows) == 10 and len({len(r) for r in rows}) == 1, rows
        on = np.zeros((14, 14), bool)
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                on[2 + j, 2 + i] = c == "#"
        wide = on.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                wide |= np.roll(on, (dy, dx), (0, 1))
        img[:12, 12 * k:12 * k + 12][on[1:13, 1:13]] = 255
        img[12:, 12 * k:12 * k + 12][wide[1:13, 1:13]] = 255
    print("".join(c for c, _ in all_))
    print("".join(str(len(r[0])) for _, r in all_))
    return img


for name, img in (("cloth", cloth()), ("cloth_long", cloth(640)), ("stock", coin()), ("letters", letters())):
    Image.fromarray(img).save(f"{OUT}/{name}.png")

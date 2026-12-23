"""The sickle on its flying chain in the Shinobi's side special, put into art/frames/shinobi/chain.json and chain.png after shinobi.py has
made them (it calls this): python -B tools/art/atlas/shinobi_specials.py
The drawn sickle turns as it flies, the chain ends in the ring on its handle and whips, and only a glint follows its point (the owner,
23 Dec 2026: "the sickle and the chain are detached, and the sickle looks a little stiff"). Places in texels from his ground point."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.interpolate import CubicSpline

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), "D:/RelicBrawl-work/redesigns/shinobi/clip_programs"]
import pack  # noqa: E402

GROUND, CANVAS = (360, 400), (760, 460)
FAR = (264, -98)
# Its middle on the way out, over the ground and from the air (flatter: a foe there is often lower), and back along the floor or straight to him.
OUT, OUT_AIR = (CubicSpline((0, 3, 6, 9, 11), way) for way in (((60, -158), (145, -180), (232, -174), (286, -130), FAR),
                                                              ((72, -138), (148, -148), (238, -140), (288, -104), (272, -88))))
SNAP = (0, .4, 1.1, 2.8, 5.0, 7.2, 8.8, 9.8, 10.5, 10.9, 11, 11)       # how far along on each frame: slow, then it snaps out and hangs
TURN = (120, 100, 55, 10, -20, -34, -24, -4, -14, -2, -10, -5)      # which way its head points, degrees: the blade leads, swings through, trembles
HOLDS = {"sspecial": ((20, (20, -155)), (22, (92, -118)), (24, (60, -105)), (32, (65, -82)), (37, (70, -72)), (42, (38, -73)), (47, (15, -128))),
         "throw_air": ((20, (23, -178)), (23, (93, -125)), (35, (35, -148))),
         "reel": ((0, (78, -108)), (3, (68, -108)), (6, (17, -90)), (8, (-40, -120)), (11, (-25, -80)), (14, (-25, -72)), (16, (-32, -12))),
         "reel_air": ((0, (60, -130)), (4, (22, -107)), (8, (-35, -85)))}     # his hand on the chain, from which frame
FISTS = {1: (-60, -85), 2: (-55, -93), 3: (-15, -180), 4: (-24, -180), 5: (-40, -52), 6: (-30, -103), 7: (28, -78)}   # the same in sb_upper
UPPER = (2, 1, 1, 5, 5, 4, 4)       # ticks of its drawings until the sickle is in his hand again
RISE = lambda q: float(np.interp(q, (0, 2, 4, 8, 13, 18, 22), (0, 2, 22, 62, 70, 38, 0)))      # his hop in it; the moves file's vy
TURNS = 24                          # so many drawn turns of the sickle, 15 degrees apart
RING, ROOT, POINT = (-48, -17), (38, -16), (30, 25)      # on the sickle lying level, from its middle: the ring on its handle, where the blade begins, its point


def fly(q: int, air: bool = False) -> np.ndarray:
    """Its middle on frame q of the flight; at full reach it trembles."""
    q = min(q, 11)
    return (OUT_AIR if air else OUT)(SNAP[q]) + ((0, 0) if q < 8 else (3 * (-1) ** q, 2 * (-1) ** q))


def turned(deg: float) -> int:
    return round(deg / 360 * TURNS) % TURNS


def spun(p, deg: float) -> np.ndarray:
    r = np.radians(deg)
    return np.array([p[0] * np.cos(r) + p[1] * np.sin(r), p[1] * np.cos(r) - p[0] * np.sin(r)])


def on_it(p, deg: float) -> np.ndarray:
    """Where a place on the sickle lies from its middle, as it is drawn: in one of its turns."""
    return spun(p, turned(deg) * 360 / TURNS)


def pieces() -> list[Image.Image]:
    """The drawn sickle turned all round before it is brought to size, so its px stay clean; its middle is the picture's."""
    import mc
    im = mc.man("p_fang_01")[0].convert("RGBA")
    im = im.crop(im.getbbox())
    side = 2 * int(np.hypot(*im.size) / 2 + 9)
    n = 2 * round(side * 0.235 / 2)
    big = Image.new("RGBA", (side, side))
    big.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    out = []
    for k in range(TURNS):
        a = np.asarray(big.rotate(k * 360 / TURNS, Image.NEAREST)).astype(float)
        a[..., :3] *= a[..., 3:] / 255
        g = np.dstack([np.asarray(Image.fromarray(a[..., i].astype("float32")).resize((n, n), Image.BOX)) for i in range(4)])
        g[..., :3] /= np.maximum(g[..., 3:], 2) / 255
        g[..., 3] = (g[..., 3] > 127) * 255
        out.append(Image.fromarray(g.clip(0, 255).astype("uint8")))
    return out


def glint(way: list, big: int = 2) -> Image.Image | None:
    """What the blade's point leaves for three frames: a thin line of light that breaks up into grains of shadow. `way`: (middle, degrees) a frame."""
    if len(way) < 2:
        return None
    out = np.zeros((CANVAS[1], CANVAS[0], 4), np.uint8)
    grain = np.random.default_rng(7).random((CANVAS[1] // big + 1, CANVAS[0] // big + 1))
    for t in np.linspace(0, len(way) - 1, 220):
        i = min(int(t), len(way) - 2)
        at, deg = (np.array(way[i][n]) + (np.array(way[i + 1][n]) - way[i][n]) * (t - i) for n in (0, 1))
        old = 1 - t / (len(way) - 1)
        x, y = at + spun(POINT, float(deg)) + GROUND
        x, y = int(x) // big, int(y + old * 6) // big
        for dx, dy in ((0, 0),) if old < .3 else ((0, 0), (1, 1), (-1, 2)):
            if 0 <= x + dx < CANVAS[0] // big and 0 <= y + dy < CANVAS[1] // big and grain[y + dy, x + dx] > old * 1.1 - .2:
                tone = (232, 228, 240, 220) if old < .25 else (152, 143, 166, 170) if old < .6 else (112, 102, 128, 120)
                out[(y + dy) * big:(y + dy + 1) * big, (x + dx) * big:(x + dx + 1) * big] = tone
    return Image.fromarray(out)


def arc(t: float, a, b, h: float) -> np.ndarray:
    t = min(1, max(0, t))
    return np.array([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - 4 * h * t * (1 - t)])


def whirl(c: dict, page: Image.Image, images: list) -> None:
    """The force field: the ball let out, its wheel, he stands open. In the wheel the ball's trail of this tick and, thinner, those of a
    third and two thirds of a turn ago lie together: a closed ring at the game's speed."""
    def ring(rows: list) -> list:
        n, out, new = len(rows), [], {}
        for t in range(n):
            kinds = [rows[(t - k * n // 3) % n][7] for k in range(3)]
            if tuple(kinds) not in new:
                im = Image.new("RGBA", (460, 460))
                for k in (2, 1, 0):
                    x, y, w, h, ox, oy = c["trails"][kinds[k]][:6]
                    cut = np.asarray(page.crop((x, y, x + w, y + h))).copy()
                    if k:           # an older piece: open, every second px of it, then every fourth
                        yy, xx = np.indices(cut.shape[:2])
                        cut[((xx + yy) % 2 > 0) if k == 1 else ((xx + yy) % 2 + yy % 2 > 0), 3] = 0
                    cut = Image.fromarray(cut)
                    im.alpha_composite(cut, (round(230 + ox / 2), round(330 + oy / 2)))
                im.info.update(at=(230, 330), big=2)
                images.append(im)
                new[tuple(kinds)] = len(c["trails"]) + len(images) - 1
            out.append(rows[t][:7] + [new[tuple(kinds)]])
        return out

    a = c["anims"]
    wheel = ring(a["nb_whirl"])
    a["nspecial"] = a["nb_start"] + [wheel[k // 2] for k in range(24)] + wheel * 4 + a["nb_open"]
    air = ring(a["nb_air"])
    a["nspecial_air"] = [r[:7] + [-1] for r in a["nb_air"][:10]] + [air[(10 + k) % 16] for k in range(72)] + a["nb_aopen"] + [a["nb_aopen"][-1]] * 10


def main() -> None:
    out = pack.ROOT / "art/frames/shinobi"
    c = json.loads((out / "chain.json").read_text(encoding="utf-8"))
    page = Image.open(out / "chain.png").convert("RGBA")
    if "pieces" in c:       # run before: its own part goes
        page = page.crop((0, 0, page.width, c["own_from"]))
        c["trails"] = [t for t in c["trails"] if len(t) < 7]
    fangs = pieces()
    images: list = []

    def row(hand, at, deg, bow=(0, 0), way=(), foe=0, wave=0.0, phase=0.0) -> list:
        """`at`: the sickle's middle, `deg`: where its head points. The chain ends in the ring on its handle; `wave`: how far a wave on it swings out."""
        trail, im = -1, glint(list(way))
        if im is not None and im.getbbox():
            images.append(im)
            trail = len(c["trails"]) + len(images) - 1
        return [round(float(v), 1) for v in (*hand, *(np.array(at, float) + on_it(RING, deg)), *bow)] + [0, trail, turned(deg), foe, round(wave, 1), round(phase % 1, 2)]

    def held(move: str, t: int) -> tuple:
        return [p for w, p in HOLDS[move] if w <= t][-1]

    def throw(move: str, length: int, back: int, home) -> list:
        """Out in 12 frames, slack and whipping, tight at full reach; it touched nobody: `back` frames home, `home`(u) its middle and turn there."""
        way = [(fly(q, move == "throw_air"), TURN[q]) for q in range(12)] + [home((q + 1) / back) for q in range(back)]
        rows: list = [0] * length
        for q, (at, deg) in enumerate(way):
            loose = max(0, 1 - q / 8) if q < 12 else .35
            rows[20 + q] = row(held(move, 20 + q), at, deg, (0, 16 * loose), way[max(0, q - 3):q + 1], 0, 14 * loose if q < 12 else 7, q * .23)
        return rows

    def floor(u: float) -> tuple:       # it tumbles down, is dragged along the floor and flies up into his open hand
        x, y, deg = (float(np.interp(u, (0, .25, .5, .8, 1), v)) for v in ((264, 262, 180, 85, 20), (-98, -34, -30, -62, -160), (-5, -355, -368, -400, -270)))
        return np.array([x, y]), deg

    def straight(u: float) -> tuple:
        return arc(u, (272, -92), (45, -178), 6), -10 - 280 * u

    def hung(move: str, length: int) -> list:
        """The blade sits behind the foe's shoulder, the handle points at him who pulls; each new pull shakes it."""
        rows = []
        for q in range(length):
            since = q - [w for w, _ in HOLDS[move] if w <= q][-1]
            shake = (12, -8, 4)[since] if since < 3 else 0
            rows.append(row(held(move, q), (-14, -118 + shake / 3), shake - 6, (0, 0), (), 1, (9, 5, 2)[since] if since < 3 else 0, since * .3))
        return rows

    def home(first: int, n: int, a, h: float, rise) -> list:
        """The uppercut, from its drawing `first`: the sickle comes round over him, turning, into his hand."""
        drawn = [k for k, t in enumerate(UPPER[first - 1:], first) for _ in range(t)]
        way = [(arc((q - 1) / n, a, (30, -165), h) + (0, rise(q)), -6 + 456 * min(1, q / n)) for q in range(len(drawn))]
        return [row(FISTS[k], *way[q], (-10, 14), way[max(0, q - 3):q + 1], 0, 6, q * .2) for q, k in enumerate(drawn)]

    c["anims"]["sspecial"] = throw("sspecial", 66, 19, floor)
    c["anims"]["reel"] = hung("reel", 18) + home(1, 21, (75, -110), 130, RISE) + [0] * 18
    c["anims"]["throw_air"] = throw("throw_air", 56, 6, straight)
    c["anims"]["reel_air"] = hung("reel_air", 14) + home(4, 18, (75, -120), 100, lambda q: 0.0) + [0] * 18
    # he holds one right under him: the chain straight down from his fists to that one's chest, the ball bound on it, jerked to either side
    fists = [f for n, *f in c["snared"] for _ in range(n)]
    c["anims"]["snare"] = [[*fists[q], 0, -120, 12 * (-1) ** (q // 4) if 8 <= q < 20 else 0, 0, 0, -1, -1, 1] for q in range(27)] + [0] * 31
    whirl(c, page, images)
    boxes = [im.getbbox() for im in images]
    cuts = [f.getbbox() for f in fangs]
    parts = [f.crop(b) for f, b in zip(fangs, cuts)] + [im.crop(b) for im, b in zip(images, boxes)]
    x, y, high, where = 0, page.height + 2, 0, {}
    for p in sorted(range(len(parts)), key=lambda i: -parts[i].height):
        if x + parts[p].width > page.width:
            x, y, high = 0, y + high + 2, 0
        where[p] = [x, y, *parts[p].size]
        x, high = x + parts[p].width + 2, max(high, parts[p].height)
    assert y + high + 2 <= 4096, "the chain's sheet is full"
    new = Image.new("RGBA", (page.width, y + high + 2))
    new.paste(page)
    for p, r in where.items():
        new.paste(parts[p], (r[0], r[1]))
    new.save(out / "chain.png")
    c["pieces"] = [where[k] + [round(float(v), 1) for v in np.array([(b[0] + b[2] - fangs[k].width) / 2, (b[1] + b[3] - fangs[k].height) / 2]) - on_it(RING, k * 360 / TURNS)]
                   for k, b in enumerate(cuts)]
    c["trails"] += [where[TURNS + k] + [(b[0] - im.info.get("at", GROUND)[0]) * im.info.get("big", 1), (b[1] - im.info.get("at", GROUND)[1]) * im.info.get("big", 1),
                    im.info.get("big", 1)] for k, (b, im) in enumerate(zip(boxes, images))]
    c["own_from"] = page.height
    (out / "chain.json").write_text("{\n" + ",\n".join(f" {json.dumps(k)}: {json.dumps(v)}" for k, v in c.items()) + "\n}\n", encoding="utf-8")
    print("the sickle's flight:", len(images), "shadows, sheet", new.size)


if __name__ == "__main__":
    main()

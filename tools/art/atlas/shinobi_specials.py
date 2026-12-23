"""The sickle on its flying chain in the Shinobi's side special, put into art/frames/shinobi/chain.json and chain.png after shinobi.py has
made them (it calls this): python -B tools/art/atlas/shinobi_specials.py
As in the clip the owner approved on 23 Dec 2026 (shinobi_build/special_clips2.py): four drawn pieces of the sickle, and the drawn
shadow X7 bent on the way it really flies, close behind the blade. Places in texels from his ground point."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), "D:/RelicBrawl-work/redesigns/shinobi/clip_programs"]
import pack  # noqa: E402

GROUND, CANVAS = (360, 400), (760, 460)
FAR = (302, -95)
FLIGHT = CubicSpline((0, 3, 6, 9, 11), ((70, -175), (165, -265), (265, -250), (325, -160), FAR))
FISTS = {1: (-60, -85), 2: (-55, -95), 3: (22, -76), 4: (32, -110), 5: (-40, -52), 6: (-30, -105), 7: (30, -78)}   # his hand in sb_upper
UPPER = (2, 1, 1, 5, 5, 4, 4)       # ticks of its drawings until the sickle is in his hand again
RISE = lambda q: float(np.interp(q, (0, 2, 4, 8, 13, 18, 22), (0, 2, 22, 62, 70, 38, 0)))      # his hop in it; the moves file's vy


def fly(q):
    return FLIGHT(min(q, 11))


def shrink(im: Image.Image, f: float) -> Image.Image:
    a = np.asarray(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    size = (max(1, round(im.width * f)), max(1, round(im.height * f)))
    g = np.dstack([np.asarray(Image.fromarray(a[..., i].astype("float32")).resize(size, Image.BOX)) for i in range(4)])
    g[..., :3] /= np.maximum(g[..., 3:], 2) / 255
    g[..., 3] = (g[..., 3] > 127) * 255
    out = Image.fromarray(g.clip(0, 255).astype("uint8"))
    return out.crop(out.getbbox())


def pieces() -> list[tuple[Image.Image, tuple]]:
    """The sickle turned four ways, and where its middle lies from the end of the chain."""
    import mc
    a, b = (shrink(mc.man(n)[0], 0.235) for n in ("p_fang_01", "p_fang_03"))
    return [(a, (a.width / 2 - 6, 0)), (b, (0, 0)), (a.transpose(Image.FLIP_LEFT_RIGHT), (6 - a.width / 2, 0)), (b.transpose(Image.FLIP_TOP_BOTTOM), (0, 0))]


X7 = np.asarray(Image.open("C:/RelicBrawl-work2/fx_raw/X7_wake.png").convert("RGB")).astype(float)
X7 = np.dstack([np.minimum(X7, np.maximum(X7[..., 0], X7[..., 2])[..., None]), X7[..., 1] - np.maximum(X7[..., 0], X7[..., 2]) < 40])
MIDS, HALF = (138, 365, 543, 688), (105, 95, 65, 48)      # its four strips


def wake(q: float, off=(0, 0), life=5.5, end=11) -> Image.Image | None:
    a, b = max(0, q - life), min(q, end)
    if b - a < 0.4:
        return None
    way = np.array([fly(v) + off for v in np.linspace(a, b, 160)])
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(way, axis=0).T))])
    far = far[-1] - far
    gap = (26, 8, 30, 8)[int(q) // 2 % 4] if q < 9 else 26 if q <= end else 0       # it begins behind the blade
    if far[0] < gap + 45:
        return None
    i = 0 if q <= 6 else 1 if q <= 9 else 2 if q <= end else 3
    ys, xs = np.mgrid[0:CANVAS[1], 0:CANVAS[0]] + 0.5
    at = np.stack([xs - GROUND[0], ys - GROUND[1]], -1)
    d, k = cKDTree(way).query(at)
    t = np.gradient(way, axis=0)[k]
    o = at - way[k]
    side = np.sign(t[..., 0] * o[..., 1] - t[..., 1] * o[..., 0]) * d
    px, py = 1190 - (far[k] - gap) / (far[0] - gap) * 1080, MIDS[i] + side / 0.2
    ok = (d < 24) & (np.abs(py - MIDS[i]) < HALF[i]) & (k > 0) & (far[k] > gap)
    v = X7[py.clip(0, 767).astype(int), px.clip(0, 1375).astype(int)]
    return Image.fromarray(np.dstack([v[..., :3], v[..., 3] * ok * 255]).astype("uint8"))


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
    ends = [np.array([-x, -y]) for _, (x, y) in fangs]
    images: list = []

    def row(hand, at, k, bow=(0, 0), im=None, foe=0) -> list:
        """`at`: the sickle's middle."""
        trail = -1
        if im is not None and im.getbbox():
            images.append(im)
            trail = len(c["trails"]) + len(images) - 1
        return [round(float(v), 1) for v in (*hand, *(np.array(at, float) + ends[k % 4]), *bow)] + [0, trail, k % 4, foe]

    def throw(off, length: int, back: bool) -> list:
        rows: list = [0] * length
        off = np.array(off)
        for q in range(12):
            rows[20 + q] = row(np.array((80, -118) if q > 1 else (55, -150)) + off, fly(q) + off, q // 2 if q < 9 else 0, (0, -18 * (1 - q / 10)), wake(q, off))
        for q in range(19 if back else 0):      # it touched nobody: along the floor to him and up into his hand
            ts, vs = (0, 3, 6, 12, 15, 19), (FAR, (335, -22), (325, -20), (190, -20), (110, -70), (45, -125))
            hand = ((70, -80), (70, -70), (38, -72), (25, -85))[min(q // 5, 3)]
            rows[32 + q] = row(hand, [np.interp(q, ts, [v[n] for v in vs]) for n in (0, 1)], 0 if q < 13 else q // 2, (0, 14), wake(q + 11) if 0 < q < 5 else None)
        for q in range(0 if back else 9):       # in the air straight back to him
            rows[32 + q] = row((80, -110), arc(q / 9, np.array(FAR) + off, (75, -120), -8), q // 2, (0, 10))
        return rows

    def home(first: int, n: int, a, h: float, rise) -> list:
        """The uppercut, from its drawing `first`: the sickle comes round over him into his hand."""
        drawn = [k for k, t in enumerate(UPPER[first - 1:], first) for _ in range(t)]
        return [row(FISTS[k], arc((q - 1) / n, a, (40, -125), h) + (0, rise(q)), q // 2, (-10, 20)) for q, k in enumerate(drawn)]

    pull = ((0, (78, -110)), (3, (70, -110)), (6, (20, -90)), (8, (-40, -118)), (11, (-25, -80)), (14, (-25, -70)), (16, (0, -65)))
    c["anims"]["sspecial"] = throw((0, 0), 66, True)
    c["anims"]["reel"] = [row([p for w, p in pull if w <= q][-1], (-28, -95), 0, foe=1) for q in range(18)] + home(1, 21, (75, -110), 150, RISE) + [0] * 18
    c["anims"]["throw_air"] = throw((10, -10), 56, False)
    c["anims"]["reel_air"] = [row(((65, -130), (25, -105), (-35, -80), (-35, -80))[min(q // 4, 3)], (-28, -95), 0, foe=1) for q in range(14)] \
        + home(4, 18, (75, -120), 120, lambda q: 0.0) + [0] * 18
    whirl(c, page, images)
    boxes = [im.getbbox() for im in images]
    parts = [f for f, _ in fangs] + [im.crop(b) for im, b in zip(images, boxes)]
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
    c["pieces"] = [where[k] + [round(v, 1) for v in fangs[k][1]] for k in range(4)]
    c["trails"] += [where[4 + k] + [(b[0] - im.info.get("at", GROUND)[0]) * im.info.get("big", 1), (b[1] - im.info.get("at", GROUND)[1]) * im.info.get("big", 1),
                    im.info.get("big", 1)] for k, (b, im) in enumerate(zip(boxes, images))]
    c["own_from"] = page.height
    (out / "chain.json").write_text("{\n" + ",\n".join(f" {json.dumps(k)}: {json.dumps(v)}" for k, v in c.items()) + "\n}\n", encoding="utf-8")
    print("the sickle's flight:", len(images), "shadows, sheet", new.size)


if __name__ == "__main__":
    main()

"""The fighter select's scene cut from one look picture -> art/ui/select/<name>.png, until the drawn parts come; a drawn part
takes its place by file name (view/select_scene.gd draws each to a set size, so any resolution fits).
Run from the repo root:
  python -B tools/art/ui/select_pack.py scene <host.png> <folder of pixelfx fire/torch frames> <fire/brazier frames>
  python -B tools/art/ui/select_pack.py drawn <folder of the drawn parts: face_<id>.png 500 x 580, sky, army, hill, mist, coin, hand>
Everything drawn is brought down once, here, to the dots it is shown with: nothing is scaled softly in the game.
"""
import glob, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = pathlib.Path(__file__).resolve().parents[3] / "art/ui/select"
rng = np.random.default_rng(7)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(OUT / f"{name}.png", optimize=True)


def rgba(rgb, alpha):
    return np.dstack([rgb, alpha * 255.0])


def dither(v, steps):
    h, w = v.shape
    return np.floor(v * steps + np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]) / steps


def noise(w, h, cell_w, cell_h):  # smooth, and it joins its own left edge
    n = np.zeros((h, w)); amp = 1.0; total = 0.0
    for o in range(4):
        cx, cy = max(2, round(w / cell_w * 2 ** o)), max(2, round(h / cell_h * 2 ** o)) + 2
        g = rng.random((cy, cx)); x = np.arange(w) / w * cx; y = np.arange(h) / h * (cy - 1.001)
        xi, yi = x.astype(int), y.astype(int); fx, fy = x - xi, (y - yi)[:, None]
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a, b = g[yi][:, xi % cx], g[yi][:, (xi + 1) % cx]; c, d = g[yi + 1][:, xi % cx], g[yi + 1][:, (xi + 1) % cx]
        n += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy); total += amp; amp *= 0.5
    return n / total


def backdrop(host):
    big = Image.open(host).convert("RGB")
    im = np.asarray(big.resize((480, 268), Image.BOX)).astype(float)
    ys = np.arange(270)
    clean = np.median(im[:, 300:470], axis=1)  # right of the mist, over the army: the sky's own rows
    keys = [(0, clean[2]), (40, clean[30]), (72, clean[62]), (105, clean[70] * 1.12), (270, clean[70] * 0.9)]
    sky = np.stack([np.interp(ys, [k[0] for k in keys], [k[1][c] for k in keys]) for c in range(3)], -1)[:, None, :].repeat(480, 1)
    save(np.floor(sky / 5.0 + np.tile(BAYER, (68, 120))[:270, :480, None]) * 5.0, "sky")
    # the far army: what is darker than its row's sky
    a = im[68:108, 277:480]; row = np.percentile(a, 85, axis=1, keepdims=True)
    dark = (row - a).mean(-1); m = np.clip((dark - 7) / 9, 0, 1); m[34:] = np.maximum(m[34:], np.linspace(0.5, 1, 6)[:, None])
    m = np.concatenate([m[:, ::-1], m, m[:, ::-1]], 1)[:, 60:560]
    tone = np.array([44, 58, 82.0])
    for name in ["army", "army_up"]:
        b = np.zeros((56, 500)); b[16:] = m
        if name == "army_up":
            img = Image.fromarray((b * 255).astype("uint8")); d = ImageDraw.Draw(img)
            for x in range(6, 496, 7):
                x += int(rng.integers(-2, 3)); top = int(rng.integers(2, 16)); lean = int(rng.integers(-3, 4))
                d.line((x, 48, x + lean, top), fill=235); d.point((x + lean, top - 1), 235)
            b = np.asarray(img) / 255.0
        save(rgba(np.ones((56, 500, 3)) * tone, (b > 0.45) * 1.0), name)
    # a torn banner on its own: its pole's top and the cloth
    cloth = Image.new("L", (30, 22), 0); d = ImageDraw.Draw(cloth)
    d.polygon([(0, 1), (29, 4), (20, 8), (27, 12), (17, 14), (22, 19), (0, 16)], fill=255); c = np.asarray(cloth) / 255.0
    shade = 1.0 + 0.28 * np.sin(np.arange(30) * 0.55)[None, :, None]
    save(rgba(np.ones((22, 30, 3)) * np.array([58, 50, 72.0]) * shade, c), "banner")
    # the hill: the picture's right slope, its own mirror on the left
    part = im[104:185, 332:480].copy(); part[62:] = part[30:49]
    part = np.concatenate([part, part[:29:-1]], 0)[:120]
    strip = np.concatenate([part[:, ::-1], part, part[:, ::-1], part], 1)[:, 46:546]
    x = np.arange(500); ridge = 26 - 20 * np.abs((x - 230) / 250.0) ** 1.6 + 5 * noise(500, 2, 60, 2)[0] + 2 * noise(500, 2, 9, 2)[1]
    yy = np.arange(120)[:, None]
    rgb = strip * np.linspace(0.92, 0.3, 120)[:, None, None]
    rgb[rgb[..., 0] > rgb[..., 2] + 6] = [12, 16, 24]  # the bowls' stray embers
    save(rgba(rgb, (yy > ridge) * 1.0), "hill")
    # the wet rocks in front, the bowls painted out with the rock beside them
    f = np.asarray(big.resize((500, 279), Image.BOX)).astype(float)[164:].copy()
    for bx, by in [(88, 180), (195, 173), (308, 173), (416, 181)]:
        top, wide = by - 164 - 14, 30
        y0, y1 = max(top, 0), top + 40
        soft = np.clip(1.25 - np.hypot(np.linspace(-1, 1, y1 - y0)[:, None], np.linspace(-1, 1, 2 * wide)[None]) , 0, 0.25)[..., None] * 4
        patch = f[y0 + 34:y1 + 34, bx - wide + 30:bx + wide + 30][:, ::-1]
        f[y0:y1, bx - wide:bx + wide] = f[y0:y1, bx - wide:bx + wide] * (1 - soft) + patch * soft
    f[:26] *= np.linspace(0.4, 1, 26)[:, None, None]
    h = f.shape[0]
    edge = 12 + 5 * np.abs(np.linspace(-1, 1, 500)) ** 2 * -1 + 7 * noise(500, 2, 46, 2)[0] + 3 * noise(500, 2, 8, 2)[1]
    bowl = Image.open(host).convert("RGB").crop((184, 480, 300, 540)); b = np.asarray(bowl.resize((40, 21), Image.BOX)).astype(float)
    yy, xx = np.mgrid[0:21, 0:40]; inside = ((xx - 19.5) / 19.5) ** 2 + ((yy - 4.5) / 16.0) ** 2 < 1
    inside &= yy > 2
    fire = (b[..., 0] > 120) & (b[..., 2] < 170); b[fire] = [34, 26, 26]
    save(rgba(b, inside * 1.0), "bowl")


def mist():
    for k, (h, cell, low) in enumerate([(64, 230, 0.44), (72, 300, 0.42), (60, 260, 0.45)]):
        n = noise(640, h, cell, 26); env = np.sin(np.linspace(0, np.pi, h))[:, None] ** 1.3
        v = np.clip((n - low) * 3.0, 0, 1) * env
        tone = np.array([132, 152, 186.0]) * (0.86 + 0.24 * n[..., None])
        save(rgba(tone, dither(v, 7) * 0.8), f"mist_{k + 1}")


def light():  # white, its shape in the alpha: a soft disc and a thin ring, half a level of noise against bands
    y, x = np.mgrid[0:128, 0:128]; r = np.hypot(x - 63.5, y - 63.5) / 62.0
    disc = np.clip(1 - r, 0, 1) ** 2 * (1 + 0.6 * np.clip(1 - r, 0, 1)) / 1.6
    ring = np.exp(-((r - 0.84) / 0.05) ** 2) * (r < 1)
    a = np.concatenate([disc, ring], 1); a = np.floor(a * 255 + rng.random(a.shape) * (a > 0.002)) / 255
    save(rgba(np.full((128, 256, 3), 255.0), a), "light")


def fires(torch, brazier):
    def cut(folder, k, cx, foot, w, h):
        a = np.asarray(Image.open(sorted(glob.glob(folder + "/*.png"))[k]).convert("RGBA")).astype(float)[foot - h:foot, cx - w // 2:cx + w // 2].copy()
        smoke = (a[..., 0] - a[..., 2] < 60) & (a[..., :3].min(-1) < 200); a[smoke] = 0
        return a
    small = [cut(brazier, k * 9 + 3, 56, 100, 48, 64) for k in range(10)]
    ends = [cut(torch, k, 36, 66, 32, 44) for k in (12, 36)]
    save(np.concatenate(small, 1), "fire")
    tall = [cut(brazier, k, 56, 100, 48, 64) for k in (8, 20, 32, 44)]
    def pad(a):
        o = np.zeros((64, 48, 4)); o[20:, 8:40] = a; return o
    save(np.concatenate([pad(ends[0]), tall[0], tall[1], tall[2], tall[3], pad(ends[1])], 1), "fire_up")


def coin():  # an old iron coin: front, tilted, on edge, its back, on edge, tilted, lying; grey, the game gives it a player's colour
    S = 160; y, x = np.mgrid[0:S, 0:S]; dx, dy = x - 79.5, y - 79.5; r = np.hypot(dx, dy)
    wear = 1.5 * np.sin(np.arctan2(dy, dx) * 9) + 1.0 * np.sin(np.arctan2(dy, dx) * 23)
    def face(front):
        z = np.where(r < 76 + wear * 0.6, 3.0, 0); z = np.where(r < 63, 0.6, z)
        if front:
            e = Image.new("L", (S, S), 0); d = ImageDraw.Draw(e)
            d.pieslice((44, 34, 116, 106), 180, 360, fill=255); d.rectangle((44, 68, 116, 84), fill=255)  # helmet
            d.polygon([(44, 84), (62, 84), (68, 104), (52, 100)], fill=255); d.polygon([(116, 84), (98, 84), (92, 104), (108, 100)], fill=255)
            d.rectangle((76, 78, 84, 100), fill=255); d.rectangle((52, 74, 74, 80), fill=0); d.rectangle((86, 74, 108, 80), fill=0)
            d.arc((36, 20, 124, 112), 205, 335, fill=255, width=9)
            z += np.asarray(e.filter(ImageFilter.GaussianBlur(1.2))) / 255.0 * 2.2
        else:
            z += (np.abs(r - 40) < 4) * 1.6
        z = np.asarray(Image.fromarray(np.clip(z * 40, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2))).astype(float) / 40.0
        gy, gx = np.gradient(z); lum = 150 + 260 * (-gx - gy * 1.2) * 1.0 - dy * 0.35 + 5 * noise(S, S, 20, 20)
        lum = np.where((r < 63) & (z < 1.2), lum * 0.72, lum)
        return np.clip(lum, 26, 250), r < 76 + wear * 0.6
    out = []
    for front, tall, thick in [(1, 1.0, 0), (1, 0.72, 4), (1, 0.12, 9), (0, 0.9, 2), (0, 0.12, 9), (1, 0.66, 5), (1, 0.5, 7)]:
        lum, m = face(front)
        fl = Image.fromarray(np.dstack([lum, lum, lum, m * 255]).astype("uint8")).resize((38, max(3, round(38 * tall))), Image.BOX)
        t = np.asarray(fl).astype(float); t[..., 3] = (t[..., 3] > 127) * 255; o = np.zeros((40, 40, 4)); top = (40 - t.shape[0] - thick) // 2
        for k in range(thick, -1, -1):
            layer = t.copy()
            if k: layer[..., :3] = 74 if k < thick else 40
            at = o[top + k:top + k + t.shape[0], 1:39]; on = layer[..., 3] > 0; at[on] = layer[on]
        a = o[..., 3] > 0; p = np.pad(a, 1); rim = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~a
        o[rim] = [18, 14, 16, 255]; out.append(o)
    save(np.concatenate(out, 1), "coin")


def faces(folder):  # once down to the size they are shown at: a hard outline, soft only where the chest goes out
    for f in sorted(pathlib.Path(folder).glob("face_*.png")):
        if f.stem == "face_gladiator_new": continue  # until the new man can be played
        im = Image.open(f).convert("RGBa").resize((84, 97), Image.BOX).convert("RGBA"); a = np.asarray(im).astype(float).copy()
        hard = (a[..., 3] > 127) * 255.0; k = np.clip((np.arange(97) - 74) / 4, 0, 1)[:, None]
        inside = hard * np.minimum(1, a[..., 3].max(1) / 255.0)[:, None]  # a row's own fading, its outline hard
        a[..., 3] = hard * (1 - k) + np.minimum(inside + (a[..., 3] > 40) * a[..., 3] * (inside == 0), 255) * k
        save(a, f.stem)


def small(im, w, h, hard=True):  # averaged down, its outline hard
    a = np.asarray(im.convert("RGBa").resize((w, h), Image.BOX).convert("RGBA")).astype(float).copy()
    if hard: a[..., 3] = (a[..., 3] > 127) * 255
    return a


def drawn(folder):
    f = pathlib.Path(folder); pic = lambda n: Image.open(f / f"{n}.png").convert("RGBA")
    save(small(pic("sky"), 480, 270)[..., :3], "sky")
    for n in ["army", "army_up", "hill"]:
        a = pic(n); a = a.crop((0, a.getbbox()[1], a.width, a.height)); w, h = 500, round(a.height * 500 / a.width)
        if n != "hill":  # a spear is thinner than a dot: any dot it touches well is its own
            m = np.asarray(a.getchannel("A").resize((w, h), Image.BOX)) > 70; c = small(a, w, h, False); c[..., 3] = m * 255; save(c, n)
        else:
            save(small(a, w, h), n)
    for n, h in [("mist_1", 64), ("mist_2", 72), ("mist_3", 60)]:  # the bank twice, half a round apart: no gap where it joins itself
        a = small(pic(n), 640, h, False); b = np.roll(a[:, ::-1], 320, 1); u = np.maximum(a[..., 3:], b[..., 3:])
        rgb = (a[..., :3] * a[..., 3:] + b[..., :3] * b[..., 3:]) / np.maximum(a[..., 3:] + b[..., 3:], 1)
        save(np.dstack([rgb, u]), n)
    cells = []
    for n, box in [("coin", (28, 24, 1012, 755))] + [(f"coin_turn_{k}", None) for k in range(1, 7)]:
        a = pic(n); a = a.crop(box or a.getbbox()); w = 32 if n in ["coin", "coin_turn_6"] else round(a.width * 32 / 361)
        a = small(a, w, min(32, round(a.height * w / a.width))); a[..., :3] = np.clip((a[..., :3] - 20) * 1.55 + 14, 0, 250)
        o = np.zeros((32, 32, 4)); y, x = (32 - a.shape[0]) // 2, (32 - w) // 2; o[y:y + a.shape[0], x:x + w] = a; cells.append(o)
    save(np.concatenate(cells, 1), "coin")
    save(np.concatenate([small(pic(n), 62, 86) for n in ["hand_hold", "hand_let_go", "hand_hold_thumb"]], 1), "hand")


OUT.mkdir(parents=True, exist_ok=True)
if sys.argv[1] == "drawn":
    faces(sys.argv[2]); drawn(sys.argv[2])
else:
    backdrop(sys.argv[2]); mist(); light(); fires(sys.argv[3], sys.argv[4]); coin()

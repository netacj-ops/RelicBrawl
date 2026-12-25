"""The fighter select's pictures from the drawn parts -> art/ui/select/<name>.png (view/select_scene.gd, view/fighter_select.gd).
Run from the repo root:  python -B tools/art/ui/select_pack.py <folder of the drawn parts>
Everything is brought down once, here, to the dots it is shown with, and the place takes the main menu's red evening:
nothing is scaled softly or coloured in the game.
"""
import pathlib, sys
import numpy as np
from PIL import Image, ImageDraw
OUT = pathlib.Path(__file__).resolve().parents[3] / "art/ui/select"
rng = np.random.default_rng(7)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(OUT / f"{name}.png", optimize=True)


def rgba(rgb, alpha):
    return np.dstack([rgb, alpha * 255.0])


RAMP = np.array([[9, 6, 9], [32, 19, 23], [66, 39, 41], [112, 67, 62], [156, 110, 102.0]])  # the main menu's: near-black wine to grey-rose


def grade(a, gain, top=1.0):  # a picture's light alone, in the menu's colours; `top` holds its brightest down
    lum = np.clip((a[..., :3] @ [0.3, 0.55, 0.15]) / 255.0 * gain, 0, 1) * top * 4
    a[..., :3] = np.dstack([np.interp(lum, range(5), RAMP[:, c]) for c in range(3)])
    return a


def sky(im):  # its clouds over the menu's evening: dark wine, a dull red glow where the host stands (y 226 of 540)
    a = small(im, 480, 150)[..., :3]; lum = a.mean(-1); tex = np.clip(lum / np.maximum(lum.mean(1, keepdims=True), 4), 0.7, 1.35)
    ys = np.arange(270); keys = [(0, 15, 9, 13), (45, 36, 21, 26), (80, 70, 36, 38), (112, 146, 68, 55), (135, 112, 60, 54), (270, 60, 36, 38)]
    col = np.stack([np.interp(ys, [k[0] for k in keys], [k[c] for k in keys]) for c in (1, 2, 3)], -1)[:, None].repeat(480, 1)
    col[:150] *= tex[..., None]; x = np.abs(np.linspace(-1, 1, 480)); col *= (1 - 0.45 * x ** 2.5)[None, :, None]
    return np.floor(col / 4.0 + np.tile(BAYER, (68, 120))[:270, :480, None]) * 4.0


def banner():  # a torn one, its cloth alone
    cloth = Image.new("L", (30, 22), 0); d = ImageDraw.Draw(cloth)
    d.polygon([(0, 1), (29, 4), (20, 8), (27, 12), (17, 14), (22, 19), (0, 16)], fill=255); c = np.asarray(cloth) / 255.0
    save(rgba(np.ones((22, 30, 3)) * np.array([66, 28, 32.0]) * (1.0 + 0.28 * np.sin(np.arange(30) * 0.55)[None, :, None]), c), "banner")


def ribbon():  # READY TO FIGHT's: dark crimson cloth, thin gold edges, a little aslant, its ends torn
    W, H, C = 480, 21, 16; o = np.zeros((H, W, 4)); x = np.arange(W)
    fold = 1 + 0.13 * np.sin(x * 0.045) + 0.07 * np.sin(x * 0.13 + 1.7) + 0.05 * rng.normal(size=(C, W))
    fold *= np.array([1.0, 1.0, 1.12, 1.16, 1.12, 1.06, 1, 1, 1, 1, 0.96, 0.9, 0.84, 0.76, 1, 1])[:, None]
    rgb = np.array([96, 20, 28.0]) * fold[..., None]
    gold = 1 + 0.18 * np.sin(x * 0.09 + 0.6)
    for r, c in [(0, [236, 196, 120]), (1, [150, 98, 48]), (C - 2, [206, 154, 84]), (C - 1, [112, 68, 36])]:
        rgb[r] = np.array(c, float) * gold[:, None]
    for c in x:
        top = 3 - round(c / W * 2); o[top:top + C, c, :3] = rgb[:, c]; o[top:top + C, c, 3] = 255
        o[top + C:top + C + 2, c] = [8, 4, 6, 120]
    for r in range(H):  # tears: long and short threads
        for side in (0, 1):
            n = int(3 + 9 * abs(np.sin(r * 1.9 + side * 2)) + rng.integers(0, 3)); o[r, slice(0, n) if side == 0 else slice(W - n, W), 3] = 0
    save(o, "ribbon")


def stump():  # a stand-in for the painted one: bark in furrows, its cut face with rings; the fire is on its right
    W, H = 48, 32; o = np.zeros((H, W, 4)); y, x = np.mgrid[0:H, 0:W].astype(float); u = (x - 23.5) / 19
    foot = 27 + 3 * np.sqrt(np.clip(1 - u * u, 0, 1)); body = (abs(u) < 1 + 0.12 * np.clip((y - 22) / 8, 0, 1)) & (y > 8) & (y < foot)
    furrow = np.sin(x * 1.25 + 0.7 * np.sin(y * 0.4)) + 0.7 * np.sin(x * 2.9 + 1)
    v = 0.5 + 0.55 * np.clip(u, -1, 1) + 0.16 * furrow - 0.012 * (y - 10); o[body, :3] = (np.array([92, 52, 38.0]) * np.clip(v, 0.22, 1.5)[..., None])[body]; o[body, 3] = 255
    r = np.hypot((x - 23.5) / 18.6, (y - 8.5) / 6.6); top = r < 1
    ring = np.where(r > 0.86, 0.55, 1 + 0.16 * np.sin(r * 24 + 0.6 * np.sin(x))); ring[(abs(x - 23.5 - (y - 8.5) * 1.6) < 0.8) & (r < 0.8)] *= 0.6
    o[top, :3] = (np.array([150, 98, 66.0]) * (ring * (0.72 + 0.32 * u))[..., None])[top]; o[top, 3] = 255; save(np.dstack([np.floor(o[..., :3] / 9) * 9, o[..., 3]]), "stump")


def logs():  # a stand-in too: stones in a ring, charred logs across it, coals between
    im = Image.new("RGBA", (80, 30)); d = ImageDraw.Draw(im); d.ellipse((12, 12, 67, 26), fill=(34, 16, 16, 255))
    stone = lambda cx, cy, w, k: (d.ellipse((cx - w, cy - 4, cx + w, cy + 4), fill=(20, 13, 16, 255)), d.ellipse((cx - w + 1, cy - 4, cx + w - 1, cy + 2), fill=(int(74 * k), int(50 * k), int(46 * k), 255)), d.line((cx - w + 3, cy - 3, cx + w - 4, cy - 3), fill=(int(126 * k), int(78 * k), int(56 * k), 255)))
    for i in range(7): stone(16 + i * 8, 12 + (i % 2), 4, 0.8)
    for i in range(30): px, py = 24 + rng.integers(0, 32), 17 + rng.integers(0, 6); d.point((px, py), fill=[(250, 150, 50, 255), (214, 74, 26, 255), (140, 34, 22, 255)][i % 3])
    for a, b in [((17, 21), (56, 12)), ((63, 21), (25, 12)), ((29, 24), (50, 9))]:
        d.line((*a, *b), fill=(22, 12, 14, 255), width=7); d.line((*a, *b), fill=(64, 34, 28, 255), width=5); d.line((a[0], a[1] - 2, b[0], b[1] - 2), fill=(122, 66, 40, 255), width=1)
        d.ellipse((a[0] - 3, a[1] - 3, a[0] + 3, a[1] + 3), fill=(110, 66, 44, 255), outline=(26, 14, 14, 255))
    for i in range(8): stone(11 + i * 8 + i // 4 * 2, 25 - abs(i - 3.5) // 2.5 * 2, 5, 1.0)
    save(np.asarray(im, float), "logs")


def light():  # white, its shape in the alpha: a soft disc and a thin ring, half a level of noise against bands
    y, x = np.mgrid[0:128, 0:128]; r = np.hypot(x - 63.5, y - 63.5) / 62.0
    disc = np.clip(1 - r, 0, 1) ** 2 * (1 + 0.6 * np.clip(1 - r, 0, 1)) / 1.6
    ring = np.exp(-((r - 0.84) / 0.05) ** 2) * (r < 1)
    a = np.concatenate([disc, ring], 1); a = np.floor(a * 255 + rng.random(a.shape) * (a > 0.002)) / 255
    save(rgba(np.full((128, 256, 3), 255.0), a), "light")


def faces(folder):  # once down to the size they are shown at: a hard outline, soft only where the chest goes out
    for f in sorted(pathlib.Path(folder).glob("face_*.png")):
        if f.stem == "face_gladiator_new": continue  # until the new man can be played
        im = Image.open(f).convert("RGBa").resize((76, 88), Image.BOX).convert("RGBA"); a = np.asarray(im).astype(float).copy()
        hard = (a[..., 3] > 127) * 255.0; k = np.clip((np.arange(88) - 67) / 4, 0, 1)[:, None]
        inside = hard * np.minimum(1, a[..., 3].max(1) / 255.0)[:, None]  # a row's own fading, its outline hard
        a[..., 3] = hard * (1 - k) + np.minimum(inside + (a[..., 3] > 40) * a[..., 3] * (inside == 0), 255) * k
        save(a, f.stem)


def small(im, w, h, hard=True):  # averaged down, its outline hard
    a = np.asarray(im.convert("RGBa").resize((w, h), Image.BOX).convert("RGBA")).astype(float).copy()
    if hard: a[..., 3] = (a[..., 3] > 127) * 255
    return a


def drawn(folder):
    f = pathlib.Path(folder); pic = lambda n: Image.open(f / f"{n}.png").convert("RGBA")
    save(sky(pic("sky")), "sky")
    for n in ["army", "army_spears", "army_heads"]:  # a spear is thinner than a dot: any dot it touches well is its own
        a = pic(n); a = a.crop((0, a.getbbox()[1], a.width, a.getbbox()[3])); h = round(a.height * 430 / a.width)
        m = np.asarray(a.getchannel("A").resize((430, h), Image.BOX)) > 60; m = np.concatenate([m, m[:, ::-1][:, :70]], 1)
        save(rgba(np.ones((h, 500, 3)) * np.array([[34, 19, 26.0], [48, 27, 32.0]][n == "army_spears"]), m), n)
    for n, gain, top in [("hill", 1.9, 0.5), ("rocks", 1.7, 0.4)]:
        a = pic(n); a = a.crop((0, a.getbbox()[1], a.width, a.height)); save(grade(small(a, 500, round(a.height * 500 / a.width)), gain, top), n)
    a = small(pic("bowl").crop((437, 217, 936, 563)), 40, 28); a[..., :3] *= [0.98, 0.86, 0.82]; save(a, "bowl")
    for n, h in [("mist_1", 64), ("mist_2", 72), ("mist_3", 60)]:  # the bank twice, half a round apart: no gap where it joins itself
        a = small(pic(n), 640, h, False); b = np.roll(a[:, ::-1], 320, 1); u = np.maximum(a[..., 3:], b[..., 3:])
        rgb = (a[..., :3] * a[..., 3:] + b[..., :3] * b[..., 3:]) / np.maximum(a[..., 3:] + b[..., 3:], 1)
        save(np.dstack([rgb.mean(-1, keepdims=True) / 175.0 * np.array([142, 102, 98.0]), u]), n)
    cells = []
    for n, box in [("coin", (28, 24, 1012, 755))] + [(f"coin_turn_{k}", None) for k in range(1, 7)]:
        a = pic(n); a = a.crop(box or a.getbbox()); w = 34 if n in ["coin", "coin_turn_6", "coin_turn_3"] else round(a.width * 34 / 361)
        a = small(a, w, 34 if n == "coin_turn_3" else min(34, round(a.height * w / a.width))); a[..., :3] = np.clip((a[..., :3] - 20) * 1.55 + 14, 0, 250)
        o = np.zeros((34, 34, 4)); y, x = (34 - a.shape[0]) // 2, (34 - w) // 2; o[y:y + a.shape[0], x:x + w] = a; cells.append(o)
    save(np.concatenate(cells, 1), "coin")
    save(np.concatenate([small(pic(n), 67, 92) for n in ["hand_hold", "hand_let_go", "hand_hold_thumb"]], 1), "hand")


OUT.mkdir(parents=True, exist_ok=True)
faces(sys.argv[1]); drawn(sys.argv[1]); banner(); ribbon(); stump(); logs(); light()

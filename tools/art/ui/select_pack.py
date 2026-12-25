"""The fighter select's pictures from the drawn parts -> art/ui/select/<name>.png (view/select_scene.gd, view/fighter_select.gd).
Run from the repo root:  python -B tools/art/ui/select_pack.py <folder of the drawn parts> <folder of the camp's layers>
Everything is brought down once, here, to the dots it is shown with:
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


def ribbon():  # READY TO FIGHT's: dark crimson cloth, thin gold edges, its ends torn
    W, H, C = 480, 21, 16; o = np.zeros((H, W, 4)); x = np.arange(W)
    fold = 1 + 0.13 * np.sin(x * 0.045) + 0.07 * np.sin(x * 0.13 + 1.7) + 0.05 * rng.normal(size=(C, W))
    fold *= np.array([1.0, 1.0, 1.12, 1.16, 1.12, 1.06, 1, 1, 1, 1, 0.96, 0.9, 0.84, 0.76, 1, 1])[:, None]
    rgb = np.array([96, 20, 28.0]) * fold[..., None]
    gold = 1 + 0.18 * np.sin(x * 0.09 + 0.6)
    for r, c in [(0, [236, 196, 120]), (1, [150, 98, 48]), (C - 2, [206, 154, 84]), (C - 1, [112, 68, 36])]:
        rgb[r] = np.array(c, float) * gold[:, None]
    for c in x:
        top = 2; o[top:top + C, c, :3] = rgb[:, c]; o[top:top + C, c, 3] = 255
        o[top + C:top + C + 2, c] = [8, 4, 6, 120]
    for r in range(H):  # tears: long and short threads
        for side in (0, 1):
            n = int(3 + 9 * abs(np.sin(r * 1.9 + side * 2)) + rng.integers(0, 3)); o[r, slice(0, n) if side == 0 else slice(W - n, W), 3] = 0
    save(o, "ribbon")


def log():  # a stand-in for the painted one: bark in furrows, moss, the axed top, the sawn end to the fire at its right
    W, H = 128, 24; o = np.zeros((H, W, 4)); y, x = np.mgrid[0:H, 0:W].astype(float)
    edge = 1.2 * np.sin(x * 0.11) + 0.8 * np.sin(x * 0.29 + 2); body = (x > 3 + 1.5 * np.sin(y)) & (x < W - 8) & (y > 3 + edge * 0.5) & (y < 21 + edge * 0.6)
    v = 1.05 - 0.045 * (y - 3) + 0.17 * np.sin(y * 1.7 + 1.5 * np.sin(x * 0.07) + 0.4 * np.sin(x * 0.5)) + 0.25 * x / W; col = np.array([64, 47, 39.0]) * np.clip(v, 0.25, 1.6)[..., None]
    top = y < 7 + 0.7 * np.sin(x * 0.2); col[top] = (np.array([100, 78, 60.0]) * (0.75 + 0.3 * x / W + 0.12 * np.sin(x * 0.35 + y * 2))[..., None])[top]
    moss = (np.sin(x * 0.16 + 1) + np.sin(x * 0.43) + 0.5 * np.sin(y * 1.3 + x) > 0.75) & (y > 5) & (y < 14); col[moss] = (np.array([50, 72, 42.0]) * (0.7 + 0.35 * np.sin(x * 1.9 + y) ** 2)[..., None])[moss]
    o[body, :3] = col[body]; o[body, 3] = 255; r = np.hypot((x - (W - 9)) / 6.5, (y - 12) / 9.4); end = r < 1
    ring = np.where(r > 0.86, 0.5, 1 + 0.18 * np.sin(r * 17)); o[end, :3] = (np.array([128, 96, 68.0]) * ring[..., None])[end]; o[end, 3] = 255
    save(np.dstack([np.floor(o[..., :3] / 8) * 8, o[..., 3]]), "log_long")


def woods(folder):  # shortcut: stand-ins out of the red camp, turned to a green night with drawn pines; the painted wood_*.png replace them
    f = pathlib.Path(folder); W, H = 500, 281; pic = lambda n: np.asarray(Image.open(f / f"{n}.png").convert("RGBA").resize((W, H), Image.BOX), float)
    def over(*n):
        o = np.zeros((H, W, 4))
        for a in map(pic, n): k = (a[..., 3:] > 128); o = np.where(k, np.dstack([a[..., :3], np.full((H, W), 255.0)]), o)
        return o
    def night(a, own, gain):
        lum = a[..., :3] @ [0.3, 0.55, 0.15]; cold = np.stack([lum * 0.5, lum * 0.92 + 3, lum * 0.8 + 4], -1); a[..., :3] = np.floor((a[..., :3] * own + cold * (1 - own)) * gain / 5) * 5; return a
    y, x = np.mgrid[0:H, 0:W].astype(float); s = night(pic("1_sky"), 0.0, 0.5); s[..., 3] = 255
    s[..., :3] = np.floor((s[..., :3] * 0.5 + np.array([10, 24, 28.0]) * (0.5 + y / H)[..., None] + np.array([62, 92, 88.0]) * np.exp(-np.hypot((x - 250) / 110, (y - 128) / 42) ** 2)[..., None] * 0.7) / 4 + BAYER[(y % 4).astype(int), (x % 4).astype(int)][..., None]) * 4; save(s, "wood_sky")
    def pines(o, n, foot, tall, ink):
        for i in range(n):
            cx, h, base = (i + rng.uniform(0.1, 0.9)) * W / n, tall * rng.uniform(0.75, 1.2), foot + rng.integers(-3, 4); k = base - y
            tier = (k % 9) / 9; w = h * 0.2 * np.clip(1 - k / h, 0, 1) * (1.15 - 0.55 * tier) + rng.uniform(-1.3, 1.3, (H, W)); m = (((abs(x - cx) < w) & (k > h * 0.14)) | (abs(x - cx) < 1 + h / 60)) & (k >= 0) & (k < h)
            o[m, :3] = np.array(ink) * rng.uniform(0.8, 1.15); o[m, 3] = 255
    a = np.zeros((H, W, 4)); pines(a, 34, 168, 88, [20, 42, 42]); pines(a, 22, 174, 120, [15, 34, 33]); q = night(over("2_far_camp"), 0.5, 1.05); q[:166] = 0; k = q[..., 3] > 0; a[k] = q[k]; save(a, "wood_far")
    a = np.zeros((H, W, 4)); pines(a, 9, 196, 210, [12, 27, 25]); keep = abs(x - 250) > 95; a[~keep] = 0; q = night(over("4_middle", "5_tent_left", "5_tent_right"), 0.45, 1.1); k = q[..., 3] > 0; a[k] = q[k]
    a[y > 236] = 0; save(a, "wood_mid")
    g = night(over("3_ground", "5_tent_left", "5_tent_right"), 0.4, 1.0); g[(y < 237) & (over("5_tent_left", "5_tent_right")[..., 3] > 0)] = 0; moss = np.sin(x * 0.07 + 3 * np.sin(y * 0.09)) + np.sin(x * 0.031 + y * 0.2) > 0.7; g[moss, :3] *= [0.75, 1.12, 0.78]; save(g, "wood_ground")
    a = np.zeros((H, W, 4)); low = 26 + 9 * np.sin(x * 0.05) + 6 * np.sin(x * 0.17 + 1) + 22 * (abs(x - 250) / 250) ** 3 + rng.uniform(-3, 3, (H, W)); m = y < low; a[m, :3] = (np.array([13, 27, 23.0]) * (0.8 + 0.5 * rng.random((H, W)) * (y / 40))[..., None])[m]; a[m, 3] = 255; save(a, "wood_tops")
    im = Image.open(f / "fire_ring.png").convert("RGBA"); a = small(im, 80, 46); a[..., :3] = np.clip(a[..., :3] * 1.25, 0, 255); save(a, "fire_pit")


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
    a = pic("army"); a = a.crop((0, a.getbbox()[1], a.width, a.getbbox()[3])); h = round(a.height * 430 / a.width)  # the storm behind the other menus: view/menu_storm.gd
    m = np.asarray(a.getchannel("A").resize((430, h), Image.BOX)) > 60; m = np.concatenate([m, m[:, ::-1][:, :70]], 1); save(rgba(np.ones((h, 500, 3)) * np.array([34, 19, 26.0]), m), "army")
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
faces(sys.argv[1]); drawn(sys.argv[1]); woods(sys.argv[2]); ribbon(); log(); light()

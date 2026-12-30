"""The fighter select's pictures from the drawn parts -> art/ui/select/<name>.png (view/select_scene.gd, view/fighter_select.gd).
Run from the repo root:  python -B tools/art/ui/select_pack.py <folder of the drawn parts> <folder of the grass> <folder of the banners and faces>
The camp and the men round its fire: select_ring.py. Everything is brought down once, here, to the dots it is shown with:
nothing is scaled softly or coloured in the game.
"""
import json, pathlib, sys
import numpy as np
from PIL import Image
OUT = pathlib.Path(__file__).resolve().parents[3] / "art/ui/select"
rng = np.random.default_rng(7)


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


def grass(folder):  # clumps at their own size: SelectScene.GRASS
    for k in range(1, 7): save(np.asarray(Image.open(pathlib.Path(folder) / f"grass_{k}.png").convert("RGBA")), f"grass_{k}")


def light():  # white, its shape in the alpha: a soft disc and a thin ring, half a level of noise against bands
    y, x = np.mgrid[0:128, 0:128]; r = np.hypot(x - 63.5, y - 63.5) / 62.0
    disc = np.clip(1 - r, 0, 1) ** 2 * (1 + 0.6 * np.clip(1 - r, 0, 1)) / 1.6
    ring = np.exp(-((r - 0.84) / 0.05) ** 2) * (r < 1)
    a = np.concatenate([disc, ring], 1); a = np.floor(a * 255 + rng.random(a.shape) * (a > 0.002)) / 255
    save(rgba(np.full((128, 256, 3), 255.0), a), "light")


def banners(folder):  # what the faces hang on, and the faces, each at its own size; hold.json: where each goes, and the gold thread under each
    f = pathlib.Path(folder); at = json.loads((OUT / "camp.json").read_text()); at.update(json.loads((f / "hold.json").read_text()))
    for p in sorted(f.glob("*.png")): save(np.asarray(Image.open(p).convert("RGBA")), p.stem)
    (OUT / "camp.json").write_text(json.dumps(at, separators=(",", ":")) + "\n", newline="\n")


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
drawn(sys.argv[1]); grass(sys.argv[2]); banners(sys.argv[3]); ribbon(); light()

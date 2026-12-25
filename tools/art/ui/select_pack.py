"""The fighter select's pictures from the drawn parts -> art/ui/select/<name>.png (view/select_scene.gd, view/fighter_select.gd).
Run from the repo root:  python -B tools/art/ui/select_pack.py <folder of the drawn parts> <folder of the camp's layers> <folder of the banners and faces>
Everything is brought down once, here, to the dots it is shown with:
nothing is scaled softly or coloured in the game.
"""
import json, pathlib, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "atlas"))
from cloth import GOLD, MARK, at_least, hsv, within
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


CUT, Z, EDGE = (48, 22, 1328, 742), 0.75, 16  # the screen on the camp's canvas; its layers go EDGE px on at both sides, for the parallax
MOVE = {"8_gear": (129, 24)}  # canvas px: clear of the seats, and of the names under them
MIDDLE = 480


def camp(folder):  # the painted camp, one canvas in layers (their list: its NAMES.txt), each cut to what it holds; camp.json: where each goes
    f = pathlib.Path(folder); at = {}; box = (CUT[0] - EDGE / Z, CUT[1], CUT[2] + EDGE / Z, CUT[3])
    def layer(n):
        im = Image.open(f / f"{n}.png").convert("RGBA"); c = Image.new("RGBA", im.size); c.paste(im, MOVE.get(n, (0, 0)))
        a = np.asarray(c.convert("RGBa").resize((960 + 2 * EDGE, 540), Image.LANCZOS, box=box).convert("RGBA")).copy(); a[..., 3] = (a[..., 3] > 127) * 255; a[a[..., 3] == 0] = 0; return a
    def put(a, name):
        ys, xs = np.where(a[..., 3] > 0); x, y = int(xs.min()), int(ys.min()); at[name] = [x - EDGE, y]; save(a[y:ys.max() + 1, x:xs.max() + 1], name)
    def ground(a):  # under the logs and the pit it is only smeared along: the meadow goes on there
        hole = (layer("5_logs")[..., 3] > 0) | (layer("6_pit")[..., 3] > 0); hole[:360] = False; ys, xs = np.where(hole)
        gap = np.zeros_like(hole); gap[360:438, xs.min() - 6:xs.max() + 7] = True
        same = np.zeros_like(hole); same[:, 1:] = (np.abs(np.diff(a[..., :3].astype(int), axis=1)).max(2) <= 3) & (a[:, 1:, 3] > 0)
        hole = nd.binary_dilation(hole | (gap & (nd.uniform_filter1d(same.astype(float), 13, axis=1) > 0.6)), iterations=4) & gap
        far = np.abs(np.arange(a.shape[1]) - MIDDLE - EDGE); was = a.copy()
        for y in range(360, 438):
            k = (y - 360) % 88; row = np.roll(was[317 + (k if k < 44 else 87 - k)], 61 if k < 44 else 144, 0)[:, :3]; warm = 0.5 * np.clip(1.2 - far / 260, 0.1, 1)[:, None] * min(1, (y - 356) / 24)
            new = row * (1 - warm) + np.array([80, 62, 36]) * warm * (row.mean(1, keepdims=True) / 60); a[y, hole[y], :3] = np.clip(new, 0, 255)[hole[y]]
        return a
    for n in ["1_far", "2_ground", "3_middle", "4_big_trunks", "6_pit", "8_gear", "9_front"]:
        put(ground(layer(n)) if n == "2_ground" else layer(n), "camp_" + n[2:])
    a = layer("5_logs"); left = a.copy(); left[:, MIDDLE + EDGE:] = 0; a[:, :MIDDLE + EDGE] = 0; put(left, "camp_log_left"); put(a, "camp_log_right")
    for k in range(1, 7): save(np.asarray(Image.open(f / f"grass_{k}.png").convert("RGBA")), f"grass_{k}")  # clumps at their own size: SelectScene.GRASS
    for n in ["flame", "flame_far"]:  # the painted fires go out: only where they stood
        ys, xs = np.where(layer(n)[..., 3] > 0); low = xs[ys > ys.max() - 7]; at[n] = [int(low.mean()) - EDGE, int(ys.max())]
    (OUT / "camp.json").write_text(json.dumps(at, separators=(",", ":")) + "\n", newline="\n"); print(at)


# A seated fighter's cloth, for his other colours (view/main.gd ALTS; the marks: tools/art/atlas/cloth.py). [mark, hue, fullness and
# brightness from, to; the part of the picture: x from its middle, y from its top], and the parts that stay as drawn
WORN = {"celtic_champion": [[MARK, (66, 170, .14, 1.01, .05, 1.01), (-90, 90, 20, 130)]],
    "huscarl": [[MARK, (48, 170, .14, 1.01, .05, 1.01), (-60, 60, 28, 150)]],
    "chief": [[MARK, (21, 50, .3, .75, .25, 1.01), (-46, 46, 50, 104)], [MARK, (12, 52, .25, .8, .2, 1.01), (-39, 39, 104, 134)]],
    "knight": [[MARK, (20, 70, .1, .8, .16, 1.01), (-19, 20, 42, 70)], [MARK, (20, 70, .16, .8, .2, 1.01), (-32, 32, 89, 110)]],
    "monk": [[MARK, (26, 50, .55, 1.01, .3, 1.01), (-34, 45, 50, 160)]],
    "shinobi": [[MARK, (-181, 181, -1, .55, .03, .34), (-60, 62, 0, 98)]],
    "medjay": [[MARK, (-20, 17, .5, 1.01, .25, 1.01), (-22, 22, 72, 118)]],
    "jaguar": [[MARK, (74, 160, .2, 1.01, .12, 1.01), (-90, 90, 60, 170)], [GOLD, (161, 222, .3, 1.01, .2, 1.01), (-90, 90, 60, 170)]]}
STAYS = {"chief": [(-46, -20, 86, 104)], "knight": [(-5, 6, 60, 170)], "monk": [(20, 42, 102, 124)], "shinobi": [(19, 62, 73, 170), (-60, -20, 0, 30), (-48, 6, 87, 98)]}


def seated(folder):  # a fighter's main pose and his answer, turned to us, as tall as he is shown: view/seated.gd
    for f in sorted(pathlib.Path(folder).glob("sit_*.png")):
        a = np.asarray(Image.open(f).convert("RGBA")).copy(); who = f.stem[4:].removesuffix("_pick"); h, s, v = hsv(a[..., :3] / 255.0)
        y, x = np.mgrid[:a.shape[0], :a.shape[1]]; x = x - a.shape[1] // 2; part = lambda p: (x >= p[0]) & (x < p[1]) & (y >= p[2]) & (y < p[3])
        for mark, box, where in WORN[who]:
            free = (a[..., 3] == 255) & part(where)
            for p in STAYS.get(who, []): free &= ~part(p)
            m = at_least(within(h, s, v, box) & free, 10); m |= nd.binary_closing(m, np.ones((3, 3))) & free & (v < .3); a[m, 3] = mark
        save(a, f.stem)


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
drawn(sys.argv[1]); camp(sys.argv[2]); banners(sys.argv[3]); seated(sys.argv[1]); ribbon(); light()

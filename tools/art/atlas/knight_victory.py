"""The end of the Knight's victory, the sword's point on the ground: drawn anew larger than his other drawings' cut can show.

  python -B tools/art/atlas/knight_victory.py     after every cut of his sheets by fine.py, which still has the old ones; twice does no harm.
                                                  Then tools/art/atlas/cloth.py knight

RELIC_RAW (fine.py) has knight_more/cut/win_05_N_dots.png: a drawing with one px a drawn dot, 200 x 200. A drawn dot is GROWN dots of his
sheet, so its steps are smoothed first (split()): else some dots would be one wide and others two.
"""
import json
import os
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import light_map
import pack
import pixels
from repack import write

OUT = Path(__file__).resolve().parents[3] / "art/frames/knight"
GROWN = 1.232       # he stands as tall as in his other victory drawings, and his helmet stays on the win screen
HEEL, FOOT = 60, -60  # the near foot's edge: column in the drawing, and texels from his ground point as in the drawing before
LOW = -2            # his lowest row ends so many texels over the ground point, as in the old ones
# cell of "victory": (file, his blade: guard x, y, point x, y in the drawing, or none where it stands upright before him)
CELLS = {4: ("win_05_1", (92, 110.5, 183.5, 155.5)), 5: ("win_05_2", (117.5, 103.5, 149.5, 196.5)), 6: ("win_05_3", None)}


def split(a, alike=36):
    """Every px as four, a corner taking its neighbours' colour where they agree: a slanting edge gets finer steps."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
    up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    same = lambda x, y: np.abs(x - y).sum(-1) < alike  # noqa: E731
    out = a.repeat(2, 0).repeat(2, 1)
    for (dy, dx), v, h, v2, h2 in (((0, 0), up, left, down, right), ((0, 1), up, right, down, left), ((1, 0), down, left, up, right), ((1, 1), down, right, up, left)):
        take = same(v, h) & ~same(v, h2) & ~same(h, v2)
        out[dy::2, dx::2][take] = v[take]
    return out


def grown(a, fine=8):
    """The drawing on his sheet's dots, hard edge and dark outline as his others."""
    a = split(split(a.astype(float)))
    a[..., :3] *= a[..., 3:] / 255
    n = int(np.ceil(a.shape[0] / 4 * GROWN))
    at = ((np.arange(n * fine) + 0.5) / fine / GROWN * 4).astype(int).clip(0, a.shape[0] - 1)
    out = a[at][:, at].reshape(n, fine, n, fine, 4).mean((1, 3))
    out[..., :3] = np.where(out[..., 3:] > 0, out[..., :3] * 255 / np.maximum(out[..., 3:], 1), 0)
    on = out[..., 3] > 127
    out[on & ~nd.binary_erosion(on, pixels.CROSS), :3] = pixels.INK
    out[..., 3] = on * 255
    out[~on] = 0
    return out.clip(0, 255).astype(np.uint8)


def main():
    path = OUT / "knight.json"
    raw = path.read_bytes()
    man = json.loads(raw.decode("utf-8"))
    if "victory.png" not in man["sheets"]:
        man["sheets"].append("victory.png")
    page, e = man["sheets"].index("victory.png"), man["anims"]["victory"]
    arts, x = [], 6
    for i, (name, blade) in CELLS.items():
        file = next(p for r in os.environ["RELIC_RAW"].split(os.pathsep) if (p := Path(r) / f"knight_more/cut/{name}_dots.png").exists())
        a = grown(np.asarray(Image.open(file)))
        ys, xs = np.nonzero(a[..., 3])
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        left, h, w = FOOT - round(HEEL * GROWN) + int(xs.min()), *a.shape[:2]
        shade = round(pack.SHADOW[1] / man["zoom"]) - LOW      # room under him for the foot shadow
        e["rects"][i] = [page, x, 6, w, h + shade, left, LOW - h]
        foot = LOW - int(ys.max() + 1)                         # row 0 of the drawing, from the ground point
        e["blades"][i] = blade and [round(v) for v in ((FOOT + (blade[0] - HEEL) * GROWN) * man["zoom"], (foot + blade[1] * GROWN) * man["zoom"],
                                                       (FOOT + (blade[2] - HEEL) * GROWN) * man["zoom"], (foot + blade[3] * GROWN) * man["zoom"])]
        arts.append((x, a))
        x += w + 6
    sheet = np.zeros((max(a.shape[0] for _, a in arts) + shade + 12, x, 4), np.uint8)
    light = np.full(sheet.shape, (0.5, 0.5, 0, 0.02), np.float32)  # as light_map.make(), which takes minutes for all his sheets
    for x, a in arts:
        at = np.s_[6:6 + a.shape[0], x:x + a.shape[1]]
        sheet[at] = a
        light[at] = light_map.light_map(a.astype(np.float32) / 255, float(man["zoom"]))
    Image.fromarray((light_map.small(light).clip(0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / "victory_light.png", optimize=True)
    Image.fromarray(sheet).save(OUT / "victory.png", optimize=True)
    write(path, man, b"\r\n" in raw)
    print([(i, e["rects"][i], e["blades"][i]) for i in CELLS])


if __name__ == "__main__":
    main()

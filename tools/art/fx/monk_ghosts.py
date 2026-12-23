"""The Shaolin's Golden Ghosts: python -B tools/art/fx/monk_ghosts.py, after monk_trails.py (a full run of that forgets them).

Lays the four cut ghosts over one another for every tick from 16 to 42 (place, strength and fading are in the drawing) and
writes art/fx/monk/sspecial.png with its slash.json entries: a slash rests in the freeze, turns with him and keeps its colour.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import wrap_slash

CUT = Path("D:/RelicBrawl-work/redesigns/shaolin/chi/cut")
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[3] / "art/fx/monk"
OUT_AT, AT, FIRST, GONE = [16, 19, 22, 26], [15, 26, 38, 49], 16, 43  # ticks; world px ahead of him
ZOOM = 0.5  # view px a sheet px: as fine as he is drawn
SIZE, ANCHOR = (520, 240), (120, 220)
N = round(768 * 0.195 / ZOOM)  # his canvas in sheet px (monk.json "height"); its ground point is 384,680


def gold(i: int) -> Image.Image:
    a = np.asarray(Image.open(CUT / f"ghost_{i}.png").convert("RGBA")).astype(float)
    r, g, b = a[..., 0].copy(), a[..., 1].copy(), a[..., 2].copy()
    pink = (r > 110) & (g < 0.72 * r) & (b > 0.55 * g)  # the magenta ground left in the thin wisps and edges
    a[..., 1], a[..., 2] = np.where(pink, 0.72 * r, g), np.where(pink, 0.35 * r, b)
    a[..., :3] *= a[..., 3:] / 255
    m = np.stack([np.asarray(Image.fromarray(a[..., c].astype("float32")).resize((N, N), Image.BOX)) for c in range(4)], 2)
    m[..., :3] *= 255 / np.maximum(m[..., 3:], 1)
    return Image.fromarray(np.clip(m, 0, 255).round().astype("uint8"))


ghosts, cells = [gold(i) for i in range(1, 5)], []
for t in range(FIRST, GONE):
    cell = Image.new("RGBA", SIZE)
    for i in range(4):
        age, start = t - OUT_AT[i], AT[i - 1] if i else 0
        if age < 0:
            continue
        x = start + (AT[i] - start) * (0.55, 0.85, 1)[min(age, 2)]
        end, fade = (34, 9) if i == 3 else (26 + 2 * i, 7)  # the nearest goes out first
        alpha = (0.92 if i == 3 else 0.88) * (0.75 if age == 0 else 1) * min(1, max(0, 1 - (t - end) / fade))
        g = Image.new("RGBA", SIZE)
        g.paste(ghosts[i], (round(ANCHOR[0] + x * 2 / ZOOM - N / 2), round(ANCHOR[1] - N * 680 / 768)))
        g.putalpha(g.getchannel("A").point(lambda v: round(v * alpha)))
        cell.alpha_composite(g)
    cells.append(np.asarray(cell))
xy = np.nonzero(np.max([c[..., 3] for c in cells], 0))
y0, x0, y1, x1 = xy[0].min() - 2, xy[1].min() - 2, xy[0].max() + 3, xy[1].max() + 3
cells = [c[y0:y1, x0:x1] for c in cells]  # as wrap_slash.crop() leaves it
img, cols = wrap_slash.sheet(cells)
img.save(OUT / "sspecial.png")
man = json.loads((OUT / "slash.json").read_text(encoding="utf-8"))
e = {"file": "sspecial.png", "cell": [int(x1 - x0), int(y1 - y0)], "anchor": [int(ANCHOR[0] - x0), int(ANCHOR[1] - y0)], "frames": len(cells),
     "ticks": 1, "start": FIRST, "any": True, "zoom": ZOOM, **({"cols": cols} if cols else {})}
man["slash"]["sspecial"] = man["slash"]["sspecial_air"] = e
(OUT / "slash.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")
print("MONK GHOSTS OK", e, img.size)

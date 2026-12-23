"""The Shaolin's Chi Aura (view/aura.gd): python -B tools/art/fx/monk_aura.py, after every pack of his sheets (monk_pack.py runs it).

art/fx/monk/aura.png: the eight drawn strips of light, above as they pass before him, below behind him.
art/fx/monk/aura.json: "bodies", for each drawing of each animation where his body is without the staff:
[middle, feet, height], view px from his ground point (y down). The strips circle there.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[3]
CUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("D:/RelicBrawl-work/redesigns/shaolin/chi/cut")
FRAMES = ROOT / "art/frames/monk"

strips = [[Image.open(CUT / f"strip{side}_{i}.png").convert("RGBA") for i in range(1, 9)] for side in ("", "_back")]
w, h = strips[0][0].size
sheet = Image.new("RGBA", (w * 8, h * 2))
for row, line in enumerate(strips):
    for i, im in enumerate(line):
        sheet.paste(im, (i * w, row * h))
sheet.save(ROOT / "art/fx/monk/aura.png")

man = json.loads((FRAMES / "monk.json").read_text(encoding="utf-8"))
zoom, pages = man["zoom"], [np.asarray(Image.open(FRAMES / s))[..., 3] > 110 for s in man["sheets"]]
staff = round(4.85 / zoom)  # view px; wider than the staff is thick: opening by it leaves the body
seen = {}


def body(s: int, x: int, y: int, w: int, h: int, left: int, top: int) -> list[float]:
    m = np.pad(pages[s][y:y + h, x:x + w], staff)
    core = nd.grey_opening(m.astype(np.uint8), (staff, staff)) > 0
    ys, xs = np.nonzero(core if core.any() else m)
    return [round(float(v) * zoom, 1) for v in (left + xs.mean() - staff, top + ys.max() - staff, ys.max() - ys.min())]


rows = []
for anim, e in man["anims"].items():
    for r in map(tuple, e["rects"]):
        if r not in seen:
            seen[r] = body(*r)
    rows.append(f"  {json.dumps(anim)}: {json.dumps([seen[tuple(r)] for r in e['rects']])}")
(ROOT / "art/fx/monk/aura.json").write_text('{"bodies": {\n' + ",\n".join(rows) + "\n}}\n", encoding="utf-8", newline="\n")
print(f"MONK AURA OK {sheet.size}, {len(seen)} drawings")

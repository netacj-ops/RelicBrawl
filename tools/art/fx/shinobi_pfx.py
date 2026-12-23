"""The Shinobi's fine layers beside his drawn shadow, pixelfx's own frames (MIT, art/fx/CREDITS_pixelfx.txt) in his colours, into
art/fx/move/: python -B tools/art/fx/shinobi_pfx.py  (needs PIXELFX_DIR and Node 18+; run after move/cut.py)
px_embers: the sparks of status/burning, a loop round a body; px_wind: nature/tornado without its cloud, dust and leaves, five stages of a
gust going up; px_grit: impacts/heavy-landing without its ring, grey, the view gives it the floor's colour."""
import json
import os
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / "art/fx/move"
TOOL = pathlib.Path.home() / ".claude/plugins/cache/agent-sprite-forge/agent-sprite-forge/0.7.0/skills/generate2dsprite/scripts/fx_pixelfx.py"
SHADOW = ["#0b0812", "#171022", "#2a1d3c", "#46305f", "#5c1626", "#8a1c2c"]   # his shadow, its tips burning dark red
WIND = ["#2a2438", "#4a4258", "#6b6280", "#9088a4", "#bdb6cc"]
KEY = "#00ff00"                                                               # what is left out
GREY = ["#555555", "#808080", "#aaaaaa", "#d4d4d4", "#ffffff"]


def render(tmp, id, ramp, opts):
    d = pathlib.Path(tmp) / id.replace("/", "_")
    subprocess.run([sys.executable, str(TOOL), "render", "--id", id, "--output-dir", str(d), "--ramp", ",".join(ramp), "--opts", json.dumps(opts)], check=True, stdout=subprocess.DEVNULL)
    pal = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in ramp])
    out = []
    for f in sorted((d / "frames").glob("*.png")):
        a = np.asarray(Image.open(f).convert("RGBA")).copy()
        a[..., 3] *= a[..., 1].astype(int) - a[..., [0, 2]].max(-1) < 24
        a[..., :3] = pal[np.abs(a[..., None, :3].astype(int) - pal).sum(-1).argmin(-1)]
        a[..., 3] = (a[..., 3] > 127) * 255
        out.append(a)
    meta = json.loads((d / "fx.json").read_text(encoding="utf-8"))
    return out, meta


def sheet(name, cells, ox, oy):
    """ox, oy: the anchor, in the drawings' own px."""
    on = np.any([c[..., 3] > 0 for c in cells], 0)
    ys, xs = np.nonzero(on)
    t, b, l, r = ys.min() - 1, ys.max() + 2, xs.min() - 1, xs.max() + 2
    cells = [np.pad(c, ((2, 2), (2, 2), (0, 0)))[t + 2:b + 2, l + 2:r + 2] for c in cells]
    Image.fromarray(np.concatenate(cells, 1)).save(OUT / f"{name}.png", optimize=True)
    print(name, cells[0].shape, len(cells))
    return dict(file=f"{name}.png", anchor=[int(ox - l), int(oy - t)], cell=[int(r - l), int(b - t)], frames=len(cells), rows=1)


def main():
    os.environ.setdefault("PIXELFX_DIR", str(pathlib.Path.home() / "pixelfx"))
    man = json.loads((OUT / "fx.json").read_text(encoding="utf-8"))
    with tempfile.TemporaryDirectory() as tmp:
        f, _ = render(tmp, "status/burning", SHADOW, {"char": SHADOW[:3], "smoke": SHADOW[2]})
        e = []
        for c in (f[i].copy() for i in range(36) if i % 18 in (5, 7, 9, 11, 13, 15)):
            spots, n = nd.label(nd.binary_dilation(c[..., 3] > 0))
            c[np.isin(spots, 1 + np.nonzero(nd.sum(c[..., 3] > 0, spots, range(1, n + 1)) > 5)[0]), 3] = 0     # the flames on the body
            e.append(c)
        man["fx"]["px_embers"] = sheet("px_embers", e, 36, 70)
        f, _ = render(tmp, "nature/tornado", WIND, {"dust": [KEY] * 5, "leaves": [KEY] * 8, "height": 120})
        h, w = f[0].shape[:2]
        foot = max(np.nonzero(c[..., 3].any(1))[0][-1] for c in f)
        up = (foot - np.arange(h)) / 120                             # 0 at the floor, 1 under the cloud
        cells = []
        for k, (low, high, thin) in enumerate(((0.06, 0.32, 0), (0.08, 0.6, 0), (0.2, 0.74, 0), (0.4, 0.74, 1), (0.56, 0.74, 1))):
            c = f[k * 5 + 2].copy()
            c[(up < low) | (up > high), :, 3] = 0
            if thin:                                                 # it tears: whole gusts go, not single pixels
                c[(np.arange(h) // 5) % (thin + 1) != 0, :, 3] = 0
            cells.append(c)
        man["fx"]["px_wind"] = sheet("px_wind", cells, w // 2, foot)
        f, _ = render(tmp, "impacts/heavy-landing", GREY, {"stone": GREY[1]})
        for c in f:
            c[c[..., :3].min(-1) >= 200, 3] = 0                    # its ring
        foot = np.nonzero(f[4][..., 3].any(1))[0][-1]
        man["fx"]["px_grit"] = sheet("px_grit", [f[i] for i in (3, 5, 8, 11, 15)], f[0].shape[1] // 2, foot - 3)
    with open(OUT / "fx.json", "w", newline="\n") as o:
        json.dump(man, o, indent=1)
        o.write("\n")


if __name__ == "__main__":
    main()

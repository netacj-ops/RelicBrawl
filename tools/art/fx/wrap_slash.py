"""wrap_slash.py: lays a slash sheet's cells in rows of `cols`, so no sheet is over 4096 px (WebGL's texture limit),
the way fighter strips already are (tools/art/model3d/strips.py). native_slash.py and pfx_trail.py save through sheet();
run alone, it re-cuts any art/fx/<fighter>/<move>.png already over the limit and adds "cols" to its slash.json entry.

  python -B tools/art/fx/wrap_slash.py
"""
import json
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
MAX = 4096


def sheet(cells):
    """(RGBA image, cols or None): the cells in one row, or in rows of the most that fit in MAX when one row is wider."""
    h, w = cells[0].shape[:2]
    if len(cells) * w <= MAX:
        return Image.fromarray(np.concatenate(cells, 1)), None
    cols = MAX // w
    blank = np.zeros_like(cells[0])
    rows = [cells[i:i + cols] for i in range(0, len(cells), cols)]
    rows[-1] = rows[-1] + [blank] * (cols - len(rows[-1]))
    return Image.fromarray(np.concatenate([np.concatenate(r, 1) for r in rows], 0)), cols


def recut():
    """Re-cuts every single-row slash sheet over MAX; returns the files changed."""
    done = []
    for man_path in sorted((ROOT / "art/fx").glob("*/slash.json")):
        man = json.loads(man_path.read_text(encoding="utf-8"))
        for e in man["slash"].values():
            png = man_path.parent / e["file"]
            old = np.array(Image.open(png).convert("RGBA"))
            w = e["cell"][0]
            if "cols" in e or old.shape[1] <= MAX:
                continue
            cells = [old[:, w * k:w * (k + 1)] for k in range(e["frames"])]
            img, e["cols"] = sheet(cells)
            new = np.array(img)
            for k, c in enumerate(cells):  # each cell sits where frame_player.gd reads it, byte for byte
                r, q = divmod(k, e["cols"])
                assert (new[r * c.shape[0]:(r + 1) * c.shape[0], q * w:(q + 1) * w] == c).all(), (png, k)
            img.save(png)
            done.append(f"{png.relative_to(ROOT).as_posix()} {old.shape[1]}x{old.shape[0]} -> {img.width}x{img.height}")
        man_path.write_text(json.dumps(man, indent=1) + chr(10), encoding="utf-8")
    return done


if __name__ == "__main__":
    print("WRAP SLASH OK", recut())

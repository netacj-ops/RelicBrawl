"""Writes into each stage.json which parts of a thin layer (weather, embers, fireflies) hold any picture: "filled", px
rects x, y, w, h one after the other. view/stage_view.gd draws only those; the rest is empty air. Run it after such a
picture changes (tests/view/test_stages.gd says so).

  python -B tools/art/stages/filled.py
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

STAGES = Path(__file__).resolve().parents[3] / "art/stages"
CELL = 16
WORTH = 0.25 * 960 * 540  # px of empty air: a layer with less is drawn whole


def filled(png: Path) -> list[int] | None:
    a = np.asarray(Image.open(png).convert("RGBA"))[..., 3] > 0
    h, w = a.shape
    e = a.copy()
    for dy in (-1, 0, 1):  # a drawn pixel blends into the next one, round the edge too: the layer wraps
        for dx in (-1, 0, 1):
            e |= np.roll(a, (dy, dx), (0, 1))
    p = np.pad(e, ((0, -h % CELL), (0, -w % CELL)))
    grid = p.reshape(p.shape[0] // CELL, CELL, -1, CELL).any((1, 3))
    if (1.0 - grid.mean()) * h * w < WORTH:
        return None
    out = []
    for y in range(grid.shape[0]):
        for x in range(grid.shape[1]):
            if grid[y, x]:
                n, m = 1, 1
                while x + n < grid.shape[1] and grid[y, x + n]:
                    n += 1
                while y + m < grid.shape[0] and grid[y + m, x:x + n].all():
                    m += 1
                grid[y:y + m, x:x + n] = False
                out += [x * CELL, y * CELL, min(n * CELL, w - x * CELL), min(m * CELL, h - y * CELL)]
    return out


def main() -> None:
    for path in sorted(STAGES.glob("*/stage.json")):
        raw = path.read_bytes().decode("utf-8")
        text = re.sub(r'"filled": \[[^\]]*\],\s*', "", raw)
        for layer in json.loads(text)["layers"]:
            if layer.get("frames"):
                continue
            rects = filled(path.parent / layer["file"])
            if rects:
                name = f'"file": "{layer["file"]}"'
                add = f'"filled": {json.dumps(rects)}, '
                if add + name not in text:
                    text = text.replace(name, add + name)
                print(path.parent.name, layer["file"], len(rects) // 4, "rects")
        json.loads(text)
        if text != raw:
            path.write_bytes(text.encode("utf-8"))


if __name__ == "__main__":
    main()

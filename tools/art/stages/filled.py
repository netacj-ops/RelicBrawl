"""Writes into each stage.json which parts of a thin layer (weather, embers, fireflies) hold any picture: "filled", px
rects x, y, w, h one after the other. view/stage_view.gd draws only those; the rest is empty air. Run it after such a
picture changes (tests/view/test_stages.gd says so). Of a painting that lives ("alive") also which rects of it hold what
moves and which are "still": view/living.gdshaderinc does no work there.

  python -B tools/art/stages/filled.py
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

STAGES = Path(__file__).resolve().parents[3] / "art/stages"
CELLS = (16, 8, 4)  # px: small ones leave out more air and make more rects; the cheapest is taken
RECT = 64  # what one rect costs, in px drawn
WORTH = 60000  # px saved: a layer with less is drawn whole
THIN = 0.1  # painted share: a fuller picture (a deck, a glow) stays in one piece, without seams


def filled(png: Path) -> list[int] | None:
    a = np.asarray(Image.open(png).convert("RGBA"))[..., 3] > 0
    return None if a.mean() > THIN else worth(a, WORTH)


def loop(folder: Path, layer: dict) -> list[int] | None:
    """The same for a loop: where any of its pictures is painted (0 on its sheets is clear)."""
    w, h = layer["loop"]["cell"]
    a, left = np.zeros((h, w), bool), layer["loop"]["count"]
    for n in range(left):
        if left <= 0:
            break
        sheet = np.asarray(Image.open(folder / f'{layer["file"].removesuffix("0.png")}{n}.png').convert("RGB"))[..., 0] > 0
        for k in range(min(left, sheet.shape[0] // h * (sheet.shape[1] // w))):
            y, x = divmod(k, sheet.shape[1] // w)
            a |= sheet[y * h:y * h + h, x * w:x * w + w]
            left -= 1
    return worth(a, WORTH // 6)  # a px of it costs several plain ones


def worth(a: np.ndarray, least: int) -> list[int] | None:
    e = a.copy()
    for dy in (-1, 0, 1):  # a drawn pixel blends into the next one, round the edge too: the layer wraps
        for dx in (-1, 0, 1):
            e |= np.roll(a, (dy, dx), (0, 1))
    best = min((cut(e, cell) for cell in CELLS), key=cost)
    return best if e.size - cost(best) >= least else None


def alive(folder: Path, layer: dict) -> tuple[list[int], list[int]]:
    for name in (layer["file"], layer["alive"].get("sky", layer["file"])):
        assert np.asarray(Image.open(folder / name).convert("RGBA"))[..., 3].min() == 255, f"{folder.name}/{name}: drawn without blending, so it must be opaque"
    m = np.asarray(Image.open(folder / layer["alive"]["mask"]).convert("RGB"))[..., [0, 2]].any(-1)
    e = np.zeros_like(m)
    for y in range(0, m.shape[0], 16):
        for x in range(0, m.shape[1], 16):
            e[y:y + 16, x:x + 16] = m[y:y + 16, x:x + 16].any()
    return cut(e, 16), cut(~e, 16)


def cost(rects: list[int]) -> int:
    return sum(w * h + RECT for w, h in zip(rects[2::4], rects[3::4]))


def cut(e: np.ndarray, cell: int) -> list[int]:
    h, w = e.shape
    p = np.pad(e, ((0, -h % cell), (0, -w % cell)))
    grid = p.reshape(p.shape[0] // cell, cell, -1, cell).any((1, 3))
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
                out += [x * cell, y * cell, min(n * cell, w - x * cell), min(m * cell, h - y * cell)]
    return out


def main() -> None:
    for path in sorted(STAGES.glob("*/stage.json")):
        raw = path.read_bytes().decode("utf-8")
        text = re.sub(r'"(filled|moving|still)": \[[^\]]*\],\s*', "", raw)
        for layer in json.loads(text)["layers"]:
            if layer.get("alive"):
                moving, still = alive(path.parent, layer)
                name = f'"mask": "{layer["alive"]["mask"]}"'
                assert text.count(name) == 1
                text = text.replace(name, f'"moving": {json.dumps(moving)}, "still": {json.dumps(still)}, {name}')
                print(path.parent.name, layer["file"], len(moving) // 4, "moving,", len(still) // 4, "still")
                continue
            if layer.get("frames"):
                continue
            rects = loop(path.parent, layer) if layer.get("loop") else filled(path.parent / layer["file"])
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

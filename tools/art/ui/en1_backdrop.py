"""The web loader's backdrop: ChatGPT's painting (art/ui/raw/en1_backdrop.png) -> tools/net/loader/loader_backdrop.png.

Pixel finish (MENU_ART.md, Finishing): area-average down to the 960 x 540 game grid, quantize with no dither to the
painting's own colours (there is no art/ui/palettes/menu_paint.json yet, and painted_finish.py carries no palette),
then fold every lone pixel into its neighbours. Saved as an 8-bit PNG, the shell shows it at whole-number scale only.

  python -B tools/art/ui/en1_backdrop.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

SRC = Path("art/ui/raw/en1_backdrop.png")
OUT = Path("tools/net/loader/loader_backdrop.png")
COLOURS = 64  # as the causeway plate: fewer bands the dusk sky


def neighbours(idx: np.ndarray) -> np.ndarray:
    p = np.pad(idx, 1, mode="edge")
    h, w = idx.shape
    return np.stack([p[1 + dy:1 + dy + h, 1 + dx:1 + dx + w] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])


def lone_to_neighbours(idx: np.ndarray) -> np.ndarray:
    """Each pixel that matches none of its 8 neighbours takes their most common colour."""
    nb = neighbours(idx)
    lone = (nb != idx).all(0)
    out = idx.copy()
    for y, x in zip(*np.nonzero(lone)):
        out[y, x] = np.bincount(nb[:, y, x]).argmax()
    return out


def main() -> None:
    im = Image.open(SRC).convert("RGB").resize((960, 540), Image.BOX)  # area average: every source pixel counts once
    q = im.quantize(COLOURS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    idx = np.asarray(q)
    for _ in range(3):  # a fold can leave a new lone pixel beside it; it settles in one or two more
        idx = lone_to_neighbours(idx)
    res = Image.fromarray(idx.astype(np.uint8), "P")
    res.putpalette(q.getpalette())
    assert not (neighbours(idx) != idx).all(0).any(), "a lone pixel survived"
    assert res.size == (960, 540) and len(set(idx.ravel())) <= COLOURS
    OUT.parent.mkdir(parents=True, exist_ok=True)
    res.save(OUT, optimize=True)
    print(f"{OUT}: {res.size}, {len(set(idx.ravel()))} colours, {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()

"""Writes into each stage.json which parts of a thin layer (weather, embers, fireflies) hold any picture: "filled", px
rects x, y, w, h one after the other. view/stage_view.gd draws only those; the rest is empty air. Run it after such a
picture changes (tests/view/test_stages.gd says so). Of a painting that lives ("alive") also which rects of it hold what
moves and which are "still": view/living.gdshaderinc does no work there. And "seen": the same two lists without what
the deck and a sea cover wholly in every picture, for Full, where the sea is there: the painting is not drawn behind them.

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
PLAIN = {"file", "at", "parallax", "filled"}  # a layer with no more than this is always there, and stands still
THIN = 0.1  # painted share: a fuller picture (a deck, a glow) stays in one piece, without seams


def filled(png: Path) -> list[int] | None:
    a = np.asarray(Image.open(png).convert("RGBA"))[..., 3] > 0
    return None if a.mean() > THIN else worth(a, WORTH)


def loop(folder: Path, layer: dict, over: list[dict]) -> list[int] | None:
    """The same for a loop: where any of its pictures is painted (0 on its sheets is clear) and no deck in `over`, the
    layers drawn after it, hides it."""
    w, h = layer["loop"]["cell"]
    a = np.zeros((h, w), bool)
    for picture in pictures(folder, layer):
        a |= picture > 0
    hidden = np.zeros((h, w), bool)
    for deck in over:
        if deck.get("parallax", 1) == 1 and not set(deck) - PLAIN:
            put(hidden, inner(np.asarray(Image.open(folder / deck["file"]).convert("RGBA"))[..., 3] == 255), deck["at"][0] - layer["at"][0], deck["at"][1] - layer["at"][1])
    return worth(a, WORTH // 6, hidden)  # a px of it costs several plain ones


def inner(full: np.ndarray) -> np.ndarray:
    """`full` without its last px, which blends into what lies behind."""
    full = np.pad(full, 1)
    out = full.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            out &= np.roll(full, (dy, dx), (0, 1))
    return out[1:-1, 1:-1]


def put(on: np.ndarray, a: np.ndarray, x: int, y: int) -> None:
    there = on[max(y, 0):max(y + a.shape[0], 0), max(x, 0):max(x + a.shape[1], 0)]
    there |= a[max(-y, 0):, max(-x, 0):][:there.shape[0], :there.shape[1]]


def pictures(folder: Path, layer: dict):
    (w, h), left = layer["loop"]["cell"], layer["loop"]["count"]
    for n in range(left):
        if left <= 0:
            break
        sheet = np.asarray(Image.open(folder / f'{layer["file"].removesuffix("0.png")}{n}.png').convert("RGB"))[..., 0]
        for k in range(min(left, sheet.shape[0] // h * (sheet.shape[1] // w))):
            y, x = divmod(k, sheet.shape[1] // w)
            yield sheet[y * h:y * h + h, x * w:x * w + w]
            left -= 1


def covered(folder: Path, stage: dict) -> np.ndarray:
    """What the deck and a sea hide of the painting, stage["layers"][0], px for px."""
    far = stage["layers"][0]
    solid = np.zeros(Image.open(folder / far["file"]).size[::-1], bool)
    for layer in stage["layers"][1:]:
        if layer.get("parallax", 1) != 1 or set(layer) - PLAIN - ({"loop", "full"} if "loop" in layer else set()):
            continue  # it moves, fades, or is not always there
        if "loop" in layer:
            seen = np.asarray(Image.open(folder / layer["loop"]["palette"]).convert("RGBA"))[0, :, 3] == 255
            seen = np.append(seen, np.zeros(256 - len(seen), bool))
            seen[0] = False
            full = np.logical_and.reduce([seen[p] for p in pictures(folder, layer)])
        else:
            full = np.asarray(Image.open(folder / layer["file"]).convert("RGBA"))[..., 3] == 255
        put(solid, inner(full), layer["at"][0] - far["at"][0], layer["at"][1] - far["at"][1])  # each layer's own last px, so no seam between two shows
    return solid


def worth(a: np.ndarray, least: int, hidden: np.ndarray | None = None) -> list[int] | None:
    e = a.copy()
    for dy in (-1, 0, 1):  # a drawn pixel blends into the next one, round the edge too: the layer wraps
        for dx in (-1, 0, 1):
            e |= np.roll(a, (dy, dx), (0, 1))
    if hidden is not None:
        e &= ~hidden
    best = min((cut(e, cell) for cell in CELLS), key=cost)
    return best if e.size - cost(best) >= least else None


def alive(folder: Path, layer: dict, hidden: np.ndarray) -> tuple[list[int], list[int], list[int]]:
    for name in (layer["file"], layer["alive"].get("sky", layer["file"])):
        assert np.asarray(Image.open(folder / name).convert("RGBA"))[..., 3].min() == 255, f"{folder.name}/{name}: drawn without blending, so it must be opaque"
    m = np.asarray(Image.open(folder / layer["alive"]["mask"]).convert("RGB"))[..., [0, 2]].any(-1)
    e = np.zeros_like(m)
    for y in range(0, m.shape[0], 16):
        for x in range(0, m.shape[1], 16):
            e[y:y + 16, x:x + 16] = m[y:y + 16, x:x + 16].any()
    moving, still = cut(e, 16), cut(~e, 16)
    seen = min(((cut(e & ~hidden, cell), cut(~e & ~hidden, cell)) for cell in (16, 8)), key=lambda two: cost(two[0]) + cost(two[1]))
    return moving, still, [*seen] if cost(moving + still) - cost(seen[0] + seen[1]) >= WORTH else []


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
        text = re.sub(r'"(filled|moving|still|covered|seen)": (\[[^\[\]]*\]|\[\[[^\]]*\], \[[^\]]*\]\]),\s*', "", raw)
        stage = json.loads(text)
        for at, layer in enumerate(stage["layers"]):
            if layer.get("alive"):
                moving, still, seen = alive(path.parent, layer, covered(path.parent, stage))
                name = f'"mask": "{layer["alive"]["mask"]}"'
                assert text.count(name) == 1
                text = text.replace(name, f'"moving": {json.dumps(moving)}, "still": {json.dumps(still)}, "seen": {json.dumps(seen)}, {name}')
                print(path.parent.name, layer["file"], len(moving) // 4, "moving,", len(still) // 4, "still,", (cost(moving + still) - cost(seen[0] + seen[1])) // 1000 if seen else 0, "thousand px not drawn")
                continue
            if layer.get("frames"):
                continue
            rects = loop(path.parent, layer, stage["layers"][at + 1:]) if layer.get("loop") else filled(path.parent / layer["file"])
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

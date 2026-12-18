"""Painted select pieces -> art/ui/painted/select_<name>.png, cut so they can never cover a live area.

A painter cannot be trusted with exact transparency, so every piece is cut here with its code-drawn twin's alpha
(art/ui/arena/<name>.png: the gate's arch opening, the top plate's empty margins) or, for a frame, with its window.
Input: an already pixelized piece (the Finishing steps in MENU_ART.md) at the final size or a whole multiple of it.

  python -B tools/art/ui/painted_finish.py cut <name> <painted.png>   # e.g. cut gate_216 D:/in/gate.png
  python -B tools/art/ui/painted_finish.py check                      # every piece in art/ui/painted; exit 1 on a fault
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ARENA = Path("art/ui/arena")
OUT = Path("art/ui/painted")
# pieces with no code-drawn twin: size, and the window that must stay clear (x, y, w, h) or None
EXTRA = {"bg": ((960, 540), None), "side_l": ((124, 154), None), "side_r": ((124, 154), None),
         "tile_frame": ((70, 70), (3, 3, 64, 64)), "tile_frame_off": ((70, 70), (3, 3, 64, 64)),
         "tile_frame_on": ((70, 70), (3, 3, 64, 64)), "random_frame": ((70, 140), (3, 3, 64, 134)),
         "random_frame_on": ((70, 140), (3, 3, 64, 134))}


def clear_mask(name: str):
    """(size, bool array true where the piece must be transparent) for piece `name`."""
    if name in EXTRA:
        size, win = EXTRA[name]
        m = np.zeros((size[1], size[0]), bool)
        if win:
            m[win[1]:win[1] + win[3], win[0]:win[0] + win[2]] = True
        return size, m
    twin = ARENA / f"{name}.png"
    if not twin.exists():
        raise SystemExit(f"error: no piece named {name} (no {twin}, not in EXTRA)")
    a = np.asarray(Image.open(twin).convert("RGBA"))[..., 3]
    return (a.shape[1], a.shape[0]), a == 0


def faults(name: str, im: Image.Image) -> list:
    size, clear = clear_mask(name)
    if im.size != size:
        return [f"size {im.size}, wants {size}"]
    a = np.asarray(im.convert("RGBA"))[..., 3]
    out = []
    if (a[clear] > 0).any():
        out.append(f"{int((a[clear] > 0).sum())} opaque px inside a live area")
    if ((a > 0) & (a < 255)).any():
        out.append("half-transparent px (alpha must be 0 or 255)")
    return out


def cut(name: str, src: str) -> None:
    size, clear = clear_mask(name)
    im = Image.open(src).convert("RGBA")
    k = im.width / size[0]
    if k != int(k) or im.height != size[1] * int(k):
        raise SystemExit(f"error: {src} is {im.size}; wants {size} or a whole multiple")
    im = im.resize(size, Image.NEAREST)
    a = np.asarray(im).copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)  # binary alpha
    a[clear] = 0  # the twin's alpha wins: the opening, the window, the margins
    OUT.mkdir(parents=True, exist_ok=True)
    res = Image.fromarray(a, "RGBA")
    assert not faults(name, res)
    res.save(OUT / f"select_{name}.png")
    print(f"cut select_{name}.png {size}, {int(clear.sum())} px kept clear")


def check() -> int:
    bad = 0
    for f in sorted(OUT.glob("select_*.png")):
        got = faults(f.stem[len("select_"):], Image.open(f))
        print(f.name, "ok" if not got else "FAULT: " + "; ".join(got))
        bad += bool(got)
    return bad


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "cut":
        cut(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 2 and sys.argv[1] == "check":
        sys.exit(1 if check() else 0)
    else:
        raise SystemExit(__doc__)

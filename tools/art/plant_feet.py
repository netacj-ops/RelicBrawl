"""plant_feet.py: moves each cell of a ground cycle down so its lowest drawn pixel is on the idle's ground row.

The walk strips' passing pictures (3 to 5 and 9 to 11) stood 3 to 5 art px above the ground, so no foot touched the
floor for half the cycle (QA play audit #16, style group). A walk has no airborne picture, so every cell is planted;
a run's flight pictures are left alone (do not run it on a run). Rebake the boxes after: python -B tools/art/boxes/bake.py
Usage: python -B tools/art/plant_feet.py <fighter> <anim> [--check]   (--check: exit 1 if a cell is off the ground)
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def lowest(cell):
    rows = np.nonzero((cell[..., 3] > 0).any(1))[0]
    return int(rows.max()) if rows.size else -1


def cells(strip, man, n):
    (cw, ch), cols = man["cell"], man["cols"]
    return [(k % cols * cw, k // cols * ch) for k in range(n)], cw, ch


def plant(fighter, anim, check=False):
    d = ROOT / "art/frames" / fighter
    man = json.loads((d / f"{fighter}.json").read_text(encoding="utf-8"))
    idle = np.array(Image.open(d / man["anims"]["idle"]["png"]).convert("RGBA"))
    spots, cw, ch = cells(idle, man, man["anims"]["idle"]["frames"])
    ground = max(lowest(idle[y:y + ch, x:x + cw]) for x, y in spots)
    a = man["anims"][anim]
    strip = np.array(Image.open(d / a["png"]).convert("RGBA"))
    spots, cw, ch = cells(strip, man, a["frames"])
    off = []
    for x, y in spots:
        cell = strip[y:y + ch, x:x + cw]
        drop = ground - lowest(cell)
        off.append(drop)
        if drop > 0 and not check:
            strip[y:y + ch, x:x + cw] = np.roll(cell, drop, axis=0)  # the rows it rolls round are empty: it was above
    if not check:
        Image.fromarray(strip).save(d / a["png"])
    return off


if __name__ == "__main__":
    off = plant(sys.argv[1], sys.argv[2], "--check" in sys.argv)
    print(sys.argv[1], sys.argv[2], "px each cell was above the ground:", off)
    sys.exit(1 if "--check" in sys.argv and any(o != 0 for o in off) else 0)

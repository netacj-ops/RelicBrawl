"""Where the wound is when a finishing blow tears him: for each drawing he can be struck in, the middle and half the width of his
waist and, for a cut down the middle, the middle and half the height; world px from the point 20 over his feet, facing right.
Written into art/fx/finish/finish.json as "waist", so the game never has to look at a picture for it.

    python tools/art/fx/waist.py
"""
import json
import os

import numpy as np
from PIL import Image

from guts import HERE

FRAMES = os.path.join(HERE, "..", "..", "frames")
UP = 40  # art px: Fighter.HEIGHT_PX / 2


def run(line):
    """the longest unbroken stretch: [from, to)"""
    edge = np.flatnonzero(np.diff(np.r_[0, line.astype(int), 0]))
    if not len(edge):
        return None
    k = np.argmax(edge[1::2] - edge[::2])
    return edge[2 * k], edge[2 * k + 1]


def waist(alpha, zoom, ox, oy):
    h, w = alpha.shape
    row = int(np.clip(-UP / zoom - oy, 6, h - 7))
    runs = [r for r in map(run, alpha[row - 6:row + 7:3] > 100) if r]
    if not runs:
        return [0, 10, 0, 18]
    a, b = np.median([r[0] for r in runs]), np.median([r[1] for r in runs])
    x = int(np.clip(-ox, 0, w - 1))
    up = run(alpha[:, x] > 100) or (row - 40, row + 40)
    world = zoom / 2
    return [round(float(v), 1) for v in (((a + b) / 2 + ox) * world, min((b - a) / 2 * world, 14), ((up[0] + up[1]) / 2 - row) * world, min((up[1] - up[0]) / 2 * world, 24))]


if __name__ == "__main__":
    path = os.path.join(HERE, "finish.json")
    text = open(path, encoding="utf-8", newline="").read()
    rows = json.loads(text)
    for who in [k for k in rows if k != "chance"]:
        man = json.load(open(os.path.join(FRAMES, who, who + ".json"), encoding="utf-8"))
        sheets, out = {}, {}
        for anim, a in man["anims"].items():
            if anim not in ("hit", "tumble") and not anim.startswith("hurt"):
                continue
            out[anim] = []
            for n, x, y, w, h, ox, oy in (r[:7] for r in a["rects"]):
                if n not in sheets:
                    sheets[n] = np.array(Image.open(os.path.join(FRAMES, who, man["sheets"][n])).convert("RGBA"))[..., 3]
                out[anim].append(waist(sheets[n][y:y + h, x:x + w], man["zoom"], ox, oy))
        if "waist" in rows[who]:
            raise SystemExit("take the old rows out first")
        start = text.index('"file"', text.index('"%s": {' % who))
        text = text[:start] + '"waist": %s, ' % json.dumps(out) + text[start:]
        print(who, {k: v[0] for k, v in out.items()})
    json.loads(text)
    open(path, "w", encoding="utf-8", newline="").write(text)

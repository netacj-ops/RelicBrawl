"""Two in-betweens for each step of the Knight's run, so the standing foot travels back under him instead of jumping.

  python -B tools/art/atlas/knight_run_in.py     after every cut of his sheets by fine.py, which knows nothing of them; twice does no harm

No new drawing: run 6 down to the belt, with his fist and the hem behind it, on the hem and legs of walk 7 and of walk 8. The
cells go under the others on his sheet 1. "ground" is then each drawing's own.
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[3] / "art/frames/knight"
W, H, OX, OY = 271, 257, 135, 230  # a canvas round his ground point
BELT, SIDE, HEM = 130, 113, 164      # the canvas's rows and columns: over BELT, and left of SIDE down to HEM, he is run 6
OUTLINE = (17, 16, 21)
# view px to the next drawing; 94 a step. 6.6 is a tick at his run and a little: the two in-betweens one each, the push-off two
GROUND = [10.5, 10.5, 10.2, 3.9, 3.9, 3.9, 13.1, 6.6, 6.6, 6.6, 6.6, 11.1]

raw = (OUT / "knight.json").read_bytes().decode("utf-8")
man = json.loads(raw)
run, walk = man["anims"]["run"], man["anims"]["walk"]
if run["frames"] == 20:
    sheet = np.array(Image.open(OUT / man["sheets"][1]).convert("RGBA"))

    def cell(rect: list) -> np.ndarray:
        s, x, y, w, h, left, top = rect
        assert s == 1, "his run and walk lie on sheet 1"
        c = np.zeros((H, W, 4), np.uint8)
        c[OY + top:OY + top + h, OX + left:OX + left + w] = sheet[y:y + h, x:x + w]
        return c

    new = []
    for k in (7, 8):
        c, up = cell(walk["rects"][k]), cell(run["rects"][6])
        c[:BELT] = up[:BELT]
        c[BELT:HEM, :SIDE] = up[BELT:HEM, :SIDE] * (np.arange(BELT, HEM) < HEM - 4)[:, None, None]
        c[HEM - 4:HEM + 2, SIDE - 12:SIDE] = 0  # the seam of the hem: stray px go, its edge gets the outline
        edge = c[HEM - 6:HEM + 1, SIDE]
        edge[(edge[:, 3] > 0) & (c[HEM - 6:HEM + 1, SIDE - 1, 3] == 0), :3] = OUTLINE
        ys, xs = np.nonzero(c[..., 3])
        l, r, t, b = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        new.append((c[t:b, l:r], int(l) - OX, int(t) - OY))
    page_no = len(man["sheets"]) - 1  # the last sheet has room under its drawings
    file = OUT / man["sheets"][page_no]
    sheet = np.array(Image.open(file).convert("RGBA"))
    top, x = sheet.shape[0], 6
    page = np.zeros((top + max(c.shape[0] for c, _, _ in new), sheet.shape[1], 4), np.uint8)
    page[:top] = sheet
    rects = []
    for c, left, up in new:
        page[top:top + c.shape[0], x:x + c.shape[1]] = c
        rects.append([page_no, x, top, c.shape[1], c.shape[0], left, up])
        x += c.shape[1] + 6
    Image.fromarray(page).save(file, optimize=True)

    def put(old: list, add: list) -> list:
        return old[:7] + add + old[7:17] + add + old[17:]

    now = {**run, "frames": 24, "at": list(range(24)), "len": 24, "ground": GROUND * 2,
        "rects": put(run["rects"], rects), "blades": put(run["blades"], [run["blades"][6]] * 2)}
    line = re.search(r'(?m)^(\s*"run": )(\{.*\})(,?)\r?$', raw)
    assert json.loads(line[2]) == run
    (OUT / "knight.json").write_bytes((raw[:line.start(2)] + json.dumps(now) + raw[line.end(2):]).encode("utf-8"))
print("the Knight's run:", json.loads((OUT / "knight.json").read_text(encoding="utf-8"))["anims"]["run"]["frames"], "drawings")

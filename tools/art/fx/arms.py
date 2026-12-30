"""What stays of a man a finishing blow bursts: his arms, broken up, and his weapon. Cut from his own drawings on
art/fx/finish/<id>.png, torn ends with bone painted on, put where his bigger pieces were, and written into finish.json.

    python tools/art/fx/arms.py
"""
import json
import os
import re

import numpy as np
from PIL import Image

from guts import BONE, HERE, RAMP, RIM

# id: his weapon's row, the arm's cell, how it hangs ([x, y] of its middle from his feet), and the pieces of it:
# [cell in the sheet, None: of the arm; from, to: rows of the arm; mirrored; which ends are torn; the piece's middle]
MEN = {
    "knight": {"weapon": 5, "arm": [112, 284, 32, 70], "clear": [0, 284, 292, 130], "parts": [
        [None, 28, 70, False, "t", (-28, -62)], [None, 50, 70, True, "t", (22, -58)], [None, 14, 37, False, "tb", (-26, -92)],
        [None, 29, 53, True, "tb", (24, -74)], [None, 16, 34, True, "tb", (20, -94)]]},
    "huscarl": {"weapon": 5, "arm": [117, 401, 32, 80], "clear": [0, 401, 391, 146], "parts": [
        [None, 38, 80, False, "t", (-40, -95)], [[203, 75, 17, 19], 0, 19, False, "t", (26, -105)], [None, 13, 39, False, "tb", (-38, -130)],
        [None, 40, 63, True, "tb", (30, -112)], [None, 15, 35, True, "tb", (28, -132)]]},
}
PAD = 7


def torn(rng, c, top, deep):
    """the upper (else the lower) end of c is ripped off: a ragged edge, raw flesh, shreds and a stump of bone"""
    c = c if top else c[::-1]
    c = np.pad(c, ((PAD, 0), (2, 2), (0, 0)))
    h, w = c.shape[:2]
    xs = np.nonzero(c[PAD:PAD + 4, :, 3].any(0))[0]
    a, b = xs.min(), xs.max()
    edge = 1.5 + np.abs(np.convolve(rng.normal(size=w + 4), [.3, .5, .3], "valid")[:w]) * 2.2
    for x in range(w):
        for y in range(h):
            d = y - PAD - edge[x]
            if d < 0:
                c[y, x] = 0
            elif c[y, x, 3] and d < deep + 1.5 * rng.random() * edge[x]:  # soaked, darker the deeper
                lum = c[y, x, :3].mean() / 255
                k = 4 - d * 2.8 / deep + (lum - .4) * 3 + rng.normal() * .5
                c[y, x] = (*(RIM if d < 1 else RAMP[int(np.clip(k, 0, 5))]), 255)
    mid = int(round((a + b) / 2))
    out = 4 + int(rng.integers(0, 2))
    snapped = rng.integers(0, 3, 4)
    for k in range(4):  # the bone, thick and broken off uneven
        for y in range(PAD + 3 - out + snapped[k], PAD + 5):
            c[y, mid - 2 + k] = (*(BONE[[3, 5, 4, 2][k]] if y < PAD + 2 else RAMP[1]), 255)
        c[PAD + 2 - out + snapped[k], mid - 2 + k] = (*RIM, 255)
    for x in rng.choice(np.arange(a + 1, b), 4, replace=False):  # shreds, bent
        if abs(x - mid) > 3:
            k, lean = int(rng.integers(1, 4)), int(rng.choice([-1, 0, 1]))
            for n in range(int(rng.integers(2, 5))):
                c[PAD + 2 - n, np.clip(x + lean * (n // 2), 0, w - 1)] = (*RAMP[max(k - n // 2, 0)], 255)
    return c if top else c[::-1]


def cut(rng, sheet, man, part):
    cell, first, last, mirrored, ends, _ = part
    x, y, w, h = cell or man["arm"]
    c = sheet[y + first:y + last, x:x + w].copy()
    if cell:  # out of a whole figure: only what hangs together with its middle
        from scipy import ndimage as nd
        n, _ = nd.label(c[..., 3] > 0)
        c[n != n[h // 2, w // 2]] = 0
    c = c[:, ::-1] if mirrored else c
    for end in ends:
        c = torn(rng, c, end == "t", 5.5 if len(ends) == 1 else 3.2)
    ys, xs = np.nonzero(c[..., 3])
    return c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


if __name__ == "__main__":
    path = os.path.join(HERE, "finish.json")
    text = open(path, encoding="utf-8", newline="").read()
    rows = json.loads(text)
    for who, man in MEN.items():
        file = os.path.join(HERE, who + ".png")
        sheet = np.array(Image.open(file).convert("RGBA"))
        rng = np.random.default_rng(4)
        if len(rows[who]["chunks"]) == len(man["parts"]) + 1:
            raise SystemExit("done before: the bigger pieces are in git, before this")
        made = [cut(rng, sheet, man, p) for p in man["parts"]]
        arm = rows[who]["chunks"][man["weapon"]]
        wx, wy, ww, wh = arm[:4]
        keep = sheet[wy:wy + wh, wx:wx + ww].copy()
        x, y, w, h = man["clear"]
        sheet[y:y + h, x:x + w] = 0
        sheet[wy:wy + wh, wx:wx + ww] = keep
        chunks, at = [], x
        for c, p in zip(made, man["parts"]):
            sheet[y:y + c.shape[0], at:at + c.shape[1]] = c
            chunks.append([at, y, c.shape[1], c.shape[0], *p[5]])
            at += c.shape[1] + 4
        assert at < wx
        rows[who].update(chunks=[[int(v) for v in c] for c in chunks] + [arm], weapon=[len(chunks), rows[who]["weapon"][1]])
        Image.fromarray(sheet).save(file)
        for key in ("chunks", "weapon"):  # his two rows only: the rest of the file stays as it is written
            start = text.index('"%s"' % key, text.index('"%s": {' % who))
            end, deep = text.index("[", start), 0
            for end in range(end, len(text)):
                deep += {"[": 1, "]": -1}.get(text[end], 0)
                if deep == 0:
                    break
            text = text[:start] + '"%s": %s' % (key, json.dumps(rows[who][key])) + text[end + 1:]
    assert json.loads(text) == rows
    open(path, "w", encoding="utf-8", newline="").write(text)

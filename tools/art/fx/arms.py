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
# the others, their arm hanging by itself among his old pieces: id: {"arm": its row, "keep": the rows that stay as they are, his weapon
# first; "turn": it lies on its side; "parts": [from, to, mirrored, which ends are torn]}
ARMS = {
    "monk": {"arm": 2, "keep": [5, 6], "parts": [[28, 54, False, "t"], [40, 54, True, "t"], [11, 31, False, "tb"], [26, 45, True, "tb"], [13, 29, True, "tb"]]},
    "chief": {"arm": 1, "keep": [3], "parts": [[30, 62, False, "t"], [47, 62, True, "t"], [12, 33, False, "tb"], [30, 50, True, "tb"], [14, 31, True, "tb"]]},
    "shinobi": {"arm": 2, "keep": [5, 6], "parts": [[36, 77, False, "t"], [58, 77, True, "t"], [16, 39, False, "tb"], [34, 60, True, "tb"], [18, 37, True, "tb"]]},
    "medjay": {"arm": 2, "keep": [5], "parts": [[38, 81, False, "t"], [60, 81, True, "t"], [24, 45, False, "tb"], [40, 64, True, "tb"], [26, 45, True, "tb"]]},
    "jaguar": {"arm": 2, "keep": [5], "parts": [[46, 99, False, "t"], [74, 99, True, "t"], [27, 52, False, "tb"], [48, 80, True, "tb"], [28, 51, True, "tb"]]},
    "celtic_champion": {"arm": 1, "keep": [5], "turn": True, "parts": [[28, 89, False, "t"], [56, 89, True, "t"], [20, 44, False, "tb"], [30, 57, True, "tb"], [20, 41, True, "tb"]]},
    "pirate": {"arm": 2, "keep": [5, 7], "parts": [[46, 94, False, "t"], [68, 94, True, "t"], [27, 51, False, "tb"], [46, 72, True, "tb"], [28, 50, True, "tb"]]},
}
CHIEFS_ARM = 15  # the columns of the arm his axe is in that go: from the elbow on it stays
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


def small(row):
    """whether his pieces are the broken ones already"""
    return max(c[2] * c[3] for k, c in enumerate(row["chunks"]) if k != row.get("weapon", [-1])[0]) < 2700


def broken(rng, sheet, row, man):
    """one of ARMS: his old pieces go, the new ones take their place on the sheet; his new rows"""
    old = row["chunks"]
    x, y, w, h, mx, my = old[man["arm"]]
    arm = sheet[y:y + h, x:x + w].copy()
    if man.get("turn"):
        arm = np.rot90(arm).copy()
    kept = [list(old[k]) for k in man["keep"]]
    for k, c in enumerate(old):
        if k not in man["keep"]:
            sheet[c[1]:c[1] + c[3], c[0]:c[0] + c[2]] = 0
    if len(old) == 6 and man["keep"] == [3]:  # the chief's axe, in his hand
        c = kept[0]
        held = sheet[c[1]:c[1] + c[3], c[0]:c[0] + c[2]].copy()
        sheet[c[1]:c[1] + c[3], c[0]:c[0] + c[2]] = 0
        held = torn(rng, np.swapaxes(held[:, CHIEFS_ARM:], 0, 1), True, 3.2)[:, 2:-2]
        held = np.swapaxes(held, 0, 1)
        left = CHIEFS_ARM - PAD
        c[0], c[2], c[4] = c[0] + left, held.shape[1], c[4] + left // 2
        sheet[c[1]:c[1] + c[3], c[0]:c[0] + c[2]] = held
    at, top, rows = old[0][0], old[0][1], []
    for first, last, mirrored, ends in man["parts"]:
        c = arm[first:last]
        c = c[:, ::-1] if mirrored else c
        for end in ends:
            c = torn(rng, c, end == "t", 5.5 if len(ends) == 1 else 3.2)
        ys, xs = np.nonzero(c[..., 3])
        c = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        assert not sheet[top:top + c.shape[0], at:at + c.shape[1], 3].any(), "no room"
        sheet[top:top + c.shape[0], at:at + c.shape[1]] = c
        rows.append([at, top, c.shape[1], c.shape[0], abs(mx) * (.8 if mirrored else -.9), my + (first + last - arm.shape[0]) / 2])
        at += c.shape[1] + 4
    return [[int(v) for v in c] for c in rows + kept]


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


def written(text, who, row):
    """finish.json with his rows put in: the rest of the file stays as it is written"""
    for key in [k for k in ("chunks", "weapon") if k in row]:
        start = text.index('"%s"' % key, text.index('"%s": {' % who))
        end, deep = text.index("[", start), 0
        for end in range(end, len(text)):
            deep += {"[": 1, "]": -1}.get(text[end], 0)
            if deep == 0:
                break
        text = text[:start] + '"%s": %s' % (key, json.dumps(row[key])) + text[end + 1:]
    return text


if __name__ == "__main__":
    path = os.path.join(HERE, "finish.json")
    text = open(path, encoding="utf-8", newline="").read()
    rows = json.loads(text)
    for who, man in {**MEN, **ARMS}.items():
        if small(rows[who]):  # done before: his bigger pieces are in git, before this
            continue
        file = os.path.join(HERE, who + ".png")
        sheet = np.array(Image.open(file).convert("RGBA"))
        rng = np.random.default_rng(4)
        if who in ARMS:
            rows[who]["chunks"] = broken(rng, sheet, rows[who], man)
            if "weapon" in rows[who]:
                rows[who]["weapon"] = [len(man["parts"]), rows[who]["weapon"][1]]
            Image.fromarray(sheet).save(file)
            text = written(text, who, rows[who])
            continue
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
        text = written(text, who, rows[who])
    assert json.loads(text) == rows
    open(path, "w", encoding="utf-8", newline="").write(text)

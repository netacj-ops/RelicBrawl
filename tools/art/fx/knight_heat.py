"""knight_heat.py: art/fx/knight/heat.png and heat.json, the blade of his side special as glowing iron, laid over his drawing while the
sword burns (view/sword_fire.gd). The blade is found by the line his drawings carry (knight.json "blades": the point is exact, the hilt
is not) and coloured by its own light and dark, so its shape stays; round it, only where the drawing is clear, a small soft glow.

  python -B tools/art/fx/knight_heat.py [page.png]    the page: every drawing with it

`cells`: "sheet,x,y" of a drawing's box -> [x, y, w, h, left, top], texels from the corner of that box: he may stand elsewhere in it.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT / "tools/art/atlas")]
import pack  # noqa: E402

ANIMS = ["sspecial", "sspecial_air", "slash_2", "slash_3", "slash_4", "slash_4_back", "slash_4_up", "slash_4_down"]
# drawings whose blade goes behind his head: it ends where he begins
BEHIND = {"sspecial": [1, 2, 9], "slash_2": [0, 1, 2, 3], "slash_3": [1, 2], "slash_4": [0, 1, 2, 3, 4], "slash_4_back": [0, 1, 2, 3, 5],
          "slash_4_up": [0, 1, 2, 3], "slash_4_down": [0, 1, 2, 3]}
# and where its line stops short of the guard, or a hand holds the blade: how long it is seen, texels from its point
SEEN = {"sspecial_air": {0: 128, 1: 134, 2: 95, 3: 116}, "slash_2": {5: 73}}
# his left hand on the blade, or his helmet where its outline is broken: a box in the drawing
HAND = {"sspecial_air": {1: (80, 99, 98, 112)}, "sspecial": {2: (107, 20, 125, 45)}}
RAMP = [(0, (44, 8, 10)), (45, (104, 14, 12)), (90, (176, 30, 14)), (130, (226, 66, 20)), (170, (250, 118, 38)), (215, (255, 184, 88)), (300, (255, 226, 150))]
HALO = 5  # texels
PAD = HALO + 1


def blade(a, line, behind, seen, hand):
    """The blade in the drawing `a`: (its pixels, how far along 0 hilt to 1 point, how near its edge 0 to 1). `line`: hilt and point, texels in `a`."""
    hilt, tip = np.array(line[:2]), np.array(line[2:])
    long = np.hypot(*(tip - hilt))
    way = (tip - hilt) / long
    solid = a[..., 3] > 100
    ink = solid & (a[..., :3] @ np.array([.299, .587, .114]) < 50)  # the outlines
    h, w = solid.shape

    def across(at, side):
        """How far the drawing reaches from `at` to each side."""
        out = []
        for s in (-1, 1):
            k = 0.0
            while k < 16:
                x, y = np.floor(at + side * s * k).astype(int)
                if not (0 <= x < w and 0 <= y < h and solid[y, x]):
                    break
                k += 0.5
            out.append(k)
        return out

    for _ in range(3):  # the line is laid through the middle of the free outer half
        side = np.array((-way[1], way[0]))
        middles, wide = [], []
        for back in np.arange(10, long * (0.4 if behind else 0.5)):
            at = tip - way * back
            l, r = across(at, side)
            if 3 <= l + r <= 14:
                middles.append(at + side * (r - l) / 2)
                wide.append(l + r)
        m = np.array(middles)
        c = m.mean(0)
        d = np.linalg.svd(m - c)[2][0]
        way = d if d @ way > 0 else -d
        tip = c + way * ((tip - c) @ way)
    half = np.median(wide) / 2
    long = max(long, seen or 0)
    side = np.array((-way[1], way[0]))
    start = tip - way * (seen or long)
    if behind:
        for back in np.arange(10, long):
            l, r = across(tip - way * back, side)
            if max(l, r) > half + 2.5:
                break
        for back in np.arange(back - 1, back + 9):  # up to the outline of his helmet or shoulder
            x, y = np.floor((tip - way * back)[:, None] + side[:, None] * np.arange(-half + 2, half - 1.9, 0.5)).astype(int)
            if ink[y, x].mean() > 0.3:
                break
        start = tip - way * back
    yy, xx = np.mgrid[:h, :w]
    px, py = xx + 0.5 - start[0], yy + 0.5 - start[1]
    along, off = px * way[0] + py * way[1], np.abs(-px * way[1] + py * way[0])
    n = (tip - start) @ way
    grey = a[..., :3].max(-1).astype(int) - a[..., :3].min(-1) < 40
    on = (a[..., 3] > 0) & grey & (along > (-10 if behind else 1)) & (along < n + 6) & (off <= half + 0.6)
    if hand:
        on[hand[1]:hand[3], hand[0]:hand[2]] = False
    steel = np.zeros_like(on)  # what an outline parts from it is a hand, his helmet or the guard
    todo = [(y, x) for y, x in zip(*np.nonzero(on & ~ink & (off < half - 1) & (n - along < long / 3) & (along < n - 4)))]
    while todo:
        y, x = todo.pop()
        if 0 <= x < w and 0 <= y < h and on[y, x] and not ink[y, x] and not steel[y, x]:
            steel[y, x] = True
            todo += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    near = np.zeros_like(on)
    near[1:] |= steel[:-1]
    near[:-1] |= steel[1:]
    near[:, 1:] |= steel[:, :-1]
    near[:, :-1] |= steel[:, 1:]
    for y, x in zip(*np.nonzero(steel & (off > half - 2))):  # past the outline along the blade: his helmet under it
        foot = start + way * along[y, x]
        out = (np.array((x + 0.5, y + 0.5)) - foot) / (off[y, x] or 1)
        for k in np.arange(max(half - 3, 1), off[y, x] - 0.9, 0.5):
            q, p = np.floor(foot + out * k).astype(int)
            if ink[p, q]:
                steel[y, x] = False
    held = sum(np.roll(steel, s, (0, 1)).astype(int) for s in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)))
    steel |= (held >= 5) & (off < half - 0.5)  # dark flecks in it
    on = steel | on & ink & near & (off > half - 2)
    return on, 1 - (n - along) / long, off / half


def hot(a, on, along, edge):
    """The blade glowing, and the glow round it: RGBA, PAD texels more on every side."""
    light = a[..., :3] @ np.array([.299, .587, .114])
    ends = np.clip((along - 0.8) / 0.2, 0, 1)
    warm = light + np.where(light > 60, 45 * np.clip(edge - 0.35, 0, 1) + 70 * ends, 0)
    out = np.zeros((a.shape[0] + 2 * PAD, a.shape[1] + 2 * PAD, 4))
    body = out[PAD:-PAD, PAD:-PAD]
    for c in range(3):
        body[..., c] = np.interp(warm, [k for k, _ in RAMP], [v[c] for _, v in RAMP])
    body[..., 3] = on * 255
    body[~on] = 0
    lit, free = out[..., 3] > 0, np.pad(a[..., 3], PAD) < 40
    ys, xs = np.nonzero(lit)
    far = np.full(lit.shape, 99.0)
    for dy in range(-HALO, HALO + 1):
        for dx in range(-HALO, HALO + 1):
            y, x = np.clip(ys + dy, 0, lit.shape[0] - 1), np.clip(xs + dx, 0, lit.shape[1] - 1)
            np.minimum.at(far, (y, x), np.hypot(dx, dy))
    glow = free & ~lit & (far <= HALO)
    out[glow, :3] = (255, 84, 24)
    out[glow, 3] = 130 * (1 - far[glow] / (HALO + 1)) ** 1.5
    return np.round(out).astype(np.uint8)


def main():
    folder = ROOT / "art/frames/knight"
    k = json.loads((folder / "knight.json").read_text(encoding="utf-8"))
    sheets, cells, seen = {}, [], {}
    for name in ANIMS:
        a = k["anims"][name]
        for i, (r, b) in enumerate(zip(a["rects"], a["blades"])):
            key = "%d,%d,%d" % tuple(r[:3])
            if key in seen:
                continue
            seen[key] = "%s %d" % (name, i)
            s = sheets.setdefault(r[0], np.array(Image.open(folder / k["sheets"][r[0]]).convert("RGBA")))
            pic = s[r[2]:r[2] + r[4], r[1]:r[1] + r[3]]
            line = [b[m] / k["zoom"] - r[5 + m % 2] for m in range(4)]
            g = hot(pic, *blade(pic, line, i in BEHIND.get(name, []), *(d.get(name, {}).get(i, 0) for d in (SEEN, HAND))))
            ys, xs = np.nonzero(g[..., 3])
            y0, x0 = ys.min(), xs.min()
            cells.append((key, g[y0:ys.max() + 1, x0:xs.max() + 1], int(r[5] - PAD + x0), int(r[6] - PAD + y0), pic, r))
    spots, pages = pack.place([(c[1].shape[1], c[1].shape[0]) for c in cells])
    assert len(pages) == 1
    sheet = np.zeros((pages[0][1], pages[0][0], 4), np.uint8)
    boxes = {}
    for (key, g, left, top, _, r), (_, x, y) in zip(cells, spots):
        h, w = g.shape[:2]
        sheet[y:y + h, x:x + w] = g
        boxes[key] = [int(v) for v in (x, y, w, h, left - r[5], top - r[6])]
    out = ROOT / "art/fx/knight"
    Image.fromarray(sheet).save(out / "heat.png", optimize=True)
    (out / "heat.json").write_text(json.dumps({"_note": "His glowing blade (tools/art/fx/knight_heat.py): by the box of his drawing, [x, y, w, h, left, top], from the corner of that box.", "cells": boxes}) + "\n",
                                   encoding="utf-8", newline="\n")
    print(sheet.shape, len(boxes))
    if len(sys.argv) > 1:
        from PIL import ImageDraw
        for p in range(0, len(cells), 20):
            page = Image.new("RGB", (5 * 340, 4 * 350), (150, 170, 150))
            for j, (key, g, left, top, pic, r) in enumerate(cells[p:p + 20]):
                x, y = j % 5 * 340 + 12, j // 5 * 350 + 8
                im = Image.fromarray(pic)
                page.paste(im, (x, y), im)
                im = Image.fromarray(g)
                page.paste(im, (x + left - r[5], y + top - r[6]), im)
                ImageDraw.Draw(page).text((x, y + 326), seen[key])
            page.save(sys.argv[1].replace(".png", "_%d.png" % (p // 20)))


if __name__ == "__main__":
    main()

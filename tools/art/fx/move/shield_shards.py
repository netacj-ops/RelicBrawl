"""The broken shield's shards, cut from two drawings: python -B tools/art/fx/move/shield_shards.py <shield drawing> <bottle drawing>
Five splinters of its glass (cut out of the bottle's drawn pieces, long and pointed, dark and see-through, one edge lit; grey:
the game gives them the player's colour), then five of its bronze rim, each turned in 8 steps (MoveFx._grains, pic "turn").
Turned as drawn, then brought to the art grid: the commonest colour of a patch."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../art/fx/move/shield_shards.png"))
## Each splinter's corners in the bottle's drawing, the first two its lit edge.
CUTS = [[(460, 324), (516, 394), (514, 362), (492, 330)], [(70, 284), (126, 320), (96, 274)], [(533, 258), (510, 300), (540, 286)],
        [(620, 210), (634, 264), (646, 232)], [(876, 538), (888, 610), (858, 578)]]
GLINT = (2,)  # of its 8 turns, three ticks each: there the light catches the edge
SETS = [(sys.argv[2], (255, 0, 255), CUTS, True, 6.8),
        (sys.argv[1], (0, 0, 255), [(378, 209), (716, 232), (418, 295), (378, 484), (820, 243)], False, 5.4)]  # left and top of each piece; px of the drawing an art px


def grid(a, p):  # a: RGBA, one patch an art px
    h, w = int(np.ceil(a.shape[0] / p)), int(np.ceil(a.shape[1] / p))
    out = np.zeros((h, w, 4), "uint8")
    for y in range(h):
        for x in range(w):
            c = a[int(y * p) : int((y + 1) * p), int(x * p) : int((x + 1) * p)].reshape(-1, 4)
            on = c[c[:, 3] > 127]
            if len(on) * 2 >= len(c):
                q, n = np.unique(on[:, :3] // 24, axis=0, return_counts=True)
                out[y, x] = [*np.median(on[(on[:, :3] // 24 == q[n.argmax()]).all(1), :3], 0), 255]
    ys, xs = np.nonzero(out[..., 3])
    return out[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]


pics = []
for path, key, places, grey, px in SETS:
    a = np.array(Image.open(path).convert("RGB")).astype(int)
    lab, _ = ndimage.label(np.abs(a - key).sum(2) > 170, np.ones((3, 3)))
    boxes = ndimage.find_objects(lab)
    for x, y in places if not grey else []:
        k = next(i for i, b in enumerate(boxes) if (b[1].start, b[0].start) == (x, y))
        own = lab[boxes[k]] == k + 1
        c = a[boxes[k]]
        c[..., 2] = np.minimum(c[..., 2], c[..., 1] - 8).clip(0)  # no blue of the ground on the bronze
        c = c * (0.74, 0.70, 0.42)  # its light side is peach as drawn: old bronze
        piece = Image.fromarray(np.dstack([c, own * 255]).astype("uint8"))
        pics += [grid(np.array(piece.rotate(-45 * t, Image.NEAREST, expand=True)), px) for t in range(8)]
    for cut in places if grey else []:
        l = a.max(-1).astype(float)
        body = 70 + 45 * ((l - 40) / 70).clip(0, 1)
        far = max(np.hypot(*np.subtract(p, q)) for p in cut for q in cut)
        mid = np.mean(cut, 0)
        for t in range(8):
            turn = np.deg2rad(45 * t)
            m = np.array([[np.cos(turn), -np.sin(turn)], [np.sin(turn), np.cos(turn)]])
            size = int(far / px) + 4
            at = [tuple(m @ np.subtract(p, mid) / px + size / 2) for p in cut]
            shape, edge = Image.new("L", (size * 8, size * 8)), Image.new("L", (size, size))
            ImageDraw.Draw(shape).polygon([(x * 8, y * 8) for x, y in at], fill=255)
            ImageDraw.Draw(edge).line([(int(x), int(y)) for x, y in at[:2]], fill=255)
            on = np.array(shape).reshape(size, 8, size, 8).mean((1, 3)) > 90
            lit = np.array(edge) > 0
            out = np.zeros((size, size, 4), "uint8")
            for y, x in np.argwhere(on | lit):
                sx, sy = m.T @ (np.array([x, y]) + 0.5 - size / 2) * px + mid
                v = body[int(sy), int(sx)]
                out[y, x] = [v, v, v, 200]
                if lit[y, x]:
                    v = 255 if t in GLINT else 165
                    out[y, x] = [v, v, v, 255 if t in GLINT else 220]
            ys, xs = np.nonzero(out[..., 3])
            pics.append(out[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1])
wide = max(p.shape[1] for p in pics) + 2
high = [max(p.shape[0] for p in pics[r : r + 8]) + 2 for r in range(0, len(pics), 8)]
sheet = np.zeros((sum(high), wide * 8, 4), "uint8")
rects = []
for i, p in enumerate(pics):
    x, y, (h, w) = i % 8 * wide, sum(high[: i // 8]), p.shape[:2]
    sheet[y : y + h, x : x + w] = p
    rects.append([x, y, w, h, -(w // 2), -(h // 2)])
Image.fromarray(sheet).save(OUT, optimize=True)
print('  "shield_shards": {"file":"shield_shards.png","anchor":[0,0],"cell":[1,1],"frames":%d,"rows":1,"rects":%s}' % (len(rects), str(rects).replace(" ", "")))  # for fx.json

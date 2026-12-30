"""The broken shield's shards, cut from two drawings: python -B tools/art/fx/move/shield_shards.py <shield drawing> <bottle drawing>
Five pieces of its glass (the bottle's, grey: the game gives them the player's colour), then five of its bronze rim, each
turned in 8 steps (MoveFx._grains, pic "turn"). Turned as drawn, then brought to the art grid: the commonest colour of a patch."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../art/fx/move/shield_shards.png"))
SETS = [(sys.argv[2], (255, 0, 255), [(451, 317), (505, 254), (61, 260), (851, 532), (984, 629)], True, 4.4),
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
    for x, y in places:
        k = next(i for i, b in enumerate(boxes) if (b[1].start, b[0].start) == (x, y))
        own = lab[boxes[k]] == k + 1
        c = a[boxes[k]]
        if grey:
            own = ndimage.binary_erosion(own, iterations=2)  # the ground's light off its edge
            l = c.max(-1).astype(float)
            lo, hi = np.percentile(l[own], [5, 97])
            c = np.repeat((50 + 205 * ((l - lo) / (hi - lo)).clip(0, 1) ** 0.8)[..., None], 3, 2)
        else:
            c[..., 2] = np.minimum(c[..., 2], c[..., 1] - 8).clip(0)  # no blue of the ground on the bronze
        piece = Image.fromarray(np.dstack([c, own * 255]).astype("uint8"))
        pics += [grid(np.array(piece.rotate(-45 * t, Image.NEAREST, expand=True)), px) for t in range(8)]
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

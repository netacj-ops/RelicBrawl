"""Cuts the drawn movement effects into the game: python -B tools/art/fx/move/cut.py <folder with cut.json and raw/>
cut.json, per sheet: file, kind "wake" (level strips one under the other, each a drawing of the same wake) or "stages" (one
effect side by side), size (art px: a wake's length, or the widest stage's width), colours, and for stages floor (anchor on
the ground line) or the middle; x: where the anchor lies, 0 left to 1 right; pick: the drawings used, in order; right: nothing beyond this
px of the drawing; flat: a wake this many times thinner than drawn; see, tail, red, lift: a ghost; rows: where the strips stand if they touch;
px: art px a texel where it is not one (the Knight's grid: 1.1), size is then in texels; fill: how much of a texel must be drawn (0.5), less keeps thin threads;
frame: the stages stand in equal frames so many px wide and keep their places; part: how far each stage's two halves are pushed outward, texels.
kind "pixelfx": no drawing but real pixelfx frames, rendered by ../dyn/fx/<fx>.js with opts, a row for each of seeds, a texel two of the fighter's own px.
One art px takes the commonest colour of its patch of the drawing; nothing is painted in or blended."""
import json, os, sys, tempfile
import numpy as np
from PIL import Image

SRC = sys.argv[1].rstrip("/\\") + "/"
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../art/fx/move")) + "/"
SUB = 5  # samples a side in one art px


def load(o):
    im = Image.open(os.path.join(SRC, "raw", o["file"])).convert("RGB")
    a = np.asarray(im).astype(int)
    ground = np.median(a[:8].reshape(-1, 3), 0)
    key = int(np.argmax(ground))  # green or blue
    rest = [c for c in range(3) if c != key]
    over = a[..., key] - a[..., rest].max(-1)  # how much of the ground shows through
    on = over < 70
    a = a.copy()
    a[..., key] = np.minimum(a[..., key], a[..., rest].max(-1) + (24 if key == 2 else 6))  # its light off the edges
    if o.get("warm"):  # a gold drawing on blue: no violet edge
        a[..., 2] = np.minimum(a[..., 2], a[..., 1])
        on &= a[..., 0] > 110
    if o.get("ice"):  # a sea drawn green: its teal to the serpent's blue
        a[..., 2] = np.where(a[..., 1] > a[..., 0] + 25, np.maximum(a[..., 2], a[..., 1] + 32).clip(0, 255), a[..., 2])
    if o.get("see"):  # no olive edge on a rose ghost
        a[..., 1] = np.minimum(a[..., 1], a[..., 2] + 6)
        a[..., 2] = np.maximum(a[..., 2], a[..., 1] - 6)
    if o.get("lift"):  # shadows drawn darker than this get its colour
        a = np.where((a.sum(-1) < sum(o["lift"]))[..., None], o["lift"], a)
    if o.get("red"):  # a ghost drawn salmon: a little redder, its bright core stays
        dark = np.minimum(1, (1 - a.min(-1) / 255) * 2.2)
        a[..., 1] = (a[..., 1] - o["red"] * 90 * dark).clip(20)
        a[..., 2] = (a[..., 2] - o["red"] * 80 * dark).clip(20)
    on[:, o.get("right", on.shape[1]) :] = False  # the part of a drawing left out
    q = Image.fromarray(a[on].astype("uint8")[None]).quantize(o.get("colours", 8), method=Image.Quantize.MEDIANCUT, kmeans=3)
    pal = np.array(q.getpalette()[: 3 * o.get("colours", 8)]).reshape(-1, 3)
    idx = np.full(on.shape, -1)
    idx[on] = np.asarray(q)[0]
    return idx, pal


def spans(line, n):
    """The n longest runs of a drawn line or column, in order; gaps under 6 px are inside a run."""
    at = np.nonzero(line)[0]
    runs = np.split(at, np.nonzero(np.diff(at) > 6)[0] + 1)
    while len(runs) > n:  # the smallest gap closes
        k = min(range(len(runs) - 1), key=lambda i: runs[i + 1][0] - runs[i][-1])
        runs[k : k + 2] = [np.concatenate(runs[k : k + 2])]
    assert len(runs) == n, len(runs)
    return [(r[0], r[-1] + 1) for r in runs]


def small(idx, pal, x0, y0, w, h, p, py=None, fill=0.5):
    g = lambda n, o, q: np.floor(o + (np.arange(n * SUB) + 0.5) / SUB * q).astype(int)
    ys, xs = g(h, y0, py or p), g(w, x0, p)
    ok = ((ys >= 0) & (ys < idx.shape[0]))[:, None] & ((xs >= 0) & (xs < idx.shape[1]))
    v = np.where(ok, idx[ys.clip(0, idx.shape[0] - 1)][:, xs.clip(0, idx.shape[1] - 1)], -1)
    v = v.reshape(h, SUB, w, SUB).transpose(0, 2, 1, 3).reshape(h, w, -1)
    cnt = np.stack([(v == i).sum(-1) for i in range(len(pal))], -1)
    return np.dstack([pal[cnt.argmax(-1)], (cnt.sum(-1) >= SUB * SUB * fill) * 255]).astype("uint8")


def rendered(name, o):
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../dyn"))
    import build_dyn
    sh = dict(rows=[(o["fx"], {**o["opts"], "seed": k}) for k in o["seeds"]], n=len(o["seeds"]), vars=1, hold=0, alpha=1, use="")
    with tempfile.TemporaryDirectory() as tmp:
        build_dyn.render({name: sh}, tmp)
        img, e = build_dyn.assemble(sh)
    assert img.shape[1] <= 4096, name
    Image.fromarray(img).save(OUT + name + ".png", optimize=True)
    print(name, e["cell"], e["frames"])
    return dict(file=name + ".png", anchor=e["anchor"], cell=e["cell"], frames=e["frames"], rows=e["rows"], px=o["px"])


def cut(name, o):
    if o["kind"] == "pixelfx":
        return rendered(name, o)
    idx, pal = load(o)
    on = idx >= 0
    n = o.get("n") or len(o.get("rows", [])) or sum(len(l[2]) + 1 if isinstance(l[2], list) else l[2] for l in o["lines"])
    pick = o.get("pick", list(range(n)))
    if o["kind"] == "wake":
        rows = spans(on.sum(1) > 2, n) if "rows" not in o else [(t + int(at[0]), t + int(at[-1]) + 1) for t, b in o["rows"] for at in [np.nonzero(on[t:b].any(1))[0]]]
        at = np.nonzero(on.any(0))[0]
        l, r = at[0], at[-1] + 1
        p = (r - l) / o["size"]
        py = p * o.get("flat", 1)
        h = int(np.ceil(max(b - t for t, b in rows) / py)) + 4
        cells = [small(idx, pal, l, (rows[k][0] + rows[k][1]) / 2 - h * py / 2, o["size"], h, p, py) for k in pick]
        img, anchor = np.concatenate(cells, 0), [0, h // 2]
        entry = dict(cell=[o["size"], h], frames=1, rows=len(pick))
    else:
        boxes = []
        lines = o.get("lines", [[0, on.shape[0], n]])  # [top, bottom, how many or the px between them] where they stand in more than one line
        for top, low, many in lines:
            if o.get("trim"):  # a ground line the model drew under it: so many px of the drawing
                last = np.nonzero(on[top:low].any(1))[0][-1] + top
                on[last + 1 - o["trim"] : low] = False
            if isinstance(many, list):
                parts = [(int(c.min()) + a, int(c.max()) + a + 1) for a, b in zip([0] + many, many + [on.shape[1]]) for c in [np.nonzero(on[top:low, a:b].any(0))[0]]]
            else:
                parts = spans(on[top:low].sum(0) > 1, many)
            for l, r in parts:
                at = np.nonzero(on[top:low, l:r].any(1))[0] + top
                boxes.append((l, r, at[0], at[-1] + 1))
        if "frame" in o:  # stages drawn in equal frames this wide keep their places in them
            f = o["frame"]
            at = [min(b[0] % f for b in boxes), max((b[1] - 1) % f + 1 for b in boxes), min(b[2] for b in boxes), max(b[3] for b in boxes)]
            boxes = [(k * f + at[0], k * f + at[1], at[2], at[3]) for k in range(len(boxes))]
        p = max(b[1] - b[0] for b in boxes) / o["size"]
        w = o["size"] + 4
        floors = [int(np.median([b[3] for b in boxes if top <= b[2] < low])) for top, low, _n in lines for _k in range(len(_n) + 1 if isinstance(_n, list) else _n)]
        up = max(floors[k] - boxes[k][2] for k in pick) if o.get("floor") else max(boxes[k][3] - boxes[k][2] for k in pick)
        h = int(np.ceil(up / p)) + 6
        cells = []
        for k in pick:
            l, r, t, b = boxes[k]
            fx = o.get("x", 0.5)
            x0 = l + (r - l) * fx - w * fx * p
            y0 = floors[k] - (h - 3) * p if o.get("floor") else (t + b) / 2 - h * p / 2
            own = np.full(idx.shape, -1)
            own[t:b, l:r] = idx[t:b, l:r]  # not its neighbour
            if k in o.get("swap", []):  # its two halves change places: crests drawn breaking inward break outward
                m = (l + r) // 2
                own[t:b, l:r] = np.concatenate([idx[t:b, m:r], idx[t:b, l:m]], 1)
            cell = small(own, pal, x0, y0, w, h, p, fill=o.get("fill", 0.5))
            cell[:, : o.get("keep", 0), 3] = 0  # only its front part, from this art px on
            if "part" in o:
                d, m = o["part"][len(cells)], cell.shape[1] // 2
                wide = np.zeros((h, cell.shape[1] + 2 * max(o["part"]), 4), "uint8")
                g = max(o["part"]) - d
                wide[:, g : g + m], wide[:, g + m + 2 * d : g + 2 * d + cell.shape[1]] = cell[:, :m], cell[:, m:]
                cell = wide
            cells.append(cell)
        w = cells[0].shape[1]
        img, anchor = np.concatenate(cells, 1), [round(w * o.get("x", 0.5)), h - 3 if o.get("floor") else h // 2]
        entry = dict(cell=[w, h], frames=len(pick), rows=1)
    if "px" in o:
        entry["px"] = o["px"]
    if o.get("see"):  # see-through; a wake thins out toward its left end down to `tail` of that
        thin = np.interp(np.arange(img.shape[1]) / img.shape[1], [0, 0.8], [o.get("tail", 1), 1])
        img[..., 3] = (img[..., 3] * o["see"] * thin).astype("uint8")
    Image.fromarray(img).save(OUT + name + ".png", optimize=True)
    print(name, entry, "drawing px in one art px: %.1f" % p)
    return dict(file=name + ".png", anchor=anchor, **entry)


if __name__ == "__main__":
    fx = json.load(open(OUT + "fx.json"))["fx"]  # another folder's sheets stay
    for k, o in json.load(open(SRC + "cut.json")).items():
        if os.path.exists(os.path.join(SRC, "raw", o["file"])):  # not drawn yet: its place in move_fx.json waits
            fx[k] = cut(k, o)
    with open(OUT + "fx.json", "w", newline="\n") as f:
        json.dump({"_note": "Written by tools/art/fx/move/cut.py. When each shows: content/move_fx.json.", "fx": fx}, f, indent=1)
        f.write("\n")

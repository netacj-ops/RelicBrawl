"""Cuts the pictures of a fighter driven into the floor for view/buried.gd: python -B tools/art/fx/buried/cut.py <folder of the raw
pictures> [name...]   raw picture on flat blue -> art/fx/buried/<name>.png, rows of equal cells at the game's own pixels, and fx.json.
Drawings are only cut, made smaller and turned grey: the game gives them each map's colour (Buried.STONE)."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parents[4] / "art/fx/buried"
# grid: cells across, down in the raw picture; size: raw px -> art px across and down. A hole is drawn seen from higher than our decks:
# its front slabs (what lies under the row `front`) are pushed `up` raw px (each hole its own) over its back ones, till the pit is a slit. line: the
# floor's line, as a share of the cell's height. The burst: the raw x of each stage's middle and the raw row of the floor; what lies broken
# on it is left out, the hole is there
JOBS = {
    "hole_stone": dict(raw="B1b_hole_stone", grid=(3, 1), size=(0.15, 0.115), front=262, up=(80, 118, 118), top=100, line=0.49, grey=1.0),
    "hole_wood": dict(raw="B2_hole_wood", grid=(3, 1), size=(0.15, 0.115), front=284, up=(80, 130, 130), top=90, line=0.49, grey=1.0,
        gaps=(range(27, 35), range(60, 67)), across=(("B7_slabs_wood", 1, 40, 25, 13, 30), ("B7_slabs_wood", 0, -30, 32, 20, 53), ("B7_slabs_wood", 3, -30, 24, 12, 69))),
    "burst_stone": dict(raw="B3_burst_stone", middles=(210, 566, 938, 1280, 1590, 1890), wide=350, size=(0.24, 0.22), floor=330, grey=0.9),
    "burst_wood": dict(raw="B4_burst_wood", without=((522, 236, 636, 400), (404, 272, 745, 400), (776, 168, 914, 306)),  # a star of splinters, a lump of stones
        middles=(210, 566, 938, 1280, 1590, 1890), wide=350, size=(0.24, 0.22), floor=330, grey=0.9),
    "slabs_stone": dict(raw="B5_slabs_stone", grid=(4, 3), big=(15, 10, 5), grey=0.8),
    "slabs_wood": dict(raw="B7_slabs_wood", grid=(4, 3), big=(19, 13, 7), grain=(-30, 40, 40, -30, -30, -30, -30, -45, -30, -50, -30, -60), grey=0.9),
    "crumbs": dict(raw="B6_crumbs", grid=(4, 2), instead={0: 5, 1: 7}, big=(5, 4), flat=True, grey=0.8)}


def keyed(path):
    """The picture with its blue away: alpha 1 or 0, and the blue that shines in at the edges taken out of the colour."""
    a = np.asarray(Image.open(path).convert("RGB")).astype(float)
    if a[5, 5, 1] > 128:  # on cyan
        on = ndimage.binary_erosion(a[..., 1:].min(-1) - a[..., 0] < 50)
        return np.dstack([a * on[..., None], on * 255.0])
    on = a[..., 2] - np.maximum(a[..., 0], a[..., 1]) < 70
    a[..., 2] = np.where(a[..., 2] > a[..., :2].max(-1) + 34, a[..., :2].max(-1) + 34, a[..., 2])
    return np.dstack([a * on[..., None], on * 255.0])  # colour times cover, for the shrinking


def small(a, w, h):
    """Made smaller by areas, a pixel whole or not there."""
    p = [np.asarray(Image.fromarray(a[..., k].astype("float32"), "F").resize((w, h), Image.BOX)) for k in range(4)]
    cover = p[3] / 255.0
    rgb = np.dstack(p[:3]) / np.maximum(cover, 1e-6)[..., None]
    return np.dstack([rgb.clip(0, 255), np.where(cover > 0.45, 255, 0)]).round().astype("uint8")


def grey(c, light):
    """Grey, its lightest stone near white (or `light` of it), so that the map's colour times this is the map's stone."""
    on = c[..., 3] > 0
    v = c[..., :3] @ np.array([0.3, 0.55, 0.15])
    v = (v / np.percentile(v[on], 97)).clip(0, 1) ** 0.85 * 255 * light
    c[..., :3] = v[..., None].round()
    return c


def loose(a, nx, ny):
    """The pieces of a sheet of loose things, by the cell of the grid their middle is in."""
    h, w = a.shape[:2]
    out = []
    for j in range(ny):
        for i in range(nx):
            c = a[h * j // ny:h * (j + 1) // ny, w * i // nx:w * (i + 1) // nx].copy()
            lab, n = ndimage.label(ndimage.binary_dilation(c[..., 3] > 0, iterations=6))
            keep = lab == 1 + int(np.argmax(ndimage.sum(c[..., 3] > 0, lab, range(1, n + 1))))
            c[~keep] = 0
            ys, xs = np.nonzero(c[..., 3])
            out.append(c[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return out


def board(c, turn):
    """A narrow board out of the middle of a thick piece, along its grain (`turn` degrees, y down)."""
    y, x = np.mgrid[:c.shape[0], :c.shape[1]]
    t = np.radians(turn)
    off = (x - c.shape[1] / 2) * -np.sin(t) + (y - c.shape[0] / 2) * np.cos(t)
    c = c * (np.abs(off) < 0.17 * max(c.shape[:2]))[..., None]
    ys, xs = np.nonzero(c[..., 3])
    return c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def pushed(a, job, up):
    """One hole with its front slabs up against its back ones -> back, front: the pit's black belongs to the back."""
    on = ndimage.binary_opening(a[..., 3] > 0, iterations=6)  # without the thin cracks
    lab, n = ndimage.label(on)
    for k, where in enumerate(ndimage.find_objects(lab), 1):
        if where[0].stop < job["top"]:  # stones that hang in the air
            on[lab == k] = False
    a = a * on[..., None]
    dark = ndimage.binary_opening((a[..., :3].max(-1) < 48) & on, iterations=4)
    lab, n = ndimage.label(dark)
    pit = ndimage.binary_dilation(lab == 1 + int(np.argmax(ndimage.sum(dark, lab, range(1, n + 1)))), iterations=4) & (a[..., :3].max(-1) < 60)
    row = np.arange(a.shape[0])[:, None]
    a[..., :3] = np.where((~pit & on)[..., None], np.maximum(a[..., :3], a[..., :3].mean(-1, keepdims=True) * 0.6 + 24), a[..., :3])  # no black dots round it
    front = a * ((row >= job["front"]) & ~pit)[..., None]
    front = np.vstack([front[up:], np.zeros_like(front[:up])])
    return a * ((row < job["front"]) | pit)[..., None], front


def shut(c, h):
    """The dark stays inside the hole: nothing of it shows in front of the front slabs' upper edge."""
    front = ndimage.binary_opening(c[h:, :, 3] > 0, np.ones((4, 4)))
    xs = np.nonzero(front.any(0))[0]
    edge = np.interp(np.arange(c.shape[1]), xs, front.argmax(0)[xs]) + 3
    c[:h][(np.arange(h)[:, None] > edge) & (c[:h, :, :3].max(-1) < 70)] = 0
    return c


def littered(c, src, job):
    """The left hole of planks is no bowl: its front ring is broken in places and boards lie flat across it. across: (raw picture,
    which piece, its grain, art px across and down, and where its middle is across)."""
    for gap in job["gaps"]:
        c[:, gap.start:gap.stop] = 0
    for k, (raw, which, turn, w, h, x) in enumerate(job["across"]):
        p = small(board(loose(keyed(src / (raw + ".png")), 4, 3)[which], turn), w, h)
        y = 14 + 3 * (k % 2)
        on = p[..., 3] > 0
        c[y:y + h, x - w // 2:x - w // 2 + w][on] = p[on]


def flying(a, job, middle, stage):
    """One stage of the burst: what is off the floor, and in the last two stages the stones that lie there, without the cracks."""
    c = a[:job["floor"] + 60, middle - job["wide"] // 2:middle + job["wide"] // 2].copy()
    last = stage > 3
    lab, n = ndimage.label(ndimage.binary_opening(c[..., 3] > 0, iterations=2 if last else 1))
    for k, (rows, across) in enumerate(ndimage.find_objects(lab), 1):
        if not last and (rows.start + rows.stop) / 2 > job["floor"] - 45 and across.stop - across.start > 45:
            lab[lab == k] = 0
    c *= (lab > 0)[..., None]
    if stage == 1:  # its two big slabs stand like mirror images: the left ones are not up yet
        left = c[:, :job["wide"] // 2].copy()
        c[:, :job["wide"] // 2] = 0
        c[50:, :job["wide"] // 2] = left[:-50]
    return c


def main():
    src, only = Path(sys.argv[1]), sys.argv[2:]
    OUT.mkdir(parents=True, exist_ok=True)
    book = OUT / "fx.json"
    fx = json.loads(book.read_text("utf-8"))["fx"] if book.exists() else {}
    for name, job in JOBS.items():
        path = src / (job["raw"] + ".png")
        if (only and name not in only) or not path.exists():
            continue
        a, (nx, ny) = keyed(path), job.get("grid", (6, 1))
        if "big" in job:
            sizes = [job["big"][k // nx] for k in range(nx * ny)]
            parts = loose(a, nx, ny)
            parts = [parts[job.get("instead", {}).get(k, k)] for k in range(nx * ny)]  # a ball and a star among them are left out
            if "grain" in job:
                parts = [board(p, t) for p, t in zip(parts, job["grain"])]
            cells = [small(p, *[max(1, round(d * s / max(p.shape[:2]))) for d in (p.shape[1], p.shape[0])]) for p, s in zip(parts, sizes)]
            w = h = max(job["big"]) + 1
            if job.get("flat"):
                nx, ny = nx * ny, 1
            sheet = np.zeros((h * ny, w * nx, 4), "uint8")
            for k, c in enumerate(cells):
                y, x = h * (k // nx) + (h - c.shape[0]) // 2, w * (k % nx) + (w - c.shape[1]) // 2
                sheet[y:y + c.shape[0], x:x + c.shape[1]] = c
            anchor = [w // 2, h // 2]
        elif "middles" in job:
            for x0, y0, x1, y1 in job.get("without", ()):
                a[y0:y1, x0:x1] = 0
            cells = [flying(a, job, m, k) for k, m in enumerate(job["middles"])]
            w, h = round(job["wide"] * job["size"][0]), round(cells[0].shape[0] * job["size"][1])
            sheet, anchor = np.hstack([small(c, w, h) for c in cells]), [w // 2, round(job["floor"] * job["size"][1])]
        else:
            w, h = round(a.shape[1] / nx * job["size"][0]), round(a.shape[0] * job["size"][1])
            cells = [a[:, a.shape[1] * i // nx:a.shape[1] * (i + 1) // nx] for i in range(nx)]
            if "front" in job:  # two rows: behind him, before him
                both = [pushed(c, job, up) for c, up in zip(cells, job["up"])]
                h -= round(min(job["up"]) * job["size"][1])
                cells = [np.vstack([p[:a.shape[0] - min(job["up"])] for p in b]) for b in both]
                cells = [shut(small(c, w, 2 * h), h) for c in cells]
                if "gaps" in job:
                    littered(cells[-1][h:], src, job)
                sheet, ny = np.hstack(cells), 2
            else:
                sheet = np.hstack([small(c, w, h) for c in cells])
            anchor = [w // 2, round(h * job["line"])]
        Image.fromarray(grey(sheet, job["grey"]) if job.get("grey") else sheet).save(OUT / f"{name}.png", optimize=True)
        fx[name] = dict(file=f"{name}.png", cell=[w, h], anchor=anchor, frames=nx, rows=ny)
        print(name, w, h, nx, ny)
    book.write_text(json.dumps({"_note": "Written by tools/art/fx/buried/cut.py; shown by view/buried.gd.", "fx": fx}, indent=1) + "\n", "utf-8", newline="\n")


if __name__ == "__main__":
    main()

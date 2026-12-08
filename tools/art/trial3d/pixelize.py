"""Turn render.py's 4x renders into game frames: palette vote, inner lines, outline, strip, GIF, contact sheet.

  python tools/art/trial3d/pixelize.py --raw art/previews/trial3d/raw --anim idle --gear A --out art/previews/trial3d

Per drawing: every render pixel is snapped to the Gladiator's palette (tools/art/frames.py palette_of, plus the
few steel greys gear B needs, EXTRA); each SCALE x SCALE block becomes one game pixel: opaque if at least MIN_COVER of
its render pixels are, coloured by the majority of them (an exact grid, so frames.py's grid-phase search in repixel
is not needed and would shift frames against each other). Then frames.py despeckle, a dark inner line where a
nearer part covers a farther one (from the depth pass), and a 1 px dark outline around the silhouette.
Writes <anim>_<gear>.png (strip, 192 px per drawing), <anim>_<gear>_x3.gif (60 fps game timing, 3x),
<anim>_<gear>_sheet.png (drawings 4x with their frame numbers), frames/<anim>_<gear>_<i>.png.
"""
import argparse, json, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from frames import palette_of, despeckle

REF = "art/reference/gladiator/concept_b_native.png"
EXTRA = ["#3a3d44", "#5a5d63", "#8a8d92"]           # steel/iron greys for gear (none near the player colours)
MIN_COVER = 6                                        # of 16 render pixels; keeps 1 px blades and straps
LINE_DEPTH = 1.25                                    # game px: a nearer neighbour by more than this draws an inner line
PINHOLE = 6                                          # px: enclosed background holes this small are closed (see outline)
BG = (176, 176, 186, 255)


def palette():
    pal = palette_of(REF)
    extra = np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in EXTRA], float)
    return np.concatenate([pal, extra])


def reduce(rgba, depth, pal, s):
    """(game RGBA, game depth in byte units) by majority vote over s x s blocks."""
    H, W = rgba.shape[0] // s, rgba.shape[1] // s
    on = rgba[..., 3] > 127
    idx = np.abs(rgba[..., :3].astype(float)[:, :, None, :] - pal[None, None]).sum(-1).argmin(-1)
    blk = lambda a: a.reshape(H, s, W, s).swapaxes(1, 2).reshape(H, W, s * s)
    on_b, idx_b, d_b = blk(on), blk(idx), blk(depth.astype(float))
    counts = np.stack([((idx_b == k) & on_b).sum(-1) for k in range(len(pal))], -1)
    win = counts.argmax(-1)
    opaque = on_b.sum(-1) >= MIN_COVER
    mine = (idx_b == win[..., None]) & on_b
    dep = np.where(mine.any(-1), (d_b * mine).sum(-1) / np.maximum(mine.sum(-1), 1), 0)
    out = np.zeros((H, W, 4), np.uint8)
    out[opaque, :3] = pal[win[opaque]].astype(np.uint8); out[opaque, 3] = 255
    return out, np.where(opaque, dep, 0)


def nearest(pal, rgb):
    return pal[np.abs(pal - np.asarray(rgb, float)).sum(-1).argmin()].astype(np.uint8)


def lines(a, dep, pal, step):
    """Darken pixels that sit just behind a nearer part: a 4-neighbour nearer by more than LINE_DEPTH on top of the
    slope the surface already has through this pixel (its step to the pixel on the other side). The slope term keeps
    curved and tilted surfaces (helmet dome, crest slats, a shield seen at an angle) free of speckle and flicker;
    a silhouette pixel (nothing on the other side) gets no inner line, so the outline is never doubled."""
    on = a[..., 3] > 0
    p = np.pad(np.where(on, dep, np.nan), 1, constant_values=np.nan)
    sh = lambda dy, dx: p[1 + dy:1 + dy + a.shape[0], 1 + dx:1 + dx + a.shape[1]]
    near = np.zeros_like(on)
    with np.errstate(invalid="ignore"):                  # nan (no pixel there) compares False
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            near |= sh(dy, dx) - sh(0, 0) - np.maximum(sh(0, 0) - sh(-dy, -dx), 0) > LINE_DEPTH / step
    out = a.copy()
    for y, x in zip(*np.nonzero(on & near)):
        out[y, x, :3] = nearest(pal, a[y, x, :3] * 0.45)
    return out


def outline(a, pal):
    on = a[..., 3] > 0
    p = np.pad(on, 1)
    edge = ~on & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
    out = a.copy()
    out[edge, :3] = pal[pal.sum(-1).argmin()].astype(np.uint8); out[edge, 3] = 255
    # a gap of a few px between two parts (armpit, fist, shield arm) leaves background ringed by outline: it reads
    # as an eye. Close enclosed holes of up to PINHOLE px with the outline colour; real gaps (body to shield) stay.
    lab, _ = ndimage.label(out[..., 3] == 0)
    small = np.bincount(lab.ravel()) <= PINHOLE
    small[0] = False; small[np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))] = False
    out[small[lab], :3] = pal[pal.sum(-1).argmin()].astype(np.uint8); out[small[lab], 3] = 255
    return out


def frame(raw, meta, d, pal):
    rgba = np.array(Image.open(raw / d["file"]).convert("RGBA"))
    z = np.array(Image.open(raw / d["file"].replace(".png", "_z.png")).convert("RGBA"))[..., 0]
    a, dep = reduce(rgba, z, pal, meta["scale"])
    a = despeckle(a)
    dep = np.where(a[..., 3] > 0, dep, 0)
    step = 2 * meta["depth_span"] / 255                  # game px per depth byte
    return outline(lines(a, dep, pal, step), pal)


def on_bg(a, k):
    im = Image.new("RGBA", (a.shape[1], a.shape[0]), BG); im.alpha_composite(Image.fromarray(a))
    return im.resize((a.shape[1] * k, a.shape[0] * k), Image.NEAREST)


def compare(out, k=4):
    """rest_<gear>_x4.png, and rest_vs_reference.png: the native reference, rest A and rest B at the same pixel scale,
    feet on the same row, each figure centred on x = 96 of its cell."""
    ref = np.array(Image.open(pathlib.Path(__file__).resolve().parents[3] / REF).convert("RGBA"))
    cells, labels = [], []
    for g in "AB":
        f = np.array(Image.open(out / f"rest_{g}.png").convert("RGBA"))
        on_bg(f, k).save(out / f"rest_{g}_x4.png")
        cells.append(f); labels.append(f"rest {g}")
    W, H = cells[0].shape[1], cells[0].shape[0]
    foot = max(np.nonzero(cells[0][..., 3])[0])
    ys, xs = np.nonzero(ref[..., 3])
    cell = np.zeros_like(cells[0])
    oy, ox = foot - ys.max(), 96 - (xs.min() + xs.max() + 1) // 2
    cell[oy + ys, ox + xs] = ref[ys, xs]
    cells.insert(0, cell); labels.insert(0, "reference (native)")
    top = max(0, min(np.nonzero(c[..., 3])[0].min() for c in cells) - 6)
    x0 = max(0, min(np.nonzero(c[..., 3])[1].min() for c in cells) - 6)
    x1 = min(W, max(np.nonzero(c[..., 3])[1].max() for c in cells) + 7)
    w = x1 - x0
    sheet = Image.new("RGBA", (w * k * len(cells), (H - top) * k + 24), BG)
    dr = ImageDraw.Draw(sheet)
    for n, (c, lab) in enumerate(zip(cells, labels)):
        sheet.paste(on_bg(c[top:, x0:x1], k), (n * w * k, 24))
        ys = np.nonzero(c[..., 3])[0]
        dr.text((n * w * k + 6, 6), f"{lab}: {ys.max() - ys.min() + 1} px tall", fill=(0, 0, 0, 255))
    sheet.save(out / "rest_vs_reference.png")
    print(f"COMPARE OK -> {out / 'rest_vs_reference.png'}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw"); ap.add_argument("--anim"); ap.add_argument("--gear", default="A")
    ap.add_argument("--out", required=True); ap.add_argument("--compare", action="store_true")
    a = ap.parse_args()
    if a.compare:
        return compare(pathlib.Path(a.out))
    raw, out = pathlib.Path(a.raw), pathlib.Path(a.out)
    (out / "frames").mkdir(parents=True, exist_ok=True)
    meta = json.loads((raw / f"{a.anim}_{a.gear}.json").read_text(encoding="utf-8"))
    pal = palette()
    W, H = meta["cell"]
    frames = []
    for d in meta["drawings"]:
        if not (raw / d["file"]).exists():
            continue
        f = frame(raw, meta, d, pal)
        Image.fromarray(f).save(out / "frames" / f"{a.anim}_{a.gear}_{d['i']}.png")
        frames.append((d, f))
    assert frames, "no rendered drawings found"
    strip = Image.new("RGBA", (W * len(frames), H))
    for k, (d, f) in enumerate(frames):
        strip.paste(Image.fromarray(f), (k * W, 0))
    strip.save(out / f"{a.anim}_{a.gear}.png")
    # GIF at game timing: each drawing for its held frames at 60 fps (GIF delays are 10 ms steps, rounded cumulatively)
    ims, durs, t = [], [], 0.0
    for d, f in frames:
        t0 = round(t / 10) * 10; t += d["hold"] * 1000 / 60
        ims.append(on_bg(f, 3).convert("P", palette=Image.ADAPTIVE)); durs.append(max(20, round(t / 10) * 10 - t0))
    ims[0].save(out / f"{a.anim}_{a.gear}_x3.gif", save_all=True, append_images=ims[1:], duration=durs, loop=0, disposal=2)
    # contact sheet, 4x, with each drawing's first game frame and hold
    k = 4
    sheet = Image.new("RGBA", (W * k * len(frames), H * k + 24), BG)
    dr = ImageDraw.Draw(sheet)
    for n, (d, f) in enumerate(frames):
        sheet.paste(on_bg(f, k), (n * W * k, 24))
        act = any(lo <= d["at"] <= hi for lo, hi in meta.get("active", []))
        dr.text((n * W * k + 6, 6), f"#{d['i']}  frame {d['at']}  hold {d['hold']}" + ("  HIT" if act else ""), fill=(0, 0, 0, 255))
    sheet.save(out / f"{a.anim}_{a.gear}_sheet.png")
    print(f"PIXELIZE OK {a.anim} {a.gear}: {len(frames)} drawings -> {out}")


if __name__ == "__main__":      # check_attack.py imports palette()
    main()

"""Image-redraw route: the 3D rig gives pose and timing, an image model draws the look.

  python redraw.py poses <big_dir> <anim> <out_dir> [<drawing> ...]
      crop 12x renders (render_hf.py at scale 12) to square pose pictures to send to the image model
  python redraw.py cells <big_dir> <anim> <draw_dir> <reference.png> [height] [blade=1.15] [size=1.15]
      draw_dir/draw_NN.png (the model's drawings) -> draw_dir/cell_NN.png at game size:
      cut out, sized and placed by best overlap with the 3D pose's silhouette, colours snapped to the reference.
      With "height" the size is the pose's exact height instead: for loops (a run), where a 5% size change between
      drawings shows as a pop. Only for moves whose sword stays between head and feet.
      blade=F makes the sword F times as long, measured from the hands (the owner: "make his sword slightly longer").
      size=F draws the figure F times as large about the ground point (the Ronin: 1.15, to stand as tall as the Gladiator).

Cells are CELL_W x 160 with the ground point at (GROUND_X, 143): wider than the 192 px game cell so a lunge fits.
"""
import glob
import re
import sys
from collections import deque

import numpy as np
from PIL import Image

SCALE = 12                       # the big renders' pixels per art pixel
BOX = (588, 347, 2016, 1775)     # one window for every pose picture, so the figure's size in frame never changes
CELL_W, GROUND_X, GROUND_Y, PAD = 256, 112, 144, 16
Q = 4                            # silhouettes are compared at 4x art size
BLADE_LUM = 105                  # brighter than this is sword steel (the Ronin's palette; sandals and hands are darker)


def big(big_dir, anim, n):
    return Image.open(f"{big_dir}/{anim}_A_{n}.png").convert("RGBA")


def poses(big_dir, anim, out, drawings):
    """drawings: the ones to make pictures of; none = every render of the move. One window for the whole move: BOX,
    or a larger square about the move's own extent when a pose leaves it (a sword straight up, a body lying down)."""
    drawings = drawings or sorted(int(re.findall(r"_A_(\d+)\.png$", f)[0]) for f in glob.glob(f"{big_dir}/{anim}_A_*.png")
                                  if re.search(r"_A_\d+\.png$", f))
    ims = {n: big(big_dir, anim, n) for n in drawings}
    bs = [im.getbbox() for im in ims.values()]
    x0, y0, x1, y1 = min(b[0] for b in bs), min(b[1] for b in bs), max(b[2] for b in bs), max(b[3] for b in bs)
    box = BOX
    if not (BOX[0] <= x0 and BOX[1] <= y0 and x1 <= BOX[2] and y1 <= BOX[3]):
        side = max(BOX[2] - BOX[0], x1 - x0 + 120, y1 - y0 + 120)
        box = ((x0 + x1 - side) // 2, (y0 + y1 - side) // 2, (x0 + x1 + side) // 2, (y0 + y1 + side) // 2)
    for n, im in ims.items():
        bg = Image.new("RGBA", (box[2] - box[0],) * 2, (200, 200, 205, 255))
        bg.paste(im, (-box[0], -box[1]), im)
        bg.convert("RGB").resize((1024, 1024), Image.LANCZOS).save(f"{out}/pose_{n:02d}.png")


def cut(im, tol=40, holes=False):
    """The figure without its background: the picture's own alpha, else everything not reachable from the border through background colour.
    tol: how far from the background colour still counts as background. On black backgrounds use about 20, or the
    figure's dark outline goes with it. holes: also cut thick background-coloured blobs enclosed by the figure (the gap
    between an arm and the body); thin dark lines stay."""
    a = np.array(im.convert("RGBA")).astype(int)
    if a[..., 3].min() < 200:
        m = a[..., 3] > 150
    else:
        bg = np.median(np.concatenate([a[:8].reshape(-1, 4), a[-8:].reshape(-1, 4)]), axis=0)[:3]
        far = np.abs(a[..., :3] - bg).sum(-1) > tol
        h, w = far.shape
        seen = np.zeros_like(far)
        q = deque([(0, x) for x in range(w)] + [(h - 1, x) for x in range(w)] + [(y, 0) for y in range(h)] + [(y, w - 1) for y in range(h)])
        while q:
            y, x = q.popleft()
            if 0 <= y < h and 0 <= x < w and not seen[y, x] and not far[y, x]:
                seen[y, x] = True
                q.extend(((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)))
        m = ~seen
        if holes:
            from scipy import ndimage
            blob = ndimage.binary_opening(~far & m, iterations=3)   # background colour at least 7 px thick
            m &= ~blob
    a[..., 3] = np.where(m, 255, 0)
    out = Image.fromarray(a.astype(np.uint8))
    return out.crop(out.getbbox())


def fit(pose_mask, d, by_height=False):
    """Scale and position (in Q-pixels) at which the drawing's silhouette best overlaps the pose's; feet stay on the pose's lowest row."""
    ys, xs = np.nonzero(pose_mask)
    bottom, pw, ph = ys.max() + 1, xs.max() + 1 - xs.min(), ys.max() + 1 - ys.min()
    k0 = ph / d.height if by_height else (ph / d.height + pw / d.width) / 2
    dm = d.getchannel("A")
    best = (-1.0,)
    for f in ((1.0,) if by_height else np.arange(0.84, 1.17, 0.02)):
        w, h = max(1, round(d.width * k0 * f)), max(1, round(d.height * k0 * f))
        m = np.array(dm.resize((w, h), Image.NEAREST)) > 127
        x0 = round(xs.mean() - np.nonzero(m)[1].mean())
        for dx in range(-16, 17, 2):
            canvas = np.zeros_like(pose_mask)
            x, y = x0 + dx, bottom - h
            sx, sy = max(0, -x), max(0, -y)
            part = m[sy:, sx:][:canvas.shape[0] - max(y, 0), :canvas.shape[1] - max(x, 0)]
            canvas[max(y, 0):max(y, 0) + part.shape[0], max(x, 0):max(x, 0) + part.shape[1]] = part
            iou = (canvas & pose_mask).sum() / max(1, (canvas | pose_mask).sum())
            if iou > best[0]:
                best = (iou, k0 * f / Q, x / Q, bottom / Q)
    return best


def sword(a):
    """The sword in a cell: its pixels (y, x), and its line as centre, direction (hands to tip) and each pixel's place along it.
    The sword is the longest run of bright pixels."""
    lum = a[..., :3].astype(int).sum(-1) // 3
    bright = (a[..., 3] > 0) & (lum > BLADE_LUM)
    left, best = bright.copy(), []
    for y, x in zip(*np.nonzero(bright)):
        if left[y, x]:
            comp, q = [], deque([(y, x)])
            left[y, x] = False
            while q:
                cy, cx = q.popleft()
                comp.append((cy, cx))
                for ny in range(max(cy - 1, 0), min(cy + 2, a.shape[0])):
                    for nx in range(max(cx - 1, 0), min(cx + 2, a.shape[1])):
                        if left[ny, nx]:
                            left[ny, nx] = False
                            q.append((ny, nx))
            if np.ptp(comp, axis=0).sum() > (np.ptp(best, axis=0).sum() if best else 0):
                best = comp
    pts = np.array(best, float)
    assert np.ptp(pts, axis=0).max() >= 20, "no sword found"
    c = pts.mean(0)
    u = np.linalg.eigh(np.cov((pts - c).T))[1][:, -1]
    body = np.argwhere(a[..., 3] > 0).mean(0)
    if (body - c) @ u > 0:
        u = -u                                   # u points from the hands to the tip
    return best, c, u, (pts - c) @ u


def lengthen(a, f):
    """The cell with its sword f times as long; only its outer end moves."""
    best, c, u, along = sword(a)
    ext = (along.max() - along.min()) * (f - 1)
    shift = np.rint(u * ext).astype(int)
    out = a.copy()
    # the outer part of the sword, with its outline, copied further out: a whole-pixel move, so the line stays as drawn
    for (y, x), s in zip(best, along):
        if s >= along.max() - 2 * ext:
            for ny in range(max(y - 1, 0), min(y + 2, a.shape[0])):
                for nx in range(max(x - 1, 0), min(x + 2, a.shape[1])):
                    if a[ny, nx, 3]:
                        ty, tx = ny + shift[0], nx + shift[1]
                        assert 0 <= ty < a.shape[0] and 0 <= tx < a.shape[1], "the longer sword leaves the cell"
                        out[ty, tx] = a[ny, nx]
    return out


def cells(big_dir, anim, draw_dir, reference, by_height=False, blade=1.0, size=1.0):
    ref = np.array(Image.open(reference).convert("RGBA"))
    px = ref[ref[..., 3] > 200][:, :3]
    pal = Image.fromarray(px.reshape(-1, 1, 3)).quantize(32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    for path in sorted(glob.glob(f"{draw_dir}/draw_*.png")):
        n = int(re.findall(r"draw_(\d+)\.png", path)[0])
        pose = big(big_dir, anim, n).getchannel("A")
        pose_mask = np.array(pose.resize((pose.width * Q // SCALE, pose.height * Q // SCALE), Image.BOX)) > 127
        d = cut(Image.open(path))
        iou, k, x, bottom = fit(pose_mask, d, by_height)
        k, x, bottom = k * size, GROUND_X - PAD + (x + PAD - GROUND_X) * size, GROUND_Y + (bottom - GROUND_Y) * size
        w, h = max(1, round(d.width * k)), max(1, round(d.height * k))
        a = np.array(d).astype(float)
        a[..., :3] *= a[..., 3:] / 255          # premultiplied, so the shrink does not pull in background colour
        s = np.array(Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.BOX)).astype(float)
        al = s[..., 3]
        rgb = np.where(al[..., None] > 0, s[..., :3] * 255 / np.maximum(al[..., None], 1), 0).clip(0, 255).astype(np.uint8)
        q = np.array(Image.fromarray(rgb).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        cell = Image.new("RGBA", (CELL_W, 160))
        x0, y0 = round(x) + PAD, round(bottom) - h
        if x0 < 0 or y0 < 0 or x0 + w > CELL_W or y0 + h > 160:
            print(f"{anim} {n:2d}: CLIPPED at the cell edge ({x0},{y0},{x0 + w},{y0 + h})")
        cell.alpha_composite(Image.fromarray(np.dstack([q, np.where(al > 127, 255, 0).astype(np.uint8)])), (round(x) + PAD, round(bottom) - h))
        if blade != 1:
            try:
                cell = Image.fromarray(lengthen(np.array(cell), blade))
            except AssertionError as e:          # a hidden or edge-on sword: the cell stays as drawn
                print(f"{anim} {n:2d}: sword not lengthened ({e})")
        cell.save(f"{draw_dir}/cell_{n:02d}.png")
        print(f"{anim} {n:2d}: overlap {iou:.2f}, {1 / k:.2f} drawing px per art px, {w}x{h}")


if __name__ == "__main__":
    cmd, big_dir, anim, where = sys.argv[1:5]
    if cmd == "poses":
        poses(big_dir, anim, where, [int(v) for v in sys.argv[5:]])
    else:
        cells(big_dir, anim, where, sys.argv[5], "height" in sys.argv[6:], next((float(v[6:]) for v in sys.argv[6:] if v.startswith("blade=")), 1.0),
              next((float(v[5:]) for v in sys.argv[6:] if v.startswith("size=")), 1.0))

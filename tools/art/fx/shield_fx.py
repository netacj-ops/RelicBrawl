"""shield_fx.py: the shield bubble's two pixelfx sheets, read by art/shaders/shield_bubble.gdshader (the owner: "a
translucent shimmering animated shield bubble"; he wants real pixelfx frames, never code that imitates them). Real
frames, cut only, white (the shader colours them); rendered with build_pfx.py's pipeline.

  shield_twinkle.png  one of pickups/collect-burst's hanging twinkles, followed through its wink: 9x9 cells
  shield_ripple.png   water/ripples' plink and its one ring, for a hit: the bright lines only

  python -B tools/art/fx/shield_fx.py     art/fx/shield_twinkle.png, shield_ripple.png and their fx.json entries
"""
import json
import os
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import build_pfx as bp  # noqa: E402

SCR = pathlib.Path("D:/RelicBrawl-work/scratch/sh-fx")
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
RIPPLE_LIMIT = [0.30, 0.45, 0.50, 0.50, 0.55, 0.62, 0.66, 0.69]   # each drawing's ring ends inside this (the ellipse's own measure)
RIPPLE_KEEP = [1, 1, 1, 1, 1, 1, 0.75, 0.5]                       # the last two thin out on a Bayer step, never by alpha


def frames(name, pid):
    out = bp.render(name, pid, bp.GREY, False, {})
    return [np.array(Image.open(f).convert("RGBA")) for f in sorted((out / "frames").glob("*.png"))]


def twinkle():
    """The longest-lived small blob of collect-burst's tail, each drawing cut 9x9 round it."""
    fs = frames("sh_twinkle", "pickups/collect-burst")[12:]
    eight = np.ones((3, 3))
    best = []
    lab0, n0 = ndimage.label(fs[0][..., 3] > 0, structure=eight)
    for c in ndimage.center_of_mass(fs[0][..., 3] > 0, lab0, range(1, n0 + 1)):
        track, at = [], np.array(c)
        for a in fs:
            lab, n = ndimage.label(a[..., 3] > 0, structure=eight)
            if n == 0:
                break
            cs = np.array(ndimage.center_of_mass(a[..., 3] > 0, lab, range(1, n + 1)))
            d = np.abs(cs - at).max(axis=1)
            k = int(d.argmin())
            if d[k] > 3 or int((lab == k + 1).sum()) > 9:   # lost it, or it is a piece of the ring
                break
            at = cs[k]
            y, x = np.round(at).astype(int)
            track.append(a[y - 4:y + 5, x - 4:x + 5].copy() * (lab[y - 4:y + 5, x - 4:x + 5] == k + 1)[..., None])
        big = max((int((t[..., 3] > 0).sum()) for t in track), default=0)
        if len(track) > len(best) and big >= 9 and all(t.shape == (9, 9, 4) for t in track):
            best = track
    for t in best:
        t[..., :3] = 255
    return best, (4, 4)


def ripple():
    """8 drawings from the plink. The loop's older rings and its next plink are cut."""
    cx, cy, rx, ry = 68, 30, 59, 16   # pixelfx's pivot (the plink) and the loop's outer ring
    fs = frames("sh_ripple", "water/ripples")[1:17:2]
    h, w = fs[0].shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    rho = np.hypot((xx - cx) / rx, (yy - cy) / ry)
    out = []
    for i, a in enumerate(fs):
        on = (a[..., 0] > 150) & (a[..., 3] > 0) & (rho < RIPPLE_LIMIT[i]) & (BAYER[yy % 4, xx % 4] < RIPPLE_KEEP[i])
        if i == 7:
            on &= rho > 0.2
        b = np.zeros_like(a)
        b[on] = 255
        out.append(b)
    ys, xs = np.nonzero(np.any([b[..., 3] for b in out], axis=0))
    hx, hy = max(cx - xs.min(), xs.max() - cx), max(cy - ys.min(), ys.max() - cy)
    return [b[cy - hy:cy + hy + 1, cx - hx:cx + hx + 1] for b in out], (int(hx), int(hy))


if __name__ == "__main__":
    bp.SRC = SCR / "src"
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    p = bp.ROOT / "art/fx/fx.json"
    man = json.loads(p.read_text(encoding="utf-8"))
    for name, (cells, anchor), src, use in (
            ("shield_twinkle", twinkle(), "pixelfx pickups/collect-burst, one twinkle cut by shield_fx.py",
             "the shield bubble's twinkles: drawn by art/shaders/shield_bubble.gdshader, not by effects.gd"),
            ("shield_ripple", ripple(), "pixelfx water/ripples, the plink and its ring cut by shield_fx.py",
             "shield_hit: the ripple on the bubble, drawn by art/shaders/shield_bubble.gdshader, not by effects.gd")):
        Image.fromarray(np.concatenate(cells, 1)).save(bp.ROOT / f"art/fx/{name}.png")
        man["fx"][name] = {"file": f"{name}.png", "cell": [int(cells[0].shape[1]), int(cells[0].shape[0])],
                           "frames": len(cells), "ticks": bp.TICKS, "anchor": list(anchor), "use": use, "source": src}
        print(name, man["fx"][name]["cell"], len(cells))
    # the shader's own numbers: 18 twinkle cells of 9x9, 8 ripple cells of 73x21
    assert (man["fx"]["shield_twinkle"]["cell"], man["fx"]["shield_twinkle"]["frames"]) == ([9, 9], 18)
    assert (man["fx"]["shield_ripple"]["cell"], man["fx"]["shield_ripple"]["frames"]) == ([73, 21], 8)
    p.write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")

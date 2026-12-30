"""A fighter's light maps: for each of his sheets a small picture that tells the light how his drawings are formed.

    python tools/art/atlas/light_map.py <fighter> [<fighter> ...]     (no name: every fighter in art/frames)

Made from the finished sheets alone, no hand work and no values per fighter. Run it after a fighter's sheets are
packed, so a new fighter has his maps by himself.
art/frames/<fighter>/<sheet>_light.png is a quarter of the sheet's width and height:
  red, green  which way the surface faces there, left-right and up-down (0.5: toward the viewer)
  blue        calm: a bare face, or a part thinner than about 4 game px (a staff, a fringe): light shade at most, no rim
  alpha       the rim: how near his outline's inside, on parts wide enough to carry one (never 0: it is not transparency)
art/shaders/fighter_light.gdshader reads it smoothly, so the light turns slowly across a part and the drawing's own
fine detail goes through unchanged.
"""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

LUM = np.array([0.299, 0.587, 0.114], np.float32)
SMALL = 4  # the map's texel in sheet texels
BLURS = (2.0, 4.0, 8.0, 16.0)  # texels: added up they give a rounded form with no ridge down its middle
PAD = 48


def parts(rgb, inside):
    """His parts, numbered from 1: what his dark inner lines divide (cloak, body, arm, weapon), small scraps joined to
    the part beside them. 0 outside him."""
    lines = inside & ((rgb @ LUM) < 0.13)
    lab, n = nd.label(inside & ~lines)
    if n == 0:
        return inside.astype(np.int32)
    size = np.bincount(lab.ravel(), minlength=n + 1)
    keep = size >= max(200, int(0.03 * inside.sum()))
    keep[0] = False
    if not keep.any():
        return inside.astype(np.int32)
    idx = nd.distance_transform_edt(~keep[lab], return_distances=False, return_indices=True)
    lab = lab[idx[0], idx[1]]
    lab[~inside] = 0
    return lab


def light_map(a, zoom):
    """One drawing, rgba 0..1 (H, W, 4), `zoom` game px a texel -> (H, W, 4) float: the map at the drawing's own size."""
    a = np.pad(a.astype(np.float32), ((PAD, PAD), (PAD, PAD), (0, 0)))
    rgb, inside = a[..., :3], a[..., 3] >= 0.5
    out = np.zeros(a.shape[:2] + (4,), np.float32)
    out[..., :2] = 0.5
    out[..., 3] = 0.02
    if not inside.any():
        return out[PAD:-PAD, PAD:-PAD]
    lab = parts(rgb, inside)
    slope = np.zeros(a.shape[:2] + (2,), np.float32)
    for k, box in enumerate(nd.find_objects(lab), 1):
        if box is None:
            continue
        box = tuple(slice(max(s.start - PAD, 0), s.stop + PAD) for s in box)
        mine = (lab[box] == k).astype(np.float32)
        h = sum(s * nd.gaussian_filter(mine, s) for s in BLURS)
        gy, gx = np.gradient(h)
        slope[box][..., 0] -= gx * mine  # the surface faces away from where it rises
        slope[box][..., 1] -= gy * mine
    across = nd.maximum_filter(nd.distance_transform_edt(inside), size=11)  # half of how wide he is there, texels
    half = 2.0 / zoom  # 4 game px across
    # a narrow part (a blade, a forearm) is all edge: it turns less, or its far half would go black
    slope *= np.clip(across / (4.0 * half), 0.3, 1.0)[..., None]
    slope = nd.gaussian_filter(slope, (2.0, 2.0, 0.0)) * inside[..., None]
    out[..., :2] = np.clip(slope * 0.5, -1.0, 1.0) * 0.5 + 0.5
    # calm: bare skin at head height, and what is too thin to carry form
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx, mn = rgb.max(-1), rgb.min(-1)
    tone = (r > g) & (g > b) & (mx - mn > 0.10) & (mx - mn < 0.65) & (r - b > 0.08) & (g - b < (r - b) * 0.78) & (mx > 0.16)
    rows = np.where(inside.any(1))[0]
    # his upper half, so a face under a headdress, a hood or a helmet's edge counts as one: full there, less below
    head = np.clip(1.0 - (np.arange(a.shape[0]) - rows[0] - 0.5 * (rows[-1] - rows[0])) / 12.0, 0.35, 1.0)[:, None]
    tone = nd.binary_closing(tone & inside, iterations=3)  # war paint, a moustache: inside the face, part of it
    face = np.clip(nd.gaussian_filter(tone.astype(np.float32), 2.5) * 1.8, 0.0, 1.0) * head
    thin = nd.gaussian_filter(np.clip((half + 0.6 - across) / 1.2, 0.0, 1.0).astype(np.float32), 1.5)
    # a blade: grey or blue steel, up to about 7 game px across. It keeps near the drawing's brightness, runes and all
    steel = (np.abs(r - g) + np.maximum(g - b, 0.0) < 0.14) & (mx > 0.3) & inside
    # ... or a long piece of steel of its own (a claymore before his body): many times longer than wide
    lab, n = nd.label(steel)
    ids = np.arange(1, n + 1)
    wide = nd.maximum(nd.distance_transform_edt(steel), lab, ids) if n else np.zeros(0)
    long = np.concatenate([[False], (nd.sum(steel, lab, ids) > 14.0 * (wide * wide + 1.0)) & (wide <= 1.5 * half)]) if n else np.zeros(1, bool)
    blade = np.maximum(steel * np.clip((2.0 * half - across) / (0.4 * half), 0.0, 1.0), long[lab])
    blade = nd.gaussian_filter(blade.astype(np.float32), 1.5)
    out[..., 2] = np.maximum(np.maximum(face, thin), blade) * inside
    # the rim's band: just inside his outline, by the whole figure's soft edge so no notch of it shows
    soft = nd.gaussian_filter(inside.astype(np.float32), 2.5)
    out[..., 3] = 0.02 + 0.98 * np.clip((0.97 - soft) / 0.25, 0.0, 1.0) * (1.0 - np.clip(thin * 1.5, 0.0, 1.0)) * inside
    return out[PAD:-PAD, PAD:-PAD]


def small(full):
    """A whole sheet's map at a quarter of its size."""
    h, w = full.shape[:2]
    full = np.pad(full, ((0, -h % SMALL), (0, -w % SMALL), (0, 0)), mode="edge")
    return full.reshape(full.shape[0] // SMALL, SMALL, full.shape[1] // SMALL, SMALL, 4).mean((1, 3))


def make(folder):
    """Every sheet of the fighter in `folder` (art/frames/<fighter>); returns the files written."""
    who = os.path.basename(os.path.normpath(folder))
    man = json.load(open(os.path.join(folder, who + ".json")))
    rects = {}
    for anim in man["anims"].values():
        for r in anim.get("rects", []):
            rects.setdefault(int(r[0]), set()).add(tuple(int(v) for v in r[1:5]))
    done = []
    for s, name in enumerate(man.get("sheets", [])):
        sheet = np.asarray(Image.open(os.path.join(folder, name)).convert("RGBA"), np.float32) / 255.0
        full = np.zeros(sheet.shape[:2] + (4,), np.float32)
        full[..., :2] = 0.5
        full[..., 3] = 0.02
        for x, y, w, h in sorted(rects.get(s, ())):
            full[y:y + h, x:x + w] = light_map(sheet[y:y + h, x:x + w], float(man["zoom"]))
        out = os.path.join(folder, os.path.splitext(name)[0] + "_light.png")
        Image.fromarray((np.clip(small(full), 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8), "RGBA").save(out, optimize=True)
        done.append(out)
    for old in glob.glob(os.path.join(folder, "*_light.png")):  # of a sheet that is gone
        if os.path.abspath(old) not in [os.path.abspath(d) for d in done]:
            os.remove(old)
    return done


if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "art", "frames")
    names = sys.argv[1:] or sorted(os.path.basename(os.path.dirname(p)) for p in glob.glob(os.path.join(root, "*", "*.json"))
                                   if os.path.basename(p)[:-5] == os.path.basename(os.path.dirname(p)))
    for name in names:
        print(name, len(make(os.path.join(root, name))), "light maps")

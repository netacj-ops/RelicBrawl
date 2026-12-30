"""Cuts a fighter's big drawings as finely as the Warchief's (0.4432 game px a texel) and packs them into trimmed sheets.

  python tools/art/atlas/fine.py knight                 every animation: art/frames/knight/sheet_N.png and knight.json

Three files say what is where; nothing here measures or decides a pose:
- art/frames/<fighter>/<fighter>.json has the animations and all their times. Only "sheets", "zoom" and "rects" are written.
- tools/art/atlas/<fighter>_cells.json has one row a drawing shown, in the order of "at":
  [drawing (a name, or a path from one of RELIC_RAW's folders), x, y, scale, dx, dy, lean x, lean y, mirrored]. x, y: the px of the big drawing on his ground point; scale: big px a game
  px; dx, dy: moved by that many game px; lean: his body that far over feet that stay (keys.py lean()). keys.py writes
  the Knight's; any tool may write another fighter's.
- tools/art/atlas/<fighter>_fine.json: "drawings", the folders to look in, seen from RELIC_RAW's (an environment variable: where the raw art lies on this PC), the first that has it wins (a flat background or a
  transparent one); "first", as in pack.py; "grade", his materials' colours (grade()); "art_source"; "zoom", his own game px a
  texel; "size": how much bigger than cells.json and the strips say he stands (1); "stepped": cut as pixel art with few colours and a hard outline (pixels.py).
Every drawing is sampled on one grid from the ground point, so nothing shimmers. A drawing shown twice is stored once.
"""
import hashlib
import json
import os
import sys
import tempfile
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path[:0] = [str(Path(__file__).resolve().parent), str(Path(__file__).resolve().parents[1])]
import keys  # noqa: E402
import pack  # noqa: E402
import pixels  # noqa: E402
from repack import write  # noqa: E402

ROOT, HERE = Path(__file__).resolve().parents[3], Path(__file__).resolve().parent
RAW = [Path(p) for p in os.environ.get("RELIC_RAW", "").split(os.pathsep)]
ZOOM, SUB = 0.4432, 4                   # game px a texel, as the Warchief's and the Jarl's, unless <fighter>_fine.json has his own; samples a texel each way
CUT = 4                                 # one more whenever clean(), grade(), sample() or pixels.py changes: the kept cuts are made again
LUM = np.array([0.299, 0.587, 0.114])


def clean(a):
    """RGBA of a drawing on a flat background, 0 to 1, colour times alpha: the px between his ink and the background are ink
    thinned out, so none of the background's grey is left."""
    a = a.astype(float)
    mask = keys.cut(a)
    bg = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), axis=0)
    lab, n = ndimage.label(mask & (np.abs(a - bg).sum(-1) <= 20))   # small gaps between his limbs that keys.cut() leaves: ink all round
    for k, at in enumerate(ndimage.find_objects(lab), 1):
        if (lab[at] == k).sum() < 120:
            continue
        box = tuple(slice(max(s.start - 7, 0), s.stop + 7) for s in at)
        gap = lab[box] == k
        rim = a[box][ndimage.binary_dilation(gap, iterations=6) & ~ndimage.binary_dilation(gap, iterations=3)] @ LUM
        if np.median(rim) < 15 and (rim < 60).mean() > 0.85:
            mask[box] &= ~gap
    lum = np.where(mask, a @ LUM, 999)
    ink = ndimage.minimum_filter(lum, 7)
    deep = ndimage.distance_transform_edt(mask)
    edge = mask & (deep <= 3) & (ink < 50)
    alpha = mask.astype(float)
    alpha[edge] = np.clip((bg @ LUM - lum[edge]) / (bg @ LUM - ink[edge]), 0, 1)
    # a light px at the very edge is steel or cloth only if it is no mix: farther in it keeps its own colour
    solid = edge & (deep > 1.5) & (np.abs(a - bg).sum(-1) > 60) & (lum > bg @ LUM)
    alpha[solid] = 1
    thin = edge & ~solid
    at = ndimage.distance_transform_edt(~(mask & (lum < 50)), return_distances=False, return_indices=True)
    rgb = np.where(thin[..., None], a[tuple(at)], a) / 255
    return np.dstack([rgb * alpha[..., None], alpha])


@lru_cache(maxsize=4)
def drawing(path, recipe):
    r, im = json.loads(recipe), Image.open(path)
    rgba = np.asarray(im.convert("RGBA"))
    seen = rgba[..., 3] > 0 if rgba[..., 3].min() < 250 else np.abs(rgba[..., :3].astype(int) - np.median(rgba[:8, :, :3], (0, 1))).sum(-1) > 40
    ys, xs = np.nonzero(ndimage.uniform_filter(seen.astype(np.float32), 5) > 0.5)
    at = np.s_[max(ys.min() - 16, 0):ys.max() + 17, max(xs.min() - 16, 0):xs.max() + 17]     # only round him: four times as quick
    if rgba[..., 3].min() < 250:
        a = rgba[at] / 255
        a[..., :3] *= a[..., 3:]
    else:
        a = clean(rgba[at][..., :3])
    out = np.zeros(rgba.shape)
    out[at] = grade(a, r["grade"]) if "grade" in r else a
    return out


def tones(rgb):
    """Hue in degrees, how full of colour (0 to 1) and how light (0 to 255) each px is; rgb 0 to 255."""
    top, low = rgb.max(-1), rgb.min(-1)
    span = np.maximum(top - low, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(top == r, (g - b) / span, np.where(top == g, 2 + (b - r) / span, 4 + (r - g) / span)) * 60 % 360
    return hue, (top - low) / np.maximum(top, 1), rgb @ LUM


def grade(a, materials):
    """The image model's tint differs a little from drawing to drawing: each material's lit part is brought to one colour.
    A material: its px by "hue", "full" and "light" (ranges, tones()), and "to", the colour its lit part gets; without
    "bright" only the tint is changed, not how light it is; "all": its px only tell the tint, and the whole drawing is changed."""
    alpha, out = a[..., 3], a.copy()
    inner = ndimage.binary_erosion(alpha > 0.99, iterations=4)
    for m in materials:
        rgb = np.where(alpha[..., None] > 0, out[..., :3] / np.maximum(alpha[..., None], 1e-9), 0) * 255
        of = tones(rgb)
        his = np.logical_and.reduce([(v >= m[k][0]) & (v <= m[k][1]) for k, v in zip(("hue", "full", "light"), of) if k in m])
        light = of[2][his & inner]
        if len(light) < 500:                                   # hardly any of it to be seen: as drawn
            continue
        lo, hi = np.percentile(light, (60, 95))
        now, to = np.median(rgb[his & inner & (of[2] >= lo) & (of[2] <= hi)], 0), np.array(m["to"], float)
        gain = to / now if m.get("bright") else (to / (to @ LUM)) / (now / (now @ LUM))
        out[..., :3] = np.where((his | m.get("all", False))[..., None], np.minimum(out[..., :3] * np.clip(gain, 0.8, 1.25), alpha[..., None]), out[..., :3])
    return out


def sample(a, x, y, s, lean_x=0, lean_y=0, mirrored=False):
    """The drawing on the texel grid: (RGBA 0 to 255, left, top), left and top from the ground point in texels."""
    ys, xs = np.nonzero(a[..., 3] > 0)
    k = s * ZOOM                                               # big px a texel
    pad = int(np.ceil((abs(lean_x) + abs(lean_y)) / ZOOM)) + 2
    x0, x1 = int(np.floor((xs.min() - x) / k)) - pad, int(np.ceil((xs.max() + 1 - x) / k)) + pad
    y0, y1 = int(np.floor((ys.min() - y) / k)) - pad, int(np.ceil((ys.max() + 1 - y) / k)) + pad
    gx = (np.arange((x1 - x0) * SUB) + 0.5) / SUB + x0         # texels from the ground point
    gy = (np.arange((y1 - y0) * SUB) + 0.5) / SUB + y0
    share = np.clip((-8 - gy * ZOOM) / 32, 0, 1)               # keys.leaned(), not rounded
    row = np.floor(y + (gy - share * lean_y / ZOOM) * k).astype(int)
    col = np.floor(x + (gx[None] - (share * lean_x / ZOOM)[:, None]) * k).astype(int)
    row = np.broadcast_to(row[:, None], col.shape)
    ok = (row >= 0) & (row < a.shape[0]) & (col >= 0) & (col < a.shape[1])
    got = np.where(ok[..., None], a[np.clip(row, 0, a.shape[0] - 1), np.clip(col, 0, a.shape[1] - 1)], 0)
    out = got.reshape(y1 - y0, SUB, x1 - x0, SUB, 4).mean((1, 3))
    out[..., :3] = np.where(out[..., 3:] > 0, out[..., :3] / np.maximum(out[..., 3:], 1e-9), 0)
    out = np.clip(out * 255, 0, 255).round().astype(np.uint8)
    out[out[..., 3] < 8] = 0
    if mirrored:
        out, x0 = out[:, ::-1], -x1
    ys, xs = np.nonzero(out[..., 3])
    return out[ys.min():ys.max() + 1, xs.min():xs.max() + 1], x0 + int(xs.min()), y0 + int(ys.min())


def cut_once(path, recipe, key):
    """sample(drawing()), kept in the temp folder until the drawing, its row, the grade or CUT changes: hundreds of drawings take minutes."""
    r = json.loads(recipe)
    grade_now = json.dumps([r.get("grade"), ZOOM, r.get("stepped")])
    name = hashlib.sha1(repr((CUT, key, path.stat().st_mtime_ns, path.stat().st_size, grade_now)).encode()).hexdigest()
    kept = Path(tempfile.gettempdir()) / "fine_cuts" / f"{name}.npz"
    if kept.exists():
        got = np.load(kept)
        return got["art"], int(got["at"][0]), int(got["at"][1]), got["soft"]
    big = drawing(path, recipe)
    art, left, top = sample(big, *key[1:])
    soft = art
    if r.get("stepped"):
        rings = sample(np.dstack([(pixels.mail(big) * big[..., 3])[..., None].repeat(3, 2), big[..., 3]]), *key[1:])[0][..., 0]
        art = pixels.stepped(art, left, top, rings)
    kept.parent.mkdir(exist_ok=True)
    half = kept.with_suffix(".half.npz")                       # a run stopped in the middle leaves no broken one behind
    np.savez_compressed(half, art=art, at=[left, top], soft=soft)
    half.replace(kept)
    return art, left, top, soft


def cells(fighter, only=()):
    """(name -> [stored drawing, left, top] a cell, the stored drawings)."""
    recipe = (HERE / f"{fighter}_fine.json").read_text("utf-8")
    table = json.loads((HERE / f"{fighter}_cells.json").read_text("utf-8"))
    table = {n: table[n] for n in only or table}
    folders = [r / p for p in json.loads(recipe)["drawings"] for r in RAW]
    path = lambda k: next((p for p in ([r / k for r in RAW] if "/" in k else [f / f"{k}.png" for f in folders]) if p.exists()), None)   # noqa: E731
    gone = sorted({row[0] for n, rows in table.items() for row in rows if path(row[0]) is None})
    assert not gone, f"no drawing (is RELIC_RAW set?): {gone}"
    arts, kept, shown = [], {}, {}
    size = json.loads(recipe).get("size", 1)
    grown = lambda k, x, y, s, dx, dy, lx, ly, m: (k, x, y, s / size, dx * size, dy * size, lx * size, ly * size, m)   # noqa: E731
    todo = [(row[0], n, i, grown(*row)) for n, rows in table.items() for i, row in enumerate(rows)]
    for k, n, i, (_, x, y, s, dx, dy, lx, ly, mirrored) in sorted(todo, key=lambda t: t[:3]):
        key = (k, x, y, s, lx, ly, mirrored)
        if key not in kept:
            kept[key] = len(arts)
            arts.append(cut_once(path(k), recipe, key))
        _, left, top, _ = arts[kept[key]]
        shown.setdefault(n, {})[i] = (kept[key], left + round((-dx if mirrored else dx) / ZOOM), top + round((dy - 1) / ZOOM))   # -1: the feet's lowest row is the one above the ground point, as in the strips
    shown = {n: [shown[n][i] for i in range(len(shown[n]))] for n in table}
    if json.loads(recipe).get("stepped"):
        first = json.loads(recipe).get("first", [])
        done = set()
        for n in sorted(shown, key=lambda n: first.index(n) if n in first else len(first)):
            for i, (k, left, top) in enumerate(shown[n]):
                for b, bl, bt in dict.fromkeys(shown[n][q] for q in (0, i - 1) if i and k not in done and shown[n][q][0] != k):
                    pixels.settle(arts[k][0], arts[k][3], arts[b][0], arts[b][3], bl - left, bt - top)
                done.add(k)
    return shown, [a[0] for a in arts]


def misplaced(fighter, man, shown, arts, size=1):
    """The drawings that do not cover the place of the small strip his hit boxes are baked from: (name, cell, px off)."""
    bad, (cw, ch), (ax, ay), cols = [], man["cell"], man["anchor"], man["cols"]
    for n, rows in shown.items():
        if size != 1 and n.startswith("ledge_"):
            continue                                           # the way up the stage does not grow with him: his rows say where he is
        small = HERE.parent / f"boxes/strips/{fighter}/{n}.png"
        strip = Image.open(small).convert("RGBA") if small.exists() else None
        if strip is None or strip.width // cw * (strip.height // ch) < len(rows):
            continue                                           # it shows other moves' drawings, which are looked at there
        for i, (k, left, top) in enumerate(rows):
            x, y = i % cols * cw, i // cols * ch
            x0, y0, x1, y1 = strip.crop((x, y, x + cw, y + ch)).getbbox()
            edge = (x0 == 0, y0 == 0, x1 == cw, y1 == ch)
            x0, y0, x1, y1 = ((v - a) * size + a for v, a in zip((x0, y0, x1, y1), (ax, ay, ax, ay)))
            h, w = arts[k].shape[:2]
            off = [abs(a * ZOOM - b) for a, b, cut in ((left, x0 - ax, edge[0]), (top, y0 - ay, edge[1]), (left + w, x1 - ax, edge[2]), (top + h, y1 - ay, edge[3])) if not cut]
            if off and max(off) > 2.5 * size:
                bad.append((n, i, round(max(off), 1)))
    return bad


def main(fighter):
    global ZOOM
    r = json.loads((HERE / f"{fighter}_fine.json").read_text("utf-8"))
    ZOOM = r.get("zoom", ZOOM)
    out = ROOT / "art/frames" / fighter
    path = out / f"{fighter}.json"
    raw = path.read_bytes()
    man = json.loads(raw.decode("utf-8"))
    shown, arts = cells(fighter)
    others = {n: man["anims"].pop(n) for n in set(man["anims"]) - set(shown)}   # cut by another tool: run it again after this one
    assert set(shown) == set(man["anims"]), set(shown) ^ set(man["anims"])
    bad = misplaced(fighter, man, shown, arts, r.get("size", 1))
    assert not bad, f"not where his hit boxes are: {bad}"
    boxes, ids, rects = {}, {}, {}
    sx, sy = round(pack.SHADOW[0] / ZOOM), round(pack.SHADOW[1] / ZOOM)
    for n, rows in shown.items():
        assert len(rows) == man["anims"][n]["frames"] == len(man["anims"][n]["at"]), f"{n}: {len(rows)} cells"
        for k, left, top in rows:
            h, w = arts[k].shape[:2]
            grow = (0, 0, 0, 0)
            if abs(top + h) * ZOOM < 6:                        # he stands: room for the foot shadow
                grow = (max(left + sx, 0), 0, max(sx - left - w, 0), max(sy - top - h, 0))
            b = boxes.setdefault((k, grow), len(boxes))
            ids.setdefault(n, []).append(b)
            rects.setdefault(n, []).append([w + grow[0] + grow[2], h + grow[3], left - grow[0], top])
    size = [(arts[k].shape[1] + g[0] + g[2], arts[k].shape[0] + g[3]) for k, g in boxes]
    first = r.get("first", [])
    spots, sheets = pack.place(size, pack.ranks(first, ids, len(boxes)), len(first))
    pages = [np.zeros((h, w, 4), np.uint8) for w, h in sheets]
    for (k, g), (s, x, y) in zip(boxes, spots):
        h, w = arts[k].shape[:2]
        pages[s][y:y + h, x + g[0]:x + g[0] + w] = arts[k]
    for n, e in man["anims"].items():
        e.pop("png", None)
        e["art_source"] = r["art_source"]
        e["rects"] = [[*spots[b], *q] for b, q in zip(ids[n], rects[n])]
    man = {**{k: v for k, v in man.items() if k != "anims"}, "zoom": ZOOM, "sheets": [f"sheet_{s}.png" for s in range(len(pages))], "anims": man["anims"]}
    for old in out.glob("*.png"):
        old.unlink()
    for s, page in enumerate(pages):
        Image.fromarray(page).save(out / f"sheet_{s}.png")
    for old in out.glob("*.png.import"):
        if not old.with_suffix("").exists():
            old.unlink()
    if others:
        print("cut these again:", sorted(others))
    write(path, man, b"\r\n" in raw)
    print(f"{fighter}: {len(shown)} animations, {sum(map(len, shown.values()))} cells, {len(boxes)} stored, {len(pages)} sheets, "
          f"{sum(w * h for w, h in sheets) * 4 / 1e6:.0f} MB in memory, {sum(p.stat().st_size for p in out.glob('sheet_*.png')) / 1e6:.1f} MB on disk")
    import light_map  # beside this file: the light's maps of the sheets just written (art/shaders/fighter_light.gdshader)
    light_map.make(str(out))


if __name__ == "__main__":
    main(sys.argv[1])

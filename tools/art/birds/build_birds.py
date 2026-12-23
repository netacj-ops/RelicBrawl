"""build_birds.py <raw folder>: art/birds/<bird>_fly.png (8 wing stages in a row) and <bird>_hit.png (5 stages, a row a
look: cut, burst, spin, torn apart; the drawn first stage, the whole bird, is left out so it bursts at once) from the drawn sheets on flat magenta. A sheet not drawn yet gets a grey stand-in.
Raw names: <bird>_all.png (the flight over the four looks), or <bird>_fly.png (the gull's: gull_1.png; _fly_tail.png from tails.py goes first), <bird>_hit.png or _hit_a.png (rows 1, 2) and _hit_b.png (rows 3, 4)."""
import os, re, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = os.path.dirname(os.path.abspath(__file__)) + '/../../..'
RAW, OUT = sys.argv[1], ROOT + '/art/birds'
SIZES = {m[0]: int(m[1]) for m in re.findall(r'\["(\w+)", (\d+), \d+,', open(ROOT + '/core/birds.gd', encoding='utf-8').read())}
CUT_AT_ONCE = ['hoopoe']  # the cut's first stage is drawn in two already: the size comes from the burst's
ALL_FLY, ALL_HIT = (187, 0, 1187, 185), (168, 185, 1240, 768)  # left, top, right, bottom of the two in a <bird>_all.png


def keyed(path, part):
    """Premultiplied float RGBA: the magenta's share of each pixel taken out."""
    a = np.asarray(Image.open(path).convert('RGB')).astype(float)
    g = a[2, 2]; full = min(min(g[0], g[2]) - g[1] - 24, 225)  # the lapwing's ground is a duller magenta
    ground = np.clip((np.minimum(a[..., 0], a[..., 2]) - a[..., 1] - 12) / full, 0, 1)[..., None]
    a = np.clip(a - ground * (g if full < 200 else [255, 0, 255]), 0, 255)
    a[..., ::2] -= np.clip(np.minimum(a[..., 0], a[..., 2]) - a[..., 1], 0, None)[..., None]  # the picture file's own pink haze round fine feathers
    out = np.dstack([a, 255 * (1 - ground)])
    l, t, r, b = (ALL_FLY if part == 'fly' else ALL_HIT) if path.endswith('_all.png') else (0, 0, *out.shape[1::-1])
    return out[t:b, l:r]


def parts(alpha, axis, n):
    """The n stages along `axis`: cut at the emptiest line near each even border."""
    line = (alpha > 60).sum(axis=1 - axis).astype(float); size = len(line); step = size / n
    cuts = [0]
    for k in range(1, n):
        lo, hi = int((k - .3) * step), int((k + .3) * step)
        near = np.abs(np.arange(lo, hi) - k * step) / step
        cuts.append(lo + int(np.argmin(line[lo:hi] + near)))
    return list(zip(cuts, cuts[1:] + [size]))


def shrink(cell, scale):
    w, h = max(1, round(cell.shape[1] * scale)), max(1, round(cell.shape[0] * scale))
    chans = [Image.fromarray(cell[..., k].astype('float32')).resize((w, h), Image.BOX) for k in range(4)]
    return np.dstack([np.asarray(c) for c in chans])


def finish(sheet, path):
    a = sheet[..., 3:] / 255
    rgb = np.where(a > 0, sheet[..., :3] / np.maximum(a, 1e-3), 0).clip(0, 255).astype('uint8')
    solid = sheet[..., 3] >= 110
    im = Image.fromarray(rgb)
    im = im.convert('RGBA'); im.putalpha(Image.fromarray((solid * 255).astype('uint8')))
    clean = np.asarray(im).copy(); clean[~solid] = 0
    Image.fromarray(clean).save(path)


def place(sheet, cell, cx, cy):
    """Lays `cell` with its middle on (cx, cy), cut at the sheet's edge."""
    h, w = cell.shape[:2]; x, y = round(cx - w / 2), round(cy - h / 2)
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, sheet.shape[1]), min(y + h, sheet.shape[0])
    sheet[y0:y1, x0:x1] += cell[y0 - y:y1 - y, x0 - x:x1 - x]


def body_shift(first, other):
    """How far `other` must move to lie on `first`: the best fit of the drawn colours; the body holds still, the wings do not."""
    best, at = None, (0, 0)
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            m = np.roll(other, (dy, dx), (0, 1)); both = (m[..., 3] > 120) & (first[..., 3] > 120)
            if both.sum() < 20: continue
            miss = np.abs(m[..., :3] - first[..., :3])[both].sum(axis=1)
            score = (miss < 60).sum()
            if best is None or score > best: best, at = score, (dy, dx)
    return at


def fly(bird, path, px):
    a = keyed(path, 'fly'); step = a.shape[1] / 8
    marks, n = nd.label(a[..., 3] > 128, np.ones((3, 3)))  # each stage is one piece: a long tail may reach under the bird behind it
    sizes = nd.sum_labels(np.ones_like(marks), marks, range(1, n + 1)); big = np.argsort(sizes)[-8:] + 1
    big = sorted(big, key=lambda m: nd.center_of_mass(marks == m)[1])
    near = nd.distance_transform_edt(~np.isin(marks, big), return_distances=False, return_indices=True)
    whose = marks[near[0], near[1]]  # loose bits and soft edges go with the nearest stage
    wide = [np.flatnonzero((marks == m).any(axis=0)) for m in big]
    ys = np.flatnonzero((a[..., 3] > 128).any(axis=1)); mid = (ys[0] + ys[-1]) / 2
    whole = np.median([w[-1] - w[0] + 1 for w in wide])

    def stage(k, size, dy=0, dx=0):
        scale, side = size / whole, round(size * 1.8); l, r = max(wide[k][0] - 4, 0), wide[k][-1] + 5
        cell = shrink((a * (whose == big[k])[..., None])[:, l:r], scale); s = np.zeros((side, side, 4))
        place(s, cell, side / 2 + dx + ((l + min(r, a.shape[1])) / 2 - (k + .5) * step) * scale, side / 2 + dy + (a.shape[0] / 2 - mid) * scale)
        return s
    first = stage(0, 48); out = [stage(0, px)]  # the stages are laid on each other at 48 px: a tiny bird has too few
    for k in range(1, 8):
        dy, dx = body_shift(first, stage(k, 48)); out.append(stage(k, px, dy * px / 48, dx * px / 48))
    finish(np.concatenate(out, axis=1), f'{OUT}/{bird}_fly.png')


def hit(bird, paths, px):
    side = round(px * 2.2); rows = []
    for path in paths:
        a = keyed(path, 'hit'); n = 4 // len(paths)
        bands = parts(a[..., 3], 0, n); cells = []
        for t, b in bands:
            row = a[t:b]
            for l, r in parts(row[..., 3], 1, 6):
                cells.append(row[:, l:r]); xs = np.flatnonzero((row[:, l:r, 3] > 128).any(axis=0))
                if len(cells) == (7 if bird in CUT_AT_ONCE else 1) and path == paths[0]: scale = px / (xs[-1] - xs[0] + 1)  # a stage with the whole bird
        for k in range(n):
            row = []
            for c in [cells[k * 6 + i] for i in ((2, 2, 3, 4, 5) if len(rows) == 3 else (1, 2, 3, 4, 5))]:  # torn apart: its second stage is drawn with three wings
                s = np.zeros((side, side, 4)); place(s, shrink(c, scale), side / 2, side / 2); row.append(s)
            rows.append(np.concatenate(row, axis=1))
    finish(np.concatenate(rows, axis=0), f'{OUT}/{bird}_hit.png')


def stand_in(bird, px, what):
    side, cols, rows = (round(px * 1.8), 8, 1) if what == 'fly' else (round(px * 2.2), 5, 4)
    im = Image.new('RGBA', (side * cols, side * rows)); d = ImageDraw.Draw(im); g = (128, 128, 128, 255); c = side / 2
    for r in range(rows):
        for k in range(cols):
            x, y = k * side + c, r * side + c
            if what == 'fly':
                up = px * .4 * np.cos(k / 7 * 2 * np.pi)
                d.ellipse([x - px / 2, y - px / 9, x + px / 2, y + px / 9], fill=g)
                d.polygon([(x - px / 5, y), (x + px / 8, y), (x - px / 5, y - up)], fill=(96, 96, 96, 255))
            else:
                for i in range(6 - k):
                    t = i * 1.05 + r; o = k * px * .16
                    d.rectangle([x + np.cos(t) * o - 3, y + np.sin(t) * o - 2, x + np.cos(t) * o + 3, y + np.sin(t) * o + 2], fill=g if i else (120, 30, 30, 255))
    im.save(f'{OUT}/{bird}_{what}.png')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); missing = []
    raw = lambda n: next((p for p in (f'{RAW}/{n}.png', f'{RAW}/{n}.jpeg') if os.path.exists(p)), None)
    for bird, px in SIZES.items():
        f = raw(bird + '_fly_tail') or raw(bird + '_fly') or raw(bird + '_1') or raw(bird + '_all'); h = [p for p in [raw(bird + '_all') or raw(bird + '_hit')] if p] or [p for p in (raw(bird + '_hit_a'), raw(bird + '_hit_b')) if p]
        if f: fly(bird, f, px)
        else: stand_in(bird, px, 'fly'); missing.append(bird + '_fly')
        if h: hit(bird, h, px)
        else: stand_in(bird, px, 'hit'); missing.append(bird + '_hit')
    print(len(SIZES), 'birds; stand-ins:', ' '.join(missing) or 'none')

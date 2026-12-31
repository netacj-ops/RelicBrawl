"""A fighter's blood maps: where every place of his body and his weapon is in each of his drawings, and the blood it can carry.

    python tools/art/atlas/blood_map.py <fighter> [--part 0/4 --out folder]     (--join folder: the parts put together)

From the finished sheets alone, no hand work for his body; ARMS holds a line or two for his weapon. Run it after his sheets are packed.
art/frames/<fighter>/<sheet>_blood.png is a quarter of the sheet's width and height. The measure is the first drawing of his idle:
  red, green  the place on the measure that small texel shows, in its texels
  blue        how far the part is turned there against the measure, 256 = all the way round
  alpha       how sure that is; 0: nothing of him, or no such place on the measure
art/frames/<fighter>/blood.png, as big as the measure, is all the blood he can get, each spot once:
  red         when it comes: his damage in % / 2, or for the weapon how bloody it is, 0 to 255
  green       how dark, blue under 128 how fresh, 128 and over: on the weapon; alpha how thick
art/shaders/fighter_light.gdshader lays the second on the first, so a stain keeps its place on him in every drawing.

How: small round pieces of the measure are looked for in every other drawing at any angle (colour difference, by FFT), then one
solution is taken for all pieces and all drawings of an animation together: neighbours on the body stay neighbours, and none
jumps from drawing to drawing. The weapon is looked for as one stiff piece.
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import fft
from scipy import ndimage as nd
from scipy.spatial import Delaunay

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from light_map import light_map  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
ANG, K, R, SOFT, EVERY = np.arange(-180, 180, 15), 28, 9, 1.0, 36  # lengths in half texels: two texels of a sheet
SMALL = 4


def feat(a):
    """Half size, colour 0..1; what is not him takes one far colour. No two drawings have the same fine lines, so softened."""
    a = a.astype(np.float32) / 255
    m = (a[..., 3] > 0.5).astype(np.float32)
    h, w = m.shape
    f = np.sqrt((a[..., :3] * m[..., None]).reshape(h // 2, 2, w // 2, 2, 3).mean((1, 3)))  # root: dark cloth counts too
    m = m.reshape(h // 2, 2, w // 2, 2).mean((1, 3))
    return nd.gaussian_filter(f + (1 - m)[..., None] * np.array([0.0, 1.0, 1.0]), (SOFT, SOFT, 0)).astype(np.float32), m


def turn(a, v):
    """v (y, x) turned by a degrees"""
    c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
    return np.stack([s * v[..., 1] + c * v[..., 0], c * v[..., 1] - s * v[..., 0]], -1)


def gap(x):
    return (x + 180) % 360 - 180


def open_disk(m, r):
    return nd.distance_transform_edt(~(nd.distance_transform_edt(m) > r)) <= r


# What each strikes with, on the first drawing of his idle, texels: strokes (points, then half the width) and outlines.
# The only hand work, once a fighter; without an entry his weapon stays clean.
ARMS = {
    "knight": [[((103, 114), (209, 149), 6)]],
    "celtic_champion": [[((90, 88), (181, 19), 6)]],
    "huscarl": [[((92, 130), (127, 146), 2.5), ((115, 142), (128, 146), (123, 171), (95, 153), (113, 153))]],
    "chief": [[((0, 100), (8, 83), (28, 82), (26, 96), (14, 112)), ((18, 88), (42, 114), 3)],
              [((166, 70), (182, 70), (197, 84), (190, 98), (176, 92)), ((176, 84), (152, 114), 3)]],
    "monk": [[((1, 157), (52, 106), 3), ((120, 38), (146, 11), 3)]],
    "shinobi": [[((5, 2), (30, 0), (46, 14), (30, 9), (14, 16), (6, 16)), ((12, 14), (12, 46), 3)]],  # not the ball: a hood or a knee looks like it
    "medjay": [[((28, 102), (45, 106), (55, 116), (75, 120), (90, 117), (103, 110), 4)]],
    "pirate": [[((21, 108), (40, 119), (62, 134), (78, 142), (92, 145), 4.5)]],
    "ronin": [[((103, 143), (128, 156), (160, 171), (190, 184), (210, 188), 4.5)]],
    "legionary": [[((56, 131), (85, 146), (112, 161), 4.5)]],
    "impi": [[((55, 126), (85, 140), (122, 154), 4.5)]],
    "immortal": [[((62, 102), (76, 109), (90, 115), (105, 117), (127, 113), 5)]],
    "han_vanguard": [[((41, 120), (78, 135), (112, 149), 4.5)]],
    # the Jaguar's club has none: it is drawn anew in nearly every blow, and his dark cloak looks more like it than it does
}

# A weapon that is drawn otherwise in his blows than as he stands: (animation, which of its drawings, strokes on that one as above,
# its middle line there from the grip to the point, and the same line on the measure).
IDLE_KHOPESH = ((28, 102), (45, 106), (55, 116), (75, 120), (90, 117), (103, 110))
VIEWS = {
    "medjay": [("fsmash", 8, [((200, 77), (218, 82), (232, 93), (252, 97), (268, 92), (279, 78), 8)], ((200, 79), (218, 81), (232, 91), (248, 94), (266, 89), (279, 80)), IDLE_KHOPESH),
               ("dair", 5, [((107, 168), (110, 190), (112, 208), (120, 226), (136, 243), 8)], ((107, 168), (111, 189), (109, 203), (117, 225), (136, 243)), IDLE_KHOPESH)],
}


def along(a, b):
    """from what lies along line a to the same place along line b, half texels, y x; and how far b is turned against a"""
    a, b = (np.array(v, float)[:, ::-1] / 2 for v in (a, b))
    la, lb = (np.r_[0, np.cumsum(np.hypot(*np.diff(v, axis=0).T))] for v in (a, b))
    def to(v):
        best = np.full(v.shape[:-1], np.inf)
        out = np.zeros(v.shape)
        for k in range(len(a) - 1):
            d = (a[k + 1] - a[k]) / (la[k + 1] - la[k])
            t = ((v - a[k]) @ d).clip(0, la[k + 1] - la[k])
            o = v - a[k] - t[..., None] * d
            far = np.hypot(o[..., 0], o[..., 1])
            side = o[..., 1] * d[0] - o[..., 0] * d[1]
            q = (la[k] + t) / la[-1] * lb[-1]
            n = np.searchsorted(lb, q, side="right").clip(1, len(b) - 1) - 1
            e = (b[n + 1] - b[n]) / (lb[n + 1] - lb[n])[..., None]
            p = b[n] + (q - lb[n])[..., None] * e + side[..., None] * np.stack([-e[..., 1], e[..., 0]], -1)
            out = np.where((far < best)[..., None], p, out)
            best = np.minimum(far, best)
        return out
    way = lambda v: np.degrees(np.arctan2(*(v[-1] - v[0])))
    return to, way(a) - way(b)


class Body:
    """The measure, cut into pieces."""

    def __init__(s, a, who, f=None):
        s.ref = a
        s.f, s.m = feat(a)
        inside = s.m > 0.5
        core = open_disk(inside, 2.7) & inside  # no staff, no blade: they are thinner
        lab, n = nd.label(core)
        s.core = lab == 1 + np.argmax(nd.sum(core, lab, range(1, n + 1)))
        pts = np.argwhere(nd.distance_transform_edt(s.core) > 2.5)
        np.random.default_rng(3).shuffle(pts)
        keep = []
        for p in pts:
            if all((p - q) @ (p - q) >= EVERY for q in keep):
                keep.append(p)
        s.p = np.array(keep, float)
        e = {tuple(sorted((q[i], q[(i + 1) % 3]))) for q in Delaunay(s.p).simplices for i in range(3)}
        s.e = np.array([(i, j) for i, j in sorted(e) if np.hypot(*(s.p[i] - s.p[j])) < 13 and s.joined(s.p[i], s.p[j])])
        g = np.arange(2 * R + 5) - R - 2
        yy, xx = np.meshgrid(g, g, indexing="ij")
        s.w0 = np.exp(-(yy ** 2 + xx ** 2) / (2 * (R * 0.55) ** 2)) * (yy ** 2 + xx ** 2 <= R * R)
        s.cut = [s.piece(p, s.w0, s.core, ANG) for p in s.p]
        s.arms = [(m, mid, s.f, lambda v: v, 0) for m, mid in (s.weapon(parts, s.m) for parts in ARMS.get(who, []))]
        s.views = [s.arms[k:k + 1] for k in range(len(s.arms))]  # each weapon's: (mask, middle, the drawing it is on, from there to the measure, turned by)
        for anim, k, parts, line, own in VIEWS.get(who, []) if f else []:
            a = f.crop([int(v) for v in f.man["anims"][anim]["rects"][k]])
            g, m = feat(np.pad(a, ((0, a.shape[0] % 2), (0, a.shape[1] % 2), (0, 0))))
            s.views[0].append((*s.weapon(parts, m), g, *along(line, own)))

    def joined(s, a, b):
        t = np.linspace(0, 1, 12)[:, None]
        q = (a * (1 - t) + b * t).round().astype(int)
        return s.core[q[:, 0], q[:, 1]].all()

    def piece(s, p, w0, on, ang, flip=1, f=None):
        """What lies round p, at every angle: (weights and colours for the search, their own square)"""
        n = len(w0)
        g = np.arange(n) - n // 2
        yy, xx = np.meshgrid(g, g, indexing="ij")
        z = np.zeros((len(ang), 4, n, n), np.float32)
        own = np.zeros(len(ang))
        for t, d in enumerate(ang):
            at = turn(-d, np.stack([yy, xx], -1)) * (1, flip) + p
            at = [at[..., 0], at[..., 1]]
            w = w0 * nd.map_coordinates(on.astype(np.float32), at, order=1)
            w /= w.sum()
            T = np.stack([nd.map_coordinates((s.f if f is None else f)[..., k], at, order=1, mode="nearest") for k in range(3)])
            z[t, :3], z[t, 3], own[t] = -2 * w * T, w, (w * T * T).sum()
        return z, own[:, None, None]

    def weapon(s, parts, on):
        """What strikes on a drawing (ARMS), whose own place is `on`: (mask, middle), half texels"""
        im = Image.new("1", (on.shape[1] * 2, on.shape[0] * 2))
        d = ImageDraw.Draw(im)
        for q in parts:
            if isinstance(q[-1], tuple):  # an outline
                d.polygon(q, fill=1)
                continue
            *line, r = q
            for (x0, y0), (x1, y1) in zip(line, line[1:]):
                for t in np.linspace(0, 1, int(max(abs(x1 - x0), abs(y1 - y0))) + 1):
                    x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                    d.ellipse((x - r, y - r, x + r, y + r), fill=1)
        m = np.asarray(im)
        m = (m.reshape(m.shape[0] // 2, 2, m.shape[1] // 2, 2).mean((1, 3)) >= 0.5) & (on > 0.5)
        return m, np.argwhere(m).mean(0)


def search(cut, own, I, shape, N):
    """cost of a piece (its middle at y, x) at every angle and place"""
    n = cut.shape[-1]
    F = np.conj(fft.rfft2(cut, N))
    c = fft.irfft2(np.einsum("akyx,kyx->ayx", F, I), N)
    h = n // 2
    return np.roll(c, (h, h), (1, 2))[:, :shape[0], :shape[1]] + own


def spectrum(f, N):
    z = np.concatenate([f.transpose(2, 0, 1), (f ** 2).sum(-1)[None]])
    return fft.rfft2(z, N)


def between(a, b, d):
    return float(np.clip(0.5 * (a - d) / max(a - 2 * b + d, 1e-6), -0.5, 0.5))


def finer(v, k, y, x, step):
    """the lowest place of v between its steps"""
    r = [float(y), float(x), step * between(v[k - 1, y, x], v[k, y, x], v[(k + 1) % len(v), y, x])]
    if 0 < y < v.shape[1] - 1 and 0 < x < v.shape[2] - 1:
        r[0] += between(v[k, y - 1, x], v[k, y, x], v[k, y + 1, x])
        r[1] += between(v[k, y, x - 1], v[k, y, x], v[k, y, x + 1])
    return r


def seek(b, us, near=None, about=None):
    """us: [(features, mask)]. Per drawing and piece its K best places: y, x, angle, cost. near (T, A, 3): one answer, only round that"""
    shape = us[0][1].shape
    n = len(b.w0)
    N = [fft.next_fast_len(v + n, real=True) for v in shape]
    I = [spectrum(f, N) for f, _ in us]
    ok = [nd.binary_dilation(m > 0.5) for _, m in us]
    out = np.zeros((len(us), len(b.p), K, 4))
    out[..., 3] = 9
    yy, xx = np.ogrid[:shape[0], :shape[1]]
    for i, (cut, own) in enumerate(b.cut):
        for t in range(len(us)):
            c = np.where(ok[t], search(cut, own, I[t], shape, N), 9)
            if near is not None:
                y0, x0, t0 = near[t, i]
                far = ((yy - y0) ** 2 + (xx - x0) ** 2) / 14.0 ** 2
                v = c + 0.006 * far[None] + 0.004 * ((gap(ANG - t0) / 40.0) ** 2)[:, None, None]
                v[:, far > 1] = 99
                k, y, x = np.unravel_index(v.argmin(), v.shape)
                r = finer(v, k, y, x, 15)
                out[t, i, 0] = [r[0], r[1], ANG[k] + r[2], c[k, y, x]]
                continue
            lo = nd.minimum_filter(c, (3, 5, 5), mode=("wrap", "nearest", "nearest"))
            at = np.argwhere((c == lo) & (c < 9))
            v = c[tuple(at.T)]
            o = np.argsort(v)[:K]
            if about is not None and len(at):  # half of them near where a man in this pose has it
                d = np.hypot(at[:, 1] - about[t][i, 0], at[:, 2] - about[t][i, 1])
                v = v + 0.004 * np.clip(d / 12 - 0.5, 0, 3) ** 2
                o = np.r_[np.argsort(v)[:K // 2], np.argsort(np.where(d < 22, v, 9))[:K - K // 2]]
            out[t, i, :len(o)] = np.c_[at[o, 1], at[o, 2], ANG[at[o, 0]], v[o]]
    return out if near is None else out[:, :, 0]


def solve(b, cand, cut, steps=60, damp=0.5):
    """cand (T, A, K, 4) -> the one choice (T, A, 4) all agree on best (min-sum over the body's net and time)"""
    T, A = cand.shape[:2]
    un = np.minimum(cand[..., 3], 0.05) / 0.005 + (cand[..., 3] > 5) * 50.0
    i, j = b.e.T
    d = b.p[j] - b.p[i]
    P, th = cand[..., :2], cand[..., 2]
    ij, ji = P[:, i] + turn(th[:, i], d[None, :, None]), P[:, j] + turn(th[:, j], -d[None, :, None])
    e = ((ij[:, :, :, None] - P[:, j][:, :, None]) ** 2).sum(-1) + ((ji[:, :, None] - P[:, i][:, :, :, None]) ** 2).sum(-1)
    S = np.minimum(e / 18.0 + (gap(th[:, i][:, :, :, None] - th[:, j][:, :, None]) / 40.0) ** 2, cut)
    if T > 1:
        Q = np.minimum(((P[:-1, :, :, None] - P[1:, :, None]) ** 2).sum(-1) / 150.0 + (gap(th[:-1, :, :, None] - th[1:, :, None]) / 50.0) ** 2, 3.0)
    mij, mji, fw, bw = (np.zeros(z) for z in ((T, len(b.e), K), (T, len(b.e), K), (T, A, K), (T, A, K)))
    low = lambda m: m - m.min(-1, keepdims=True)
    for _ in range(steps + 1):
        B = un + fw + bw
        for t in range(T):
            np.add.at(B[t], j, mij[t])
            np.add.at(B[t], i, mji[t])
        n, n2 = low(((B[:, i] - mji)[..., None] + S).min(2)), low(((B[:, j] - mij)[:, :, None] + S).min(3))
        mij, mji = damp * mij + (1 - damp) * n, damp * mji + (1 - damp) * n2
        if T > 1:
            a, c = low(((B[:-1] - bw[:-1])[..., None] + Q).min(2)), low(((B[1:] - fw[1:])[:, :, None] + Q).min(3))
            fw[1:], bw[:-1] = damp * fw[1:] + (1 - damp) * a, damp * bw[:-1] + (1 - damp) * c
    return np.take_along_axis(cand, B.argmin(-1)[..., None, None], 2)[:, :, 0]


def pose(b, s):
    """the whole man's shift and turn in a drawing, from the pieces that agree on one: where each piece should about be"""
    i, j = np.triu_indices(len(s), 1)
    a, z = b.p[j] - b.p[i], s[j, :2] - s[i, :2]
    ok = np.hypot(*a.T) > 25
    i, a, z = i[ok], a[ok], z[ok]
    t = np.degrees(np.arctan2(a[:, 1], a[:, 0]) - np.arctan2(z[:, 1], z[:, 0]))
    best = (np.inf, b.p)
    for k in range(0, len(t), max(1, len(t) // 400)):
        q = s[i[k], :2] + turn(t[k], b.p - b.p[i[k]])
        e = np.minimum(np.hypot(*(q - s[:, :2]).T), 18).sum()
        if e < best[0]:
            best = (e, q)
    return best[1]


def guess(b, s):
    """where each piece's neighbours say it is (A, 3), and how far it is from there"""
    D = np.hypot(*(b.p[:, None] - b.p[None]).transpose(2, 0, 1))
    out, off = np.zeros((len(s), 3)), np.zeros(len(s))
    for i in range(len(s)):
        k = np.argsort(D[i])[1:9]
        k = k[D[i][k] < 16] if (D[i][k] < 16).sum() > 1 else np.argsort(D[i])[1:4]
        v = np.r_[np.c_[s[k, :2] + turn(s[k, 2], b.p[i] - b.p[k]), s[k, 2]], s[i:i + 1, :3]]
        w = np.r_[np.exp(-D[i][k] / 10) * np.exp(-s[k, 3] / 0.01), np.exp(-s[i, 3] / 0.01) * 0.8] + 1e-9
        e = np.sqrt(((v[:, None, :2] - v[None, :, :2]) ** 2).sum(-1))
        q = (w[None] * np.minimum(e + abs(gap(v[:, None, 2] - v[None, :, 2])) / 8, 14)).sum(1).argmin()  # the one most agree with
        out[i], off[i] = v[q], e[-1, q]
    return out, off


def track(b, us):
    """every piece in every drawing: (T, A, 5) y, x, angle, cost, sure 0..1"""
    s = solve(b, seek(b, us), 7.0)
    s = solve(b, seek(b, us, about=[pose(b, q) for q in s]), 22.0)
    near = []
    for q in s:
        for _ in range(3):
            q = np.c_[guess(b, q)[0], q[:, 3]]
        near.append(q[:, :3])
    s = seek(b, us, near=np.stack(near))
    out = np.zeros(s.shape[:2] + (5,))
    for t, q in enumerate(s):
        for _ in range(2):  # a piece that is not where its neighbours say: they are believed (it is hidden, or drawn otherwise there)
            g, off = guess(b, q)
            lost = off > 4
            q = np.where(lost[:, None], np.c_[g, q[:, 3]], q)
        out[t] = np.c_[q, np.clip(1.6 - guess(b, q)[1] / 8, 0, 1) * np.where(lost, 0.7, 1)]
    return out


def track_arms(b, us):
    """the weapons in every drawing: per weapon (T, 6) y, x, angle, cost, -1: its other side is seen, which of its views"""
    out, ang = [], np.arange(-180, 180, 7.5)
    shape = us[0][1].shape
    for views in b.views:
        r = max(int(np.ceil(np.hypot(*(np.argwhere(mask) - mid).T).max())) + 2 for mask, mid, *_ in views)
        w0 = np.ones((2 * r + 1, 2 * r + 1))
        cuts = [(flip, w, *b.piece(mid, w0, mask, ang, flip, g)) for w, (mask, mid, g, *_) in enumerate(views) for flip in (1, -1)]
        N = [fft.next_fast_len(v + 2 * r + 1, real=True) for v in shape]
        cand = []
        for f, m in us:
            rows, I = [], spectrum(f, N)
            for flip, w, cut, own in cuts:
                c = search(cut, own, I, shape, N)
                lo = nd.minimum_filter(c, (3, 7, 7), mode=("wrap", "nearest", "nearest"))
                at = np.argwhere(c == lo)
                at = at[np.argsort(c[tuple(at.T)])[:24]]
                rows += [(lambda q: [q[0], q[1], ang[k] + q[2], c[k, y, x], flip, w])(finer(c, k, y, x, 7.5)) for k, y, x in at]
            cand.append(np.array(rows + [[0, 0, 0, 9, 1, 0]] * (48 * len(views) - len(rows))))
        cand = np.array(cand)
        for was in out:  # two alike (the Warchief's axes): where the one is, the other is not
            cand[..., 3] += 0.05 * ((np.hypot(*(cand[..., :2] - was[:, None, :2]).transpose(2, 0, 1)) < 9) & (was[:, None, 3] < ARM_SURE))
        cost = cand[..., 3] / 0.004  # and one way through all drawings: it does not leap about
        best, back = cost[0], []
        for t in range(1, len(us)):
            far = ((cand[t - 1][:, None, :2] - cand[t][None, :, :2]) ** 2).sum(-1) / 900 + (gap(cand[t - 1][:, None, 2] - cand[t][None, :, 2]) / 60) ** 2
            q = best[:, None] + np.minimum(far, 4)
            back.append(q.argmin(0))
            best = q.min(0) + cost[t]
        k = [int(best.argmin())]
        for q in back[::-1]:
            k.append(int(q[k[-1]]))
        out.append(np.array([cand[t][j] for t, j in enumerate(k[::-1])]))
    return out


def field(b, a, s, arms, zoom):
    """one drawing (rgba, even size): at half its size u, v (texels of the measure), angle and how sure"""
    f, m = feat(a)
    yy, xx = np.indices(m.shape).astype(np.float32)
    fa, fr = nd.gaussian_filter(f, (0.7, 0.7, 0)), nd.gaussian_filter(b.f, (0.7, 0.7, 0))
    def seen(q, away, flip=1, g=fr):
        v = turn(-q[2], np.stack([yy - q[0], xx - q[1]], -1)) * (1, flip) + away
        r = np.stack([nd.map_coordinates(g[..., k], [v[..., 0], v[..., 1]], order=1, mode="nearest") for k in range(3)], -1)
        return v, nd.gaussian_filter(((fa - r) ** 2).sum(-1), 1.0)
    out = np.zeros(m.shape + (4,), np.float32)
    on = np.where(s[:, 4] > 0.25)[0]
    if len(on):
        E, UV = [], []
        for i in on:
            v, e = seen(s[i], b.p[i])
            d2 = (yy - s[i, 0]) ** 2 + (xx - s[i, 1]) ** 2
            E.append(np.where(d2 > 15 ** 2, 9, e + 0.0003 * d2))
            UV.append(v)
        E, UV = np.stack(E), np.stack(UV)
        k, low = E.argmin(0), E.min(0)
        at = np.take_along_axis(UV, k[None, ..., None], 0)[0]
        w = np.exp(-(E - low) / 0.008) * s[on, 4][:, None, None] * (((UV - at[None]) ** 2).sum(-1) < 3.5 ** 2)  # those that agree, mixed
        W = w.sum(0) + 1e-9
        th = np.radians(s[on, 2])[:, None, None]
        out[..., :2] = (UV * w[..., None]).sum(0) / W[..., None]
        out[..., 2] = np.degrees(np.arctan2((np.sin(th) * w).sum(0), (np.cos(th) * w).sum(0)))
        body = nd.binary_dilation(b.core, iterations=1)
        home = nd.map_coordinates(body.astype(np.float32), [out[..., 0], out[..., 1]], order=0)
        c = a[::2, ::2, :3].astype(np.float32) / 255
        lm = light_map(a.astype(np.float32) / 255, zoom)[::2, ::2]
        blade = (lm[..., 2] > 0.6) & (nd.gaussian_filter((np.ptp(c, -1) < 0.14).astype(np.float32), 1) > 0.5)
        out[..., 3] = np.clip((0.075 - low) / 0.035, 0, 1) * s[on, 4][k] * (m > 0.3) * (home > 0) * ~blade
    for views, q in zip(b.views, arms):
        if q[3] > ARM_SURE:
            continue
        mask, mid, g, home, by = views[int(q[5])]
        v, e = seen(q, mid, q[4], nd.gaussian_filter(g, (0.7, 0.7, 0)))
        there = (nd.map_coordinates(nd.binary_dilation(mask).astype(np.float32), [v[..., 0], v[..., 1]], order=0) > 0) & (m > 0.3) & (e < 0.25)
        v = home(v)
        out[there] = np.concatenate([v, np.full(m.shape + (1,), q[2] + by), np.ones(m.shape + (1,))], -1)[there]
    out[..., :2] = out[..., :2] * 2 + 0.5  # texels: its middle is half a texel past its first
    return out


ARM_SURE = 0.09


# ---- the blood itself ----

def skin(a):
    c = a[..., :3].astype(np.float32) / 255
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return nd.binary_opening((r > g) & (g > b) & (r - b > 0.15) & (r - b < 0.5) & (r > 0.42) & (g - b < (r - b) * 0.62) & (a[..., 3] > 127), iterations=2)


def drawn_blood():
    """the game's own drawn blood as masks: sprays, runs"""
    fx = json.load(open(os.path.join(ROOT, "art/fx/fx.json"), encoding="utf8"))["fx"]
    def cells(n, pick):
        im, w = np.asarray(Image.open(os.path.join(ROOT, "art/fx", n + ".png")).convert("RGBA")), fx[n]["cell"][0]
        return [im[:, k * w:(k + 1) * w, 3] > 100 for k in pick]
    return cells("gore_spray", (2, 3)) + cells("gore_burst", (1, 2, 3)) + cells("gore_fine", (0, 1, 4, 6)), cells("gore_runs", range(8))


P = 48  # room round the measure while painting
# little from 40 %, clear from 80 %, heavy from 130 %
PLAN = [("spat", .36), ("cut", .38), ("spat", .40), ("cut", .46), ("spat", .47), ("cut", .60), ("spat", .62), ("spat", .66), ("soak", .66), ("spat", .72), ("cut", .74), ("spat", .78), ("cut", .80),
        ("cut", .95), ("spat", .95), ("soak", 1.0), ("spat", 1.02), ("cut", 1.06), ("spat", 1.08), ("spat", 1.12), ("cut", 1.16), ("spat", 1.18), ("spat", 1.22), ("soak", 1.15)]


def stains(b, zoom, seed):
    """rgba uint8 as big as the measure: see the head of this file"""
    rng = np.random.default_rng(seed)
    ref = np.pad(b.ref, ((P, P), (P, P), (0, 0)))
    big = lambda m: np.pad(np.kron(m, np.ones((2, 2), bool)), P)
    core, arms = big(b.core), [big(m) & (ref[..., 3] > 127) for m, *_ in b.arms]
    C, D = core.shape
    out = np.zeros((C, D, 5), np.float32)
    out[..., 0] = 9
    spray, runs = drawn_blood()
    yy, xx = np.mgrid[:C, :D]
    rows = np.where(core.any(1))[0]
    y0, y1 = rows[0], rows[0] + 0.24 * (rows[-1] - rows[0])
    head = core & (yy < y1)
    c = ref[..., :3].astype(np.float32) / 255
    steel = nd.gaussian_filter((np.ptp(c, -1) < 0.12).astype(np.float32), 2) > 0.55
    weapon = np.zeros_like(core)
    for m in arms:
        weapon |= m
    core &= ~nd.binary_dilation(weapon, iterations=2)
    edge, sk = nd.distance_transform_edt(core), skin(ref) & core

    def put(y, x, m, when, dark, fresh, cover, arm=0):
        """mask m (bool or 0..1), its corner at (y, x)"""
        h, w = m.shape
        if y < 0 or x < 0 or y + h > C or x + w > D:
            return
        o = out[y:y + h, x:x + w]
        new = [np.broadcast_to(np.asarray(v, np.float32), m.shape) for v in (when, dark, fresh, m.astype(np.float32) * cover, arm)]
        first = (new[3] > 0.02) & (o[..., 3] < 0.02)
        over = (new[3] > 0.02) & ~first & (new[3] >= o[..., 3] - 0.05) & (new[0] <= o[..., 0] + 0.25)
        for k in range(5):
            o[..., k][first] = new[k][first]
            o[..., k][over] = (np.minimum(new[0], o[..., 0]) if k == 0 else new[k])[over]

    def spot(where, far, used):
        p = np.argwhere(where)
        for _ in range(400):
            q = p[rng.integers(len(p))]
            if all(np.hypot(*(q - u)) > far for u in used):
                break
        return q

    def soak(q, r, when, cover):
        """blood gone into cloth: an uneven patch that grows from its middle"""
        n = 2 * int(r * 1.8) + 1
        g = np.arange(n) - n // 2
        gy, gx = np.meshgrid(g, g, indexing="ij")
        no = nd.gaussian_filter(rng.normal(size=(n, n)), 1.2) * 1.4 + nd.gaussian_filter(rng.normal(size=(n, n)), 3.5) * 5
        d = np.hypot(gy * rng.uniform(.6, .9), gx * rng.uniform(1, 1.4)) / r + no * .55
        put(q[0] - n // 2, q[1] - n // 2, (d < 1) * np.where(d > .82, .6, 1.0), when + np.clip(d, 0, 1) * .4, np.clip(1 - d, 0, 1) * .5, 0, cover)

    def cut(q, when, long, bare, most=24):
        ang, t, bow = rng.choice([-1, 1]) * rng.uniform(15, 60), np.linspace(-.5, .5, 60) * long, rng.uniform(-1.5, 1.5)
        n = long + 8
        m = np.zeros((n, n))
        px, py = n // 2 + t * np.cos(np.radians(ang)), n // 2 + t * np.sin(np.radians(ang)) + bow * (1 - (2 * t / long) ** 2)
        m[py.round().astype(int), px.round().astype(int)] = 1
        mid = abs(t) < long * .28
        m[(py[mid] + 1).round().astype(int), px[mid].round().astype(int)] = 1
        rim = nd.binary_dilation(m > 0) & (m == 0) & (rng.random(m.shape) < .75)
        y, x = q[0] - n // 2, q[1] - n // 2
        put(y, x, rim, when + .05, .15, .5 if bare else .2, .8)
        put(y, x, m, when, 1.0, 0, 1.0)
        for _ in range(rng.integers(1, 3)):  # it has run down and dried
            k, r = rng.integers(60), runs[rng.integers(8)]
            r = r[r.any(1)][:, ::rng.choice([-1, 1])][-int(rng.uniform(most / 3, most)):]
            r = r[:, r.any(0)]
            put(int(y + py[k]) + 1, int(x + px[k]) - r.shape[1] // 2, r, when + .1 + np.arange(len(r))[:, None] / 24.0 * .35, .35, .45 * rng.random(), .9)

    def spat(q, when, size, arm=0):
        m = nd.rotate(np.pad(spray[rng.integers(len(spray))].astype(np.float32), 6), rng.uniform(0, 360), order=0)
        m = m[m.any(1)][:, m.any(0)] > 0
        cy, cx = (rng.integers(0, max(v - size, 0) + 1) for v in m.shape)
        m = m[cy:cy + size, cx:cx + size]
        h, w = m.shape
        gy, gx = np.ogrid[:h, :w]
        r = np.hypot((gy - h / 2) / (h / 2 + .1), (gx - w / 2) / (w / 2 + .1)) + rng.normal(0, .12, m.shape)
        put(q[0] - h // 2, q[1] - w // 2, m & (r < 1), when + r.clip(0, 1) * .15, .25 * (rng.random() + 1), rng.random() < .25, .95, arm)

    body = core & ~head & (edge > 5)
    bare, cloth, used = body & sk, body & ~sk, []
    soft = cloth & ~steel
    cloth = soft if soft.sum() > .1 * body.sum() else cloth  # plate is not cut and soaks nothing up
    chest = body & (yy < y1 + (rows[-1] - y1) * .45)
    n = 0
    for kind, when in PLAN:
        if kind == "cut":
            on = bare if bare.sum() > 250 and n % 2 == 0 else (chest & cloth if n % 3 and (chest & cloth).any() else cloth)
            n += 1
            q = spot(on, 17, used)
            if not sk[q[0], q[1]]:
                soak(q + [3, 0], rng.uniform(4, 6), when + .02, .7)
            cut(q, when, int(rng.integers(8, 14)), sk[q[0], q[1]])
        elif kind == "soak":
            on = cloth & (edge > 7)
            q = spot(on if on.any() else cloth, 15, used)
            soak(q, rng.uniform(5, 7.5), when, .78)
        else:
            q = spot(body, 13, used)
            spat(q, when, int(rng.integers(16, 30)))
        used.append(q)
    # the face stays his: one small cut before the ear with a thin run, a few drops, late
    hs = np.argwhere(head & (yy < y0 + .6 * (y1 - y0)))
    hy, hx = hs.min(0), hs.max(0)
    q = np.array([int(hy[0] + .62 * (hx[0] - hy[0])), int(hy[1] + .45 * (hx[1] - hy[1]))])
    if (sk & head).sum() > 200:
        cut(q, .82, 5, True, 9)
    for when in (.7, 1.1):
        spat(spot(head & (edge > 4), 8, [q]), when, 10)
    out[~core] = (9, 0, 0, 0, 0)
    # the weapon: most toward its end away from him, when it has struck often also nearer his hands
    trunk = np.argwhere(core).mean(0)
    for m in arms:
        p = np.argwhere(m)
        far = np.hypot(*(p - trunk).T)
        far = np.clip((far.max() - far) / max(np.ptp(far), 1), 0, 1)  # 0 at the tip
        order = np.argsort(far)
        for k in range(26):
            u = (k + rng.random()) / 26
            y, x = p[order[min(int(len(p) * .75 * u ** 1.4), len(p) - 1)]]
            when = .08 + .75 * u + .12 * rng.random()
            (soak if k % 4 == 0 else spat)(np.array([y, x]), *((rng.uniform(5, 9), when, .85) if k % 4 == 0 else (when, int(rng.integers(12, 24)), 1)))
        out[m & (out[..., 3] > 0), 4] = 1
    out[~(core | weapon)] = (9, 0, 0, 0, 0)
    out = out[P:-P, P:-P]
    arm = out[..., 4] > 0
    got = out[..., 3] > 0.02
    q = np.zeros(out.shape[:2] + (4,), np.uint8)
    q[..., 0] = np.where(arm, out[..., 0].clip(0, 1) * 254, (out[..., 0] * 50).clip(0, 254)) + 1
    q[..., 1], q[..., 2], q[..., 3] = out[..., 1].clip(0, 1) * 255, out[..., 2].clip(0, 1) * 127 + arm * 128, out[..., 3].clip(0, 1) * 255
    q[~got] = 0
    return q


# ---- the sheets ----

class Fighter:
    def __init__(s, who):
        s.dir = os.path.join(ROOT, "art/frames", who)
        s.man = json.load(open(os.path.join(s.dir, who + ".json"), encoding="utf8"))
        s.sheets = {}

    def crop(s, r):
        if r[0] not in s.sheets:
            s.sheets[r[0]] = Image.open(os.path.join(s.dir, s.man["sheets"][r[0]])).convert("RGBA")
        return np.asarray(s.sheets[r[0]].crop((r[1], r[2], r[1] + r[3], r[2] + r[4])))

    def measure(s):
        a = s.crop([int(v) for v in s.man["anims"]["idle"]["rects"][0]])
        assert max(a.shape) <= 256, "the measure must fit a byte"
        return np.pad(a, ((0, a.shape[0] % 2), (0, a.shape[1] % 2), (0, 0)))

    def groups(s):
        """[(animation, its drawings no animation before had)], each drawing once"""
        seen, out = set(), []
        for name, v in s.man["anims"].items():
            if name.startswith("pet_"):  # Blackbeard's monkey is no part of him
                continue
            mine = []
            for r in v.get("rects", []):
                r = tuple(int(q) for q in r)
                if r[:5] not in seen and r[3] > 8 and r[4] > 8:
                    seen.add(r[:5])
                    mine.append(r)
            for k in range(0, len(mine), 24):  # a long one in pieces, for the memory
                out.append((name, mine[k:k + 24]))
        return out


def canvas(f, rects):
    """the drawings on one canvas by his feet; where its corner lies from them"""
    l, t = min(r[5] for r in rects), min(r[6] for r in rects)
    w, h = max(r[5] + r[3] for r in rects) - l, max(r[6] + r[4] for r in rects) - t
    out = []
    for r in rects:
        a = np.zeros((h + h % 2, w + w % 2, 4), np.uint8)
        a[r[6] - t:r[6] - t + r[4], r[5] - l:r[5] - l + r[3]] = f.crop(r)
        out.append(a)
    return out, l, t


def make(who, part=(0, 1), only=None):
    """{sheet number: its map, rgba uint8} for this part of his animations"""
    f = Fighter(who)
    b = Body(f.measure(), who, f)
    out = {}
    for k, (name, rects) in enumerate(g for g in f.groups() if only is None or g[0] in only):
        if k % part[1] != part[0]:
            continue
        ims, l, t = canvas(f, rects)
        us = [feat(a) for a in ims]
        s, arms = track(b, us), track_arms(b, us)
        for n, (a, r) in enumerate(zip(ims, rects)):
            v = field(b, a, s[n], [q[n] for q in arms], float(f.man["zoom"]))
            if r[0] not in out:
                f.crop(r)
                w, h = f.sheets[r[0]].size
                out[r[0]] = np.zeros((-(-h // SMALL), -(-w // SMALL), 4), np.uint8)
            ys, xs = [np.arange(p // SMALL, (p + z) // SMALL + 1) for p, z in ((r[2], r[4]), (r[1], r[3]))]
            ys, xs = ys[(ys * SMALL + 2 >= r[2]) & (ys * SMALL + 2 < r[2] + r[4])], xs[(xs * SMALL + 2 >= r[1]) & (xs * SMALL + 2 < r[1] + r[3])]
            cy, cx = ys * SMALL + 2 - r[2] + r[6] - t, xs * SMALL + 2 - r[1] + r[5] - l  # the small texel's middle on the canvas, texels
            q = v[np.ix_(cy // 2, cx // 2)]
            off = np.stack(np.meshgrid(cy - (cy // 2 * 2 + 1.0), cx - (cx // 2 * 2 + 1.0), indexing="ij"), -1)
            uv = q[..., :2] + 0.5 + turn(-q[..., 2], off)
            cell = np.zeros(q.shape[:2] + (4,), np.uint8)
            cell[..., 0], cell[..., 1] = np.round(uv[..., 1]).clip(0, 255), np.round(uv[..., 0]).clip(0, 255)
            cell[..., 2], cell[..., 3] = np.round((q[..., 2] % 360) / 360 * 256).astype(int) % 256, np.round(q[..., 3] * 255)
            cell[cell[..., 3] < 8] = 0
            out[r[0]][np.ix_(ys, xs)] = np.where(cell[..., 3:] > 0, cell, out[r[0]][np.ix_(ys, xs)])
        print(who, name, len(rects), "cost", np.median(s[..., 3]).round(4), "weapon", [np.median(q[:, 3]).round(4) for q in arms], flush=True)
    return f, b, out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("who")
    ap.add_argument("--part", default="0/1")
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--out")
    ap.add_argument("--join")
    a = ap.parse_args()
    f = Fighter(a.who)
    to = a.out or f.dir
    os.makedirs(to, exist_ok=True)
    name = lambda k: os.path.splitext(f.man["sheets"][k])[0] + "_blood.png"
    if a.join:
        for k in range(len(f.man["sheets"])):
            parts = [np.asarray(Image.open(os.path.join(d, name(k)))) for d, _, fs in os.walk(a.join) if name(k) in fs]
            w, h = Image.open(os.path.join(f.dir, f.man["sheets"][k])).size
            whole = np.zeros((-(-h // SMALL), -(-w // SMALL), 4), np.uint8)
            for p in parts:
                whole = np.where(p[..., 3:] > 0, p, whole)
            Image.fromarray(whole).save(os.path.join(to, name(k)), optimize=True)
    else:
        f, b, out = make(a.who, tuple(int(v) for v in a.part.split("/")), a.only)
        for k, m in out.items():
            Image.fromarray(m).save(os.path.join(to, name(k)), optimize=True)
    if a.out is None:  # not for a part
        Image.fromarray(stains(Body(f.measure(), a.who), float(f.man["zoom"]), sum(a.who.encode()))).save(os.path.join(to, "blood.png"), optimize=True)


if __name__ == "__main__":
    main()

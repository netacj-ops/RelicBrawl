"""Key-pose route (the Knight): a few image-model key poses of one animation -> a held strip in art/frames/<fighter>/.

  python tools/art/keys.py knight <keys_dir>                 every animation
  python tools/art/keys.py knight <keys_dir> jab1 walk       only these: to swap art, drop the new <name>_kN.png files in
                                                             <keys_dir> and run this; hit frames and lengths stay
  then: godot --headless --import

<keys_dir>/<name>_k1.png, _k2.png ... are drawings on one flat background, any canvas size (docs/ai_assets.md).
- When each key comes on is MOVES and STATES, the one table of times; a move's hit frames and length come from its move file.
- In-betweens: <name>_k1b.png (then _k1c) sits between k1 and k2, _k0b between his stand and k1, the ones after the last key
  lead back to his stand. With an entry in tools/art/keys_timing.json, {"jab1": [["k0b", 2], ["k1", 4], ["k1b", 2], ...]},
  each drawing has its own hold in game frames (and may be moved: ["k3", 4, dx, dy] in art px, a settle; two more, ["k3", 2, 0, 0, 3, 1], lean his body by that much over feet that stay: lean()); a name with a
  "_k" in it is another set's ("run3_k1"). A set whose holds do not add up to the length, or whose hit drawing (the one
  MOVES has there) does not start on the first frame of a hit, is refused: that move keeps its strip, exit code 1.
  A loop may change its length. No entry, or a drawing of it missing in <keys_dir>: the table's keys, an in-between
  sharing its key's hold evenly.
- Size: one scale a KEY, measured on his helm (helm_height), so the helm is HELM_PX tall in every key of every strip.
- Place: place() - feet planted, the middle of his surcoat in the air, the hand on the ledge.
- Colour: one fixed palette (RAMPS). Each art px takes the commonest material under it and that ramp's step
  nearest to the sharpened lightness there (vote), and an edge px with enough outline under it is outline, so no JPEG
  fringe is left.
- Held keys: nothing here draws an in-between (the owner turned down eased tweening).
The manifest also gets the drawn blade of every key ("blades", for tools/art/boxes/bake.py). Ends with a fresh bake of his
boxes (content/boxes).
- The game shows him finer (22 Dec 2026): the strips made here go to tools/art/boxes/strips/<fighter>, where only his boxes
  are read from them; which drawing stands where goes to tools/art/atlas/<fighter>_cells.json, and atlas/fine.py cuts and packs
  the same drawings by it. The times of his moves were changed in the manifest since: a run without names would undo that.
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage, signal

ROOT = Path(__file__).resolve().parents[2]
CELL, ANCHOR, COLS = (256, 160), (112, 144), 16   # the Ronin's and the Gladiator's, so the lender's strips mix in
FLOOR = ANCHOR[1] - 1        # the feet's lowest row ends here, as strips.py
# A plan lists when each key comes on: a game frame (the next key in turn), or (frame, key[, dx, dy in art px]), the key a
# number ("1b" an in-between) or another animation's "run_k1".
MOVES = {
    "jab1": [0, 5, 13], "jab2": [0, 5, 13], "jab3": [0, 6, 14],
    "ftilt": [0, 10, 14], "utilt": [0, (8, "utilt_k1c"), (9, 2), 13], "dtilt": [0, 8, 14], "dash_attack": [(0, "dash_attackB_k0b"), (14, "dash_attackB_k2"), (36, "dash_attackB_k3")],
    "fsmash": [0, 21, 24, 44], "usmash": [0, 16, 20], "dsmash": [0, 10, 14, 21],
    "nair": [(0, 1), (8, "nairB_k2"), (20, "nairB_k3")],      # one full spin: front, behind, front
    "fair": [0, 10, 13], "bair": [(0, "bairB_k1"), (9, "bair_k2c"), (15, "bair_k3")], "uair": [0, (9, "uairB_k2"), (17, "uairB_k3")], "dair": [0, 15, 18],
    "getup_attack": [(0, 1), (18, "getup_attack_k1b"), (23, 2), (32, 3)],      # k1b is the sweep behind him: it comes on the rear hit's first frame
}
TIMING, SUB = Path(__file__).with_name("keys_timing.json"), 256   # Fighter.SUB
CLIMB, HANG = 34, (16, -64)      # core/fighter.gd CLIMB_FRAMES; the ledge from his feet while he hangs (HANG_X, HANG_Y), art px


def pulled_up(frames, across, length):
    """(frame, dx, dy) that keep a drawing still on the stage while the sim carries him from the hang to his feet."""
    return [(t, round(across * (length - t) / length), round(HANG[1] * (length - t) / length)) for t in frames]


# name: (length, loops, plan). Lengths are what view/main.gd plays; a grab's or throw's comes from the move file.
STATES = {
    "idle": (64, True, [0, 32]), "walk": (12, True, [0, 3, 6, 9]), "run": (16, True, [0, (4, 2, 0, 12), 8, 12]),
    "dash": (10, False, None),                                # only with its own drawings (keys_timing.json); without, view/main.gd plays the run
    "walk_start": (4, False, None), "walk_stop": (6, False, None),    # between his stand and his walk, only with drawings of their own
    "skid": (12, False, [0]), "turn": (8, False, [0]), "turn_run": (12, False, [(0, "skid_k1"), (7, "turn_k1", -20)]),
    "crouch": (6, False, [0]), "jumpsquat": (3, False, [(0, "crouch_k1")]),
    "jump": (14, False, [0, 3]), "fall": (24, True, [(0, "jump_k3")]), "double_jump": (24, False, [0, 5, 14]),
    "land": (8, False, [0]), "landing_lag": (16, False, [(0, "land_k1")]),
    "tumble": (32, True, [0, 11, 21]), "hit": (14, False, [(0, "hurt_k1", -8), (4, "hurt_k2"), (9, "hurt_k3", 24)]),
    "hurt_high": (14, False, None), "hurt_low": (14, False, None), "hurt_heavy": (10, False, None),   # view/main.gd picks by launch; the heavy one runs on into the tumble
    "hurt_air": (14, False, None), "hurt_spike": (14, False, None),   # hit in the air: hurtHeavy's and the tumble's drawings, the last held
    "knockdown": (25, False, [(0, 1), (4, 1, 0, -6), (10, 1, 0, -2), (14, 1)]),   # one small bounce
    "down_wait": (80, True, [(0, "knockdown_k1")]),
    "getup": (29, False, [0, 14]), "getup_roll_f": (35, False, [(0, "getup_k1"), (5, "roll_k2"), (22, "roll_k3")]),
    "getup_roll_b": (35, False, [(0, "getup_k1"), (5, "roll_k2"), (22, "roll_k3")]),
    "roll_f": (29, False, [(0, "roll_k1"), (7, "roll_k2"), (20, "roll_k3")]), "roll_b": (34, False, [(0, "roll_k3"), (7, "roll_k2"), (23, "roll_k3")]),
    "spot_dodge": (25, False, [(0, 1), (4, 2), (18, 1)]), "air_dodge": (103, False, [0, 16, 70]),
    "shield": (40, False, [0, 4]), "parry": (5, False, [0, 2]), "dizzy": (80, True, [0, 40]),
    "victory": (120, False, [(0, "win_k1"), (48, "win_k2")]),
    "ledge_catch": (12, False, [(0, "ledge_hang_k3")]), "ledge_hang": (60, True, [(0, 1), (40, 3)]),   # k2, the arm straight up, is taller than the cell
    "ledge_climb": (CLIMB, False, [(0, "ledge_hang_k3")] + [(*p[:1], k, *p[1:]) for k, f in
                    (("ledge_climb_k1", range(4, 10)), ("ledge_climb_k2", range(10, 20)), ("ledge_climb_k3", range(20, CLIMB)))
                    for p in pulled_up(f, 40, CLIMB)]),
    "ledge_roll": (45, False, [(0, "ledge_hang_k3")] + [(t, "ledge_climb_k2", dx, dy) for t, dx, dy in pulled_up(range(4, 12), 40, 45)]
                   + [(t, k, 0, dy) for k, f in (("roll_k2", range(12, 30)), ("roll_k3", range(30, 45))) for t, _, dy in pulled_up(f, 0, 45)]),
    "grab": ("stand", False, [0, 8, 18]), "grab_dash": ("dash", False, [0, 11, (27, "grab_k3")]), "grab_pivot": ("pivot", False, [0, 12, (27, "grab_k3")]),
    "grab_hold": (1, True, [(0, "pummel_k1")]), "grab_pummel": ("pummel", False, [(0, "pummel_k1"), (1, "pummel_k2"), (5, "pummel_k3")]),
    "throw_f": ("f", False, [(0, "fthrow_k1"), (6, "fthrow_k2"), (14, "fthrow_k3")]),
    "throw_b": ("b", False, [(0, "bthrow_k1"), (10, "bthrow_k2"), (20, "bthrow_k3")]),
    "throw_u": ("u", False, [(0, "uthrow_k1"), (16, "uthrow_k2"), (28, "uthrow_k3")]),
    "throw_d": ("d", False, [(0, "dthrow_k1"), (14, "dthrow_k2"), (24, "dthrow_k3")]),
    "held": (1, True, [0]), "held_hit": (6, False, [(0, "hurt_k2")]), "thrown": (1, True, [(0, "hurt_k1")]),
    "stooled": (20, False, [(0, "land_k1")]), "tread_fall": (36, False, [(0, "tumble_k1")]), "footstool_jump": (10, False, [(0, "jump_k2")]),
    "teeter": (48, True, [0, 24]), "shield_break": (40, False, [0]),
}
# How a drawing stands (place); every other one is on his feet.
AIR = ("nair", "nairB", "fair", "bair", "bairB", "uair", "uairB", "dair", "dairB", "jump", "double_jump", "fall", "tumble", "hurtHeavy", "air_dodge", "shield_break", "run_k2")
PUSHES_OFF = ("jump_k0b", "jump_k1")                          # still the push off the ground: his feet stay where he is, the next drawing lifts them
STAND = {"utilt": 9}                                          # the frame whose drawing sets where his feet go, if not the first hit frame
MIRRORED = ("turn",)                                         # drawn starting right and ending left; the sim has him face the new way at once
LYING = ("knockdown", "roll_k1", "roll_k2", "getup_k0c", "getup_k1")
STRIDE = {"walk": ("walk_k2", "walk_k1", 4), "run": ("run_k3", "run_k1", 2)}   # his planted foot goes from the first key's front foot to the second's back foot in so many drawings
AIR_AT = (2, -50)            # the middle of his surcoat, art px from the anchor: his torso where the Gladiator's air body capsule is
HELM_PX = 17.4               # lid to chin along the visor's edge, art px: the first approved jab1_k1 (he stands about 85 art px, as the others)
HELM = {"roll_k1b": 161, "roll_k1c": 160, "roll_k1d": 165, "roll_k2b": 172,
        "bthrow_k1b": 166, "utilt_k2c": 164, "dair_k0c": 160, "fair_k0c": 160,
        "jab3_k1": 159, "fair_k1": 165, "dair_k1": 150, "bthrow_k3": 142, "tumble_k2": 142, "tumble_k2b": 142, "double_jump_k1c": 155, "tumble_k3": 159, "turn_k1": 168,
        "ledge_hang_k1": 162, "ledge_hang_k3": 168, "uthrow_k2": 147, "air_dodge_k1": 152,
        "shield_break_k1": 142, "double_jump_k2": 150,
        "dash_attackB_k0b": 178, "dash_attackB_k0e": 178, "dash_attackB_k0g": 182, "dash_attackB_k1z": 182, "dash_attackB_k1s": 182, "dash_attackB_k1c": 164, "dash_attackB_k2": 164, "dash_attackB_k2a": 164, "dash_attackB_k2s": 164,
        "dash_attackB_k2c": 164, "dash_attackB_k2t": 164, "dash_attackB_k2d": 164, "dash_attackB_k3": 164, "hurtHeavy_k2b": 163, "bair_k1e": 152, "bairB_k1b": 148, "usmash_k2d": 150, "nairB_k1b": 164, "nairB_k3": 164, "nairB_k3s": 164, "nairB_k2b": 188, "nairB_k2c": 182, "nairB_k2e": 164, "nairB_k2g": 164, "jab3_k1a": 165, "utilt_k2a": 164, "utilt_k3a": 164, "uairB_k1c": 122, "uairB_k2": 122, "uairB_k2a": 122, "uairB_k2b": 122, "dairB_k1b": 122, "uairB_k2c": 128, "uairB_k2d": 128, "uairB_k3": 155}   # read off by eye: the helm is tilted or hidden too much to find, or drawn small for his body (the last)
BLADE = {"bair_k2c": ((448, 544), (76, 732)), "bairB_k2s": ((446, 539), (73, 731)), "bair_k3": ((356, 564), (74, 836)), "bairB_k3s": ((348, 572), (74, 836)),
         "dash_attackB_k1c": ((705, 549), (1016, 547)), "uairB_k2": ((586, 272), (586, 22)), "dairB_k1b": ((586, 272), (586, 22)),
         "nairB_k2a": ((635, 446), (925, 505)), "nairB_k2b": ((557, 487), (104, 415))}   # hilt and tip by eye, drawing px, where blade() finds none
HELM_REF = Path(__file__).with_name("keys_helm.png")   # fsmash_k2's helm, grey; its corners: lid back, lid front, chin front, chin back
HELM_QUAD, HELM_H, HELM_SURE = [(70, 38), (186, 77), (128, 223), (32, 150)], 157.0, 0.64
# The owner's approved look: 7_knight_CLASSIC.png's own colours, each ramp dark to light (medians of its lightness
# steps; the one step marked * is halfway between its neighbours, so the surcoat's folds keep their steps).
RAMPS = {
    "outline": [(1, 2, 22)],
    "steel": [(30, 31, 43), (50, 48, 55), (62, 64, 70), (73, 76, 82), (89, 93, 98), (101, 107, 113), (120, 126, 131),
              (140, 147, 151), (174, 175, 180), (196, 199, 205)],
    "leather": [(63, 53, 49), (73, 61, 58), (97, 80, 75), (118, 105, 89)],
    "cloth": [(142, 129, 110), (165, 153, 131), (189, 177, 153), (204, 192, 169), (234, 226, 201)],   # the second: *
}
RAMPS = {k: [c for a, b in zip(v, v[1:]) for c in (a, tuple((x + y) // 2 for x, y in zip(a, b)))] + v[-1:]
         for k, v in RAMPS.items()}                              # one step added between each two
PAL = np.array([c for r in RAMPS.values() for c in r])
KIND = np.repeat(np.arange(len(RAMPS)), [len(r) for r in RAMPS.values()])   # a palette index's ramp
LUM = np.array([0.299, 0.587, 0.114])
CRISP = 0.7                  # the share of an art px's contrast with its neighbours added back: the shrink dulls folds, mail, plate edges
HOLE_TOL, HOLE_MIN = 16, 0.002   # a shut-in background patch: this near its colour, and this share of the canvas (the helm's face plate is less)


def cut(a, tol=40):
    """Figure mask: everything not reachable from the border through background colour (redraw.cut, no crop)."""
    bg = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), axis=0)
    far = np.abs(a - bg).sum(-1) > tol
    lab, n = ndimage.label(~far)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    seen = np.isin(lab, edge[edge > 0])
    # background shut in by the arms and the sword: big patches of nearly its exact colour (steel is a few shades off)
    lab, n = ndimage.label(~seen & (np.abs(a - bg).sum(-1) <= HOLE_TOL))
    mask = ~seen
    for k in np.nonzero(np.bincount(lab.ravel(), minlength=n + 1)[1:] >= HOLE_MIN * a.shape[0] * a.shape[1])[0] + 1:
        hole = lab == k
        rim = ndimage.binary_dilation(hole, iterations=6) & ~ndimage.binary_dilation(hole, iterations=3)
        if np.median(a[rim] @ LUM) < 60:               # ink all round it: background. A shine on a shoulder plate has steel
            mask &= ~hole
    lab, n = ndimage.label(mask)                       # specks of background noise are no figure
    return lab == 1 + np.bincount(lab.ravel())[1:].argmax()


def palette_index(a):
    """Every drawing px as an index into PAL: its material by hue, then the step of that ramp nearest in lightness."""
    lum, warm = a @ LUM, a[..., 0] - a[..., 2]
    out = np.full(lum.shape, 0)
    kind = np.where(lum < 34, 0, np.where((warm > 14) & (lum > 112), 3, np.where(warm > 12, 2, 1)))
    start = 0
    for k, ramp in enumerate(RAMPS.values()):
        steps = np.array(ramp) @ LUM
        near = np.abs(lum[..., None] - steps).argmin(-1)
        out = np.where(kind == k, start + near, out)
        start += len(ramp)
    return out


# ---------------------------------------------------------------- his size: the helm
def _dark(a):
    """The ink of a grey drawing, softened: the helm's outline, eye slit and breaths."""
    return ndimage.gaussian_filter((a < 48).astype(float), 3) * 255


def _warp(ref, quad, s, deg, k):
    """The helm template scaled by s and turned by deg, sampled every k px: (picture, its mask)."""
    c, r = quad.mean(0), 125 * max(s, 1)
    n = int(2 * r / k) | 1
    yy, xx = (np.mgrid[:n, :n].astype(float) - n // 2) * k
    t = np.radians(deg)
    ux, uy = (np.cos(t) * xx + np.sin(t) * yy) / s + c[0], (-np.sin(t) * xx + np.cos(t) * yy) / s + c[1]
    v = ndimage.map_coordinates(ndimage.uniform_filter(ref, max(1, round(k / s))), [uy, ux], order=1, mode="nearest")
    m = np.ones_like(v, bool)
    for p, q in zip(quad, np.roll(quad, -1, 0)):
        m &= (q[0] - p[0]) * (uy - p[1]) - (q[1] - p[1]) * (ux - p[0]) >= 0
    ys, xs = np.nonzero(m)
    box = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return v[box], m[box]


def _match(img, v, m):
    """Best normalised correlation of the masked template anywhere in img."""
    n = m.sum()
    t = np.where(m, v - v[m].mean(), 0)
    t /= np.sqrt((t ** 2).sum())
    slide = lambda a, b: signal.fftconvolve(a, b[::-1, ::-1], mode="valid")  # noqa: E731
    mu = slide(img, m.astype(float)) / n
    var = slide(img ** 2, m.astype(float)) - n * mu ** 2
    return float((slide(img, t) / np.sqrt(np.maximum(var, n * 60))).max())


def helm_height(name, a, mask):
    """Lid to chin in drawing px. Where it is not found upright: faced left, then lying (a quarter turn either way, head down)."""
    if name in HELM:
        return HELM[name]
    views = [lambda p: p, lambda p: p[:, ::-1], lambda p: np.rot90(p), lambda p: np.rot90(p, 3), lambda p: p[::-1, ::-1]]
    sure = 0.0
    for view in views:
        got, h = _find_helm(view(a), view(mask))
        sure = max(sure, got)
        if got >= HELM_SURE:
            print(f"{name}: helm {h:.0f}, match {got:.2f}", flush=True)
            return h
    raise ValueError(f"{name}: no helm found ({sure:.2f}): read its height, lid to chin, off the drawing into HELM")


def _find_helm(a, mask):
    """(match, height): the size and tilt at which the reference helm's ink best matches the drawing's."""
    quad = np.array(HELM_QUAD, float)
    quad = quad.mean(0) + (quad - quad.mean(0)) * 1.17       # out over the outline
    ref = _dark(np.array(Image.open(HELM_REF)).astype(float))
    ys, xs = np.nonzero(mask)
    top, tall = ys.min(), np.ptp(ys)
    ink = _dark(a @ LUM)[max(top - 15, 0):top + int(0.65 * tall), max(xs.min() - 20, 0):xs.max() + 20]
    tries = [(s, d) for s in np.geomspace(0.7, 1.5, 12) for d in range(-25, 36, 5)]
    for k, ds, dd in ((8, (0.93, 0.965, 1, 1.035, 1.07), (-3, 0, 3)), (4, (0.985, 1, 1.015), (-1, 0, 1)), (4, (), ())):
        img = ndimage.uniform_filter(ink, k)[::k, ::k]
        got = []
        for s, d in tries:
            v, m = _warp(ref, quad, s, d, k)
            if v.shape[0] <= img.shape[0] and v.shape[1] <= img.shape[1]:
                got.append((_match(img, v, m), s, d))
        best = []
        for g in sorted(got, reverse=True):                   # the three best that differ, then finer round each
            if all(abs(g[1] / b[1] - 1) > 0.1 or abs(g[2] - b[2]) > 6 for b in best):
                best.append(g)
        tries = [(s * f, d + e) for _, s, d in best[:3 if k == 8 else 1] for f in ds for e in dd]
    return best[0][0], best[0][1] * HELM_H


# ---------------------------------------------------------------- his place and his blade
def body(mask, helm):
    """Him without his sword, at half size: what is left when everything thinner than a limb is worn away."""
    r = helm * 0.0775                                         # half a blade is about 0.13 helms, half a forearm 0.19
    return ndimage.distance_transform_edt(~(ndimage.distance_transform_edt(mask[::2, ::2]) > r)) <= r + 1


def feet(mask, helm):
    """(left end, right end, row under them) of his feet, in drawing px; one foot may stand a little lower (perspective)."""
    low = np.nonzero(mask.sum(1) > mask.shape[1] * 0.03)[0][-1]
    xs = np.nonzero((body(mask, helm) & mask[::2, ::2])[int(low - 0.3 * helm) // 2:low // 2 + 1].any(0))[0] * 2
    return xs[0], xs[-1], low + 1


def blade(mask, helm):
    """(hilt, tip) of the drawn sword in drawing px, or None where his body hides it: the longest straight piece of him
    too thin to be a limb."""
    small, fat = mask[::2, ::2], body(mask, helm)
    lab, n = ndimage.label(small & ~fat, np.ones((3, 3)))
    middle = np.argwhere(fat).mean(0)
    best = None
    for k in range(1, n + 1):
        p = np.argwhere(lab == k).astype(float)
        if len(p) < 60:
            continue
        c = np.median(p, 0)
        d = np.linalg.svd(p - p.mean(0), full_matrices=False)[2][0]
        for _ in range(3):                                    # fit again without the crossguard
            off = np.abs((p - c) @ np.array([-d[1], d[0]]))
            q = p[off <= helm * 0.0775 + 1]
            if len(q) < 30:
                break
            c, d = q.mean(0), np.linalg.svd(q - q.mean(0), full_matrices=False)[2][0]
        al = (q - c) @ d
        long = np.ptp(al) * 2
        if long > helm * 0.9 and (best is None or long > best[0]):
            e0, e1 = c + d * al.min(), c + d * al.max()
            if np.hypot(*(e0 - middle)) > np.hypot(*(e1 - middle)):
                e0, e1 = e1, e0
            best = (long, e0[::-1] * 2, e1[::-1] * 2)
    if best is None:
        return None
    hilt, tip = best[1:]
    u = (tip - hilt) / np.hypot(*(tip - hilt))
    side = np.arange(-helm * 0.35, helm * 0.35)[:, None] * np.array([-u[1], u[0]])
    while True:                                               # the thick half by the hilt: back to the crossguard or a hand
        x, y = (hilt - 2 * u + side).astype(int).T
        ok = (x >= 0) & (y >= 0) & (x < mask.shape[1]) & (y < mask.shape[0])
        if not 0 < mask[y[ok], x[ok]].sum() < helm * 0.4:
            return hilt, tip
        hilt = hilt - 2 * u


def vote(idx, lum, src, s):
    """One cell: src = the drawing px that lands on the anchor, s = drawing px an art px. Each art px takes the commonest
    material under it, then the step of its ramp nearest to the lightness there, sharpened by CRISP; ink where enough of it
    is; nothing if most of it is background."""
    Y, X = (np.floor((np.arange(n) + 0.5 - p) / s).astype(int) + q for n, p, q in zip(idx.shape, (src[1], src[0]), (FLOOR, ANCHOR[0])))
    inside = ((Y >= 0) & (Y < CELL[1]))[:, None] & ((X >= 0) & (X < CELL[0]))[None]
    spot = Y[:, None] * CELL[0] + X[None]
    size, n = CELL[0] * CELL[1], len(RAMPS)
    under = np.bincount(spot[inside], minlength=size)          # drawing px under each art px
    m = inside & (idx < 255)
    at, kind, light = spot[m], KIND[idx[m]], lum[m].astype(float)
    got = np.bincount(at * n + kind, minlength=size * n).reshape(size, n)
    his = got.sum(1)
    most = got[:, 1:].argmax(1) + 1
    own = kind == most[at]
    value = (0.55 * np.bincount(at[own], light[own], size) / np.maximum(np.bincount(at[own], minlength=size), 1)
             + 0.45 * np.bincount(at, light, size) / np.maximum(his, 1)).reshape(CELL[1], CELL[0])
    him = (his > 0.5 * np.maximum(under, int(s) ** 2)).reshape(value.shape)
    lab, count = ndimage.label(him, np.ones((3, 3)))
    him = lab == 1 + np.bincount(lab.ravel())[1:].argmax()     # not a speck the vote cut loose
    around = ndimage.gaussian_filter(value * him, 1.2) / np.maximum(ndimage.gaussian_filter(him.astype(float), 1.2), 1e-6)
    value += CRISP * (value - around)
    ink, most = (got[:, 0] / np.maximum(his, 1)).reshape(value.shape), most.reshape(value.shape)
    cell = np.full(value.shape, -1)
    for k in range(1, n):
        of = np.nonzero(KIND == k)[0]
        cell = np.where(him & (most == k), of[0] + np.abs(value[..., None] - PAL[of] @ LUM).argmin(-1), cell)
    edge = him & ndimage.binary_dilation(~him)                 # his silhouette is ink, as in the approved drawing
    cell[him & ((ink > 0.42) | (edge & (ink >= 0.2)))] = 0
    return cell


# ---------------------------------------------------------------- the timeline
def windows(mv):
    """The frames any hitbox is out, as [first, last] runs."""
    out = []
    for f in range(mv["len"]):
        if any(h["from"] <= f <= h["to"] for h in mv["hitboxes"]):
            if out and out[-1][1] == f - 1:
                out[-1][1] = f
            else:
                out.append([f, f])
    return out


def full_plan(name, plan):
    """The table's plan as full entries (frame, drawing, dx, dy)."""
    out = []
    for i, p in enumerate(plan):
        t, k, dx, dy = (*p, 0, 0)[:4] if isinstance(p, tuple) else (p, i + 1, 0, 0)
        out.append((t, k if "_k" in str(k) else f"{name}_k{k}", dx, dy))
    return out


def set_name(name, k):
    return k if "_k" in k else f"{name}_{k}"


def on_screen(plan, f):
    return [e[1] for e in plan if e[0] <= f][-1]


def timeline(name, plan, length, hit, have, holds=None):
    """What shows when, as full entries: the table's plan with the in-betweens among `have` (drawing names) sharing the hold of
    the key they follow, or `holds`, this animation's entry in timing.json. Either way the table's drawings keep the frames a
    hitbox is out, or a ValueError says what is wrong."""
    table, active = full_plan(name, plan), {f for a, b in hit for f in range(a, b + 1)}
    out, t = [], 0
    if holds:
        for k, hold, *move in holds:
            out.append((t, set_name(name, k), *(*move, 0, 0, 0, 0)[:4]))
            t += hold
            if hold < 1 or out[-1][1] not in have:
                raise ValueError(f"{name}: {k} holds {hold} frames" if hold < 1 else f"{name}: there is no {out[-1][1]}.png")
        if t != length:
            raise ValueError(f"{name}: the holds add up to {t}, not {length}")
    else:
        for i, e in enumerate(table):
            end = table[i + 1][0] if i + 1 < len(table) else length
            between = lambda key: sorted(d for d in have if d[:-1] == key and d[-1].isalpha())   # noqa: E731
            run = (between(f"{name}_k0") if i == 0 and 0 not in active else []) + [e[1]]
            lead = len(run) - 1
            free = max((f + 1 for f in active if e[0] <= f < end), default=e[0] + 1)   # the hit key is held to the hitbox's end
            run += between(e[1]) if end > free else []
            for n, d in enumerate(run):
                t = e[0] + (end - e[0]) * n // len(run)
                if n > lead:
                    t = max(t, free + n - lead - 1)
                if t < end:
                    out.append((t, d, *e[2:]))
    at = [e[0] for e in out]
    if at[0] != 0 or at != sorted(set(at)) or at[-1] >= length:
        raise ValueError(f"{name}: {at} must start at 0, rise and stay under {length}")
    for w in hit:
        if w[0] not in at:
            raise ValueError(f"{name}: no drawing starts on {w[0]}, the first frame of a hit")
    for f in [w[0] for w in hit] if holds else sorted(active):  # a set of its own may move on inside the window, from the same hit key
        if on_screen(out, f) != on_screen(table, f):
            raise ValueError(f"{name}: hit frame {f} shows {on_screen(out, f)}, not {on_screen(table, f)}")
    return out


def plans(data, names, have, timing):
    """name -> (length, loops, hit windows, timeline), and what is wrong with the sets that are refused."""
    grab, out, refused = data["grab"], {}, []
    for n in names or [*MOVES, *STATES]:
        if n in MOVES:
            length, loop, plan, hit = data["moves"][n]["len"], False, MOVES[n], windows(data["moves"][n])
        else:
            (length, loop, plan), hit = STATES[n], []
            if isinstance(length, str):
                length = (grab[length] if length in grab else grab["throws"][length])["len"]
        holds = timing.get(n)
        if holds and any(set_name(n, h[0]) not in have for h in holds):
            print(f"{n}: not all of its keys_timing.json drawings are here: the table's keys")
            holds = None
        if holds and loop:
            length = sum(h[1] for h in holds)
        if not holds and plan is None:
            continue
        try:
            out[n] = length, loop, hit, timeline(n, plan or [], length, hit, have, holds)
        except ValueError as bad:
            refused.append(f"REFUSED {bad}")
    return out, refused


def self_check():
    """The rules of timeline: an in-between never moves a key or covers a hit frame, and a bad timing is refused."""
    have = [f"m_k{k}" for k in ("0b", "1", "1b", "2", "2b", "3", "3b", "3c")]
    hit = [[6, 7]]
    got = timeline("m", [0, 6, 14], 30, hit, have)
    assert [e[1][3:] for e in got] == ["0b", "1", "1b", "2", "2b", "3", "3b", "3c"] and {(6, "m_k2"), (14, "m_k3")} <= {e[:2] for e in got}, got
    good = [["k0b", 3], ["k1", 3], ["k2", 4], ["k2b", 4], ["k3", 16, 0, 1]]
    assert timeline("m", [0, 6, 14], 30, hit, have, good)[-1] == (14, "m_k3", 0, 1, 0, 0)
    for bad in (good[:-1], [["k1", 5], ["k2", 25]], [["k1", 6], ["k2b", 1], ["k2", 23]], [["k1", 6], ["k9", 24]]):
        try:
            timeline("m", [0, 6, 14], 30, hit, have, bad)
        except ValueError:
            continue
        raise AssertionError(f"not refused: {bad}")


RIDES = (*STRIDE, "run_start_k4", "run_stop_k1", "run_stop_k2")  # his body rides level over the feet
ONE_CANVAS = {"run3": "run3_k4", "walk3": "walk3_k1", "idle": "idle_k1", "fall": "fall_k1"}                               # drawn on one canvas: this one's size and place for all of them, and its floor for the run, so a leap leaves the ground (walking, each has a foot down)
STEP = {"walk": 3.667, "run": 8.6}   # art px of ground per walk3 and run3 drawing: how far his planted toe goes back in a whole contact (44 in 12 steps; 47 and 56 in 6), shared out evenly


def is_one_of(who, group):
    return who in group or who.split("_k")[0] in group


def place(who, d, stood):
    """The drawing px that lands on the anchor. `stood`: how far ahead of the anchor this strip's front foot stays, art px,
    or None when this is its first standing drawing (the middle of the feet goes on the anchor)."""
    s, mask = d["helm"] / HELM_PX, d["idx"] < 255
    if who.startswith("ledge_hang"):                           # the top of the raised hand, over the edge (any lower and the cell cuts his feet)
        y, x = np.argwhere(mask)[0]
        return (x - HANG[0] * s, y - (HANG[1] - 10) * s), stood
    if who in ("ledge_climb_k0b", "ledge_climb_k1", "ledge_climb_k2"):            # the hand in front, on the floor just past the edge
        x = np.nonzero(mask.any(0))[0][-1]
        y = np.nonzero(mask[:, x - int(0.2 * d["helm"]):x + 1].any(1))[0][-1] + 1
        return (x - (HANG[0] - 40 + 12) * s, y), stood         # feet row = floor: pulled_up lifts it
    if is_one_of(who, ("tumble", "hurtHeavy")):                            # he spins round his own middle
        return (d["centre"][0] - AIR_AT[0] * s, d["centre"][1] - AIR_AT[1] * s), stood
    if is_one_of(who, AIR) and who not in PUSHES_OFF:
        return (d["coat"][0] - AIR_AT[0] * s, d["coat"][1] - AIR_AT[1] * s), stood
    if is_one_of(who, LYING):
        return (d["middle"], np.nonzero(mask.any(1))[0][-1] + 1), stood
    left, right, under = d["feet"]
    if is_one_of(who, (*RIDES, "run3", "walk3")):                                  # his body rides level; the foot goes back under it
        return (d["coat"][0] - AIR_AT[0] * s, under), stood
    if stood is None:
        stood = (right - left) / 2 / s
    return (right - stood * s, under), stood


def leaned(x, y, dx=0, dy=0):
    """Where lean() puts the point x, y (art px from the anchor): nothing below his ankles moves, his hips and all above go
    the whole way, his legs share what is between."""
    share = min(max((-8 - y) / 32, 0), 1)
    return x + round(dx * share), y + round(dy * share)


def lean(c, dx, dy):
    """The cell with his body moved whole px over planted feet, row by row."""
    out = np.full_like(c, -1)
    for y in range(len(c)):
        to_x, to_y = leaned(0, y - FLOOR, dx, dy)
        from_y = y - (to_y - (y - FLOOR))
        if 0 <= from_y < len(c):
            out[y] = np.roll(c[from_y], to_x)
    return out


def moves_of(fighter):
    name = json.loads((ROOT / f"content/fighters/{fighter}.json").read_text("utf-8"))["moves"]
    return json.loads((ROOT / f"content/moves/{name}.json").read_text("utf-8"))


def study(path):
    """Everything read off one drawing: its px as palette indexes (255 = not him), helm height, feet, blade, surcoat."""
    a = np.array(Image.open(path).convert("RGB")).astype(int)
    mask, idx, who = cut(a), palette_index(a), path.stem
    helm = helm_height(who, a, mask)
    ys, xs = np.nonzero(mask & (idx >= len(PAL) - len(RAMPS["cloth"])))
    stands = who in PUSHES_OFF or not (is_one_of(who, AIR) or is_one_of(who, LYING))
    him = np.argwhere(body(mask, helm) & mask[::2, ::2]) * 2
    box = np.nonzero(body(mask, helm).any(0))[0] * 2
    return {"idx": np.where(mask, idx, 255).astype(np.uint8), "lum": (a @ LUM).astype(np.uint8), "helm": helm, "coat": (np.median(xs), np.median(ys)),
            "middle": (box[0] + box[-1]) / 2, "centre": him.mean(0)[::-1], "feet": feet(mask, helm) if stands else None, "blade": BLADE.get(who) or blade(mask, helm)}


def write_cells(path, cells):
    """One animation a line."""
    path.write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(v)}" for k, v in cells.items()) + "\n}\n", "utf-8")


def build(fighter, keys_dir, names):
    out = ROOT / "art/frames" / fighter
    out.mkdir(parents=True, exist_ok=True)
    man_path, cells_path = out / f"{fighter}.json", TIMING.parent / f"atlas/{fighter}_cells.json"
    cells = json.loads(cells_path.read_text("utf-8")) if cells_path.exists() else {}
    if cells:
        out = TIMING.parent / "boxes/strips" / fighter
    man = json.loads(man_path.read_text("utf-8")) if man_path.exists() and names else {
        "warrior": fighter, "cell": list(CELL), "anchor": list(ANCHOR), "cols": COLS, "anims": {}}
    data, files = moves_of(fighter), {p.stem: p for p in Path(keys_dir).glob("*_k*.png")}
    timing = json.loads(TIMING.read_text("utf-8"))
    todo, refused = plans(data, names, files, timing)
    used = sorted({e[1] for p in todo.values() for e in p[3]})
    with ProcessPoolExecutor(6) as pool:
        studied = dict(zip(used, pool.map(study, [files[k] for k in used])))
        for name, (length, loop, hit, plan) in todo.items():
            first = STAND.get(name, hit[0][0] if hit else 0)                    # the hit key first: the others stand where it does
            stood, drawn = None, {}
            for _, k, *_ in sorted(plan, key=lambda e: e[0] != first):
                if k not in drawn:
                    d = studied[k]
                    s = d["helm"] / HELM_PX
                    src, stood = place(k, d, stood)
                    if k.split("_k")[0] in ONE_CANVAS:
                        one = ONE_CANVAS[k.split("_k")[0]]
                        s = studied[one]["helm"] / HELM_PX
                        src = (place(one, studied[one], None)[0][0], (src if k.startswith("walk") else place(one, studied[one], None)[0])[1])
                    art = lambda p: [(float(p[0]) - src[0]) / s, (float(p[1]) - src[1]) / s]   # noqa: E731, B023
                    drawn[k] = ((d["idx"], d["lum"], src, s), d["blade"] and [round(v) for p in d["blade"] for v in art(p)],
                                d["feet"] and [art((x, 0))[0] for x in d["feet"][:2]])
            rows = -(-len(plan) // COLS)
            strip, blades = Image.new("RGBA", (CELL[0] * min(len(plan), COLS), CELL[1] * rows)), []
            for i, (_, k, dx, dy, *by) in enumerate(plan):
                idx, lum, src, s = drawn[k][0]
                c = vote(idx, lum, (src[0] - dx * s, src[1] - dy * s), s)
                assert not ((c[:, [0, -1]] >= 0).any() or (c[[0, -1]] >= 0).any()), f"{name} {k}: cut off at the cell's edge"
                if any(by):
                    c = lean(c, *by)
                if name in MIRRORED:
                    c = np.roll(c[:, ::-1], 2 * ANCHOR[0] - CELL[0], 1)
                px = np.zeros((CELL[1], CELL[0], 4), np.uint8)
                px[c >= 0, :3], px[c >= 0, 3] = PAL[c[c >= 0]], 255
                strip.paste(Image.fromarray(px), (i % COLS * CELL[0], i // COLS * CELL[1]))
                b = drawn[k][1]
                side = -1 if name in MIRRORED else 1
                blades.append(b and [v for x, y in (b[:2], b[2:]) for v in (lambda q: (side * q[0], q[1]))(leaned(x + dx, y + dy, *by))])
            strip.save(out / f"{name}.png")
            cells[name] = [[k, *map(float, drawn[k][0][2]), float(drawn[k][0][3]), dx, dy, *(by or (0, 0)), int(name in MIRRORED)] for _, k, dx, dy, *by in plan]
            e = {"png": f"{name}.png", "frames": len(plan), "at": [p[0] for p in plan], "len": length, "loop": loop, "blades": blades,
                 "art_source": f"Key-pose route: {len(drawn)} key drawings (docs/ai_assets.md), held, cut and palette-voted by tools/art/keys.py"}
            if hit:
                e["active"] = hit
            if "charge" in data["moves"].get(name, {}):
                e["charge"] = data["moves"][name]["charge"]
            if f"{name}3_k1" in drawn:
                e["ground"] = STEP[name]
            elif name in STRIDE:                               # main.gd steps one drawing for this much ground, so the foot stays put
                a, b, steps = STRIDE[name]
                e["ground"] = round((drawn[a][2][1] - drawn[b][2][0]) / steps, 3)
            man["anims"][name] = e
            print(f"{name}: {[(p[0], p[1]) for p in plan]} of {length}" + (f", hits {hit}" if hit else "") + (f", ground {e['ground']}" if "ground" in e else ""), flush=True)
    man_path.write_text(json.dumps(man, indent=1) + "\n", "utf-8")
    if cells_path.exists():
        write_cells(cells_path, cells)
    print("\n".join(refused))
    return bool(refused)


if __name__ == "__main__":
    who, folder, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    self_check()
    refused = build(who, folder, only)
    if (TIMING.parent / f"atlas/{who}_cells.json").exists():
        sys.path.insert(0, str(TIMING.parent / "atlas"))
        import fine  # noqa: E402
        fine.main(who)
    sys.path.insert(0, str(Path(__file__).parent / "boxes"))
    import bodies  # noqa: E402
    if who in bodies.MOVES:
        path = bodies.ROOT / f"content/boxes/{who}.json"
        path.write_text(bodies.dumps(bodies.bake(who)), "utf-8", newline="\n")
        sys.exit(refused)
    import bake  # noqa: E402
    sys.exit(bake.main([who]) or refused)

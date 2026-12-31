"""Bakes the body that can be hit from a fighter's drawings: content/boxes/<fighter>.json, version 2 (update 14).

  python tools/art/boxes/bodies.py knight [chief huscarl monk shinobi medjay jaguar celtic_champion pirate ronin han_vanguard legionary immortal]     bake and write
  python tools/art/boxes/bodies.py knight --only idle run                  bake these again, keep the others
  python tools/art/boxes/bodies.py knight --fix                            only lay the hand corrections over the baked file
  python tools/art/boxes/bodies.py knight --sheet out.png [anim ...]       the capsules over the drawings, to be looked at

Head, trunk, arms and legs count; weapons, cloak, feather crown and loose cloth do not. A drawing is brought to the size it is
shown at (2 px a game px), what is not body is taken off by its colour (BODY) and everything thinner than a limb by an opening,
and the rest is covered with at most MOST capsules that lie inside it. Whole numbers in the file: [ax, ay, bx, by, r], half game
px from the feet, x ahead. A corner drawing's (the ledge) are from the stage's corner, with the manifest's own offset added.
STEADY animations get one set for all their drawings: the sim does not keep where in them he is. Bake again when a drawing changes
(tests/core/test_boxes.gd compares the timing). Hand corrections: tools/art/boxes/fix/<fighter>_body.json, {anim: {drawing: rows}}.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[3]
MOVES = {"knight": "longsword", "chief": "tomahawks", "huscarl": "dane_axe", "monk": "staff", "shinobi": "kusarigama", "medjay": "khopesh", "jaguar": "macuahuitl", "celtic_champion": "claymore", "pirate": "cutlass", "ronin": "katana", "han_vanguard": "ring_dao", "legionary": "pilum_scutum", "immortal": "sabre_shield", "impi": "iklwa"}
STEADY = {"idle": 0.5, "walk": 0.5, "run": 0.5, "jump": 0.6, "fall": 0.5, "fastfall": 0.5, "double_jump": 0.5}  # the share of the time a px is body
STATES = """dash turn turn_run turn_dash skid crouch jumpsquat land landing_lag special_land footstool_jump ledge_catch ledge_hang ledge_climb
 ledge_roll ledge_jump shield shield_stun shield_break dizzy_out knockdown down_wait getup getup_roll_f getup_roll_b roll_f roll_b spot_dodge
 air_dodge hit hurt_high hurt_low hurt_air hurt_spike hurt_heavy tumble grab grab_dash grab_pivot grab_pull grab_pummel grab_release throw_f
 throw_b throw_u throw_d thrown held held_hit stooled tread_fall parry taunt helpless teeter dizzy grab_hold""".split()
W, H, GX, GY = 360, 360, 170, 250  # the px a drawing is laid on
MOST, LEAST = 8, 45  # capsules a drawing, and the px a further one must add
OPEN = {"monk": 2.0, "huscarl": 2.5, "shinobi": 2.5, "medjay": 2.0}  # px: half as thick as the thinnest limb, thicker than half a weapon's shaft; 3 for the others
# where shield() cannot find the Medjay's shield: it is seen from its inner side, all wood (ftilt: it lies across his trunk).
# {anim: {drawing: [[x, y, x, y, half its width] down its middle]}}, px of the drawing from his feet
INSIDE = {"hurt_heavy": {0: [[33, -66, 16, -21, 9]], 1: [[31, -61, 9, -21, 9]]}, "hurt_air": {0: [[5, -84, 10, -36, 7]]}, "knockdown": {0: [[-26, -58, 16, -28, 8]]},
          "shield_break": {0: [[26, -99, 49, -54, 9]]}, "held_hit": {0: [[20, -80, 13, -28, 9]]}, "bair": {2: [[-21, -80, -21, -28, 9]]},
          "sun_burst": {4: [[25, -63, 13, -25, 9]], 5: [[22, -71, 9, -31, 9]]}, "ledge_climb": {1: [[-27, -99, -3, -99, 10]]}, "ledge_roll": {1: [[-27, -99, -3, -99, 10]]},
          "ftilt": {8: [[-9, -37, 10, -39, 9], [27, -36, 38, -38, 6]]}}
SIDE = 15  # px: the widest capsule's radius


def disk(r):
    n = math.ceil(r)
    y, x = np.mgrid[-n:n + 1, -n:n + 1]
    return x * x + y * y <= r * r + 0.5


def biggest(m, least=0):
    lab, n = ndimage.label(m, np.ones((3, 3)))
    if n == 0:
        return m
    size = ndimage.sum(m, lab, range(1, n + 1))
    return np.isin(lab, [k + 1 for k in range(n) if size[k] == size.max()])


def not_body(who, a):
    """The px of his cloak or crown, by colour."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 0
    if who == "chief":    # cream feathers, their red and black tips fall to the opening
        cream = on & (np.minimum(np.minimum(r, g), b) > 120) & (r - b < 95) & (r >= g)
        skin = ndimage.binary_opening(on & (r > g + 40) & (r > 110) & (b > 35), np.ones((2, 2)))
        cream = ndimage.binary_closing(cream, disk(3)) & ~ndimage.binary_dilation(skin, disk(1.5))
        cream = biggest(ndimage.binary_opening(cream, disk(3)))  # the crown; the beads on his chest are body
        return ndimage.binary_dilation(cream, disk(1)) & on
    if who == "huscarl":  # the cloak: olive in the light, flat grey in its folds, where his mail and leather are blue or rough
        light = np.maximum(np.maximum(r, g), b)
        olive = on & (abs(r - g) <= 7) & (r - b >= 4) & (light > 34) & (light < 80)
        mean = ndimage.uniform_filter(light.astype(float), 5)
        rough = np.sqrt(np.maximum(ndimage.uniform_filter(light.astype(float) ** 2, 5) - mean ** 2, 0))
        flat = on & (light > 24) & (light < 50) & (abs(r - g) <= 7) & (abs(r - b) <= 8) & (rough < 9)
        cloth = ndimage.binary_opening(ndimage.binary_closing(olive | flat, disk(1.5)), disk(2)) & on
        lab, n = ndimage.label(cloth, np.ones((3, 3)))
        size = np.bincount(lab.ravel(), minlength=n + 1)
        return cloth & (size >= 90)[lab]
    if who == "celtic_champion":  # his green cloak with its near black folds; the patches of green on his legs are small
        green = ndimage.binary_opening(on & (g - r >= 6) & (g - b >= -2), np.ones((2, 2)))
        return some(ndimage.binary_closing(green, disk(2)) & on, 120) | claymore(a)
    if who == "pirate":  # his coat's flying tails: under the shoulders, dark cloth well behind his trousers, shirt, leather and skin
        own = some(ndimage.binary_opening(on & (r - b > 16) & (r > 48), np.ones((2, 2))), 14)
        first = np.where(own.any(1), own.argmax(1), on.shape[1])
        back = ndimage.minimum_filter1d(first, 19)
        y, x = np.mgrid[:on.shape[0], :on.shape[1]]
        top = np.nonzero(on.any(1))[0].min()
        tail = on & (x < back[:, None] - 14) & (back[:, None] < on.shape[1]) & (y > top + 26)
        return ndimage.binary_opening(tail, disk(3.5))
    if who == "legionary":  # his cloak: red cloth well behind his steel and skin
        light = np.maximum(np.maximum(r, g), b)
        own = some(ndimage.binary_opening(on & (light > 70) & ((r - b < 24) | ((g > 85) & (r - g < 70))), np.ones((2, 2))), 20)
        first = np.where(own.any(1), own.argmax(1), on.shape[1])
        back = ndimage.minimum_filter1d(first, 15)
        x = np.mgrid[:on.shape[0], :on.shape[1]][1]
        return ndimage.binary_opening(on & (r - g > 14) & (x < back[:, None] - 5) & (back[:, None] < on.shape[1]), disk(3))
    if who == "immortal":  # his cloak, as dark as his trousers: cloth well behind his mail, plates, tunic and skin
        light = np.maximum(np.maximum(r, g), b)
        own = some(ndimage.binary_opening(on & (((b >= r) & (light > 58)) | ((r - g > 11) & (light > 48)) | ((g - r > 7) & (light > 40))), np.ones((2, 2))), 20)
        first = np.where(own.any(1), own.argmax(1), on.shape[1])
        back = ndimage.minimum_filter1d(first, 15)
        x = np.mgrid[:on.shape[0], :on.shape[1]][1]
        return ndimage.binary_opening(on & (x < back[:, None] - 5) & (back[:, None] < on.shape[1]), disk(3))
    return np.zeros(on.shape, bool)


def claymore(a):
    """The px of the Highlander's blade: the longest straight run of steel in the drawing, and nothing if it is shorter than a blade."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    light = np.maximum(np.maximum(r, g), b)
    steel = (a[..., 3] > 0) & (light > 80) & (b >= r - 6) & (light - np.minimum(np.minimum(r, g), b) < 95)
    at = np.argwhere(steel).astype(float)
    out = np.zeros(steel.shape, bool)
    best = (0, 0)
    pick = np.random.default_rng(1).integers(0, max(len(at), 1), (2500, 2))
    for i, j in pick:
        way = at[j] - at[i] if len(at) else np.zeros(2)
        far = np.hypot(*way)
        if not 14 < far < 60:
            continue
        way /= far
        off = at - at[i]
        near = np.abs(off @ np.array([-way[1], way[0]])) < 2.2
        rows, edge = np.histogram((off @ way)[near], np.arange(-62, 63, 2))
        run, end, long = 0, 0, 0
        for k, n in enumerate(rows > 2):
            run = run + 1 if n else 0
            if run > long:
                long, end = run, k
        full = (long, rows[end - long + 1:end + 1].sum())
        if full > best:
            best, line = full, (at[i], way, edge[end - long + 1], edge[end + 1])
    if best[0] < 18:  # 36 of its 53 px
        return out
    y, x = np.nonzero(a[..., 3] > 0)
    off = np.stack([y, x], 1) - line[0]
    on = (np.abs(off @ np.array([-line[1][1], line[1][0]])) < 4.2) & (off @ line[1] > line[2] - 1) & (off @ line[1] < line[3] + 6)
    out[y[on], x[on]] = True
    return out


def shield(a):
    """The Medjay's cowhide shield, of a drawing at its own size: what hangs together with the hide's cream patches inside the dark outlines,
    no farther than the rim lies from them. Seen from the inside it has no patches: INSIDE."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 0
    lab, n = ndimage.label(ndimage.binary_opening(on & (r > 170) & (g > 150) & (b > 115) & (r - b < 85), np.ones((3, 3))), np.ones((3, 3)))
    cream = (lab > 0) & (np.bincount(lab.ravel()) >= 22)[lab]
    if cream.sum() < 60:
        return np.zeros(on.shape, bool)
    lab, n = ndimage.label(on & (a[..., :3].max(-1) > 58))
    whole = np.isin(lab, np.setdiff1d(lab[cream], 0))
    whole = ndimage.binary_fill_holes(ndimage.binary_closing(np.pad(whole, 6), disk(3))[6:-6, 6:-6])
    y, x = np.nonzero(cream)
    turn = np.radians(np.arange(0, 360, 10))  # the patches' hull and 8 px round it
    yy, xx = np.mgrid[:on.shape[0], :on.shape[1]]
    near = np.ones(on.shape, bool)
    for c, s in zip(np.cos(turn), np.sin(turn)):
        near &= xx * c + yy * s <= (x * c + y * s).max() + 8
    return whole & near & on


def hull(m, more):
    """The px inside the straight outline round mask m, and `more` px round it."""
    y, x = np.nonzero(m)
    yy, xx = np.mgrid[:m.shape[0], :m.shape[1]]
    near = np.ones(m.shape, bool)
    for t in np.radians(np.arange(0, 360, 10)):
        near &= xx * np.cos(t) + yy * np.sin(t) <= (x * np.cos(t) + y * np.sin(t)).max() + more
    return near


def some(m, least):
    lab, n = ndimage.label(m, np.ones((3, 3)))
    size = np.bincount(lab.ravel(), minlength=n + 1)
    return (lab > 0) & (size >= least)[lab]


def jaguar(a):
    """What is not the Jaguar's body, of a drawing at its own size: the wooden shield (its planks' hull and rim), the club and the cape's
    dark lining, and of the spotted skin all but the hood and what lies over his trunk (inside the outline of skin, armour and belt)."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 0
    wood = on & (r > 58) & (r < 112) & (g - b >= 14) & (g * 100 > r * 54) & (b * 100 < r * 52)
    lab, n = ndimage.label(ndimage.binary_opening(ndimage.binary_closing(wood, disk(1.5)), disk(4)), np.ones((3, 3)))
    size = np.bincount(lab.ravel(), minlength=n + 1)[1:]
    off = np.zeros(on.shape, bool)
    if n and size.max() >= 150:
        big = lab == size.argmax() + 1
        cx, cy = middle(big)
        for k in range(1, n + 1):
            y, x = np.nonzero(lab == k)
            if len(x) >= 40 and np.hypot(x - cx, y - cy).max() < 62:
                big |= lab == k
        off = hull(big, 9)
    dark = on & (np.maximum(np.maximum(r, g), b) < 74)
    share = ndimage.uniform_filter(dark.astype(float), 9) / np.maximum(ndimage.uniform_filter(on.astype(float), 9), 0.01)
    off |= ndimage.binary_dilation(some(ndimage.binary_opening(on & (share > 0.66), disk(3)), 520), disk(2))  # his sandals are smaller
    black = on & (np.maximum(np.maximum(r, g), b) < 50)
    share = ndimage.uniform_filter(black.astype(float), 13) / np.maximum(ndimage.uniform_filter(on.astype(float), 13), 0.3)
    off |= ndimage.binary_dilation(some(ndimage.binary_opening(on & (share > 0.36), disk(3)), 260), disk(3))  # the club: black glass in it
    gold = on & (r > 120) & (r - b > 75) & (g * 100 > r * 56) & (g * 100 < r * 74)
    lab, n = ndimage.label(ndimage.binary_closing(gold, disk(4)) & on & ~off, np.ones((3, 3)))
    size = np.bincount(lab.ravel(), minlength=n + 1)
    fur = ndimage.binary_opening((lab > 0) & (size >= 250)[lab], disk(3))
    rest = some(ndimage.binary_opening(on & ~off & ~fur, disk(3.5)), 200)
    red = ndimage.binary_opening(on & (r > 105) & (g * 100 < r * 40) & (b * 100 < r * 45), np.ones((2, 2)))  # his painted face
    if rest.any():
        keep = hull(rest, 8)
        near = red & ndimage.binary_dilation(fur, disk(8)) & ndimage.binary_dilation(rest, disk(8))
        if near.sum() >= 12:
            hx, hy = middle(biggest(ndimage.binary_closing(near, disk(4))))
            yy, xx = np.mgrid[:on.shape[0], :on.shape[1]]
            keep |= np.hypot(xx - hx, yy - hy) < 36
        off |= fur & ~keep
    return off & on


def impi(a):
    """The Impi's shield and his plume, of a drawing at its own size: one flat dark brown, his skin's shadows are redder, with cream patches in it."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 0
    hide = on & (r > 38) & (r < 60) & (g > 25) & (g < 41) & (b > 12) & (b < 33)
    cream = on & (r > 150) & (g > 125) & (b > 85)
    flat = ndimage.uniform_filter((hide | cream).astype(float), 7) > 0.62
    flat = some(ndimage.binary_opening(ndimage.binary_closing(flat & on, disk(2)), disk(4)), 500)
    lab, n = ndimage.label(flat, np.ones((3, 3)))
    for k in range(1, n + 1):  # a fur band is all cream
        if (hide & (lab == k)).sum() < 0.3 * (lab == k).sum():
            flat &= lab != k
    plume = some(ndimage.binary_opening(on & (b >= r - 1) & (np.maximum(r, b) < 80), disk(2)), 100)  # black with a blue light
    return (ndimage.binary_dilation(flat, disk(5)) | ndimage.binary_dilation(plume, disk(3))) & on & ~((r > 95) & (r - b > 45))


class Art:
    def __init__(self, who):
        self.who, self.dir = who, ROOT / "art/frames" / who
        self.man = json.loads((self.dir / f"{who}.json").read_text("utf-8"))
        self.sheets = [Image.open(self.dir / s).convert("RGBA") for s in self.man["sheets"]]

    def cell(self, name, i, bare=False):
        s, x, y, w, h, left, top = self.man["anims"][name]["rects"][i]
        z = self.man["zoom"]
        a = np.array(self.sheets[s].crop((x, y, x + w, y + h)))
        a[a[..., 3] < 128] = 0
        if bare and self.who == "medjay":
            by_hand = INSIDE.get(name, {}).get(i, [])
            if not by_hand:
                a[ndimage.binary_dilation(shield(a))] = 0
            for x0, y0, x1, y1, r in by_hand:
                d = ImageDraw.Draw(img := Image.new("1", (w, h)))
                d.line([x0 / z - left, y0 / z - top, x1 / z - left, y1 / z - top], fill=1, width=round(2 * r / z))
                a[np.array(img)] = 0
        if bare and self.who == "jaguar":
            a[jaguar(a)] = 0
        if bare and self.who == "impi":
            a[impi(a)] = 0
        im = Image.fromarray(a).resize((max(1, round(w * z)), max(1, round(h * z))), Image.NEAREST)
        out = Image.new("RGBA", (W, H))
        out.paste(im, (round(GX + left * z), round(GY + top * z)))
        return np.array(out)

    def jarl(self, a, m):
        """His limbs back on the trunk, and the trunk where the cloak covers it: a band from his fair head to the rest."""
        r, g, b = (a[..., k].astype(int) for k in range(3))
        on = a[..., 3] > 0
        lab, n = ndimage.label(m, np.ones((3, 3)))
        core = biggest(m)
        near = ndimage.distance_transform_edt(~core) < 18
        for k in range(1, n + 1):
            p = lab == k
            if p.sum() >= 30 and (r - b)[p].mean() > 4 and ((p & near).any() or middle(p)[1] > GY - 32):  # leather and skin, not the axe; his legs
                core = core | p
        hair = ndimage.binary_opening(on & (r > 95) & (g > 75) & (r - b > 18), disk(2))
        head = biggest(hair) if hair.sum() >= 60 else hair
        if head.any() and ((head & core).sum() < head.sum() / 2 or core.sum() < 1100):
            d = ImageDraw.Draw(img := Image.new("1", (W, H)))
            d.line([*middle(head), *middle(core & ~head)], fill=1, width=21)
            core = core | (ndimage.binary_dilation(head, disk(2)) | np.array(img)) & on
        core = ndimage.binary_closing(core, disk(9)) & on
        return ndimage.binary_opening(core, disk(2.5))

    def body(self, name, i):
        a = self.cell(name, i, True)
        m = (a[..., 3] > 0) & ~not_body(self.who, a)
        line = self.man["anims"][name].get("blades")
        if line and line[i]:
            d = ImageDraw.Draw(img := Image.new("1", (W, H)))
            b = line[i]
            d.line([GX + b[0], GY + b[1], GX + b[2], GY + b[3]], fill=1, width=7)
            cut = m & ~np.array(img)
            m = cut if cut.sum() > 0.7 * m.sum() else m
        m = ndimage.binary_opening(m, disk(OPEN.get(self.who, 3.0)))
        if self.who == "huscarl":
            m = self.jarl(a, m)
        if self.who == "celtic_champion":  # the hood of the cloak parts his head from his trunk, its hem a leg
            return ndimage.binary_closing(some(m, 45), disk(8)) & (a[..., 3] > 0)
        core = biggest(m) if self.who not in ("jaguar", "pirate") else some(m, 45)  # an arm or a foot the club, the lining or a coat tail cuts off
        if self.who == "chief":  # a face or an arm the crown cuts off from the trunk: skin
            r, g, b = (a[..., k].astype(int) for k in range(3))
            lab, n = ndimage.label(m, np.ones((3, 3)))
            for k in range(1, n + 1):
                if (lab == k).sum() >= 30 and ((r > g + 40) & (r > 100))[lab == k].mean() > 0.2:
                    core = core | (lab == k)
        return core


def middle(m):
    y, x = np.nonzero(m)
    return float(x.mean()), float(y.mean())


def fit(m, thin=3.0):
    """Capsules inside mask m, the one that covers most of what is left first."""
    if m.sum() < 60:
        return []
    ys, xs = np.nonzero(m)
    y0, x0 = max(ys.min() - 4, 0), max(xs.min() - 4, 0)
    m = m[y0:ys.max() + 5, x0:xs.max() + 5]
    dt = ndimage.distance_transform_edt(m)
    ys, xs = np.nonzero(m)
    px = np.stack([xs, ys], 1).astype(np.float32)
    ridge = m & (dt >= ndimage.maximum_filter(dt, 3) - 0.35) & (dt >= thin)
    cand = np.argwhere(ridge)[:, ::-1].astype(np.float32)
    if len(cand) == 0:
        return []
    pts = [int(np.argmax(dt[ridge]))]     # far apart along the middle lines
    far = np.hypot(*(cand - cand[pts[0]]).T)
    while len(pts) < 56 and far.max() > 2.5:
        pts.append(int(far.argmax()))
        far = np.minimum(far, np.hypot(*(cand - cand[pts[-1]]).T))
    p = cand[pts]
    caps = []
    for i in range(len(p)):
        for j in range(i, len(p)):
            n = max(int(np.hypot(*(p[j] - p[i]))), 1)
            t = np.linspace(0, 1, n + 1)[:, None]
            q = np.rint(p[i] + (p[j] - p[i]) * t).astype(int)
            along = dt[q[:, 1], q[:, 0]]
            if along.min() < thin:
                continue
            for r in {round(min(along.min() + 0.5, SIDE)), round(min(np.percentile(along, 35) + 0.5, SIDE))}:
                caps.append((*p[i], *p[j], r))
    c = np.array(caps, np.float32)
    d = c[:, 2:4] - c[:, :2]
    ll = np.maximum((d * d).sum(1), 1e-6)
    cover = np.zeros((len(c), len(px)), bool)
    for k in range(0, len(c), 400):
        w = px[None] - c[k:k + 400, None, :2]
        t = np.clip((w * d[k:k + 400, None]).sum(2) / ll[k:k + 400, None], 0, 1)[..., None]
        cover[k:k + 400] = ((w - t * d[k:k + 400, None]) ** 2).sum(2) <= c[k:k + 400, None, 4] ** 2
    area = 2 * c[:, 4] * np.sqrt((d * d).sum(1)) + math.pi * c[:, 4] ** 2
    spill = np.maximum(area - cover.sum(1), 0)
    left = np.ones(len(px), bool)
    rows = []
    while len(rows) < MOST:
        gain = (cover & left).sum(1) - 1.2 * spill
        k = int(gain.argmax())
        if gain[k] < LEAST:
            break
        rows.append([int(c[k, 0]) + x0 - GX, int(c[k, 1]) + y0 - GY, int(c[k, 2]) + x0 - GX, int(c[k, 3]) + y0 - GY, int(c[k, 4])])
        left &= ~cover[k]
    return rows


def names(who, man):
    mv = json.loads((ROOT / f"content/moves/{MOVES[who]}.json").read_text("utf-8"))
    own = [n for part in (mv, mv.get("moves", {}), mv.get("specials", {})) for n, v in part.items() if isinstance(v, dict) and "kind" in v]
    want = set(STATES) | set(STEADY)
    for n in own:
        want |= {n} | {n + s for s in ("_charge", "_release", "_hold", "_hit", "_air", "_land", "_up", "_down", "_up_land", "_down_land", "_air_hold", "_fwd", "_bwd")}
    return [n for n in man["anims"] if n in want]


def trimmed(who, name, a, rows):
    """The Shaolin's robe tails and skirt are as thick as a limb, so they pass the opening: a capsule's end that lies on nothing but
    orange cloth behind him, with no skin at it, is drawn in to where he himself is. In the whirl nothing at his hips is wider than they are."""
    if who != "monk":
        return rows
    r, g, b = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 0
    cloth, skin = on & (r > 75) & (r > g + 20) & (b * 100 < r * 44), on & (r > 110) & (r > g + 25) & (b * 100 >= r * 44)
    y, x = np.mgrid[:H, :W]
    out = []
    for row in rows:
        ends = [np.array(row[:2], float), np.array(row[2:4], float)]
        n = float(row[4])
        if name == "nspecial" and -42 < (row[1] + row[3]) / 2 and abs(row[1] - row[3]) < 20:
            for e in ends:
                e[0] = min(max(e[0], n - 16), 16 - n)
        for k in (0, 1):
            while ends[k][0] < 0:
                far = (x - GX - ends[k][0]) ** 2 + (y - GY - ends[k][1]) ** 2
                c = far <= n * n
                if cloth[c].sum() < 0.5 * max(on[c].sum(), 1) or (skin & (far <= (n + 0.5) ** 2)).sum() >= 8:
                    break
                way = ends[1 - k] - ends[k]
                if math.hypot(*way) < 2:
                    ends = None
                    break
                ends[k] = ends[k] + way / math.hypot(*way) * 1.5
            if ends is None:
                break
        if ends is not None:
            out.append([*(int(round(v)) for e in ends for v in e), row[4]])
    return out or rows


def grounded(name, rows):
    """Standing, walking and running, his striding feet are body nowhere for half the time: one leg down to the ground, for the low blows.
    The Shaolin up on his staff in his emote: the staff under him."""
    low = max(rows, key=lambda r: max(r[1], r[3]) + r[4])
    if name in ("idle", "walk", "run") and max(low[1], low[3]) + low[4] < -2:
        x, y = max((low[1], low[0]), (low[3], low[2]))[::-1]
        rows = rows + [[int(x), int(y), int(x), -5, 5]]
    elif name == "taunt" and max(low[1], low[3]) + low[4] < -40:
        x, y = max((low[1], low[0]), (low[3], low[2]))[::-1]
        rows = rows + [[int(x), int(y), int(x), -3, 3]]
    return rows


def bake(who, only=()):
    art = Art(who)
    fixp = Path(__file__).parent / "fix" / f"{who}_body.json"
    fix = json.loads(fixp.read_text("utf-8")) if fixp.exists() else {}
    anims = {}
    for name in names(who, art.man):
        if only and name not in only:
            continue
        a = art.man["anims"][name]
        n, own = a["frames"], fix.get(name, {})
        masks = [art.body(name, i) for i in range(n)]
        if name in STEADY:
            time = np.diff(a["at"] + [a["len"]])
            share = sum(m * float(t) for m, t in zip(masks, time)) / sum(time)
            part = 0.34 if who == "jaguar" and "jump" in name else STEADY[name]  # his jumps are seven and nine poses
            m = ndimage.binary_opening(share >= part, disk(2))
            m = some(m, 110) if who in ("jaguar", "celtic_champion") else biggest(m)
            cells = [grounded(name, fit(m, OPEN.get(who, 3.0)))]
        else:
            cells = [trimmed(who, name, art.cell(name, i), fit(m, OPEN.get(who, 3.0))) for i, m in enumerate(masks)]
        if name == "taunt":
            cells = [grounded(name, c) for c in cells]
        cells = [own.get(str(i), c) for i, c in enumerate(cells)]
        for i, c in enumerate(cells):
            if not c:
                print(f"{who} {name} drawing {i}: no body")
        e = {"at": [0] if name in STEADY else [int(v) for v in a["at"]], "len": a["len"], "static": name in STEADY, "loop": bool(a.get("loop")), "cells": cells}
        if "corner" in a:
            e["corner"] = [math.floor(v + 0.5) for v in a["corner"][:2]] + [math.ceil(v) for v in a["corner"][2:]]
        anims[name] = e
    return {"version": 2, "fighter": who, "scale": 2, "anims": anims}


def dumps(side):
    def plain(v):  # numpy's own whole numbers
        return int(v)

    lines = ['{"version": 2, "fighter": "%s", "scale": 2,' % side["fighter"], ' "anims": {']
    todo = list(side["anims"].items())
    for k, (name, a) in enumerate(todo):
        head = json.dumps({x: v for x, v in a.items() if x != "cells"})[:-1]
        lines.append(f'  "{name}": {head}, "cells": [')
        lines += ["   " + json.dumps(c, separators=(",", ":"), default=plain) + ("," if i + 1 < len(a["cells"]) else "") for i, c in enumerate(a["cells"])]
        lines.append("  ]}" + ("," if k + 1 < len(todo) else ""))
    return "\n".join(lines + [" }", "}"]) + "\n"


def outline(d, row, col, z, ox, oy):
    x, y, x2, y2, r = (v * z for v in row)
    x, x2, y, y2 = x + ox, x2 + ox, y + oy, y2 + oy
    g = math.degrees(math.atan2(y2 - y, x2 - x))
    p, q = -math.sin(math.radians(g)) * r, math.cos(math.radians(g)) * r
    d.line([x + p, y + q, x2 + p, y2 + q], fill=col)
    d.line([x - p, y - q, x2 - p, y2 - q], fill=col)
    d.arc([x - r, y - r, x + r, y + r], g + 90, g + 270, fill=col)
    d.arc([x2 - r, y2 - r, x2 + r, y2 + r], g - 90, g + 90, fill=col)


def sheet(who, side, path, only, cols=13):
    art = Art(who)
    tiles, cw, ch = [], 140, 150
    for name, a in side["anims"].items():
        if only and name not in only:
            continue
        for i in range(art.man["anims"][name]["frames"]):
            t = Image.new("RGB", (W, H), (150, 165, 140))
            im = Image.fromarray(art.cell(name, i))
            t.paste(im, (0, 0), im)
            d = ImageDraw.Draw(t)
            for row in a["cells"][0 if a["static"] else i]:
                outline(d, row, (0, 255, 255), 1, GX, GY)
            t = t.crop((GX - 70, GY - 125, GX - 70 + cw, GY - 125 + ch))
            ImageDraw.Draw(t).text((2, 1), f"{name} {i}", fill=(0, 0, 0))
            tiles.append(t)
    out = Image.new("RGB", (cw * cols, ch * -(-len(tiles) // cols)))
    for k, t in enumerate(tiles):
        out.paste(t, (k % cols * cw, k // cols * ch))
    out.save(path)


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--sheet" in args:
        k = args.index("--sheet")
        sheet(args[0], json.loads((ROOT / f"content/boxes/{args[0]}.json").read_text("utf-8")), args[k + 1], args[k + 2:])
    elif "--fix" in args:
        path = ROOT / f"content/boxes/{args[0]}.json"
        side = json.loads(path.read_text("utf-8"))
        for name, own in json.loads((Path(__file__).parent / f"fix/{args[0]}_body.json").read_text("utf-8")).items():
            for i, rows in own.items():
                side["anims"][name]["cells"][int(i)] = rows
        path.write_text(dumps(side), "utf-8", newline="\n")
    elif "--only" in args:
        path = ROOT / f"content/boxes/{args[0]}.json"
        side = json.loads(path.read_text("utf-8"))
        side["anims"].update(bake(args[0], args[args.index("--only") + 1:])["anims"])
        path.write_text(dumps(side), "utf-8", newline="\n")
    else:
        for who in args:
            (ROOT / f"content/boxes/{who}.json").write_text(dumps(bake(who)), "utf-8", newline="\n")
            print("wrote", who)

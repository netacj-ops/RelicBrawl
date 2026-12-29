"""Bakes a fighter's boxes from his drawings: content/boxes/<fighter>.json (FEEL_SPEC_v2 2.2, 2.5; decisions 63, 64).

  python tools/art/boxes/bake.py ronin gladiator      bake and write the sidecars, print the fit table
  python tools/art/boxes/bake.py --check              re-bake in memory, print a diff against the committed files, exit 1 on any
  python tools/art/boxes/bake.py ronin --sheet out    also write one picture per anim with the boxes on the drawings

Per drawing (cell) of art/frames/<fighter>: the blade as a hilt-to-tip segment (found by the steel's colour, never typed),
the body you can hit as 3 or 4 capsules of fixed radius (legs, body, head, and a back leg when the legs are spread), and
the in-between blades from the drawing before. A person still sets each hitbox's thickness in the move file; nothing here
has a hit radius. Hand corrections live in tools/art/boxes/fix/<fighter>.json, keyed by anim and drawing id ("f07" =
drawing 7 of the strip today), and are baker input only: the game reads the sidecar and nothing else.

Units: whole art px from the feet anchor, x forward, y up negative (2 art px = 1 game px). Floats are fine here, offline;
every number is rounded once, ties away from zero. The committed sidecar is the truth: nothing re-bakes by itself.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "model3d"))
from strips import cell_box  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "content/boxes"
FIX = Path(__file__).parent / "fix"
STRIPS = Path(__file__).parent / "strips"             # the small drawings of a fighter the game shows finer ones of (atlas/fine.py): his boxes stay on these
VERSION, SCALE = 1, 2
PARTS = ["body", "legs", "head", "arm", "leg_back"]   # 0-2 as Fighter.hurtboxes(); 3 (decision 65) is never baked yet
RADII = [14, 12, 12, 8, 10]                            # art px, FEEL_SPEC_v2 2.2's; today is 14 (7 game px) for all three. One set for both fighters (per-fighter sizes are decision 66)
# The steel of each fighter's blade: (seed: brighter than, greyer than) finds the highlight, (grow) follows the line
# through the blade's shaded pixels. "long" is the weapon's drawn length in art px: a longer fit is cut back to it.
STEEL = {"ronin": {"seed": (150, 30), "grow": (105, 40), "long": 64},
         "gladiator": {"seed": (170, 14), "grow": (95, 50), "long": 30},
         "knight": {"grow": (45, 50), "long": 52}}   # plate all over: his blades are found by shape in the key drawings (tools/art/keys.py, the manifest's "blades")
STATIC = ("idle", "walk", "run", "dash", "turn", "skid", "jump", "fall", "land", "crouch")
PER_CELL = ("roll_f", "roll_b", "spot_dodge", "air_dodge", "hit", "getup", "getup_roll_f", "getup_roll_b",
            "double_jump")  # and every move. The double jump is a somersault: one steady set fit it worse than the fixed boxes
GROUP = 3            # consecutive drawings whose capsule ends all differ by less than this share one set (redraw wobble)
SWEEP_DEG, SWEEP_MAX = 20.0, 4
BELOW = 4            # art gate: nothing drawn more than this far under the feet row


def feet_row(man):
    """The cell row that is y = 0: the standing feet's lowest row. hitfit.py uses the same (anchor y - 1)."""
    return man["anchor"][1] - 1


def rnd(v):
    return int(math.floor(abs(v) + 0.5)) * (1 if v >= 0 else -1)


def load(fighter):
    d = ROOT / "art/frames" / fighter
    man = json.loads((d / f"{fighter}.json").read_text("utf-8"))
    if "sheets" in man:
        d = STRIPS / fighter
        for name, a in man["anims"].items():
            a["png"] = f"{name}.png"
    return man, d


def baked_anims(man):
    """name -> True when static. Every attack (it has "active"), the dodges, hit and getup follow the drawing."""
    out = {}
    for name, a in man["anims"].items():
        if name in STATIC:
            out[name] = True
        elif "active" in a or name in PER_CELL:
            out[name] = False
    return out


def blade_in(man, name, i, arr, key):
    """find_blade's answer for one drawing, or the manifest's own "blades" entry in the same form."""
    if "blades" not in man["anims"][name]:
        return find_blade(arr, key)
    b = man["anims"][name]["blades"][i]
    if b is None:
        return None
    ys, xs = np.mgrid[:arr.shape[0], :arr.shape[1]]
    ax, fy = man["anchor"][0], feet_row(man)
    near = seg_dist(xs - ax, ys - fy, b) <= 2.5
    return np.array([b[1] + fy, b[0] + ax], float), np.array([b[3] + fy, b[2] + ax], float), near & (arr[..., 3] > 0), True


def cells(man, d, name):
    a = man["anims"][name]
    strip = Image.open(d / a["png"]).convert("RGBA")
    return [np.array(strip.crop(cell_box(man, i))) for i in range(a["frames"])]


def is_active(a, i):
    """Is drawing i on screen on any frame a hitbox is out?"""
    t0 = a["at"][i]
    t1 = a["at"][i + 1] - 1 if i + 1 < a["frames"] else a["len"] - 1
    return any(t0 <= hi and t1 >= lo for lo, hi in a.get("active", []))


def art_hash(man, d, names):
    h = hashlib.sha1()
    for name in sorted(names):
        a = man["anims"][name]
        h.update(Image.open(d / a["png"]).convert("RGBA").tobytes())
        h.update(json.dumps({"cell": man["cell"], "anchor": man["anchor"], "at": a["at"], "len": a["len"]}, sort_keys=True).encode())
    return h.hexdigest()


def art_gate(arr, man):
    """Step 0: what makes a drawing unfit to fit boxes to. A list of plain reasons, empty when clean."""
    op = arr[..., 3] > 0
    bad = []
    if not op.any():
        return ["empty"]
    _, n = ndimage.label(op, structure=np.ones((3, 3)))
    if n > 1:
        bad.append(f"{n} separate pieces")
    if op[0].any() or op[-1].any() or op[:, 0].any() or op[:, -1].any():
        bad.append("touches the cell border")
    low = int(np.nonzero(op.any(1))[0].max()) - feet_row(man)
    if low > BELOW:
        bad.append(f"{low} px under the feet row")
    return bad


def _grey(arr, lum_over, range_under):
    rgb = arr[..., :3].astype(int)
    return (arr[..., 3] > 0) & (rgb.sum(-1) // 3 > lum_over) & (rgb.max(-1) - rgb.min(-1) <= range_under)


def find_blade(arr, key):
    """The drawn blade: (hilt (y, x), tip (y, x), its pixel mask, sure), or None. The longest thin straight run of
    highlight steel, grown along its own line through the shaded steel until the guard (2 px of anything else) stops it.
    `sure` is False when the drawing does not say which end is the hilt (the blade lies across his body)."""
    seed = _grey(arr, *key["seed"])
    grow = _grey(arr, *key["grow"]) | seed
    lab, n = ndimage.label(seed, structure=np.ones((3, 3)))
    cands = []
    for k in range(1, n + 1):
        p = np.argwhere(lab == k).astype(float)
        if len(p) < 2:
            continue
        c = p.mean(0)
        vt = np.linalg.svd(p - c, full_matrices=False)[2]
        along, across = np.ptp((p - c) @ vt[0]), np.ptp((p - c) @ vt[1])
        if across <= max(4.0, along * 0.25):             # 0.25: a katana's curve
            cands.append((along, c, vt[0]))
    g = np.argwhere(grow).astype(float)
    for _, c, d in sorted(cands, key=lambda t: -t[0]):
        for _ in range(2):                               # grow, then once more along the grown blade's own line
            nrm = np.array([-d[1], d[0]])
            al, pe = (g - c) @ d, (g - c) @ nrm
            near = np.abs(pe) <= 2.5 + 0.08 * np.abs(al)  # the line may curve away from the fit
            s = np.sort(al[near])
            lo = hi = 0.0
            for v in s[s >= 0]:
                if v - hi > 2.5:
                    break
                hi = v
            for v in s[s <= 0][::-1]:
                if lo - v > 2.5:
                    break
                lo = v
            sel = near & (al >= lo) & (al <= hi)
            q, aq = g[sel], al[sel]
            if len(q) < 3:
                break
            c = q.mean(0)
            d = np.linalg.svd(q - c, full_matrices=False)[2][0]
            if (q[aq.argmax()] - q[aq.argmin()]) @ d < 0:
                d = -d
        if len(q) < 3 or hi - lo < 7:
            continue
        e0, e1 = q[aq <= lo + 2].mean(0), q[aq >= hi - 2].mean(0)
        mask = np.zeros(arr.shape[:2], bool)
        mask[tuple(q.astype(int).T)] = True
        rest = np.argwhere((arr[..., 3] > 0) & ~ndimage.binary_dilation(mask, iterations=1)).astype(float)
        u = (e1 - e0) / max(np.hypot(*(e1 - e0)), 1e-6)
        sure = True
        if len(rest):                                    # past the hilt there is a guard and a hand; past the tip, air
            def past(e, way):
                t, w = (rest - e) @ way, (rest - e) @ np.array([-way[1], way[0]])
                return int(((t >= 2) & (t <= 7) & (np.abs(w) <= 2)).sum())
            n0, n1 = past(e0, -u), past(e1, u)
            sure = abs(n0 - n1) >= 4
            if n1 > n0:
                e0, e1, u = e1, e0, -u
        e1 = e1 + u                                      # the tip's dark outline pixel
        if np.hypot(*(e1 - e0)) > key["long"]:           # the fit ran on past the guard: keep the tip, cut the hilt end
            e0 = e1 - u * key["long"]
        return e0, e1, mask, sure
    return None


def hurt_mask(arr, blade):
    """What can be hit: the silhouette without the blade, its largest piece (a tip past the hand falls away)."""
    op = arr[..., 3] > 0
    if blade is not None:
        op = op & ~ndimage.binary_dilation(blade[2], iterations=2)
        op = ndimage.binary_opening(op, structure=np.ones((3, 3)))
    lab, n = ndimage.label(op, structure=np.ones((3, 3)))
    if n == 0:
        return op
    return lab == 1 + int(np.argmax(ndimage.sum(op, lab, range(1, n + 1))))


def fit_body(mask, man, split=True):
    """Band split: the body's long axis, cut at today's proportions (HURT_STAND's 14/40 and 26/40), one capsule per band
    through the middle of what is drawn at each cut. Spread legs get one capsule each. Rows [ax, ay, bx, by, part]."""
    ys, xs = np.nonzero(mask)
    if len(xs) < 20:
        return []
    p = np.stack([xs - man["anchor"][0], ys - feet_row(man)], 1).astype(float)
    c = p.mean(0)
    d = np.linalg.svd(p - c, full_matrices=False)[2][0]
    if abs(d[1]) >= abs(d[0]):
        d = d if d[1] < 0 else -d                       # upright: the head end is up
    else:
        d = d if d[0] < 0 else -d                       # lying: head behind, as HURT_LIE
    nrm = np.array([-d[1], d[0]])
    s, w = (p - c) @ d, (p - c) @ nrm
    s0, s1 = np.percentile(s, 1), np.percentile(s, 99)
    length, r = s1 - s0, RADII[0]
    knots = [s0, s0 + length * 14 / 40, s0 + length * 26 / 40, s1]

    def at(k, pick=None):
        near = np.abs(s - k) <= 3
        if pick is not None:
            near &= pick
        if not near.any():
            near = np.abs(s - k) <= 8
        return c + d * k + nrm * (np.median(w[near]) if near.any() else 0.0)

    def tip(pick, toward, r):
        """An end capsule's far point: the drawn tip of that limb, pulled back by the radius so the round end stops at it."""
        far = (p[pick] - toward) @ (p[pick].mean(0) - toward)
        t = p[pick][far >= np.percentile(far, 85)].mean(0)
        gap = np.hypot(*(t - toward))
        return toward if gap <= r else t + (toward - t) * (r / gap)

    hip, chest = at(knots[1]), at(knots[2])
    low, high = s <= s0 + length * 0.22, s >= s1 - length * 0.22
    rows = [[*hip, *chest, 0], [*tip(low, hip, RADII[1]), *hip, 1], [*chest, *tip(high, chest, RADII[2]), 2]]
    if split and low.sum() > 20 and np.ptp(w[low]) > 1.8 * r:
        mid = (w[low].min() + w[low].max()) / 2
        a, b = low & (w < mid), low & (w >= mid)
        if min(a.sum(), b.sum()) >= 0.15 * low.sum():
            front, back = (a, b) if p[a][:, 0].mean() >= p[b][:, 0].mean() else (b, a)
            rows[1] = [*tip(front, hip, RADII[1]), *hip, 1]
            rows.append([*tip(back, hip, RADII[4]), *hip, 4])
    idx = ndimage.distance_transform_edt(~mask, return_distances=False, return_indices=True)

    def on(x, y):                                        # an end in a gap (between the legs, under an arm) goes to the nearest drawn pixel
        cy, cx = min(max(rnd(y) + feet_row(man), 0), mask.shape[0] - 1), min(max(rnd(x) + man["anchor"][0], 0), mask.shape[1] - 1)
        return [int(idx[1][cy, cx]) - man["anchor"][0], int(idx[0][cy, cx]) - feet_row(man)]

    return [on(row[0], row[1]) + on(row[2], row[3]) + [row[4]] for row in rows]


def sweep_rows(prev, cur):
    """In-between blades from the drawing before: hilt, angle and length eased straight across, at most SWEEP_DEG a
    step and SWEEP_MAX of them. Returns (rows, the turn in degrees)."""
    a0, a1 = (math.atan2(b[3] - b[1], b[2] - b[0]) for b in (prev, cur))
    turn = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
    l0, l1 = (math.hypot(b[2] - b[0], b[3] - b[1]) for b in (prev, cur))
    n = min(max(math.ceil(abs(math.degrees(turn)) / SWEEP_DEG) - 1, 0), SWEEP_MAX)
    rows = []
    for k in range(1, n + 1):
        t = k / (n + 1)
        hx, hy = prev[0] + (cur[0] - prev[0]) * t, prev[1] + (cur[1] - prev[1]) * t
        ang, ln = a0 + turn * t, l0 + (l1 - l0) * t
        rows.append([rnd(hx), rnd(hy), rnd(hx + math.cos(ang) * ln), rnd(hy + math.sin(ang) * ln)])
    return rows, abs(math.degrees(turn))


def seg_dist(px, py, seg):
    """Distance of points from a segment [ax, ay, bx, by]."""
    ax, ay, bx, by = seg[:4]
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
    return np.hypot(px - ax - t * dx, py - ay - t * dy)


def bake(fighter, report=None):
    """The sidecar as a dict. `report` (a list) gets one line per thing a person should look at."""
    man, d = load(fighter)
    key = STEEL[fighter]
    fixp = FIX / f"{fighter}.json"
    fix = json.loads(fixp.read_text("utf-8")).get("anims", {}) if fixp.exists() else {}
    names = baked_anims(man)
    anims, table = {}, []
    say = report.append if report is not None else (lambda _s: None)
    for name, static in names.items():
        a = man["anims"][name]
        fx = fix.get(name, {})
        hurts, blades, stat = [], [], {"cover": [], "spill": [], "active": 0, "found": 0, "fixed": 0}
        for i, arr in enumerate(cells(man, d, name)):
            f = fx.get(f"f{i:02d}", {})
            gate = art_gate(arr, man)
            if gate and "gate" not in f:
                say(f"{fighter} {name} f{i:02d}: art gate: {', '.join(gate)}")
            b = blade_in(man, name, i, arr, key)     # every drawing: a sword held at rest is not body either
            mask = hurt_mask(arr, b)
            blade = [rnd(b[0][1] - man["anchor"][0]), rnd(b[0][0] - feet_row(man)),
                     rnd(b[1][1] - man["anchor"][0]), rnd(b[1][0] - feet_row(man))] if b and "active" in a else None
            if blade and not b[3] and blades and blades[-1]:   # which end is the hilt: as the drawing before has it
                p = blades[-1]
                if (blade[2] - blade[0]) * (p[2] - p[0]) + (blade[3] - blade[1]) * (p[3] - p[1]) < 0:
                    blade = blade[2:] + blade[:2]
            if "blade" in f:
                blade = f["blade"]
                stat["fixed"] += 1
            if is_active(a, i):
                stat["active"] += 1
                stat["found"] += blade is not None
                if blade is None:
                    say(f"{fighter} {name} f{i:02d}: ACTIVE drawing with no blade found: give it one in {fixp.name}")
            hurt = f.get("hurt") or fit_body(mask, man, split=not static)
            if not hurt:
                say(f"{fighter} {name} f{i:02d}: no body found")
            hurts.append(hurt)
            blades.append(blade)
            ys, xs = np.nonzero(mask)
            if hurt and len(xs):
                px, py = xs - man["anchor"][0], ys - feet_row(man)
                inside = np.zeros(len(xs), bool)
                for row in hurt:
                    inside |= seg_dist(px, py, row) <= RADII[row[4]]
                area = sum(2 * RADII[r[4]] * math.hypot(r[2] - r[0], r[3] - r[1]) for r in hurt) + math.pi * RADII[0] ** 2
                stat["cover"].append(inside.mean())
                stat["spill"].append(max(0.0, 1 - inside.sum() / area))   # rough: capsules overlap
        if static:                                       # one steady set: the median drawing
            full = [h for h in hurts if len(h) == 3]
            hurts = [[[rnd(float(np.median([h[k][j] for h in full]))) for j in range(4)] + [full[0][k][4]] for k in range(3)]]
            blades = [None]
        else:                                            # pose groups: wobble between redraws must not flicker
            i = 0
            while i < len(hurts):
                j = i + 1
                while j < len(hurts) and len(hurts[j]) == len(hurts[i]) and hurts[i] and "hurt" not in fx.get(f"f{j:02d}", {}) and \
                        max(abs(u - v) for ra, rb in zip(hurts[i], hurts[j]) for u, v in zip(ra[:4], rb[:4])) < GROUP:
                    j += 1
                if j - i > 1:
                    med = [[rnd(float(np.median([hurts[k][n][m] for k in range(i, j)]))) for m in range(4)] + [hurts[i][n][4]]
                           for n in range(len(hurts[i]))]
                    for k in range(i, j):
                        hurts[k] = med
                i = j
        out, jitter, turns = [], [], []
        for i, (hurt, blade) in enumerate(zip(hurts, blades)):
            sweep = []
            if not static and i > 0 and blade and blades[i - 1] and is_active(a, i) and is_active(a, i - 1):
                sweep, turn = sweep_rows(blades[i - 1], blade)
                turns.append(turn)
                if turn > SWEEP_DEG * (SWEEP_MAX + 1):
                    say(f"{fighter} {name} f{i:02d}: the blade turns {turn:.0f} degrees from the drawing before: {SWEEP_MAX} in-betweens leave gaps, the swing needs a drawing")
            if i > 0 and hurt and len(hurt) == len(hurts[i - 1]):
                jitter.append(max(abs(u - v) for ra, rb in zip(hurt, hurts[i - 1]) for u, v in zip(ra[:4], rb[:4])))
            xs = [v for r in hurt for v in (r[0] - RADII[r[4]], r[2] + RADII[r[4]], r[0] + RADII[r[4]], r[2] - RADII[r[4]])]
            ys = [v for r in hurt for v in (r[1] - RADII[r[4]], r[3] + RADII[r[4]], r[1] + RADII[r[4]], r[3] - RADII[r[4]])]
            out.append({"hurt": hurt, "box": [min(xs), min(ys), max(xs), max(ys)] if hurt else [0, 0, 0, 0], "blade": blade, "sweep": sweep})
        anims[name] = {"at": [0] if static else a["at"], "len": a["len"], "static": static, "cells": out}
        lens = [math.hypot(b[2] - b[0], b[3] - b[1]) for b in blades if b]
        table.append((name, "static" if static else len(out), np.mean(stat["cover"]) if stat["cover"] else 0, np.mean(stat["spill"]) if stat["spill"] else 0,
                      f"{stat['found']}/{stat['active']}" + (f" ({stat['fixed']} by hand)" if stat["fixed"] else ""),
                      f"{min(lens):.0f}-{max(lens):.0f}" if lens else "-", max(jitter) if jitter else 0, max(turns) if turns else 0))
    side = {"version": VERSION, "fighter": fighter, "scale": SCALE, "art_hash": art_hash(man, d, names),
            "parts": PARTS, "radii": RADII, "anims": anims}
    return side, table


def dumps(side):
    """One drawing per line, LF only, so a re-bake diffs by drawing and line endings cannot change the bytes."""
    head = {k: v for k, v in side.items() if k != "anims"}
    lines = ["{" + json.dumps(head)[1:-1] + ",", ' "anims": {']
    names = list(side["anims"])
    for n, name in enumerate(names):
        a = side["anims"][name]
        lines.append(f'  "{name}": {{"at": {json.dumps(a["at"])}, "len": {a["len"]}, "static": {json.dumps(a["static"])}, "cells": [')
        lines += ["   " + json.dumps(c) + ("," if i + 1 < len(a["cells"]) else "") for i, c in enumerate(a["cells"])]
        lines.append("  ]}" + ("," if n + 1 < len(names) else ""))
    return "\n".join(lines + [" }", "}"]) + "\n"


PART_RGB = [(60, 220, 90), (60, 160, 255), (255, 220, 60), (255, 140, 40), (190, 110, 255)]


def sheet(fighter, side, folder):
    """One picture per anim, 3x: the hurt capsules by part, the blade (red, hilt ringed) and the in-betweens (orange)."""
    man, d = load(fighter)
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    z, (cw, ch), ax, fy = 3, man["cell"], man["anchor"][0], feet_row(man)
    for name, a in side["anims"].items():
        arts = cells(man, d, name)
        cols = min(len(arts), 4)
        im = Image.new("RGB", (cw * z * cols, ch * z * -(-len(arts) // cols)), (86, 110, 92))
        dr = ImageDraw.Draw(im)
        for i, arr in enumerate(arts):
            ox, oy = cw * z * (i % cols), ch * z * (i // cols)
            c = Image.fromarray(arr).resize((cw * z, ch * z), Image.NEAREST)
            im.paste(c, (ox, oy), c)
            cell = a["cells"][0 if a["static"] else i]
            P = lambda x, y: (ox + (x + ax) * z + z // 2, oy + (y + fy) * z + z // 2)  # noqa: E731
            for row in cell["hurt"]:
                r, col = RADII[row[4]] * z, PART_RGB[row[4]]
                (x0, y0), (x1, y1) = P(row[0], row[1]), P(row[2], row[3])
                ang = math.atan2(y1 - y0, x1 - x0) + math.pi / 2
                ox2, oy2 = math.cos(ang) * r, math.sin(ang) * r
                dr.line((x0 + ox2, y0 + oy2, x1 + ox2, y1 + oy2), fill=col)
                dr.line((x0 - ox2, y0 - oy2, x1 - ox2, y1 - oy2), fill=col)
                for x, y in ((x0, y0), (x1, y1)):
                    dr.ellipse((x - r, y - r, x + r, y + r), outline=col)
            for s in cell["sweep"]:
                dr.line((*P(s[0], s[1]), *P(s[2], s[3])), fill=(255, 150, 30), width=2)
            if cell["blade"]:
                b = cell["blade"]
                dr.line((*P(b[0], b[1]), *P(b[2], b[3])), fill=(255, 30, 30), width=2)
                hx, hy = P(b[0], b[1])
                dr.ellipse((hx - 4, hy - 4, hx + 4, hy + 4), outline=(0, 255, 255))
            dr.text((ox + 4, oy + 4), f"{name} f{i:02d}" + (" ACTIVE" if is_active(man["anims"][name], i) else ""), fill=(255, 255, 255))
        im.save(folder / f"{fighter}_{name}.png")


def print_table(fighter, table):
    print(f"\n{fighter}: fit table (cover = share of the body inside the capsules; spill = share of capsule area off the body, rough;\n"
          "blade = active drawings with a blade; jitter = largest capsule-end move between drawings; turn = largest blade turn between active drawings)")
    print(f"{'anim':<14}{'cells':>7}{'cover':>7}{'spill':>7}  {'blade':<18}{'len px':>8}{'jitter':>7}{'turn':>6}")
    for name, n, cover, spill, blade, lens, jit, turn in table:
        print(f"{name:<14}{n!s:>7}{cover:>7.0%}{spill:>7.0%}  {blade:<18}{lens:>8}{jit:>7}{turn:>6.0f}")


def main(argv):
    check = "--check" in argv
    folder = argv[argv.index("--sheet") + 1] if "--sheet" in argv else None
    who = [a for a in argv if not a.startswith("--") and a != folder] or sorted(p.stem for p in OUT.glob("*.json") if json.loads(p.read_text("utf-8"))["version"] == VERSION and (ROOT / "art/frames" / p.stem).exists())  # the others: bodies.py
    bad = 0
    for fighter in who:
        report = []
        side, table = bake(fighter, report)
        text = dumps(side)
        path = OUT / f"{fighter}.json"
        if check:
            old = path.read_bytes().decode("utf-8").replace("\r\n", "\n") if path.exists() else ""   # a checkout may turn LF into CRLF
            if old != text:
                bad += 1
                a, b = old.split("\n"), text.split("\n")
                diff = [k for k in range(max(len(a), len(b))) if (a[k] if k < len(a) else None) != (b[k] if k < len(b) else None)]
                print(f"{fighter}: the committed sidecar differs from a fresh bake on {len(diff)} lines (first: line {diff[0] + 1})")
                for k in diff[:6]:
                    print(f"  - {a[k][:150] if k < len(a) else ''}\n  + {b[k][:150] if k < len(b) else ''}")
            else:
                print(f"{fighter}: the committed sidecar is a fresh bake")
            continue
        OUT.mkdir(parents=True, exist_ok=True)
        path.write_bytes(text.encode("utf-8"))
        print_table(fighter, table)
        print("\n".join(report))
        if folder:
            sheet(fighter, side, folder)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

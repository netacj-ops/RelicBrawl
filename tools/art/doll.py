"""Shared paper-doll maths for the art tools: rig, item manifests, forward kinematics, animation sampling,
drawing with weapon trails, and the animation checks. view/doll.gd and view/doll_anim.gd do the same maths
in Godot, and tests/view/test_doll_anim.gd checks that both sample the same poses (PLAN §2.2).

Animation files: art/anims/<library>/*.json, each {"anims": {name: anim}}. An anim is
  {"len": frames, "loop": bool, "air": bool, "active": [[a, b], ...], "trail": [[a, b], ...],
   "charge": frame, "two_hand": bool, "keys": [{"f": 0, "ease": "out", "pose": {joint: deg},
   "root": [x, y], "shake": 1, "hide": ["main"]}, ...]}
Angles are degrees clockwise from the rest pose (the style key's stance). A joint a key leaves out is at
rest in that key. "root" moves the whole body (px, y down). Keys run from frame 0; between two keys the
first key's "ease" shapes the motion; "shake" jitters the body 1 px (smash charge); "hide" hides item
slots until the next key (a thrown spear). With "two_hand" the near arm is not keyed: it is solved every
frame so the near hand holds the weapon's second grip (two_hand()); "elbow": -1 bends that elbow the other way.

Feet (foot_f, foot_b) are bones at the ankles whose rig entry says "turn": "pelvis": a foot takes its place from
its shin and its turn from the pelvis, so with the pelvis upright it lies level on the ground whatever the knee
does, and in a roll it turns with the body. A key's foot angle is the pitch from there (+ = toe down, heel up).
A part with "shade" in its manifest is drawn darker (the far leg).
"""
import json, math, pathlib
from functools import lru_cache
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "art"
JOINTS = ["pelvis", "torso", "head", "uarm_b", "farm_b", "uarm_f", "farm_f", "thigh_b", "shin_b", "thigh_f", "shin_f", "foot_b", "foot_f", "main", "off"]
Z_PER_BONE = 8
EASES = ("linear", "in", "out", "inout", "snap", "in3", "hold")


def ease(kind, u):
    if kind == "in":
        return u * u
    if kind == "out":
        return 1 - (1 - u) ** 2
    if kind == "inout":
        return u * u * (3 - 2 * u)
    if kind == "snap":
        return 1 - (1 - u) ** 4
    if kind == "in3":
        return u ** 3
    if kind == "hold":
        return 0.0
    return u


@lru_cache(None)
def rig():
    return json.loads((ART / "rig.json").read_text(encoding="utf-8"))


@lru_cache(None)
def manifest(item):
    return json.loads((ART / "parts" / item / f"{item}.json").read_text(encoding="utf-8"))


@lru_cache(None)
def warriors():
    return json.loads((ART / "warriors.json").read_text(encoding="utf-8"))["warriors"]


def library(lib):
    """All anims of a library, merged from its files (a later file must not reuse a name)."""
    out = {}
    for f in sorted((ART / "anims" / lib).glob("*.json")):
        for name, a in json.loads(f.read_text(encoding="utf-8"))["anims"].items():
            assert name not in out, f"{lib}/{name} is defined twice"
            out[name] = a
    return out


def sample(anim, t):
    """(pose, root, hidden slots) at frame t, which may be fractional."""
    keys, n = anim["keys"], anim["len"]
    t = t % n if anim.get("loop") else min(max(t, 0.0), n - 1)
    i = max(k for k in range(len(keys)) if keys[k]["f"] <= t)
    k0 = keys[i]
    if i + 1 < len(keys):
        k1, f1 = keys[i + 1], keys[i + 1]["f"]
    elif anim.get("loop"):
        k1, f1 = keys[0], n
    else:
        k1, f1 = k0, k0["f"]
    u = 0.0 if f1 == k0["f"] else (t - k0["f"]) / (f1 - k0["f"])
    e = ease(k0.get("ease", "linear"), u)
    p0, p1 = k0.get("pose", {}), k1.get("pose", {})
    pose = {j: p0.get(j, 0.0) + (p1.get(j, 0.0) - p0.get(j, 0.0)) * e for j in set(p0) | set(p1)}
    r0, r1 = k0.get("root", [0, 0]), k1.get("root", [0, 0])
    root = [r0[0] + (r1[0] - r0[0]) * e, r0[1] + (r1[1] - r0[1]) * e]
    if k0.get("shake"):
        root[0] += 1 if (int(math.floor(t)) // 2) % 2 == 0 else -1
    return pose, root, set(k0.get("hide", []))


def fk(pose, root=(0, 0)):
    """World position (y down, origin = ground under the pelvis) and angle of every bone and hand."""
    r = rig()
    nodes = dict(r["bones"])
    nodes.update({h: {"parent": d["bone"], "offset": d["offset"]} for h, d in r["hands"].items()})
    pos, ang = {}, {}
    while len(pos) < len(nodes):
        for b, d in nodes.items():
            par = d["parent"]
            if b in pos or (par is not None and par not in pos):
                continue
            ox, oy = d["offset"]
            if par is None:
                pos[b], a0 = (ox + root[0], oy + root[1]), 0.0
            else:
                t = math.radians(ang[par]); px, py = pos[par]
                pos[b], a0 = (px + ox * math.cos(t) - oy * math.sin(t), py + ox * math.sin(t) + oy * math.cos(t)), ang[par]
            ang[b] = (ang[d["turn"]] if d.get("turn") else a0) + pose.get(b, 0.0)  # a foot turns with the pelvis, not its shin
    return pos, ang


def part_joint(part, p):
    return p.get("bone", part)


def draws(items, hidden=()):
    """(z, manifest, part, entry) for every visible part of a loadout, back to front."""
    r = rig()
    helmet = any(m["slot"] == "helmet" and m.get("hides_hair", True) for m in items)
    out = []
    for m in items:
        if m["slot"] in hidden or (m["slot"] == "hair" and helmet):
            continue
        for part, p in m["parts"].items():
            j = part_joint(part, p)
            zb = (r["bones"].get(j) or r["hands"][j])["z"]
            out.append((zb * Z_PER_BONE + r["layers"][m["slot"]], m, part, p))
    return sorted(out, key=lambda d: d[0])


@lru_cache(4096)
def _part_image(item, png, shade=1.0):
    img = Image.open(ART / "parts" / item / png).convert("RGBA")
    if shade != 1.0:  # view/doll.gd: the same Color as the sprite's modulate
        r, g, b, a = img.split()
        img = Image.merge("RGBA", (r.point(lambda v: v * shade), g.point(lambda v: v * shade), b.point(lambda v: min(255, v * shade * SHADE_BLUE)), a))
    return img


SHADE_BLUE = 1.12  # a shaded part keeps a little more of its blue: shadow, not dirt


def weapon_segment(items, pose, root):
    """World points (base, tip) of the main weapon's trail edge, or None."""
    m = next((m for m in items if m["slot"] == "main"), None)
    if not m:
        return None
    p = m["parts"]["main"]
    if "tip" not in p:
        return None
    pos, ang = fk(pose, root)
    a = math.radians(ang["main"] + p.get("rot", 0.0))
    dx, dy = p["tip"][0] + 0.5 - p["pivot"][0], p["tip"][1] + 0.5 - p["pivot"][1]
    f0, f1 = p.get("trail", [0.3, 1.0])
    jx, jy = pos["main"]
    pt = lambda f: (jx + f * (dx * math.cos(a) - dy * math.sin(a)), jy + f * (dx * math.sin(a) + dy * math.cos(a)))
    return pt(f0), pt(f1)


TRAIL_COLOURS = [(255, 255, 255, 235), (214, 226, 245, 190), (170, 188, 222, 130)]  # by age in frames


def trail_polys(items, anim, t):
    """Quads of the weapon trail at frame t: the swing over the last 3 frames, inside a trail window (+2 frames of fade)."""
    wins = anim.get("trail", anim.get("active", []))
    out = []
    for a, b in wins:
        if not a <= t <= b + 2:
            continue
        lo = max(a - 1, t - 3)
        steps, prev = [], None
        s = min(t, b)
        while s >= lo - 1e-6:
            pose, root, hidden = sample(anim, s)
            if "main" not in hidden:
                seg = weapon_segment(items, pose, root)
                if seg:
                    steps.append((t - s, seg))
            s -= 0.25
        for (age0, s0), (_, s1) in zip(steps, steps[1:]):
            c = TRAIL_COLOURS[min(int(age0), 2)]
            out.append(([s0[0], s0[1], s1[1], s1[0]], c))
    return out


def compose(items, pose, root=(0, 0), hidden=(), size=(260, 190), origin=(130, 160), trail=(), shade=True):
    """Draw a loadout. origin = where the ground under the pelvis lands in the image."""
    scene = Image.new("RGBA", size)
    pos, ang = fk(pose, root)
    tz = None
    for z, m, part, p in draws(items, hidden):
        if trail and tz is None and m["slot"] == "main":  # the trail goes just under the weapon
            _draw_trail(scene, trail, origin); tz = z
        img = _part_image(m["item"], p["png"], p.get("shade", 1.0) if shade else 1.0)
        c = 2 * max(img.size) + 2
        pad = Image.new("RGBA", (2 * c, 2 * c))
        pad.paste(img, (c - p["pivot"][0], c - p["pivot"][1]))
        j = part_joint(part, p)
        pad = pad.rotate(-(ang[j] + p.get("rot", 0.0)), resample=Image.NEAREST, center=(c, c))  # Godot turns a Sprite2D about its origin
        wx, wy = pos[j]
        scene.alpha_composite(pad, (origin[0] + round(wx) - c, origin[1] + round(wy) - c))
    if trail and tz is None:
        _draw_trail(scene, trail, origin)
    return scene


def _draw_trail(scene, trail, origin):
    layer = Image.new("RGBA", scene.size)
    d = ImageDraw.Draw(layer)
    for quad, c in reversed(trail):  # oldest first, newest on top
        d.polygon([(origin[0] + x, origin[1] + y) for x, y in quad], fill=c)
    scene.alpha_composite(layer)


def loadout(warrior, kind="full"):
    w = warriors()[warrior]
    names = w["full"] if kind == "full" else [w["bare"]] + [w[s] for s in ("hair",) if w.get(s)] + \
        [w["armour"][s] for s in ("legs", "body", "helmet") if w.get("armour", {}).get(s)] + [w[s] for s in ("main", "off") if w.get(s)]
    return [manifest(n) for n in names]


def grip2_world(items, pose, root=(0, 0)):
    """World point of the main weapon's second grip (the near hand's place on a two-handed weapon), or None."""
    m = next((m for m in items if m["slot"] == "main"), None)
    if not m:
        return None
    p = m["parts"]["main"]
    pos, ang = fk(pose, root)
    a = math.radians(ang["main"] + p.get("rot", 0.0))
    if "grip2" in p:
        dx, dy = p["grip2"][0] + 0.5 - p["pivot"][0], p["grip2"][1] + 0.5 - p["pivot"][1]
    elif "tip" in p:  # no second grip given: 5 px from the grip, away from the tip
        tx, ty = p["tip"][0] + 0.5 - p["pivot"][0], p["tip"][1] + 0.5 - p["pivot"][1]
        n = math.hypot(tx, ty) or 1.0
        dx, dy = -5 * tx / n, -5 * ty / n
    else:
        return None
    jx, jy = pos["main"]
    return jx + dx * math.cos(a) - dy * math.sin(a), jy + dx * math.sin(a) + dy * math.cos(a)


def ik2(top, target, v1, v2, bend=1):
    """Two-bone limb: the world turn (degrees from rest) of each bone so the limb's end reaches target, and by
    how many px it misses when the target is out of reach (the limb then points straight at it). v1, v2 = the
    rest offsets joint to joint. bend = 1 puts the middle joint on the clockwise side of the top-to-target line
    (an elbow hangs down when the arm reaches forward), -1 on the other side (a knee points forward)."""
    l1, l2 = math.hypot(*v1), math.hypot(*v2)
    dist = math.hypot(target[0] - top[0], target[1] - top[1])
    base = math.atan2(target[1] - top[1], target[0] - top[0])
    d = min(max(dist, abs(l1 - l2) + 1e-6), l1 + l2 - 1e-6)
    a1 = base + bend * math.acos(max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))))
    ex, ey = top[0] + l1 * math.cos(a1), top[1] + l1 * math.sin(a1)
    a2 = math.atan2(top[1] + d * math.sin(base) - ey, top[0] + d * math.cos(base) - ex)
    return math.degrees(a1 - math.atan2(v1[1], v1[0])), math.degrees(a2 - math.atan2(v2[1], v2[0])), abs(dist - d)


def two_hand(items, pose, root=(0, 0), elbow=1):
    """The pose with the near arm (uarm_f, farm_f) solved so the near hand holds the weapon's second grip.
    view/doll_anim.gd does the same maths."""
    target = grip2_world(items, pose, root)
    if target is None:
        return pose
    r = rig()
    pos, ang = fk(pose, root)
    w1, w2, _ = ik2(pos["uarm_f"], target, r["bones"]["farm_f"]["offset"], r["hands"]["off"]["offset"], elbow)
    out = dict(pose)
    out["uarm_f"], out["farm_f"] = w1 - ang["torso"], w2 - w1
    return out


def rest_weapon_angle(items):
    m = next((m for m in items if m["slot"] == "main"), None)
    p = m["parts"]["main"] if m else {}
    if "tip" not in p:
        return 0.0
    return math.degrees(math.atan2(p["tip"][1] - p["pivot"][1], p["tip"][0] - p["pivot"][0])) + p.get("rot", 0.0)


def ankle_for(foot, target):
    """(ankle point, pitch) for a foot target (x, y[, pitch]). x, y = the ground point under the ankle of a flat
    foot (y = 0: standing as at rest; negative: lifted). pitch turns the foot from flat: above 0 it rolls onto its
    toe (heel up: toe-off), below 0 onto its heel (toe up: heel strike); the toe or the heel stays where it was."""
    x, y = target[0], target[1] + fk({})[0][foot][1]
    p = target[2] if len(target) > 2 else 0.0
    if p:
        cx, cy = rig()["sole"][foot]["toe" if p > 0 else "heel"]
        t = math.radians(p)
        x, y = x + cx - (cx * math.cos(t) - cy * math.sin(t)), y + cy - (cx * math.sin(t) + cy * math.cos(t))
    return (x, y), p


def solve(items, pose, root=(0, 0), hand=None, blade=None, off_hand=None, foot_f=None, foot_b=None, elbow_b=1, elbow_f=1, near=None, shield=None):
    """An authoring helper: start from pose (torso, pelvis, head ... as given) and work out the limb angles that
    put the weapon hand and the near hand at world points (x forward, y down, origin = the ground under the
    pelvis at rest), the feet on foot targets (ankle_for(): x, y of the ground under the ankle, and a pitch; the
    foot comes out flat on the ground, or pitched, whatever the pelvis does) and the weapon at a world angle (blade: 0 = pointing forward, -90 = up, 90 = down,
    180 = back; shield: the off-hand item's world turn from how it is held at rest, 0 = upright as at rest). near = an earlier pose: each solved angle takes the full turn closest to it, so the move between
    the two keys goes the short way. Returns (pose, {limb: px out of reach})."""
    r = rig()
    out, miss = dict(pose), {}

    def limb(top, mid, v2, parent, target, bend, key):
        pos, ang = fk(out, root)
        w1, w2, m = ik2(pos[top], target, r["bones"][mid]["offset"], v2, bend)
        out[top], out[mid] = w1 - ang[parent], w2 - w1
        if m > 0.5:
            miss[key] = round(m, 1)

    for side, target in (("f", foot_f), ("b", foot_b)):
        if target:
            foot = f"foot_{side}"
            ankle, pitch = ankle_for(foot, target)
            limb(f"thigh_{side}", f"shin_{side}", r["bones"][foot]["offset"], "pelvis", ankle, -1, foot)
            out[foot] = pitch - fk(out, root)[1][r["bones"][foot]["turn"]]
    if hand:
        limb("uarm_b", "farm_b", r["hands"]["main"]["offset"], "torso", hand, elbow_b, "hand")
    if blade is not None:
        out["main"] = blade - rest_weapon_angle(items) - fk(out, root)[1]["farm_b"]
    if off_hand:
        limb("uarm_f", "farm_f", r["hands"]["off"]["offset"], "torso", off_hand, elbow_f, "off_hand")
    if shield is not None:
        out["off"] = shield - fk(out, root)[1]["farm_f"]
    for j in out:
        v = (out[j] + 180) % 360 - 180
        if near is not None:
            v += 360 * round((near.get(j, 0.0) - v) / 360)
        out[j] = round(v, 1)
    return out, miss


def pose_at(items, anim, t):
    """sample(), plus the two-hand grip when the anim asks for it. Use this to draw."""
    pose, root, hidden = sample(anim, t)
    if anim.get("two_hand"):
        pose = two_hand(items, pose, root, anim.get("elbow", 1))
    return pose, root, hidden


def frame(items, anim, t, **kw):
    pose, root, hidden = pose_at(items, anim, t)
    return compose(items, pose, root, hidden, trail=trail_polys(items, anim, t), **kw)


# Poses that pull every joint far from rest, to show gaps, holes and stray pixels in a cut.
STRESS = {
    "rest": ({}, (0, 0)),
    "windup": ({"torso": 4, "head": -4, "uarm_b": 150, "farm_b": -25, "main": -20, "uarm_f": -15, "farm_f": -10, "off": 21,
                "thigh_f": -6, "shin_f": 4, "thigh_b": 6, "shin_b": -2}, (0, 0)),
    "thrust": ({"torso": 10, "head": -10, "uarm_b": -132, "farm_b": 32, "main": 69, "uarm_f": 15, "farm_f": -5, "off": -20,
                "thigh_f": -22, "shin_f": 14, "thigh_b": 20, "shin_b": 4}, (0, 0)),
    "arms_up": ({"torso": -6, "head": -8, "uarm_b": -160, "farm_b": -25, "main": -40, "uarm_f": -150, "farm_f": -40, "off": 30}, (0, 0)),
    "kick": ({"torso": -12, "head": 6, "uarm_b": 30, "uarm_f": 25, "farm_f": -30, "thigh_f": -80, "shin_f": 10, "thigh_b": 12, "shin_b": 15}, (0, 0)),
    "crouch": ({"torso": 18, "head": -14, "uarm_b": -20, "farm_b": -30, "uarm_f": -20, "farm_f": -45,
                "thigh_f": -60, "shin_f": 85, "thigh_b": -35, "shin_b": 75}, (0, 10)),
    "spin": ({"pelvis": 180, "main": 90}, (0, -22)),
}


def stress_sheet(rows, scale=3, size=(150, 140), origin=(75, 120)):
    """rows: [(title, items)]. One row per loadout, one column per stress pose, on a checker so holes show."""
    from PIL import ImageDraw as D
    cw, ch = size[0] * scale, size[1] * scale
    sheet = Image.new("RGBA", (len(STRESS) * cw, len(rows) * (ch + 16)), (120, 120, 128, 255))
    d = D.Draw(sheet)
    for r, (title, items) in enumerate(rows):
        for c, (name, (pose, root)) in enumerate(STRESS.items()):
            bg = Image.new("RGBA", size, (176, 176, 186, 255))
            bd = D.Draw(bg)
            for y in range(0, size[1], 8):
                for x in range((y // 8) % 2 * 8, size[0], 16):
                    bd.rectangle([x, y, x + 7, y + 7], fill=(160, 160, 170, 255))
            bd.line([(0, origin[1]), (size[0], origin[1])], fill=(90, 90, 100, 255))
            bg.alpha_composite(compose(items, pose, root, size=size, origin=origin))
            sheet.alpha_composite(bg.resize((cw, ch), Image.NEAREST), (c * cw, r * (ch + 16) + 16))
            d.text((c * cw + 4, r * (ch + 16) + 2), f"{title}: {name}", fill=(255, 255, 255))
    return sheet


# Leg poses for art/previews/rig/stress.png (tools/art/legs.py): knees and ankles far from rest.
LEG_STRESS = {
    "rest": ({}, (0, 0)),
    "kick": STRESS["kick"],
    "crouch": STRESS["crouch"],
    "stride": ({"torso": 12, "thigh_f": -55, "shin_f": 40, "foot_f": -15, "thigh_b": 50, "shin_b": 35, "foot_b": 55}, (0, 2)),
    "knee_up": ({"thigh_f": -95, "shin_f": 100, "foot_f": 25, "thigh_b": 10}, (0, 0)),
    "back_kick": ({"torso": 15, "thigh_b": 20, "shin_b": 110, "foot_b": 160, "thigh_f": -20, "shin_f": 25}, (0, 1)),
    "kneel": ({"torso": 6, "thigh_f": -85, "shin_f": 85, "thigh_b": 10, "shin_b": 80, "foot_b": 60}, (0, 12)),
    "spin": ({"pelvis": 150, "thigh_f": -60, "shin_f": 85, "thigh_b": -35, "shin_b": 75}, (0, -25)),
}


def leg_stress_sheet(items, scale=4, size=(110, 110), origin=(55, 98), cols=4):
    """Every LEG_STRESS pose, without the off-hand item (a shield hides the near leg)."""
    cw, ch = size[0] * scale, size[1] * scale
    sheet = Image.new("RGBA", (cw * cols, ch * -(-len(LEG_STRESS) // cols)), (176, 178, 196, 255))
    d = ImageDraw.Draw(sheet)
    for i, (name, (pose, root)) in enumerate(LEG_STRESS.items()):
        bg = Image.new("RGBA", size, (176, 178, 196, 255))
        ImageDraw.Draw(bg).line([(0, origin[1]), (size[0], origin[1])], fill=(120, 122, 140, 255))
        bg.alpha_composite(compose(items, pose, root, ("off",), size=size, origin=origin))
        sheet.alpha_composite(bg.resize((cw, ch), Image.NEAREST), ((i % cols) * cw, (i // cols) * ch))
        d.text(((i % cols) * cw + 4, (i // cols) * ch + 4), name, fill=(0, 0, 0))
    return sheet


# ---- checks -------------------------------------------------------------------------------------------

def body_bottom(items, pose, root, hidden, size=(260, 190), origin=(130, 160)):
    """Lowest drawn body row relative to the ground line (+ = below ground), weapons and shields left out."""
    img = compose([m for m in items if m["slot"] not in ("main", "off")], pose, root, hidden, size, origin)
    a = img.getchannel("A").getbbox()
    return None if a is None else a[3] - 1 - origin[1]


def check(anim, items):
    """Numbers a reviewer reads next to the pictures."""
    n = anim["len"]
    out = {"len": n, "loop": bool(anim.get("loop")), "air": bool(anim.get("air"))}
    keys = anim["keys"]
    problems = []
    if keys[0]["f"] != 0:
        problems.append("first key is not frame 0")
    if any(b["f"] <= a["f"] for a, b in zip(keys, keys[1:])):
        problems.append("keys are not in frame order")
    if keys[-1]["f"] > n - 1:
        problems.append("a key is past the last frame")
    for k in keys:
        bad = [j for j in k.get("pose", {}) if j not in JOINTS]
        if bad:
            problems.append(f"unknown joints {bad} at frame {k['f']}")
        if k.get("ease", "linear") not in EASES:
            problems.append(f"unknown ease {k.get('ease')} at frame {k['f']}")
    tips, bottoms = [], []
    for t in range(n):
        pose, root, hidden = pose_at(items, anim, t)
        seg = None if "main" in hidden else weapon_segment(items, pose, root)
        tips.append(seg[1] if seg else None)
        if not anim.get("air"):
            bottoms.append(body_bottom(items, pose, root, hidden))
    speed = [None] + [math.dist(a, b) if a and b else None for a, b in zip(tips, tips[1:])]
    active = [t for a, b in anim.get("active", []) for t in range(a, b + 1)]
    if active:
        a0 = min(active)
        wind = [s for s in speed[1:a0] if s is not None]
        act = [s for t, s in enumerate(speed) if s is not None and a0 <= t <= max(active)]
        out["tip_speed"] = {"windup_avg": round(sum(wind) / len(wind), 1) if wind else None,
                            "active_peak": round(max(act), 1) if act else None}
        out["first_active"] = a0
    if bottoms:
        b = [x for x in bottoms if x is not None]
        out["feet"] = {"lowest_above_ground": -max(b), "deepest_below_ground": max(0, max(b)),
                       "max_float": -min(b)}
        if max(b) > 1:
            problems.append(f"body goes {max(b)} px below the ground")
        if min(b) < -2 and not anim.get("air"):
            out["feet"]["note"] = "both feet leave the ground on some frames (fine for hops, not for planted moves)"
    if not anim.get("loop"):
        last, _, _ = sample(anim, n - 1)
        out["end_off_rest"] = round(max([abs((v + 180) % 360 - 180) for v in last.values()] or [0]), 1)  # a full turn is rest too
    if anim.get("two_hand"):
        gaps = []
        for t in range(n):
            pose, root, _ = pose_at(items, anim, t)
            g = grip2_world(items, pose, root)
            if g:
                gaps.append(round(math.dist(fk(pose, root)[0]["off"], g), 1))
        if gaps:  # above 1 px the near hand cannot reach the grip on that frame
            out["two_hand_gap"] = {"max": max(gaps), "frames_out_of_reach": sum(g > 1 for g in gaps)}
    out["problems"] = problems
    return out

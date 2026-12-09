"""The Gladiator's quality pass (the owner: "refine the movment and animations looking and working at a high
quality"): his moves animated on tracks instead of a handful of held drawings.

  python -B tools/art/model3d/refine.py [move ...]     writes tools/art/model3d/anims_refine/<move>.json
  python -B tools/art/model3d/refine_frames.py         renders them next to the game's frames, before/after GIFs

How it differs from make_mvp.py (whose poses and helpers it uses) and from the pass the owner turned down (the same
key poses eased on every frame):
- Each body part has its own keys on its own frames (`Tracks`), so parts start and stop at different times: the
  hips lead, the chest follows, the arm and then the blade come last, and they settle in that order too.
- Spacing is drawn, not eased evenly: a wind-up creeps (slow), a swing takes two frames (fast), a hit pose is
  passed and settled back into (overshoot). `ease` picks the curve into each key.
- A new drawing is made only when something moved enough to show (`thin`), so fast parts are on every frame and slow
  parts hold: the pixels do not crawl.
- A swing's drawings list the blade's path since the drawing before ("trail"), which trail.py draws as a swoosh.
- walk and run are continuous cycles: every channel is a smooth wave, each with its own lag behind the legs.

Same action-file format, same lengths, active and charge frames (art/anims/timings.json). Nothing here writes
tools/art/model3d/anims/, which the game's frames are made from, until the owner says yes to the sample.
"""
import json, math, pathlib, sys

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import make_anims as ma
import make_mvp as mm

OUT = HERE / "anims_refine"
r = mm.r
# The game's full walk and run speeds in art px a frame: sub-px x 2 / 256 (docs/MVP.md 8.6). The walk is 618 again
# (the owner: "bring the old speed back"); core/fighter.gd still says 256 until the coordinator changes it, so the
# numbers are here and not read from core.
SPEED = {"walk": 618 * 2 / 256, "run": 943 * 2 / 256}


# ---------------------------------------------------------------- tracks
def ease(u, kind):
    """How far along (0 to 1) a part is, u of the way in time from one key to the next."""
    if kind == "lin":
        return u
    if kind == "in":                    # creeps, then goes: out of a hold, into a swing
        return u * u
    if kind == "out":                   # arrives fast, then settles
        return 1 - (1 - u) ** 2
    if kind == "snap":                  # most of the way at once
        return 1 - (1 - u) ** 3
    if kind == "hold":                  # stays, then jumps on the key's own frame
        return 0.0 if u < 1 else 1.0
    return u * u * (3 - 2 * u)          # "io": slow out, slow in


class Tracks:
    """Keys per part: T.key(frame, ease, part=value, ...). A value is a number or a tuple; a part holds its first
    key's value before it and its last key's value after it."""

    def __init__(self):
        self.k = {}

    def key(self, f, kind="io", **parts):
        for name, v in parts.items():
            v = tuple(v) if isinstance(v, (list, tuple)) else (v,)
            ks = self.k.setdefault(name, [])
            assert not ks or (f > ks[-1][0] and len(v) == len(ks[-1][1])), (name, f)
            ks.append((f, v, kind))
        return self

    def at(self, f):
        out = {}
        for name, ks in self.k.items():
            i = max((j for j, k in enumerate(ks) if k[0] <= f), default=0)
            if f <= ks[0][0] or i == len(ks) - 1:
                v = ks[i][1] if f > ks[0][0] else ks[0][1]
            else:
                (f0, a, _), (f1, b, kind) = ks[i], ks[i + 1]
                w = ease((f - f0) / (f1 - f0), kind)
                v = tuple(x + (y - x) * w for x, y in zip(a, b))
            out[name] = v
        return out


def build(v):
    """A pose from one frame's part values. root = whole screen px (sx, sup) from the guard's; feet = (R x, L x, R z,
    L z, R angle, L angle) as make_mvp.feet takes them; toes = (R, L)."""
    root = mm.rt(round(v["root"][0]), round(v["root"][1]))
    kw = {k: [r(x) for x in v[k]] for k in ("hips", "chest") if k in v}
    kw.update({k: r(v[k][0]) for k in ("spine", "neck") if k in v})
    fR, fL, zR, zL, aR, aL = v.get("feet", (*mm.FEET, 4.1, 4.1, 0, 0))
    toR, toL = v.get("toes", (0, 0))
    return mm.pose(root, ik=mm.feet(root, R=fR, L=fL, zR=r(zR), zL=r(zL), aR=r(aR), aL=r(aL)),
                   sword=tuple(r(x) for x in v["sword"]), shield=tuple(r(x) for x in v["shield"]),
                   look=r(v.get("look", (0,))[0]), toR=r(toR), toL=r(toL), **kw)


def thin(T, n, must=(), deg=2.0):
    """The frames that get a drawing: frame 0, every `must` frame, and any frame where a part has moved more than
    `deg` (degrees, or px x 4 for the root and feet, which show at a quarter of that) since the last drawing."""
    scale = {"root": 4.0, "feet": 4.0}
    frames, last = [], None
    for f in range(n):
        v = T.at(f)
        v = {**v, "root": tuple(round(x) for x in v["root"])}
        moved = last is None or any(abs(a - b) * scale.get(k, 1.0) > deg for k in v for a, b in zip(v[k], last[k]))
        if f in must or moved:
            frames.append(f)
            last = v
    return frames


def acted(name, length, T, roles, note, trails=(), deg=2.0):
    """An action file from tracks. roles: [(first frame, role)] in time order; trails: the frames whose drawing gets
    the blade's path over the two frames before it (7 poses on the way)."""
    must = {f for f, _ in roles} | set(trails) | {f - 1 for f in trails}
    frames = thin(T, length, must, deg)
    role = lambda f: [ro for at, ro in roles if at <= f][-1]
    seq = [(f"f{f:02d}", build(T.at(f)), role(f)) for f in frames]
    a = mm.move(name, length, seq, at=frames, note=note)
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    for d in a["drawings"]:
        if d["at"] in trails:
            d["trail"] = []
            for j in range(1, 8):
                pn = f"t{d['at']:02d}_{j}"
                a["poses"][pn] = build(T.at(d["at"] - 2 + j / 4))
                d["trail"].append(pn)
    return a


# ---------------------------------------------------------------- the forward smash
GUARD_SW, GUARD_SH = (-6, 66, -33, 16, -40), (14, 74, -6, 22, 0)


def fsmash():
    """46 frames, charge on 6, active 14 to 17. He rocks back onto the rear leg, the front foot up on its toe, and
    lifts the sword high behind his head (the charge holds there), sinks a little further, then throws himself
    forward: the front foot stamps down as the blade comes over the top, passes the hit and settles back into it.
    The body is home before the sword arm, and the front foot steps back last. The wind-up, swing and hit poses are
    the ones the game has now (make_anims.py), re-timed and with the parts moving one after another."""
    T = Tracks()
    T.key(0, root=(0, 0), hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12), neck=4, look=0,
          sword=GUARD_SW, shield=GUARD_SH, feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0))
    # the coil: hips first, the chest and shield after them, the sword arm last
    T.key(3, "out", sword=(0, 135, 145, 30, 40))
    T.key(4, "out", root=(-3, -2), hips=(6, 0, 10), spine=2)
    T.key(6, "out", root=(-5, -4), hips=(8, 0, 10), spine=4, chest=(6, 0, 18), neck=-4, sword=(178, 10, 146, 4, 40),
          shield=(60, 40, 0, 22, 0), feet=(-14, 17, 4.1, 6.8, 0, -25), toes=(0, 25))
    T.key(11, "io", root=(-6, -5), hips=(10, 0, 10), chest=(8, 0, 24), sword=(184, 16, 164, 4, 40),
          shield=(64, 36, 4, 22, 0), feet=(-14, 17, 4.1, 6.8, 0, -25), toes=(0, 25), spine=4, neck=-4)
    # the throw: the front foot leaves the ground as the hips go, the chest whips round, the blade comes over
    T.key(12, "in", root=(0, -5), hips=(-2, 0, 10), feet=(-14, 22, 4.1, 8.0, 0, 8), toes=(0, 0),
          sword=(192, 6, 118, 4, 10))
    T.key(13, "lin", root=(6, -6), hips=(-6, 0, 10), spine=-6, chest=(-8, 0, 10), neck=4,
          feet=(-14, 27, 4.1, 4.6, 0, 0), sword=(195, -1, 57, 4, -31), shield=(35, 50, 0, 22, 0))
    T.key(14, "lin", root=(11, -7), hips=(-12, 0, 10), spine=-12, chest=(-14, 0, -18),
          feet=(-13, 27, 7.1, 4.6, -30, 0), toes=(30, 0), sword=(116, 4, -6, 23, -25), shield=(-10, 90, 0, 22, 0))
    # past the hit and back while it is live
    T.key(15, "lin", root=(12, -8), sword=(106, 2, -20, 23, -25), chest=(-15, 0, -22))
    T.key(17, "out", sword=(112, 6, -11, 23, -25), chest=(-14, 0, -19), shield=(-16, 88, 2, 22, 0))
    T.key(25, "io", root=(11, -8), sword=(104, 4, -22, 30, -27), hips=(-12, 0, 10), spine=-10, neck=0,
          chest=(-12, 0, -20), shield=(8, 78, -2, 22, 0), feet=(-13, 27, 7.1, 4.6, -30, 0), toes=(30, 0))
    # home: the body rises first, the back heel comes down, the sword arm trails, the front foot steps back last
    T.key(33, "io", root=(5, -5), hips=(-6, 0, 10), spine=-6, neck=4, chest=(-6, 0, 6),
          feet=(-14, 27, 4.1, 4.6, 0, 0), toes=(0, 0))
    T.key(36, "io", sword=(34, 50, -26, 34, -11), shield=(10, 72, -4, 22, 0), feet=(-14, 21, 4.1, 7.6, 0, 4))
    T.key(40, "out", root=(0, 0), hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12),
          feet=(-14, 15, 4.1, 4.1, 0, 0))
    T.key(42, "out", sword=GUARD_SW, shield=GUARD_SH)
    return acted("fsmash", 46, T, [(0, "ready"), (2, "windup"), (12, "swing"), (14, "hit"), (18, "follow"),
                                   (26, "recover"), (42, "ready")], fsmash.__doc__.split(". ", 1)[1],
                 trails=(13, 14, 15))


# ---------------------------------------------------------------- being hit
def hit():
    """14 frames, the last drawing held for the rest of the hitstun. No wind-up: the chest is thrown back on the
    first frame while the arms and head are still where they were, the head whips back a frame late, the arms are
    flung back after that, and the front foot comes off the ground. Then he sags and catches himself, guard half
    up, still off balance."""
    T = Tracks()
    T.key(0, root=(-2, 0), hips=(12, 0, 10), spine=10, chest=(12, 0, 20), neck=6, look=-16,
          sword=(24, 34, -62, 26, -40), shield=(40, 50, -4, 24, 0), feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0))
    T.key(2, "snap", root=(-5, 1), hips=(22, 0, 10), spine=16, chest=(18, 0, 28), neck=-8, look=30,
          feet=(-14, 13, 4.1, 8.5, 0, 26))
    T.key(2, "snap", shield=(30, 50, -8, 26, 0))
    T.key(5, "out", sword=(-64, 30, -104, 42, -40), shield=(10, 62, 0, 28, 0))
    T.key(5, "io", root=(-5, 0), hips=(18, 0, 10), spine=13, chest=(14, 0, 26), look=18,
          feet=(-14, 12, 4.1, 6.5, 0, 16))
    T.key(9, "io", root=(-4, -5), hips=(4, 0, 10), spine=0, chest=(0, 0, 18), neck=2, look=-6,
          sword=(-40, 44, -60, 34, -40), shield=(30, 55, -4, 26, 0), feet=(-14, 12, 4.1, 4.1, 0, 0))
    T.key(13, "out", root=(-4, -4), hips=(7, 0, 10), spine=3, chest=(3, 0, 18), look=0,
          sword=(-30, 52, -46, 28, -40), shield=(26, 60, -4, 24, 0))
    return acted("hit", 14, T, [(0, None)], hit.__doc__.split(". ", 1)[1])


# ---------------------------------------------------------------- walk and run
# n: drawings a cycle (one a game frame at full speed). strike_x, off_x: where the flat ankle is when the foot lands
# and leaves (world px; the stance covers the difference on screen at P px a frame, and the rest of each step he is
# in the air). low, high: the body's height at mid-stance and mid-flight (screen px from standing straight).
# lean: hips, spine, chest ccw. arm, fore, pitch: the sword arm's (middle, swing) and its lag behind the legs in
# cycles: the forearm trails the upper arm and the blade trails the forearm.
GAITS = {
    "walk": dict(n=24, strike_x=14, off_x=-15, strike=10, toe_off=-40, lift=4.5, kick=7, low=-5, high=-2,
                 lean=(-2, -3, -3), hips_tw=3, chest_tw=11, rock=2.5,
                 arm=(-4, 20, 0.02), fore=(62, 12, 0.07), pitch=(-28, 9, 0.12),
                 shield=(16, 6, 40, -4, 18, 32)),
    "run": dict(n=20, strike_x=11, off_x=-15, strike=2, toe_off=-50, lift=8, kick=15, low=-6, high=-1,
                lean=(-9, -8, -8), hips_tw=3, chest_tw=12, rock=3,
                arm=(-6, 44, 0.02), fore=(80, 18, 0.07), pitch=(18, 14, 0.13),
                shield=(34, 10, 30, 4, 18, 28)),
}


def hermite(a, b, m0, m1, u):
    u2, u3 = u * u, u ** 3
    return (2 * u3 - 3 * u2 + 1) * a + (u3 - 2 * u2 + u) * m0 + (-2 * u3 + 3 * u2) * b + (u3 - u2) * m1


def foot(phi, g, P, fac):
    """One foot at cycle phase phi (0 = it lands): ankle target [x, z, angle] and toe bend. Down: it moves back P
    screen px a frame, landing toe up, flat by a fifth of the stance, then up onto the ball. In the air: it leaves
    still moving back with the ground, folds up behind, swings through, reaches, and is already moving back at the
    ground's speed when it lands, so it meets the ground and does not stab at it."""
    A0, A1, n = g["strike_x"], g["off_x"], g["n"]
    st = (A0 - A1) * mm.SX / (P * n)
    if phi < st:
        u = phi / st
        a = (g["strike"] * (1 - u / 0.2) if u < 0.2 else 0.0 if u < 0.45 else
             g["toe_off"] * mm.gait.smooth((u - 0.45) / 0.55))
        return mm.ankle((A0 * mm.SX - P * phi * n) / fac, 0.0, a), r(max(0.0, -a))
    u = (phi - st) / (1 - st)
    back = -P * (1 - st) * n / fac                              # the ground's speed, per unit of u
    x = hermite(A1 * mm.SX / fac, A0 * mm.SX / fac, 0.5 * back, back, u)
    lift = g["lift"] * math.sin(math.pi * u) ** 0.8 + g["kick"] * math.sin(math.pi * min(1.0, u / 0.55)) * (1 - u)
    a = g["toe_off"] + (g["strike"] - g["toe_off"]) * mm.gait.smooth(min(1.0, u / 0.75))
    return mm.ankle(x, lift, a), r(max(0.0, -a) * (1 - u))


def cycle(name, note):
    g, P = GAITS[name], SPEED[name]
    n = g["n"]
    down = 2 * (g["strike_x"] - g["off_x"]) * mm.SX / (P * n)   # the part of a step a foot is down
    seq = []
    for f in range(n):
        ph = f / n
        w = lambda lag=0.0, k=1: math.cos(2 * math.pi * k * (ph - lag))    # +1: the near (R) leg is forward
        # the body is lowest at mid-stance and highest at mid-flight, twice a cycle; the chest and the shield ride
        # that bounce a little late
        up = round(g["low"] + (g["high"] - g["low"]) * (1 - w(down / 4, 2)) / 2)
        late = -w(down / 4 + 0.06, 2)                           # +1 near the top of the bounce, after the body
        hl, sl, cl = g["lean"]
        (a0, a1, la), (f0, f1, lf), (p0, p1, lp) = g["arm"], g["fore"], g["pitch"]
        u0, u1, fo, tilt, side, utw = g["shield"]
        hips = [hl, 0, r(-g["hips_tw"] * w())]
        tw = math.radians(hips[2])
        fac = mm.SX * math.cos(tw) - mm.SY * math.sin(tw)
        p = mm.pose(ma.root_px(0, up), hips=hips, spine=r(sl + 1.5 * late),
                    chest=[r(cl + 1.5 * late), r(g["rock"] * math.sin(2 * math.pi * ph)), r(22 + g["chest_tw"] * w(0.03))],
                    sword=(r(a0 - a1 * w(la)), r(f0 - f1 * w(lf)), r(p0 - p1 * w(lp)), 16, -40),
                    shield=(r(u0 + u1 * w(0.04)), fo, r(tilt + 3 * late), side, utw))
        (aR, toR), (aL, toL) = foot(ph, g, P, fac), foot((ph + 0.5) % 1.0, g, P, fac)
        p["bones"].update({"toe.R": toR, "toe.L": toL})
        p["ik"] = {"leg.R": aR, "leg.L": aL}
        seq.append((f"f{f:02d}", p, None))
    a = mm.move(name, n, seq, loop=True, at=list(range(n)), note=(
        f"Made for the game's full speed: a planted foot moves back {P} px a frame (the \"ground\" the view plays it "
        f"by, docs/MVP.md 8.6), one drawing a frame, a foot down {down:.2f} of each step and both in the air for the "
        f"rest. Every channel is a smooth wave with its own lag behind the legs. " + note))
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    a["ground"] = P
    return a


def walk():
    return cycle("walk", "At 618 his legs cannot keep a foot down (a step is 58 px, a planted leg covers 25): a "
                 "light, upright jog, the sword carried low and swinging, the shield riding the bounce.")


def run():
    return cycle("run", "A sprint: leaning in, long flights, the heel kicked up behind, the sword arm pumping with the blade a beat late.")


MOVES = [walk, run, fsmash, hit]


def selfcheck():
    T = Tracks().key(0, a=0, b=(0, 0)).key(4, "lin", a=8).key(10, "hold", b=(5, 5))
    assert T.at(2)["a"] == (4.0,) and T.at(9)["b"] == (0.0, 0.0) and T.at(10)["b"] == (5, 5) and T.at(20)["a"] == (8,)
    assert [ease(u, "snap") for u in (0, 1)] == [0, 1] and ease(0.5, "io") == 0.5 and ease(0.5, "out") == 0.75
    assert hermite(2, 9, 0, 0, 0) == 2 and hermite(2, 9, 0, 0, 1) == 9
    # a planted foot moves back P screen px a frame, and the swinging foot meets the ground at the ground's speed
    g, P, fac = GAITS["walk"], SPEED["walk"], mm.SX
    st = (g["strike_x"] - g["off_x"]) * mm.SX / (P * g["n"])
    x = lambda ph: foot(ph, g, P, fac)[0][0] - mm.ankle(0, 0, foot(ph, g, P, fac)[0][2])[0]    # the flat ankle's x
    assert abs((x(0) - x(1 / g["n"])) * fac - P) < 0.02
    assert abs((hermite(2, 9, 1, -3, 1) - hermite(2, 9, 1, -3, 1 - 1e-6)) / 1e-6 + 3) < 1e-3    # lands at the speed asked
    assert st < 0.5


if __name__ == "__main__":
    selfcheck()
    OUT.mkdir(exist_ok=True)
    for fn in MOVES:
        if sys.argv[1:] and fn.__name__ not in sys.argv[1:]:
            continue
        a = fn()
        (OUT / f"{a['name']}.json").write_text(json.dumps(a, indent=1), encoding="utf-8")
        print(f"REFINE OK {a['name']}: {len(a['drawings'])} drawings at {[d['at'] for d in a['drawings']]}")

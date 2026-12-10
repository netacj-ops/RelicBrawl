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
# The game's full walk and run speeds in art px a frame (core/fighter.gd x 2 / 256, docs/MVP.md 8.6).
SPEED = {n: mm.gait.game_speed(n) for n in ("walk", "run")}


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
    kw = {k: [r(x) for x in v[k]] for k in ("hips", "chest") if k in v}
    kw.update({k: r(v[k][0]) for k in ("spine", "neck") if k in v})
    if "legs" in v:                     # in the air: no foot planted, root = world px, legs = make_mvp's air legs
        return mm.pose([r(x) for x in v["root"]], legs=tuple(r(x) for x in v["legs"]),
                       sword=tuple(r(x) for x in v["sword"]), shield=tuple(r(x) for x in v["shield"]),
                       look=r(v.get("look", (0,))[0]), **kw)
    root = mm.rt(round(v["root"][0]), round(v["root"][1]))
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
        if "legs" not in v:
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
    # the slam (second design, 2026-12-10: the owner wanted it to stop looking like the ftilt's level thrust): the
    # front foot stamps as the blade comes over the top and is driven down through the hit to the floor in front,
    # the body folding deep over it, the shield flung up and back for balance
    T.key(12, "in", root=(0, -5), hips=(-2, 0, 10), feet=(-14, 22, 4.1, 8.0, 0, 8), toes=(0, 0),
          sword=(196, 6, 128, 4, 10))
    T.key(13, "lin", root=(6, -8), hips=(-10, 0, 10), spine=-10, chest=(-10, 0, 10), neck=4,
          feet=(-14, 27, 4.1, 4.6, 0, 0), sword=(150, 0, 60, 6, -20), shield=(90, 30, 0, 22, 0))
    T.key(14, "lin", root=(11, -13), hips=(-22, 0, 10), spine=-20, chest=(-22, 0, 4), neck=10,
          feet=(-13, 27, 7.1, 4.6, -30, 0), toes=(30, 0), sword=(96, 4, -10, 16, -25), shield=(140, 30, 0, 30, 0))
    # down through the floor while it is live
    T.key(15, "lin", root=(12, -14), sword=(92, 4, -24, 18, -25), chest=(-26, 0, 2))
    T.key(17, "out", root=(12, -14), sword=(88, 6, -30, 20, -25), chest=(-26, 0, 0), shield=(130, 30, 0, 30, 0))
    T.key(25, "io", root=(11, -13), sword=(86, 6, -32, 22, -25), hips=(-20, 0, 10), spine=-18, neck=6,
          chest=(-24, 0, 0), shield=(90, 50, -2, 26, 0), feet=(-13, 27, 7.1, 4.6, -30, 0), toes=(30, 0))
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


def cycle(name, note, arms=None):
    """arms: another fighter's arms, a function (w, late) -> mm.pose() keywords in place of the sword and shield."""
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
        own = arms(w, late) if arms else dict(sword=(r(a0 - a1 * w(la)), r(f0 - f1 * w(lf)), r(p0 - p1 * w(lp)), 16, -40),
                                               shield=(r(u0 + u1 * w(0.04)), fo, r(tilt + 3 * late), side, utw))
        p = mm.pose(ma.root_px(0, up), hips=hips, spine=r(sl + 1.5 * late),
                    chest=[r(cl + 1.5 * late), r(g["rock"] * math.sin(2 * math.pi * ph)), r(22 + g["chest_tw"] * w(0.03))],
                    **own)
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


# ---------------------------------------------------------------- in the air
# The owner: "look at smash ult to add better motion animations where they are lacking like falling". What that
# game's falls, jumps and tumbles do, in general terms, and these now do too: the limbs trail behind the body's
# motion (up, in a fall), a jump stretches on take-off and opens out at the top so the fall follows on from it, and a
# tumbling body's arms and legs flail instead of turning as one stiff shape.
def wave(f, n, lag=0.0, k=1):
    return math.sin(2 * math.pi * k * (f / n - lag))


def fall():
    """A loop of 24 frames on twos. Knees bent and feet trailing, both arms lifted out by the air, the blade and
    the shield a beat behind the arms; the legs pedal slowly and the arms rock twice a loop."""
    n, seq, at = 24, [], list(range(0, 24, 2))
    for f in at:
        w = lambda lag=0.0, k=1: wave(f, n, lag, k)
        seq.append((f"f{f:02d}", mm.pose(
            [0, 0], legs=(r(12 + 7 * w()), r(-66 - 8 * w(0.1)), r(40 - 7 * w()), r(-78 + 8 * w(0.1)), -28, -20),
            hips=[r(6 + 1.5 * w(0, 2)), 0, 10], spine=2, chest=[3, 0, r(12 + 3 * w(0.05))],
            sword=(r(58 + 6 * w(0.1, 2)), r(44 + 8 * w(0.18, 2)), r(66 + 10 * w(0.26, 2)), 50, -40),
            shield=(r(80 + 5 * w(0.12, 2)), r(30 - 5 * w(0.2, 2)), r(14 + 4 * w(0.28, 2)), 30), look=-8), None))
    a = mm.move("fall", n, seq, loop=True, at=at, note=fall.__doc__.split(". ", 1)[1])
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    return a


def jump():
    """14 frames, the last drawing held while he rises. Stretched out on take-off, the arms still going up as the
    knees come up, then he opens out into the fall's pose, so the change to the fall at the top is small."""
    T = Tracks()
    T.key(0, root=(0, 3), legs=(-6, -6, 8, -14, -35, -30), hips=(4, 0, 10), spine=2, chest=(2, 0, 12), neck=2,
          sword=(70, 45, 35, 20, -40), shield=(50, 40, -4, 22, 0), look=4)
    T.key(3, "out", root=(0, 2), legs=(20, -40, 40, -60, -25, -20), hips=(2, 0, 10),
          sword=(110, 30, 60, 24, -40), shield=(60, 34, -2, 24, 0))
    T.key(8, "io", legs=(40, -80, 62, -96, -15, -10), hips=(-4, 0, 10), spine=-2, chest=(0, 0, 12),
          sword=(40, 60, 24, 30, -40), shield=(55, 40, -2, 26, 0), look=0)
    T.key(13, "io", root=(0, 1), legs=(12, -66, 40, -78, -28, -20), hips=(6, 0, 10), spine=2, chest=(3, 0, 12),
          sword=(58, 44, 66, 50, -40), shield=(80, 30, 14, 30, 0), look=-8)
    return acted("jump", 14, T, [(0, None)], jump.__doc__.split(". ", 1)[1])


def tumble():
    """A loop of 32 frames. The game's tumble pose turning backward once a loop, about his middle, while the arms
    and legs flail twice a loop, each joint a little behind the one above it."""
    import copy
    base, n, seq = mm.tumble()["poses"]["spin0"], 32, []
    for f in range(n):
        w = lambda lag=0.0: wave(f, n, lag, 2)
        p, a = copy.deepcopy(base), 20 + 360 * f / n
        o = mm.rot2((0, 6), a)
        p["root"] = [r(-o[0]), r(50 - mm.HIPS[1] - o[1])]
        p["bones"].update({
            "hips": [r(a), 0, 10], "head": [r(10 + 6 * w(0.15)), 0, 0],
            "thigh.R": r(30 + 14 * w()), "shin.R": r(-60 - 12 * w(0.1)),
            "thigh.L": r(-20 - 14 * w()), "shin.L": r(-30 + 12 * w(0.1)),
            "upperarm.R": [r(-90 + 16 * w(0.1)), 40, 0], "forearm.R": r(30 + 14 * w(0.2)),
            "upperarm.L": [r(100 - 16 * w(0.1)), 30, 0], "forearm.L": r(20 + 12 * w(0.2))})
        seq.append((f"f{f:02d}", p, None))
    a = mm.move("tumble", n, seq, loop=True, at=list(range(n)), note=tumble.__doc__.split(". ", 1)[1])
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    return a


# ---------------------------------------------------------------- turning, starting a dash, landing
# The states the view showed with a stand-in until now (view/main.gd plays these names when the manifest has
# them). The sim turns him at once, so a turn's first drawings are drawn mirrored: him still facing the old way.
HOME = dict(root=(0, 0), hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12), neck=4, look=0, sword=GUARD_SW,
            shield=GUARD_SH, feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0))
SQUAT = dict(root=(0, -10), hips=(-16, 0, 10), spine=-10, chest=(-8, 0, 14), sword=(15, 30, -55, 30, -40),
             shield=(25, 55, 0, 22, 0))                    # make_mvp.land's impact


def mirrored(a, before):
    for d in a["drawings"]:
        if d["at"] < before:
            d["mirror"] = True
    return a


def turn():
    """8 frames (TURN). He dips and winds toward the viewer, still facing the old way for 4 frames (drawn
    mirrored), then comes out of the wind facing the new way, the sword arm last."""
    T = Tracks()
    T.key(0, **HOME)
    T.key(3, "in", root=(1, -3), hips=(4, 0, 50), spine=0, chest=(0, 0, 62), sword=(-30, 50, -50, 24, -40),
          shield=(30, 60, -8, 26, 0))
    T.key(4, "lin", root=(-1, -3), hips=(4, 0, 46), chest=(0, 0, 56))
    T.key(6, "out", sword=(-20, 60, -40, 20, -40))
    T.key(7, "out", **HOME)
    return mirrored(acted("turn", 8, T, [(0, None)], turn.__doc__.split(". ", 1)[1], deg=1.0), 4)


def turn_run():
    """12 frames (RUN_TURN: about 10 at the run turnaround's brake). 3 frames still facing the old way, back on
    the front heel (the skid's pose, drawn mirrored), then he is round and low, driving into the new direction
    while his feet slide, and rises toward the run."""
    T = Tracks()
    T.key(0, root=(-3, -4), hips=(10, 0, 10), spine=6, chest=(4, 0, 16), neck=0, look=0,
          sword=(-55, 30, -80, 30, -40), shield=(45, 40, -15, 22, 0), feet=(-9, 23, 4.1, 5.5, 0, 22), toes=(0, 0))
    T.key(2, "in", root=(-4, -6), hips=(14, 0, 40), chest=(4, 0, 56))
    T.key(3, "hold", root=(4, -9), hips=(-16, 0, 40), spine=-8, chest=(-10, 0, 50), neck=6,
          sword=(-50, 40, -70, 30, -40), shield=(40, 50, -4, 24, 0), feet=(-20, 12, 4.1, 4.1, 0, 0))
    T.key(6, "out", root=(5, -10), hips=(-20, 0, 12), spine=-10, chest=(-12, 0, 16), sword=(-64, 30, -84, 30, -40))
    T.key(11, "io", root=(3, -6), hips=(-12, 0, 10), spine=-8, chest=(-8, 0, 14), sword=(-30, 56, -40, 20, -40),
          shield=(30, 60, -4, 22, 0))
    return mirrored(acted("turn_run", 12, T, [(0, None)], turn_run.__doc__.split(". ", 1)[1], deg=1.0), 3)


def lerp_pose(a, b, t):
    a, b = resolved({}, a), resolved({}, b)
    mix = lambda x, y: [r(u + (v - u) * t) for u, v in zip(ma.vec(x), ma.vec(y))]
    return {"root": mix(a["root"], b["root"]), "ik": {k: mix(a["ik"][k], b["ik"][k]) for k in a["ik"]},
            "bones": {k: mix(a["bones"].get(k, 0), b["bones"].get(k, 0)) for k in {**a["bones"], **b["bones"]}}}


def dash():
    """10 frames (DASH), then the run starts on its first drawing. The run's last 10 drawings, so the run follows on
    without a jump, coming out of a low launch: thrown forward over the front foot, the sword arm left behind."""
    run_ = run()
    P, n = run_["ground"], run_["len"]
    start = build(Tracks().key(0, **{**HOME, "root": (3, -9), "hips": (-24, 0, 10), "spine": -12, "chest": (-14, 0, 20),
                                     "neck": 10, "sword": (-70, 24, -86, 30, -40), "shield": (44, 44, 0, 22, 0)}).at(0))
    seq = []
    for f, w in zip(range(10), (1.0, 0.75, 0.45, 0.2, 0.05, 0, 0, 0, 0, 0)):
        to = run_["poses"][f"f{n - 10 + f:02d}"]
        seq.append((f"f{f:02d}", lerp_pose(to, start, w) if w else to, None))
    a = mm.move("dash", 10, seq, at=list(range(10)), note=dash.__doc__.split(". ", 1)[1])
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    a["ground"] = P            # for check_hf.py: his planted foot moves back with the ground, as in the run
    return a


def land():
    """8 frames, played over the landing's 2 frames (4 when heavy): the squat is as deep on the drawing shown second
    as on the first, so it is seen; the arms keep going down a frame after the body stops."""
    T = Tracks()
    T.key(0, **{**HOME, **SQUAT})
    T.key(1, "out", root=(0, -11))
    T.key(2, "out", sword=(4, 24, -66, 34, -40), shield=(16, 60, 4, 24, 0))
    T.key(5, "io", root=(0, -9), hips=(-14, 0, 10))
    T.key(7, "io", root=(0, -5), hips=(-8, 0, 10), spine=-7, chest=(-6, 0, 13), sword=(4, 48, -44, 22, -40),
          shield=(20, 64, -2, 22, 0))
    return acted("land", 8, T, [(0, None)], land.__doc__, deg=1.0)


def landing_lag():
    """16 frames, played over an air attack's landing lag. He hits the ground in the deep squat, sinks a little
    more as the arms come down after the body, holds, then stands up into the guard, the sword arm last."""
    T = Tracks()
    T.key(0, **{**HOME, **SQUAT})
    T.key(2, "out", root=(0, -12), hips=(-20, 0, 10), spine=-12)
    T.key(3, "out", sword=(0, 22, -70, 36, -40), shield=(12, 62, 6, 24, 0), chest=(-12, 0, 14))
    T.key(7, "io", root=(0, -10), hips=(-16, 0, 10), spine=-10, chest=(-8, 0, 14))
    T.key(12, "io", root=(0, -3), hips=(-4, 0, 10), spine=-5, chest=(-5, 0, 12), shield=GUARD_SH)
    T.key(13, "io", sword=(8, 44, -48, 22, -40))
    T.key(15, "out", **HOME)
    return acted("landing_lag", 16, T, [(0, None)], landing_lag.__doc__, deg=1.0)


# ---------------------------------------------------------------- every other move: the game's poses, re-timed
# The other 33 moves keep the key poses the game has (make_mvp.py, make_anims.py jab1) and are played the way the
# sample's forward smash is: parts arrive one after another, a hit is reached in two frames and passed, slow parts
# hold. A part = one of these groups; LAG = how many frames later than the hips it gets to each key.
LAG = {"body": 0, "torso": 1, "armR": 1, "blade": 2, "armL": 2}
TRAVEL = {"hit": 2, "swing": 2, "windup": 5}    # frames a part takes to get to a key of this role (others: the gap)
EASE = {"hit": "lin", "swing": "in", "windup": "out"}
PASS = {1: 0.12, 2: 0.04}                       # how far past the hit pose the sword arm and chest go, frames after it
BASH = ("jab2", "dash_attack")                  # shield bashes: no swoosh
PIVOT = {"tumble": (0, 6)}                      # what a body with no foot down turns about, from his hips joint


def group(bone):
    return ("torso" if bone in ("spine", "chest", "neck", "head") else "blade" if bone == "hand.R" else
            "armR" if bone in ("upperarm.R", "forearm.R") else
            "armL" if bone in ("upperarm.L", "forearm.L", "hand.L") else "body")


def resolved(poses, p):
    """apply.resolve (which needs Blender): a pose by name, with "from" and "mix" worked out."""
    p = poses[p] if isinstance(p, str) else p
    if "mix" in p:
        a, b, t = p["mix"]
        a, b = resolved(poses, a), resolved(poses, b)
        lerp = lambda x, y: [u + (v - u) * t for u, v in zip(x, y)]
        return {"root": lerp(a["root"], b["root"]), "ik": {k: lerp(a["ik"][k], b["ik"][k]) for k in a["ik"]},
                "bones": {k: lerp(a["bones"].get(k, [0, 0, 0]), b["bones"].get(k, [0, 0, 0])) for k in {**a["bones"], **b["bones"]}}}
    out = resolved(poses, p["from"]) if p.get("from") else {"root": [0, 0], "bones": {}, "ik": {}}
    out = {"root": list(p.get("root", out["root"])), "bones": dict(out["bones"]), "ik": dict(out["ik"])}
    out["bones"].update({k: ma.vec(v) for k, v in p.get("bones", {}).items()})
    out["ik"].update({k: ma.vec(v) for k, v in p.get("ik", {}).items()})
    return out


class Retimed:
    """One of the game's actions as something that can be asked for its pose on any frame (fractions too)."""

    def __init__(self, a, roles=None):
        self.a, self.n, self.loop = a, a["len"], a["loop"]
        ds = sorted(a["drawings"], key=lambda d: d["at"])
        self.t = [d["at"] for d in ds]
        self.roles = list(roles or a.get("roles") or [None] * len(ds))
        self.mirror = [bool(d.get("mirror")) for d in ds]
        self.keys = [resolved(a["poses"], d["pose"]) for d in ds]
        if self.loop:                           # the first key again, a cycle later
            self.t.append(self.n); self.roles.append(self.roles[0]); self.mirror.append(self.mirror[0])
            self.keys.append(self.keys[0])
        self.bones = sorted({b for k in self.keys for b in k["bones"]})
        self.v = [{b: ma.vec(k["bones"].get(b, 0)) for b in self.bones} for k in self.keys]
        for i in range(1, len(self.v)):         # a spinning body goes on round: 290 -> 380, not back to 20
            self.v[i]["hips"] = [x + round((y - x) / 360) * 360 if j != 1 else x
                                 for j, (x, y) in enumerate(zip(self.v[i]["hips"], self.v[i - 1]["hips"]))]
        O = PIVOT.get(a["name"], mm.BALL_O)
        self.O = O
        self.pivot = [None if k["ik"] else self.turn_point(k["root"], v["hips"][0]) for k, v in zip(self.keys, self.v)]
        hit = [i for i, ro in enumerate(self.roles) if ro == "hit"]
        self.first_hit = hit[0] if hit else None

    def turn_point(self, root, angle):
        o = mm.rot2(self.O, angle)
        return (root[0] + mm.HIPS[0] + o[0], root[1] + mm.HIPS[1] + o[1])

    def hard(self, i):
        """No way from key i - 1 to key i but a cut: a foot is planted in one and not in the other, or one is drawn
        mirrored."""
        return set(self.keys[i]["ik"]) != set(self.keys[i - 1]["ik"]) or self.mirror[i] != self.mirror[i - 1]

    def times(self, lag):
        """When a part with this lag gets to each key."""
        if self.loop:
            return list(self.t)
        t = [0] * len(self.t)
        for i in range(len(self.t) - 1, 0, -1):
            late = 0 if self.roles[i] == "hit" or self.hard(i) or (i + 1 < len(self.t) and self.hard(i + 1)) else lag
            cap = (t[i + 1] - 1 if i + 1 < len(self.t) else self.n - 1)
            t[i] = max(self.t[i], min(self.t[i] + late, cap))
        return t

    def where(self, f, lag):
        """(key before, key after, how far between them) for a part at frame f."""
        if self.loop:
            f = (f - lag) % self.n
        t = self.times(lag)
        i = max(k for k in range(len(t)) if t[k] <= f)
        if i == len(t) - 1:
            return i, i, 0.0
        j, ro = i + 1, self.roles[i + 1]
        if self.hard(j):
            return i, i, 0.0
        gap = t[j] - t[i]
        spin = not self.keys[i]["ik"] and abs(self.v[j]["hips"][0] - self.v[i]["hips"][0]) >= 45
        both_hit = ro == "hit" and self.roles[i] == "hit"
        d = gap if spin or both_hit else min(gap, TRAVEL.get(ro, gap))
        u = max(0.0, (f - (t[j] - d)) / d)
        return i, j, ease(u, "lin" if spin or both_hit else EASE.get(ro, "io"))

    def at(self, f):
        bones = {}
        for b in self.bones:
            g = group(b)
            i, j, w = self.where(f, LAG[g])
            v = [x + (y - x) * w for x, y in zip(self.v[i][b], self.v[j][b])]
            h = self.first_hit
            if h and not self.loop and (g in ("armR", "blade") or b == "chest"):
                k = round(f) - self.t[h]
                nxt = self.t[h + 1] if h + 1 < len(self.t) else self.n
                if k in PASS and f < nxt:       # past the hit pose, the way it came, and back
                    v = [x + max(-8.0, min(8.0, PASS[k] * (y - z))) for x, y, z in zip(v, self.v[h][b], self.v[h - 1][b])]
            bones[b] = [r(x) for x in v]
        i, j, w = self.where(f, 0)
        A, B = self.keys[i], self.keys[j]
        ik = {}
        for s in A["ik"]:
            x, z, a = (p + (q - p) * w for p, q in zip(A["ik"][s], B["ik"][s]))
            if abs(B["ik"][s][0] - A["ik"][s][0]) > 3:          # a step: the foot comes off the ground on its way
                z += 3.0 * math.sin(math.pi * w)
            ik[s] = [r(x), r(z), r(a)]
        if self.pivot[i] and self.pivot[j]:     # no foot down: he turns about his middle, not his ground point
            c = [p + (q - p) * w for p, q in zip(self.pivot[i], self.pivot[j])]
            o = mm.rot2(self.O, self.v[i]["hips"][0] + (self.v[j]["hips"][0] - self.v[i]["hips"][0]) * w)
            root = [c[0] - mm.HIPS[0] - o[0], c[1] - mm.HIPS[1] - o[1]]
        else:                                   # feet down: the root in whole screen px from the guard's, as make_mvp.rt
            x, z = (p + (q - p) * w for p, q in zip(A["root"], B["root"]))
            x, z = x - mm.G_ROOT[0], z - mm.G_ROOT[1]
            dx, dz = ma.root_px(round(ma.COS_AZ * x), round(ma.COS_EL * z - ma.SIN_EL_AZ * x))
            root = [mm.G_ROOT[0] + dx, mm.G_ROOT[1] + dz]
        p = {"root": [r(root[0]), r(root[1])], "bones": bones}
        if ik:
            p["ik"] = ik
        return p, self.mirror[i], [ro for t, ro in zip(self.t, self.roles) if t <= f][-1]


def retime(a, roles=None, deg=2.0):
    """The game's action a, re-timed: a drawing on every frame where something moved more than `deg` since the last
    drawing, and on every frame one of its own drawings started on."""
    R = Retimed(a, roles)
    flat = lambda p: [x for b in sorted(p["bones"]) for x in p["bones"][b]] + [4 * x for x in p["root"]] + \
        [4 * x for s in sorted(p.get("ik", {})) for x in p["ik"][s][:2]]
    out = {**a, "poses": {}, "drawings": [], "_note": a["_note"].split(" Re-timed")[0] + " Re-timed by refine.py: "
           "its parts get to each pose one after another, a hit is reached in two frames and passed."}
    h = R.first_hit
    hits = [t for t, ro in zip(R.t, R.roles) if ro == "hit"]
    trails = set() if h is None or a["name"] in BASH else set(range(hits[0] - 1, hits[-1] + 2))
    last, roles_out = None, []
    for f in range(R.n):
        p, mirror, role = R.at(f)
        v = flat(p)
        if not (last is None or f in R.t or f in trails or f + 1 in trails
                or any(abs(x - y) > deg for x, y in zip(v, last))):
            continue
        last, pn = v, f"f{f:02d}"
        out["poses"][pn] = p
        d = {"at": f, "pose": pn, **({"mirror": True} if mirror else {})}
        if f in trails and f >= 2:
            d["trail"] = []
            for j in range(1, 8):
                out["poses"][f"t{f:02d}_{j}"] = R.at(f - 2 + j / 4)[0]
                d["trail"].append(f"t{f:02d}_{j}")
        out["drawings"].append(d)
        roles_out.append(role)
    if any(roles_out):
        out["roles"] = roles_out
    return out


# ---------------------------------------------------------------- knocked down, and getting up
# The owner: "the nocked out resting thing when you get hit hard is kind aclunky". Ultimate's set (docs/research/
# parity/05_knockdown_tech.md): a 25-frame bound, lying, then a getup (29), a getup roll either way (35) or a getup
# attack (45, hits behind on 18-19 and in front on 23-24, counted from 0). Key poses here, played through retime() like the rolls.
# He lies face up, head behind him. Lying and rolling drawings are put on the ground row by refine_frames.py.
def lie(root=(0, -35), legs=(6, -10, -8, -6, -40, -40), hips=90, spine=0, chest=0, neck=0, head=6,
        sword=(25, 20, -4, 30), shield=(8, 25, 90)):
    return mm.pose(list(root), legs=legs, hips=[hips, 0, 10], spine=spine, chest=[chest, 0, 12], neck=neck,
                   head=[head, 0, 0], sword=sword, shield=shield)


LIE = lie()
SIT = lie((-4, -30), (75, -95, 55, -75, -10, -10), 45, -12, -12, -6, -10, (10, 60, 10, 24), (-30, 30, 60))
SQUAT_FK = lie((2, -22), (100, -125, 95, -120, -15, -10), -10, -12, -10, 0, 4, (14, 60, -30, 18), (34, 52, -4))
UP = [("up", mm.CROUCH), ("rise", mm.HALF), ("guard", mm.GUARD)]


def floor_move(name, length, keys, note, loop=False, roles=None, active=(), deg=2.0, mirror=()):
    """keys: [(frame, pose name, pose)]."""
    a = mm.move(name, length, [(n, p, None) for _, n, p in keys], loop=loop, at=[f for f, _, _ in keys], note=note,
                mirror=mirror)
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    if roles:
        a["roles"], a["active"] = roles, [list(x) for x in active]
    return retime(a, deg=deg)


def knockdown():
    """25 frames (the bound). He lands flat on his back: the legs and arms are thrown up by the hit with the
    ground, the shoulders lift, then everything drops, the heels bounce once and he is still. The last drawing is
    the lying pose."""
    return floor_move("knockdown", 25, [
        (0, "slam", lie((0, -33), (55, -35, 35, -25, -30, -30), 84, 6, 6, 8, 14, (95, 15, 100, 30), (45, 40, 95))),
        (4, "bound", lie((0, -29), (78, -25, 58, -18, -30, -30), 78, 10, 10, 10, 18, (125, 20, 125, 34), (70, 40, 100))),
        (10, "drop", lie(legs=(15, -22, 0, -12, -40, -40), spine=2, sword=(50, 20, 40, 30), shield=(30, 35, 92))),
        (14, "heels", lie((0, -34), (16, -20, -2, -12, -40, -40), sword=(40, 20, 20, 30))),
        (20, "lie", LIE)], knockdown.__doc__)


def down_wait():
    """A loop of 80 frames, lying: he breathes, the chest and the arms on it rising a little."""
    return floor_move("down_wait", 80, [
        (0, "lie", LIE), (40, "in", lie(spine=-3, chest=-4, head=9, sword=(29, 20, 0, 30), shield=(11, 27, 90)))],
        down_wait.__doc__, loop=True, deg=1.0)


def getup():
    """29 frames. He sits up, pushing off the shield arm, gets his feet under him and stands into the guard."""
    return floor_move("getup", 29, [(0, "lie", LIE), (6, "sit", SIT), (11, "squat", SQUAT_FK),
                                    *[(f, n, p) for f, (n, p) in zip((14, 19, 24), UP)]], getup.__doc__)


def getup_roll(name, angles, x, note):
    tuck = mm.pose([0, 0], hips=[-6, 0, 10], spine=-12, chest=[-10, 0, 12], neck=-10, head=[-20, 0, 0],
                   uR=[40, 20, 0], fR=100, hR=[-150, 0, -40], uL=[50, 22, 0], fL=60, hL=[-20, 12, 0])   # make_mvp's
    balls = [(f, f"roll{k}", mm.ball(tuck, a, (x, mm.ROLL_Z))) for k, (f, a) in enumerate(zip((5, 9, 13, 17), angles))]
    return floor_move(name, 35, [(0, "lie", LIE), *balls, *[(f, n, p) for f, (n, p) in zip((21, 26, 30), UP)]], note)


def getup_roll_f():
    """35 frames. He throws himself up and over forward, tucked, and comes out of the roll in a crouch, facing the
    way he faced (the sim moves him; the roll is drawn in place)."""
    return getup_roll("getup_roll_f", (-30, -120, -210, -300), 4, getup_roll_f.__doc__)


def getup_roll_b():
    """35 frames. He pulls his knees over his head and rolls backward, tucked, and comes out of the roll in a
    crouch, facing the way he faced (the sim moves him; the roll is drawn in place)."""
    return getup_roll("getup_roll_b", (174, 264, 354, 444), 4, getup_roll_b.__doc__)


def getup_attack():
    """45 frames, active 18-19 (behind him) and 23-24 (in front), counted from 0. He sits up winding the sword across his body,
    whips round on one knee and cuts down behind him (drawn mirrored: struck with the far arm facing forward, the
    blade is hidden by his body and shield), turns back with the sword over his head and cuts down in front, then
    stands into the guard."""
    kneel = (80, -110, 15, -100, -10, -40)
    over = lie((0, -25), kneel, 14, 0, 4, 0, -6, (150, 20, 110, 24), (30, 55, 10))
    front = lie((2, -25), kneel, -8, -8, -12, 4, 6, (96, 6, -8, 23), (10, 70, 0))
    return floor_move("getup_attack", 45, [
        (0, "lie", LIE),
        (8, "prop", lie((-4, -30), (75, -95, 55, -75, -10, -10), 50, -10, -8, -4, -6, (70, 80, 40, 24), (-30, 30, 60))),
        (14, "over_b", over), (18, "back", front), (20, "over", over), (23, "front", front),
        (25, "through", lie((2, -25), kneel, -10, -9, -14, 4, 6, (84, 6, -24, 26), (14, 68, 0))),
        (32, "squat", SQUAT_FK), *[(f, n, p) for f, (n, p) in zip((35, 39, 42), UP)]],
        getup_attack.__doc__, mirror=("over_b", "back"),
        roles=["ready", "windup", "windup", "hit", "swing", "hit", "follow", "recover", "recover", "recover", "ready"],
        active=[(18, 19), (23, 24)])


# ---------------------------------------------------------------- catching the ledge
def ledge_catch():
    """12 frames, on LEDGE_HANG's first frames (he cannot act before the 20th), then the hang loop from its first
    drawing. Frame 0 is the reach: the sim draws him halfway to the hang point there, so the arm is at full stretch
    and the hand not yet home, the body still coming in from outside with the legs trailing. From frame 1 the palm
    is on the corner: the body swings in under the ledge, back out a little, and settles into the hang's pose."""
    N = 12
    T = Tracks()
    T.key(0, root=(-13, -74), legs=(-26, -20, -6, -36, -35, -30), hips=12, spine=6, chest=6, look=34,
          shield=(70, 30, 0, 22))
    T.key(1, "lin", root=(-12.5, -72.5))
    T.key(4, "out", root=(-10.5, -72), legs=(76, -70, 82, -78, -10, -15), hips=-22, spine=-6, chest=-4, look=8)
    T.key(5, "out", shield=(-40, 20, 0, 14))
    T.key(8, "io", root=(-12.5, -72), legs=(24, -92, 30, -98, -25, -25), hips=0, spine=2, chest=3, look=22,
          shield=(-2, 15, 0, 14))
    T.key(11, "io", root=(-12, -72), legs=(40, -100, 45, -105, -25, -25), hips=-6, spine=0, chest=2, look=18,
          shield=(-15, 15, 0, 14))                                         # make_mvp.hang_pose: the loop's first drawing
    seq, c = [], mm.corner(0, 1, 0)
    frames = thin(T, N, must={N - 1}, deg=1.5)
    for f in frames:
        v = T.at(f)
        p = mm.pose(list(v["root"]), legs=tuple(r(x) for x in v["legs"]), hips=[r(v["hips"][0]), 0, 10],
                    spine=r(v["spine"][0]), chest=[r(v["chest"][0]), 0, 12], neck=0, look=r(v["look"][0]),
                    shield=tuple(r(x) for x in v["shield"]))
        mm.reach(p["root"], p["bones"], (mm.PALM, 0.5))
        seq.append((f"f{f:02d}", mm.at_ledge(p, c), None))
    a = mm.move("ledge_catch", N, seq, at=frames, note=ledge_catch.__doc__)
    a["_note"] = a["_note"].replace("make_mvp.py", "refine.py")
    return a


# ---------------------------------------------------------------- up and down smash, second design (2026-12-10)
# The owner: "the attact for tilts and smash attack should look difrent hand have there own hitboxes". His up tilt
# is an arc over his head and his down tilt a low poke, so these two are built round his shield instead.
def usmash():
    """44 frames, charge on 5, active 11 to 15. A shield-and-blade uppercut: he sinks deep behind the shield with
    the sword cocked low behind his hip (the charge holds there), then springs onto his toes and punches the shield
    straight up over his head as the blade thrusts up beside it, point to the sky; he hangs at full stretch and
    comes down with the blade falling back over his shoulder."""
    T = Tracks()
    T.key(0, root=(0, 0), hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12), neck=4, look=0,
          sword=GUARD_SW, shield=GUARD_SH, feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0))
    T.key(3, "out", root=(0, -6), hips=(-14, 0, 10), spine=-8, chest=(-8, 0, 20), sword=(-30, 60, -150, 20, 0),
          shield=(30, 50, -10, 22, 0))
    T.key(5, "out", root=(0, -10), hips=(-20, 0, 10), spine=-12, chest=(-10, 0, 24), sword=(-36, 64, -156, 22, 0),
          shield=(36, 44, -12, 22, 0), feet=(-16, 17, 4.1, 4.1, 0, 0))
    T.key(9, "io", root=(0, -11))
    T.key(10, "in", root=(0, -6), hips=(-6, 0, 10))
    T.key(11, "lin", root=(0, 2), hips=(4, 0, 10), spine=4, chest=(6, 0, 10), neck=-8, look=20,
          sword=(160, 6, 88, 10, 0), shield=(150, 10, 0, 22, 0), feet=(-12, 13, 6.0, 6.0, -25, -20), toes=(25, 20))
    T.key(12, "lin", root=(0, 5), sword=(176, 2, 90, 8, 0), shield=(170, 6, 0, 22, 0))
    T.key(15, "out", root=(0, 5), sword=(178, 4, 94, 8, 0))
    T.key(22, "io", root=(0, 0), sword=(170, 30, 140, 10, 0), shield=(80, 50, -6, 22, 0),
          feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0), look=6, neck=2)
    T.key(32, "io", hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12), neck=4, look=0, sword=(60, 60, 40, 20, -20),
          shield=GUARD_SH)
    T.key(40, "out", sword=GUARD_SW)
    return acted("usmash", 44, T, [(0, "ready"), (1, "windup"), (10, "swing"), (11, "hit"), (16, "follow"),
                                   (24, "recover"), (40, "ready")], usmash.__doc__.split(". ", 1)[1], trails=(11, 12))


def dsmash():
    """46 frames, charge on 4, active 8 to 10 and 16 to 18. A shield slam, then a stab behind: he rises with the
    shield lifted high and the sword raised point down (the charge holds there), drops onto one knee and slams the
    shield's rim into the floor in front of him, then twists and drives the sword point down into the floor behind
    his back foot."""
    T = Tracks()
    T.key(0, root=(0, 0), hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12), neck=4, look=0,
          sword=GUARD_SW, shield=GUARD_SH, feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0))
    T.key(3, "out", root=(0, 1), hips=(4, 0, 10), spine=2, chest=(4, 0, 16), sword=(150, 40, -90, 20, 0),
          shield=(160, 20, 0, 22, 0))
    T.key(4, "out", root=(0, 2), sword=(156, 40, -92, 20, 0), shield=(168, 16, 0, 22, 0))
    T.key(7, "in", root=(2, -10), hips=(-18, 0, 10), spine=-12, chest=(-14, 0, 8))
    T.key(8, "lin", root=(3, -16), hips=(-26, 0, 10), spine=-16, chest=(-18, 0, 4), neck=8,
          shield=(70, 10, 0, 22, 0), feet=(-16, 20, 4.1, 0.6, 0, -30))
    T.key(10, "out", shield=(66, 12, 0, 22, 0))
    T.key(14, "in", root=(0, -16), chest=(-10, 0, 50), sword=(120, 60, -88, 20, 0), shield=(40, 40, 0, 22, 0))
    T.key(16, "lin", root=(-2, -16), hips=(-20, 0, 40), chest=(-16, 0, 90), sword=(-40, 40, -92, 26, 0))
    T.key(18, "out", sword=(-44, 36, -90, 26, 0))
    T.key(28, "io", root=(0, -10), hips=(-10, 0, 20), chest=(-8, 0, 40), sword=(20, 60, -40, 20, -20),
          shield=(30, 60, -6, 22, 0))
    T.key(36, "io", root=(0, 0), hips=(0, 0, 10), spine=-4, chest=(-4, 0, 12), neck=4,
          feet=(-14, 15, 4.1, 4.1, 0, 0), shield=GUARD_SH)
    T.key(42, "out", sword=GUARD_SW)
    return acted("dsmash", 46, T, [(0, "ready"), (1, "windup"), (7, "swing"), (8, "hit"), (11, "follow"),
                                   (14, "swing"), (16, "hit"), (19, "follow"), (26, "recover"), (42, "ready")],
                 dsmash.__doc__.split(". ", 1)[1], trails=(8, 16))


# ---------------------------------------------------------------- teeter and shield break (2026-12-10)
# The owner: "the samuri edge wobble and when he gets poped for the daze he turns into the gladiator". The view had
# no drawings for these two (view/main.gd STAND_FOR); the Ronin borrows both (fighters/ronin_anims.py BORROWED).
def teeter():
    """A loop of 48 frames, feet planted at the edge in front of him. He pitches forward over the drop looking down
    at it, both arms flung up and wheeling forward, catches himself, rocks back upright with the arms low, and
    pitches over again; the head and arms trail the body."""
    T = Tracks()
    T.key(0, root=(2, -1), hips=(-8, 0, 10), spine=-10, chest=(-12, 0, 12), neck=-12, look=-10,
          sword=(150, 20, 120, 30, 0), shield=(100, 40, 0, 40, 0), feet=(-14, 15, 4.1, 4.1, 0, 0), toes=(0, 0))
    T.key(12, "io", root=(4, -2), hips=(-12, 0, 10), spine=-16, chest=(-18, 0, 12), neck=-16, look=-16,
          sword=(70, 30, 40, 34, 0), shield=(60, 40, 0, 34, 0))
    T.key(24, "io", root=(-2, -1), hips=(2, 0, 10), spine=0, chest=(4, 0, 12), neck=4, look=0,
          sword=(-10, 40, -60, 30, 0), shield=(0, 50, 0, 30, 0))
    T.key(36, "io", root=(0, -1), hips=(-4, 0, 10), spine=-6, chest=(-6, 0, 12), neck=-6, look=-6,
          sword=(100, 30, 80, 32, 0), shield=(70, 44, 0, 36, 0))
    T.key(48, "io", root=(2, -1), hips=(-8, 0, 10), spine=-10, chest=(-12, 0, 12), neck=-12, look=-10,
          sword=(150, 20, 120, 30, 0), shield=(100, 40, 0, 40, 0))
    a = acted("teeter", 48, T, [(0, None)], teeter.__doc__.split(". ", 1)[1])
    a["loop"] = True
    return a


def shield_break():
    """40 frames in the air (the sim launches him; the view holds frame 39 until he lands, then BREAK_DOWN and
    dizzy). The shield bursts: he is thrown up and back, arched, head snapped back, both arms flung wide and the
    legs kicked out; at the top he goes limp, curls a little and starts to drop, the sword and shield dangling."""
    T = Tracks()
    T.key(0, root=(0, 2), legs=(-6, -6, 8, -14, -35, -30), hips=(6, 0, 10), spine=4, chest=(8, 0, 12), neck=10,
          look=10, sword=(20, 50, -20, 30, 0), shield=(40, 40, 0, 26, 0))
    T.key(4, "out", root=(-3, 4), legs=(-24, -20, -10, -30, -20, -10), hips=(18, 0, 10), spine=12, chest=(16, 0, 12),
          neck=22, look=24, sword=(120, 10, 140, 60, 0), shield=(-50, 20, 0, 50, 0))
    T.key(14, "io", root=(-4, 5), legs=(-18, -30, -4, -40, -20, -12), hips=(20, 0, 10), spine=14, chest=(18, 0, 12),
          neck=20, look=20, sword=(140, 20, 160, 56, 0), shield=(-60, 24, 0, 54, 0))
    T.key(26, "io", root=(-2, 3), legs=(20, -50, 36, -66, -25, -20), hips=(0, 0, 10), spine=-6, chest=(-4, 0, 12),
          neck=-10, look=-12, sword=(30, 60, -40, 40, 0), shield=(30, 50, -20, 34, 0))
    T.key(39, "io", root=(0, 2), legs=(10, -40, 24, -56, -28, -20), hips=(-4, 0, 10), spine=-10, chest=(-8, 0, 12),
          neck=-16, look=-16, sword=(-10, 40, -80, 30, 0), shield=(-4, 40, -40, 30, 0))
    return acted("shield_break", 40, T, [(0, None)], shield_break.__doc__.split(". ", 1)[1])


def air_dodge():
    """103 frames, the longest air dodge (up; neutral 47, side 79, down 64 stop earlier). From the fall he pulls in
    (0-3) and snaps into a tuck turned away (4-10), then stretches out into a glide, arms and legs trailing, and
    over the rest opens slowly back into the fall's pose, never still: the arms and legs keep drifting."""
    T = Tracks()
    T.key(0, root=(0, 1), legs=(12, -66, 40, -78, -28, -20), hips=(6, 0, 10), spine=2, chest=(3, 0, 12), neck=2,
          look=-8, sword=(58, 44, 66, 50, -40), shield=(80, 30, 14, 30, 0))
    T.key(3, "out", root=(0, 2), legs=(40, -80, 60, -96, -15, -10), hips=(-6, 0, 10), spine=-4, chest=(-4, 0, 12),
          sword=(40, 80, -10, 20, -20), shield=(40, 55, -6, 22, 0), look=-4)
    T.key(6, "out", root=(0, 3), legs=(75, -120, 90, -125, -15, -10), hips=(-12, 0, 10), spine=-8, chest=(-6, 0, -20),
          neck=0, look=-10, sword=(35, 100, -20, 12, 0), shield=(30, 70, -10, 18, 0))
    T.key(10, "io", legs=(78, -124, 92, -128, -15, -10), chest=(-8, 0, -24))
    T.key(20, "io", root=(0, 1), legs=(-10, -20, 10, -30, -30, -25), hips=(8, 0, 10), spine=4, chest=(6, 0, 12),
          neck=2, look=0, sword=(-40, 20, -150, 30, 0), shield=(-30, 30, 0, 30, 0))
    T.key(36, "io", legs=(-4, -26, 14, -36, -30, -25), sword=(-30, 26, -140, 32, 0), shield=(-20, 34, 0, 30, 0))
    T.key(60, "io", legs=(6, -50, 30, -64, -28, -20), hips=(4, 0, 10), spine=2, chest=(4, 0, 12),
          sword=(20, 40, 20, 40, -30), shield=(50, 34, 6, 28, 0), look=-4)
    T.key(80, "io", legs=(12, -66, 40, -78, -28, -20), hips=(6, 0, 10), chest=(3, 0, 12), look=-8,
          sword=(58, 44, 66, 50, -40), shield=(80, 30, 14, 30, 0))
    T.key(102, "io", legs=(16, -62, 44, -74, -28, -20), sword=(62, 40, 70, 50, -40), shield=(84, 28, 16, 30, 0))
    return acted("air_dodge", 103, T, [(0, None)], air_dodge.__doc__.split(". ", 1)[1])


def jab1():
    a = ma.jab1()
    a["roles"] = ["ready", "windup", "hit", "follow", "recover", "ready"]     # mvp_frames.ROLES
    return a


OWN = {"walk": walk, "run": run, "fsmash": fsmash, "usmash": usmash, "dsmash": dsmash, "teeter": teeter,
       "shield_break": shield_break, "air_dodge": air_dodge, "hit": hit, "fall": fall, "jump": jump, "tumble": tumble,
       "turn": turn, "turn_run": turn_run, "dash": dash, "land": land, "landing_lag": landing_lag,
       "knockdown": knockdown, "down_wait": down_wait, "getup": getup, "getup_roll_f": getup_roll_f,
       "getup_roll_b": getup_roll_b, "getup_attack": getup_attack, "ledge_catch": ledge_catch}
HANG = ["ledge_catch"]          # at the ledge, with make_mvp.ledge_hang's corner
FLOOR = ["knockdown", "down_wait", "getup", "getup_roll_f", "getup_roll_b", "getup_attack"]     # lying and getting up
EXTRA = ["turn", "turn_run", "dash", "landing_lag"]      # more than the first 37: states that had a stand-in
KEPT = {f.__name__.replace("shield_hold", "shield"): f for f in mm.MOVES}
KEPT["jab1"] = jab1


def make(name):
    return OWN[name]() if name in OWN else retime(KEPT[name]())


NAMES = sorted(set(OWN) | set(KEPT))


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
    # a re-timed move keeps the game's poses on the frames they started on (hips: no lag), its length and its hit frames
    old = mm.ftilt()
    R = Retimed(old)
    for d in old["drawings"]:
        assert R.at(d["at"])[0]["bones"]["hips"] == [r(x) for x in ma.vec(old["poses"][d["pose"]]["bones"]["hips"])]
    new = retime(old)
    at = [d["at"] for d in new["drawings"]]
    shown = lambda f: new["roles"][max(i for i, t in enumerate(at) if t <= f)]
    assert new["len"] == 30 and all(shown(f) == "hit" for f in range(8, 11)) and at[0] == 0
    assert Retimed(mm.tumble()).v[-1]["hips"][0] == 380            # the spin goes on round


if __name__ == "__main__":
    selfcheck()
    OUT.mkdir(exist_ok=True)
    assert len(NAMES) == 37 + len(EXTRA) + len(FLOOR) + len(HANG)
    for name in sys.argv[1:] or NAMES:
        a = make(name)
        (OUT / f"{name}.json").write_text(json.dumps(a, indent=1), encoding="utf-8")
        print(f"REFINE OK {name}: {len(a['drawings'])} drawings at {[d['at'] for d in a['drawings']]}")

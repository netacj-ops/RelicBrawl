"""The Higgsfield Gladiator's other MVP moves as action files (docs/MVP.md 8.6): every move the game plays except
jab1 and fsmash, which make_anims.py writes. Gear A (sword and tall shield), the short_sword class.

  python tools/art/model3d/make_mvp.py        writes tools/art/model3d/anims/<move>.json
  python tools/art/model3d/mvp_frames.py      renders every MVP move to the game's frames (art/frames/gladiator)

Format: tools/art/trial3d/README.md (action file, rotation signs), plus "roles" (one per drawing, in time order)
for the attacks. Attack timing: art/anims/timings.json classes.short_sword, placed by tools/art/frames.py timing(),
so the hit drawings sit on the active frames as in the drawn frames, and a smash's charge frame shows its wind-up.
Other lengths: docs/MVP.md 4.2 and core/fighter.gd, else the paper doll's (art/anims/shared). Poses follow
art/reference/poses/gladiator_*.png.

On top of the trial's conventions:
- sword=(upper, fore, pitch[, side, twist]): the sword arm's upper arm and forearm ccw and the blade's angle in the
  picture (0 = forward, 90 = up, -90 = down, hips + spine + chest lean included). shield=(upper, fore, tilt[, side,
  upper twist]): the shield arm and the shield's lean (0 = upright, + = top back).
- A planted foot keeps its place on screen when the root moves: x - K * root dx (K: the hips' 10 degree twist).
- The head holds the guard's world orientation (the trial's rule against helmet flicker), turned up by `look`
  degrees, unless a pose gives "head".
- Air poses have no ik: legs=(thigh.R, shin.R, thigh.L, shin.L[, foot.R, foot.L]) ccw.
- Ledge moves: the sim slides the fighter on a straight line from the hang point to the end (core/fighter.gd
  _ledge_getup: the corner is 16 px ahead and 64 up at the start, art px = 2 sim px), so each drawing is posed
  against the corner where it is halfway through that drawing's hold.
"""
import copy, json, math, pathlib, sys

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import make_anims as ma                 # rig maths: rot, chain, head_for, root_px; the old walk and run
import frames as drawn                  # tools/art/frames.py: timing() places drawings on a move's frame data
import gait                             # tools/art/gait.py: game_speed() (core/fighter.gd), smooth()

ROOT = HERE.parents[2]
CLS = json.loads((ROOT / "art/anims/timings.json").read_text(encoding="utf-8"))["classes"]["short_sword"]
OUT = HERE / "anims"
ALIAS = {"uR": "upperarm.R", "fR": "forearm.R", "hR": "hand.R", "uL": "upperarm.L", "fL": "forearm.L",
         "hL": "hand.L", "toR": "toe.R", "toL": "toe.L"}
G_ROOT = [0, -5.5]
G = {"hips": [0, 0, 10], "spine": -4, "chest": [-4, 0, 12], "neck": 4, "head": [4, 0, -4],
     "upperarm.R": [-6, 16, 0], "forearm.R": 66, "hand.R": [-85, 0, -40],
     "upperarm.L": [14, 22, 0], "forearm.L": 74, "hand.L": [4, 12, 0],
     "foot.R": [0, 15, 0], "foot.L": [0, 5, 0]}
FEET = (-14, 15)
TARGET = ma.chain(G)                    # the guard's head orientation in the world
C10, S10 = math.cos(math.radians(10)), math.sin(math.radians(10))
K = (0.848 * (1 - C10) + 0.53 * S10) / (0.848 * C10 - 0.53 * S10)     # 0.141; screen right = 0.848 x + 0.53 y
# his rig at rest (tools/art/model3d/gladiator_hf.blend), x forward, z up: for the arm reach in ledge poses
HIPS, SPINE, CHEST, SHOULDER_R = (0, 43.19), (-0.25, 47.84), (-0.5, 52.5), (-1.4, 59.12)
UPPER, FORE = 10.52, 11.12 + 4.75       # shoulder to elbow; elbow to the grip in his palm
REACH_FIX = 2.6         # reach() puts his palm this much short in x (measured in Blender on all the ledge poses)
SX, SY = 0.848, 0.53    # screen px right per world px along x and along y (towards the far side): the 32 degree camera
PALM = 6.0              # the sword palm's x from the corner (world) that puts it on the corner on screen: the palm is
                        # about 9.7 px nearer the camera than the stage's edge, which shifts it 5 px left on screen


def r(x):
    return round(x, 2)


def rt(sx=0, sup=0, base=G_ROOT):
    """The root moved by whole screen px from the guard's (the trial's rule against flicker)."""
    dx, dz = ma.root_px(sx, sup)
    return [r(base[0] + dx), r(base[1] + dz)]


def feet(root, R=FEET[0], L=FEET[1], zR=4.1, zL=4.1, aR=0, aL=0):
    """Both feet planted where the guard's are on screen, whatever the root's dx."""
    k = K * root[0]
    return {"leg.R": [r(R - k), zR, aR], "leg.L": [r(L - k), zL, aL]}


def torso(b):
    return sum(ma.vec(b.get(k, 0))[0] for k in ("hips", "spine", "chest"))


def pose(root, base=None, ik=None, sword=None, shield=None, legs=None, look=0, head=None, **kw):
    b = copy.deepcopy(G if base is None else base)
    for k, v in kw.items():
        b[ALIAS.get(k, k)] = v
    if legs is not None:
        tR, sR, tL, sL, *f = legs
        fR, fL = (list(f) + [0, 0])[:2]
        b.update({"thigh.R": tR, "shin.R": sR, "foot.R": [fR, 15, 0], "thigh.L": tL, "shin.L": sL, "foot.L": [fL, 5, 0]})
    T = torso(b)
    if sword is not None:
        u, f, pitch, *x = sword
        side, twist = (list(x) + [16, -40][len(x):])[:2]
        b["upperarm.R"], b["forearm.R"], b["hand.R"] = [u, side, 0], f, [r(pitch - T - u - f), 0, twist]
    if shield is not None:
        u, f, tilt, *x = shield
        side, utw = (list(x) + [22, 0][len(x):])[:2]
        b["upperarm.L"], b["forearm.L"], b["hand.L"] = [u, side, utw], f, [r(90 + tilt - T - u - f), 12, 0]
    b["head"] = head if head is not None else ma.head_for(b, ma.rot(look) @ TARGET)
    p = {"root": [r(root[0]), r(root[1])], "bones": b}
    if ik:
        p["ik"] = ik
    return p


def mix(a, b, t, root=None, ik=None):
    """A straight blend of two poses' numbers (an in-between drawing); the head is solved again."""
    def m(x, y):
        x, y = ma.vec(x), ma.vec(y)
        return [r(x[i] + (y[i] - x[i]) * t) for i in range(3)]
    bones = {k: m(a["bones"].get(k, 0), b["bones"].get(k, 0)) for k in set(a["bones"]) | set(b["bones"]) if k != "head"}
    root = root or [r(a["root"][i] + (b["root"][i] - a["root"][i]) * t) for i in (0, 1)]
    if ik is None and "ik" in a and "ik" in b:
        ik = {s: [r(a["ik"][s][i] + (b["ik"][s][i] - a["ik"][s][i]) * t) for i in range(3)] for s in a["ik"]}
    return pose(root, base=bones, ik=ik)


def rot2(v, a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c)


def shoulder(root, b):
    """His right shoulder in the picture plane (x forward, z up) for this root and hips, spine and chest lean."""
    h, s, c = (ma.vec(b.get(k, 0))[0] for k in ("hips", "spine", "chest"))
    sub = lambda p, q: (p[0] - q[0], p[1] - q[1])
    v = rot2(sub(SHOULDER_R, CHEST), c)
    v = rot2((v[0] + CHEST[0] - SPINE[0], v[1] + CHEST[1] - SPINE[1]), s)
    v = rot2((v[0] + SPINE[0] - HIPS[0], v[1] + SPINE[1] - HIPS[1]), h)
    return (root[0] + HIPS[0] + v[0], root[1] + HIPS[1] + v[1])


def reach(root, b, palm, twist=90, side=12):
    """Sword arm angles (elbow in front) that put his palm on `palm`; the blade turned along the depth (twist 90), so
    a hand that grips the ledge shows no sword across the stage."""
    sx, sz = shoulder(root, b)
    dx, dz = palm[0] + REACH_FIX - sx, palm[1] - sz
    d = math.hypot(dx, dz)
    if not FORE - UPPER < d < UPPER + FORE:
        print(f"  reach: palm {palm} is {d:.1f} from the shoulder, past what the arm can do; clamped")
        d = min(max(d, FORE - UPPER + 0.01), UPPER + FORE - 0.01)
    a = math.degrees(math.atan2(dx, -dz))                       # ccw from straight down
    bend = math.degrees(math.acos((UPPER ** 2 + d * d - FORE ** 2) / (2 * UPPER * d)))
    elbow = math.degrees(math.acos((UPPER ** 2 + FORE ** 2 - d * d) / (2 * UPPER * FORE)))
    T = torso(b)
    b["upperarm.R"], b["forearm.R"], b["hand.R"] = [r(a - bend - T), side, 0], r(180 - elbow), [0, 0, twist]


def corner(t, total, far):
    """Where the ledge corner is on screen (game px right and up) from the fighter's ground point at frame t of a
    ledge climb (far 40) or roll (112)."""
    return (16 - far * t / total, 64 * (1 - t / total))


def at_ledge(p, c):
    """A pose made against the ledge corner (root and ik in world px from the corner), moved to a corner that is at
    c on screen; the corner (the stage's edge, depth 0) is c[0] / SX world px ahead."""
    q, dx = copy.deepcopy(p), c[0] / SX
    q["root"] = [r(p["root"][0] + dx), r(p["root"][1] + c[1])]
    for s, (x, z, f) in q.get("ik", {}).items():
        q["ik"][s] = [r(x + dx), r(z + c[1]), f]
    return q


def move(name, length, seq, loop=False, at=None, note="", mirror=()):
    """seq: [(pose name, pose, role)] in time order; at: the game frame each starts on (attacks: from the roles).
    mirror: pose names whose drawings mvp_frames.py flips left to right (him facing back, as the game flips him)."""
    t = CLS.get(name, {})
    roles = [s[2] for s in seq]
    if at is None:
        at, n, problems = drawn.timing({"name": name, "roles": roles, "len": length}, len(seq), t)
        assert not problems and n == length, (name, problems)
    assert len(at) == len(seq) and at[0] == 0 and all(x < y for x, y in zip(at, at[1:])) and at[-1] < length, (name, at)
    a = {"name": name, "len": length, "loop": loop, "active": t.get("active", []), "charge": t.get("charge"),
         "poses": {}, "drawings": [], "_note": "Made by tools/art/model3d/make_mvp.py. " + note}
    if t:
        a["roles"] = roles
        i = max(k for k, f in enumerate(at) if f <= (t.get("charge") or 0))
        assert t.get("charge") is None or roles[i] == "windup", f"{name}: the charge frame shows a {roles[i]}"
    for (pn, p, _), f in zip(seq, at):
        assert a["poses"].get(pn, p) == p, f"{name}: two poses named {pn}"
        a["poses"][pn] = p
        a["drawings"].append({"at": f, "pose": pn, **({"mirror": True} if pn in mirror else {})})
    return a


GUARD = pose(G_ROOT, ik=feet(G_ROOT))
CROUCH = pose(rt(0, -11), ik=feet(rt(0, -11)), hips=[-14, 0, 10], spine=-10, chest=[-8, 0, 14], neck=6,
              sword=(14, 60, -30, 18), shield=(34, 52, -4))
HALF = mix(GUARD, CROUCH, 0.5, root=rt(0, -6), ik=feet(rt(0, -6)))   # between them: the heel creases back 1.5 px in the crouch
FALL = pose([0, 0], legs=(-8, -30, 28, -45, -20, -12), hips=[2, 0, 10], spine=0, chest=[0, 0, 12],
            sword=(-25, 40, -40, 40), shield=(55, 35, -4))
TUCK = (55, -95, 75, -110, -10, -5)


# ---------------------------------------------------------------- standing, crouching, jumping, landing
def idle():
    down = pose(rt(0, -1), ik=feet(rt(0, -1)), spine=-5, chest=[-5, 0, 12], sword=(-5, 69, -34), shield=(15, 75, -6))
    low = pose(rt(0, -2), ik=feet(rt(0, -2)), spine=-6, chest=[-6, 0, 12], neck=5, sword=(-4, 72, -36), shield=(16, 76, -6))
    return move("idle", 64, [("ready", GUARD, None), ("down", down, None), ("low", low, None), ("down", down, None)],
                loop=True, at=[0, 16, 32, 48], note="Breathing guard: the body sinks 2 px and rises, the helmet steady.")


def victory():
    dip = pose(rt(0, -2), ik=feet(rt(0, -2)), hips=[-4, 0, 10], spine=-8, chest=[-8, 0, 14],
               sword=(-30, 40, -70, 22), shield=(16, 74, -6))
    up = pose(rt(0, 1), ik=feet(rt(0, 1)), hips=[4, 0, 10], spine=4, chest=[6, 0, 16],
              sword=(165, 12, 100, 12), shield=(-20, 50, -35, 30), look=12)
    hold = pose(G_ROOT, ik=feet(G_ROOT), hips=[2, 0, 10], spine=2, chest=[4, 0, 14],
                sword=(172, 6, 92, 10), shield=(-15, 55, -30, 30), look=8)
    pump = pose(rt(0, -1), ik=feet(rt(0, -1)), hips=[2, 0, 10], spine=0, chest=[2, 0, 14],
                sword=(140, 35, 75, 14), shield=(-15, 55, -30, 30), look=4)
    return move("victory", 120, [("guard", GUARD, None), ("dip", dip, None), ("up", up, None), ("hold", hold, None),
                                 ("pump", pump, None), ("hold", hold, None), ("pump", pump, None), ("hold", hold, None)],
                at=[0, 6, 11, 16, 56, 62, 72, 78], note="Sword thrust up to the crowd, pumped twice, then held high.")


def crouch():
    return move("crouch", 6, [("half", HALF, None), ("crouch", CROUCH, None)], at=[0, 2],
                note="Down into a deep crouch behind the planted shield, then held (KNOCKDOWN holds it too).")


def jumpsquat():
    a = pose(rt(0, -6), ik=feet(rt(0, -6)), hips=[-10, 0, 10], spine=-8, chest=[-6, 0, 14],
             sword=(-20, 50, -50, 20), shield=(20, 64, -6))
    b = pose(rt(0, -10), ik=feet(rt(0, -10)), hips=[-16, 0, 10], spine=-10, chest=[-8, 0, 14],
             sword=(-45, 45, -60, 22), shield=(0, 70, 0))
    return move("jumpsquat", 3, [("dip", a, None), ("squat", b, None)], at=[0, 1], note="Squat, arms back.")


def jump():
    off = pose([0, 3], legs=(-6, -6, 8, -14, -35, -30), hips=[4, 0, 10], spine=2, chest=[2, 0, 12], neck=2,
               sword=(70, 45, 35, 20), shield=(50, 40, -4))
    rise = pose([0, 1], legs=(30, -55, 48, -70, -20, -15), hips=[0, 0, 10], spine=0, chest=[0, 0, 12],
                sword=(45, 60, 10, 18), shield=(40, 50, -4))
    tuck = pose([0, 2], legs=TUCK, hips=[-6, 0, 10], spine=-4, chest=[-2, 0, 12],
                sword=(25, 70, -10, 18), shield=(32, 58, -4))
    return move("jump", 14, [("off", off, None), ("rise", rise, None), ("tuck", tuck, None)], at=[0, 3, 7],
                note="Push off with the arms swinging up, knees come up, tucked while rising.")


def fall():
    f2 = pose([0, 0], base=FALL["bones"], legs=(-12, -36, 34, -52, -22, -14), sword=(-20, 44, -36, 42),
              shield=(60, 32, -4))
    return move("fall", 30, [("fall", FALL, None), ("flutter", f2, None)], loop=True, at=[0, 15],
                note="Legs apart, arms out for balance, a slow flutter.")


BALL_O = (12.4, 5.6)    # the tucked ball's middle from his hips joint, hips upright: fitted to the box middles of the
                        # first render's 12 ball drawings (a guess of (3, 8) let them bob 15 px as they turned)
ROLL_Z = 26             # a ground roll's middle above the ground: about the ball's half height
ROLL_F_DZ = (1, 0, 2, -2)       # per ball drawing, so its lowest row lands on the ground (or stage) row: its lowest
ROLL_B_DZ = (-6, 2, -2, 6)      # row minus that row, measured on the render with ROLL_Z alone (the ball is no circle:
LEDGE_ROLL_DZ = (3, -8, 8)      # its shield and feet stick out at some angles)


def ball(base, angle, centre, legs=(85, -125, 95, -130, -15, -10)):
    """The tucked body turned `angle` (hips ccw) with the ball's middle at `centre` from the ground point."""
    p = copy.deepcopy(base)
    h = ma.vec(p["bones"]["hips"])
    p["bones"]["hips"] = [angle, h[1], h[2]]
    tR, sR, tL, sL, fR, fL = legs
    p["bones"].update({"thigh.R": tR, "shin.R": sR, "foot.R": [fR, 15, 0], "thigh.L": tL, "shin.L": sL,
                       "foot.L": [fL, 5, 0]})
    p.pop("ik", None)
    o = rot2(BALL_O, angle)
    p["root"] = [r(centre[0] - HIPS[0] - o[0]), r(centre[1] - HIPS[1] - o[1])]
    return p


def double_jump():
    base = pose([0, 4], legs=(80, -120, 95, -125, -10, -10), hips=[-8, 0, 10], spine=-6, chest=[-6, 0, 12],
                sword=(40, 95, 10, 20), shield=(45, 55, -10), head=[-10, 0, 0])
    c = (6, 52)
    flips = [ball(base, -8 - 90 * k, c, legs=(80, -120, 95, -125, -10, -10)) for k in (1, 2, 3)]
    out = pose([0, 3], legs=(40, -70, 60, -80, -15, -10), hips=[-4, 0, 10], spine=-2, chest=[-2, 0, 12],
               sword=(30, 70, 0, 24), shield=(45, 45, -6))
    ext = pose([0, 1], base=FALL["bones"], legs=(-5, -25, 25, -40, -20, -12))
    return move("double_jump", 24, [("tuck", ball(base, -8, c), None), ("flip1", flips[0], None),
                                    ("flip2", flips[1], None), ("flip3", flips[2], None), ("out", out, None),
                                    ("open", ext, None)],
                at=[0, 3, 6, 9, 12, 17], note="A front flip, tucked round his middle, then the legs open.")


def land():
    imp = pose(rt(0, -10), ik=feet(rt(0, -10)), hips=[-16, 0, 10], spine=-10, chest=[-8, 0, 14],
               sword=(15, 30, -55, 30), shield=(25, 55, 0))
    mid = mix(imp, GUARD, 0.5, root=rt(0, -5), ik=feet(rt(0, -5)))
    return move("land", 8, [("impact", imp, None), ("rise", mid, None), ("guard", GUARD, None)], at=[0, 3, 6],
                note="Absorb in a deep squat, rise to the guard (GETUP plays it over its 30 frames).")


def skid():
    brake = lambda root: feet(root, R=-9, L=23, zL=5.5, aL=22)          # front heel down, toe up
    a = pose(rt(-3, -4), ik=brake(rt(-3, -4)), hips=[10, 0, 10], spine=6,
             chest=[4, 0, 16], neck=0, sword=(-55, 30, -80, 30), shield=(45, 40, -15))
    b = pose(rt(-4, -6), ik=brake(rt(-4, -6)), hips=[14, 0, 10], spine=8,
             chest=[4, 0, 16], neck=0, sword=(-60, 25, -85, 32), shield=(50, 35, -18))
    c = pose(rt(-3, -5), ik=brake(rt(-3, -5)), hips=[8, 0, 10], spine=[4, 0, 21], chest=[2, 0, 46], neck=0,
             sword=(-30, 60, -60, 25), shield=(40, 45, -10),
             head=ma.head_for({"hips": [8, 0, 10], "spine": [4, 0, 21], "chest": [2, 0, 46], "neck": 0},
                              ma.rot(0, 0, 45) @ TARGET))
    return move("skid", 12, [("brake", a, None), ("dig", b, None), ("turn", c, None)], at=[0, 4, 8],
                note="Leaning back on the front heel, the body starts to turn (RUN_TURN; the sim flips him at the end).")


def shield_hold():
    a = pose(rt(0, -7), ik=feet(rt(0, -7)), hips=[-8, 0, 10], spine=-6, chest=[-4, 0, 6], neck=6,
             sword=(-28, 72, -30, 18), shield=(58, 28, -4, 24))
    b = pose(rt(0, -8), ik=feet(rt(0, -8)), hips=[-8, 0, 10], spine=-7, chest=[-5, 0, 6], neck=6,
             sword=(-27, 74, -31, 18), shield=(57, 29, -4, 24))
    return move("shield", 40, [("block", a, None), ("brace", b, None)], loop=True, at=[0, 20],
                note="Crouched behind the shield held out in front, sword back.")


def dizzy():
    base = dict(hips=[-4, 0, 10], neck=8, sword=(-4, 14, -75, 12), shield=(6, 46, -35, 18))
    seq = []
    for i, (root, spine, chest, head) in enumerate([
            (rt(0, -6), -8, [-6, 7, 12], [-14, 10, 6]), (rt(1, -8), -12, [-8, 0, 12], [-24, 0, 12]),
            (rt(0, -6), -8, [-6, -7, 12], [-14, -10, 4]), (rt(-1, -5), -5, [-4, 0, 12], [-8, 2, -6])]):
        seq.append((f"sway{i}", pose(root, ik=feet(root), spine=spine, chest=chest, head=head, **base), None))
    return move("dizzy", 80, seq, loop=True, at=[0, 20, 40, 60], note="Swaying, head lolling, sword and shield drooping.")


# ---------------------------------------------------------------- walk and run: step paths at the game's own speed
# The view plays a cycle at the fighter's ground speed over the cycle's "ground" (docs/MVP.md 8.6), and it reads as
# planted only between 0.75x and 1.25x its drawn rate, so each cycle is made for the game's full speed: P =
# core/fighter.gd WALK_SPEED or RUN_SPEED x 2 / 256 px a frame, one drawing a frame (a held drawing would slide P a
# frame). A planted foot moves back P a frame; at these speeds both feet leave the ground between steps (a jog, as the
# doll's). Per cycle: the flat-foot ankle x at the strike and at toe-off (the stance covers the difference at P), the
# foot's angle there (+ toe up), the swinging foot's lift, back kick and reach, and the body's lowest (mid-stance) and
# highest (mid-flight) height in whole screen px.
FOOT_BALL, FOOT_HEEL = (7.0, -2.8), (-3.0, -4.05)     # the trial foot's ball joint and heel end from its ankle
UPPER_BODY = ("hips", "spine", "chest", "neck", "upperarm.R", "forearm.R", "hand.R", "upperarm.L", "forearm.L",
              "hand.L", "foot.R", "foot.L")
GAIT = {"walk": dict(n=20, strike_x=23, off_x=-28, strike=14, toe_off=-30, lift=2.4, kick=1.5, reach=1, low=-8.5, high=-7,
                     walk=True),        # long low steps, the foot skimming the ground: see guard_walk
        "run": dict(n=14, strike_x=10, off_x=-14, strike=8, toe_off=-45, lift=7, kick=14, reach=2, low=-4, high=0)}


def ankle(A, lift, a):
    """Ankle target [x, z, foot] for a foot whose flat ankle would be at x = A, lifted `lift`, turned `a` degrees
    (+ toe up about the heel's end, - heel up about the ball joint, the points render_hf turns his foot about), so the
    part still on the ground stays where the flat foot's is."""
    px, pz = FOOT_HEEL if a > 0 else FOOT_BALL
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return [r(A + px - px * c + pz * s), r(4.1 + lift + pz - px * s - pz * c), r(a)]


def step(phi, g, P, fac):
    """One foot at step phase phi (0 = heel strike): its ankle target and toe ccw. Down: heel strike toe up, flat, then
    up on the ball (toes kept flat), the part on the ground moving back P screen px a frame: a leg's x shows on screen
    times fac, the leg plane's foreshortening this frame (0.848 at hips twist 0, as K's). In the air: it folds up
    behind, swings through and reaches before the next strike (tools/art/gait.py's step path)."""
    A0, A1, n, walk = g["strike_x"], g["off_x"], g["n"], g.get("walk")
    st = (A0 - A1) * SX / (P * n)
    if phi < st:
        u = phi / st
        a = g["strike"] * (1 - u / 0.2) if u < 0.2 else 0.0 if u < 0.55 else g["toe_off"] * gait.smooth((u - 0.55) / 0.45)
        return ankle((A0 * SX - P * phi * n) / fac, 0.0, a), r(max(0.0, -a))
    u = (phi - st) / (1 - st)
    A = A1 + (A0 - A1) * gait.smooth(u) + g["reach"] * math.sin(math.pi * u ** 3)
    if walk:    # on the stance's scale, so the foot leaves and lands where it is planted; skimming: a flat-topped lift
        A, rise = A * SX / fac, math.sqrt(math.sin(math.pi * u))      # keeps it over 1 px (planted below) to the strike
    else:
        rise = math.sin(math.pi * u)
    lift = g["lift"] * rise + g["kick"] * math.sin(math.pi * min(1.0, u / 0.6)) * (1 - u)
    a = g["toe_off"] + (g["strike"] - g["toe_off"]) * gait.smooth(min(1.0, u / 0.7))
    return ankle(A, lift, a), r(max(0.0, -a) * (1 - u))


def sample(old, t):
    """The upper body of an action file at frame t: a straight blend of the two drawings around it (looping)."""
    ds, L = sorted(old["drawings"], key=lambda d: d["at"]), old["len"]
    t %= L
    i = max(k for k, d in enumerate(ds) if d["at"] <= t)
    a, b = ds[i], ds[(i + 1) % len(ds)]
    w = (t - a["at"]) / ((b["at"] - a["at"]) % L or L)
    pa, pb = old["poses"][a["pose"]]["bones"], old["poses"][b["pose"]]["bones"]
    return {k: [r(x + (y - x) * w) for x, y in zip(ma.vec(pa.get(k, 0)), ma.vec(pb.get(k, 0)))] for k in UPPER_BODY}


def cycle(name, old, note):
    g, P = GAIT[name], gait.game_speed(name)
    n, down = g["n"], 2 * (g["strike_x"] - g["off_x"]) * SX / (P * g["n"])     # the part of a step a foot is down
    seq = []
    for f in range(n):
        ph, s = f / n, (2 * f / n) % 1.0
        if g.get("walk"):           # highest over the planted foot, lowest between steps: a walk's vault
            up = round(g["low"] + (g["high"] - g["low"]) * (1 + math.cos(2 * math.pi * (s - down / 2))) / 2)
            b = guard_walk(ph)
        else:                       # lowest mid-stance, highest in the flight: a run's bounce
            up = round(g["low"] + (g["high"] - g["low"]) * (1 - math.cos(2 * math.pi * (s - down / 2))) / 2)
            b = sample(old, ph * old["len"])        # the near leg strikes at 0 in both, the far leg half a cycle on
        b["head"] = ma.head_for(b, TARGET)
        tw = math.radians(b["hips"][2])
        fac = SX * math.cos(tw) - SY * math.sin(tw)                     # K's denominator, at this hips twist
        (aR, toR), (aL, toL) = step(ph, g, P, fac), step((ph + 0.5) % 1.0, g, P, fac)
        b.update({"toe.R": toR, "toe.L": toL})
        seq.append((f"f{f:02d}", {"root": ma.root_px(0, up), "bones": b, "ik": {"leg.R": aR, "leg.L": aL}}, None))
    a = move(name, n, seq, loop=True, at=list(range(n)), note=(
        f"Made for the game's full speed: a planted foot moves back {P} px a frame (the \"ground\" the view plays it "
        f"by, docs/MVP.md 8.6), one drawing a frame, a foot down {down:.2f} of each step. Legs on step paths (heel "
        f"strike, flat, up on the ball; fold, swing, reach). " + note))
    a["ground"] = P
    return a


def guard_walk(ph):
    """The walk's upper body: the guard's (shield up, sword low), leaning in a little, the pelvis turning with the legs
    (the near hip forward as the near foot strikes) about -6 instead of the guard's 10, so the legs swing nearer the
    picture plane and a step shows longer on screen, the chest turned back to the guard's 22 and swinging 3 against
    the pelvis, the sword arm swinging against the near leg."""
    c = math.cos(2 * math.pi * ph)
    tw = -6 - 5 * c
    b = copy.deepcopy(G)
    b.update({"hips": [-4, 0, r(tw)], "spine": -6, "chest": [-4, 0, r(22 + 3 * c - tw)],
              "upperarm.R": [r(-6 - 10 * c), 16, 0], "upperarm.L": [r(14 + 2 * c), 22, 0]})
    return b


def walk():
    return cycle("walk", None, (
        "A guarded advance: shield up and sword low as in the guard. The game's full walk speed is a run's for his "
        "size, so the steps are long and low instead: a foot is down 0.45 of the cycle, the swinging foot skims 1 to "
        "2.5 px over the ground, and the body is highest over the planted foot, so it reads as a walk."))


def run():
    return cycle("run", ma.run(), "A sprint with a high back kick. The upper body is make_anims.py's run at the same "
                                  "phase; the body is lowest mid-stance, both feet off the ground between steps.")


# ---------------------------------------------------------------- dodges
ROLL_ARMS = dict(sword=(40, 100, 0, 20), shield=(40, 70, -40))


def roll_f():
    dip = pose(rt(0, -8), ik=feet(rt(0, -8)), hips=[-30, 0, 10], spine=-15, chest=[-10, 0, 14], neck=0,
               look=-10, sword=ROLL_ARMS["sword"], shield=(34, 52, -4))       # its shield's rim reached under the floor
    tuck = pose([0, 0], hips=[-30, 0, 10], spine=-15, chest=[-10, 0, 12], neck=-10, head=[-20, 0, 0],
                uR=[40, 20, 0], fR=100, hR=[-150, 0, -40], uL=[50, 22, 0], fL=60, hL=[-20, 12, 0])
    rolls = [ball(tuck, -30 - 90 * k, (4, ROLL_Z + dz)) for k, dz in zip((1, 2, 3, 4), ROLL_F_DZ)]
    # he comes up facing back: the crouch and guard drawn mirrored, as the game mirrors him once the sim turns him
    # round at the end (turning the hips 180 does not work: the leg ik bends the knees towards +x)
    return move("roll_f", 29, [("dip", dip, None), ("roll1", rolls[0], None), ("roll2", rolls[1], None),
                               ("roll3", rolls[2], None), ("roll4", rolls[3], None), ("up", CROUCH, None),
                               ("rise", HALF, None), ("end", GUARD, None)],
                at=[0, 3, 7, 11, 15, 19, 22, 25], mirror=("up", "rise", "end"),
                note="A forward roll over the shoulder; he comes up facing back (the sim turns him round at the end).")


def roll_b():
    dip = pose(rt(0, -12), ik=feet(rt(0, -12)), hips=[-6, 0, 10], spine=-6, chest=[-6, 0, 14], neck=0,
               look=-5, **ROLL_ARMS)
    tuck = pose([0, 0], hips=[-6, 0, 10], spine=-12, chest=[-10, 0, 12], neck=-10, head=[-20, 0, 0],
                uR=[40, 20, 0], fR=100, hR=[-150, 0, -40], uL=[50, 22, 0], fL=60, hL=[-20, 12, 0])
    rolls = [ball(tuck, -6 + 90 * k, (x, ROLL_Z + dz)) for k, dz, x in zip((1, 2, 3, 4), ROLL_B_DZ, (4, 4, 4, 8))]
    # (the last ball 4 px on: its toe touches down where the crouch's toe then stands, not 3.4 px behind it)
    return move("roll_b", 34, [("dip", dip, None), ("roll1", rolls[0], None), ("roll2", rolls[1], None),
                               ("roll3", rolls[2], None), ("roll4", rolls[3], None), ("up", CROUCH, None),
                               ("rise", HALF, None), ("guard", GUARD, None)],
                at=[0, 3, 7, 11, 15, 20, 24, 28], note="A backward roll, up into a crouch, facing the same way.")


def spot_dodge():
    a = pose(rt(0, -5), ik=feet(rt(0, -5)), hips=[-6, 0, 10], spine=-6, chest=[-6, 0, 6],
             sword=(-10, 70, -40), shield=(30, 60, -6))
    b = pose(rt(0, -9), ik=feet(rt(0, -9)), hips=[-10, 0, 10], spine=[-8, 0, -20], chest=[-6, 0, -30], neck=0,
             head=[-10, 0, -20], sword=(-20, 80, -50, 10), shield=(20, 70, -10, 18))
    c = mix(b, GUARD, 0.5, root=rt(0, -5), ik=feet(rt(0, -5)))
    return move("spot_dodge", 25, [("duck", a, None), ("dodge", b, None), ("back", c, None), ("guard", GUARD, None)],
                at=[0, 2, 16, 20], note="Ducks and turns away from the camera (into the background) while safe, 2-16.")


def air_dodge():
    a = pose([0, 2], legs=(60, -100, 78, -112, -10, -6), hips=[-8, 0, 10], spine=-6, chest=[-4, 0, 12],
             sword=(30, 80, -10, 18), shield=(35, 55, -6))
    b = pose([0, 3], legs=(75, -120, 90, -125, -15, -10), hips=[-12, 0, 0], spine=[-8, 0, -25], chest=[-6, 0, -30],
             neck=0, head=[-10, 0, -20], sword=(35, 100, -20, 12), shield=(30, 70, -10, 18))
    c = mix(b, FALL, 0.5)
    return move("air_dodge", 52, [("tuck", a, None), ("dodge", b, None), ("open", c, None), ("fall", FALL, None)],
                at=[0, 3, 30, 40], note="Tucked and turned away while safe (3-29), then back to the fall.")


# ---------------------------------------------------------------- being hit
def hit():
    a = pose(rt(-5, -4), ik=feet(rt(-5, -4)), hips=[22, 0, 6], spine=14, chest=[14, 0, 18], neck=-8,
             head=[16, 0, 12], sword=(-85, 25, -110, 48), shield=(95, 10, -55, 40))
    b = pose(rt(-4, -6), ik=feet(rt(-4, -6)), hips=[10, 0, 8], spine=6, chest=[6, 0, 18], neck=-4,
             head=[8, 0, 6], sword=(-60, 35, -60, 38), shield=(65, 25, -35, 32))
    c = mix(b, GUARD, 0.45, root=rt(-2, -5), ik=feet(rt(-2, -5)))
    return move("hit", 14, [("snap", a, None), ("reel", b, None), ("steady", c, None)], at=[0, 4, 9],
                note="Snapped back hard by the hit (body bent back, head back, sword flung out low, shield knocked "
                     "up), sags into a recoil, then steadies (held for the rest of the hitstun).")


def tumble():
    base = pose([0, 0], legs=(30, -60, -20, -30, -20, -20), hips=[20, 0, 10], spine=4, chest=[6, 0, 16], neck=-4,
                head=[10, 0, 0], uR=[-90, 40, 0], fR=30, hR=[-60, 0, -40], uL=[100, 30, 0], fL=20, hL=[-30, 12, 0])
    seq = []
    for k, a in enumerate((20, 110, 200, 290)):
        p = copy.deepcopy(base)
        p["bones"]["hips"] = [a, 0, 10]
        o = rot2((0, 6), a)
        p["root"] = [r(-o[0]), r(50 - HIPS[1] - o[1])]
        seq.append((f"spin{k}", p, None))
    return move("tumble", 32, seq, loop=True, at=[0, 8, 16, 24], note="Spinning backward, limbs flung out.")


# ---------------------------------------------------------------- the ledge (poses made against the corner)
def hang_pose(legs=(40, -100, 45, -105, -25, -25), look=18):
    root = (-12, -72)
    p = pose(root, legs=legs, hips=[-6, 0, 10], spine=0, chest=[2, 0, 12], neck=0, look=look,
             shield=(-15, 15, 0, 14))
    reach(root, p["bones"], (PALM, 0.5))
    return p


def ledge_hang():
    a, b = hang_pose(), hang_pose(legs=(36, -96, 48, -108, -22, -28), look=16)
    c = corner(0, 1, 0)
    return move("ledge_hang", 60, [("hang", at_ledge(a, c), None), ("sway", at_ledge(b, c), None)], loop=True,
                at=[0, 30], note="One-arm hang, sword hand on the ledge, knees against the wall, looking up.")


def climb_poses():
    """The climb against the corner: (root, legs or ik, torso, palm on the ledge or None, extra)."""
    out = []
    # pull: elbow in front, body up 8 px
    p = pose((-10, -66), legs=(60, -110, 30, -90, -20, -20), hips=[-10, 0, 10], spine=-4, chest=[0, 0, 12],
             neck=0, look=10, shield=(0, 40, 0, 16))
    reach(p["root"], p["bones"], (PALM - 1, 0.5)); out.append(p)
    # chest over the ledge, the shield-side knee up
    p = pose((-4, -54), legs=(10, -40, 100, -115, -30, -20), hips=[-30, 0, 10], spine=-15, chest=[-6, 0, 12],
             neck=0, look=0, shield=(40, 60, -20, 18))
    reach(p["root"], p["bones"], (PALM - 1, 0.5)); out.append(p)    # the hand stays on the edge
    # the shield-side foot on the stage, the other leg below the edge
    p = pose((0, -38), ik={"leg.L": [9, 4.1, 0]}, legs=(-10, -30, 0, 0, -30, 0), hips=[-30, 0, 10], spine=-14,
             chest=[-6, 0, 12], neck=0, shield=(40, 60, -20, 18))
    reach(p["root"], p["bones"], (PALM + 6, -3)); out.append(p)     # aimed 3.5 low: it landed 3.5 above the stage
    # rising on that leg, the back knee onto the ledge
    p = pose((4, -28), ik={"leg.L": [9, 4.1, 0], "leg.R": [4, 4.6, -30]}, hips=[-24, 0, 10], spine=-12,
             chest=[-6, 0, 12], neck=2, sword=(10, 60, -40, 18), shield=(35, 62, -10, 20))
    out.append(p)
    # both feet up, crouched
    p = pose((10, -13), ik={"leg.L": [22, 4.1, 0], "leg.R": [5, 4.1, 0]}, hips=[-16, 0, 10], spine=-10,
             chest=[-8, 0, 14], neck=6, sword=(14, 60, -30, 18), shield=(42, 48, -4))
    out.append(p)
    # rising into the guard
    p = pose((19, -10), ik={"leg.L": [33, 4.1, 0], "leg.R": [7, 4.1, 0]}, hips=[-8, 0, 10], spine=-7,
             chest=[-6, 0, 13], sword=(4, 62, -32, 18), shield=(22, 64, -6))
    out.append(p)
    # the guard where the climb ends: 24 screen px past the corner, which is then 24 / SX world px behind him
    e = 24 / SX
    out.append(pose((e, -5.5), ik={"leg.R": [r(e - 14), 4.1, 0], "leg.L": [r(e + 15), 4.1, 0]}))
    return out


def ledge_climb():
    at = [0, 4, 7, 10, 14, 18, 23, 28]
    poses = [hang_pose()] + climb_poses()
    mids = [(a + b - 1) / 2 for a, b in zip(at, at[1:] + [34])]
    seq = [(f"climb{i}", at_ledge(p, corner(m, 34, 40)), None) for i, (p, m) in enumerate(zip(poses, mids))]
    return move("ledge_climb", 34, seq, at=at,
                note="Pull up, knee then foot onto the stage, stand; each drawing posed against the moving corner.")


def raised(p, dz):
    """A standing pose lifted onto a stage top dz above the ground point (root and planted feet)."""
    q = copy.deepcopy(p)
    q["root"] = [q["root"][0], r(q["root"][1] + dz)]
    for s in q.get("ik", {}):
        q["ik"][s] = [q["ik"][s][0], r(q["ik"][s][1] + dz), q["ik"][s][2]]
    return q


def ledge_roll():
    at = [0, 4, 7, 10, 14, 18, 22, 28, 35]
    mids = [(a + b - 1) / 2 for a, b in zip(at, at[1:] + [45])]
    c = [corner(m, 45, 112) for m in mids]
    over = pose((0, -37), legs=(60, -100, 80, -120, -20, -20), hips=[-80, 0, 10], spine=-15, chest=[-10, 0, 12],
                neck=-10, head=[-15, 0, 0], uR=[40, 20, 0], fR=100, hR=[-150, 0, -40], uL=[50, 22, 0], fL=60,
                hL=[-20, 12, 0])
    tuck = pose([0, 0], hips=[-30, 0, 10], spine=-15, chest=[-10, 0, 12], neck=-10, head=[-20, 0, 0],
                uR=[40, 20, 0], fR=100, hR=[-150, 0, -40], uL=[50, 22, 0], fL=60, hL=[-20, 12, 0])
    seq = [("hang", at_ledge(hang_pose(), c[0])), ("pull", at_ledge(climb_poses()[0], c[1])),
           ("over", at_ledge(over, c[2]))]
    for k, a in enumerate((-170, -260, -350)):                 # rolling along the stage top, under the fighter
        seq.append((f"roll{k}", ball(tuck, a, (4, ROLL_Z + LEDGE_ROLL_DZ[k] + c[3 + k][1]))))
    for n, p, ci in (("up", CROUCH, c[6]), ("rise", mix(CROUCH, GUARD, 0.5), c[7]), ("guard", GUARD, c[8])):
        seq.append((n, raised(p, ci[1])))
    return move("ledge_roll", 45, [(n, p, None) for n, p in seq], at=at,
                note="Pull up, throw the body over the edge, roll along the stage, stand; posed against the moving corner.")


# ---------------------------------------------------------------- ground attacks
def jab2():
    W = pose(rt(-2, -1), ik=feet(rt(-2, -1)), hips=[2, 0, 10], spine=0, chest=[0, 0, 30],
             sword=(-20, 60, -40, 18), shield=(5, 80, -10, 22))
    H = pose(rt(8, -3), ik=feet(rt(8, -3), L=22), hips=[-12, 0, 10], spine=-8, chest=[-8, 0, -20], neck=6,
             sword=(-40, 45, -45, 22), shield=(86, 4, 0, 14))
    F = pose(rt(9, -3), ik=feet(rt(9, -3), L=22), hips=[-12, 0, 10], spine=-8, chest=[-9, 0, -22], neck=6,
             sword=(-40, 45, -45, 22), shield=(88, 2, 2, 14))
    # the front foot lifted as it steps home: on the ground it dragged 3 px
    R = mix(F, GUARD, 0.5, root=rt(4, -2), ik=feet(rt(4, -2), L=18, zL=7.1))
    return move("jab2", 20, [("coil", W, "windup"), ("bash", H, "hit"), ("push", F, "follow"), ("back", R, "recover"),
                             ("guard", GUARD, "ready")], note="A shield bash straight ahead, sword drawn back.")


def jab3():
    W = pose(rt(-3, -3), ik=feet(rt(-3, -3)), hips=[4, 0, 10], spine=2, chest=[2, 0, 30],
             sword=(-60, 60, -110, 24), shield=(20, 70, -6))
    S = pose(rt(1, -3), ik=feet(rt(1, -3)), hips=[-4, 0, 10], spine=-4, chest=[-4, 0, 14],
             sword=(10, 30, -40, 18), shield=(18, 72, -6))
    H1 = pose(rt(5, -1), ik=feet(rt(5, -1)), hips=[-6, 0, 10], spine=-4, chest=[0, 0, 0],
              sword=(110, 10, 35, 14), shield=(10, 78, -6), look=5)
    H2 = pose(rt(5, 0), ik=feet(rt(5, 0)), hips=[-2, 0, 10], spine=0, chest=[4, 0, -4],
              sword=(150, 5, 70, 12), shield=(5, 80, -6), look=10)
    F = pose(rt(4, 0), ik=feet(rt(4, 0)), hips=[0, 0, 10], spine=2, chest=[6, 0, 0],
             sword=(165, 10, 110, 12), shield=(5, 80, -6), look=8)
    R = mix(F, GUARD, 0.5, root=rt(2, -2), ik=feet(rt(2, -2)))
    return move("jab3", 30, [("low", W, "windup"), ("sweep", S, "swing"), ("rise", H1, "hit"), ("high", H2, "hit"),
                             ("over", F, "follow"), ("back", R, "recover"), ("guard", GUARD, "ready")],
                note="A rising slash from low behind to high in front, the finisher.")


LUNGE_IK = {"leg.R": [-12.6, 7.1, -30], "leg.L": [26, 4.6, 0]}


def ftilt():
    W = pose(rt(-4, -4), ik=feet(rt(-4, -4)), hips=[6, 0, 10], spine=2, chest=[2, 0, 32],
             sword=(-80, 70, -100, 26), shield=(25, 68, -6))
    S = pose(rt(3, -6), ik={"leg.R": feet(rt(3, -6))["leg.R"], "leg.L": [21, 7, 0]}, hips=[-6, 0, 10], spine=-6,
             chest=[-6, 0, 16], sword=(30, 40, -15, 18), shield=(25, 66, -6))
    H = pose(rt(10, -9), ik=LUNGE_IK, toR=30, hips=[-12, 0, 10], spine=-12, chest=[-10, 0, -6], neck=6,
             sword=(95, 0, 2, 12), shield=(-10, 80, -6))
    F = pose(rt(11, -10), ik=LUNGE_IK, toR=30, hips=[-12, 0, 10], spine=-12, chest=[-10, 0, -6], neck=6,
             sword=(92, 0, -2, 12), shield=(-10, 80, -6))
    R = mix(F, GUARD, 0.5, root=rt(6, -7), ik={"leg.R": [-14.7, 5.7, -15], "leg.L": [26, 4.6, 0]})
    return move("ftilt", 30, [("guard", GUARD, "ready"), ("draw", W, "windup"), ("step", S, "swing"),
                              ("lunge", H, "hit"), ("reach", F, "follow"), ("back", R, "recover"),
                              ("end", GUARD, "ready")], note="Sword drawn far back, then a long lunging thrust.")


def utilt():
    W = pose(rt(-1, -6), ik=feet(rt(-1, -6)), hips=[-10, 0, 10], spine=-8, chest=[-6, 0, 20],
             sword=(20, 50, -50, 20), shield=(25, 66, -6))
    S = pose(rt(0, -4), ik=feet(rt(0, -4)), hips=[-2, 0, 10], spine=0, chest=[0, 0, 14],
             sword=(80, 20, 20, 16), shield=(20, 70, -6))
    H1 = pose(rt(1, -1), ik=feet(rt(1, -1)), hips=[4, 0, 10], spine=4, chest=[6, 0, 10],
              sword=(140, 10, 60, 12), shield=(15, 74, -6), look=15)
    H2 = pose(rt(0, -1), ik=feet(rt(0, -1)), hips=[6, 0, 10], spine=6, chest=[8, 0, 8],
              sword=(185, 5, 120, 10), shield=(15, 74, -6), look=15)
    F = pose(rt(-1, -2), ik=feet(rt(-1, -2)), hips=[4, 0, 10], spine=4, chest=[4, 0, 12],
             sword=(200, 20, 170, 14), shield=(15, 74, -6), look=8)
    R = mix(F, GUARD, 0.5, root=rt(0, -3), ik=feet(rt(0, -3)))
    return move("utilt", 28, [("low", W, "windup"), ("lift", S, "swing"), ("front", H1, "hit"), ("over", H2, "hit"),
                              ("behind", F, "follow"), ("back", R, "recover"), ("guard", GUARD, "ready")],
                note="An overhead arc from low in front to behind his head.")


def dtilt():
    W = pose(rt(-2, -11), ik=feet(rt(-2, -11)), hips=[-14, 0, 10], spine=-10, chest=[-8, 0, 22],
             sword=(-40, 80, -20, 20), shield=(34, 52, -4))
    H = pose(rt(4, -10), ik=feet(rt(4, -10)), hips=[-20, 0, 10], spine=-14, chest=[-10, 0, 6],      # 2 px less deep
             sword=(70, 15, 0, 14), shield=(30, 55, -4))                                             # than the crouch:
    F = pose(rt(5, -10), ik=feet(rt(5, -10)), hips=[-20, 0, 10], spine=-14, chest=[-10, 0, 6],      # the lean drops
             sword=(72, 12, -3, 14), shield=(30, 55, -4))                                            # the shield's rim
    R = mix(H, CROUCH, 0.5, root=rt(1, -11), ik=feet(rt(1, -11)))
    return move("dtilt", 24, [("draw", W, "windup"), ("poke", H, "hit"), ("reach", F, "follow"), ("back", R, "recover"),
                              ("crouch", CROUCH, "ready")], note="From the crouch, a low thrust along the ground.")


def dash_attack():
    W = pose(rt(-2, -8), ik={"leg.R": [-12, 4.1, 0], "leg.L": [16, 4.1, 0]}, hips=[-20, 0, 10], spine=-10,
             chest=[-8, 0, 4], sword=(-30, 50, -50, 20), shield=(40, 50, -6, 22))
    push = lambda root, L: {"leg.R": [r(-17 - K * root[0]), 7.3, -35], "leg.L": [r(L - K * root[0]), 4.6, 0]}
    # sword=(arm, elbow, blade): the arm's world angle is its own plus the torso's lean (0 down, 90 level forward)
    S = pose(rt(4, -8), ik={**push(rt(4, -8), 0), "leg.L": [22, 6, 0]}, toR=35, hips=[-22, 0, 6], spine=-10,
             chest=[-8, 0, -8], sword=(40, 70, -20, 20), shield=(30, 50, -6, 22))
    H1 = pose(rt(10, -10), ik=push(rt(10, -10), 27), toR=35, hips=[-22, 0, 4], spine=-10, chest=[-8, 0, -14],
              neck=8, sword=(128, 4, 0, 14, 0), shield=(10, 60, -10, 26))
    H2 = pose(rt(12, -11), ik=push(rt(12, -11), 27), toR=35, hips=[-24, 0, 4], spine=-10, chest=[-8, 0, -14],
              neck=8, sword=(132, 2, 2, 14, 0), shield=(8, 60, -10, 26))
    F = pose(rt(11, -11), ik=push(rt(11, -11), 27), toR=35, hips=[-10, 0, 6], spine=-2, chest=[-2, 0, -8],
             neck=4, sword=(104, 8, 0, 16, 0), shield=(-20, 40, -20, 30))     # leaning back, blade still level
    R = mix(F, GUARD, 0.5, root=rt(6, -8), ik={"leg.R": [-14, 4.1, 0], "leg.L": [24, 7.6, 0]})  # front foot lifted, stepping home
    return move("dash_attack", 36, [("crouch", W, "windup"), ("launch", S, "swing"), ("bash", H1, "hit"),
                                    ("drive", H2, "hit"), ("slide", F, "follow"), ("rise", R, "recover"),
                                    ("guard", GUARD, "ready")],
                note="A running thrust: the sword whips forward past the hip and is driven straight out at chest "
                     "height, near shoulder leading, as the front foot plants; he skids leaning back, blade level.")


def usmash():
    C = pose(rt(0, -9), ik=feet(rt(0, -9)), hips=[-18, 0, 10], spine=-12, chest=[-8, 0, 20],
             sword=(-20, 70, -110, 24), shield=(30, 55, -6))
    S = pose(rt(0, -6), ik=feet(rt(0, -6)), hips=[-4, 0, 10], spine=0, chest=[2, 0, 14],
             sword=(90, 40, 60, 14), shield=(20, 70, -6))
    TOES = {"leg.R": [-12.2, 6.8, -25], "leg.L": [16.4, 6.3, -20]}       # ball joint 7 ahead, 2.8 under the ankle
    H1 = pose(rt(0, 3), ik=TOES, toR=25, toL=20, hips=[6, 0, 10], spine=4, chest=[8, 0, 10],
              sword=(175, 5, 92, 10), shield=(5, 70, -20, 26), look=20)
    H2 = pose(rt(0, 3), ik=TOES, toR=25, toL=20, hips=[6, 0, 10], spine=6, chest=[10, 0, 8],
              sword=(185, 0, 110, 10), shield=(5, 70, -20, 26), look=20)
    F = pose(rt(0, -2), ik=feet(rt(0, -2)), hips=[4, 0, 10], spine=4, chest=[6, 0, 10],
             sword=(200, 15, 170, 14), shield=(10, 72, -10, 24), look=10)
    R = mix(F, GUARD, 0.5, root=rt(0, -4), ik=feet(rt(0, -4)))
    dip = mix(GUARD, C, 0.5, root=rt(0, -5), ik=feet(rt(0, -5)))
    return move("usmash", 44, [("dip", dip, "ready"), ("charge", C, "windup"), ("rise", S, "swing"),
                               ("thrust", H1, "hit"), ("peak", H2, "hit"), ("arc", F, "follow"), ("back", R, "recover"),
                               ("end", GUARD, "ready")], note="Charged low, then up on his toes with the sword straight up.")


def dsmash():
    W = pose(rt(0, -6), ik=feet(rt(0, -6)), hips=[-8, 0, 10], spine=-6, chest=[-6, 0, 16],
             sword=(0, 70, -40, 18), shield=(25, 64, -6))
    C = pose(rt(0, -10), ik=feet(rt(0, -10)), hips=[-16, 0, 10], spine=-10, chest=[-8, 0, 24],
             sword=(-35, 20, -150, 24, 0), shield=(34, 52, -4))      # wide: the blade low behind
    HF = pose(rt(3, -9), ik=feet(rt(3, -9)), hips=[-24, 0, 10], spine=-14, chest=[-10, 0, 8],
              sword=(55, 10, -2, 12), shield=(30, 55, -6))
    S = pose(rt(1, -9), ik=feet(rt(1, -9)), hips=[-10, 0, 10], spine=0, chest=[10, 0, 30],
             sword=(-30, 40, -130, 18), shield=(30, 55, -6))
    # behind: sat back, the torso bent 50 degrees towards the back so the arm reaches low; blade level behind the
    # back foot (short_sword.json: "blade level at ankle height behind the back foot"), the shield out in front
    # (the blade turned to point back by the wrist's twist, 180: bending the hand round instead tips it into depth;
    #  with the twist the third number is the hand's own bend, T + u + f + bend, not the blade's angle)
    HB = pose(rt(-3, -10), ik=feet(rt(-3, -10)), hips=[0, 0, 10], spine=22, chest=[33, 0, -30], look=-15,
              sword=(-62, 0, -7, 10, 180), shield=(30, 20, -6))
    F = pose(rt(-2, -10), ik=feet(rt(-2, -10)), hips=[0, 0, 10], spine=20, chest=[30, 0, -30], look=-10,
             sword=(-100, 0, -20, 10, 180), shield=(35, 15, -6))   # swept on up past the target, to knee height
    R = mix(F, GUARD, 0.5, root=rt(-1, -4), ik=feet(rt(-1, -4)))
    R2 = mix(R, GUARD, 0.5, root=rt(0, -2), ik=feet(rt(0, -2)))  # two steps up: one moved the creased heel 1 px
    return move("dsmash", 46, [("crouch", W, "windup"), ("charge", C, "windup"), ("front", HF, "hit"),
                               ("under", S, "swing"), ("behind", HB, "hit"), ("hold", F, "follow"), ("back", R, "recover"),
                               ("rise", R2, "recover"), ("guard", GUARD, "ready")],
                note="Low and wide: a sweep along the ground in front, then one behind.")


# ---------------------------------------------------------------- aerials
AIR = dict(hips=[-6, 0, 10], spine=-4, chest=[-4, 0, 12])


def nair():
    base = pose([0, 2], legs=TUCK, shield=(35, 60, -6), sword=(30, 110, 170, 20), **AIR)
    seq = [("coil", base, "windup")]
    T = torso(base["bones"])                                    # AIR leans 14 forward: arm angle = world - T
    # in front the near shoulder leads (chest turned -20, world -10: the arm near the picture plane, so the blade
    # shows its length; at the guard's 22 a level arm points at the camera); behind, the guard's chest
    for k, (arm, blade, tw, side) in enumerate(((90, 0, -20, 0), (30, -60, -20, 0), (-30, -120, 12, 22),
                                                (-90, -180, 12, 22))):
        seq.append((f"cut{k}", pose([0, 2], legs=TUCK, sword=(r(arm - T), 0, blade, side, 0), shield=(35, 60, -6),
                                    **{**AIR, "chest": [-4, 0, tw]}), "hit"))
    half = tuple(r((x + y) / 2) for x, y in zip(TUCK, (-8, -30, 28, -45, -20, -12)))
    seq.append(("rise", pose([0, 1], legs=half, sword=(150, 20, 110, 20, 0), shield=(40, 50, -6), **AIR), "follow"))
    seq.append(("fall", FALL, "recover"))
    return move("nair", 40, seq, note="Tucked, facing forward: the straight sword arm sweeps the blade level in "
                                      "front, down past the feet and level behind, then up over the shoulder.")


def fair():
    legs = (45, -90, 65, -105, -15, -10)
    W = pose([0, 2], legs=legs, hips=[6, 0, 10], spine=4, chest=[4, 0, 20], sword=(160, 30, 150, 14),
             shield=(30, 60, -6), look=5)
    S = pose([0, 2], legs=legs, hips=[0, 0, 10], spine=0, chest=[0, 0, 14], sword=(150, 10, 80, 12), shield=(30, 60, -6))
    BACK = (-25, 30, 15, 26)                                   # shield swung back, behind him
    H1 = pose([0, 2], legs=legs, hips=[-10, 0, 10], spine=-8, chest=[-8, 0, 8], sword=(95, 5, -20, 12, 0),
              shield=BACK)
    H2 = pose([0, 2], legs=legs, hips=[-14, 0, 10], spine=-10, chest=[-10, 0, 8], sword=(60, 5, -60, 14, 0),
              shield=BACK)
    F = pose([0, 3], legs=(70, -120, 85, -125, -15, -10), hips=[-12, 0, 10], spine=-10, chest=[-10, 0, 8],
             sword=(30, 30, -100, 16, 0), shield=BACK)
    return move("fair", 36, [("raise", W, "windup"), ("over", S, "swing"), ("cut", H1, "hit"), ("down", H2, "hit"),
                             ("through", F, "follow"), ("fall", FALL, "recover")],
                note="Sword raised behind his head, then a chop down in front.")


def bair():
    legs = (40, -80, 70, -110, -15, -10)
    W = pose([0, 2], legs=legs, hips=[4, 0, 10], spine=2, chest=[0, 0, 30], sword=(30, 110, 175, 16, 0),
             shield=(30, 60, -6))
    S = pose([0, 2], legs=legs, hips=[0, 0, 10], spine=0, chest=[0, 0, 20], sword=(-40, 40, 170, 24, 0),
             shield=(30, 60, -6))
    H1 = pose([0, 2], legs=(-30, -40, 60, -100, -25, -10), hips=[-10, 0, 10], spine=-8, chest=[-6, 0, 8],
              sword=(-66, 0, 180, 20, 0), shield=(30, 60, -6))
    H2 = pose([0, 2], legs=(-32, -38, 60, -100, -25, -10), hips=[-10, 0, 10], spine=-8, chest=[-6, 0, 8],
              sword=(-68, 0, 182, 20, 0), shield=(30, 60, -6))
    F = pose([0, 2], legs=legs, hips=[-6, 0, 10], spine=-4, chest=[-4, 0, 10], sword=(-50, 15, 200, 22, 0),
             shield=(30, 60, -6))
    return move("bair", 36, [("draw", W, "windup"), ("swing", S, "swing"), ("thrust", H1, "hit"),
                             ("reach", H2, "hit"), ("back", F, "follow"), ("fall", FALL, "recover")],
                note="Sword drawn across his front, then thrust straight behind him, a leg kicked back.")


def uair():
    legs = (60, -100, 75, -110, -15, -10)
    W = pose([0, 2], legs=legs, hips=[-8, 0, 10], spine=-6, chest=[-4, 0, 16], sword=(30, 60, -40, 18),
             shield=(35, 55, -6))
    H1 = pose([0, 2], legs=legs, hips=[2, 0, 10], spine=0, chest=[4, 0, 12], sword=(140, 10, 60, 12),
              shield=(35, 55, -6), look=20)
    H2 = pose([0, 2], legs=legs, hips=[6, 0, 10], spine=2, chest=[8, 0, 10], sword=(185, 5, 120, 10),
              shield=(35, 55, -6), look=20)
    F = pose([0, 2], legs=legs, hips=[4, 0, 10], spine=2, chest=[6, 0, 10], sword=(200, 20, 170, 14),
             shield=(35, 55, -6), look=10)
    return move("uair", 34, [("low", W, "windup"), ("front", H1, "hit"), ("over", H2, "hit"), ("behind", F, "follow"),
                             ("fall", FALL, "recover")], note="An arc over his head from front to back.")


def dair():
    W1 = pose([0, 2], legs=(30, -60, 45, -70, -15, -10), hips=[4, 0, 10], spine=4, chest=[4, 0, 14],
              sword=(150, 20, 100, 14), shield=(35, 55, -6), look=10)
    W2 = pose([0, 3], legs=(60, -110, 70, -115, -15, -10), hips=[6, 0, 10], spine=4, chest=[6, 0, 14],
              sword=(170, 20, 120, 12), shield=(35, 55, -6), look=10)
    S = pose([0, 2], legs=(80, -130, 90, -130, -15, -10), hips=[-4, 0, 10], spine=-2, chest=[-2, 0, 12],
             sword=(100, 40, 0, 16), shield=(35, 55, -6))
    leg, BACK = (60, -110, 95, -135, -15, -10), (-30, 40, 0, 26)
    H1 = pose([0, 4], legs=leg, hips=[-6, 0, 10], spine=-6, chest=[-4, 0, 12], sword=(40, 20, -90, 10, 0),
              shield=BACK, look=-15)
    H2 = pose([0, 3], legs=leg, hips=[-6, 0, 10], spine=-6, chest=[-4, 0, 12], sword=(36, 22, -92, 10, 0),
              shield=BACK, look=-15)
    F = pose([0, 3], legs=leg, hips=[-6, 0, 10], spine=-6, chest=[-4, 0, 12], sword=(30, 28, -95, 12, 0),
             shield=BACK, look=-10)
    return move("dair", 46, [("raise", W1, "windup"), ("high", W2, "windup"), ("down", S, "swing"), ("stab", H1, "hit"),
                             ("drive", H2, "hit"), ("hold", F, "follow"), ("fall", FALL, "recover")],
                note="Sword raised high, then stabbed straight down between his knees.")


MOVES = [idle, victory, walk, run, crouch, jumpsquat, jump, fall, double_jump, land, skid, shield_hold, dizzy, roll_f, roll_b,
         spot_dodge, air_dodge, hit, tumble, ledge_hang, ledge_climb, ledge_roll,
         jab2, jab3, ftilt, utilt, dtilt, dash_attack, usmash, dsmash, nair, fair, bair, uair, dair]


def main(only=None):
    OUT.mkdir(exist_ok=True)
    for f in MOVES:
        a = f()
        if only and a["name"] not in only:
            continue
        (OUT / f"{a['name']}.json").write_text(json.dumps(a, indent=1), encoding="utf-8")
        print(f"MVP ANIM OK {a['name']}: {len(a['drawings'])} drawings at {[d['at'] for d in a['drawings']]}")


def selfcheck():
    assert abs(K - 0.141) < 0.001
    assert feet([0, 0]) == {"leg.R": [-14, 4.1, 0], "leg.L": [15, 4.1, 0]}
    assert GUARD["bones"]["head"] == [4.0, 0.0, -4.0] and GUARD["bones"]["hand.R"] == [-85, 0, -40]
    assert pose([0, 0], sword=(-6, 66, -33))["bones"]["hand.R"] == [-85, 0, -40]
    assert pose([0, 0], shield=(14, 74, -6))["bones"]["hand.L"] == [4, 12, 0]
    s = shoulder([0, 0], {})
    assert abs(s[0] - SHOULDER_R[0]) < 1e-9 and abs(s[1] - SHOULDER_R[1]) < 1e-9
    p = {"hips": [0, 0, 10]}
    x = SHOULDER_R[0] - REACH_FIX                                               # reach() aims REACH_FIX further on
    reach([0, 0], p, (x, SHOULDER_R[1] - UPPER - FORE + 0.02))                  # straight down: arm near rest
    assert abs(p["upperarm.R"][0]) < 4 and abs(p["forearm.R"]) < 6, p
    reach([0, 0], p, (x + UPPER, SHOULDER_R[1] + FORE))                         # elbow out in front, forearm up
    assert abs(p["upperarm.R"][0] - 90) < 0.5 and abs(p["forearm.R"] - 90) < 0.5, p


if __name__ == "__main__":
    selfcheck()
    main(sys.argv[1:] or None)

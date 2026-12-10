"""The Ronin's animations as action files (same format as the Gladiator's: tools/art/trial3d/README.md).

  python -B tools/art/model3d/fighter.py ronin anims [move ...]    writes tools/art/model3d/anims_ronin/<move>.json

His style, against the Gladiator's (who chops down from above behind a shield): a low two-handed guard with the
blade behind him, and cuts that sweep round from there and rise. He steps into his big cuts and ends long and low.
Made the way the owner accepted for the Gladiator (refine.py): every part has its own keys on its own frames, a
swing takes two frames and passes its hit, slow parts hold, a new drawing only when something moved.

On top of refine.py's parts (root, hips, spine, chest, neck, look, sword, shield, feet, toes):
- shield = his off arm's own angles (upper, fore, tilt, side, twist), as make_mvp.py's; they place the elbow, and the
  hand too when it is off the sword.
- grip: 0 to 100, how much the off hand is on the handle (render_hf.py puts it there).
- sword's third number is the blade's angle on screen, exactly (0 = forward, 90 = up): render_hf.py lays the blade
  flat to the picture (aim_blade), so its whole length always shows. flat: 1 = that, 0 = the arm's own angles.
- edge: -1 = cutting edge on the clockwise side (down when the blade points forward: a falling cut), +1 = the other
  side (a rising cut); between, the blade is rolled toward the viewer.
Lengths, hit and charge frames: art/anims/timings.json classes.katana, the same numbers as content/moves/katana.json.
"""
import json, math, pathlib, sys

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent), str(HERE.parents[1])]
import make_anims as ma
import make_mvp as mm
import refine as rf

ROOT = HERE.parents[3]
CFG = json.loads((HERE / "ronin.json").read_text(encoding="utf-8"))
mm.CLS = json.loads((ROOT / "art/anims/timings.json").read_text(encoding="utf-8"))["classes"][CFG["moves"]]
# his full walk and run speeds in art px a frame (content/fighters/ronin.json, sub-pixels x 2 / 256)
_T = json.loads((ROOT / "content/fighters/ronin.json").read_text(encoding="utf-8"))["tuning"]
rf.SPEED = {"walk": _T["walk_speed"] / 128, "run": _T["run_speed"] / 128}
r, Tracks, acted = mm.r, rf.Tracks, rf.acted

_build = rf.build


def build(v):
    """refine.build, plus his two extra parts."""
    p = _build(v)
    p["bones"]["grip"] = r(v.get("grip", (100,))[0] / 100)
    p["bones"]["blade"] = [r(v["sword"][2]), r(v.get("edge", (-1,))[0]), r(v.get("flat", (1,))[0])]
    return p


rf.build = build                # acted() looks build up at call time


def done(a, note_from="refine.py"):
    a["_note"] = a["_note"].replace(note_from, "fighters/ronin_anims.py")
    return a


# ---------------------------------------------------------------- his guard
# sword = (upper arm, forearm, the blade's angle on screen, upper arm out to the side, hand twist)
# Upright, turned a little to us, both hands in front of the belt and the point forward and up, so the whole blade
# shows in front of him (a blade held low across the legs hides behind his plate skirt).
FEET = (-11, 11, 4.1, 4.1, 0, 0)
GUARD = dict(root=(0, -1), hips=(-2, 0, 16), spine=-2, chest=(-2, 0, 28), neck=2, look=0,
             sword=(38, 52, 22, 16, 0), shield=(30, 60, 0, 10, 0), grip=100, edge=-1,
             feet=FEET, toes=(0, 0))


def lab():
    """Not a move: candidate poses side by side, to pick his guard and key poses from (fighter.py ronin render lab)."""
    T = Tracks()
    up = dict(root=(0, -1), hips=(-2, 0, 26), spine=-2, chest=(-2, 0, 44), neck=2, look=0, grip=0, edge=-1,
              sword=(-12, 34, -28, 28, 0), shield=(42, 78, 0, 14, 0), feet=(-11, 11, 4.1, 4.1, 0, 0), toes=(0, 0))
    cands = [
        dict(up),                                                                       # upright, one hand, fist up
        {**up, "look": 14},
        {**up, "look": -14},
        {**up, "neck": -8, "look": 8},
        {**up, "sword": (0, 30, -28, 40, 0)},                                           # sword hand further out to us
        {**up, "sword": (10, 30, -20, 30, 0), "shield": (30, 96, 0, 20, 0)},
        {**up, "grip": 100, "sword": (16, 44, -30, 24, 0), "shield": (20, 50, 0, 10, 0)},           # two hands, low
        {**up, "grip": 100, "sword": (30, 70, 24, 24, 0), "shield": (30, 60, 0, 10, 0)},            # two hands, point up
    ]
    for i, c in enumerate(cands):
        T.key(i * 4, "hold", **c)
    return done(acted("lab", len(cands) * 4, T, [(i * 4, None) for i in range(len(cands))], "Candidate poses."))


# ---------------------------------------------------------------- the sample's four moves
def idle():
    """64 frames, a loop. The low guard of his reference sheet: both hands at the belt, the blade forward and down.
    He breathes: the body sinks 1 px and comes back, the chest a beat after the hips, and the blade's point drifts
    down and up after the hands."""
    T = Tracks()
    T.key(0, **GUARD)
    T.key(16, "io", spine=-3, chest=(-3, 0, 28))
    T.key(24, "io", root=(0, -2), sword=(39, 53, 21, 16, 0))
    T.key(36, "io", spine=-4, chest=(-4, 0, 28), sword=(40, 54, 19, 16, 0), shield=(31, 61, 0, 10, 0))
    T.key(52, "io", root=(0, -1), spine=-3, chest=(-3, 0, 28), sword=(39, 53, 21, 16, 0))
    T.key(64, "io", spine=-2, chest=(-2, 0, 28), sword=GUARD["sword"], shield=GUARD["shield"])
    a = done(acted("idle", 64, T, [(0, None)], idle.__doc__, deg=0.9))
    a["loop"] = True
    return a


# n 20, the Gladiator's: at 14 a step was 3.5 drawings on twos and the legs strobed (the owner: "it all looks good
# ecept the run"). Long bounding steps instead, and a deeper lean than the Gladiator's.
rf.GAITS = {**rf.GAITS, "run": dict(n=20, strike_x=12, off_x=-15, strike=2, toe_off=-50, lift=8, kick=15, low=-6, high=-1,
                                    lean=(-12, -9, -9), hips_tw=3, chest_tw=6, rock=2,
                                    arm=(0, 0, 0), fore=(0, 0, 0), pitch=(0, 0, 0), shield=(0, 0, 0, 0, 0, 0))}


def run():
    """20 frames a cycle at his full run speed. Leaning in, long bounding steps, both hands on the sword at his
    right hip with the blade forward and a little up (his reference sheet's run): the hands ride the bounce and the
    blade's point nods a beat after them."""
    def arms(w, late):
        pitch = r(14 + 7 * late + 3 * w(0.13))
        return dict(sword=(r(22 + 6 * w(0.02)), r(64 + 5 * late), pitch, 10, 0), shield=(r(34 + 6 * w(0.04)), 60, 0, 10, 0),
                    grip=1.0, blade=[pitch, -1, 1])
    return done(rf.cycle("run", run.__doc__.split(". ", 1)[1], arms))


def jab1():
    """20 frames, active 5 and 6. A short level cut from the low guard: the hands drop back to the hip as the chest
    turns away, then the hips go and the blade snaps up to level with the arms thrown straight; it passes the hit by
    a few degrees, hangs, and the body is home before the hands."""
    T = Tracks()
    T.key(0, **GUARD)
    T.key(2, "out", root=(-2, -3), hips=(-2, 0, 14), chest=(-2, 0, 26), sword=(-2, 62, -24, 10, 0),
          shield=(10, 70, 0, 10, 0))
    T.key(3, "hold", sword=(-4, 64, -22, 10, 0))
    T.key(4, "in", root=(1, -3), hips=(-5, 0, 8))
    T.key(5, "lin", root=(9, -6), hips=(-10, 0, 6), spine=-10, chest=(-12, 0, 4), sword=(80, 4, 2, 10, 0),
          shield=(70, 12, 0, 10, 0), feet=(-16, 22, 4.1, 4.1, 0, 0))
    T.key(6, "lin", root=(10, -6), sword=(82, 2, -3, 10, 0))
    T.key(9, "out", sword=(78, 6, -7, 10, 0), chest=(-12, 0, 2))
    T.key(13, "io", root=(4, -3), hips=(-5, 0, 10), spine=-5, chest=(-6, 0, 12), feet=(-16, 19, 4.1, 4.1, 0, 0))
    T.key(15, "io", sword=(34, 34, -22, 10, 0), shield=(40, 36, 0, 10, 0))
    T.key(17, "io", root=(0, -2), hips=(-4, 0, 10), spine=-4, chest=(-4, 0, 16), feet=FEET)
    T.key(19, "out", sword=GUARD["sword"], shield=GUARD["shield"])
    return done(acted("jab1", 20, T, [(0, "ready"), (1, "windup"), (5, "hit"), (7, "follow"), (10, "recover"),
                                      (18, "ready")], jab1.__doc__, trails=(5,)))


def fsmash():
    """50 frames, charge on 5, active 13 and 14; the game slides him 10 px forward on 9 to 12. He rocks back and
    lifts the sword beside his head, edge forward (the charge holds there), sinks, then drives off the back foot:
    the front foot reaches out during the slide and stamps as the blade comes over and cuts down through, ending
    in the deep lunge of his reference sheet, the point low. He hangs there, then rises, and the hands come home
    last."""
    T = Tracks()
    T.key(0, **GUARD)
    T.key(3, "out", sword=(44, 96, 64, 10, 0), shield=(60, 90, 0, 16, 0))
    T.key(4, "out", root=(-3, -2), hips=(2, 0, 12), spine=0)
    T.key(5, "out", root=(-4, -3), hips=(4, 0, 14), spine=2, chest=(4, 0, 28), neck=-2, sword=(62, 128, 118, 12, 0),
          shield=(80, 110, 0, 20, 0), feet=(-16, 16, 4.1, 5.5, 0, -12), toes=(0, 12))
    T.key(8, "io", root=(-5, -5), hips=(6, 0, 14), chest=(6, 0, 30), sword=(64, 130, 126, 12, 0),
          feet=(-16, 17, 4.1, 7.5, 0, -20), toes=(0, 20))
    # the slide: the back foot pushes, the front foot is in the air; the sword stays behind until the hips have gone
    T.key(10, "in", root=(1, -8), hips=(-4, 0, 10), spine=-2, feet=(-22, 22, 4.1, 9.0, 0, 6), toes=(0, 0),
          sword=(70, 124, 122, 12, 0))
    T.key(12, "lin", root=(8, -13), hips=(-10, 0, 8), spine=-8, chest=(-6, 0, 12), neck=4,
          feet=(-18, 26, 5.5, 6.0, -24, 0), toes=(24, 0), sword=(98, 88, 100, 8, 0), shield=(80, 60, 0, 14, 0))
    T.key(13, "lin", root=(12, -15), hips=(-16, 0, 6), spine=-14, chest=(-16, 0, 0), feet=(-14, 26, 6.0, 4.1, -30, 0),
          toes=(30, 0), sword=(84, 6, 12, 8, 0), shield=(70, 16, 0, 10, 0))
    T.key(14, "lin", root=(13, -16), sword=(74, 4, -12, 8, 0), chest=(-18, 0, -4))
    T.key(16, "out", sword=(66, 6, -22, 8, 0))
    T.key(24, "io", root=(12, -15), hips=(-14, 0, 6), chest=(-16, 0, 0), sword=(64, 8, -19, 8, 0))
    T.key(34, "io", root=(5, -8), hips=(-6, 0, 10), spine=-6, chest=(-6, 0, 10), feet=(-16, 24, 4.1, 4.1, 0, 0),
          toes=(0, 0))
    T.key(40, "io", root=(0, -2), hips=(-4, 0, 10), spine=-4, chest=(-4, 0, 16), feet=(-16, 20, 4.1, 5.5, 0, 4),
          sword=(30, 40, -28, 10, 0), shield=(40, 44, 0, 10, 0))
    T.key(44, "out", feet=FEET)
    T.key(46, "out", sword=GUARD["sword"], shield=GUARD["shield"])
    return done(acted("fsmash", 50, T, [(0, "ready"), (1, "windup"), (13, "hit"), (15, "follow"), (25, "recover"),
                                        (46, "ready")], fsmash.__doc__, trails=(13, 14)))


# ---------------------------------------------------------------- the rest of his attacks
# Made after the owner's yes to the sample. Each from his guard (or his air guard), the hit frames as
# content/moves/katana.json has them: the blade's angle on a hit frame points at that frame's tip hitbox.
G_SW, G_SH = GUARD["sword"], GUARD["shield"]
AIRG = dict(root=(0, 0), legs=(20, -60, 45, -80, -20, -12), hips=(-2, 0, 16), spine=-2, chest=(-2, 0, 28), neck=2,
            look=0, sword=G_SW, shield=G_SH, grip=100, edge=-1)
AIR_LEGS = AIRG["legs"]


def attack(name, T, doc):
    """An attack's action file: length and hit frames from the timings, a swoosh on every hit's first two frames."""
    c = mm.CLS[name]
    hits = [lo for lo, hi in c["active"]]
    roles = [(0, "ready"), (1, "windup")]
    for lo, hi in c["active"]:
        roles += [(lo, "hit"), (hi + 1, "follow")]
    roles += [(c["active"][-1][1] + 8, "recover"), (c["len"] - 2, "ready")]
    return done(acted(name, c["len"], T, roles, doc, trails=tuple(f for lo in hits for f in (lo, lo + 1))))


def jab2():
    """The second cut comes back the other way: the hands drop to the hip with the point low behind, and the blade
    rises through level, edge up, as he steps in."""
    T = Tracks().key(0, **GUARD)
    T.key(2, "out", root=(-1, -3), chest=(-2, 0, 34), sword=(10, 70, -70, 10, 0), shield=(14, 76, 0, 10, 0), edge=1)
    T.key(4, "in", hips=(-5, 0, 10))
    T.key(5, "lin", root=(8, -5), hips=(-9, 0, 6), spine=-8, chest=(-10, 0, 6), sword=(78, 6, -4, 10, 0),
          shield=(68, 14, 0, 10, 0), feet=(-15, 20, 4.1, 4.1, 0, 0))
    T.key(6, "lin", sword=(84, 4, 10, 10, 0))
    T.key(9, "out", sword=(86, 8, 22, 10, 0))
    T.key(13, "io", root=(4, -3), hips=(-5, 0, 10), spine=-5, chest=(-6, 0, 12))
    T.key(16, "io", sword=(40, 40, 20, 10, 0), shield=(40, 40, 0, 10, 0))
    T.key(19, "io", root=(0, -2), hips=GUARD["hips"], spine=-2, chest=GUARD["chest"], feet=FEET)
    T.key(21, "out", sword=G_SW, shield=G_SH, edge=-1)
    return attack("jab2", T, jab2.__doc__)


def jab3():
    """A thrust: the hands are pulled back to the hip with the blade level, the chest wound away, then both arms
    are thrown straight as he lunges off the back foot, and he hangs there at full reach."""
    T = Tracks().key(0, **GUARD)
    T.key(3, "out", root=(-3, -3), hips=(0, 0, 22), chest=(0, 0, 36), sword=(-10, 90, 2, 12, 0), shield=(-4, 96, 0, 12, 0))
    T.key(5, "in", root=(0, -4))
    T.key(6, "lin", root=(12, -8), hips=(-12, 0, 4), spine=-10, chest=(-14, 0, 0), sword=(84, 2, 0, 8, 0),
          shield=(74, 8, 0, 10, 0), feet=(-18, 26, 4.1, 4.1, -20, 0), toes=(20, 0))
    T.key(7, "lin", root=(13, -8), sword=(86, 0, 0, 8, 0))
    T.key(16, "io", sword=(80, 6, -2, 8, 0))
    T.key(22, "io", root=(6, -5), hips=(-6, 0, 10), spine=-6, chest=(-6, 0, 10), feet=(-16, 22, 4.1, 4.1, 0, 0), toes=(0, 0))
    T.key(27, "io", sword=(36, 40, 10, 10, 0), shield=(40, 40, 0, 10, 0))
    T.key(30, "io", root=(0, -2), hips=GUARD["hips"], spine=-2, chest=GUARD["chest"], feet=FEET)
    T.key(33, "out", sword=G_SW, shield=G_SH)
    return attack("jab3", T, jab3.__doc__)


def ftilt():
    """A step and a level cut: the blade is carried back behind his shoulder with the chest wound away, the front
    foot steps out, and the cut comes round flat at chest height and through."""
    T = Tracks().key(0, **GUARD)
    T.key(3, "out", root=(-2, -2), hips=(0, 0, 26), chest=(0, 0, 48), sword=(20, 110, 165, 20, 0), shield=(50, 100, 0, 16, 0))
    T.key(5, "io", feet=(-12, 18, 4.1, 7.0, 0, 8))
    T.key(7, "in", root=(6, -5), hips=(-4, 0, 12), feet=(-14, 24, 4.1, 4.1, 0, 0))
    T.key(8, "lin", root=(9, -7), hips=(-10, 0, 4), spine=-8, chest=(-10, 0, -4), sword=(82, 6, 2, 10, 0),
          shield=(72, 12, 0, 10, 0))
    T.key(9, "lin", sword=(84, 4, -8, 10, 0), chest=(-10, 0, -8))
    T.key(12, "out", sword=(80, 8, -14, 10, 0))
    T.key(20, "io", root=(6, -5), hips=(-6, 0, 8), chest=(-6, 0, 6))
    T.key(25, "io", sword=(36, 40, 0, 10, 0), shield=(40, 40, 0, 10, 0), feet=(-14, 20, 4.1, 4.1, 0, 0))
    T.key(30, "io", root=(0, -2), hips=GUARD["hips"], spine=-2, chest=GUARD["chest"], feet=FEET)
    T.key(33, "out", sword=G_SW, shield=G_SH)
    return attack("ftilt", T, ftilt.__doc__)


def utilt():
    """An arc from in front, over his head, to behind: he dips, the blade rises edge first past his face, the arms
    go up straight and it carries on back over his head."""
    T = Tracks().key(0, **GUARD)
    T.key(3, "out", root=(0, -4), hips=(-6, 0, 16), chest=(-6, 0, 30), sword=(30, 40, -20, 14, 0), edge=1)
    T.key(5, "in", sword=(50, 30, 0, 14, 0))
    T.key(6, "lin", root=(0, -1), hips=(0, 0, 14), spine=0, chest=(2, 0, 22), sword=(110, 20, 45, 12, 0),
          shield=(100, 30, 0, 12, 0))
    T.key(7, "lin", sword=(140, 20, 75, 12, 0))
    T.key(8, "lin", root=(0, 0), chest=(6, 0, 20), sword=(160, 24, 105, 12, 0), shield=(130, 40, 0, 12, 0))
    T.key(9, "lin", sword=(170, 30, 135, 12, 0))
    T.key(12, "out", sword=(172, 40, 150, 12, 0), hips=(4, 0, 14))
    T.key(20, "io", root=(0, -1), sword=(120, 70, 110, 14, 0))
    T.key(26, "io", sword=(60, 60, 50, 14, 0), hips=GUARD["hips"], chest=GUARD["chest"], spine=-2, shield=(40, 60, 0, 10, 0))
    T.key(31, "out", sword=G_SW, shield=G_SH, edge=-1)
    return attack("utilt", T, utilt.__doc__)


def dtilt():
    """A fast low cut at the shins: he drops onto the back toes with the blade back along his side, and it whips
    out level a hand above the ground."""
    T = Tracks().key(0, **GUARD)
    T.key(2, "out", root=(-1, -8), hips=(-12, 0, 22), chest=(-8, 0, 36), sword=(0, 70, -150, 14, 0), shield=(20, 80, 0, 10, 0))
    T.key(5, "in", root=(2, -14), hips=(-24, 0, 14))
    T.key(6, "lin", root=(5, -17), hips=(-32, 0, 6), spine=-12, chest=(-14, 0, 2), sword=(48, 6, -10, 10, 0),
          shield=(40, 10, 0, 10, 0), feet=(-16, 20, 4.1, 4.1, -20, 0), toes=(20, 0))
    T.key(7, "lin", sword=(54, 4, -2, 10, 0))
    T.key(10, "out", sword=(56, 6, 4, 10, 0))
    T.key(15, "io", root=(2, -10), hips=(-16, 0, 12), chest=(-8, 0, 16), sword=(40, 40, 0, 10, 0), shield=(40, 40, 0, 10, 0),
          feet=FEET, toes=(0, 0))
    T.key(20, "io", root=(0, -2), hips=GUARD["hips"], spine=-2, chest=GUARD["chest"])
    T.key(23, "out", sword=G_SW, shield=G_SH)
    return attack("dtilt", T, dtilt.__doc__)


def dash_attack():
    """A running draw cut: he runs on bent low with the blade back along his hip like a sheathed sword, then plants
    the front foot and the cut flies out level and through while he slides."""
    T = Tracks().key(0, **{**GUARD, "root": (0, -5), "hips": (-12, 0, 14), "spine": -8, "chest": (-8, 0, 34),
                           "sword": (0, 80, 170, 12, 0), "shield": (10, 90, 0, 10, 0),
                           "feet": (-16, 14, 4.1, 4.1, -20, 0), "toes": (20, 0)})
    T.key(4, "io", root=(0, -8), hips=(-18, 0, 18), chest=(-12, 0, 44), feet=(-14, 18, 5.0, 4.1, -10, 0))
    T.key(8, "in", root=(4, -9), hips=(-16, 0, 10))
    T.key(9, "lin", root=(10, -10), hips=(-14, 0, 2), spine=-10, chest=(-12, 0, -8), sword=(84, 6, 4, 10, 0),
          shield=(74, 10, 0, 10, 0), feet=(-20, 24, 4.1, 4.1, -24, 0), toes=(24, 0))
    T.key(10, "lin", sword=(86, 4, -10, 10, 0))
    T.key(11, "lin", sword=(84, 6, -20, 10, 0))
    T.key(14, "out", sword=(78, 8, -26, 10, 0))
    T.key(24, "io", root=(8, -8), hips=(-10, 0, 6))
    T.key(30, "io", root=(3, -4), hips=(-5, 0, 12), chest=(-5, 0, 16), spine=-5, sword=(34, 40, -10, 10, 0),
          shield=(40, 40, 0, 10, 0), feet=(-14, 18, 4.1, 4.1, 0, 0), toes=(0, 0))
    T.key(36, "io", root=(0, -1), hips=GUARD["hips"], spine=-2, chest=GUARD["chest"], feet=FEET)
    T.key(39, "out", sword=G_SW, shield=G_SH)
    return attack("dash_attack", T, dash_attack.__doc__)


def usmash():
    """A rising cut from the ground to straight up: he sinks with the point down by his front foot (the charge
    holds there), then drives up onto his toes and the blade tears up past his face to full stretch above him."""
    T = Tracks().key(0, **GUARD)
    T.key(3, "out", root=(0, -6), hips=(-10, 0, 20), chest=(-8, 0, 36), sword=(20, 30, -50, 14, 0), shield=(20, 40, 0, 10, 0), edge=1)
    T.key(5, "out", root=(0, -10), hips=(-16, 0, 22), spine=-8, chest=(-10, 0, 40), sword=(16, 24, -62, 14, 0))
    T.key(9, "io", root=(0, -12), sword=(14, 22, -66, 14, 0))
    T.key(10, "in", root=(1, -8), hips=(-8, 0, 14))
    T.key(11, "lin", root=(2, -2), hips=(-2, 0, 8), spine=0, chest=(0, 0, 10), sword=(100, 10, 50, 12, 0), shield=(90, 20, 0, 12, 0))
    T.key(12, "lin", root=(2, 1), hips=(2, 0, 8), chest=(4, 0, 8), sword=(150, 8, 86, 12, 0), shield=(130, 24, 0, 12, 0),
          feet=(-11, 11, 4.1, 4.1, -14, -14), toes=(14, 14))
    T.key(13, "lin", sword=(164, 6, 96, 12, 0))
    T.key(16, "out", sword=(168, 10, 104, 12, 0))
    T.key(24, "io", root=(1, 0), feet=FEET, toes=(0, 0))
    T.key(32, "io", sword=(120, 60, 80, 14, 0), root=(0, -2), hips=GUARD["hips"], chest=GUARD["chest"], spine=-2)
    T.key(40, "io", sword=(60, 60, 40, 14, 0), shield=(40, 60, 0, 10, 0))
    T.key(46, "out", sword=G_SW, shield=G_SH, edge=-1)
    return attack("usmash", T, usmash.__doc__)


def dsmash():
    """A low sweep in front, then behind: he drops and the blade whips out level at the shins; he stays down, turns
    his chest right round and the second cut goes out behind him in one hand, the stronger one."""
    T = Tracks().key(0, **GUARD)
    T.key(2, "out", root=(-1, -8), hips=(-12, 0, 22), chest=(-8, 0, 36), sword=(0, 70, -150, 14, 0), shield=(20, 80, 0, 10, 0))
    T.key(3, "out", root=(0, -12))
    T.key(6, "in", root=(2, -15), hips=(-26, 0, 14))
    T.key(7, "lin", root=(4, -17), hips=(-32, 0, 6), spine=-12, chest=(-14, 0, 2), sword=(48, 6, -8, 10, 0),
          shield=(40, 10, 0, 10, 0), feet=(-18, 20, 4.1, 4.1, 0, 0))
    T.key(8, "lin", sword=(54, 4, 0, 10, 0), grip=100)
    T.key(11, "io", root=(0, -16), hips=(-20, 0, 30), chest=(-8, 0, 50), sword=(20, 60, 60, 20, 0), grip=60)
    T.key(13, "in", root=(-3, -16), hips=(-10, 0, 50), chest=(-2, 0, 76), sword=(-30, 30, 150, 24, 0), grip=0, shield=(-6, 30, 0, 6, 0))
    T.key(14, "lin", root=(-5, -17), hips=(-8, 0, 44), chest=(-4, 0, 66), sword=(-28, 10, 186, 20, 0))
    T.key(15, "lin", sword=(-32, 8, 178, 20, 0))
    T.key(18, "out", sword=(-32, 10, 172, 20, 0))
    T.key(28, "io", root=(-3, -12), hips=(-8, 0, 40), chest=(-4, 0, 60))
    T.key(34, "io", sword=(0, 60, 120, 16, 0), root=(0, -6), hips=(-6, 0, 24), chest=(-4, 0, 40), grip=0)
    T.key(38, "io", grip=100)
    T.key(42, "io", root=(0, -2), hips=GUARD["hips"], chest=GUARD["chest"], spine=-2, sword=(30, 56, 50, 16, 0), shield=G_SH, feet=FEET)
    T.key(48, "out", sword=G_SW)
    return attack("dsmash", T, dsmash.__doc__)


def nair():
    """Two quick cuts, front then back: a short level cut in front in both hands, then he turns in the air and the
    blade goes out level behind him in one."""
    T = Tracks().key(0, **AIRG)
    T.key(3, "out", sword=(10, 80, -40, 12, 0), chest=(-2, 0, 40))
    T.key(5, "lin", hips=(-6, 0, 8), chest=(-8, 0, 4), sword=(70, 6, -6, 10, 0), shield=(60, 12, 0, 10, 0), legs=(50, -90, 30, -70, -15, -10))
    T.key(7, "lin", sword=(64, 6, -20, 10, 0), grip=100)
    T.key(8, "in", chest=(0, 0, 60), hips=(0, 0, 40), sword=(0, 40, -120, 20, 0), grip=30)
    T.key(9, "lin", hips=(2, 0, 40), chest=(2, 0, 64), sword=(-30, 10, 186, 20, 0), grip=0, shield=(-6, 30, 0, 6, 0), legs=(30, -70, 55, -95, -15, -10))
    T.key(11, "lin", sword=(-34, 8, 172, 20, 0))
    T.key(14, "out", sword=(-34, 10, 166, 20, 0))
    T.key(24, "io", hips=(0, 0, 30), chest=(0, 0, 50), sword=(0, 60, 110, 16, 0))
    T.key(28, "io", grip=0)
    T.key(32, "io", grip=100)
    T.key(34, "io", hips=AIRG["hips"], chest=AIRG["chest"], sword=(30, 56, 40, 16, 0), shield=G_SH, legs=AIR_LEGS)
    T.key(39, "out", sword=G_SW)
    return attack("nair", T, nair.__doc__)


def fair():
    """A falling cut in front of him: the sword goes up over his head, and comes down through level to point at the
    ground ahead, his knees tucking up behind it."""
    T = Tracks().key(0, **AIRG)
    T.key(3, "out", hips=(4, 0, 16), chest=(6, 0, 30), sword=(150, 60, 125, 12, 0), shield=(130, 70, 0, 14, 0), legs=(40, -85, 60, -100, -15, -10))
    T.key(6, "lin", hips=(-6, 0, 10), chest=(-8, 0, 10), sword=(100, 8, 20, 10, 0), shield=(90, 14, 0, 10, 0))
    T.key(7, "lin", sword=(80, 6, -8, 10, 0), chest=(-12, 0, 4))
    T.key(8, "lin", sword=(62, 6, -34, 10, 0), hips=(-12, 0, 8))
    T.key(11, "out", sword=(50, 8, -50, 10, 0), legs=(65, -115, 80, -120, -15, -10))
    T.key(22, "io", hips=(-6, 0, 12), chest=(-6, 0, 16))
    T.key(28, "io", sword=(30, 40, -30, 12, 0), shield=(40, 44, 0, 10, 0), legs=AIR_LEGS)
    T.key(33, "io", hips=AIRG["hips"], chest=AIRG["chest"])
    T.key(35, "out", sword=G_SW, shield=G_SH)
    return attack("fair", T, fair.__doc__)


def bair():
    """A thrust behind him without turning (ushiro-zuki): the hilt comes forward as the point swings back past his
    hip, then both hands drive the blade straight out behind, level."""
    T = Tracks().key(0, **AIRG)
    T.key(3, "out", hips=(-2, 0, 12), chest=(-6, 0, 16), sword=(64, 84, 150, 14, 0))
    T.key(6, "in", hips=(0, 0, 22), chest=(-2, 0, 30), sword=(60, 96, 176, 14, 0))
    T.key(7, "lin", hips=(4, 0, 26), chest=(6, 0, 36), sword=(0, 40, 180, 14, 0), legs=(35, -70, 60, -100, -15, -10))
    T.key(8, "lin", sword=(-12, 26, 181, 14, 0))
    T.key(9, "lin", sword=(-16, 20, 182, 14, 0))
    T.key(12, "out", sword=(-14, 24, 183, 14, 0))
    T.key(24, "io", hips=(0, 0, 22), chest=(0, 0, 30), sword=(50, 90, 150, 14, 0))
    T.key(30, "io", sword=(40, 60, 60, 16, 0))
    T.key(34, "io", hips=AIRG["hips"], chest=AIRG["chest"], legs=AIR_LEGS)
    T.key(37, "out", sword=G_SW)
    return attack("bair", T, bair.__doc__)


def uair():
    """An arc above his head: the blade rises edge first in front of his face and sweeps over to behind, both arms
    straight up, his legs hanging."""
    T = Tracks().key(0, **AIRG)
    T.key(3, "out", sword=(60, 50, 10, 12, 0), edge=1, chest=(-4, 0, 30))
    T.key(5, "lin", hips=(0, 0, 14), chest=(2, 0, 22), sword=(130, 16, 60, 12, 0), shield=(118, 26, 0, 12, 0), legs=(30, -60, 50, -80, -25, -20))
    T.key(6, "lin", sword=(150, 14, 82, 12, 0))
    T.key(7, "lin", sword=(164, 18, 106, 12, 0), chest=(6, 0, 20))
    T.key(8, "lin", sword=(172, 24, 128, 12, 0))
    T.key(11, "out", sword=(174, 34, 144, 12, 0))
    T.key(20, "io", sword=(130, 70, 110, 14, 0))
    T.key(28, "io", sword=(60, 60, 50, 14, 0), shield=G_SH, hips=AIRG["hips"], chest=AIRG["chest"], legs=AIR_LEGS)
    T.key(35, "out", sword=G_SW, edge=-1)
    return attack("uair", T, uair.__doc__)


def dair():
    """A stab straight down: he lifts the sword point down in front of his chest, tucks his legs back and drives it
    down under him, and rides it."""
    T = Tracks().key(0, **AIRG)
    T.key(4, "out", sword=(100, 80, -70, 12, 0), shield=(90, 90, 0, 12, 0), hips=(4, 0, 16), chest=(4, 0, 26), legs=(50, -100, 70, -115, -15, -10))
    T.key(8, "out", sword=(120, 100, -88, 12, 0), root=(0, 2))
    T.key(11, "lin", root=(0, 0), hips=(-4, 0, 14), chest=(-6, 0, 20), sword=(40, 20, -90, 10, 0), shield=(34, 28, 0, 10, 0), legs=(20, -110, 40, -125, -30, -30))
    T.key(14, "lin", sword=(34, 14, -90, 10, 0))
    T.key(18, "out", sword=(34, 16, -88, 10, 0))
    T.key(40, "io", sword=(40, 50, -40, 12, 0), legs=AIR_LEGS, hips=AIRG["hips"], chest=AIRG["chest"])
    T.key(46, "io", shield=G_SH)
    T.key(49, "out", sword=G_SW)
    return attack("dair", T, dair.__doc__)


# ---------------------------------------------------------------- smashes and bair, second design (2026-12-10)
# The owner: "the attact for tilts and smash attack should look difrent hand have there own hitboxes they should
# look cool and styled", and "give samuri a new back air that spikes". These replace the usmash, dsmash and bair
# above (the fsmash keeps its overhead lunge, which is already its own swing; only its hitboxes follow the arc).
def usmash():
    """A heaven thrust (the up tilt is a front-to-back arc). The charge: he sinks deep, both hands at his chest,
    the blade straight up in front of his face. Then he springs onto his toes and drives the point straight up over
    his head at full stretch, hangs there, and the blade tips over and falls behind him as he comes down."""
    T = Tracks().key(0, **GUARD)
    T.key(3, "out", root=(0, -7), hips=(-12, 0, 18), spine=-6, chest=(-8, 0, 24), sword=(10, 120, 90, 10, 0),
          shield=(14, 124, 0, 10, 0), edge=1, feet=(-13, 13, 4.1, 4.1, 0, 0))
    T.key(5, "out", root=(0, -11), hips=(-18, 0, 18), spine=-8, chest=(-10, 0, 22), sword=(4, 128, 92, 10, 0))
    T.key(9, "io", root=(0, -12), sword=(2, 130, 90, 10, 0))
    T.key(10, "in", root=(0, -7), hips=(-6, 0, 14))
    T.key(11, "lin", root=(0, 2), hips=(2, 0, 10), spine=2, chest=(4, 0, 12), sword=(150, 10, 90, 8, 0),
          shield=(146, 14, 0, 8, 0), feet=(-9, 9, 4.1, 4.1, -24, -24), toes=(24, 24), neck=-10)
    T.key(12, "lin", root=(0, 5), sword=(172, 2, 91, 6, 0), shield=(168, 6, 0, 6, 0))
    T.key(13, "lin", sword=(174, 2, 92, 6, 0))
    T.key(18, "out", root=(0, 4), sword=(176, 6, 100, 6, 0))
    T.key(24, "io", root=(0, 0), sword=(150, 40, 150, 10, 0), feet=FEET, toes=(0, 0), neck=2)
    T.key(32, "io", sword=(80, 70, 190, 14, 0), root=(0, -2), hips=GUARD["hips"], chest=GUARD["chest"], spine=-2,
          shield=(60, 70, 0, 10, 0))
    T.key(40, "io", sword=(50, 60, 60, 14, 0), shield=(40, 60, 0, 10, 0), edge=-1)
    T.key(46, "out", sword=G_SW, shield=G_SH)
    return attack("usmash", T, usmash.__doc__)


def dsmash():
    """A two-sided ground stab (the down tilt is a sweep, so this one stabs). The charge: down on one knee, both
    hands high at his chest, the point hanging straight down. He drives the point into the floor a long step in
    front of him, wrenches it out, spins on the knee and stabs the floor behind him in a reverse grip, the stronger
    one."""
    T = Tracks().key(0, **GUARD)
    T.key(2, "out", root=(0, -8), hips=(-14, 0, 20), spine=-6, chest=(-8, 0, 30), sword=(80, 110, -90, 12, 0),
          shield=(84, 116, 0, 12, 0), feet=(-16, 16, 4.1, 4.1, 0, 0))
    T.key(3, "out", root=(0, -12), hips=(-18, 0, 18), feet=(-18, 14, 4.1, 0.5, 0, -30))
    T.key(6, "in", root=(1, -12), sword=(90, 120, -92, 12, 0))
    T.key(7, "lin", root=(5, -12), hips=(-30, 0, 8), spine=-16, chest=(-24, 0, 6), sword=(118, 4, -48, 10, 0),
          shield=(80, 8, 0, 10, 0))
    T.key(8, "lin", sword=(116, 2, -52, 10, 0))
    T.key(11, "io", root=(1, -12), hips=(-16, 0, 40), chest=(-8, 0, 70), sword=(60, 90, -80, 16, 0), grip=0,
          shield=(-6, 30, 0, 6, 0))
    T.key(13, "in", root=(-2, -12), hips=(-16, 0, 30), chest=(-10, 0, 60), sword=(-20, 40, -100, 20, 0))
    T.key(14, "lin", root=(-5, -12), hips=(-26, 0, 34), spine=-14, chest=(-20, 0, 66), sword=(-28, 10, -150, 20, 0), grip=0, shield=(-6, 30, 0, 6, 0))
    T.key(15, "lin", sword=(-30, 8, -152, 20, 0))
    T.key(20, "out", sword=(-30, 10, -150, 20, 0))
    T.key(30, "io", root=(-2, -10), hips=(-10, 0, 30), chest=(-6, 0, 50), sword=(20, 60, -60, 16, 0))
    T.key(38, "io", root=(0, -6), hips=(-6, 0, 30), chest=(-4, 0, 40), grip=100, sword=(40, 60, 20, 16, 0),
          shield=G_SH, feet=FEET)
    T.key(44, "io", root=(0, -2), hips=GUARD["hips"], chest=GUARD["chest"], spine=-2)
    T.key(48, "out", sword=G_SW)
    return attack("dsmash", T, dsmash.__doc__)


def bair():
    """A reverse crescent that spikes: he twists his chest away, the blade goes up high behind his head, point up,
    then he whips it down behind him in a crescent to point at the ground behind, his knees tucking forward. The
    tip early is the spike; the blade's middle and the late tip send normally."""
    T = Tracks().key(0, **AIRG)
    T.key(3, "out", hips=(4, 0, 30), chest=(6, 0, 60), sword=(150, 60, 120, 16, 0), shield=(140, 70, 0, 14, 0),
          legs=(40, -85, 60, -100, -15, -10))
    T.key(6, "in", chest=(8, 0, 80), sword=(164, 50, 140, 18, 0))
    T.key(7, "lin", sword=(150, 30, 175, 18, 0))
    T.key(8, "lin", hips=(-4, 0, 36), chest=(-8, 0, 70), sword=(60, 20, -130, 18, 0), shield=(60, 26, 0, 12, 0),
          legs=(60, -110, 75, -115, -15, -10))
    T.key(9, "lin", sword=(40, 16, -110, 18, 0))
    T.key(10, "lin", sword=(34, 16, -104, 18, 0))
    T.key(14, "out", sword=(32, 18, -100, 18, 0))
    T.key(26, "io", hips=(0, 0, 24), chest=(0, 0, 36), sword=(50, 80, 60, 14, 0), shield=(40, 60, 0, 10, 0))
    T.key(34, "io", hips=AIRG["hips"], chest=AIRG["chest"], legs=AIR_LEGS)
    T.key(39, "out", sword=G_SW, shield=G_SH)
    return attack("bair", T, bair.__doc__)


# ---------------------------------------------------------------- shared moves that are his own
# The owner, as the full set started: "make sure the moves have there own style". Their lengths are game rules; the
# poses are his: no shield, so he blocks with the blade; he wins with a blood-flick; in the air he keeps both hands
# on the sword.
def looped(name, n, T, doc):
    a = done(acted(name, n, T, [(0, None)], doc, deg=0.9))
    a["loop"] = True
    return a


def shield():
    """40 frames, a loop. He has no shield: he braces a little lower and holds the blade upright in front of him in
    both hands, edge out, and breathes behind it."""
    T = Tracks().key(0, **{**GUARD, "root": (0, -4), "hips": (-6, 0, 12), "spine": -4, "chest": (-4, 0, 16),
                           "sword": (64, 70, 82, 10, 0), "shield": (56, 80, 0, 10, 0), "feet": (-13, 13, 4.1, 4.1, 0, 0)})
    T.key(20, "io", root=(0, -5), sword=(64, 72, 79, 10, 0))
    T.key(40, "io", root=(0, -4), sword=(64, 70, 82, 10, 0))
    return looped("shield", 40, T, shield.__doc__)


def fall():
    """24 frames, a loop. Knees bent and feet trailing, both hands on the sword in front of his chest with the blade
    carried up by the air behind his shoulder; the legs pedal slowly and the point rocks."""
    air = dict(root=(0, 0), legs=(12, -66, 40, -78, -28, -20), hips=(6, 0, 14), spine=2, chest=(3, 0, 26), neck=2, look=-8,
               sword=(50, 80, 112, 14, 0), shield=(50, 80, 0, 10, 0), grip=100, edge=-1)
    T = Tracks().key(0, **air)
    T.key(12, "io", legs=(5, -74, 47, -70, -28, -20), sword=(54, 84, 104, 14, 0), chest=(3, 0, 29))
    T.key(24, "io", legs=air["legs"], sword=air["sword"], chest=air["chest"])
    return looped("fall", 24, T, fall.__doc__)


def victory():
    """120 frames. He lifts the sword, flicks it down to his side in one hand (the blood-flick), then stands tall
    and still with the point low beside him, looking ahead."""
    T = Tracks().key(0, **GUARD)
    T.key(10, "out", sword=(60, 30, 60, 14, 0))
    T.key(16, "in", sword=(96, 20, 104, 14, 0), root=(0, 0), grip=100)
    T.key(18, "lin", sword=(46, 10, -58, 26, 0), root=(0, -3), chest=(-4, 0, 10), grip=0, shield=(10, 40, 0, 12, 0))
    T.key(34, "io", sword=(44, 10, -62, 26, 0), root=(0, -3))
    T.key(56, "io", root=(0, 1), hips=(0, 0, 22), spine=0, chest=(0, 0, 36), sword=(24, 12, -78, 26, 0),
          shield=(6, 26, 0, 10, 0), feet=(-8, 8, 4.1, 4.1, 0, 0))
    T.key(90, "io", sword=(24, 12, -80, 26, 0), neck=0)
    T.key(119, "io", sword=(24, 12, -78, 26, 0))
    return done(acted("victory", 120, T, [(0, None)], victory.__doc__))


# in these he keeps both hands on the sword, carried low with the blade trailing behind him (sword, off arm)
CARRY = {"jump": ((14, 70, -152, 12, 0), (16, 76, 0, 10, 0)), "double_jump": ((14, 70, -152, 12, 0), (16, 76, 0, 10, 0)),
         "air_dodge": ((40, 70, 96, 12, 0), (40, 78, 0, 10, 0)), "jumpsquat": ((10, 66, -140, 12, 0), (14, 72, 0, 10, 0))}
ARMS = ("upperarm.R", "forearm.R", "hand.R", "upperarm.L", "forearm.L", "hand.L", "grip", "blade")


rf.GAITS = {**rf.GAITS, "walk": dict(rf.GAITS["walk"], arm=(0, 0, 0), fore=(0, 0, 0), pitch=(0, 0, 0), shield=(0, 0, 0, 0, 0, 0))}


def walk():
    """A cycle at his full walk speed: upright, both hands at the belt as in his guard, the point riding the step."""
    def arms(w, late):
        pitch = r(22 + 3 * late + 2 * w(0.13))
        return dict(sword=(r(38 + 3 * w(0.02)), r(52 + 2 * late), pitch, 16, 0), shield=(r(30 + 3 * w(0.04)), 60, 0, 10, 0),
                    grip=1.0, blade=[pitch, -1, 1])
    return done(rf.cycle("walk", walk.__doc__, arms))


# ---------------------------------------------------------------- the moves whose timing is a game rule
# Everything that is not an attack has the Gladiator's lengths (docs/fighters/ronin_moveset.md), so its body motion is
# the Gladiator's action file too, moved onto the Ronin: the nearer a pose is to the Gladiator's guard, the more of
# the difference between the two guards it gets (at the guard he stands exactly in his own, both hands on the
# sword); far from it (lying, hanging, tumbling) the pose is as it was and the off hand is free.
_T0 = Tracks().key(0, **GUARD)
MINE, HIS = build(_T0.at(0)), mm.GUARD
REST = build(Tracks().key(0, **{**GUARD, "shield": (0, 8, 0, 4, 0), "grip": 0}).at(0))["bones"]
REST = {**REST, "hand.L": [0.0, 0.0, 0.0]}      # build() cocks the wrist to hold a shield upright; he has none
NEAR = ("hips", "spine", "chest", "upperarm.R", "forearm.R", "upperarm.L", "forearm.L")
ENDS = ("roll_f", "roll_b", "getup", "getup_roll_f", "getup_roll_b", "getup_attack", "ledge_climb", "ledge_roll")
FULL = ("crouch", "jumpsquat", "land", "landing_lag", "skid", "turn", "turn_run", "dash", "shield", "spot_dodge")


def _flat(v):
    return v if isinstance(v, list) else [v]


def nearness(p):
    d = [abs(x - y) for b in NEAR for x, y in zip(_flat(p["bones"][b]), _flat(HIS["bones"][b]))]
    return max(0.0, min(1.0, 1.5 - sum(d) / len(d) / 12))


def borrowed(name):
    a = json.loads((HERE.parent / "anims_refine" / f"{name}.json").read_text(encoding="utf-8"))
    order = list(dict.fromkeys(d["pose"] for d in a["drawings"]))
    for key, p in a["poses"].items():
        k = 1.0 if name in FULL else nearness(p)
        pitch = -p["bones"]["hand.R"][0] + HIS["bones"]["hand.R"][0]
        for part in ("bones", "ik"):
            for b, his in HIS.get(part, {}).items():
                if b in p.get(part, {}) and b in MINE[part]:
                    new = [r(x + k * (m - h)) for x, m, h in zip(_flat(p[part][b]), _flat(MINE[part][b]), _flat(his))]
                    p[part][b] = new if isinstance(his, list) else new[0]
        p["root"] = [r(x + k * (m - h)) for x, m, h in zip(p["root"], MINE["root"], HIS["root"])]
        p["bones"]["grip"] = r(k)
        p["bones"]["blade"] = [r(GUARD["sword"][2] + pitch), -1, r(k)]
        if name not in FULL and name not in CARRY:
            w = max(0.0, (order.index(key) / max(1, len(order) - 1) - 0.7) / 0.3) if name in ENDS and key in order else 0.0
            for b in ("upperarm.L", "forearm.L", "hand.L"):      # his free arm is never the Gladiator's shield arm:
                kk = max(k, w)                                   # at his side when he is thrown or down, in his guard when up
                new = [r(x + kk * (m - x)) for x, m in zip(_flat(REST[b]), _flat(MINE["bones"][b]))]
                p["bones"][b] = new if isinstance(MINE["bones"][b], list) else new[0]
            for b in ("upperarm.R", "forearm.R", "hand.R"):      # and a move that ends standing ends in his guard
                new = [r(x + w * (m - x)) for x, m in zip(_flat(p["bones"][b]), _flat(MINE["bones"][b]))]
                p["bones"][b] = new if isinstance(p["bones"][b], list) else new[0]
            p["bones"]["grip"] = r(max(k, w))
            p["bones"]["blade"] = [r(GUARD["sword"][2] + (1 - w) * pitch), -1, r(max(k, w))]
        if name in CARRY:
            own = build(Tracks().key(0, **{**GUARD, "sword": CARRY[name][0], "shield": CARRY[name][1]}).at(0))["bones"]
            p["bones"].update({b: own[b] for b in ARMS})
    a["_note"] = "The Gladiator's " + name + " (anims_refine), moved onto the Ronin by fighters/ronin_anims.py borrowed()."
    return a


OWN = {"lab": lab, "idle": idle, "run": run, "walk": walk, "shield": shield, "fall": fall, "victory": victory, "jab1": jab1, "fsmash": fsmash, "jab2": jab2, "jab3": jab3,
       "ftilt": ftilt, "utilt": utilt, "dtilt": dtilt, "dash_attack": dash_attack, "usmash": usmash, "dsmash": dsmash,
       "nair": nair, "fair": fair, "bair": bair, "uair": uair, "dair": dair}
BORROWED = ["skid", "crouch", "jumpsquat", "jump", "double_jump", "land", "tumble", "ledge_hang",
            "ledge_climb", "ledge_roll", "dizzy", "roll_f", "roll_b", "spot_dodge", "air_dodge", "hit", "turn",
            "turn_run", "dash", "landing_lag", "knockdown", "down_wait", "getup", "getup_roll_f", "getup_roll_b",
            "ledge_catch", "getup_attack", "teeter", "shield_break"]
NAMES = sorted(set(OWN) - {"lab"} | set(BORROWED))


# how many image-model drawings each move gets (redraw.py: 1.25 credits each)
DRAWINGS = dict(walk=12, victory=8, skid=2, crouch=2, jumpsquat=2, jump=4, fall=4, double_jump=8, land=2, tumble=8,
                ledge_hang=2, ledge_climb=8, ledge_roll=10, shield=2, dizzy=4, roll_f=8, roll_b=8, spot_dodge=4,
                air_dodge=6, hit=5, turn=3, turn_run=4, dash=4, landing_lag=3, knockdown=6, down_wait=2, getup=7,
                getup_roll_f=9, getup_roll_b=9, ledge_catch=4, getup_attack=9,
                jab2=7, jab3=8, ftilt=8, utilt=9, dtilt=7, dash_attack=9, usmash=10, dsmash=11, nair=10, fair=8, bair=8,
                uair=8, dair=8, teeter=12, shield_break=18)


def fewer(a, n):
    """The action with about n drawings, spread evenly over how far the pose travels (not over time: a hold gets
    one, a fast turn several), plus the first drawing of every hit. The Gladiator's one-a-frame in-betweens are a
    3D render's; an image-model redraw cannot hold them."""
    def flat(p):
        v = [x * 4 for x in p["root"]]
        for part, k in (("bones", 1), ("ik", 4)):
            for b in sorted(p.get(part, {})):
                if b not in ("grip", "blade", "head"):
                    v += [x * k for x in _flat(p[part][b])]
        return v
    ds = a["drawings"]
    if a["loop"] and len(ds) > n and len(ds) % n == 0:        # an even cycle: every k-th drawing
        a["drawings"] = ds[::len(ds) // n]
        return a
    vs = [flat(a["poses"][d["pose"]]) for d in ds]
    step = lambda u, v: max(abs(x - y) for x, y in zip(u, v)) if len(u) == len(v) else 90.0
    far = [0.0]
    for u, v in zip(vs, vs[1:]):
        far.append(far[-1] + step(u, v))
    total = far[-1] + (step(vs[-1], vs[0]) if a["loop"] else 0.0)
    marks = [total * k / (n if a["loop"] else max(1, n - 1)) for k in range(n)]
    keep = {min(range(len(ds)), key=lambda i: abs(far[i] - m)) for m in marks}
    hits = {lo for lo, hi in a.get("active") or []}
    keep |= {i for i, d in enumerate(ds) if d["at"] in hits}
    a["drawings"] = [ds[i] for i in sorted(keep)]
    return a


def make(name):
    a = OWN[name]() if name in OWN else borrowed(name)
    return fewer(a, DRAWINGS[name]) if name in DRAWINGS else a

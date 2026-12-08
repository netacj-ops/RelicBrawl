"""The Higgsfield Gladiator's own walk, run, jab 1 and forward smash (the owner, after seeing gladiator_AB.gif: "Fix
motion first"; jab 1 and the forward smash after the sample's review).

Writes tools/art/model3d/anims/walk.json, run.json, jab1.json and fsmash.json from the free test's action files
(tools/art/trial3d/anims, read only, format in its README). Both gear sets play the same file for every move: the
gear swaps, the animation does not. What changes against the free test:
- walk and run: the legs (ik, planted feet) and the root bob stay the trial's, so the planted feet keep their numbers.
  The upper body is loosened: the hips and chest counter-turn, the shoulders rock, the sword arm swings (walk) or
  pumps (run), and the shield is carried lower and turned near edge-on (upper arm twisted out) so his torso and belt
  show. The run gets a longer flight: body and both feet 1 px higher, legs further apart.
- jab1: a short downward cut ending forward instead of the free test's thrust, which with the axe (gear B) was a
  straight poke. The same cut for the sword and the axe: blade or axe head raised behind the head (cocked), then
  forward and 25 degrees down at mid-torso, the thrust's reach (hit on frame 4, as the free test's), then lower.
  The free test's guard, recover and timing.
- fsmash: only the swing drawing (#4, frame 13). His shoulder joint is 8.3 px from his midline (the free test's 13)
  and 4.2 px below his head joint (7.0), and his quilted arm is thick, so the free test's straight-up sword arm
  passed in front of his face and he looked headless there. The chest turns toward the camera instead of away, the
  upper arm goes 14 degrees further and the hand 14 back, so the blade keeps its angle.
The head is solved each drawing so the helmet keeps the trial's world orientation (its rule against flicker).

  python tools/art/model3d/make_anims.py
"""
import json, math, pathlib

import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
TRIAL = HERE.parent / "trial3d" / "anims"
OUT = HERE / "anims"
MID = ("hips", "spine", "chest", "neck", "head")
COS_AZ, SIN_EL_AZ, COS_EL = math.cos(math.radians(32)), math.sin(math.radians(5)) * math.sin(math.radians(32)), math.cos(math.radians(5))


# ---- rig maths: a middle bone's [ccw, side, twist] as apply.set_rot keys it (Euler YXZ: x = ccw, y = -twist, z = -side)
def vec(v):
    v = [v] if isinstance(v, (int, float)) else list(v)
    return v + [0] * (3 - len(v))


def rot(ccw, side=0, twist=0):
    a, b, c = math.radians(ccw), math.radians(-twist), math.radians(-side)
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return rz @ rx @ ry


def euler(m):
    a, b, c = math.asin(max(-1.0, min(1.0, m[2, 1]))), math.atan2(-m[2, 0], m[2, 2]), math.atan2(-m[0, 1], m[1, 1])
    return [round(math.degrees(a), 2), round(-math.degrees(c), 2), round(-math.degrees(b), 2)]


def chain(bones, upto="head"):
    m = np.eye(3)
    for b in MID[: MID.index(upto) + 1]:
        m = m @ rot(*vec(bones.get(b, 0)))
    return m


def head_for(bones, target):
    """The head's [ccw, side, twist] that holds the head at world orientation `target` under these hips..neck."""
    return euler(chain(bones, "neck").T @ target)


def root_px(sx, sup):
    """Root [dx, dz] for a move of whole screen pixels (sx right, sup up), as the trial's README asks."""
    dx = sx / COS_AZ
    return [round(dx, 4), round((sup + SIN_EL_AZ * dx) / COS_EL, 4)]


def r(x):
    return round(x, 2)


# ---- walk and run
def loosen(name, arm, elbow0, elbow, pitch0, pitch, hips_tw, chest_tw, chest_side, shield):
    """Rewrite the trial's upper body per drawing. c = +1 when the near (R) leg is forward (contact_R), -1 at contact_L."""
    a = json.loads((TRIAL / f"{name}.json").read_text(encoding="utf-8"))
    target = chain(a["poses"]["contact_R"]["bones"])            # the trial's helmet orientation, held every drawing
    for d in a["drawings"]:
        ph = 2 * math.pi * d["at"] / a["len"]
        c, s = math.cos(ph), math.sin(ph)
        b = a["poses"][d["pose"]]["bones"]
        ccw = vec(b["chest"])[0]
        b["hips"] = [vec(b["hips"])[0], 0, r(-hips_tw * c)]    # near hip forward with the near leg
        b["chest"] = [ccw, r(chest_side * s), r(22 + chest_tw * c)]  # shoulders counter-turn and rock over the support leg
        up, fore = -arm * c, elbow0 - elbow * c                  # sword arm back when the near leg is forward
        b["upperarm.R"], b["forearm.R"] = [r(up), 16, 0], r(fore)
        b["hand.R"] = [r(pitch0 - pitch * c - up - fore), 0, -40]
        u0, du, twist, fore_l = shield
        ul = u0 + du * c                                         # shield arm swings against the sword arm
        b["upperarm.L"], b["forearm.L"], b["hand.L"] = [r(ul), 18, twist], fore_l, [r(90 - ul - fore_l), 12, 0]
        b["head"] = head_for(b, target)
    return a


def walk():
    a = loosen("walk", arm=24, elbow0=82, elbow=10, pitch0=14, pitch=6, hips_tw=3, chest_tw=13, chest_side=2.5,
               shield=(15, 8, 32, 38))
    a["_note"] = ("Made by tools/art/model3d/make_anims.py from tools/art/trial3d/anims/walk.json: same legs, root bob "
                  "and timing (planted feet move back 1.442 screen px per game frame); looser upper body and a lower, "
                  "near edge-on shield. " + a["_note"])
    return a


def run():
    a = loosen("run", arm=50, elbow0=75, elbow=20, pitch0=24, pitch=0, hips_tw=3, chest_tw=12, chest_side=3,
               shield=(15, 12, 32, 38))
    p = a["poses"]
    for f, ahead, back in (("flight_R", "leg.L", "leg.R"), ("flight_L", "leg.R", "leg.L")):
        p[f]["root"] = root_px(1, 1)                             # flight 1 px higher than the trial's
        x, z, foot = p[f]["ik"][ahead]
        p[f]["ik"][ahead] = [x + 3, r(z + 1.06), foot + 3]       # reaching leg further forward
        x, z, foot = p[f]["ik"][back]
        p[f]["ik"][back] = [x - 2, r(z + 1.06), foot - 5]        # trailing leg further back
    for push, knee in (("push_R", "leg.L"), ("push_L", "leg.R")):
        x, z, foot = p[push]["ik"][knee]
        p[push]["ik"][knee] = [x + 2, r(z + 2), foot]            # higher knee drive
    a["_note"] = ("Made by tools/art/model3d/make_anims.py from tools/art/trial3d/anims/run.json: same planted legs, "
                  "root bob and timing (planted feet move back 3.684 screen px per game frame); a longer, higher "
                  "flight, a high knee drive, a pumping sword arm, counter-turning shoulders and a lower, near "
                  "edge-on shield. " + a["_note"])
    return a


# ---- jab 1: a short forward cut, for the sword and the axe alike
def jab1():
    a = json.loads((TRIAL / "jab1.json").read_text(encoding="utf-8"))
    p = a["poses"]
    p["cocked"] = {"from": "guard", "root": [-3, -6], "bones": {
        "hips": [2, 0, 10], "spine": [0, 0, 4], "chest": [2, 0, 26], "neck": 2, "head": [0, 0, -22],
        "upperarm.R": [70, 24, 0], "forearm.R": 95, "hand.R": [-35, 0, -40],
        "upperarm.L": [30, 22, 0], "forearm.L": 60}, "ik": {"leg.R": [-13.55, 4.1, 0], "leg.L": [15.6, 4.1, 0]}}
    p["extended"] = {"from": "guard", "root": [5, -8], "bones": {
        "hips": [-4, 0, 10], "spine": [-8, 0, -6], "chest": [-10, 0, -16], "neck": 6, "head": [10, 0, 30],
        "upperarm.R": [110, 12, 0], "forearm.R": 5, "hand.R": [-112, 0, -40],  # 25 down, edge leading at mid-torso, the thrust's reach
        "upperarm.L": [-25, 20, 0], "forearm.L": 72, "hand.L": [14, -45, 0]},
        "ik": {"leg.R": [-14.55, 4.1, 0], "leg.L": [14.45, 4.1, 0]}}
    p["follow"] = {"from": "extended", "root": [6, -9.5], "bones": {
        "head": [8, 0, 30], "upperarm.R": [102, 12, 0], "forearm.R": 3, "hand.R": [-118, 0, -40]},
        "ik": {"leg.R": [-14.9, 4.1, 0], "leg.L": [14.3, 4.1, 0]}}
    a["_note"] = ("Made by tools/art/model3d/make_anims.py from tools/art/trial3d/anims/jab1.json: a short downward cut "
                  "ending forward (the free test thrusts), the same for the sword and the axe; the free test's guard, "
                  "recover and timing, hit on frame 4.")
    return a


# ---- forward smash: the free test's, with an overhead swing that clears his face
def fsmash():
    a = json.loads((TRIAL / "fsmash.json").read_text(encoding="utf-8"))
    swing = a["poses"]["swing"]["bones"]
    blade = lambda b: vec(b["upperarm.R"])[0] + vec(b["forearm.R"])[0] + vec(b["hand.R"])[0]
    was = blade(swing)
    swing.update({"chest": [-8, 0, 10], "upperarm.R": [195, 4, 0], "hand.R": [-117, 0, -31]})
    assert blade(swing) == was == 77                             # the blade keeps its angle
    back = a["poses"]["recover2"]["ik"]
    assert back["leg.L"] == [21, 4.6, 0]
    back["leg.L"] = [21, 7.6, 0]            # the front foot lifted as it steps home: on the ground it dragged 4 px
    a["_note"] = ("Made by tools/art/model3d/make_anims.py from tools/art/trial3d/anims/fsmash.json: only the swing "
                  "pose differs (chest turned toward the camera, sword arm 14 degrees higher, hand 14 back), so his arm "
                  "clears his face; the same for both gear sets. In recover2 the front foot is lifted 3 px, stepping "
                  "home. " + a["_note"])
    return a


def main():
    OUT.mkdir(exist_ok=True)
    for name, a in (("jab1", jab1()), ("fsmash", fsmash())):    # walk and run: make_mvp.py (their upper body from here)
        (OUT / f"{name}.json").write_text(json.dumps(a, indent=1), encoding="utf-8")
        print(f"ANIMS OK {name}: {len(a['drawings'])} drawings -> {OUT / (name + '.json')}")


def selfcheck():
    assert euler(rot(12, -7, 33)) == [12, -7, 33]
    w = json.loads((TRIAL / "walk.json").read_text(encoding="utf-8"))["poses"]
    assert head_for(w["down_R"]["bones"], chain(w["contact_R"]["bones"])) == [4.0, 0.28, -9.0]  # the trial's own head
    assert root_px(2, -2) == [2.3584, -1.8983]                  # the trial run's push root


if __name__ == "__main__":
    selfcheck()
    main()

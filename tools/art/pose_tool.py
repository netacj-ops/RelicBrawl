"""Work out and look at one paper-doll pose: an authoring helper for animation keys (docs/art/animation_guide.md).

  python tools/art/pose_tool.py ronin --torso=12 --hand=20,-58 --blade=-30 --foot-f=16,0 --foot-b=-14,0 --root=3,2 --out pose.png
(write every value with "=", or a negative number is read as an option)
  python tools/art/pose_tool.py ronin --pose '{"torso": 12, "uarm_b": -90}' --out pose.png --ref ronin_ground:6

World points are x,y in px from the ground under the pelvis at rest: x forward (the fighter faces right), y down,
so the head is near y = -85. --hand = the weapon hand, --off-hand = the near hand.
--foot-f / --foot-b = x,y[,pitch]: the ground point under the ankle of the near / far foot (y = 0 stands on the
ground, negative lifts the foot; rest: see the printed "rest" line). The foot comes out flat on the ground
whatever the knee and the pelvis do; pitch tips it: above 0 onto its toe (heel up: toe-off), below 0 onto its
heel (toe up: heel strike), and the toe or the heel stays where the flat foot had it. --blade = the weapon's world angle: 0 forward, -90 up, 90 down, 180 back. --shield = the off-hand item's turn
from how it is held at rest, whatever the arm does (0 keeps a shield upright).
--root moves the whole body (a crouch is --root 0,8 with the feet solved back onto the ground).
Prints the pose as JSON for a key's "pose", and how far any target is out of reach. --near '{...}' = the previous
key's pose: the angles take the full turn closest to it. --two-hand also solves the near hand onto the weapon.
"""
import argparse, json, pathlib, sys
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll, anim_preview


def xy(s):
    return tuple(float(v) for v in s.split(",")) if s else None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("warrior")
    ap.add_argument("--kind", default="full", choices=["full", "bare"])
    ap.add_argument("--pose", default="{}", help="joint angles to start from (JSON)")
    for j in ("pelvis", "torso", "head", "off"):
        ap.add_argument(f"--{j}", type=float)
    for k in ("root", "hand", "off-hand"):
        ap.add_argument(f"--{k}", help="x,y")
    for k in ("foot-f", "foot-b"):
        ap.add_argument(f"--{k}", help="x,y[,pitch]: the ground point under the ankle; pitch + = heel up, - = toe up")
    ap.add_argument("--blade", type=float)
    ap.add_argument("--shield", type=float, help="world turn of the off-hand item from its rest angle (0 = held as at rest)")
    ap.add_argument("--elbow-b", type=int, default=1); ap.add_argument("--elbow-f", type=int, default=1)
    ap.add_argument("--two-hand", action="store_true")
    ap.add_argument("--near")
    ap.add_argument("--out"); ap.add_argument("--ref", help="sheet:panel, e.g. ronin_ground:6")
    a = ap.parse_args()
    items = doll.loadout(a.warrior, a.kind)
    pose = json.loads(a.pose)
    for j in ("pelvis", "torso", "head", "off"):
        if getattr(a, j) is not None:
            pose[j] = getattr(a, j)
    root = xy(a.root) or (0.0, 0.0)
    pose, miss = doll.solve(items, pose, root, xy(a.hand), a.blade, xy(a.off_hand), xy(a.foot_f), xy(a.foot_b),
                            a.elbow_b, a.elbow_f, json.loads(a.near) if a.near else None, a.shield)
    shown = doll.two_hand(items, pose, root, a.elbow_f) if a.two_hand else pose
    pos, _ = doll.fk({})
    print("rest: hand %s  off-hand %s  foot-f (%g, 0)  foot-b (%g, 0)  shoulders far %s near %s" % (
        pos["main"], pos["off"], pos["foot_f"][0], pos["foot_b"][0], pos["uarm_b"], pos["uarm_f"]))
    print(json.dumps({"root": [round(v, 1) for v in root], "pose": pose}))
    if miss:
        print("out of reach (px):", miss)
    if a.out:
        size, origin, s = (300, 220), (150, 180), 3
        bg = Image.new("RGBA", size, (176, 176, 186, 255))
        ImageDraw.Draw(bg).line([(0, origin[1]), (size[0], origin[1])], fill=(110, 110, 122, 255))
        bg.alpha_composite(doll.compose(items, shown, root, size=size, origin=origin))
        img = bg.crop((40, 20, 260, 190)).resize((220 * s, 170 * s), Image.NEAREST)
        if a.ref:
            sheet, n = a.ref.rsplit(":", 1)
            p = anim_preview.panel(sheet, int(n))
            p = p.resize((p.width * img.height // p.height, img.height), Image.LANCZOS)
            both = Image.new("RGBA", (img.width + p.width, img.height)); both.paste(img, (0, 0)); both.paste(p, (img.width, 0))
            img = both
        img.save(a.out)


if __name__ == "__main__":
    main()

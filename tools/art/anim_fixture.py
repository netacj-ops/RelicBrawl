"""Write tests/fixtures/doll_anim.json: poses, hand and ankle positions, foot angles and weapon trails as tools/art/doll.py works them
out, for tests/view/test_doll_anim.gd to compare with view/doll_anim.gd. Run it again after changing doll.py's maths.

  python tools/art/anim_fixture.py
"""
import json, pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll

ITEMS = ["gladiator", "gladiator_main", "gladiator_off"]
TWO_HAND = {"len": 12, "two_hand": True, "active": [[4, 7]], "keys": [  # exercises the near-arm solver, in and out of reach
    {"f": 0, "ease": "out", "pose": {}},
    {"f": 4, "ease": "snap", "root": [2, 1], "pose": {"torso": 8, "uarm_b": -110, "farm_b": -40, "main": 30}},
    {"f": 8, "ease": "inout", "root": [4, 0], "shake": 1, "hide": ["off"], "pose": {"torso": 20, "uarm_b": -60, "farm_b": 20, "main": 80, "thigh_f": -30, "shin_f": 25}},
    {"f": 11, "pose": {"uarm_b": 360}}]}


STEP = {"len": 10, "keys": [  # exercises the feet: unkeyed (level with the pelvis), pitched, and in a turn of the whole body
    {"f": 0, "ease": "linear", "pose": {"thigh_f": -40, "shin_f": 70, "thigh_b": 30, "shin_b": 20}},
    {"f": 5, "ease": "inout", "root": [3, 2], "pose": {"pelvis": 12, "thigh_f": -60, "shin_f": 30, "foot_f": -18, "thigh_b": 35, "shin_b": 45, "foot_b": 40}},
    {"f": 9, "pose": {"pelvis": 200, "thigh_f": -60, "shin_f": 85, "thigh_b": -35, "shin_b": 75}}]}


def main():
    lib = doll.library("_example")
    items = [doll.manifest(i) for i in ITEMS]
    cases = []
    for anim, times in ((lib["idle"], (0, 15, 45.5, 59.75)), (lib["jab1"], (0, 3, 4.5, 9, 17)), (lib["fsmash"], (6, 13.5, 15, 16.25, 18, 40, 45)),
                        (TWO_HAND, (0, 2.5, 4, 5.75, 8, 9.5, 11)), (STEP, (0, 2.5, 5, 7.25, 9))):
        for t in times:
            pose, root, hidden = doll.pose_at(items, anim, t)
            pos, ang = doll.fk(pose, root)
            quads = doll.trail_polys(items, anim, t)
            cases.append({"anim": anim, "t": t, "pose": pose, "root": list(root), "hide": sorted(hidden),
                          "main": list(pos["main"]), "off": list(pos["off"]), "quads": len(quads),
                          "feet": {f: [pos[f][0], pos[f][1], ang[f]] for f in ("foot_f", "foot_b")},
                          "quad0": [list(p) for p in quads[0][0]] if quads else []})
    out = pathlib.Path(doll.ROOT / "tests" / "fixtures" / "doll_anim.json")
    out.write_text(json.dumps({"_note": "Written by tools/art/anim_fixture.py; do not edit.", "items": ITEMS, "cases": cases}), encoding="utf-8")
    print(f"{len(cases)} cases -> {out}")


if __name__ == "__main__":
    main()

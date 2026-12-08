"""Step-3 checks for the Higgsfield Gladiator's renders: planted feet, the ground row, gear in the hands and on the head.

  python tools/art/model3d/check_hf.py [--dir FOLDER] [--gears AB] [anim ...]
      (default: art/previews/model3d, both gear sets, walk run jab1 fsmash; render them first with run_hf.sh;
       mvp_frames.py check runs it on art/previews/model3d/mvp, gear A)

Runs this same file inside Blender once per action and gear set (as tools/art/trial3d/check_attack.py does; the
action file is the one the render used, as raw/<move>_<gear>.json names it) to
measure each drawing on his skinned mesh: the heel, ball and toe end of each sole projected to game px, and how far
the palms and head move against the bones the sword, shield and helmet ride on. Then reads the pixel frames
(art/previews/model3d/frames, and the trial's art/previews/trial3d/frames beside them) and prints one block per
action and gear; "FAIL" marks a number outside its band. Exit code 1 if anything fails.
"""
import json, pathlib, subprocess, sys
sys.dont_write_bytecode = True                  # no __pycache__ next to the scripts

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
RAW, OUT, TRIAL = ROOT / "art/previews/model3d/raw", ROOT / "art/previews/model3d", ROOT / "art/previews/trial3d"
BLENDER = "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
GROUND = 143                    # last row a planted sole (with its outline) may reach
SPEED = {"walk": 1.442, "run": 3.684}   # px a planted foot moves back a frame in the trial's walk and run, which
                                        # have no "ground" (an action file's own "ground" comes first)


# ---------------------------------------------------------------- inside Blender: measure one action, one gear set
def probe(anim_path, gear, raw):
    import bpy
    from bpy_extras.object_utils import world_to_camera_view as w2c
    sys.path.insert(0, str(HERE))
    import render_hf                            # imports trial render.py / apply.py and puts his foot into the leg IK
    render, apply = render_hf.render, render_hf.apply
    sc, vl = bpy.context.scene, bpy.context.view_layer
    rig, body = bpy.data.objects["rig"], bpy.data.objects["body"]
    render.settings(); render.camera()
    anim, timing = apply.build_action(rig, anim_path)
    W, H = render.CELL
    px = lambda co: [round(w2c(sc, sc.camera, co).x * W, 2), round((1 - w2c(sc, sc.camera, co).y) * H, 2)]
    names = [g.name for g in body.vertex_groups]
    top = {v.index: names[max(v.groups, key=lambda g: g.weight).group] for v in body.data.vertices if v.groups}
    rest = {v.index: v.co.copy() for v in body.data.vertices}
    group = lambda *bones: [i for i, b in top.items() if b in bones]
    pts = {}                                    # rest vertex sets: sole ends, palms, head
    for s in "RL":
        ankle = rig.data.bones[f"foot.{s}"].head_local
        sole = [i for i in group(f"foot.{s}", f"toe.{s}") if rest[i].z < 0.6]
        xs = [rest[i].x for i in sole]
        pts[f"{s}.heel"] = [i for i in sole if rest[i].x < min(xs) + 1.0]
        pts[f"{s}.ball"] = [i for i in sole if abs(rest[i].x - ankle.x - rig[f"foot.{s}"][2]) < 1.0]
        pts[f"{s}.toe"] = [i for i in sole if rest[i].x > max(xs) - 1.0]
    pts["palm.R"], pts["palm.L"], pts["head"] = group("hand.R"), group("hand.L"), group("head")
    ride = {"palm.R": "weapon", "palm.L": "offhand", "head": "head"}
    mean = lambda co, ids: sum((co[i] for i in ids), co[ids[0]] * 0) / len(ids)
    bone_m = lambda b: rig.matrix_world @ rig.pose.bones[b].matrix
    # each set's centre in its riding bone's frame at rest; a drawing's offset from that is how far the gear left it
    home = {k: rig.data.bones[b].matrix_local.inverted() @ mean(rest, pts[k]) for k, b in ride.items()}
    rows = []
    for i, at, hold in timing:
        sc.frame_set(at); vl.update()
        ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
        co = {v.index: body.matrix_world @ v.co for v in ev.data.vertices}
        feet = {k: {"px": px(p), "z": round(p.z, 2)} for k in pts if k[2:] in ("heel", "ball", "toe") for p in [mean(co, pts[k])]}
        gear_off = {k: round((mean(co, pts[k]) - bone_m(b) @ home[k]).length, 2) for k, b in ride.items()}
        rows.append({"i": i, "at": at, "hold": hold, "feet": feet, "gear": gear_off})
    (pathlib.Path(raw) / f"{anim['name']}_{gear}_probe_hf.json").write_text(json.dumps(rows, indent=1), encoding="utf-8")
    print("PROBE OK")


# ---------------------------------------------------------------- outside Blender: the checks
def checks(name, gear):
    import numpy as np
    from PIL import Image
    meta = json.loads((RAW / f"{name}_{gear}.json").read_text(encoding="utf-8"))
    pr = json.loads((RAW / f"{name}_{gear}_probe_hf.json").read_text(encoding="utf-8"))
    on = lambda p: np.array(Image.open(p).convert("RGBA"))[..., 3] > 0
    low = lambda f: int(np.nonzero(f.any(1))[0].max())
    frames = [on(OUT / "frames" / f"{name}_{gear}_{d['i']}.png") for d in meta["drawings"]]
    trial = [on(p) for d in meta["drawings"] for p in [TRIAL / "frames" / f"{name}_{gear}_{d['i']}.png"] if p.exists()]
    out, fails = [], []
    def rep(label, value, ok=True):
        out.append(f"  {label}: {value}" + ("" if ok else "   FAIL")); ok or fails.append(label)

    planted = [any(p["z"] < 1.0 for p in r["feet"].values()) for r in pr]
    rows = [low(f) for f in frames]
    rep(f"lowest row per drawing (= {GROUND} when a sole is down), pixels below it", f"{rows}, {sum(int(f[GROUND + 1:].sum()) for f in frames)}",
        all(r == GROUND for r, p in zip(rows, planted) if p) and not any(f[GROUND + 1:].any() for f in frames))
    if trial:
        rep("  the trial's lowest rows", [low(f) for f in trial])
    v = json.loads((ROOT / meta["action"]).read_text(encoding="utf-8")).get("ground", SPEED.get(name, 0.0))
    # a point is down when its foot is planted (lowest under 1 px, as render_hf.py) and it is within 0.5 px of the
    # foot's lowest point; a down point keeps its screen row and moves back with the ground, v px a game frame
    down = lambda r, k: r["feet"][k]["z"] < 1.0 and r["feet"][k]["z"] - min(r["feet"][f"{k[0]}.{e}"]["z"] for e in ("heel", "ball", "toe")) < 0.5
    for k in pr[0]["feet"]:
        moves = [float(np.hypot(b["feet"][k]["px"][0] - a["feet"][k]["px"][0] + v * (b["at"] - a["at"]),
                                b["feet"][k]["px"][1] - a["feet"][k]["px"][1]))
                 for a, b in zip(pr, pr[1:]) if down(a, k) and down(b, k)]
        # a pair moving more than 4 px is a real step (the lunge, a roll's foot touching down), the move's own, not a
        # slide; only that pair is let off, so a small slide of the same foot elsewhere still shows
        steps = sum(m > 4 for m in moves)
        mv = max((m for m in moves if m <= 4), default=0.0)
        # band as check_attack.py's; the free test, measured this way, moves its heels up to 0.84 (heel strike to flat)
        rep(f"planted {k}: drawing pairs on the ground, max slide px (<= 1)", f"{len(moves)}, {mv:.2f}" + (f" ({steps} step{'s' * (steps > 1)} let off)" if steps else ""), mv <= 1)
    for k in pr[0]["gear"]:
        mx = max(r["gear"][k] for r in pr)
        rep(f"{k} off its gear bone, max px over the drawings (<= 1)", f"{mx:.2f}", mx <= 1)
    return out, fails


def main():
    global RAW, OUT
    args, gears = sys.argv[1:], "AB"
    while args and args[0] in ("--dir", "--gears"):
        if args[0] == "--dir":
            OUT = pathlib.Path(args[1]).resolve(); RAW = OUT / "raw"
        else:
            gears = args[1]
        args = args[2:]
    names = args or ["walk", "run", "jab1", "fsmash"]
    failed = 0
    for name in names:
        for gear in gears:
            action = json.loads((RAW / f"{name}_{gear}.json").read_text(encoding="utf-8"))["action"]   # what was rendered
            r = subprocess.run([BLENDER, "-b", str(HERE / "gladiator_hf.blend"), "--factory-startup", "--python", __file__, "--",
                                str(ROOT / action), gear, str(RAW)], capture_output=True, text=True)
            assert "PROBE OK" in r.stdout, r.stdout[-2000:] + r.stderr[-2000:]
            out, fails = checks(name, gear)
            print(f"{name} gear {gear}: {len(fails)} failing")
            print("\n".join(out))
            failed += len(fails)
    return 1 if failed else 0


if __name__ == "__main__":
    if "--" in sys.argv:                        # inside Blender
        probe(*sys.argv[sys.argv.index("--") + 1:][:3])
    else:
        sys.exit(main())

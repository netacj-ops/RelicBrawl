"""The section-4 checks of docs/research/anim_tools.md for the trial's attacks, gear A and B, on the rendered frames.

  python tools/art/trial3d/check_attack.py [anim ...]      (default: jab1 fsmash; render them first with run_all.sh)

Runs this same file inside Blender once per action and gear to measure the poses: the weapon tip and the soles
projected to game pixels, the lowest weapon point, and two 4x silhouettes (the weapon alone, everything but the weapon)
into the raw folder. Then reads the pixelized frames (art/previews/trial3d/frames) and prints one block per move and
gear; "FAIL" marks a number outside the section-4 pass band. Exit code 1 if anything fails.
"""
import json, pathlib, subprocess, sys
sys.dont_write_bytecode = True      # as render.py: no __pycache__ in the trial folder

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
RAW, OUT = ROOT / "art/previews/trial3d/raw", ROOT / "art/previews/trial3d"
BLENDER = "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
GROUND = 143                      # last row a planted sole (with its outline) may reach


# ---------------------------------------------------------------- inside Blender: measure one action, one gear set
def probe(anim_path, gear):
    import bpy
    from bpy_extras.object_utils import world_to_camera_view
    sys.path.insert(0, str(HERE))
    import render, apply
    sc, vl = bpy.context.scene, bpy.context.view_layer
    rig = bpy.data.objects["rig"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.get("gear", gear) == gear]
    for o in bpy.data.objects:
        if "gear" in o:
            o.hide_render = o["gear"] != gear
    render.settings(); render.camera()
    anim, timing = apply.build_action(rig, anim_path)
    W, H = render.CELL
    px = lambda co: [round(c, 2) for c in (world_to_camera_view(sc, sc.camera, co).x * W, (1 - world_to_camera_view(sc, sc.camera, co).y) * H)]
    wpn = [o for o in meshes if o.parent_bone == "weapon"]
    far = max(v.co.x for o in wpn for v in o.data.vertices)          # mesh coords are rest world coords: +X = along the weapon
    tip = [(o, v.co) for o in wpn for v in o.data.vertices if v.co.x > far - 0.05]

    def sole(s, end):                                                # bottom middle of the heel or the toe end of a sole
        o = bpy.data.objects[f"sole.{s}" if end == "heel" else f"sole_toe.{s}"]
        vs = [v.co for v in o.data.vertices]
        x = (min if end == "heel" else max)(v.x for v in vs)
        pts = [o.matrix_world @ v for v in vs if abs(v.x - x) < 1e-3 and v.z < 0.5]
        return sum(pts, pts[0] * 0) / len(pts)

    white = bpy.data.materials.new("_white"); white.use_nodes = True
    nt = white.node_tree; nt.nodes.clear()
    em, mo = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs[0], mo.inputs["Surface"])
    rows, shown = [], [o for o in meshes if not o.hide_render]
    for i, at, hold in timing:
        sc.frame_set(at); vl.update()
        t = sum((o.matrix_world @ c for o, c in tip), tip[0][1] * 0) / len(tip)
        wz = min((o.matrix_world @ v.co).z for o in wpn for v in o.data.vertices)
        feet = {f"{s}.{e}": {"px": px(p), "z": round(p.z, 2)} for s in "RL" for e in ("heel", "toe") for p in [sole(s, e)]}
        rows.append({"i": i, "at": at, "hold": hold, "tip": px(t), "weapon_min_z": round(wz, 2), "feet": feet})
        vl.material_override = white
        for part, keep in (("w", wpn), ("b", [o for o in shown if o not in wpn])):
            for o in shown:
                o.hide_render = o not in keep
            sc.render.filepath = str(RAW / f"{anim['name']}_{gear}_{i}_{part}.png")
            bpy.ops.render.render(write_still=True)
        for o in shown:
            o.hide_render = False
        vl.material_override = None
    (RAW / f"{anim['name']}_{gear}_probe.json").write_text(json.dumps(rows, indent=1), encoding="utf-8")
    print("PROBE OK")


# ---------------------------------------------------------------- outside Blender: the checks
def checks(name, gear, cls):
    import numpy as np
    from PIL import Image
    sys.path.insert(0, str(HERE))
    from pixelize import palette, MIN_COVER, frame as pixel_step
    anim = json.loads((HERE / "anims" / f"{name}.json").read_text(encoding="utf-8"))
    meta = json.loads((RAW / f"{name}_{gear}.json").read_text(encoding="utf-8"))
    pr = json.loads((RAW / f"{name}_{gear}_probe.json").read_text(encoding="utf-8"))
    img = lambda p: np.array(Image.open(p).convert("RGBA"))
    frames = [img(OUT / "frames" / f"{name}_{gear}_{d['i']}.png") for d in meta["drawings"]]
    rm = json.loads((RAW / f"rest_{gear}.json").read_text(encoding="utf-8"))
    rest = pixel_step(RAW, rm, rm["drawings"][0], palette())        # the rest render through today's pixel step
    s = meta["scale"]

    def mask4(p):                                                    # a 4x silhouette cut to game pixels as pixelize does
        a = img(p)[..., 3] > 127
        return a.reshape(a.shape[0] // s, s, a.shape[1] // s, s).sum((1, 3)) >= MIN_COVER

    out, fails = [], []
    def rep(label, value, ok=True):
        out.append(f"  {label}: {value}" + ("" if ok else "   FAIL")); ok or fails.append(label)

    # timing
    want = {k: v for k, v in cls.get(name, {}).items() if k in ("len", "active", "charge")}
    bad = {k: (anim.get(k), v) for k, v in want.items() if anim.get(k) != v}
    rep("timing = class file", "exact" if not bad else bad, not bad)
    rep("drawings (distinct poses)", f"{len(pr)} ({len({d['pose'] if isinstance(d['pose'], str) else json.dumps(d['pose']) for d in anim['drawings']})})")
    # the tip, per game frame
    n = anim["len"]
    at = [next(r for r in reversed(pr) if r["at"] <= t) for t in range(n)]          # the drawing shown on each frame
    tip = np.array([r["tip"] for r in at])
    act = [t for a, b in anim["active"] for t in range(a, b + 1)]
    a0, a1 = min(act), max(act)
    speed = np.r_[0, np.linalg.norm(np.diff(tip, axis=0), axis=1)]
    rep("swing: tip px/frame, peak while active (>= 5)", round(float(speed[a0:a1 + 1].max()), 1), speed[a0:a1 + 1].max() >= 5)
    strike = tip[a0] - tip[a0 - 1]
    wind = [r for r in pr if 0 < r["at"] < a0]
    ext = max(wind, key=lambda r: np.linalg.norm(np.array(r["tip"]) - tip[0])) if wind else None
    if ext:                                                          # section 4 asks it of tilts and smashes, not jabs
        v = np.array(ext["tip"]) - tip[0]
        cos = float(v @ strike / (np.linalg.norm(v) * np.linalg.norm(strike) + 1e-9))
        rep("wind-up against strike: cos (< 0), hold (>= 2)", f"{cos:.2f}, held {ext['hold']} (drawing #{ext['i']})",
            (cos < 0 and ext["hold"] >= 2) or not ("smash" in name or "tilt" in name))
    u = strike / (np.linalg.norm(strike) + 1e-9)
    ft = 0
    while a1 + 1 + ft < n and (tip[a1 + 1 + ft] - tip[a1]) @ u >= 1:
        ft += 1
    rep("follow-through: frames the tip keeps going (>= 2)", ft, ft >= 2)
    path = [np.array(r["tip"]) for r in pr if ext and ext["at"] <= r["at"] <= a1 + ft]   # wind-up end to follow-through end
    path = [p for k, p in enumerate(path) if k == 0 or np.linalg.norm(p - path[k - 1]) >= 1]
    turns = [float(((b - a)[0] * (c - b)[1] - (b - a)[1] * (c - b)[0]) / (np.linalg.norm(b - a) * np.linalg.norm(c - b))) for a, b, c in zip(path, path[1:], path[2:])]
    big = [np.sign(t) for t in turns if abs(t) > 0.1]
    rep("one clean arc: turn sines through the swing", [round(t, 2) for t in turns], all(x == big[0] for x in big))
    # shapes against the idle stance
    on = lambda f: f[..., 3] > 0
    iou = lambda a, b: float((on(a) & on(b)).sum() / (on(a) | on(b)).sum())
    rep("starts / ends in the idle stance: IoU (>= 0.8)", f"{iou(frames[0], rest):.2f} / {iou(frames[-1], rest):.2f}", min(iou(frames[0], rest), iou(frames[-1], rest)) >= 0.8)
    ratio = [on(f).sum() / on(rest).sum() for f in frames]
    rep("size against idle (0.72 to 1.32)", f"{min(ratio):.2f} to {max(ratio):.2f}", 0.72 <= min(ratio) and max(ratio) <= 1.32)
    # feet
    low = [int(np.nonzero(on(f).any(1))[0].max()) for f in frames]
    deep = [int(on(f)[GROUND + 1:].sum()) for f in frames]
    rep(f"lowest row per drawing (= {GROUND}), pixels below it", f"{low}, {deep}", all(l == GROUND for l in low) and not any(deep))
    rep("lowest weapon point, world z per drawing (>= 0)", [r["weapon_min_z"] for r in pr], all(r["weapon_min_z"] >= 0 for r in pr))
    for k in ("R.toe", "R.heel", "L.toe", "L.heel"):
        p = [r["feet"][k] for r in pr]
        grounded = [q["px"] for q in p if q["z"] < 0.5]
        mv = max(np.linalg.norm(np.array(q) - grounded[0]) for q in grounded) if grounded else 0
        step = mv > 4                                                # a real step (the lunge) is the move's own, not a slide
        rep(f"planted {k}: drawings on the ground, max move px (<= 1)", f"{len(grounded)}/{len(p)}, {mv:.2f}" + (" (a step)" if step else ""), mv <= 1 or step)
    # pixels
    pal = np.vstack([palette(), [[0, 0, 0]]]).astype(int)
    offpal = sum(int((np.abs(f[on(f)][:, None, :3].astype(int) - pal[None]).sum(-1).min(-1) > 0).sum()) for f in frames)
    halfa = sum(int(((f[..., 3] > 0) & (f[..., 3] < 255)).sum()) for f in frames)
    rep("clean pixels: off-palette, part-alpha", f"{offpal}, {halfa}", offpal == 0 and halfa == 0)

    def orphans(f):                                                  # specks: no pixel of the same colour among the 8 around
        c = f[..., :3].astype(int) @ [65536, 256, 1]; c[~on(f)] = -1
        p = np.pad(c, 1, constant_values=-1)
        same = sum(p[1 + dy:1 + dy + c.shape[0], 1 + dx:1 + dx + c.shape[1]] == c for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx)
        return on(f) & (c != c[on(f)].min()) & (same == 0)
    rep("colour specks per drawing (rest has %d)" % orphans(rest).sum(), [int(orphans(f).sum()) for f in frames])
    same0, same1 = int((frames[0] != rest).any(-1).sum()), int((frames[-1] != rest).any(-1).sum())
    rep("flicker: pixels off the rest frame, first / last drawing (0)", f"{same0} / {same1}", same0 == 0 and same1 == 0)
    still = []
    for k in range(1, len(pr)):
        for side in "RL":
            a, b = (np.array([pr[j]["feet"][f"{side}.{e}"]["px"] for e in ("heel", "toe")]) for j in (k - 1, k))
            if np.abs(a - b).max() < 0.5 and min(pr[j]["feet"][f"{side}.{e}"]["z"] for j in (k - 1, k) for e in ("heel", "toe")) < 0.5:
                x0, x1 = int(a[:, 0].min()) - 1, int(np.ceil(a[:, 0].max())) + 2     # a planted sole that moved under half a pixel
                still.append(int((frames[k - 1][GROUND - 1:GROUND + 1, x0:x1] != frames[k][GROUND - 1:GROUND + 1, x0:x1]).any(-1).sum()))
    rep("flicker: changed pixels on planted soles that moved under 0.5 px (0)", f"{sum(still)} over {len(still)} sole-pairs", sum(still) == 0)
    rep("pixels changed, drawing to drawing", [int((a != b).any(-1).sum()) for a, b in zip(frames, frames[1:])])
    # the weapon against the body on the hit drawings
    for r in pr:
        if a0 <= r["at"] <= a1:
            w, b = (mask4(RAW / f"{name}_{gear}_{r['i']}_{x}.png") for x in "wb")
            share = (w & ~b).sum() / max(w.sum(), 1)
            ys, xs = np.nonzero(w)
            rep(f"hit #{r['i']}: weapon px outside the body (>= 60%), weapon box x{xs.min()}-{xs.max()} y{ys.min()}-{ys.max()}",
                f"{share:.0%} of {w.sum()}", share >= 0.6)
    rep("tip per drawing (game px)", [[round(v) for v in r["tip"]] for r in pr])
    return out, fails


def main():
    names = sys.argv[1:] or ["jab1", "fsmash"]
    cls = json.loads((ROOT / "art/anims/timings.json").read_text(encoding="utf-8"))["classes"]["short_sword"]
    failed = 0
    for name in names:
        for gear in "AB":
            r = subprocess.run([BLENDER, "-b", str(HERE / "gladiator.blend"), "--factory-startup", "--python", __file__, "--",
                                str(HERE / "anims" / f"{name}.json"), gear], capture_output=True, text=True)
            assert "PROBE OK" in r.stdout, r.stdout[-2000:] + r.stderr[-2000:]
            out, fails = checks(name, gear, cls)
            print(f"{name} gear {gear}: {len(fails)} failing")
            print("\n".join(out))
            failed += len(fails)
    return 1 if failed else 0


if __name__ == "__main__":
    if "--" in sys.argv:                                             # inside Blender
        probe(*sys.argv[sys.argv.index("--") + 1:][:2])
    else:
        sys.exit(main())

"""Render one action of the Higgsfield Gladiator (gladiator_hf.blend) with one gear set, as tools/art/trial3d/render.py
does for the trial: the same camera, cell, ground point, depth pass, file names and timing json (it imports render.py
and apply.py from there, so the camera cannot drift from the trial's).

  "$B" -b tools/art/model3d/gladiator_hf.blend --factory-startup --python tools/art/model3d/render_hf.py -- \
      --anim tools/art/trial3d/anims/walk.json --gear A --out art/previews/model3d/raw [--only 0 3]

Three things are new, all because his body and gear are textured models and his feet are his own:
- toon_tex: his texture colour times a constant light band (BAND), picked by the angle between the surface and
  render.LIGHT at the trial's cuts (render.BANDS). No lights, so no shadow noise; pixelize.py then votes the colours
  onto his palette.
- solve_leg (with reach and build_action): the action files place the trial's ankle, 4 px above its sole. His ankle
  sits higher above a differently shaped foot, so each target is moved to put his sole where the trial's was, a
  planted sole is set onto the ground row, and a leg stretches a little where that is past his reach.
- snap_head_gear: each drawing, the helmet is moved under half a pixel so it lands on whole game pixels (his
  textured helmet flickered under sub-pixel head motion, the trial's flat one did not).
The timing json also names the action file used ("action"), so check_hf.py probes what was rendered.
"""
import argparse, json, math, pathlib, sys
sys.dont_write_bytecode = True                  # no __pycache__ in the trial folder
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "trial3d"))
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Quaternion, Vector
import render, apply                            # tools/art/trial3d: camera, settings, depth pass; action files

BAND = (0.8, 1.0, 1.45)         # the dark, mid and light band: graded texture colour x this (cuts: render.BANDS)
CAP = 215 / 255                 # the light band brightens a colour only until its brightest channel reaches this
# per model (saturation, gain), so his main colours land on the matching palette tones after pixelize.py's vote:
# skin #8f593d/#a36248/#d99b72, quilt #96805d/#c3aa7b/#c1b699, bronze #70442b/#906536/#a26b39, shield red #43211e,
# steel #5a5d63/#8a8d92/#c9cac9. The gear textures are more saturated than his palette (bronze has almost no blue).
# Helmet A and shield A are kept dark: at gain 1.15 the helmet's bronze voted onto the light skin and light bronze
# (one tone) and he read bare-headed; at 0.85 the shield's face split into three browns and read as striped wood.
# Helmet B too: at (0.7, 1.0) its dark steel came out light grey and tan, the tone of his quilted sleeve, and in the
# forward smash swing, with the sleeve in front of it, the helmet did not read.
GRADE = {"hf_body": (1.0, 0.78), "hf_helmet_A": (0.7, 0.72), "hf_sword_A": (0.7, 1.1), "hf_shield_A": (1.0, 0.6),
         "hf_helmet_B": (0.5, 0.75), "hf_axe_B": (0.7, 1.0), "hf_shield_B": (0.85, 1.1)}
TRIAL_ANKLE = 4.05              # build.py: the ankle 4 px up, sole bottom at -0.05; heel end x -3.0, ball joint (7, 1.2)
TRIAL_PIVOT = {"heel": (-3.0, -TRIAL_ANKLE), "ball": (7.0, 1.2 - 4.0)}     # from the trial's ankle
GROUND_Y = 571.6 / 4            # the lowest point of every planted trial sole on screen (the anims' hand-set ik heights):
                                # the 4x vote puts the sole on row 142 and pixelize.py's outline on row 143


def toon_tex(m):
    """Graded texture colour x a constant light band -> emission. The band comes from the angle between the surface
    and render.LIGHT, as the trial's; in the light band a colour is brightened at most until it reaches CAP (a
    brighter cream or skin would vote onto the steel grey). The texture is read as Non-Color, so with the Raw view
    its bytes come out unchanged where the grade and band are 1."""
    sat, gain = GRADE.get(m.name, (1.0, 1.0))
    img = next(n.image for n in m.node_tree.nodes if n.type == "TEX_IMAGE")
    img.colorspace_settings.name = "Non-Color"
    nt = m.node_tree
    nt.nodes.clear()

    def N(kind, **kw):
        node = nt.nodes.new(kind)
        for k, v in kw.items():
            setattr(node, k, v)
        return node
    L = nt.links.new
    tex = N("ShaderNodeTexImage", image=img, interpolation="Linear")
    hsv = N("ShaderNodeHueSaturation"); hsv.inputs["Saturation"].default_value = sat
    col = N("ShaderNodeVectorMath", operation="SCALE"); col.inputs["Scale"].default_value = gain
    rgb = N("ShaderNodeSeparateColor")
    mx1, mx2 = N("ShaderNodeMath", operation="MAXIMUM"), N("ShaderNodeMath", operation="MAXIMUM")
    cap = N("ShaderNodeMath", operation="DIVIDE"); cap.inputs[0].default_value = CAP
    cap1 = N("ShaderNodeMath", operation="MAXIMUM"); cap1.inputs[1].default_value = 1.0
    geo = N("ShaderNodeNewGeometry")
    dot = N("ShaderNodeVectorMath", operation="DOT_PRODUCT"); dot.inputs[1].default_value = render.LIGHT
    fac = N("ShaderNodeMath", operation="MULTIPLY_ADD"); fac.inputs[1].default_value = 0.5; fac.inputs[2].default_value = 0.5
    ramp = N("ShaderNodeValToRGB"); cr = ramp.color_ramp; cr.interpolation = "CONSTANT"
    while len(cr.elements) < len(BAND):
        cr.elements.new(0.5)
    for e, pos, b in zip(cr.elements, [0.0] + [(t + 1) / 2 for t in render.BANDS], BAND):
        e.position = pos; e.color = (b / 2, b / 2, b / 2, 1.0)          # halved: ramp colours stay in 0..1
    lvl = N("ShaderNodeMath", operation="MULTIPLY"); lvl.inputs[1].default_value = 2.0
    low = N("ShaderNodeMath", operation="MINIMUM")
    out_c = N("ShaderNodeVectorMath", operation="SCALE")
    em, out = N("ShaderNodeEmission"), N("ShaderNodeOutputMaterial")
    L(tex.outputs["Color"], hsv.inputs["Color"]); L(hsv.outputs["Color"], col.inputs[0])
    L(col.outputs["Vector"], rgb.inputs["Color"])
    L(rgb.outputs[0], mx1.inputs[0]); L(rgb.outputs[1], mx1.inputs[1]); L(mx1.outputs[0], mx2.inputs[0]); L(rgb.outputs[2], mx2.inputs[1])
    L(mx2.outputs[0], cap.inputs[1]); L(cap.outputs[0], cap1.inputs[0])
    L(geo.outputs["Normal"], dot.inputs[0]); L(dot.outputs["Value"], fac.inputs[0]); L(fac.outputs[0], ramp.inputs["Fac"])
    L(ramp.outputs["Color"], lvl.inputs[0]); L(lvl.outputs[0], low.inputs[0]); L(cap1.outputs[0], low.inputs[1])
    L(col.outputs["Vector"], out_c.inputs[0]); L(low.outputs[0], out_c.inputs["Scale"])
    L(out_c.outputs["Vector"], em.inputs["Color"]); L(em.outputs[0], out.inputs["Surface"])
    m.surface_render_method = "DITHERED"        # opaque: the model's alpha is not used


_solve_leg, _build_action = apply.solve_leg, apply.build_action
FOOT = {}                                       # side -> his foot and toe vertex indices, filled on first use


def foot_low(s):
    """His skinned foot in the current pose: its lowest point on screen (game px from the cell top) and lowest z."""
    body, sc = bpy.data.objects["body"], bpy.context.scene
    if s not in FOOT:
        names = [g.name for g in body.vertex_groups]
        FOOT[s] = [v.index for v in body.data.vertices
                   if v.groups and names[max(v.groups, key=lambda g: g.weight).group] in (f"foot.{s}", f"toe.{s}")]
    bpy.context.view_layer.update()
    ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    pts = [body.matrix_world @ ev.data.vertices[i].co for i in FOOT[s]]
    return max((1 - world_to_camera_view(sc, sc.camera, p).y) * render.CELL[1] for p in pts), min(p.z for p in pts)


def reach(rig, s, x, z):
    """Stretch the thigh along its length (the shin follows, the foot keeps its shape) if the ankle target (x, z) is
    past his straight leg. His ball joint is 3.3 px nearer his ankle than the trial's, so in the trial's deepest
    push-offs (heel up 45 to 55 degrees, back leg straight) his ankle must go up to 1.35 px lower: 3.8 % at most."""
    th, sh = rig.pose.bones[f"thigh.{s}"], rig.pose.bones[f"shin.{s}"]
    rig.data.bones[f"foot.{s}"].inherit_scale = "NONE"
    th.scale = (1, 1, 1)
    bpy.context.view_layer.update()
    hip = rig.matrix_world @ th.head
    th.scale = (1, max(1.0, math.hypot(x - hip.x, z - hip.z) / (th.bone.length + sh.bone.length)), 1)


def solve_leg(rig, pose, s, target):
    """apply.py's leg IK for his foot. A target [x, z, foot] puts the trial's ankle at (x, z), 4.05 px above its sole.
    His sole must land where the trial's lands: raise the ankle by the difference in ankle height and, for a tilted
    foot, turn his foot about the same point the trial's turns about (the heel's bottom end when the toe is up; the
    ball joint when the heel is up, as the action files were written, so toes bent back flat stay put):
    ankle += (R(foot) - I)(trial pivot - his pivot), both pivots measured from their ankles. That keeps planted feet
    where the trial's are along the ground. Their height on screen is then set as the trial's were set by hand: a
    planted foot (lowest point under 1 px; in the trial's actions a foot is either under 0.6 or over 2.6) is moved
    up or down until its lowest point is on GROUND_Y."""
    x, z, foot = target
    ankle, heel, ball = rig[f"foot.{s}"]
    (tx, tz), (hx, hz) = ((TRIAL_PIVOT["heel"], (heel, -ankle)) if foot > 0 else
                          (TRIAL_PIVOT["ball"], (ball, rig.data.bones[f"toe.{s}"].head_local.z - ankle)))
    dx, dz = tx - hx, tz - hz
    c, si = math.cos(math.radians(foot)), math.sin(math.radians(foot))
    x, z = x + dx * c - dz * si - dx, z + ankle - TRIAL_ANKLE + dx * si + dz * c - dz
    reach(rig, s, x, z); _solve_leg(rig, pose, s, (x, z, foot))
    y, low = foot_low(s)
    if low < 1.0:
        z += (y - GROUND_Y) / math.cos(math.radians(render.ELEV))
        reach(rig, s, x, z); _solve_leg(rig, pose, s, (x, z, foot))


def build_action(rig, path):
    """apply.build_action, plus a key per drawing on each thigh's scale (reach), which apply.py does not key."""
    anim, timing = _build_action(rig, path)
    for (i, at, hold), d in zip(timing, sorted(anim["drawings"], key=lambda d: d["at"])):
        for s in "RL":
            rig.pose.bones[f"thigh.{s}"].scale = (1, 1, 1)
        apply.set_pose(rig, apply.resolve(anim["poses"], d["pose"]))
        for s in "RL":
            rig.pose.bones[f"thigh.{s}"].keyframe_insert("scale", frame=at)
    return anim, timing


apply.solve_leg, apply.build_action = solve_leg, build_action      # apply.set_pose looks solve_leg up at call time
_set_pose = apply.set_pose


def turn(rig, name, q):
    """Turn one pose bone (and all below it) by the world rotation q about its head."""
    pb, W = rig.pose.bones[name], rig.matrix_world
    M = W @ pb.matrix
    h = M.translation.copy()
    pb.matrix = W.inverted() @ Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ M
    bpy.context.view_layer.update()


def aim_blade(rig, pose):
    """A pose's "blade" = (angle, edge, flat): the weapon turned in the fist so that it lies in the picture's plane,
    pointing `angle` degrees on screen (0 = forward, 90 = up), full length whatever the body's turn; edge -1 = its
    cutting edge on the clockwise side of that (down for a blade that points forward: a falling cut), +1 = the other
    side (a rising cut), between = rolled toward the viewer; flat 0 to 1 = how much of this is done (0: the weapon
    stays where the arm's own angles put it). Needs the scene's camera."""
    ang, edge, flat = apply.vec(pose["bones"].get("blade", 0))
    if flat <= 0 or "blade" not in rig.pose.bones:
        return
    cam = bpy.context.scene.camera.matrix_world.to_3x3()
    R, U, N = cam @ Vector((1, 0, 0)), cam @ Vector((0, 1, 0)), cam @ Vector((0, 0, 1))
    pb, W3 = rig.pose.bones["weapon"], rig.matrix_world.to_3x3()
    a, k = math.radians(ang), min(flat, 1.0)
    d = (W3 @ pb.matrix.to_3x3() @ Vector((0, 1, 0))).normalized()                  # a bone's Y = its length
    turn(rig, "hand.R", Quaternion().slerp(d.rotation_difference(R * math.cos(a) + U * math.sin(a)), k))
    d = (W3 @ pb.matrix.to_3x3() @ Vector((0, 1, 0))).normalized()
    e = W3 @ pb.matrix.to_3x3() @ Vector((0, 0, -1))                                # build_hf.py: the edge side at rest
    phi = (edge + 1) / 2 * math.pi
    want = (R * math.sin(a) - U * math.cos(a)) * math.cos(phi) + N * math.sin(phi)
    turn(rig, "weapon", Quaternion(d, math.atan2(d.dot(e.cross(want)), e.dot(want)) * k))


def set_pose(rig, pose):
    """apply.set_pose, then the blade laid flat (aim_blade), then a two-handed fighter's off hand onto the weapon
    (build_hf.py: rig["grip"] = where along the grip, from the sword hand; the pose's "grip" bone value, 0 to 1 =
    how much). The palm goes from where the pose's own arm angles put it toward that point, by a two-bone solve of
    the off arm; the elbow stays on the side those angles put it, so an action file steers it with the arm's
    angles as before. Out of reach: as near as the arm gets."""
    _set_pose(rig, pose)
    aim_blade(rig, pose)
    g = apply.vec(pose["bones"].get("grip", 0))[0] if "grip" in rig else 0
    if g <= 0:
        return
    pbs, W = rig.pose.bones, rig.matrix_world
    S, E, P = W @ pbs["upperarm.L"].head, W @ pbs["forearm.L"].head, W @ pbs["offhand"].head
    T = P.lerp(W @ (pbs["weapon"].matrix @ Vector((0, rig["grip"], 0))), min(g, 1.0))
    L1, L2, v = (E - S).length, (P - E).length, T - S
    d = min(max(v.length, abs(L1 - L2) + 1e-3), L1 + L2 - 1e-3)
    n = v.normalized()
    a = (L1 * L1 - L2 * L2 + d * d) / (2 * d)
    side = (E - S) - n * (E - S).dot(n)
    if side.length < 1e-4:                      # the arm was straight at the target: bend down and out
        side = Vector((0, 1, -1)) - n * Vector((0, 1, -1)).dot(n)
    E2 = S + n * a + side.normalized() * math.sqrt(max(L1 * L1 - a * a, 0.0))
    turn(rig, "upperarm.L", (E - S).rotation_difference(E2 - S))
    turn(rig, "forearm.L", (W @ pbs["offhand"].head - E2).rotation_difference(S + n * d - E2))


apply.set_pose = set_pose                       # apply.build_action looks set_pose up at call time


HOME = {}                                       # helmet name -> its own transform, before any snap


def snap_head_gear():
    """Move each helmet by minus the sub-pixel remainder of its box centre on screen, so it lands on whole game px
    in every drawing. Its fine texture aliased under the head's sub-pixel moves: up to 17 % of helmet A's pixels
    changed colour per walk drawing, against at most 3 % on the trial's flat banded helmet. Moves it 0.5 px at most
    on each screen axis."""
    sc = bpy.context.scene
    cam = sc.camera.matrix_world.to_3x3()
    right, up = (cam @ Vector((1, 0, 0))).normalized(), (cam @ Vector((0, 1, 0))).normalized()   # 1 unit = 1 game px
    for ob in bpy.data.objects:
        if "gear" in ob and ob.parent_bone == "head":
            ob.matrix_basis = HOME.setdefault(ob.name, ob.matrix_basis.copy())
            bpy.context.view_layer.update()
            c = sum((ob.matrix_world @ Vector(p) for p in ob.bound_box), Vector()) / 8
            v = world_to_camera_view(sc, sc.camera, c)
            x, y = v.x * render.CELL[0], (1 - v.y) * render.CELL[1]                  # game px, y down
            m = ob.matrix_world.copy()
            m.translation += right * (round(x) - x) - up * (round(y) - y)
            ob.matrix_world = m
    bpy.context.view_layer.update()


BLADE_FROM = 6.8                # sword_A at rest: the blade starts here (x from the ground point; the guard ends at 6.8)


def blade(k):
    """The sword's blade made k times as long (the owner: "make his sword a little longer"): its vertices past the
    guard are moved out along the weapon bone. Returns the object and its (guard, tip) points for blade_px().
    Another fighter's weapon (no sword_A in the file): the shown piece on the weapon bone, its blade from the
    "blade_from" build_hf.py stored on it, and the guard point in the blade's own middle there (a curved blade's tip
    is not level with it)."""
    ob = bpy.data.objects.get("sword_A") or next(o for o in bpy.data.objects if "gear" in o and o.parent_bone == "weapon"
                                                 and not o.hide_render)
    start = ob.get("blade_from", BLADE_FROM)
    M = ob.matrix_world.copy()                  # the file is saved at rest: world = rest space
    for v in ob.data.vertices:
        w = M @ v.co
        if w.x > start:
            w.x = start + (w.x - start) * k
            v.co = M.inverted() @ w
    W = [M @ v.co for v in ob.data.vertices]
    tip = max(W, key=lambda w: w.x)
    near = [w for w in W if abs(w.x - start) < 1.5] if "blade_from" in ob else [tip]
    mid = sum(near, Vector()) / len(near)
    return ob, (M.inverted() @ Vector((start, mid.y, mid.z)), M.inverted() @ tip)


def blade_px(sword):
    """[guard x, guard y, tip x, tip y] in the cell's game px (y down) in the current pose."""
    ob, ends = sword
    bpy.context.view_layer.update()
    sc, out = bpy.context.scene, []
    for p in ends:
        v = world_to_camera_view(sc, sc.camera, ob.matrix_world @ p)
        out += [round(v.x * render.CELL[0], 2), round((1 - v.y) * render.CELL[1], 2)]
    return out


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--anim", required=True); ap.add_argument("--gear", default="A", choices=["A", "B"])
    ap.add_argument("--out", required=True); ap.add_argument("--only", type=int, nargs="*")
    ap.add_argument("--blade", type=float, default=1.0)
    ap.add_argument("--fighter")                # another fighter: his colour grades from fighters/<name>.json
    a = ap.parse_args(argv)
    if a.fighter:
        global BAND
        cfg = json.loads((HERE / "fighters" / f"{a.fighter}.json").read_text(encoding="utf-8"))
        GRADE.update({k: tuple(v) for k, v in cfg["grade"].items()})
        BAND = tuple(cfg.get("band", BAND))
    out = pathlib.Path(a.out).resolve(); out.mkdir(parents=True, exist_ok=True)
    rig = bpy.data.objects["rig"]
    for ob in bpy.data.objects:
        if "gear" in ob:
            ob.hide_render = ob["gear"] != a.gear
    for m in bpy.data.materials:
        if "parts" in m:                        # flat part colours painted at build time (parts.py)
            sys.path.insert(0, str(HERE))
            import parts
            parts.shade(m, render.LIGHT, render.BANDS)
        elif "tex" in m:
            toon_tex(m)
        elif "bands" in m:                      # a scripted trial piece (build.py), if one is ever used
            render.toon(m)
    sword = blade(a.blade)
    render.settings(); dist = render.camera()
    anim, timing = apply.build_action(rig, a.anim)
    # where the blade is in each drawing, and in the poses a drawing lists as its "trail" (the blade's path since
    # the drawing before, oldest first; trail.py draws the swoosh from them)
    ds, px = sorted(anim["drawings"], key=lambda d: d["at"]), {}
    for (i, at, hold), d in zip(timing, ds):
        path = []
        for p in d.get("trail", []) + [d["pose"]]:
            apply.set_pose(rig, apply.resolve(anim["poses"], p))
            path.append(blade_px(sword))
        px[i] = {"blade": path[-1], **({"trail": path} if len(path) > 1 else {})}
    name = anim.get("name", pathlib.Path(a.anim).stem)
    todo = [t for t in timing if a.only is None or t[0] in a.only]
    sc, vl = bpy.context.scene, bpy.context.view_layer
    for override, suffix in ((None, ""), (render.depth_material(dist), "_z")):
        vl.material_override = override
        for i, at, hold in todo:
            sc.frame_set(at)
            snap_head_gear()
            sc.render.filepath = str(out / f"{name}_{a.gear}_{i}{suffix}.png")
            bpy.ops.render.render(write_still=True)
    vl.material_override = None
    act, root = pathlib.Path(a.anim).resolve(), HERE.parents[2]
    meta = {"anim": name, "gear": a.gear, "action": (act.relative_to(root) if act.is_relative_to(root) else act).as_posix(),
            "len": anim["len"], "loop": anim.get("loop", False), "scale": render.SCALE,
            "cell": list(render.CELL), "ground_row": render.GROUND_ROW, "depth_span": render.DEPTH_SPAN,
            "active": anim.get("active", []), "charge": anim.get("charge"),
            "blade_len": a.blade,
            "drawings": [{"i": i, "at": at, "hold": hold, "file": f"{name}_{a.gear}_{i}.png", **px[i]}
                         for i, at, hold in timing]}
    (out / f"{name}_{a.gear}.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print(f"RENDER OK {name} gear {a.gear}: {len(todo)} drawings -> {out}")


if __name__ == "__main__":
    main()

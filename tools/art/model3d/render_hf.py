"""Render one action of the Higgsfield Gladiator (gladiator_hf.blend) with one gear set, as tools/art/trial3d/render.py
does for the trial: the same camera, cell, ground point, depth pass, file names and timing json (it imports render.py
and apply.py from there, so the camera cannot drift from the trial's).

  "$B" -b tools/art/model3d/gladiator_hf.blend --factory-startup --python tools/art/model3d/render_hf.py -- \
      --anim tools/art/trial3d/anims/walk.json --gear A --out art/previews/model3d/raw [--only 0 3]

Two things are new, both because his body is a textured model:
- toon_tex: his texture colour times a constant light band (BAND), picked by the angle between the surface and
  render.LIGHT at the trial's cuts (render.BANDS). No lights, so no shadow noise; pixelize.py then votes the colours
  onto his palette.
- solve_leg: the action files place the trial's ankle, 4 px above its sole. His ankle sits higher above a longer
  foot, so each target is moved to put his sole where the trial's was (see solve_leg).
"""
import argparse, json, math, pathlib, sys
sys.dont_write_bytecode = True                  # no __pycache__ in the trial folder
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "trial3d"))
import bpy
import render, apply                            # tools/art/trial3d: camera, settings, depth pass; action files

BAND = (0.8, 1.0, 1.45)         # the dark, mid and light band: graded texture colour x this (cuts: render.BANDS)
CAP = 215 / 255                 # the light band brightens a colour only until its brightest channel reaches this
# per model (saturation, gain), so his main colours land on the matching palette tones after pixelize.py's vote:
# skin #8f593d/#a36248/#d99b72, quilt #96805d/#c3aa7b/#c1b699, bronze #70442b/#906536/#a26b39, shield red #43211e,
# steel #5a5d63/#8a8d92/#c9cac9. The gear textures are more saturated than his palette (bronze has almost no blue).
GRADE = {"hf_body": (1.0, 0.78), "hf_helmet_A": (0.7, 1.15), "hf_sword_A": (0.7, 1.1), "hf_shield_A": (1.0, 0.85),
         "hf_helmet_B": (0.7, 1.0), "hf_axe_B": (0.7, 1.0), "hf_shield_B": (0.85, 1.1)}
TRIAL_ANKLE = 4.05              # build.py: the ankle 4 px up, sole bottom at -0.05; heel end x -3.0, ball x 7.0
TRIAL_PIVOT = {"heel": (-3.0, -TRIAL_ANKLE), "ball": (7.0, -TRIAL_ANKLE)}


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


_solve_leg = apply.solve_leg


def solve_leg(rig, pose, s, target):
    """apply.py's leg IK for his foot. A target [x, z, foot] puts the trial's ankle at (x, z), 4.05 px above its sole.
    His sole must land where the trial's lands: raise the ankle by the difference in ankle height and, for a tilted
    foot, turn his foot about the same point the trial's turns about (the heel when the toe is up, the ball when the
    heel is up): ankle += (R(foot) - I)(trial pivot - his pivot), both pivots measured from their ankles."""
    x, z, foot = target
    ankle, heel, ball = rig[f"foot.{s}"]
    (tx, tz), hx = (TRIAL_PIVOT["heel"], heel) if foot > 0 else (TRIAL_PIVOT["ball"], ball)
    dx, dz = tx - hx, tz + ankle
    c, si = math.cos(math.radians(foot)), math.sin(math.radians(foot))
    return _solve_leg(rig, pose, s, (x + dx * c - dz * si - dx, z + ankle - TRIAL_ANKLE + dx * si + dz * c - dz, foot))


apply.solve_leg = solve_leg                     # apply.set_pose looks it up at call time


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--anim", required=True); ap.add_argument("--gear", default="A", choices=["A", "B"])
    ap.add_argument("--out", required=True); ap.add_argument("--only", type=int, nargs="*")
    a = ap.parse_args(argv)
    out = pathlib.Path(a.out).resolve(); out.mkdir(parents=True, exist_ok=True)
    rig = bpy.data.objects["rig"]
    for ob in bpy.data.objects:
        if "gear" in ob:
            ob.hide_render = ob["gear"] != a.gear
    for m in bpy.data.materials:
        if "tex" in m:
            toon_tex(m)
        elif "bands" in m:                      # a scripted trial piece (build.py), if one is ever used
            render.toon(m)
    render.settings(); dist = render.camera()
    anim, timing = apply.build_action(rig, a.anim)
    name = anim.get("name", pathlib.Path(a.anim).stem)
    todo = [t for t in timing if a.only is None or t[0] in a.only]
    sc, vl = bpy.context.scene, bpy.context.view_layer
    for override, suffix in ((None, ""), (render.depth_material(dist), "_z")):
        vl.material_override = override
        for i, at, hold in todo:
            sc.frame_set(at)
            sc.render.filepath = str(out / f"{name}_{a.gear}_{i}{suffix}.png")
            bpy.ops.render.render(write_still=True)
    vl.material_override = None
    meta = {"anim": name, "gear": a.gear, "len": anim["len"], "loop": anim.get("loop", False), "scale": render.SCALE,
            "cell": list(render.CELL), "ground_row": render.GROUND_ROW, "depth_span": render.DEPTH_SPAN,
            "active": anim.get("active", []), "charge": anim.get("charge"),
            "drawings": [{"i": i, "at": at, "hold": hold, "file": f"{name}_{a.gear}_{i}.png"} for i, at, hold in timing]}
    (out / f"{name}_{a.gear}.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print(f"RENDER OK {name} gear {a.gear}: {len(todo)} drawings -> {out}")


if __name__ == "__main__":
    main()

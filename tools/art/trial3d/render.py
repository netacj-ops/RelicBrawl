"""Render one action of the Gladiator with one gear set: a colour PNG and a depth PNG per drawing, at 4x game size.

  blender -b tools/art/trial3d/gladiator.blend --python tools/art/trial3d/render.py -- \
      --anim tools/art/trial3d/anims/idle.json --gear A --out art/previews/trial3d/raw [--only 0 3]

Camera: orthographic, he faces right, seen from his right side turned AZIM degrees toward the camera and ELEV degrees
from above. 1 Blender unit = 1 game pixel; the render is SCALE x 192 by SCALE x 160 and the ground point (world
origin) lands on game pixel (96, GROUND_ROW). Shading: no lights; each material's colour is picked by the angle
between its surface and one fixed light direction (2 to 3 flat bands of palette colours, constant steps), so there is
no anti-aliasing, no shadow noise and the colours are exact. A second pass writes depth (near = bright) for the
inner outlines pixelize.py draws.
Writes <out>/<anim>_<gear>_<i>.png, <anim>_<gear>_<i>_z.png and <anim>_<gear>.json (drawing timing).
"""
import bpy, json, math, pathlib, sys, argparse
from mathutils import Vector

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
import apply

CELL, SCALE = (192, 160), 4
GROUND_ROW = 142            # world z = 0 lands on the top edge of row 142, so planted soles plus outline end on row 143 (as tools/art/frames.py)
AZIM, ELEV = 32.0, 5.0      # degrees: turn toward the camera, look down (more ELEV drops near feet below the ground row)
LIGHT = Vector((0.35, -0.75, 0.9)).normalized()       # from the front, the camera side and above
BANDS = (-0.1, 0.42)        # light . normal thresholds between the dark, mid and light colour
DEPTH_SPAN = 64.0           # depth pass covers +-64 units around the ground point


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def toon(m):
    """Rebuild a material as palette bands: Geometry normal . LIGHT -> constant colour ramp -> emission."""
    bands = json.loads(m["bands"])
    cuts = json.loads(m["cuts"]) if "cuts" in m else BANDS
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; dot.inputs[1].default_value = LIGHT
    fac = nt.nodes.new("ShaderNodeMath"); fac.operation = "MULTIPLY_ADD"; fac.inputs[1].default_value = 0.5; fac.inputs[2].default_value = 0.5
    ramp = nt.nodes.new("ShaderNodeValToRGB"); cr = ramp.color_ramp; cr.interpolation = "CONSTANT"
    stops = [0.0] + [(t + 1) / 2 for t in cuts[:len(bands) - 1]]
    while len(cr.elements) < len(bands):
        cr.elements.new(0.5)
    for e, pos, h in zip(cr.elements, stops, bands):
        e.position = pos; e.color = hex_rgb(h) + (1.0,)
    em = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(geo.outputs["Normal"], dot.inputs[0]); nt.links.new(dot.outputs["Value"], fac.inputs[0])
    nt.links.new(fac.outputs[0], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])


def depth_material(dist):
    m = bpy.data.materials.get("_depth") or bpy.data.materials.new("_depth")
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    cam = nt.nodes.new("ShaderNodeCameraData")
    mr = nt.nodes.new("ShaderNodeMapRange"); mr.clamp = True
    mr.inputs["From Min"].default_value = dist - DEPTH_SPAN; mr.inputs["From Max"].default_value = dist + DEPTH_SPAN
    mr.inputs["To Min"].default_value = 1.0; mr.inputs["To Max"].default_value = 0.0
    em = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(cam.outputs["View Z Depth"], mr.inputs["Value"]); nt.links.new(mr.outputs["Result"], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


def camera(dist=300.0):
    sc = bpy.context.scene
    cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    a, e = math.radians(AZIM), math.radians(ELEV)
    to_cam = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    q = (-to_cam).to_track_quat("-Z", "Y")
    up = q @ Vector((0, 1, 0))
    centre = up * (GROUND_ROW - CELL[1] / 2)                # the origin sits this many game px below the image centre
    cam.location = centre + to_cam * dist
    cam.rotation_mode = "QUATERNION"; cam.rotation_quaternion = q
    cd = cam.data; cd.type = "ORTHO"; cd.ortho_scale = CELL[0]; cd.clip_start = 1; cd.clip_end = dist * 2; cd.sensor_fit = "HORIZONTAL"
    sc.camera = cam
    return dist


def settings():
    sc = bpy.context.scene; r = sc.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x, r.resolution_y, r.resolution_percentage = CELL[0] * SCALE, CELL[1] * SCALE, 100
    r.film_transparent = True; r.filter_size = 0.0; r.dither_intensity = 0.0
    r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"; r.image_settings.color_depth = "8"
    sc.eevee.taa_render_samples = 1
    sc.view_settings.view_transform = "Raw"; sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.0; sc.view_settings.gamma = 1.0
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")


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
        if "bands" in m:
            toon(m)
    settings(); dist = camera()
    anim, timing = apply.build_action(rig, a.anim)
    name = anim.get("name", pathlib.Path(a.anim).stem)
    todo = [t for t in timing if a.only is None or t[0] in a.only]
    sc, vl = bpy.context.scene, bpy.context.view_layer
    for override, suffix in ((None, ""), (depth_material(dist), "_z")):
        vl.material_override = override
        for i, at, hold in todo:
            sc.frame_set(at)
            sc.render.filepath = str(out / f"{name}_{a.gear}_{i}{suffix}.png")
            bpy.ops.render.render(write_still=True)
    vl.material_override = None
    meta = {"anim": name, "gear": a.gear, "len": anim["len"], "loop": anim.get("loop", False), "scale": SCALE,
            "cell": list(CELL), "ground_row": GROUND_ROW, "depth_span": DEPTH_SPAN, "active": anim.get("active", []),
            "charge": anim.get("charge"),
            "drawings": [{"i": i, "at": at, "hold": hold, "file": f"{name}_{a.gear}_{i}.png"} for i, at, hold in timing]}
    (out / f"{name}_{a.gear}.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print(f"RENDER OK {name} gear {a.gear}: {len(todo)} drawings -> {out}")


if __name__ == "__main__":      # check_attack.py imports camera() and settings()
    main()

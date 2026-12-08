"""Look at a GLB from Higgsfield: print its objects, bones, triangles, textures and size, and render four views.

    "$B" -b --factory-startup --python tools/art/model3d/inspect_glb.py -- model.glb out_prefix [--pose]

Writes out_prefix_views.png: front, his right side, back, three-quarter (Workbench, texture colours, orthographic).
--pose first bends every bone named like an upper arm down 35 degrees and a thigh forward 30, to show whether the
limbs are separate (a merged limb tears or drags the body with it).
"""
import math
import sys

import bpy
from mathutils import Euler, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, out = argv[0], argv[1]
pose = "--pose" in argv

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scene = bpy.context.scene

pts = []
for ob in scene.objects:
    print(f"{ob.type:9s} {ob.name}  parent={ob.parent.name if ob.parent else None}")
    if ob.type == "ARMATURE":
        print("  bones", len(ob.data.bones), ", ".join(b.name for b in ob.data.bones))
    if ob.type == "MESH":
        me = ob.data
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        print(f"  verts {len(me.vertices)} tris {tris} vertex groups {len(ob.vertex_groups)}",
              "mats", [m.name for m in me.materials if m], "modifiers", [m.type for m in ob.modifiers])
for img in bpy.data.images:
    print("image", img.name, tuple(img.size))
for act in bpy.data.actions:
    print("action", act.name, tuple(act.frame_range))

if pose:
    for arm in [o for o in scene.objects if o.type == "ARMATURE"]:
        for pb in arm.pose.bones:
            n = pb.name.lower()
            pb.rotation_mode = "XYZ"
            if ("arm" in n and "fore" not in n and "lower" not in n) or "upperarm" in n:
                pb.rotation_euler = Euler((0, 0, math.radians(35 if "left" in n or n.endswith(".l") or n.endswith("_l") else -35)))
            elif "upleg" in n or "thigh" in n:
                pb.rotation_euler = Euler((math.radians(-30), 0, 0))
    bpy.context.view_layer.update()

dg = bpy.context.evaluated_depsgraph_get()
for ob in scene.objects:
    if ob.type == "MESH":
        me = ob.evaluated_get(dg).to_mesh()
        pts += [ob.matrix_world @ v.co for v in me.vertices]
lo = Vector([min(p[i] for p in pts) for i in range(3)])
hi = Vector([max(p[i] for p in pts) for i in range(3)])
print("bbox min", tuple(round(c, 3) for c in lo), "max", tuple(round(c, 3) for c in hi), "size", tuple(round(c, 3) for c in hi - lo))

scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.render.resolution_x, scene.render.resolution_y = 400, 600
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("w") if not scene.world else scene.world
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = "ORTHO"
size = hi - lo
cam.data.ortho_scale = max(size.z, size.x, size.y) * 1.1
mid = (lo + hi) / 2
files = []
# glTF +Z (the model's front) imports as Blender -Y
for name, az in (("front", 0), ("right", -90), ("back", 180), ("threequarter", -45)):
    a = math.radians(az)
    d = 10 * max(size)
    cam.location = mid + Vector((d * math.sin(a), -d * math.cos(a), 0))
    cam.rotation_euler = Euler((math.radians(90), 0, a))
    f = f"{out}_{name}.png"
    scene.render.filepath = f
    bpy.ops.render.render(write_still=True)
    files.append(f)
print("FILES", " ".join(files))

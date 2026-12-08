"""Render a still of one GLB: front view and his right side, side by side, each 512 x 512, to a PNG.

    "$B" -b --factory-startup --python tools/art/model3d/still.py -- model.glb out.png

Orthographic cameras share one scale fitted to the model's posed bounding box, so the two views compare.
Flat, even light: Workbench studio light, texture colours, no shadows, light grey background.
Front is glTF +Z (Blender -Y), as Meshy and SAM 3 export; the side view looks at his right side (-X).
"""
import math
import os
import shutil
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
SIZE = 512

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scene = bpy.context.scene
for ob in list(scene.objects):
    if ob.name.startswith("Icosphere"):  # Meshy adds a stray unit sphere at the origin
        bpy.data.objects.remove(ob)

dg = bpy.context.evaluated_depsgraph_get()
pts = []
for ob in scene.objects:
    if ob.type == "MESH":
        me = ob.evaluated_get(dg).to_mesh()
        pts += [ob.matrix_world @ v.co for v in me.vertices]
assert pts, f"no mesh in {src}"
lo = Vector([min(p[i] for p in pts) for i in range(3)])
hi = Vector([max(p[i] for p in pts) for i in range(3)])
mid, ext = (lo + hi) / 2, max(hi - lo)

scene.render.engine = "BLENDER_WORKBENCH"
shading = scene.display.shading
shading.light, shading.color_type = "STUDIO", "TEXTURE"
shading.show_shadows = shading.show_cavity = False
scene.world = bpy.data.worlds.new("bg")
scene.world.color = (0.8, 0.8, 0.8)
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = scene.render.resolution_y = SIZE
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type, cam.data.ortho_scale = "ORTHO", ext * 1.1
cam.data.clip_end = ext * 10 + 10

views = []
tmp = tempfile.mkdtemp()
for name, offset, rot_z in (("front", Vector((0, -1, 0)), 0.0), ("side", Vector((-1, 0, 0)), -math.pi / 2)):
    cam.location = mid + offset * (ext * 3 + 1)
    cam.rotation_euler = (math.pi / 2, 0, rot_z)
    scene.render.filepath = os.path.join(tmp, name + ".png")
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(scene.render.filepath)
    px = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    views.append(px.reshape(SIZE, SIZE, 4))

shutil.rmtree(tmp, ignore_errors=True)
both = np.concatenate(views, axis=1)
res = bpy.data.images.new("still", SIZE * 2, SIZE)
res.pixels.foreach_set(both.ravel())
res.filepath_raw, res.file_format = os.path.abspath(out), "PNG"
res.save()
assert os.path.getsize(out) > 0
print(f"still {out}: {SIZE * 2} x {SIZE}, model size {tuple(round(c, 3) for c in hi - lo)}")

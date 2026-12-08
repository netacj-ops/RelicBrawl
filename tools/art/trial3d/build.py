"""Build the Gladiator for the route-D trial: a human armature, a body of plain shapes on its bones, two gear sets.

  blender -b --factory-startup --python tools/art/trial3d/build.py -- [out.blend]

Units: 1 Blender unit = 1 game pixel. He faces +X, up is +Z, his right side is -Y (the camera side).
Rest pose: standing straight, arms hanging, every bone in the XZ plane with its local X axis = world -Y, so a
positive rotation about a bone's local X is counter-clockwise as the camera sees it (see README.md).
Every mesh is rigid and parented to one bone. Gear objects carry obj["gear"] = "A" or "B"; render.py shows one set.
Materials carry only m["bands"] (palette colours, dark to light); render.py turns them into toon shaders.
"""
import bpy, bmesh, json, math, pathlib, sys
from mathutils import Vector, Matrix

HERE = pathlib.Path(__file__).resolve().parent
OUT = pathlib.Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv[1:] and len(sys.argv) > sys.argv.index("--") + 1 else HERE / "gladiator.blend"

# colours, dark -> light; all but the "extra" greys come from the Gladiator's reference palette (pixelize.py adds the extras)
# optional third item: the two light.normal cuts between the bands (default render.BANDS); a high second cut keeps the
# light band to a small highlight, so bronze reads as its mid colour and never as the light skin it shares a tone with
MATS = {
    "skin":      ["#8f593d", "#a36248", "#da9e75", (0.0, 0.42)],
    "bronze":    ["#643b27", "#a26b39", "#d9a36f", (0.0, 0.88)],
    "quilt":     ["#5f4b38", "#96805d", "#c1b699", (0.0, 0.55)],
    "cloth":     ["#5f4b38", "#96805d", "#c1b699", (0.15, 0.75)],
    "crest2":    ["#5f4b38", "#8b6c42", "#c3aa7b"],
    "leather":   ["#422721", "#70442b", "#906536", (0.05, 0.75)],
    "dleather":  ["#29161a", "#492620", "#643b27"],
    "maroon":    ["#29161a", "#43211e", "#643b27", (0.1, 0.8)],
    "steel":     ["#5a5d63", "#8a8d92", "#c9cac9"],
    "iron":      ["#3a3d44", "#5a5d63", "#8a8d92"],
    "wood":      ["#492620", "#8b6c42", "#c3aa7b"],
    "wood2":     ["#422721", "#70442b", "#906536"],
    "grille":    ["#29161a", "#43211e", "#43211e"],
    "hair":      ["#29161a", "#422721", "#5f4b38"],
    "eye":       ["#170d19", "#170d19", "#170d19"],
}

# bones: name -> (head, tail, parent). Arms at y = -+13, legs at y = -+5 (R = -Y = camera side)
BONES = {
    "root": ((0, 0, 0), (0, 0, 5), None),
    "hips": ((0, 0, 33), (0, 0, 39), "root"),
    "spine": ((0, 0, 39), (0, 0, 47), "hips"),
    "chest": ((0, 0, 47), (0, 0, 56), "spine"),
    "neck": ((0.5, 0, 56), (1, 0, 60), "chest"),
    "head": ((1, 0, 60), (1, 0, 72), "neck"),
}
for s, k in (("R", -1), ("L", 1)):
    ya, yl = 13 * k, 5 * k
    BONES.update({
        f"upperarm.{s}": ((0, ya, 53), (0, ya, 40.5), "chest"),
        f"forearm.{s}": ((0, ya, 40.5), (0, ya, 29), f"upperarm.{s}"),
        f"hand.{s}": ((0, ya, 29), (0, ya, 24), f"forearm.{s}"),
        f"thigh.{s}": ((0, yl, 32), (0, yl, 17.5), "hips"),
        f"shin.{s}": ((0, yl, 17.5), (0, yl, 4), f"thigh.{s}"),
        f"foot.{s}": ((0, yl, 4), (7, yl, 1.2), f"shin.{s}"),
        f"toe.{s}": ((7, yl, 1.2), (10.8, yl, 1.2), f"foot.{s}"),
    })
FIST_Z = 26.3
BONES["weapon"] = ((0, -13, FIST_Z), (10, -13, FIST_Z), "hand.R")     # along the blade; blade width along +Z at rest
BONES["offhand"] = ((0, 13, FIST_Z), (0, 13, FIST_Z - 4), "hand.L")   # along the hand; the shield faces this way

V = Vector
S = 1.00   # whole-figure scale: every coordinate below is written for an 84-unit man (85.5 after LEGS); ~90 px with the crest
LEGS = ((4.0, 4.0), (17.5, 18.3), (32.0, 33.5))   # vertical remap (written z, built z): longer shins and thighs, all above +3


def warp(v):
    """Written rest coordinates -> built ones: the leg stretch, then the uniform scale. Applied to bones and meshes alike."""
    x, y, z = v
    (z0, w0), (z1, w1), (z2, w2) = LEGS
    if z > z2:
        z += w2 - z2
    elif z > z1:
        z = w1 + (z - z1) * (w2 - w1) / (z2 - z1)
    elif z > z0:
        z = w0 + (z - z0) * (w1 - w0) / (z1 - z0)
    return V((x, y, z)) * S
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


# ---------------------------------------------------------------- mesh helpers (all coordinates are world, rest pose)
def se(c, s, p):
    """Superellipse point: p = 2 is an ellipse, bigger is boxier."""
    f = lambda t: math.copysign(abs(t) ** (2.0 / p), t)
    return f(c), f(s)


def loft(centers, ru, rv, p=2.0, cap=(1.0, 1.0), segs=12, side=Y):
    """A tube through section centres; ru = half size along `side`, rv = the other half size. Rounded caps
    (cap = length as a share of the end radius; 0 = flat)."""
    n = len(centers)
    tang = [(centers[min(i + 1, n - 1)] - centers[max(i - 1, 0)]).normalized() for i in range(n)]
    secs = list(zip(centers, tang, ru, rv))

    def ring(c, t, a, b, sc=1.0):
        u = (side - t * side.dot(t)).normalized(); v = t.cross(u)
        return [c + u * (a * sc * se(math.cos(2 * math.pi * k / segs), math.sin(2 * math.pi * k / segs), p)[0])
                  + v * (b * sc * se(math.cos(2 * math.pi * k / segs), math.sin(2 * math.pi * k / segs), p)[1]) for k in range(segs)]

    rings, poles = [], [None, None]
    for end, sgn in ((0, -1), (1, 1)):
        c, t, a, b = secs[0] if end == 0 else secs[-1]
        L = cap[end] * min(a, b)
        extra = [ring(c + t * sgn * L * f, t, a, b, math.sqrt(1 - f * f)) for f in (0.5, 0.8, 0.95)] if L > 0 else []
        poles[end] = (c + t * sgn * L, extra)
    rings = poles[0][1][::-1] + [ring(*s) for s in secs] + poles[1][1]
    verts = [v for r in rings for v in r] + [poles[0][0], poles[1][0]]
    faces = []
    for i in range(len(rings) - 1):
        for k in range(segs):
            a, b = i * segs + k, i * segs + (k + 1) % segs
            faces.append((a, b, b + segs, a + segs))
    p0, p1, last = len(verts) - 2, len(verts) - 1, (len(rings) - 1) * segs
    faces += [(p0, (k + 1) % segs, k) for k in range(segs)] + [(p1, last + k, last + (k + 1) % segs) for k in range(segs)]
    return verts, faces


def limb(a, b, secs, fwd=X, **kw):
    """Loft from joint a to joint b. secs = [(t, half width, half depth, offset along fwd)]."""
    a, b = V(a), V(b)
    cs = [a.lerp(b, t) + fwd * o for t, _, _, o in secs]
    return loft(cs, [s[1] for s in secs], [s[2] for s in secs], **kw)


def ellipsoid(c, r, segs=14, rings=9):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    verts = [V((v.co.x * r[0] + c[0], v.co.y * r[1] + c[1], v.co.z * r[2] + c[2])) for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free()
    return verts, faces


def prism(pts, origin, ax, ay, thick):
    """A flat plate: 2D outline pts (along ax, ay) extruded `thick` along ax x ay, centred."""
    n = ax.cross(ay).normalized() * thick / 2
    front = [V(origin) + ax * x + ay * y + n for x, y in pts]
    back = [V(origin) + ax * x + ay * y - n for x, y in pts]
    k = len(pts)
    faces = [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
    return front + back, faces


def box(c, half, rot=None):
    pts = [V((sx * half[0], sy * half[1], sz * half[2])) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    if rot:
        pts = [rot @ p for p in pts]
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return [V(c) + p for p in pts], faces


def ring_band(c, ru, rv, z0, z1, segs=16, p=2.2):
    """An open band (belt, strap) around the vertical axis through c, from height z0 to z1."""
    verts, faces = [], []
    for z in (z0, z1):
        for k in range(segs):
            a, b = se(math.cos(2 * math.pi * k / segs), math.sin(2 * math.pi * k / segs), p)
            verts.append(V((c[0] + rv * a, c[1] + ru * b, z)))
    for k in range(segs):
        faces.append((k, (k + 1) % segs, segs + (k + 1) % segs, segs + k))
    return verts, faces


def hoop(c, rx, ry, tilt, r=0.8, segs=20):
    """A strap: a tube on a tilted ellipse around the vertical axis (z rises tan(tilt) per unit of +y)."""
    pts = [V((c[0] + rx * math.cos(2 * math.pi * k / segs), c[1] + ry * math.sin(2 * math.pi * k / segs),
              c[2] + math.tan(tilt) * ry * math.sin(2 * math.pi * k / segs))) for k in range(segs)]
    verts, faces, m = [], [], 6
    for i, q in enumerate(pts):
        t = (pts[(i + 1) % segs] - pts[i - 1]).normalized(); u = (q - V(c)); u.z = 0; u = (u - t * u.dot(t)).normalized(); v = t.cross(u)
        verts += [q + u * r * math.cos(2 * math.pi * j / m) + v * r * 0.6 * math.sin(2 * math.pi * j / m) for j in range(m)]
    for i in range(segs):
        for j in range(m):
            a, b = i * m + j, i * m + (j + 1) % m
            faces.append((a, b, ((i + 1) % segs) * m + (j + 1) % m, ((i + 1) % segs) * m + j))
    return verts, faces


def merge(*parts):
    verts, faces = [], []
    for vs, fs in parts:
        o = len(verts); verts += list(vs); faces += [tuple(i + o for i in f) for f in fs]
    return verts, faces


# ---------------------------------------------------------------- scene
def new_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)
    mats = {}
    for name, bands in MATS.items():
        m = bpy.data.materials.new(name); mats[name] = m
        m["bands"] = json.dumps([b for b in bands if isinstance(b, str)])
        if not isinstance(bands[-1], str):
            m["cuts"] = json.dumps(bands[-1])
    return mats


def armature():
    data = bpy.data.armatures.new("rig"); arm = bpy.data.objects.new("rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (h, t, parent) in BONES.items():
        eb = data.edit_bones.new(name); eb.head, eb.tail = warp(h), warp(t)
        d = (V(t) - V(h)).normalized()
        eb.align_roll((-Y).cross(d))                          # local Z = (-Y) x d, so local X = -Y for every bone
        if parent:
            eb.parent = data.edit_bones[parent]; eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in data.bones:                                      # check the axis convention the README promises
        assert (b.matrix_local.to_3x3() @ X - (-Y)).length < 1e-4, b.name
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
    return arm


def add(arm, mats, name, geo, mat, bone, smooth=True, gear=None, face_mats=None):
    verts, faces = geo
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(warp(v)) for v in verts], [], faces); me.validate()
    for m in ([mat] if isinstance(mat, str) else mat):
        me.materials.append(mats[m])
    if face_mats:
        me.polygons.foreach_set("material_index", face_mats)
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    b = arm.data.bones[bone]
    ob.parent, ob.parent_type, ob.parent_bone = arm, "BONE", bone
    ob.matrix_parent_inverse = (arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
    if gear:
        ob["gear"] = gear
    return ob


# ---------------------------------------------------------------- the body
def body(arm, mats):
    A = lambda *a, **k: add(arm, mats, *a, **k)
    # pelvis in the loincloth wrap, belly, chest
    A("pelvis", loft([V((0.3, 0, z)) for z in (28.5, 31, 35, 39)], [6.4, 8.0, 8.4, 8.6], [4.8, 5.8, 6.0, 6.0], p=2.4, cap=(0.6, 0)), "cloth", "hips")
    A("belly", loft([V((0.6, 0, 38)), V((0.9, 0, 43)), V((0.9, 0, 48.5))], [8.6, 9.0, 10.6], [6.0, 6.3, 6.7], p=2.4, cap=(0, 0)), "skin", "spine")
    A("chest", loft([V((0.9, 0, 47)), V((1.4, 0, 50.5)), V((1.1, 0, 53.5)), V((0.3, 0, 56))], [10.6, 12.0, 12.6, 10.0],
                    [6.7, 7.4, 7.0, 5.4], p=2.5, cap=(0, 0.45)), "skin", "chest")
    for k in (-1, 1):                                          # pectorals and the shoulder tops (trapezius)
        A(f"pec{k}", ellipsoid((5.0, k * 5.0, 51.2), (2.8, 4.6, 3.4)), "skin", "chest")
        A(f"trap{k}", ellipsoid((-0.5, k * 6.5, 55.5), (3.6, 5.0, 2.6)), "skin", "chest")
    A("abs", ellipsoid((5.6, 0, 43.5), (2.0, 5.0, 4.6)), "skin", "spine")
    A("strap", hoop((0.9, 0, 49.5), 7.9, 12.9, math.radians(32), r=0.9), "leather", "chest")
    A("belt", ring_band((0.6, 0), 9.8, 7.0, 35.6, 40.8), "leather", "hips")
    A("belt_in", ring_band((0.6, 0), 9.6, 6.8, 35.6, 40.8), "leather", "hips")    # inner wall so the band never looks hollow
    for i, a in enumerate((-64, -32, 0, 32, 64)):
        a = math.radians(a)
        A(f"stud{i}", ellipsoid((0.6 + 7.2 * math.cos(a), 10.0 * math.sin(a), 38.2), (1.1, 1.1, 1.3), 8, 6), "steel", "hips")
    A("flap", prism([(-5.0, 0), (5.0, 0), (4.0, -15.5), (0, -17.0), (-4.0, -15.5)], (6.9, 0, 36.5), Y, Z, 1.2), "cloth", "hips", smooth=False)
    A("flap_back", prism([(-5.0, 0), (5.0, 0), (4.0, -13), (-4.0, -13)], (-5.8, 0, 36.5), Y, Z, 1.2), "cloth", "hips", smooth=False)
    A("neck", limb((0.5, 0, 54.5), (1.2, 0, 61), [(0, 4.0, 3.6, 0), (1, 3.4, 3.2, 0)], cap=(0, 0)), "skin", "neck")
    # head: skull, jaw (short beard), nose, eyes
    A("skull", ellipsoid((1.4, 0, 64.8), (5.4, 4.9, 6.3)), "skin", "head")
    A("jaw", ellipsoid((3.2, 0, 61.2), (3.6, 4.0, 2.6)), "hair", "head")
    A("nose", prism([(0, 0), (1.6, -2.6), (0, -2.8)], (6.4, 0, 66.0), X, Z, 1.6), "skin", "head", smooth=False)
    for k in (-1, 1):
        A(f"eye{k}", box((6.1, k * 2.1, 65.9), (0.6, 0.7, 0.6)), "eye", "head", smooth=False)
        A(f"brow{k}", box((6.0, k * 2.2, 67.2), (0.8, 1.4, 0.5)), "hair", "head", smooth=False)

    for s, k in (("R", -1), ("L", 1)):
        ya, yl = 13 * k, 5 * k
        b = lambda n: BONES[f"{n}.{s}"]
        # arms. The sword arm (R) wears the quilted manica: ridged, bulkier, cloth.
        if s == "R":
            n = 9
            A("manica_up", limb(b("upperarm")[0], b("upperarm")[1],
                                [(i / n, (5.0 - 1.1 * i / n) + (0.55 if i % 2 else 0), (5.1 - 1.1 * i / n) + (0.55 if i % 2 else 0), 0.3) for i in range(n + 1)],
                                cap=(0.8, 0.9)), "quilt", f"upperarm.{s}")
            A("manica_sh", ellipsoid((0, ya - 0.5, 52.3), (5.6, 5.4, 4.6)), "quilt", f"upperarm.{s}")
            A("manica_lo", limb(b("forearm")[0], b("forearm")[1],
                                [(i / 8, (4.4 - 1.3 * i / 8) + (0.5 if i % 2 else 0), (4.4 - 1.4 * i / 8) + (0.5 if i % 2 else 0), 0.3) for i in range(9)],
                                cap=(0.8, 0.5)), "quilt", f"forearm.{s}")
        else:
            A("deltoid.L", ellipsoid((0, ya, 52.0), (4.8, 4.6, 4.4)), "skin", f"upperarm.{s}")
            A("upperarm.L", limb(b("upperarm")[0], b("upperarm")[1], [(0, 4.2, 4.3, 0), (0.4, 4.0, 4.4, 0.6), (0.8, 3.3, 3.5, 0.2), (1, 3.1, 3.2, 0)],
                                 cap=(0.8, 0.9)), "skin", f"upperarm.{s}")
            A("forearm.L", limb(b("forearm")[0], b("forearm")[1], [(0, 3.3, 3.2, 0), (0.3, 3.7, 3.8, 0.4), (1, 2.6, 2.3, 0)],
                                cap=(0.8, 0.5)), "skin", f"forearm.{s}")
            A("bracer.L", limb(b("forearm")[0], b("forearm")[1], [(0.62, 3.6, 3.5, 0.2), (0.95, 3.0, 2.8, 0)], cap=(0, 0)), "leather", f"forearm.{s}")
        # a big fist: thumb-to-little-finger along X (the grip runs through it), knuckles toward the hand bone's end
        A(f"fist.{s}", limb((0, ya, 29.6), (0, ya, 23.0), [(0, 2.4, 2.6, 0), (0.35, 2.6, 3.2, 0.2), (1, 2.3, 3.0, 0)], p=3.0, cap=(0.4, 0.5)), "skin", f"hand.{s}")
        A(f"thumb.{s}", ellipsoid((2.6, ya - k * 1.6, 27.0), (1.3, 1.1, 1.8), 8, 6), "skin", f"hand.{s}")
        # legs: thigh with a real knee, calf bulging back, ankle
        A(f"thigh.{s}", limb(b("thigh")[0], b("thigh")[1], [(0, 5.6, 5.8, 0), (0.35, 5.5, 6.2, 0.7), (0.8, 4.1, 4.4, 0.4), (1, 3.5, 3.7, 0.3)],
                             cap=(0.6, 0.9)), "skin", f"thigh.{s}")
        A(f"knee.{s}", ellipsoid((0.9, yl, 17.4), (3.4, 3.2, 3.3)), "skin", f"shin.{s}")
        A(f"shin.{s}", limb(b("shin")[0], b("shin")[1], [(0, 3.5, 3.5, 0.4), (0.3, 4.0, 4.7, -1.1), (0.75, 2.8, 2.9, -0.2), (1, 2.4, 2.4, 0)],
                            cap=(0.5, 0.6)), "skin", f"shin.{s}")
        # foot: a wedge from heel to ball, then the toes on their own bone; sandal sole and straps
        A(f"foot.{s}", loft([V((-2.4, yl, 2.0)), V((0.2, yl, 2.7)), V((3.6, yl, 1.9)), V((7.0, yl, 1.3))],
                            [2.2, 2.4, 2.7, 2.8], [1.8, 2.5, 1.8, 1.2], p=2.6, side=Y, cap=(0.8, 0)), "skin", f"foot.{s}")
        A(f"toes.{s}", loft([V((7.0, yl, 1.3)), V((9.4, yl, 1.15)), V((10.6, yl, 1.0))], [2.8, 2.6, 2.2], [1.2, 1.0, 0.8], p=2.6, side=Y, cap=(0, 0.8)),
          "skin", f"toe.{s}")
        A(f"sole.{s}", box((2.2, yl, 0.4), (5.2, 3.0, 0.45)), "dleather", f"foot.{s}", smooth=False)
        A(f"sole_toe.{s}", box((9.2, yl, 0.4), (2.2, 3.0, 0.45)), "dleather", f"toe.{s}", smooth=False)
        A(f"strap_ankle.{s}", limb((0, yl, 6.4), (0, yl, 3.4), [(0, 2.8, 2.8, -0.1), (1, 2.9, 2.9, 0)], cap=(0, 0)), "leather", f"shin.{s}")
        A(f"strap_foot.{s}", loft([V((3.5, yl, 1.9)), V((5.2, yl, 1.6))], [3.0, 3.1], [2.1, 1.7], p=2.6, cap=(0, 0)), "leather", f"foot.{s}")
        if s == "L":                                           # greave on the lead (far) leg: bronze shell and knee cap
            A("greave", limb(b("shin")[0], b("shin")[1], [(0.12, 4.0, 4.0, 0.9), (0.35, 4.2, 4.5, 0.0), (0.8, 3.2, 3.3, 0.2), (0.88, 3.1, 3.2, 0.3)],
                             cap=(0, 0)), "bronze", f"shin.{s}")
            A("greave_knee", ellipsoid((1.7, yl, 17.0), (3.0, 3.6, 3.4)), "bronze", f"shin.{s}")
        else:                                                  # leather wraps on the back leg
            A("wrap.R", limb(b("shin")[0], b("shin")[1], [(0.45, 3.5, 3.8, -0.5), (0.75, 2.9, 3.0, -0.2)], cap=(0, 0)), "dleather", f"shin.{s}")


# ---------------------------------------------------------------- gear (follows the hand and head bones only)
def scutum(c, n, w_ax, h_ax, W=22.0, H=46.0, R=17.0, th=1.4, rim=1.4):
    """A tall curved shield. c = centre of the front face, n = outward normal. Returns geo and per-face material index
    (0 = face, 1 = rim/edges, 2 = back)."""
    half_a = (W / 2) / R
    cols = sorted(set([-half_a, half_a, -half_a + rim / R, half_a - rim / R] + [half_a * (i / 6.0 - 1) for i in range(13)]))
    rows = sorted(set([-H / 2, H / 2, -H / 2 + rim, H / 2 - rim] + [H * (i / 6.0 - 0.5) for i in range(7)]))
    def P(a, z, r):
        return V(c) + h_ax * z + w_ax * (r * math.sin(a)) + n * (r * math.cos(a) - R)
    verts, faces, fm = [], [], []
    nc, nr = len(cols), len(rows)
    for r in (R, R - th):
        for z in rows:
            for a in cols:
                verts.append(P(a, z, r))
    idx = lambda s, i, j: s * nr * nc + i * nc + j
    for i in range(nr - 1):
        for j in range(nc - 1):
            zc, ac = (rows[i] + rows[i + 1]) / 2, (cols[j] + cols[j + 1]) / 2
            on_rim = abs(zc) > H / 2 - rim or abs(ac) > half_a - rim / R
            faces.append((idx(0, i, j), idx(0, i, j + 1), idx(0, i + 1, j + 1), idx(0, i + 1, j))); fm.append(1 if on_rim else 0)
            faces.append((idx(1, i, j), idx(1, i + 1, j), idx(1, i + 1, j + 1), idx(1, i, j + 1))); fm.append(2)
    for i in range(nr - 1):                                      # side edges
        for j in (0, nc - 1):
            faces.append((idx(0, i, j), idx(0, i + 1, j), idx(1, i + 1, j), idx(1, i, j))); fm.append(1)
    for j in range(nc - 1):
        for i in (0, nr - 1):
            faces.append((idx(0, i, j), idx(1, i, j), idx(1, i, j + 1), idx(0, i, j + 1))); fm.append(1)
    return (verts, faces), fm


def round_shield(c, n, a1, a2, R=12.5, th=1.6, dome=1.6, sectors=8):
    """A round shield: painted sectors in two woods, iron rim; face material index 0/1 = woods, 2 = iron, 3 = back."""
    rings = [0, 3.2, 6.5, 9.5, R - 1.4, R]
    m = sectors * 4
    def P(r, k, back):
        ang = 2 * math.pi * k / m
        d = dome * (1 - (r / R) ** 2)
        return V(c) + a1 * (r * math.cos(ang)) + a2 * (r * math.sin(ang)) + n * (d - (th if back else 0))
    verts, faces, fm = [], [], []
    for back in (0, 1):
        for r in rings:
            for k in range(m):
                verts.append(P(r, k, back))
    nr = len(rings); idx = lambda b, i, k: b * nr * m + i * m + k % m
    for i in range(nr - 1):
        for k in range(m):
            faces.append((idx(0, i, k), idx(0, i + 1, k), idx(0, i + 1, k + 1), idx(0, i, k + 1)))
            fm.append(2 if i == nr - 2 else (k // 4) % 2)
            faces.append((idx(1, i, k), idx(1, i, k + 1), idx(1, i + 1, k + 1), idx(1, i + 1, k))); fm.append(3)
    for k in range(m):
        faces.append((idx(0, nr - 1, k), idx(1, nr - 1, k), idx(1, nr - 1, k + 1), idx(0, nr - 1, k + 1))); fm.append(2)
    return (verts, faces), fm


HELM, HELM_PIVOT = 1.14, V((1.2, 0, 58.0))   # helmets are drawn big (heroic read at 90 px): scaled about the chin


def grow(geo):
    return [HELM_PIVOT + (V(v) - HELM_PIVOT) * HELM for v in geo[0]], geo[1]


def gear(arm, mats):
    G = lambda name, geo, mat, bone, g, **k: add(arm, mats, name, grow(geo) if bone == "head" else geo, mat, bone, gear=g, **k)
    w0 = V(BONES["weapon"][0]); hand_l = V(BONES["offhand"][0])

    # ---- GEAR A: murmillo helmet (brim, crest, grille), gladius, scutum
    G("A_dome", ellipsoid((1.2, 0, 66.2), (7.0, 6.6, 8.6)), "bronze", "head", "A")
    G("A_brim", limb((1.6, 0, 63.4), (1.2, 0, 65.0), [(0, 10.0, 13.0, 0.4), (1, 10.4, 13.4, 0.4)], p=2.2, segs=20, cap=(0, 0.25)), "bronze", "head", "A")
    G("A_face", loft([V((1.0, 0, 55.4)), V((0.6, 0, 58.0)), V((0.4, 0, 62.0)), V((0.4, 0, 64.0))], [4.8, 5.8, 6.4, 6.6], [5.0, 6.0, 6.6, 6.8],
                     p=2.3, segs=16, cap=(0, 0)), "bronze", "head", "A")
    # the face grille: a dark curved visor across the front of the face, crossed by bronze bars ~1 px wide
    fc, fr = V((1.6, 0, 0)), 6.9
    G("A_grille", loft([fc + V((0, 0, z)) for z in (56.0, 60.0, 63.8)], [4.4, 5.8, 6.4], [fr - 1.4, fr - 0.3, fr], p=2.3, segs=20, cap=(0, 0)),
      "grille", "head", "A")
    for i, a in enumerate(range(-54, 55, 18)):                 # vertical bars, leaning in toward the chin like the visor
        a = math.radians(a)
        top, bot = fc + V(((fr + 0.2) * math.cos(a), 6.5 * math.sin(a), 63.6)), fc + V(((fr - 1.1) * math.cos(a), 4.6 * math.sin(a), 56.4))
        G(f"A_bar_v{i}", limb(top, bot, [(0, 0.5, 0.5, 0), (1, 0.5, 0.5, 0)], segs=6, cap=(0, 0)), "bronze", "head", "A", smooth=False)
    for i, (z, ry, rx) in enumerate(((58.3, 5.3, fr - 0.6), (61.0, 6.1, fr - 0.1))):
        G(f"A_bar_h{i}", limb(fc + V((0, 0, z)), fc + V((0, 0, z + 0.8)), [(0, ry + 0.4, rx + 0.5, 0), (1, ry + 0.4, rx + 0.5, 0)], segs=20, cap=(0, 0)),
          "bronze", "head", "A")
    G("A_crest_base", box((-0.4, 0, 74.4), (6.0, 1.0, 1.0), Matrix.Rotation(math.radians(8), 3, "Y")), "bronze", "head", "A", smooth=False)
    cc = V((-1.5, 0, 68.5))                                     # feather fan: slats alternating two shades, shorter at the back
    rr = lambda a: 17.5 - max(0.0, a - 110) / 60 * 5.0
    angs = list(range(60, 173, 14))
    for i in range(len(angs) - 1):
        a0, a1 = angs[i], angs[i + 1]
        P = lambda a, r: (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)))
        pts = [P(a0, 4.0), P(a0, rr(a0)), P((a0 + a1) / 2, rr((a0 + a1) / 2) * 1.03), P(a1, rr(a1)), P(a1, 4.0)]
        G(f"A_crest{i}", prism(pts, cc, X, Z, 3.0 - 0.6 * abs(i - 4) / 4), "quilt" if i % 2 else "crest2", "head", "A", smooth=False)
    # gladius: blade along the weapon bone (+X at rest), its flat facing the camera (width along Z)
    G("A_grip", limb(w0 + V((-3.2, 0, 0)), w0 + V((3.0, 0, 0)), [(0, 0.9, 0.9, 0), (1, 0.9, 0.9, 0)], cap=(0, 0)), "wood2", "weapon", "A")
    G("A_pommel", ellipsoid(w0 + V((-3.8, 0, 0)), (1.2, 1.4, 1.6), 10, 6), "bronze", "weapon", "A")
    G("A_guard", ellipsoid(w0 + V((3.4, 0, 0)), (1.0, 2.0, 3.4), 10, 6), "bronze", "weapon", "A")
    G("A_blade", prism([(4.0, 2.2), (17.0, 2.3), (22.5, 1.9), (27.0, 0), (22.5, -1.9), (17.0, -2.3), (4.0, -2.2)], w0, X, Z, 1.0), "steel", "weapon", "A", smooth=False)
    G("A_fuller", prism([(5.0, 0.45), (21.0, 0.3), (21.0, -0.3), (5.0, -0.45)], w0 + V((0, -0.3, 0)), X, Z, 0.5), "iron", "weapon", "A", smooth=False)
    # scutum: centre 5.5 past the fist along the hand (-Z at rest), long side along the thumb (+X), width along Y
    o = hand_l + V((0, 0, -5.5))
    geo, fm = scutum(o, -Z, Y, X)
    G("A_scutum", geo, ["maroon", "bronze", "dleather"], "offhand", "A", face_mats=fm)
    G("A_boss", ellipsoid(o + V((0, 0, -0.2)), (3.4, 3.4, 2.4), 12, 8), "bronze", "offhand", "A")

    # ---- GEAR B: open conical helm with nasal and cheek guards, bearded axe, round shield
    G("B_cone", limb((1.3, 0, 63.6), (0.8, 0, 75.5), [(0, 6.4, 6.9, 0), (0.35, 6.0, 6.5, 0), (0.75, 3.4, 3.7, 0), (1, 0.6, 0.6, 0)], segs=16, cap=(0, 0)),
      "iron", "head", "B")
    G("B_band", limb((1.3, 0, 63.0), (1.3, 0, 65.4), [(0, 6.8, 7.3, 0), (1, 6.8, 7.3, 0)], segs=16, cap=(0, 0)), "bronze", "head", "B")
    G("B_ridge", prism([(-7.2, 0), (-3.0, 7.0), (3.0, 7.0), (7.2, 0)], (1.2, 0, 64.4), X, Z, 0.9), "bronze", "head", "B", smooth=False)
    G("B_nasal", prism([(-0.9, 0), (0.9, 0), (0.7, -6.4), (-0.7, -6.4)], (8.4, 0, 64.4), Y, Z, 0.9), "iron", "head", "B", smooth=False)
    for k in (-1, 1):
        G(f"B_cheek{k}", prism([(-1.0, 0), (5.0, 0), (5.4, -5.0), (3.0, -8.0), (-0.5, -6.0)], (1.6, k * 6.4, 63.6), X, Z, 0.9), "iron", "head", "B", smooth=False)
    G("B_aventail", limb((-3.6, 0, 63.4), (-3.2, 0, 57.0), [(0, 5.6, 3.6, 0), (1, 5.0, 3.0, -0.6)], p=2.0, cap=(0, 0.3)), "iron", "head", "B")
    # bearded axe: haft along the weapon bone, head below the haft end (toward the knuckles = -Z at rest)
    G("B_haft", limb(w0 + V((-4.5, 0, 0)), w0 + V((19.5, 0, 0)), [(0, 1.0, 1.0, 0), (1, 0.9, 0.9, 0)], cap=(0.6, 0.6)), "wood", "weapon", "B")
    G("B_knob", ellipsoid(w0 + V((-4.8, 0, 0)), (1.2, 1.4, 1.4), 8, 6), "iron", "weapon", "B")
    G("B_head", prism([(14.5, 2.0), (19.5, 2.0), (19.8, -1.5), (23.0, -7.0), (23.4, -11.5), (17.5, -10.5), (15.8, -3.5)], w0, X, Z, 1.2),
      "iron", "weapon", "B", smooth=False)
    G("B_edge", prism([(22.6, -6.6), (24.4, -7.0), (25.0, -12.0), (23.2, -11.8)], w0, X, Z, 1.6), "steel", "weapon", "B", smooth=False)
    G("B_socket", limb(w0 + V((14.8, 0, 0)), w0 + V((19.4, 0, 0)), [(0, 1.5, 1.6, 0), (1, 1.5, 1.6, 0)], cap=(0.3, 0.3)), "iron", "weapon", "B")
    o = hand_l + V((0, 0, -4.8))
    geo, fm = round_shield(o, -Z, X, Y)
    G("B_shield", geo, ["wood", "wood2", "iron", "dleather"], "offhand", "B", smooth=False, face_mats=fm)
    G("B_boss", ellipsoid(o + V((0, 0, -1.4)), (3.2, 3.2, 2.2), 12, 8), "iron", "offhand", "B")


def main():
    mats = new_scene()
    arm = armature()
    body(arm, mats)
    gear(arm, mats)
    bpy.context.preferences.filepaths.save_version = 0          # no gladiator.blend1 backups
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT))
    print(f"BUILD OK {OUT} objects={len(bpy.data.objects)} bones={len(arm.data.bones)}")


main()

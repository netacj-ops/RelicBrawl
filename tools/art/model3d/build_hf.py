"""Build the Higgsfield Gladiator on the trial skeleton: tools/art/model3d/gladiator_hf.blend.

  "$B" -b --factory-startup --python tools/art/model3d/build_hf.py -- [out.blend]

In: art/models/gladiator/body.glb (Meshy 7: one textured mesh skinned to a 24-bone skeleton in an A-pose) and the six
gear GLBs (SAM 3: textured, centred, longest side 1 unit, front toward glTF +Z = Blender -Y after import).
1. His own skeleton is posed from the A-pose into the trial rest pose (tools/art/trial3d/README.md "Bones": thighs,
   shins, upper arms, forearms and hands straight down, feet flat as modelled) and that pose becomes the mesh's rest
   shape (the Armature modifier applied).
2. The mesh is turned and scaled into the trial space: 1 unit = 1 px, facing +X, up +Z, his right side -Y, soles on
   z = 0, top of the head at HEIGHT, the ground point (origin) under his hip joints.
3. The trial armature (tools/art/trial3d/build.py BONES: same names, parents and rest directions, local X = -Y) is
   built with every joint moved onto his posed joint; his vertex groups are merged into its bones (MAP), the shin's
   share of his heel fades out toward the sole, and an Armature modifier binds the mesh to it. His texture stays (m["tex"]; render_hf.py turns it into light bands).
4. Each gear model goes where the trial's scripted piece is (measured from build.py's gear() at run time): sword and
   axe along the weapon bone over the same length, shields on the offhand bone as tall as the trial's with the face
   as far from the fist (shield A slimmer, SLIM), helmets on the head bone, sized to his head and then grown about
   his neck (HELM_MORE). Each carries obj["gear"] = "A" or "B".
render_hf.py reads rig["foot.R"] and rig["foot.L"] (his ankle height and sole points) for the leg IK.
"""
import bpy, bmesh, json, math, pathlib, sys
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
BUILD = ROOT / "tools/art/trial3d/build.py"
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CFG = {}                      # another fighter: --fighter <name> reads fighters/<name>.json over the Gladiator's numbers below
if "--fighter" in argv:
    CFG = json.loads((HERE / "fighters" / f"{argv[argv.index('--fighter') + 1]}.json").read_text(encoding="utf-8"))
    del argv[argv.index("--fighter"):argv.index("--fighter") + 2]
MODELS = ROOT / CFG.get("models", "art/models/gladiator")
OUT = pathlib.Path(argv[0]).resolve() if argv else HERE / f"{CFG.get('name', 'gladiator')}_hf.blend"   # git ignores *.blend

HEIGHT = CFG.get("height", 74.0)   # px from the soles to the top of his head (the trial's head bone ends at 73.5)
GEAR = {"helmet_A": ("A", "head"), "sword_A": ("A", "weapon"), "shield_A": ("A", "offhand"),
        "helmet_B": ("B", "head"), "axe_B": ("B", "weapon"), "shield_B": ("B", "offhand")}
RIM = {"helmet_A": 0.0, "helmet_B": -0.05}   # model height of the brim (A) and the band (B), read off a slice of each
HELM_GROW = 1.14              # as build.py HELM: helmets a size big, for a heroic read at 90 px
BROW = 0.42                   # a helmet's rim sits this share of his head's height below its top
# then each helmet grows this much more about his neck (the head bone's base): at x1.14 alone helmet A was 18 px wide
# and 21 tall (the trial's 28 and 36) and read as a cap, helmet B 12 wide and 18 tall (the trial's 19 and 23)
HELM_MORE = {"helmet_A": 1.5, "helmet_B": 1.3}
# shield -> (width px, share of the trial piece's height) instead of its own shape at the trial's height: the scutum
# model was 26.2 px wide there and hid his belt, chest and lead arm. 22 = the trial scutum's width (build.py scutum W,
# measured along its curve)
SLIM = {"shield_A": (22.0, 0.9)}
if CFG:                       # the same tables from the fighter's file (piece = the model file's name)
    GEAR = {k: (v["set"], v["bone"]) for k, v in CFG["gear"].items()}
    RIM = {k: v["rim"] for k, v in CFG["gear"].items() if v["bone"] == "head"}
    HELM_MORE = {k: v["more"] for k, v in CFG["gear"].items() if v["bone"] == "head"}
    SLIM = {k: tuple(v["slim"]) for k, v in CFG["gear"].items() if "slim" in v}
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))

# his vertex groups -> trial bones; the shoulder (clavicle) and the extra head bones go into their parents
MAP = {"Hips": "hips", "Spine02": "spine", "Spine01": "chest", "Spine": "chest", "LeftShoulder": "chest",
       "RightShoulder": "chest", "neck": "neck", "Head": "head", "head_end": "head", "headfront": "head"}
for _side, _s in (("Right", "R"), ("Left", "L")):     # his Right* side is the trial's .R: sword arm, back leg
    MAP.update({f"{_side}Arm": f"upperarm.{_s}", f"{_side}ForeArm": f"forearm.{_s}", f"{_side}Hand": f"hand.{_s}",
                f"{_side}UpLeg": f"thigh.{_s}", f"{_side}Leg": f"shin.{_s}", f"{_side}Foot": f"foot.{_s}",
                f"{_side}ToeBase": f"toe.{_s}"})


def trial_build():
    """build.py's definitions. Importing it would build and save the trial blend, so run it without its last line."""
    src = BUILD.read_text(encoding="utf-8").rstrip()
    assert src.endswith("\nmain()"), "tools/art/trial3d/build.py no longer ends with main()"
    ns = {"__name__": "trial_build", "__file__": str(BUILD)}
    exec(compile(src[:-len("main()")], str(BUILD), "exec"), ns)
    return ns


def box(pts):
    pts = list(pts)
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


def tree(ob):
    me = ob.data
    return BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])


def trial_gear(T):
    """The trial's scripted gear per (gear set, bone): its rest box relative to the bone's head and, for shields, how far
    the face is from the fist (along the hand, 30% of the way from the middle to the top edge)."""
    mats = T["new_scene"]()
    arm = T["armature"]()
    T["gear"](arm, mats)
    out = {}
    for key in {(o["gear"], o.parent_bone) for o in bpy.data.objects if "gear" in o}:
        obs = [o for o in bpy.data.objects if "gear" in o and (o["gear"], o.parent_bone) == key]
        h = arm.data.bones[key[1]].head_local
        lo, hi = box(v.co - h for o in obs for v in o.data.vertices)      # gear meshes hold world rest coordinates
        face = None
        if key[1] == "offhand":                                            # face points down (-Z) under the fist at rest
            p = h + Vector((0.3 * (hi.x - lo.x) / 2 + (lo.x + hi.x) / 2, (lo.y + hi.y) / 2, -60))
            face = min(tree(o).ray_cast(p, Z)[3] or 1e9 for o in obs)
            face = 60 - face
        out[key] = (lo, hi, face)
    T["new_scene"]()
    bpy.data.orphans_purge(do_recursive=True)
    return out


def import_glb(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / f"{name}.glb"))
    return [o for o in bpy.data.objects if o not in before]


# ---------------------------------------------------------------- his body
def turn(sk, name, q):
    """Turn one bone of his skeleton (and all below it) by the world rotation q about its head."""
    pb, W = sk.pose.bones[name], sk.matrix_world
    M = W @ pb.matrix
    h = M.translation.copy()
    pb.matrix = W.inverted() @ Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ M
    bpy.context.view_layer.update()


def carried(sk, name, p):
    """Where the rest-pose world point p is now, carried by bone `name`."""
    pb, W = sk.pose.bones[name], sk.matrix_world
    return W @ pb.matrix @ pb.bone.matrix_local.inverted() @ W.inverted() @ p


def dominant(ob):
    """Each vertex's strongest vertex group name."""
    names = {g.index: g.name for g in ob.vertex_groups}
    return [names[max(v.groups, key=lambda g: g.weight).group] if v.groups else None for v in ob.data.vertices]


def pose_rest(sk, ob, dom):
    """His A-pose -> the trial rest pose: thigh, shin, upper arm, forearm and hand straight down; feet keep their angle."""
    sk.animation_data_clear()                                     # the imported one-frame clip
    for pb in sk.pose.bones:
        pb.matrix_basis = Matrix()
    bpy.context.view_layer.update()
    W = sk.matrix_world
    J = lambda n: W @ sk.pose.bones[n].head
    rot = lambda n: (W @ sk.pose.bones[n].matrix).to_3x3().normalized().to_quaternion()
    for side in ("Right", "Left"):
        pts = [ob.matrix_world @ v.co for v, g in zip(ob.data.vertices, dom) if g == f"{side}Hand"]
        hand_mid, foot = sum(pts, Vector()) / len(pts), rot(f"{side}Foot")
        for bone, child in ((f"{side}UpLeg", f"{side}Leg"), (f"{side}Leg", f"{side}Foot"),
                            (f"{side}Arm", f"{side}ForeArm"), (f"{side}ForeArm", f"{side}Hand")):
            turn(sk, bone, (J(child) - J(bone)).rotation_difference(-Z))
        turn(sk, f"{side}Hand", (carried(sk, f"{side}Hand", hand_mid) - J(f"{side}Hand")).rotation_difference(-Z))
        turn(sk, f"{side}Foot", foot @ rot(f"{side}Foot").inverted())
    return {pb.name: J(pb.name) for pb in sk.pose.bones}


def body(T):
    obs = import_glb(CFG.get("body", "body"))                     # a fighter's file may name another model file
    sk = next(o for o in obs if o.type == "ARMATURE")
    ob = next(o for o in obs if o.type == "MESH" and o.parent is sk)
    for o in obs:                                                 # the stray unit Icosphere
        if o not in (sk, ob):
            bpy.data.objects.remove(o)
    assert set(g.name for g in ob.vertex_groups) <= set(MAP), set(g.name for g in ob.vertex_groups) - set(MAP)
    dom = dominant(ob)
    J = pose_rest(sk, ob, dom)

    # bake the pose into the mesh, then turn and scale it into the trial space
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    co = [ob.matrix_world @ v.co for v in ev.to_mesh().vertices]
    ev.to_mesh_clear()
    lo, hi = box(co)
    o = (J["LeftUpLeg"] + J["RightUpLeg"]) / 2
    o.z = lo.z
    M = Matrix.Scale(HEIGHT / (hi.z - lo.z), 4) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Translation(-o)
    me = ob.data
    me.vertices.foreach_set("co", [c for p in co for c in M @ p])
    ob.modifiers.clear()
    ob.parent = None
    ob.matrix_world = Matrix()
    for a in ("custom_normal", "sharp_edge", "sharp_face"):        # smooth shading from the new shape
        if a in me.attributes:
            me.attributes.remove(me.attributes[a])
    me.update()
    bpy.data.objects.remove(sk)
    ob.name = me.name = "body"
    J = {n: M @ p for n, p in J.items()}
    V = [v.co.copy() for v in me.vertices]

    # measurements on the posed mesh, in px
    hands, feet = {}, {}
    for side, s in (("Right", "R"), ("Left", "L")):
        w = J[f"{side}Hand"]
        pts = [p for p, g in zip(V, dom) if g == f"{side}Hand"]
        L = max((p - w).length for p in pts)
        palm = [p for p in pts if 0.3 * L < w.z - p.z < 0.55 * L]  # the palm, where a grip runs through the hand
        hands[s] = (L, sum(palm, Vector()) / len(palm))
        a = J[f"{side}Foot"]
        sole = [p for p, g in zip(V, dom) if g in (f"{side}Foot", f"{side}ToeBase")]
        feet[s] = [a.z, min(p.x for p in sole if p.z < 1.0) - a.x, J[f"{side}ToeBase"].x - a.x,
                   max(p.x for p in sole) - J[f"{side}ToeBase"].x]   # ankle height, heel x, ball x, toe length
    head = box(p for p, g in zip(V, dom) if g in ("Head", "head_end", "headfront"))
    return ob, J, hands, feet, head, dom


def rig(T, J, hands, feet):
    """The trial armature (build.py BONES: names, parents, rest directions) with its joints on his."""
    warp, BONES = T["warp"], T["BONES"]
    flat = lambda p: Vector((p.x, 0, p.z))
    place = {"root": (Vector(), 5.0), "hips": (flat(J["Hips"]), J["Spine02"].z - J["Hips"].z),
             "spine": (flat(J["Spine02"]), J["Spine01"].z - J["Spine02"].z),
             "chest": (flat(J["Spine01"]), J["neck"].z - J["Spine01"].z),
             "neck": (flat(J["neck"]), (J["Head"] - J["neck"]).length),
             "head": (flat(J["Head"]), HEIGHT - J["Head"].z)}
    for side, s in (("Right", "R"), ("Left", "L")):
        j = lambda n: J[f"{side}{n}"]
        place.update({f"upperarm.{s}": (j("Arm"), (j("ForeArm") - j("Arm")).length),
                      f"forearm.{s}": (j("ForeArm"), (j("Hand") - j("ForeArm")).length),
                      f"hand.{s}": (j("Hand"), hands[s][0]),
                      f"thigh.{s}": (j("UpLeg"), (j("Leg") - j("UpLeg")).length),
                      f"shin.{s}": (j("Leg"), (j("Foot") - j("Leg")).length),
                      f"foot.{s}": (j("Foot"), (j("ToeBase") - j("Foot")).length),
                      f"toe.{s}": (j("ToeBase"), feet[s][3])})
    place["weapon"] = (hands["R"][1], 10.0)                        # through the fist, as the trial's
    place["offhand"] = (hands["L"][1], 4.0)
    assert set(place) == set(BONES), set(BONES) ^ set(place)
    data = bpy.data.armatures.new("rig")
    arm = bpy.data.objects.new("rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (h, t, parent) in BONES.items():
        d = (warp(t) - warp(h)).normalized()                         # the trial's rest direction
        head, length = place[name]
        eb = data.edit_bones.new(name)
        eb.head, eb.tail = head, head + d * length
        eb.align_roll((-Y).cross(d))                                 # local X = -Y, as build.py
        if parent:
            eb.parent = data.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in data.bones:
        assert (b.matrix_local.to_3x3() @ X - (-Y)).length < 1e-4, b.name
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
    for s in "RL":                                                   # the leg IK needs the thigh, shin and foot in one line
        th, sh, ft = (data.bones[f"{n}.{s}"] for n in ("thigh", "shin", "foot"))
        assert (th.tail_local - sh.head_local).length < 1e-3 and (sh.tail_local - ft.head_local).length < 1e-3, s
        arm[f"foot.{s}"] = feet[s][:3]
    if CFG:                 # control bones: they move nothing; render_hf.py reads a pose's values for them.
        bpy.ops.object.mode_set(mode="EDIT")                         # "blade": the weapon laid flat to the picture;
        for name in ["blade"] + ["grip"] * ("grip" in CFG):          # "grip": the off hand on a two-handed weapon
            eb = data.edit_bones.new(name)
            eb.head, eb.tail, eb.parent = Vector((0, 0, 0)), Vector((0, 0, 2)), data.edit_bones["root"]
        bpy.ops.object.mode_set(mode="OBJECT")
        if "grip" in CFG:
            arm["grip"] = CFG["grip"]
    return arm


def bind(ob, arm):
    """Merge his vertex groups into the trial bones (MAP) and bind the mesh to the trial armature."""
    names = {g.index: g.name for g in ob.vertex_groups}
    acc = []
    for v in ob.data.vertices:
        w = {}
        for g in v.groups:
            w[MAP[names[g.group]]] = w.get(MAP[names[g.group]], 0.0) + g.weight
        acc.append(w)
    for s in "RL":      # his heel carries up to a third of the shin: fade that out toward the sole, so a planted sole
        top = arm.data.bones[f"foot.{s}"].head_local.z      # moves with the foot alone (as the trial's rigid foot)
        for v, w in zip(ob.data.vertices, acc):
            if w.get(f"foot.{s}") and f"shin.{s}" in w:
                w[f"shin.{s}"] *= min(max((v.co.z - 1.0) / (top - 1.0), 0.0), 1.0)
    ob.vertex_groups.clear()
    groups = {b: ob.vertex_groups.new(name=b) for b in sorted(set(MAP.values()))}
    for i, w in enumerate(acc):
        for b, x in w.items():
            if x > 0:
                groups[b].add([i], x, "REPLACE")
    ob.parent = arm
    ob.matrix_parent_inverse = Matrix()
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = arm


# ---------------------------------------------------------------- gear
def gear_object(piece):
    obs = import_glb(piece)
    ob = next(o for o in obs if o.type == "MESH")
    for o in obs:
        if o is not ob:
            bpy.data.objects.remove(o)
    ob.data.transform(ob.matrix_world)
    ob.parent = None
    ob.matrix_world = Matrix()
    ob.name = ob.data.name = piece
    return ob


def fit_weapon(ob, lo, hi, w0, up=False):
    """Lay a weapon (length along the model's Z, grip end down, flat toward -Y) along the weapon bone over the trial
    piece's length [lo.x, hi.x] from the fist w0: grip on the bone's line, flat toward the camera, an axe's head below
    the haft as in the trial. With `up`, the far end's bend goes above the bone's line instead (a katana held edge
    down: its tip curves up)."""
    P = [v.co for v in ob.data.vertices]
    zlo, zhi = min(p.z for p in P), max(p.z for p in P)
    grip = [p for p in P if p.z < zlo + 0.2 * (zhi - zlo)]
    ax = sum(grip, Vector()) / len(grip)
    top = [p.x - ax.x for p in P if p.z > zlo + 0.7 * (zhi - zlo)]
    flip = sum(top) / len(top) * (-1 if up else 1) < -0.02           # head toward -X: turn it to point down at rest
    R = Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(math.pi if flip else 0, 4, "Z")   # model Z -> +X
    s = (hi.x - lo.x) / (zhi - zlo)
    ob.data.transform(Matrix.Translation(w0 + Vector((lo.x, 0, 0))) @ Matrix.Scale(s, 4) @ R
                      @ Matrix.Translation(-Vector((ax.x, ax.y, zlo))))


def fit_shield(ob, lo, hi, face, fist, slim=None):
    """Lay a shield (height along the model's Z, face toward -Y) under the left fist like the trial's: top toward +X,
    face along the offhand bone (-Z at rest), as tall as the trial piece, its face as far from the fist. A round trial
    piece gets a round shield: the model's width is stretched to its height. With `slim` = (width, share) the shield
    is that wide and `share` times as tall (its thickness keeps the old scale)."""
    me = ob.data
    l, h = box(v.co for v in me.vertices)
    c = (l + h) / 2
    if abs((hi.y - lo.y) - (hi.x - lo.x)) < 1.0:
        me.transform(Matrix.Translation(c) @ Matrix.Diagonal(((h.z - l.z) / (h.x - l.x), 1, 1, 1)) @ Matrix.Translation(-c))
    p = Vector((c.x, l.y - 1, c.z + 0.3 * (h.z - l.z) / 2))
    fy = p.y + tree(ob).ray_cast(p, Y)[3]                              # the face, off the boss
    R = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # model (x, y, z) -> (z, x, y): face -Y -> -Z
    s = (hi.x - lo.x) / (h.z - l.z)
    sx, sz = (slim[0] / (h.x - l.x), slim[1] * s) if slim else (s, s)       # width, height (model x, z)
    at = fist + Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, -face))
    me.transform(Matrix.Translation(at) @ R @ Matrix.Diagonal((sx, s, sz, 1)) @ Matrix.Translation(-Vector((c.x, fy, c.z))))


def fit_helmet(ob, rim, head, neck, more, open_front=False):
    """Put a helmet on his head: facing +X, scaled so its inside at the rim (brim or band) is HELM_GROW times his
    head's width and depth, the middle of that inside over his head, the rim at his brow; then grown by `more` about
    `neck`, the head bone's base, so it grows up and out rather than down over his face."""
    t = tree(ob)
    l, h = box(v.co for v in ob.data.vertices)
    c = Vector(((l.x + h.x) / 2, (l.y + h.y) / 2, rim))
    d = {k: t.ray_cast(c, v)[3] for k, v in (("+x", X), ("-x", -X), ("+y", Y), ("-y", -Y))}
    if open_front and not d["-y"]:                                   # an open face: as deep in front as behind
        d["-y"] = d["+y"]
    assert all(d.values()), f"{ob.name}: open at the rim {d}"
    inside = c + Vector(((d["+x"] - d["-x"]) / 2, (d["+y"] - d["-y"]) / 2, 0))
    hl, hh = head
    s = HELM_GROW * max((hh.y - hl.y) / (d["+x"] + d["-x"]), (hh.x - hl.x) / (d["+y"] + d["-y"]))
    at = Vector(((hl.x + hh.x) / 2, (hl.y + hh.y) / 2, hh.z - BROW * (hh.z - hl.z)))
    ob.data.transform(Matrix.Translation(neck) @ Matrix.Scale(more, 4) @ Matrix.Translation(at - neck)
                      @ Matrix.Scale(s, 4) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Translation(-inside))


def smooth(me, angle=math.radians(40)):
    """Smooth shading with hard edges past `angle` (the models come flat-shaded: a toon band per triangle is noise)."""
    bm = bmesh.new()
    bm.from_mesh(me)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = e.calc_face_angle(math.pi) <= angle
    bm.to_mesh(me)
    bm.free()


def attach(arm, ob, bone, gear):
    """Parent like build.py add(): mesh coordinates are world rest coordinates."""
    b = arm.data.bones[bone]
    ob.parent, ob.parent_type, ob.parent_bone = arm, "BONE", bone
    ob.matrix_parent_inverse = (arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
    ob["gear"] = gear


def textured(ob, name):
    """Name the model's material and image after the piece and mark it for render_hf.py."""
    for m in ob.data.materials:
        m.name = f"hf_{name}"
        m["tex"] = 1
        for n in m.node_tree.nodes:
            if n.type == "TEX_IMAGE":
                n.image.name = f"hf_{name}"
                assert n.image.packed_file, n.image.name


def main():
    T = trial_build()
    trial = trial_gear(T)
    ob, J, hands, feet, head, dom = body(T)
    textured(ob, "body")
    arm = rig(T, J, hands, feet)
    bind(ob, arm)
    bones = {b.name: b.head_local.copy() for b in arm.data.bones}
    for piece, (g, bone) in GEAR.items():
        lo, hi, face = trial[(g, bone)]
        gob = gear_object(piece)
        own = CFG.get("gear", {}).get(piece, {})
        if bone == "weapon":
            if "span" in own:                                        # his own weapon's ends along the grip, from the fist
                lo, hi = Vector((own["span"][0], lo.y, lo.z)), Vector((own["span"][1], hi.y, hi.z))
            fit_weapon(gob, lo, hi, bones["weapon"], own.get("curl") == "up")
            if "blade_from" in own:                                  # render_hf.py: where the blade starts (world x at rest)
                gob["blade_from"] = bones["weapon"].x + own["blade_from"]
        elif bone == "offhand":
            fit_shield(gob, lo, hi, face, bones["offhand"], SLIM.get(piece))
        else:
            fit_helmet(gob, RIM[piece], head, bones["head"], HELM_MORE[piece], own.get("open_front", False))
        smooth(gob.data)
        textured(gob, piece)
        attach(arm, gob, bone, g)
        l, h = box(v.co for v in gob.data.vertices)
        print(f"GEAR {piece} on {bone}: box {tuple(round(x, 1) for x in l)} .. {tuple(round(x, 1) for x in h)}")
    if "parts" in CFG:                                             # flat part colours and plate rows: parts.py
        sys.path.insert(0, str(HERE))
        import parts
        for name, plist in CFG["parts"]["models"].items():
            parts.paint(bpy.data.objects[name], plist, CFG["parts"], arm)
    bpy.data.orphans_purge(do_recursive=True)
    for n in ("Hips", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "RightArm", "RightForeArm", "RightHand", "Head"):
        print(f"JOINT {n:13s} " + " ".join(f"{c:6.1f}" for c in J[n]))
    print("FEET", {s: [round(x, 2) for x in f] for s, f in feet.items()}, "HANDS", {s: round(h[0], 1) for s, h in hands.items()},
          "HEAD", tuple(round(x, 1) for x in head[0]), tuple(round(x, 1) for x in head[1]))
    bpy.context.preferences.filepaths.save_version = 0             # no .blend1 backups
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT))
    print(f"BUILD OK {OUT} objects={len(bpy.data.objects)} bones={len(arm.data.bones)}")


main()

"""Turn an action file (tools/art/trial3d/anims/<name>.json, format in README.md) into a Blender action on the rig.

Used by render.py inside Blender:  import apply; drawings = apply.build_action(rig, "anims/idle.json")
Each drawing becomes one set of keys at its game frame, with constant interpolation, so the Blender timeline at
60 fps is the game timing: a drawing holds until the next one starts.
"""
import bpy, json, math, pathlib
from mathutils import Vector

CCW, SIDE, TWIST = 0, 1, 2


def load(path):
    return json.loads(pathlib.Path(path).read_text(encoding="utf-8"))


def resolve(poses, p, seen=()):
    """A pose: a name, an inline dict (may say "from": base pose), or {"mix": [a, b, t]} (straight blend)."""
    if isinstance(p, str):
        assert p in poses, f"unknown pose {p!r}"
        assert p not in seen, f"pose loop through {p!r}"
        return resolve(poses, poses[p], seen + (p,))
    if "mix" in p:
        a, b, t = p["mix"]
        return blend(resolve(poses, a, seen), resolve(poses, b, seen), t)
    out = {"root": [0, 0], "bones": {}, "ik": {}}
    if p.get("from"):
        base = resolve(poses, p["from"], seen)
        out = {"root": list(base["root"]), "bones": dict(base["bones"]), "ik": dict(base["ik"])}
    if "root" in p:
        out["root"] = list(p["root"])
    out["bones"].update({k: vec(v) for k, v in p.get("bones", {}).items()})
    out["ik"].update({k: vec(v) for k, v in p.get("ik", {}).items()})
    return out


def vec(v):
    v = [v] if isinstance(v, (int, float)) else list(v)
    return v + [0] * (3 - len(v))


def blend(a, b, t):
    lerp = lambda x, y: [p + (q - p) * t for p, q in zip(x, y)]
    bones = {k: lerp(a["bones"].get(k, [0, 0, 0]), b["bones"].get(k, [0, 0, 0])) for k in set(a["bones"]) | set(b["bones"])}
    ik = {k: lerp(a["ik"][k], b["ik"][k]) if k in a["ik"] and k in b["ik"] else (a["ik"].get(k) or b["ik"][k]) for k in set(a["ik"]) | set(b["ik"])}
    return {"root": lerp(a["root"], b["root"]), "bones": bones, "ik": ik}


def signs(name):
    """(side sign, twist sign) on Blender's local Z / Y so that + is outward on .R/.L bones and toward the camera on middle bones."""
    if name.endswith(".R") or name == "weapon":
        return -1, 1
    if name.endswith(".L") or name == "offhand":
        return 1, -1
    return -1, -1


def set_rot(pb, ccw, side=0, twist=0):
    ss, ts = signs(pb.name)
    pb.rotation_mode = "YXZ"                                   # twist about its own length, then ccw, then side
    pb.rotation_euler = (math.radians(ccw), math.radians(twist * ts), math.radians(side * ss))


def wrap(a):
    return (a + 180) % 360 - 180


def solve_leg(rig, pose, s, target):
    """Two-bone IK in the side plane: thigh and shin ccw so the ankle lands on target (x, z) with the knee forward,
    then the foot set to the given ground angle (0 = sole flat). Uses the pose's hips ccw as the thigh's parent angle."""
    x, z, foot = target
    pbs = rig.pose.bones
    bpy.context.view_layer.update()
    hip = rig.matrix_world @ pbs[f"thigh.{s}"].head
    L1, L2 = pbs[f"thigh.{s}"].bone.length, pbs[f"shin.{s}"].bone.length
    dx, dz = x - hip.x, z - hip.z
    d = min(max(math.hypot(dx, dz), abs(L1 - L2) + 1e-3), L1 + L2 - 1e-3)
    a = math.degrees(math.atan2(dz, dx))
    alpha = math.degrees(math.acos((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d)))
    thigh_dir = a + alpha                                      # knee in front of the hip-ankle line
    kx, kz = hip.x + L1 * math.cos(math.radians(thigh_dir)), hip.z + L1 * math.sin(math.radians(thigh_dir))
    shin_dir = math.degrees(math.atan2(z - kz, x - kx))
    hips_ccw = pose["bones"].get("hips", [0, 0, 0])[CCW]
    for bone, ccw in ((f"thigh.{s}", wrap(thigh_dir + 90 - hips_ccw)), (f"shin.{s}", wrap(shin_dir - thigh_dir)),
                      (f"foot.{s}", wrap(foot - (shin_dir + 90)))):
        v = pose["bones"].get(bone, [0, 0, 0])
        set_rot(pbs[bone], ccw, v[SIDE], v[TWIST])


def set_pose(rig, pose):
    for pb in rig.pose.bones:
        pb.location = (0, 0, 0); set_rot(pb, 0)
    root = rig.pose.bones["root"]
    dx, dz = pose["root"][:2]
    root.location = root.bone.matrix_local.to_3x3().inverted() @ Vector((dx, 0, dz))
    for name, v in pose["bones"].items():
        assert name in rig.pose.bones, f"unknown bone {name!r}"
        set_rot(rig.pose.bones[name], *v)
    for leg, target in pose["ik"].items():
        assert leg in ("leg.R", "leg.L"), f"ik only knows leg.R and leg.L, not {leg!r}"
        solve_leg(rig, pose, leg[-1], target)
    bpy.context.view_layer.update()


def drawings_of(anim):
    """[(index, start frame, frames held)] in time order."""
    d = sorted(anim["drawings"], key=lambda x: x["at"])
    n = anim["len"]
    assert d and d[0]["at"] == 0, "the first drawing must start at frame 0"
    out = []
    for i, x in enumerate(d):
        end = d[i + 1]["at"] if i + 1 < len(d) else n
        assert end > x["at"], f"two drawings start on frame {x['at']}"
        out.append((i, x["at"], end - x["at"]))
    return out, d


def build_action(rig, path):
    anim = load(path)
    timing, d = drawings_of(anim)
    bpy.context.preferences.edit.keyframe_new_interpolation_type = "CONSTANT"
    rig.animation_data_create()
    rig.animation_data.action = None
    for (i, at, hold), x in zip(timing, d):
        set_pose(rig, resolve(anim["poses"], x["pose"]))
        for pb in rig.pose.bones:
            pb.keyframe_insert("rotation_euler", frame=at)
        rig.pose.bones["root"].keyframe_insert("location", frame=at)
    rig.animation_data.action.name = anim.get("name", pathlib.Path(path).stem)
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end, sc.render.fps = 0, anim["len"] - 1, 60
    return anim, timing

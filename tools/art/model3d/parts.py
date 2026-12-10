"""Flat, designed colours for a finely textured model: fighters/<name>.json "parts".

A model made from a picture carries its detail in the texture (lacing, rivets, cloth grain). Shrunk to an 80 px
sprite that detail is smaller than one pixel: it comes out as specks that change from drawing to drawing, and the
fighter looks fuzzy. So once, when the model is built, every face is given a part (iron, cloth, skin ...) by the
colours of its texture, and each part has three flat colours, dark, mid and light, that the render picks by the
light. Rows of plates are drawn again as clean lines a fixed number of px apart.

build_hf.py calls paint() for each model named under "parts"; render_hf.py calls shade() for its material.
To choose a model's seed colours, print what its texture holds (share of the surface, colour):

  "$B" -b tools/art/model3d/<name>_hf.blend --factory-startup --python tools/art/model3d/parts.py -- report
"""
import sys
import bpy
import numpy as np

BARY = np.array([(1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4), (2, 2, 1), (2, 1, 2), (1, 2, 2), (7, 1, 1), (1, 7, 1), (1, 1, 7)], float)
BARY /= BARY.sum(1, keepdims=True)                      # where each face's texture is read


def hexs(hs):
    return np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in hs], float)


def faces(me):
    """Each face's three vertices, and the same with vertices at one place counted as one (a model's texture seams
    split its vertices, which would stop spread() at every seam)."""
    n = len(me.polygons)
    tot = np.empty(n, np.int32); me.polygons.foreach_get("loop_total", tot)
    start = np.empty(n, np.int32); me.polygons.foreach_get("loop_start", start)
    # shortcut: triangle meshes only (Meshy and SAM 3D give them); triangulate in build_hf.py if a model has quads
    assert (tot == 3).all() and (start == np.arange(n) * 3).all(), "parts.py wants a triangle mesh"
    v = np.empty(n * 3, np.int32); me.polygons.foreach_get("vertices", v)
    co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    _, weld = np.unique(np.round(co / 0.02).astype(np.int64), axis=0, return_inverse=True)
    return v.reshape(n, 3), weld.ravel()[v].reshape(n, 3), co.astype(float)


def texels(ob):
    """The texture colours of every face: (faces, len(BARY), 3), 0..255."""
    me = ob.data
    img = next(n.image for m in me.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE")
    w, h = img.size
    px = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)[..., :3] * 255.0
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.uv.foreach_get("vector", uv)
    p = np.einsum("kc,fcd->fkd", BARY, uv.reshape(-1, 3, 2).astype(float))
    x = np.clip((p[..., 0] % 1.0) * w, 0, w - 1).astype(int)
    y = np.clip((p[..., 1] % 1.0) * h, 0, h - 1).astype(int)
    return px[y, x].astype(float)


def spread(F, a, n):
    """Average a per-face value with the faces around it, n rings out (each ring is under 1 px on a 20k model)."""
    a = np.asarray(a, float)
    flat, nv = F.ravel(), F.max() + 1
    cnt = np.maximum(np.bincount(flat, minlength=nv), 1).reshape((nv,) + (1,) * (a.ndim - 1))
    for _ in range(n):
        vert = np.zeros((nv,) + a.shape[1:])
        np.add.at(vert, flat, np.repeat(a, 3, 0))
        a = (vert / cnt)[F].mean(1)
    return a


def kmeans(x, k, rounds=30, seed=0):
    c = x[np.random.default_rng(seed).choice(len(x), k, replace=False)].copy()
    for _ in range(rounds):
        lab = ((x[:, None] - c[None]) ** 2).sum(-1).argmin(1)
        for j in range(k):
            if (lab == j).any():
                c[j] = x[lab == j].mean(0)
    return c, lab


def area(F, co):
    return np.linalg.norm(np.cross(co[F[:, 1]] - co[F[:, 0]], co[F[:, 2]] - co[F[:, 0]]), axis=1) / 2


def report(ob, k=14):
    F, _, co = faces(ob.data)
    tex, a = texels(ob), area(F, co)
    c, lab = kmeans(tex.reshape(-1, 3)[::3], k)
    lab = ((tex.reshape(-1, 1, 3) - c[None]) ** 2).sum(-1).argmin(1).reshape(tex.shape[:2])
    share = np.array([(a[:, None] * (lab == j)).sum() for j in range(k)]) / (a.sum() * tex.shape[1])
    print(f"PARTS REPORT {ob.name}: {len(F)} faces")
    for j in np.argsort(-share):
        print(f"  {share[j] * 100:5.1f} %  #" + "".join(f"{int(round(v)):02x}" for v in c[j]))


def put(me, name, rgb, faces_n):
    at = me.color_attributes.get(name) or me.color_attributes.new(name, "FLOAT_COLOR", "CORNER")
    col = np.concatenate([np.repeat(rgb / 255.0, 3, 0), np.ones((faces_n * 3, 1))], 1)
    at.data.foreach_set("color", col.astype(np.float32).ravel())


def paint(ob, parts, rows, arm=None):
    """Give every face of `ob` its part's colours (corner colours c0 c1 c2: dark, mid, light) and its row-line colours
    (r0 r1 r2: the part's "rows" colours where lacing is near, else the same as c), and every vertex its height
    along the rows ("rows": px up the body at rest, an arm counted as if it hung straight down from its shoulder).
    A part: {"name", "seeds": texture colours that mean this part, "ramp": [dark, mid, light], "lace": true for the
    fine stitching that is left out of the plates it sits on, "rows": [dark, mid, light] line colours,
    "bones": the only bones it may sit on (skin and a pale sash share a colour), "near_lace"/"far_lace": parts it
    becomes where lacing is near / is not, the first that may sit on that bone (his iron plates, brown sleeves and
    grey trousers share their dark colours: what tells them apart is the lacing)}."""
    me = ob.data
    F, W, co = faces(me)
    tex = texels(ob)
    owner = np.array([i for i, p in enumerate(parts) for _ in p["seeds"]])
    seeds = hexs([s for p in parts for s in p["seeds"]])
    dist = np.stack([((tex - s) ** 2).sum(-1) for s in seeds], -1)            # (faces, samples, seeds)
    allowed = np.ones((len(F), len(parts)), bool)                            # a part may be limited to some bones
    if ob.vertex_groups and any("bones" in p for p in parts):
        groups = [g.name for g in ob.vertex_groups]
        dom = np.array([max(vt.groups, key=lambda e: e.weight).group if vt.groups else -1 for vt in me.vertices])[F[:, 0]]
        for i, p in enumerate(parts):
            if "bones" in p:
                allowed[:, i] = np.array([n in p["bones"] for n in groups] + [False])[dom]
                dist[np.ix_(~allowed[:, i], np.arange(dist.shape[1]), owner == i)] = np.inf
    near = owner[dist.argmin(-1)]
    votes = np.stack([(near == i).mean(1) for i in range(len(parts))], 1)
    lace = np.array([bool(p.get("lace")) for p in parts])
    laced = spread(W, votes[:, lace].sum(1), rows.get("spread", 6)) if lace.any() else np.zeros(len(F))
    v = votes.copy()
    v[np.ix_(votes[:, lace].sum(1) < 0.5, lace)] = 0          # stitches on a plate do not colour the plate
    lab = spread(W, v, rows.get("smooth", 2)).argmax(1)
    names = [p["name"] for p in parts]
    was = lab.copy()
    for i, p in enumerate(parts):                        # the first listed part that may sit on the face's bone
        for key, there in (("near_lace", laced >= rows["min_laced"]), ("far_lace", laced < rows["min_laced"])):
            todo = (was == i) & there
            for name in p.get(key, []):
                j = names.index(name)
                hit = todo & allowed[:, j]
                lab[hit], todo = j, todo & ~hit
    ramp = np.stack([hexs(p["ramp"]) for p in parts])
    line = np.stack([hexs(p.get("rows", p["ramp"])) for p in parts])
    lined = np.array(["rows" in p for p in parts])[lab] & (laced >= rows["min_laced"])
    for b in range(3):
        put(me, f"c{b}", ramp[lab, b], len(F))
        put(me, f"r{b}", np.where(lined[:, None], line[lab, b], ramp[lab, b]), len(F))
    world = co @ np.array(ob.matrix_world.to_3x3()).T + np.array(ob.matrix_world.translation)
    h = world[:, 2].copy()
    if arm is not None and ob.vertex_groups:
        own = np.zeros(len(co))
        for s in "RL":
            idx = {g.index for g in ob.vertex_groups if g.name in (f"upperarm.{s}", f"forearm.{s}", f"hand.{s}")}
            w = np.array([sum(e.weight for e in vt.groups if e.group in idx) for vt in me.vertices])
            S, E = np.array(arm.data.bones[f"upperarm.{s}"].head_local), np.array(arm.data.bones[f"hand.{s}"].head_local)
            h += w * (S[2] - (world - S) @ ((E - S) / np.linalg.norm(E - S)) - world[:, 2])
            own += w
    at = me.attributes.get("rows") or me.attributes.new("rows", "FLOAT", "POINT")
    at.data.foreach_set("value", (h + 1000.0).astype(np.float32))      # + 1000: never negative, so FRACT is the phase
    for m in me.materials:
        m["parts"] = [rows["pitch"], rows.get("thick", 1.0), rows.get("phase", 0.0)]
    a = area(F, co)
    print(f"PARTS {ob.name}: " + ", ".join(f"{n} {a[lab == i].sum() / a.sum() * 100:.0f}%" for i, n in enumerate(names))
          + f"; rows on {a[lined].sum() / a.sum() * 100:.0f}%")


def shade(m, light, cuts):
    """The part colours as emission: dark, mid or light by the angle between the surface and `light` (cuts as the
    trial's BANDS), and the row-line colours on every `pitch` px of the "rows" height, `thick` px wide."""
    pitch, thick, phase = m["parts"]
    nt = m.node_tree
    nt.nodes.clear()

    def N(kind, **kw):
        node = nt.nodes.new(kind)
        for k, v in kw.items():
            setattr(node, k, v)
        return node
    L = nt.links.new

    def math(op, a, b):
        n = N("ShaderNodeMath", operation=op)
        for sock, v in zip(n.inputs, (a, b)):
            L(v, sock) if hasattr(v, "node") else setattr(sock, "default_value", v)
        return n.outputs[0]

    def vec(op, a, b=None, scale=None):
        n = N("ShaderNodeVectorMath", operation=op)
        L(a, n.inputs[0])
        if b is not None:
            L(b, n.inputs[1])
        if scale is not None:
            L(scale, n.inputs["Scale"])
        return n.outputs["Vector"]

    def attr(name, out="Color"):
        return N("ShaderNodeAttribute", attribute_type="GEOMETRY", attribute_name=name).outputs[out]

    dot = N("ShaderNodeVectorMath", operation="DOT_PRODUCT"); dot.inputs[1].default_value = light
    L(N("ShaderNodeNewGeometry").outputs["Normal"], dot.inputs[0])
    s1, s2 = (math("GREATER_THAN", dot.outputs["Value"], c) for c in cuts)

    def banded(p):
        c0, c1, c2 = (attr(f"{p}{b}") for b in range(3))
        return vec("ADD", vec("ADD", c0, vec("SCALE", vec("SUBTRACT", c1, c0), scale=s1)), vec("SCALE", vec("SUBTRACT", c2, c1), scale=s2))

    base, line = banded("c"), banded("r")
    on = math("LESS_THAN", math("FRACT", math("DIVIDE", math("ADD", attr("rows", "Fac"), phase), pitch), 0.0), thick / pitch)
    em, out = N("ShaderNodeEmission"), N("ShaderNodeOutputMaterial")
    L(vec("ADD", base, vec("SCALE", vec("SUBTRACT", line, base), scale=on)), em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    m.surface_render_method = "DITHERED"


if __name__ == "__main__" and "report" in sys.argv:
    for o in bpy.data.objects:
        if o.type == "MESH" and any(n.type == "TEX_IMAGE" for m in o.data.materials if m.node_tree for n in m.node_tree.nodes):
            report(o)

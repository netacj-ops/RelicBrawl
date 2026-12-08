"""Cut a native-resolution reference into paper-doll items (PLAN §2.2; how-to: docs/art/cutting_guide.md).

  python tools/art/cut_doll.py art/cuts/<name>.json [--labels OUT.png] [--preview OUT.png]

A cut spec names the source image, the number of colours to keep and the items to write. Every pixel goes
to one part (a bone or a hand joint) by polygons: "first" polygons claim before any normal polygon, then
the first part whose polygon holds the pixel wins, so list front parts first. "only" keeps a part to the
listed colours (thin items lying over other parts). "fill" polygons mark areas a part in front hides,
which the part fills with its nearest colour so it has no holes when it moves. A part keeps its own
outline and gains one only where the source hides it or already has one, so the rest pose rebuilds the
source pixel for pixel (the self-check prints the count of differing pixels; 0 is a perfect cut).

Pivots are the rig's joints (art/rig.json, placed at its "origin"), so every item fits every body. Only
the style key's own cut ("rig": true) gives pivots, and it rewrites the rig's bones and hands. Run
tools/art/legs.py after it: that step rebuilds the Gladiator's legs with separate feet and puts the foot bones back.

Optional keys:
  "meta":    {item: {...}}  extra manifest fields (class, hands, hides_hair, culture...). "tip" and
             "grip2" are source pixels and are stored in the item's part coordinates; "trail" is the
             stretch of the weapon (0 = grip, 1 = tip) that draws a swing trail
  "hair":    {"item": name, "skull": poly}  head pixels outside the skull polygon become a hair item
             that helmets hide (bare bodies)
  "overlay": armour cut against the bare body under it: {"base": bare image, "check_with": [items],
             "tol": 60, "min_px": 4, "keep": [poly], "drop": [poly], "items": {item: {"slot": s,
             "parts": [part], "extra": {part: [poly]}}}}. An overlay item keeps only the pixels that
             differ from the bare body ("extra" claims pixels of another part for this item, such as a
             surcoat skirt over the pelvis). Its hidden areas are filled only where its own visible
             pixels are the nearest of the part's pixels.
"""
import argparse, json, pathlib, sys
from collections import deque
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll

ROOT, ART = doll.ROOT, doll.ART
PARENT = {"torso": "pelvis", "head": "torso", "uarm_b": "torso", "farm_b": "uarm_b", "uarm_f": "torso",
          "farm_f": "uarm_f", "thigh_b": "pelvis", "shin_b": "thigh_b", "thigh_f": "pelvis", "shin_f": "thigh_f"}
HANDS = {"main": "farm_b", "off": "farm_f"}
BONES = ["pelvis", "torso", "head", "uarm_b", "farm_b", "thigh_b", "shin_b", "thigh_f", "shin_f", "uarm_f", "farm_f"]
N4 = ((0, 1), (0, -1), (1, 0), (-1, 0))


def kmeans(x, k, seed=7, iters=60):
    rng = np.random.default_rng(seed)
    k = min(k, len(np.unique(x, axis=0)))
    c = x[rng.choice(len(x), k, replace=False)].astype(float)
    for _ in range(iters):
        lab = np.argmin(((x[:, None] - c[None]) ** 2).sum(-1), 1)
        c = np.array([x[lab == i].mean(0) if (lab == i).any() else c[i] for i in range(k)])
    return np.round(c).astype(np.uint8)


def poly_mask(poly, shape):
    m = Image.new("L", (shape[1], shape[0]), 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=1, outline=1)
    return np.asarray(m, bool)


def polys_mask(polys, shape):
    m = np.zeros(shape, bool)
    for p in polys:
        m |= poly_mask(p, shape)
    return m


def grow(img, have, region):
    """Fill region pixels not in `have` with the value of the nearest `have` pixel (BFS rings); img may have any channels."""
    h, w = have.shape
    q = deque((y, x) for y, x in zip(*np.nonzero(have)))
    have = have.copy()
    while q:
        y, x = q.popleft()
        for dy, dx in N4:
            yy, xx = y + dy, x + dx
            if 0 <= yy < h and 0 <= xx < w and region[yy, xx] and not have[yy, xx]:
                img[yy, xx] = img[y, x]; have[yy, xx] = True; q.append((yy, xx))
    return have


def ring_of(m):
    r = np.zeros_like(m)
    r[1:] |= m[:-1]; r[:-1] |= m[1:]; r[:, 1:] |= m[:, :-1]; r[:, :-1] |= m[:, 1:]
    return r & ~m


def dump_rig(rig):
    """rig.json with one line per bone, hand, slot and pose, so a person can read and edit it."""
    out = []
    for k, v in rig.items():
        if isinstance(v, dict) and v:
            rows = [f"  {json.dumps(n, ensure_ascii=False)}: {json.dumps(e, ensure_ascii=False)}" for n, e in v.items()]
            out.append(f" {json.dumps(k)}: {{\n" + ",\n".join(rows) + "\n }")
        else:
            out.append(f" {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}")
    return "{\n" + ",\n".join(out) + "\n}\n"


def disc(c, r, shape):
    yy, xx = np.mgrid[:shape[0], :shape[1]]
    return (xx - c[0]) ** 2 + (yy - c[1]) ** 2 <= r * r


def rig_pivots():
    ox, oy = doll.rig()["origin"]
    pos, _ = doll.fk({})
    return {j: (ox + int(round(x)), oy + int(round(y))) for j, (x, y) in pos.items()}


def hexrgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def quantize(path, spec):
    src = np.asarray(Image.open(ROOT / path).convert("RGBA")).copy()
    rgb, opaque = src[:, :, :3].astype(int), src[:, :, 3] > 0
    opaque &= ~(np.abs(rgb - spec.get("bg", [200, 200, 200])).sum(-1) < 30)  # background trapped inside the outline
    ink = opaque & (rgb @ [0.3, 0.59, 0.11] < spec.get("ink_luma", 34))
    cols = opaque & ~ink
    pal = kmeans(rgb[cols], spec["colours"])
    q = np.zeros(src.shape, np.uint8)
    q[cols, :3] = pal[np.argmin(((rgb[cols][:, None] - pal[None].astype(int)) ** 2).sum(-1), 1)]
    q[ink, :3] = spec.get("ink", [8, 8, 22])
    q[opaque, 3] = 255
    return rgb, opaque, ink, q, pal


def label_parts(parts, opaque, q, ink):
    h, w = opaque.shape
    label = np.full((h, w), "", object)
    for name, p in parts.items():  # "first" polygons claim pixels before any normal polygon
        for poly in p.get("first", []):
            label[poly_mask(poly, (h, w)) & opaque & (label == "")] = name
    for name, p in parts.items():  # then the first polygon wins
        m = poly_mask(p["poly"], (h, w)) & opaque & (label == "")
        if "only" in p:  # restrict to listed colours (plus ink), for thin items lying over other parts
            keep = np.zeros((h, w), bool)
            for hexc in p["only"]:
                keep |= np.abs(q[:, :, :3].astype(int) - hexrgb(hexc)).sum(-1) < 40
            k2 = keep & m
            near = ring_of(k2) | k2
            m &= keep | (ink & near)  # only the item's own outline, not the outlines it lies across
        label[m] = name
    return label


def cut_part(name, p, own, q, ink, opaque, zmap, pivots, spec, label, flag_from=None):
    """Crop one part: its own pixels, fills where front parts hide it, an outline where it is hidden or the
    source has one. flag_from: (visible pixels of the whole part) for overlay items, which fill only where
    their own pixels are the nearest."""
    h, w = opaque.shape
    ink_c = spec.get("ink", [8, 8, 22])
    img = np.where(own[:, :, None], q, 0).astype(np.uint8)
    region = polys_mask(p.get("fill", []), (h, w))
    r = spec.get("joint_radius", 2)
    for child, par in PARENT.items():
        if (par == name or child == name) and child in pivots:
            region |= disc(pivots[child], r, (h, w))
    region &= opaque & (zmap > p["z"]) & ~(label == name)  # extra pixels only where a part in front hides them
    if flag_from is None:
        have = grow(img, own & ~ink, region) | own  # fills copy colours, never outline
    else:  # grow the whole part's colours with a flag saying "this item's pixel", keep flagged pixels
        aux = np.dstack([np.where(flag_from[:, :, None], q, 0), own.astype(np.uint8)])
        grown = grow(aux, flag_from & ~ink, region & ~own)
        add = grown & region & ~own & (aux[:, :, 4] == 1)
        img[add] = aux[add][:, :4]
        have = own | add
    img[:, :, 3] = np.where(have, 255, 0)
    if not have.any():
        return None
    ys, xs = np.nonzero(have)
    x0, y0, x1, y1 = xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2
    crop = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
    sy0, sx0 = max(y0, 0), max(x0, 0)
    crop[sy0 - y0:min(y1, h) - y0, sx0 - x0:min(x1, w) - x0] = img[sy0:min(y1, h), sx0:min(x1, w)]
    a = crop[:, :, 3] > 0
    c = a & (np.abs(crop[:, :, :3].astype(int) - ink_c).sum(-1) > 0)  # coloured, not outline

    def sub(m):  # a global mask in crop coordinates
        o = np.zeros_like(a)
        o[sy0 - y0:min(y1, h) - y0, sx0 - x0:min(x1, w) - x0] = m[sy0:min(y1, h), sx0:min(x1, w)]
        return o
    # an outline pixel goes only where the rest pose hides it or where the source already has outline
    ok = sub(opaque & (zmap > p["z"])) | sub(ink & (zmap <= p["z"]))
    crop[ring_of(c) & ~a & ok] = list(ink_c) + [255]
    px, py = pivots[name]
    return crop, (px - x0, py - y0), (x0, y0)


def write_item(item, slot, parts_out, spec, pal, meta):
    d = ART / "parts" / item
    d.mkdir(parents=True, exist_ok=True)
    names = {f"{item}_{n}.png" for n in parts_out}
    for old in d.glob("*.png"):
        if old.name not in names:
            old.unlink()
            pathlib.Path(str(old) + ".import").unlink(missing_ok=True)
    meta = dict(meta)
    pmeta = {k: meta.pop(k) for k in ("tip", "grip2", "trail", "rot") if k in meta}
    man = {"item": item, "slot": slot, "art_source": spec["art_source"], **meta, "parts": {},
           "palette": ["#%02x%02x%02x" % tuple(c) for c in pal]}
    for n, (crop, (px, py), (x0, y0)) in parts_out.items():
        Image.fromarray(crop, "RGBA").save(d / f"{item}_{n}.png")
        e = {"png": f"{item}_{n}.png", "pivot": [int(px), int(py)], "size": [crop.shape[1], crop.shape[0]]}
        if n in ("main", "off"):
            for k in ("tip", "grip2"):
                if k in pmeta:
                    e[k] = [int(pmeta[k][0] - x0), int(pmeta[k][1] - y0)]
            for k in ("trail", "rot"):
                if k in pmeta:
                    e[k] = pmeta[k]
        man["parts"][n] = e
    (d / f"{item}.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    doll.manifest.cache_clear(); doll._part_image.cache_clear()


def rest_diff(items, ref_q, ref_opaque, tol=0):
    """Pixels where the loadout's rest pose differs from the reference (colour distance above tol)."""
    ox, oy = doll.rig()["origin"]
    h, w = ref_opaque.shape
    img = np.asarray(doll.compose([doll.manifest(i) for i in items], {}, size=(w, h), origin=(ox, oy)))
    a = img[:, :, 3] > 0
    d = a != ref_opaque
    d |= a & ref_opaque & (np.abs(img[:, :, :3].astype(int) - ref_q[:, :, :3].astype(int)).sum(-1) > tol)
    return d


def cut(spec_path, labels_out=None, preview_out=None):
    spec = json.loads(pathlib.Path(spec_path).read_text(encoding="utf-8"))
    rgb, opaque, ink, q, pal = quantize(spec["src"], spec)
    h, w = opaque.shape
    parts = spec["parts"]
    if spec.get("rig"):
        pivots = {n: tuple(p["pivot"]) for n, p in parts.items()}
    else:
        bad = [n for n, p in parts.items() if "pivot" in p]
        assert not bad, f"{spec_path}: pivots come from the rig; remove 'pivot' from {bad}"
        pivots = rig_pivots()
    label = label_parts(parts, opaque, q, ink)
    left = opaque & (label == "")
    if left.any():
        print(f"warning: {int(left.sum())} opaque pixels in no part, e.g. {[(int(x), int(y)) for y, x in list(zip(*np.nonzero(left)))[:6]]} (x, y)")

    zmap = np.full((h, w), -1e9)
    for n, p in parts.items():
        zmap[label == n] = p["z"]
    hair = spec.get("hair")
    hair_px = np.zeros((h, w), bool)
    if hair:
        hair_px = (label == "head") & ~poly_mask(hair["skull"], (h, w))
        zmap[hair_px] = parts["head"]["z"] + 0.5  # the hair lies in front of the head, so the head gets an outline under it

    overlay = spec.get("overlay")
    ov_items = overlay["items"] if overlay else {}
    out = {}  # item -> {part: crop}
    full_items = {i: ns for i, ns in spec.get("items", {}).items()}
    for item, names in full_items.items():
        out[item] = {}
        for n in names:
            own = (label == n) & ~(hair_px & (n == "head"))
            res = cut_part(n, parts[n], own, q, ink, opaque, zmap, pivots, spec, label)
            if res:
                out[item][n] = res
    if hair:
        res = cut_part("head", {**parts["head"], "fill": [], "z": parts["head"]["z"] + 0.5}, hair_px, q, ink, opaque, zmap, pivots, spec, label)
        out[hair["item"]] = {"head": res}

    arm = np.zeros((h, w), bool)
    if overlay:
        base = np.asarray(Image.open(ROOT / overlay["base"]).convert("RGBA"))
        same = opaque & (base[:, :, 3] > 0) & (np.abs(rgb - base[:, :, :3].astype(int)).sum(-1) < overlay.get("tol", 60))
        arm = opaque & ~same
        arm |= polys_mask(overlay.get("keep", []), (h, w)) & opaque
        arm &= ~polys_mask(overlay.get("drop", []), (h, w))
        lab, n = ndimage.label(arm)  # AI noise: drop specks that are not armour
        sizes = ndimage.sum(arm, lab, range(1, n + 1))
        for i, s in enumerate(sizes):
            if s < overlay.get("min_px", 4):
                arm[lab == i + 1] = False
        claimed = np.zeros((h, w), bool)
        owner = {}
        for item, d in ov_items.items():  # "extra" polygons claim another part's pixels first
            for part, polys in d.get("extra", {}).items():
                m = (label == part) & arm & polys_mask(polys, (h, w)) & ~claimed
                owner.setdefault(item, {}).setdefault(part, np.zeros((h, w), bool))
                owner[item][part] |= m
                claimed |= m
        for item, d in ov_items.items():
            for part in d["parts"]:
                m = (label == part) & arm & ~claimed
                owner.setdefault(item, {}).setdefault(part, np.zeros((h, w), bool))
                owner[item][part] |= m
                claimed |= m
        for item, d in ov_items.items():
            out[item] = {}
            for part, own in owner.get(item, {}).items():
                if own.any():
                    res = cut_part(part, parts[part], own, q, ink, opaque, zmap, pivots, spec, label, flag_from=(label == part))
                    if res:
                        out[item][part] = res
        lost = arm & ~claimed & (label != "main") & (label != "off")
        if lost.any():
            print(f"warning: {int(lost.sum())} armour pixels belong to parts no overlay item lists, e.g. {[(int(x), int(y)) for y, x in list(zip(*np.nonzero(lost)))[:6]]} (x, y)")

    slots = spec.get("slots", {})
    meta = spec.get("meta", {})
    for item, ps in out.items():
        slot = ov_items[item]["slot"] if item in ov_items else ("hair" if hair and item == hair["item"] else slots[item])
        write_item(item, slot, ps, spec, pal, meta.get(item, {}))

    if spec.get("rig"):
        rig = json.loads((ART / "rig.json").read_text(encoding="utf-8"))
        gx, gy = pivots["pelvis"][0], spec["ground_y"]
        rig["origin"] = [gx, gy]
        rig["bones"] = {}
        for n in BONES:
            par = PARENT.get(n)
            base = pivots[par] if par else (gx, gy)
            rig["bones"][n] = {"parent": par, "offset": [pivots[n][0] - base[0], pivots[n][1] - base[1]], "z": parts[n]["z"]}
        rig["hands"] = {hnd: {"bone": b, "offset": [pivots[hnd][0] - pivots[b][0], pivots[hnd][1] - pivots[b][1]], "z": parts[hnd]["z"]}
                        for hnd, b in HANDS.items() if hnd in parts}
        (ART / "rig.json").write_text(dump_rig(rig), encoding="utf-8")
        doll.rig.cache_clear()
        print("the rig's bones were rewritten without the feet: now run  python tools/art/legs.py")

    # self-checks: the full items rebuild the source; bare body + overlay items rebuild it closely
    report = {}
    full = list(full_items) + ([hair["item"]] if hair else [])
    if full:
        d = rest_diff(full, q, opaque)
        report["full"] = int(d.sum())
        print(f"{spec_path}: {len(parts)} parts, {len(pal)}+1 colours, rest pose of {full} differs from the source in {int(d.sum())} of {int(opaque.sum())} pixels")
    if overlay and overlay.get("check_with"):
        items = overlay["check_with"] + list(ov_items) + [i for i in full_items if spec.get("slots", {}).get(i) in ("main", "off")]
        d = rest_diff(items, q, opaque, tol=90)
        report["overlay"] = int(d.sum())
        print(f"{spec_path}: {' + '.join(items)} at rest differs from the source in {int(d.sum())} pixels (colour tolerance 90)")
    if labels_out:
        save_labels(labels_out, parts, label, opaque, q, pivots, arm if overlay else None, hair_px)
    if preview_out:
        save_preview(preview_out, spec, full_items, ov_items, hair)
    return report, label


def save_labels(path, parts, label, opaque, q, pivots, arm, hair_px):
    h, w = opaque.shape
    hues = {n: tuple(int(v) for v in np.random.default_rng(i * 7 + 3).integers(60, 255, 3)) for i, n in enumerate(parts)}
    lab = np.full((h, w, 4), (30, 30, 30, 255), np.uint8)
    for n, c in hues.items():
        lab[label == n, :3] = c
    lab[opaque & (label == ""), :3] = (255, 0, 0)
    lab[hair_px, :3] = (255, 255, 255)
    panels = [q, lab]
    if arm is not None:
        a = np.full((h, w, 4), (30, 30, 30, 255), np.uint8)
        a[opaque] = (q[opaque] // 3) + np.array([0, 0, 0, 170], np.uint8)
        a[arm] = q[arm]
        panels.append(a)
    for n, (x, y) in pivots.items():
        if 0 <= x < w and 0 <= y < h:
            lab[y, x] = (255, 255, 255, 255)
    side = Image.new("RGBA", (w * len(panels), h), (200, 200, 205, 255))
    for i, pnl in enumerate(panels):
        side.alpha_composite(Image.fromarray(pnl), (w * i, 0))
    side = side.resize((side.width * 6, h * 6), Image.NEAREST)
    d = ImageDraw.Draw(side)
    for i in range(len(panels)):  # a 10 px grid with coordinates, to read polygon points from
        for g in range(0, max(w, h) + 1, 10):
            d.line([(w * 6 * i + g * 6, 0), (w * 6 * i + g * 6, h * 6)], fill=(255, 255, 255, 60))
            d.line([(w * 6 * i, g * 6), (w * 6 * (i + 1), g * 6)], fill=(255, 255, 255, 60))
            d.text((w * 6 * i + g * 6 + 1, 1), str(g), fill=(255, 255, 0))
            d.text((w * 6 * i + 1, g * 6 + 1), str(g), fill=(255, 255, 0))
    side.save(path)


def save_preview(path, spec, full_items, ov_items, hair):
    """Stress poses: the full loadout, and with an overlay the bare body + armour, and the armour on the base body."""
    rows = []
    weapons = [i for i in full_items if spec.get("slots", {}).get(i) in ("main", "off")]
    if full_items:
        rows.append(("full", list(full_items) + ([hair["item"]] if hair else [])))
    ov = spec.get("overlay")
    if ov and ov.get("check_with"):
        rows.append(("bare + armour", ov["check_with"] + list(ov_items) + weapons))
        if ov.get("cross"):
            rows.append(("armour on " + ov["cross"][0], ov["cross"] + list(ov_items) + weapons))
    sheet = doll.stress_sheet([(t, [doll.manifest(i) for i in items]) for t, items in rows])
    sheet.save(path)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("spec")
    ap.add_argument("--labels")
    ap.add_argument("--preview")
    a = ap.parse_args()
    cut(a.spec, a.labels, a.preview)

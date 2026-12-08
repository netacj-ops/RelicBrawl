"""Rebuild the Gladiator's legs as limb-shaped parts with separate feet. Run it after every cut of the style key:

  python tools/art/cut_doll.py art/cuts/gladiator.json
  python tools/art/legs.py              # rebuild the legs; also draws art/previews/rig/parts.png and stress.png
  python tools/art/legs.py --undo       # put the first cut's legs back (and take the foot bones out of the rig)

The first cut gives each leg two box-shaped parts with the foot inside the shin, so a bent knee opens a gap and
the foot turns with the shin. This step re-cuts the same rest-pose pixels into thigh, shin and FOOT per leg:
  - every part ends in a round cap about its joints (a capsule), so a turned joint stays closed;
  - a cap shares the pixels of its own leg, so the rest pose does not change; where a cap is hidden at rest it
    is filled with the limb's own colours and outlined; where it would cover another body part it stays empty;
  - the far leg is drawn darker ("shade" on its parts in the manifest), so the two legs read apart when they cross.
It writes art/parts/gladiator/ (pelvis, thighs, shins, feet, manifest) and, in art/rig.json, the foot bones
(foot_f, foot_b: at the ankle, turning with the pelvis and not the shin, see docs/art/animation_guide.md) and
"sole" (the heel and toe of each foot from its ankle, which the leg solver rolls the foot on).
The first cut's parts are kept in art/parts/_old_gladiator_legs/ (beside them stance_before.json: the walk and run
that were keyed for those legs). Other warriors have no foot parts and draw as before.
"""
import json, shutil, sys, pathlib
import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll
from cut_doll import dump_rig

ART = doll.ART
ITEM, WITH = "gladiator", ("gladiator", "gladiator_main", "gladiator_off")
DIR, OLD = ART / "parts" / ITEM, ART / "parts" / "_old_gladiator_legs"
REDRAWN = ("pelvis", "thigh_f", "shin_f", "thigh_b", "shin_b")
ANKLE = {"f": (60.0, 89.0), "b": (36.0, 89.0)}  # reference pixels, read off the style key by eye
SHADE = 0.72                                    # the far leg
FOOT_CAP = 4.0                                  # radius of the round heel-and-ankle of a foot
H = W = 100


def clear_caches():
    for f in (doll.rig, doll.manifest, doll._part_image):
        f.cache_clear()


def undo():
    """The first cut's leg parts and a rig without feet. Nothing to do when the legs were never rebuilt."""
    if not (OLD / f"{ITEM}.json").exists():
        return False
    for f in OLD.glob("*.png"):
        shutil.copy2(f, DIR / f.name)
    shutil.copy2(OLD / f"{ITEM}.json", DIR / f"{ITEM}.json")
    for f in DIR.glob(f"{ITEM}_foot_*.png"):  # not the .import files: Godot keeps a texture's id there
        f.unlink()
    rig = json.loads((ART / "rig.json").read_text(encoding="utf-8"))
    for foot in ("foot_f", "foot_b"):
        rig["bones"].pop(foot, None)
        rig["slots"]["body_base"] = [b for b in rig["slots"]["body_base"] if b != foot]
    rig.pop("sole", None)
    (ART / "rig.json").write_text(dump_rig(rig), encoding="utf-8")
    clear_caches()
    return True


def backup():
    OLD.mkdir(exist_ok=True)
    (OLD / ".gdignore").write_text("")  # Godot does not import the kept parts
    man = doll.manifest(ITEM)
    for part in REDRAWN:
        shutil.copy2(DIR / man["parts"][part]["png"], OLD / man["parts"][part]["png"])
    shutil.copy2(DIR / f"{ITEM}.json", OLD / f"{ITEM}.json")


def unit(v):
    return v / np.linalg.norm(v)


def build():
    r = doll.rig()
    ox, oy = r["origin"]
    pos0, _ = doll.fk({})
    J = {j: np.array([ox + p[0], oy + p[1]], float) for j, p in pos0.items()}
    ank = {s: np.array(a) for s, a in ANKLE.items()}
    # the rest pose as the first cut draws it: its pixels, and which part owns each
    rest = np.zeros((H, W, 4), np.uint8); owner = np.full((H, W), "", object); zof = {}; placed = {}
    for z, m, part, p in doll.draws([doll.manifest(n) for n in WITH]):
        im = np.array(Image.open(ART / "parts" / m["item"] / p["png"]).convert("RGBA"))
        j = doll.part_joint(part, p)
        x0, y0 = int(round(J[j][0])) - p["pivot"][0], int(round(J[j][1])) - p["pivot"][1]
        ys, xs = np.nonzero(im[..., 3] > 0)
        rest[ys + y0, xs + x0] = im[ys, xs]; owner[ys + y0, xs + x0] = part; zof[part] = z; placed[part] = (im, x0, y0)
    op = rest[..., 3] > 0  # outline ink = the commonest colour on the silhouette's edge
    edge = op & ~(np.roll(op, 1, 0) & np.roll(op, -1, 0) & np.roll(op, 1, 1) & np.roll(op, -1, 1))
    cols, n = np.unique(rest[edge].reshape(-1, 4), axis=0, return_counts=True)
    ink = cols[n.argmax()]
    is_ink = lambda c: np.abs(c[:3].astype(int) - ink[:3].astype(int)).sum() < 30
    yy, xx = np.mgrid[0:H, 0:W]
    grid = np.stack([xx, yy], -1).astype(float)

    far_skin = ((xx <= 43) & (yy >= 68)) | ((xx <= 45) & (yy >= 72))  # far-thigh skin and outline that the first cut gave to the pelvis
    new = {}
    for side in "fb":
        hip, knee, an = J[f"thigh_{side}"], J[f"shin_{side}"], ank[side]
        chain = (owner == f"thigh_{side}") | (owner == f"shin_{side}")
        if side == "b":
            chain |= (owner == "pelvis") & far_skin
        a_t, a_s = unit(knee - hip), unit(an - knee)
        bis = unit(a_t + a_s)
        ys, xs = np.nonzero(chain)
        pts = np.stack([xs, ys], 1).astype(float)
        seg = np.where((pts - knee) @ bis <= 0, 0, np.where((pts - an) @ a_s <= 0, 1, 2))  # thigh, shin, foot
        names = [f"thigh_{side}", f"shin_{side}", f"foot_{side}"]
        ends = [(hip, knee), (knee, an), (an, None)]
        zs = [zof[f"thigh_{side}"], zof[f"shin_{side}"], zof[f"shin_{side}"] + doll.Z_PER_BONE]
        for k in range(3):
            mine = np.zeros((H, W), bool); mine[ys[seg == k], xs[seg == k]] = True
            img = np.zeros((H, W, 4), np.uint8); img[mine] = rest[mine]
            src = [(x, y) for y, x in zip(*np.nonzero(mine)) if not is_ink(rest[y, x])]
            j0, j1 = ends[k]
            if j1 is None:  # a foot: a round heel about the ankle
                add = (xx - j0[0]) ** 2 + (yy - j0[1]) ** 2 <= FOOT_CAP ** 2
            else:  # a capsule from joint to joint, as wide as the limb is on its own pixels
                a = unit(j1 - j0); nrm = np.array([-a[1], a[0]]); L = np.linalg.norm(j1 - j0)
                pm = np.stack(np.nonzero(mine)[::-1], 1).astype(float)
                s, u = (pm - j0) @ a, (pm - j0) @ nrm
                mid = (s > L * 0.25) & (s < L * 0.75)
                lo, hi = np.percentile(u[mid], 5), np.percentile(u[mid], 95)
                rad, off = (hi - lo) / 2 + 0.5, (hi + lo) / 2
                add = np.zeros((H, W), bool)
                for c in (j0 + nrm * off, j1 + nrm * off):
                    add |= (xx - c[0]) ** 2 + (yy - c[1]) ** 2 <= rad * rad
                s, u = (grid - j0) @ a, (grid - j0) @ nrm - off
                add |= (s >= 0) & (s <= L) & (np.abs(u) <= rad)
                print(f"{names[k]}: {L:.1f} px long, {hi - lo + 1:.1f} px wide")
            fills = []
            for y, x in zip(*np.nonzero(add & ~mine)):
                o = owner[y, x]
                if o in names:            # the same leg: share the art, so the rest pose does not change
                    img[y, x] = rest[y, x]
                elif o and zof[o] > zs[k]:  # hidden behind another part at rest: free to fill
                    fills.append((x, y))
                # outside the figure, or in front of another part at rest: stays empty, or the rest pose would change
            if fills and src:
                sa = np.array(src, float)
                for x, y in fills:
                    d = sa - (x, y)
                    d = np.abs(d).sum(1) if j1 is None else np.abs(d @ nrm) * 3 + np.abs(d @ a)  # same band across the limb first
                    sx, sy = src[int(d.argmin())]
                    img[y, x] = rest[sy, sx]
                m2 = img[..., 3] > 0
                for x, y in fills:  # outline the new edge
                    if not (m2[y - 1, x] and m2[y + 1, x] and m2[y, x - 1] and m2[y, x + 1]):
                        img[y, x] = ink
            new[names[k]] = (img, j0)

    man = json.loads((DIR / f"{ITEM}.json").read_text(encoding="utf-8"))
    pim, px0, py0 = placed["pelvis"]  # the pelvis without the far-thigh skin
    pim = pim.copy(); pim[far_skin[py0:py0 + pim.shape[0], px0:px0 + pim.shape[1]]] = 0
    Image.fromarray(pim).save(DIR / man["parts"]["pelvis"]["png"])
    rig = json.loads((ART / "rig.json").read_text(encoding="utf-8"))
    for name, (img, piv) in new.items():
        ys, xs = np.nonzero(img[..., 3] > 0)
        x0, x1, y0, y1 = int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())
        Image.fromarray(img[y0:y1 + 1, x0:x1 + 1]).save(DIR / f"{ITEM}_{name}.png")
        man["parts"][name] = {"png": f"{ITEM}_{name}.png", "pivot": [int(round(piv[0])) - x0, int(round(piv[1])) - y0], "size": [x1 - x0 + 1, y1 - y0 + 1]}
        if name.endswith("_b"):
            man["parts"][name]["shade"] = SHADE
        if name.startswith("foot"):
            shin = "shin" + name[4:]
            v = piv - J[shin]
            rig["bones"][name] = {"parent": shin, "turn": "pelvis", "offset": [float(v[0]), float(v[1])], "z": rig["bones"][shin]["z"] + 1}
            if name not in rig["slots"]["body_base"]:
                rig["slots"]["body_base"].append(name)
            low = xs[ys >= y1 - 1]  # the sole: the two lowest rows of the foot
            rig.setdefault("sole", {})[name] = {"heel": [float(low.min() + 0.5 - piv[0]), float(y1 + 1 - piv[1])],
                                                "toe": [float(low.max() + 0.5 - piv[0]), float(y1 + 1 - piv[1])]}
    (DIR / f"{ITEM}.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    (ART / "rig.json").write_text(dump_rig(rig), encoding="utf-8")
    clear_caches()
    return rest


def sheets(rest):
    """art/previews/rig/parts.png (the leg parts x8) and stress.png (extreme leg poses x4), to look at."""
    out = ART / "previews" / "rig"
    out.mkdir(parents=True, exist_ok=True)
    man = doll.manifest(ITEM)
    K, x = 8, 8
    sheet = Image.new("RGBA", (1000, 230), (176, 178, 196, 255))
    for part in ("pelvis", "thigh_f", "shin_f", "foot_f", "thigh_b", "shin_b", "foot_b"):
        im = Image.open(DIR / man["parts"][part]["png"]).convert("RGBA")
        sheet.alpha_composite(im.resize((im.width * K, im.height * K), Image.NEAREST), (x, 8)); x += im.width * K + 16
    sheet.convert("RGB").save(out / "parts.png")
    doll.leg_stress_sheet(doll.loadout("gladiator")).convert("RGB").save(out / "stress.png")
    ox, oy = doll.rig()["origin"]
    now = np.array(doll.compose([doll.manifest(n) for n in WITH], {}, size=(W, H), origin=(ox, oy), shade=False))
    print("rest-pose pixels that differ from the first cut (far-leg shade left out):", int((now != rest).any(-1).sum()))


def main():
    if "--undo" in sys.argv:
        print("first cut's legs restored" if undo() else "nothing to undo")
        return
    if "foot_f" in doll.manifest(ITEM)["parts"]:
        undo()  # already rebuilt: start again from the kept first cut
    else:
        backup()  # a fresh cut
    sheets(build())


if __name__ == "__main__":
    main()

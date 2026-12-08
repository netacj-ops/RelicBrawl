"""Cut the weapons or off-hands of a reference sheet into single-sprite items (PLAN §2.2).

  python tools/art/cut_sheet.py art/cuts/weapons_katana.json [--labels OUT.png] [--preview OUT.png]

Spec: {"src": sheet, "art_source": "...", "colours": 18, "slot": "main" or "off", "class": "katana",
       "items": {"katana_t1": {"box": [x0, y0, x1, y1], "grip": [x, y], "tip": [x, y], "grip2": [x, y],
                               "trail": [0.35, 1.0], "name": "Rusty katana"}}}
box holds the whole item and nothing else (corners included). grip = where the hand holds it (the sprite's
pivot); tip = the far end of the blade or head; grip2 = the near hand's place on a two-handed weapon; trail =
the part of the grip-to-tip line that draws the swing streak. A weapon is turned ("rot") so it sits in the
hand at the same angle as its class's lead warrior holds his own (art/warriors.json: classes.rest_angle);
an off-hand keeps the sheet's angle unless the spec gives "rot".
"""
import argparse, json, math, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll, cut_doll

ART, ROOT = doll.ART, doll.ROOT


def cut(spec_path, labels_out=None, preview_out=None):
    spec = json.loads(pathlib.Path(spec_path).read_text(encoding="utf-8"))
    rgb, opaque, ink, q, pal = cut_doll.quantize(spec["src"], spec)
    h, w = opaque.shape
    slot, cls = spec["slot"], spec.get("class")
    reg = json.loads((ART / "warriors.json").read_text(encoding="utf-8"))
    rest = reg["classes"].get(cls, {}).get("rest_angle") if slot == "main" else None
    assert slot != "main" or rest is not None, f"cut the {cls} lead warrior's weapon (with a tip) and run registry.py first"
    taken = np.zeros((h, w), bool)
    for item, e in spec["items"].items():
        x0, y0, x1, y1 = e["box"]
        m = np.zeros((h, w), bool)
        m[y0:y1 + 1, x0:x1 + 1] = True
        m &= opaque
        assert m.any(), f"{item}: nothing in box {e['box']}"
        assert not (m & taken).any(), f"{item}: its box overlaps another item's"
        taken |= m
        ys, xs = np.nonzero(m)
        bx0, by0, bx1, by1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        crop = np.where(m[by0:by1, bx0:bx1, None], q[by0:by1, bx0:bx1], 0).astype(np.uint8)
        gx, gy = e["grip"]
        meta = {k: e[k] for k in ("tip", "grip2", "trail") if k in e}
        meta.update({k: v for k, v in (("class", cls), ("set", spec.get("set")), ("name", e.get("name")), ("rarity", e.get("rarity"))) if v})
        if "rot" in e:
            meta["rot"] = e["rot"]
        elif slot == "main":
            tx, ty = e["tip"]
            meta["rot"] = round(rest - math.degrees(math.atan2(ty - gy, tx - gx)), 1)
        cut_doll.write_item(item, slot, {slot: (crop, (gx - bx0, gy - by0), (bx0, by0))}, spec, pal, meta)
    left = opaque & ~taken
    print(f"{spec_path}: {len(spec['items'])} {slot} items cut" + (f", {int(left.sum())} opaque pixels in no box" if left.any() else ""))
    if labels_out:
        s = 8
        img = Image.fromarray(q, "RGBA").resize((w * s, h * s), Image.NEAREST)
        bg = Image.new("RGBA", img.size, (120, 120, 130, 255)); bg.alpha_composite(img)
        d = ImageDraw.Draw(bg)
        for g in range(0, max(w, h) + 1, 10):
            d.line([(g * s, 0), (g * s, h * s)], fill=(255, 255, 255, 70)); d.line([(0, g * s), (w * s, g * s)], fill=(255, 255, 255, 70))
            d.text((g * s + 1, 1), str(g), fill=(255, 255, 0)); d.text((1, g * s + 1), str(g), fill=(255, 255, 0))
        for item, e in spec["items"].items():
            x0, y0, x1, y1 = e["box"]
            d.rectangle([x0 * s, y0 * s, (x1 + 1) * s, (y1 + 1) * s], outline=(0, 255, 255))
            d.text((x0 * s + 2, y0 * s - 11 if y0 > 2 else y0 * s + 2), item, fill=(0, 255, 255))
            for k, c in (("grip", (255, 0, 0)), ("tip", (0, 255, 0)), ("grip2", (255, 0, 255))):
                if k in e:
                    x, y = e[k]
                    d.rectangle([x * s, y * s, x * s + s - 1, y * s + s - 1], outline=c, width=2)
        bg.save(labels_out)
    if preview_out:  # each item in the lead warrior's hand, in the stress poses
        lead = reg["warriors"][reg["classes"][cls]["lead"] if cls else "gladiator"]
        body = [n for n in lead["full"] if doll.manifest(n)["slot"] != slot and not (slot == "main" and reg["classes"][cls]["two_hand"] and doll.manifest(n)["slot"] == "off")]
        rows = [(item, [doll.manifest(n) for n in body + [item]]) for item in spec["items"]]
        doll.stress_sheet(rows).save(preview_out)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("spec"); ap.add_argument("--labels"); ap.add_argument("--preview")
    a = ap.parse_args()
    cut(a.spec, a.labels, a.preview)

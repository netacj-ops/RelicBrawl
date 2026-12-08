"""Build and check the art registries from what is cut in art/parts (PLAN §2.2):
  art/warriors.json  every warrior: weapon class, fighting style, and the items of the full and the bare loadout
  art/items.json     every cut item: slot, set, parts, source
Run it after any cut. It fails when a manifest is broken; --strict also fails when a warrior lacks items.

  python tools/art/registry.py [--strict]
"""
import json, math, pathlib, sys
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll, pose_prompts as pp

ART = doll.ART
ARMOUR = ("helmet", "body", "legs")


def weapon_angle(part):
    """Clockwise angle (degrees) from the grip to the tip as the weapon is held at rest."""
    dx, dy = part["tip"][0] - part["pivot"][0], part["tip"][1] - part["pivot"][1]
    return math.degrees(math.atan2(dy, dx)) + part.get("rot", 0.0)


def main(strict=False):
    rig = doll.rig()
    items, errors, missing = {}, [], []
    for d in sorted(p for p in (ART / "parts").iterdir() if p.is_dir() and not p.name.startswith("_")):  # _old_gladiator_legs: a kept copy, not an item
        f = d / f"{d.name}.json"
        if not f.exists():
            errors.append(f"{d.name}: no manifest")
            continue
        m = json.loads(f.read_text(encoding="utf-8"))
        if m["slot"] not in rig["slots"]:
            errors.append(f"{d.name}: unknown slot {m['slot']}")
            continue
        for part, p in m["parts"].items():
            joint = p.get("bone", part)
            if joint not in rig["slots"][m["slot"]]:
                errors.append(f"{d.name}: part {part} is not in slot {m['slot']}")
            png = d / p["png"]
            if not png.exists():
                errors.append(f"{d.name}: {p['png']} is missing")
            elif list(Image.open(png).size) != p["size"]:
                errors.append(f"{d.name}: {p['png']} is not {p['size']}")
            for k in ("tip", "grip2"):
                if k in p and not (0 <= p[k][0] < p["size"][0] and 0 <= p[k][1] < p["size"][1]):
                    errors.append(f"{d.name}: {k} {p[k]} is outside the sprite")
        items[d.name] = {"slot": m["slot"], "parts": sorted(m["parts"]), "art_source": m["art_source"],
                         **{k: m[k] for k in ("class", "set", "name", "rarity", "hides_hair") if k in m}}
    leads = json.loads((ART / "anims" / "timings.json").read_text(encoding="utf-8"))["leads"]
    warriors = {}
    for w, (_, cls, _, weapon, off, _, _) in pp.WARRIORS.items():
        have = lambda n: n if n in items else None
        e = {"class": cls, "two_hand": cls in pp.TWO, "weapon": weapon, "off_hand": off, "style": pp.STYLE[w],
             "full": [n for n in (w, f"{w}_main", f"{w}_off") if n in items],
             "bare": have(f"bare_{w}"), "hair": have(f"hair_{w}"),
             "armour": {s: f"{w}_{s}" for s in ARMOUR if f"{w}_{s}" in items},
             "main": have(f"{w}_main"), "off": have(f"{w}_off"), "anims": w, "anims_fallback": leads[cls]}
        want = [w, f"{w}_main", f"bare_{w}"] + ([f"{w}_off"] if off else [])
        missing += [f"{w}: {n} is not cut" for n in want if n not in items]
        if not e["armour"] and w in items:
            missing.append(f"{w}: no armour overlay items")
        if e["main"] and "tip" not in doll.manifest(e["main"])["parts"]["main"]:
            missing.append(f"{w}: {e['main']} has no tip (no weapon trail, no two-hand grip)")
        warriors[w] = e
    classes = {}
    for cls, lead in leads.items():
        m = warriors[lead]["main"]
        p = doll.manifest(m)["parts"]["main"] if m else {}
        classes[cls] = {"lead": lead, "two_hand": cls in pp.TWO, "rest_angle": round(weapon_angle(p), 1) if "tip" in p else None,
                        "weapons": sorted(n for n, i in items.items() if i["slot"] == "main" and i.get("class") == cls)}
    (ART / "warriors.json").write_text(json.dumps({
        "_note": "Written by tools/art/registry.py from art/parts; do not edit by hand. full = the warrior as drawn; bare + hair + armour + main + off = the same warrior as separate loot items. anims = the warrior's own animation library (art/anims/<name>); with another weapon class he uses that class's lead warrior's library (anims_fallback of a warrior of that class).",
        "warriors": warriors, "classes": classes}, indent=1) + "\n", encoding="utf-8")
    (ART / "items.json").write_text(json.dumps({
        "_note": "Written by tools/art/registry.py: every cut item in art/parts.", "items": items}, indent=1) + "\n", encoding="utf-8")
    doll.warriors.cache_clear()
    by_slot = {}
    for i in items.values():
        by_slot[i["slot"]] = by_slot.get(i["slot"], 0) + 1
    print(f"{len(items)} items {by_slot}; {sum(1 for w in warriors.values() if w['full'])} of {len(warriors)} warriors cut")
    for line in errors + missing:
        print("  " + line)
    return 1 if errors or (strict and missing) else 0


if __name__ == "__main__":
    sys.exit(main("--strict" in sys.argv))

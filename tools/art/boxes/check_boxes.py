"""The box gate (FEEL_SPEC_v2 2.7): are the committed sidecars in content/boxes/ true to the drawings?

  python tools/art/boxes/check_boxes.py            every sidecar; exit 1 on any failure

Fails on: a sidecar that is not a fresh bake of today's art and fix file (bake.py --check, which also catches a stale
art_hash); a drawing that fails the art gate and is not listed in the fix file, or is listed and has become clean; an
ACTIVE drawing with no blade; a fitted blade on an ACTIVE drawing that does not lie on drawn steel or is longer than the weapon; a hurt
capsule whose end is more than OFF art px from the body. Prints, and does not fail on: body cover per anim (bake.py's
table), which anims are steady and which stay on the fixed boxes, and how far today's typed hitbox centres sit from the
baked blade (what moving a move to "src": "blade" will change).
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import bake as B  # noqa: E402

OFF = 3          # art px a capsule end may sit off the hurtable drawing
ON_STEEL = 0.8   # share of a fitted blade's length that must lie within 3 px of steel-coloured pixels


def check(fighter):
    bad = []
    man, d = B.load(fighter)
    side = json.loads((B.OUT / f"{fighter}.json").read_text("utf-8"))
    fixp = B.FIX / f"{fighter}.json"
    fix = json.loads(fixp.read_text("utf-8")).get("anims", {}) if fixp.exists() else {}
    key = B.STEEL[fighter]
    ax, fy = man["anchor"][0], B.feet_row(man)
    if side["art_hash"] != B.art_hash(man, d, side["anims"]):
        bad.append("art_hash is stale: the drawings or their timing changed since the bake")
    listed, loose = [], 0
    for name, a in side["anims"].items():
        ma = man["anims"][name]
        for i, arr in enumerate(B.cells(man, d, name)):
            who = f"{name} f{i:02d}"
            f = fix.get(name, {}).get(f"f{i:02d}", {})
            gate = B.art_gate(arr, man)
            if gate and "gate" not in f:
                bad.append(f"{who}: art gate: {', '.join(gate)}")
            elif gate:
                listed.append(f"{who} ({', '.join(gate)})")
            elif "gate" in f:
                bad.append(f"{who}: listed as failing the art gate in {fixp.name}, but it is clean now: drop the entry")
            if a["static"]:
                continue
            cell = a["cells"][i]
            blade = cell["blade"]
            if B.is_active(ma, i) and blade is None:
                bad.append(f"{who}: ACTIVE drawing with no blade")
            if blade is not None and "blade" not in f:
                steel = B._grey(arr, *key["grow"])
                far = ndimage.distance_transform_edt(~steel)
                n = max(int(math.hypot(blade[2] - blade[0], blade[3] - blade[1])), 1)
                on = 0
                for k in range(n + 1):
                    x, y = blade[0] + (blade[2] - blade[0]) * k / n + ax, blade[1] + (blade[3] - blade[1]) * k / n + fy
                    yy, xx = min(max(int(round(y)), 0), arr.shape[0] - 1), min(max(int(round(x)), 0), arr.shape[1] - 1)
                    on += far[yy, xx] <= 3
                if on / (n + 1) < ON_STEEL and not B.is_active(ma, i):
                    loose += 1                           # off the swing a blade across his body is half hidden: counted, not failed
                elif on / (n + 1) < ON_STEEL:
                    bad.append(f"{who}: only {on / (n + 1):.0%} of the blade lies on drawn steel")
                if n > key["long"] + 1:
                    bad.append(f"{who}: the blade is {n} px, longer than the weapon ({key['long']})")
            if cell["hurt"] and "hurt" not in f:
                mask = B.hurt_mask(arr, B.blade_in(man, name, i, arr, key))
                far = ndimage.distance_transform_edt(~mask)
                for row in cell["hurt"]:
                    for x, y in (row[0:2], row[2:4]):
                        yy, xx = min(max(y + fy, 0), arr.shape[0] - 1), min(max(x + ax, 0), arr.shape[1] - 1)
                        if far[yy, xx] > OFF + B.GROUP:   # a pose group's median may sit GROUP off its own drawing
                            bad.append(f"{who}: {side['parts'][row[4]]} capsule end ({x},{y}) is {far[yy, xx]:.0f} px off the body")
    steady = [n for n, a in side["anims"].items() if a["static"]]
    fixed = [n for n in man["anims"] if n not in side["anims"]]
    print(f"\n{fighter}: {len(side['anims']) - len(steady)} anims follow the drawing.")
    print(f"  steady (one set): {', '.join(steady)}")
    print(f"  fixed (today's boxes): {', '.join(fixed)}")
    print(f"  art-gate failures listed in {fixp.name} ({len(listed)}): {'; '.join(listed) or 'none'}")
    print(f"  blades off the swing that sit loosely on the steel (not failed): {loose}")
    moves = json.loads((B.ROOT / "content/fighters" / f"{fighter}.json").read_text("utf-8"))["moves"]
    moves = json.loads((B.ROOT / f"content/moves/{moves}.json").read_text("utf-8"))["moves"]
    print("  today's typed hitbox centres, art px from the baked blade (worst frame of each move; 0 = on it):")
    out = []
    for name, mv in moves.items():
        if name not in side["anims"] or name.startswith("_"):
            continue
        a, worst = side["anims"][name], 0.0
        for hb in mv.get("hitboxes", []):
            for t in range(hb["from"], hb["to"] + 1):
                cell = a["cells"][max(k for k, at in enumerate(a["at"]) if at <= t)]
                if cell["blade"] is None:
                    continue
                for kx, ky in (("x", "y"), ("x2", "y2")):
                    if kx in hb:
                        worst = max(worst, float(B.seg_dist(np.array([2.0 * hb[kx]]), np.array([2.0 * hb[ky]]), cell["blade"])[0]))
        out.append(f"{name} {worst:.0f}")
    print("    " + ", ".join(out))
    for line in bad:
        print(f"  FAIL {fighter} {line}")
    return len(bad)


if __name__ == "__main__":
    stale = B.main(["--check"])
    n = sum(check(p.stem) for p in sorted(B.OUT.glob("*.json")) if json.loads(p.read_text("utf-8"))["version"] == B.VERSION and (B.ROOT / "art/frames" / p.stem).exists())
    print(f"\ncheck_boxes: {n} failures" + (", and a sidecar is not a fresh bake" if stale else ""))
    sys.exit(1 if n or stale else 0)

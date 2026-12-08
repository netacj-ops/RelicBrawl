"""Plan every warrior's drawn-frame sheets (PLAN §2.4): pack his moves into 8-figure sheets, write the image
prompts and the spec that tools/art/frames.py cuts them by.

  python tools/art/frame_prompts.py                   # all warriors: specs, requests, and a cost summary
  python tools/art/frame_prompts.py gladiator --show   # print one warrior's prompts

Reads the move breakdowns in art/frames/moves/ (<class>.json, common.json, grab.json, warriors.json) and the
warrior designs and styles in tools/art/pose_prompts.py. Writes art/frames/specs/<warrior>.json and
art/frames/requests.json (one Higgsfield request per sheet; sheet -> job ids go in art/frames/jobs.json when
they are made). A sheet lands in art/reference/frames/<warrior>_<sheet>.png.
"""
import argparse, json, pathlib
from pose_prompts import WARRIORS, STYLE, TWO

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOVES = ROOT / "art/frames/moves"
PER_SHEET, GRID = 8, [4, 2]
CREDITS = 1.0            # GPT Image 2.6, 1k, medium, per sheet (2026-12-07)
ATTACKS = ["jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair"]
REF = {"gladiator": "art/reference/gladiator/concept_b_native.png"}
TITLE = {"jab1": "JAB 1", "jab2": "JAB 2", "jab3": "JAB 3", "ftilt": "FORWARD TILT", "utilt": "UP TILT", "dtilt": "DOWN TILT", "dash_attack": "DASH ATTACK",
         "fsmash": "FORWARD SMASH", "usmash": "UP SMASH", "dsmash": "DOWN SMASH", "nair": "NEUTRAL AIR", "fair": "FORWARD AIR", "bair": "BACK AIR",
         "uair": "UP AIR", "dair": "DOWN AIR", "fthrow": "FORWARD THROW", "bthrow": "BACK THROW", "uthrow": "UP THROW", "dthrow": "DOWN THROW"}


def load(name):
    return json.loads((MOVES / f"{name}.json").read_text(encoding="utf-8"))


def moves_of(w):
    """Every move of a warrior, in the order the sheets are packed: (name, move)."""
    cls = WARRIORS[w][1]
    own = load("warriors")["warriors"][w]
    klass, common, grab = load(cls)["moves"], load("common")["moves"], load("grab")["moves"]
    out = [("idle", own["idle"]), ("walk", common["walk"]), ("run", common["run"]), ("taunt", own["taunt"]), ("victory", own["victory"])]
    out += [(a, own.get("overrides", {}).get(a, klass[a])) for a in ATTACKS]
    out += [(n, m) for n, m in common.items() if n not in ("walk", "run")] + list(grab.items())
    return out


def pack(moves):
    """Sheets of up to 8 figures, never splitting a move. Long moves first; short ones fill the gaps."""
    sheets = []
    for name, m in sorted(moves, key=lambda x: -len(x[1]["frames"])):   # stable: equal lengths keep their order
        n = len(m["frames"])
        assert n <= PER_SHEET, f"{name}: {n} frames do not fit a sheet"
        for s in sheets:
            if sum(len(x[1]["frames"]) for x in s) + n <= PER_SHEET:
                s.append((name, m)); break
        else:
            sheets.append([(name, m)])
    return sheets


def prompt(w, sheet):
    job, cls, design, weapon, off, _, _ = WARRIORS[w]
    two = cls in TWO
    hold = (f"He holds the {weapon} in both hands" if two else
            f"He always holds the {weapon} in his far-side hand (the arm further from the viewer)" + (f" and the {off} on his near-side arm" if off else " and his near-side hand is empty"))
    n = sum(len(m["frames"]) for _, m in sheet)
    if len(sheet) == 1:
        name, m = sheet[0]
        what = f"ONE animation of the warrior from the reference image: {TITLE.get(name, name.replace('_', ' ').upper())}, {m['motion'].rstrip('.')}. It is drawn as {n} consecutive animation frames"
    else:
        what = f"{len(sheet)} short animations of the warrior from the reference image, one after another, {n} frames in all"
    lines, k = [], 1
    for name, m in sheet:
        if len(sheet) > 1:
            lines.append(f"{TITLE.get(name, name.replace('_', ' ').upper())} ({m['motion'].rstrip('.')}):")
        for f in m["frames"]:
            lines.append(f"frame {k}: {f['pose'].rstrip('.')}."); k += 1
        if m.get("loop"):
            lines.append("(this animation loops: its last frame leads back into its first)")
    empty = f" Draw only {n} figures; leave the last {PER_SHEET - n} cell{'s' if PER_SHEET - n > 1 else ''} of the grid empty." if n < PER_SHEET else ""
    return (f"Pixel-art sprite sheet for a 2D side-view platform fighting game: {what}, in a clean grid of {GRID[0]} columns and {GRID[1]} rows on a plain flat light grey background, "
            f"read left to right, top row then bottom row.{empty} " + " ".join(lines) +
            f" He faces right in every frame, a strict side view, camera locked. Keep his exact design in every frame: {design}, the {weapon}" + (f" and the {off}" if off else "") +
            f", the same colours, the same body proportions and the same pixel-art style with dark outlines as the reference. {hold}. His fighting style: {STYLE[w]}; every pose shows that style. "
            "Clear, dynamic, readable poses with weight and a strong line of action, like key frames drawn by a lead animator. "
            "His near leg and far leg are always two separate legs with a clear gap between them, each with a visible knee and foot. Every figure is the same size, full body, "
            "standing on the same ground line unless the pose is in the air, each centred in its own cell with empty space around it. A small frame number under each figure. "
            "No other text, no shadows, no motion blur, no slash effects, no other characters, no background detail.")


def plan(w):
    job, cls = WARRIORS[w][0], WARRIORS[w][1]
    sheets = pack(moves_of(w))
    spec = {"_note": "Drawn-frame sheets (PLAN 2.4). Written by tools/art/frame_prompts.py; tools/art/frames.py cuts the sheets into art/frames/%s/." % w,
            "warrior": w, "ref": REF.get(w, f"art/reference/native/warrior_{w}.png"), "class": cls, "px": 3.4, "sheets": {}}
    reqs = []
    for i, sheet in enumerate(sheets):
        sname = "s%02d_%s" % (i + 1, "_".join(n for n, _ in sheet))[:60]
        anims, c = [], 0
        for name, m in sheet:
            k = len(m["frames"])
            a = {"name": name, "cells": list(range(c, c + k)), "anchor": m.get("anchor", "body")}
            if all("role" in f for f in m["frames"]):
                a["roles"] = [f["role"] for f in m["frames"]]
            for key in ("len", "loop", "air", "active"):
                if key in m and m[key] not in (False, None):
                    a[key] = m[key]
            anims.append(a); c += k
        spec["sheets"][sname] = {"src": f"art/reference/frames/{w}_{sname}.png", "grid": GRID, "anims": anims}
        reqs.append({"warrior": w, "sheet": sname, "frames": c, "params": {"model": "gpt_image_2_6", "quality": "medium", "resolution": "1k", "aspect_ratio": "16:9",
                                                                              "medias": [{"value": job, "role": "image_references"}], "prompt": prompt(w, sheet)}})
    return spec, reqs


def check(w, spec):
    """Every move is planned once and its timing fits the move data."""
    import frames
    t = json.loads((ROOT / "art/anims/timings.json").read_text(encoding="utf-8"))["classes"][spec["class"]]
    seen, problems = [], []
    for s in spec["sheets"].values():
        for a in s["anims"]:
            seen.append(a["name"])
            try:
                _, _, pr = frames.timing(a, len(a["cells"]), t.get(a["name"], {}))
            except AssertionError as e:
                pr = [str(e)]
            problems += [f"{w}/{a['name']}: {p}" for p in pr]
    assert len(seen) == len(set(seen)), f"{w}: a move is planned twice"
    missing = [a for a in ATTACKS + ["idle", "walk", "run", "taunt", "victory"] if a not in seen]
    return problems + [f"{w}: no {a}" for a in missing]


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("warriors", nargs="*"); ap.add_argument("--show", action="store_true")
    a = ap.parse_args()
    all_reqs, problems, rows = [], [], []
    for w in a.warriors or list(WARRIORS):
        spec, reqs = plan(w)
        problems += check(w, spec)
        (ROOT / f"art/frames/specs/{w}.json").write_text(json.dumps(spec, indent=1) + "\n", encoding="utf-8")
        all_reqs += reqs
        rows.append((w, len(reqs), sum(r["frames"] for r in reqs)))
        if a.show:
            for r in reqs:
                print(f"--- {r['sheet']} ({r['frames']} frames)\n{r['params']['prompt']}\n")
    if not a.warriors:
        for i, r in enumerate(all_reqs):
            r["index"] = i
        (ROOT / "art/frames/requests.json").write_text(json.dumps({"requests": all_reqs}, indent=1) + "\n", encoding="utf-8")
    for w, n, f in rows:
        print(f"{w}: {n} sheets, {f} frames, {n * CREDITS:g} credits")
    print(f"total: {sum(r[1] for r in rows)} sheets, {sum(r[2] for r in rows)} frames, {sum(r[1] for r in rows) * CREDITS:g} credits at 1k")
    for p in problems:
        print("PROBLEM", p)
    raise SystemExit(1 if problems else 0)

"""build_dyn.py: the dynamic effects' sheets -> art/fx/dyn/*.png and art/fx/dyn/fx.json (docs: handoff dynamic_fx).

The owner: "we need the best dynamic effects". Every sheet is real frames in the game's pixel size, code-drawn on
pixelfx's core (https://github.com/patch-gg/pixelfx, MIT; art/fx/CREDITS_pixelfx.txt) by this folder's own effect
files (fx/*.js) through render.mjs: no frame is scaled or turned in the game. A sheet's rows are directions
(`rows`), each `vars` times over with another seed: row = var * rows + direction. Alpha is cut at 50% like every
other pixelfx sheet here. Needs Node 18+ and PIXELFX_DIR (default C:/Users/netac/pixelfx).

  python -B tools/art/fx/dyn/build_dyn.py            all sheets
  python -B tools/art/fx/dyn/build_dyn.py sample D   contact sheets only, into folder D (nothing in art/ changes)
"""
import json
import math
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[3]
OUT = ROOT / "art/fx/dyn"
TICKS = 2
# the weapons' ramps, dark to light, six steps; the last is the white heart
RAMPS = {
    "bronze": "#5a3414,#96601e,#cf9330,#f0c860,#fff0b8,#ffffff",   # the Gladiator's short sword and shield rim
    "steel": "#2e3a52,#52688c,#86a2c8,#bcd2ea,#e6f0fa,#ffffff",    # the Ronin's katana: cold
    "silver": "#3c3c44,#6c6c78,#a0a0aa,#cfcfd6,#f0f0f2,#ffffff",   # the Knight's longsword: plain bright steel
    "flint": "#4a2c22,#84503a,#b8866a,#dcc0a4,#f4e8d8,#ffffff",    # the Warchief's axes: stone, bone and ochre
    "iron": "#3a2a26,#74402a,#b86a30,#e8a04c,#ffe0a0,#ffffff",     # the Jarl's long axe: dark iron, struck hot
    "wood": "#3a2418,#6e4426,#a4703e,#d2a468,#f0dcb0,#ffffff",     # the Shaolin's staff: warm wood
    "dull": "#4e4a48,#7a7470,#a8a29c,#d0cac2,#ece8e0,#ffffff",     # a boot, a pommel, a body: no metal
}
LOOKS = {"bronze": "cut", "steel": "cut", "silver": "cut", "flint": "chop", "iron": "chop", "wood": "chop", "dull": "thud"}
LENS = [5, 9, 14, 19, 25, 32]          # the mark's half length in art px, by the blow's size step 0..5
AIMS = [-90, -45, 0, 45, 90]           # a mark's and a spray's rows as Effects.row() counts them: straight up to straight down
VARS = 3
GROUNDS = ["billow", "powder", "grit", "splash", "soft"]
ACTS = ["land", "slam", "jump", "dash"]


def jobs():
    """name -> {rows: [[job, ...] per row], hold, alpha, use}; a job is (fx, opts)."""
    s = {}
    for mat, kind in LOOKS.items():
        for size, ln in enumerate(LENS):
            rows = [("hit", {"kind": kind, "len": ln, "palette": RAMPS[mat].split(","), "angle": math.radians(a), "seed": 3})
                    for a in AIMS]   # one seed: a mark's seed only tilts it a hair; the spray carries the variety
            s[f"mark_{mat}_{size}"] = dict(rows=rows, n=5, vars=1, hold=1, alpha=1.0, anchor="origin",
                                           use=f"a hit's mark, {mat}, size step {size}: rows by the blow's elevation")
    for m in range(4):
        nv = VARS if m < 2 else 2
        rows = [("spray", {"aim": math.radians(a), "amount": m, "seed": 1 + v}) for v in range(nv) for a in AIMS]
        s[f"spray_{m}"] = dict(rows=rows, n=5, vars=nv, hold=0, alpha=1.0, anchor="origin",
                               use=f"sparks thrown along a blow, amount {m}: rows by its elevation, greys the view tints")
    for size, r in enumerate([5, 8, 12]):
        rows = [("air", {"r": r, "seed": 1 + v}) for v in range(VARS)]
        s[f"trail_{size}"] = dict(rows=rows, n=1, vars=VARS, hold=0, alpha=0.42, anchor="origin",
                                  use=f"a launch's smoke, size step {size} by his speed")
    for g in GROUNDS:
        for act in ACTS:
            rows = [("ground", {"shape": g, "act": act, "seed": 1 + v}) for v in range(2)]
            s[f"gnd_{g}_{act}"] = dict(rows=rows, n=1, vars=2, hold=0, alpha=0.6, anchor="origin",
                                       use=f"{g} floor, {act}: near-white, the view tints it to the stage")
    return s


def render(sheets, tmp):
    todo, k = [], 0
    for name, sh in sheets.items():
        sh["dirs"] = []
        for fx, opts in sh["rows"]:
            d = pathlib.Path(tmp) / f"{k:04d}"
            k += 1
            todo.append({"fx": fx, "out": str(d), "opts": opts})
            sh["dirs"].append(d)
    jf = pathlib.Path(tmp) / "jobs.json"
    jf.write_text(json.dumps(todo), encoding="utf-8")
    env = {**os.environ}
    env.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    r = subprocess.run(["node", str(HERE / "render.mjs"), str(jf)], capture_output=True, text=True, env=env)
    assert r.returncode == 0, r.stdout[-400:] + r.stderr[-1200:]


def cut(a):
    """Binary alpha, as the other sheets: a pixel is there or not."""
    a = a.copy()
    on = a[..., 3] >= 128
    a[~on] = 0
    a[..., 3][on] = 255
    return a


def assemble(sh):
    rows, ox, oy = [], 0, 0
    for d in sh["dirs"]:
        meta = json.loads((d / "meta.json").read_text())
        ox, oy = meta["origin"]
        rows.append([cut(np.array(Image.open(f).convert("RGBA"))) for f in sorted((d / "frames").glob("*.png"))])
    n = max(max((i for i, a in enumerate(r) if a[..., 3].any()), default=0) for r in rows) + 1   # cells with anything in them
    union = np.any([a[..., 3] > 0 for r in rows for a in r[:n]], axis=0)
    ys, xs = np.nonzero(union)
    x0, x1, y0, y1 = min(xs.min(), ox), max(xs.max(), ox) + 1, min(ys.min(), oy), max(ys.max(), oy) + 1
    img = np.concatenate([np.concatenate([a[y0:y1, x0:x1] for a in r[:n]], axis=1) for r in rows], axis=0)
    e = {"cell": [int(x1 - x0), int(y1 - y0)], "frames": int(n), "ticks": TICKS, "anchor": [int(ox - x0), int(oy - y0)],
         "rows": sh["n"], "vars": sh["vars"], "hold_cell": sh["hold"], "alpha": sh["alpha"], "use": sh["use"],
         "source": "tools/art/fx/dyn (pixelfx core)"}
    return img, e


def contact(name, img, e, k=3, bg=(44, 48, 60)):
    im = Image.fromarray(img)
    back = Image.new("RGBA", im.size, bg + (255,))
    back.alpha_composite(im)
    return back.convert("RGB").resize((im.width * k, im.height * k), Image.NEAREST)


def main():
    sample = sys.argv[2] if len(sys.argv) > 2 and sys.argv[1] == "sample" else None
    only = sys.argv[3:] if sample else []
    sheets = {n: s for n, s in jobs().items() if not only or any(n.startswith(o) for o in only)}
    tmp = tempfile.mkdtemp(prefix="rb_dyn_")
    try:
        render(sheets, tmp)
        man = {}
        if not sample:
            if OUT.exists():
                for f in OUT.glob("*.png"):
                    f.unlink()
            OUT.mkdir(parents=True, exist_ok=True)
        for name, sh in sheets.items():
            img, e = assemble(sh)
            assert img.shape[1] == e["cell"][0] * e["frames"] and img.shape[0] == e["cell"][1] * e["rows"] * e["vars"], name
            if sample:
                pathlib.Path(sample).mkdir(parents=True, exist_ok=True)
                contact(name, img, e).save(pathlib.Path(sample) / f"{name}.png")
            else:
                Image.fromarray(img).save(OUT / f"{name}.png", optimize=True)
                man[name] = {"file": f"{name}.png", **e}
        if not sample:
            note = ("The dynamic effects' sheets (tools/art/fx/dyn/build_dyn.py). As art/fx/fx.json, and: `rows` directions, each "
                    "`vars` times with another seed (row = var * rows + direction). Code-drawn on pixelfx's core (MIT, ../CREDITS_pixelfx.txt).")
            (OUT / "fx.json").write_text(json.dumps({"_note": note, "fx": man}, indent=1) + "\n", encoding="utf-8", newline="\n")
            px = sum(e["cell"][0] * e["cell"][1] * e["frames"] * e["rows"] * e["vars"] for e in man.values())
            size = sum((OUT / e["file"]).stat().st_size for e in man.values())
            print(f"DYN OK {len(man)} sheets, {px / 1e6:.2f} M px ({px * 4 / 2**20:.1f} MiB as textures), {size / 1024:.0f} KiB of PNG")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()

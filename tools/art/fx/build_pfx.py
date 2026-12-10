"""build_pfx.py: every in-game effect sheet from pixelfx -> art/fx/<name>.png, fx.json, CREDITS_pixelfx.txt.

The owner: "use pixle fx on all fx", "those look great do that for the whole game". The effects are code-drawn by
pixelfx (https://github.com/patch-gg/pixelfx, MIT; its CREDITS.txt ships beside the sheets), rendered by
agent-sprite-forge's fx_pixelfx.py. Each sheet: pixelfx's 30 fps drawings cut where only faint specks are left, cropped
to the union of their pixels, 2 game frames a drawing. Greyscale sheets (brightest pixel white) are tinted by the view.
Needs PIXELFX_DIR (the pixelfx checkout) and Node 18+. Run: python -B tools/art/fx/build_pfx.py
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
FX = ROOT / "art/fx"
SRC = ROOT / "art/previews/fx/pfx"            # pixelfx's own renders (frames, sheet.json, fx.json, CREDITS.txt)
TOOL = pathlib.Path.home() / ".claude/plugins/cache/agent-sprite-forge/agent-sprite-forge/0.7.0/skills/generate2dsprite/scripts/fx_pixelfx.py"
EMBER = "#6e1a1a,#d2462a,#f5a03c,#ffe08a,#ffffff"          # the UI's ember.json, dark to light
GREY = "#2a2a2a,#555555,#808080,#aaaaaa,#d4d4d4,#ffffff"   # for the sheets the view tints
SAND = "#4e4436,#6e604e,#a89478,#d4c3a2,#efe4c8"
STORM = "#2e2070,#6a52e0,#a99cff,#dfe4ff,#ffffff"          # the UI's storm.json: the meteor hit
STEEL = "#3a4250,#7a8494,#b8c2d0,#e8eef6,#ffffff"          # metal on metal: clank, rebound, footstool
GOLD = "#6a4a18,#c08a30,#f0cc70,#fff2c8,#ffffff"           # the parry glint
GLINT = "#3a3070,#7a6ad0,#b8b0ff,#e4e0ff,#ffffff"          # pale blue-violet, like Ultimate's twinkle
TICKS = 2
# name: pixelfx id, ramp, snap to ember.json, more options, drawings kept, anchor (flash: the first drawing's centre,
#       pivot: pixelfx's own, the floor under the feet), half kept (None, "left": behind a right-facing fighter,
#       "right": into the screen), greyscale, what the view does with it
SPEC = {
    "hit_weak": ("impacts/hit-spark", "#5a5040,#a89a7a,#e8e0c8,#ffffff", False, {"height": 14}, 8, "flash", None, False,
                 "hit with kb under 60, or 0 damage: at the hit point"),
    "hit_medium": ("impacts/hit-spark", EMBER, True, {}, 12, "flash", None, False, "hit with kb 60 to 119: at the hit point"),
    "hit_strong": ("impacts/crit-hit", EMBER, True, {}, 18, "flash", None, False, "hit with kb 120 or more: at the hit point"),
    "hit_meteor": ("impacts/crit-hit", STORM, False, {}, 18, "flash", None, False,
                   "a hit tagged meteor, in place of the code-drawn one: at the hit point (new)"),
    "shield_ring": ("impacts/parry", GREY, False, {}, 20, "flash", None, True, "shield_hit: at the hit point"),
    "shield_break": ("impacts/crit-hit", GREY, False, {}, 22, "flash", None, True,
                     "shield_break, in place of the code-drawn flash: at the event point, tinted (new)"),
    "ko_burst": ("explosions/plasma-explosion", GREY, False, {"accent": ["#202020", "#505050", "#909090", "#d0d0d0",
                 "#ffffff"]}, 26, "flash", "right", True,
                 "ko: at the blast line, turned to point into the screen (drawn pointing right)"),
    "land_dust": ("impacts/heavy-landing", SAND, False, {"stone": "#6e604e"}, 26, "pivot", None, False,
                  "landing and bounce: at the feet"),
    "dash_dust": ("impacts/heavy-landing", SAND, False, {"stone": "#6e604e"}, 16, "pivot", "left", False,
                  "dash start and skid: at the back foot, flipped with facing (drawn for facing right)"),
    "ledge_catch": ("pickups/collect-burst", GREY, False, {}, 8, "flash", None, True,
                    "a ledge grab, from LEDGE_HANG's state_frame 1: at the ledge corner (greyscale: tint it or not)"),
    "fastfall_glint": ("pickups/collect-burst", GLINT, False, {}, 8, "flash", None, False,
              "a fast fall's start, in place of the code-drawn twinkle: at his chest, GLINT_UP above the feet (new)"),
    # the owner: "add edge slip and clanks and footstool all with pixlefx" (sample: tools/art/fx/fx_moves_sample.py)
    "clank": ("impacts/parry", STEEL, False, {}, 12, "flash", None, False, "clank: where the two hitboxes meet"),
    "rebound": ("impacts/hit-spark", STEEL, False, {"height": 8}, 6, "flash", None, False,
                "rebound: at the attacker's hitbox, after a clank"),
    "footstool_puff": ("impacts/heavy-landing", SAND, False, {"stone": "#6e604e"}, 14, "pivot", None, False,
                       "footstool: under the jumper's feet"),
    "footstool_hit": ("impacts/hit-spark", STEEL, False, {"height": 14}, 7, "flash", None, False,
                      "footstool: on the stooled fighter's head"),
    "edge_slip": ("impacts/heavy-landing", SAND, False, {"stone": "#6e604e"}, 18, "pivot", "right", False,
                  "edge slip (teeter fall): at the ledge corner, flipped with facing (drawn for facing right)"),
    "parry": ("pickups/collect-burst", GOLD, False, {}, 9, "flash", None, False, "parry: at the parrying fighter's chest"),
    "grab_catch": ("impacts/hit-spark", GREY, False, {"height": 10}, 6, "flash", None, True,
                   "grab: at the grab box, tinted with the grabber's colour"),
}


def render(name, pid, ramp, snap, opts):
    out = SRC / name
    if out.exists():
        shutil.rmtree(out)
    cmd = [sys.executable, str(TOOL), "render", "--id", pid, "--output-dir", str(out), "--ramp", ramp]
    if snap:
        cmd += ["--snap", str(ROOT / "tools/art/fx/ember.json")]
    if opts:
        cmd += ["--opts", json.dumps(opts)]
    r = subprocess.run(cmd, capture_output=True, text=True, env={**os.environ})
    assert r.returncode in (0, 4), f"{name}: {r.stdout[-300:]} {r.stderr[-300:]}"
    return out


def grey(a):
    l = a[..., :3].astype(float) @ [0.299, 0.587, 0.114]
    top = l[a[..., 3] > 0].max()
    a[..., :3] = np.clip(np.round(l * 255 / top), 0, 255)[..., None].astype(np.uint8)
    return a


def sheet(name, spec):
    pid, ramp, snap, opts, keep, mode, half, tint, use = spec
    out = render(name, pid, ramp, snap, opts)
    ims = [np.array(Image.open(f).convert("RGBA")) for f in sorted((out / "frames").glob("*.png"))][:keep]
    if mode == "pivot":
        ax, ay = json.loads((out / "sheet.json").read_text(encoding="utf-8"))["meta"]["pixelfx"]["pivot"]
    else:
        first = next(a for a in ims if a[..., 3].any())
        ys, xs = np.nonzero(first[..., 3])
        ax, ay = (xs.min() + xs.max()) // 2, (ys.min() + ys.max()) // 2
    for a in ims:
        if half == "left":
            a[:, ax + 1:] = 0
        elif half == "right":
            a[:, :ax] = 0
    if tint:
        ims = [grey(a) for a in ims]
    ys, xs = np.nonzero(np.any([a[..., 3] for a in ims], axis=0))
    x0, x1 = min(xs.min(), ax) , max(xs.max(), ax) + 1
    y0, y1 = min(ys.min(), ay), max(ys.max(), ay) + 1
    ims = [a[y0:y1, x0:x1] for a in ims]
    Image.fromarray(np.concatenate(ims, axis=1)).save(FX / f"{name}.png")
    w, h = int(x1 - x0), int(y1 - y0)
    return {"file": f"{name}.png", "cell": [w, h], "frames": len(ims), "ticks": TICKS,
            "anchor": [int(ax - x0), int(ay - y0)], "use": use, "source": f"pixelfx {pid}"}


if __name__ == "__main__":
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    man = {"_note": "Hit and impact effects. Each sheet is `frames` cells of `cell` in a row; `anchor` is the cell px that "
                    "goes on the event's point; each cell shows for `ticks` game frames. Code-drawn by pixelfx (MIT, see "
                    "CREDITS_pixelfx.txt), made by tools/art/fx/build_pfx.py.",
           "fx": {n: sheet(n, s) for n, s in SPEC.items()}}
    (FX / "fx.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    shutil.copy(SRC / "hit_medium" / "CREDITS.txt", FX / "CREDITS_pixelfx.txt")
    for n, e in man["fx"].items():   # self-check: whole cells, the anchor on the cell, the first drawing not empty
        im = Image.open(FX / e["file"])
        assert im.size == (e["cell"][0] * e["frames"], e["cell"][1]), n
        assert 0 <= e["anchor"][0] <= e["cell"][0] and 0 <= e["anchor"][1] <= e["cell"][1], n
        assert im.crop((0, 0, *e["cell"])).getbbox() or im.crop((e["cell"][0], 0, 2 * e["cell"][0], e["cell"][1])).getbbox(), n
    print("PFX OK", {n: (e["cell"], e["frames"]) for n, e in man["fx"].items()})

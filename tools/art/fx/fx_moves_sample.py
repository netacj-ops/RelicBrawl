"""fx_moves_sample.py: the owner's sample for "add edge slip and clanks and footstool all with pixlefx" (and the parry and
grab Game is adding): pixelfx sheets rendered with build_pfx.py's pipeline into D: scratch (not art/fx yet), played on
two maps at game scale next to a Gladiator for size.
The owner OK'd it ("Yes, hand them over"); the same specs are now in build_pfx.SPEC. Run: python -B tools/art/fx/fx_moves_sample.py <stages dir>
Writes art/previews/fx/fx_moves_sample.gif (+ .png).
"""
import json
import os
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import build_pfx as bp  # noqa: E402

SCR = pathlib.Path("D:/RelicBrawl-work/scratch/fable-refine/fx_moves")
STEEL = "#3a4250,#7a8494,#b8c2d0,#e8eef6,#ffffff"
GOLD = "#6a4a18,#c08a30,#f0cc70,#fff2c8,#ffffff"
# name: as build_pfx.SPEC; then where it goes in the sample: (x, y) off the Gladiator's feet, art px
SPEC = {
    "clank": (("impacts/parry", STEEL, False, {}, 12, "flash", None, False,
               "clank: where the two hitboxes meet"), (34, -40)),
    "rebound": (("impacts/hit-spark", STEEL, False, {"height": 8}, 6, "flash", None, False,
                 "rebound: at the attacker's hitbox, after a clank"), (30, -36)),
    "footstool_puff": (("impacts/heavy-landing", bp.SAND, False, {"stone": "#6e604e"}, 14, "pivot", None, False,
                        "footstool: under the jumper's feet"), (0, -88)),
    "footstool_hit": (("impacts/hit-spark", STEEL, False, {"height": 14}, 7, "flash", None, False,
                       "footstool: on the stooled fighter's head"), (0, -84)),
    "edge_slip": (("impacts/heavy-landing", bp.SAND, False, {"stone": "#6e604e"}, 18, "pivot", "right", False,
                   "edge slip (teeter fall): at the ledge corner, flipped with facing (drawn for facing right)"), (14, 0)),
    "parry": (("pickups/collect-burst", GOLD, False, {}, 9, "flash", None, False,
               "parry: at the parrying fighter's chest"), (0, -40)),
    "grab_catch": (("impacts/hit-spark", bp.GREY, False, {"height": 10}, 6, "flash", None, True,
                    "grab: at the grab box, tinted with the grabber's colour"), (26, -40)),
}


def build():
    bp.SRC, bp.FX = SCR / "src", SCR / "fx"
    bp.FX.mkdir(parents=True, exist_ok=True)
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    return {n: bp.sheet(n, s) for n, (s, _) in SPEC.items()}


def main():
    stages = pathlib.Path(sys.argv[1])
    man = build()
    sheets = {n: (np.array(Image.open(SCR / "fx" / e["file"]).convert("RGBA")), e) for n, e in man.items()}
    throw = json.loads((bp.FX.parents[0] / "fx" / "fx.json").read_text(encoding="utf-8")) if False else None
    dd = json.loads((bp.ROOT / "art/fx/fx.json").read_text(encoding="utf-8"))["fx"]["dash_dust"]
    sheets["throw_dust"] = (np.array(Image.open(bp.ROOT / "art/fx/dash_dust.png").convert("RGBA")), dd)
    places = {n: p for n, (_, p) in SPEC.items()} | {"throw_dust": (-8, 0)}
    body = np.array(Image.open(bp.ROOT / "art/frames/gladiator/idle.png").convert("RGBA"))[:, :256]
    names = list(places)
    W, H = 200, 150
    frames, stills = [], []
    longest = max(e["frames"] * e["ticks"] for _, e in sheets.values())
    for t in range(0, longest + 12, 2):
        rows = []
        for m in ("colosseum", "castle"):
            far = Image.open(stages / m / "far.png").convert("RGBA")
            fw, fh = far.size
            bg = far.crop((fw // 2 - W // 2, int(fh * 0.55), fw // 2 + W // 2, int(fh * 0.55) + H))
            tiles = []
            for n in names:
                img = bg.copy()
                img.alpha_composite(Image.fromarray(body), (W // 2 - 112, H - 10 - 144))
                sh, e = sheets[n]
                i = t // e["ticks"]
                if i < e["frames"]:
                    cw, ch = e["cell"]
                    spr = Image.fromarray(sh[:, cw * i:cw * (i + 1)])
                    dx, dy = places[n]
                    x, y = W // 2 + dx - e["anchor"][0], H - 10 + dy - e["anchor"][1]
                    img.alpha_composite(spr, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
                ImageDraw.Draw(img).text((3, 2), n, fill=(255, 255, 255, 255))
                tiles.append(np.array(img))
            rows.append(np.concatenate(tiles, 1))
        page = np.concatenate(rows, 0)[..., :3]
        im = Image.fromarray(page).resize((page.shape[1] * 2, page.shape[0] * 2), Image.NEAREST)
        frames.append(im)
        if t == 6:
            stills.append(im)
    dst = bp.ROOT / "art/previews/fx"
    frames[0].save(dst / "fx_moves_sample.gif", save_all=True, append_images=frames[1:], duration=66, loop=0)
    stills[0].save(dst / "fx_moves_sample.png")
    (SCR / "fx" / "fx_moves.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    print("FX MOVES SAMPLE OK", {n: (e["cell"], e["frames"]) for n, e in man.items()})


if __name__ == "__main__":
    main()

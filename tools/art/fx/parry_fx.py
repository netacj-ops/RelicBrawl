"""parry_fx.py: a stronger parry (the owner: "make the parry pixlefx better for the parry"). Three pixelfx sheets layered
into one, on one anchor (the contact point): a white-gold crit-hit flash and shockwave, pixelfx's parry ring and
spark burst in gold, and a few long gold streaks (hit-spark). Rendered with build_pfx.py's pipeline.

  python -B tools/art/fx/parry_fx.py sample <stages dir>   art/previews/fx/parry_sample.gif (+ .png): old | new, slow
  python -B tools/art/fx/parry_fx.py build                 art/fx/parry.png and its fx.json entry
"""
import json
import os
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import build_pfx as bp  # noqa: E402

SCR = pathlib.Path("D:/RelicBrawl-work/scratch/fable-refine/parry")
WARM_GOLD = "#6a4a18,#b88a38,#e6bc64,#f6dc98,#fff2c8"   # the owner: "no more subtle": less white, more gold
LAYERS = {   # name: build_pfx spec; drawn bottom first
    "p_flash": ("impacts/crit-hit", WARM_GOLD, False, {}, 3, "flash", None, False, ""),
    "p_ring": ("impacts/parry", WARM_GOLD, False, {}, 12, "flash", None, False, ""),
    "p_streaks": ("impacts/hit-spark", WARM_GOLD, False, {"height": 9}, 7, "flash", None, False, ""),
}
POST = {"p_flash": (0.55, 1.0), "p_ring": (1.0, 0.7), "p_streaks": (1.0, 0.85)}   # name: scale, opacity
USE = "parry: at the contact point (the attacker's hitbox where it meets the parrying fighter); ticks 2"


def layered():
    """The three sheets on one canvas round one anchor: (frames as RGBA uint8 arrays, anchor)."""
    bp.SRC, bp.FX = SCR / "src", SCR / "fx"
    bp.FX.mkdir(parents=True, exist_ok=True)
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    es = {n: bp.sheet(n, s) for n, s in LAYERS.items()}
    L = max(e["anchor"][0] for e in es.values())
    T = max(e["anchor"][1] for e in es.values())
    R = max(e["cell"][0] - e["anchor"][0] for e in es.values())
    B = max(e["cell"][1] - e["anchor"][1] for e in es.values())
    n = max(e["frames"] for e in es.values())
    out = []
    for i in range(n):
        cv = Image.new("RGBA", (L + R, T + B))
        for name, e in es.items():
            if i < e["frames"]:
                sh = Image.open(bp.FX / e["file"]).convert("RGBA")
                cw, ch = e["cell"]
                k, op = POST[name]
                cell = sh.crop((cw * i, 0, cw * (i + 1), ch))
                ax, ay = e["anchor"]
                if k != 1.0:   # smaller, round its anchor, pixel-clean
                    cell = cell.resize((max(1, round(cw * k)), max(1, round(ch * k))), Image.NEAREST)
                    ax, ay = round(ax * k), round(ay * k)
                if op != 1.0:
                    a = np.array(cell)
                    a[..., 3] = (a[..., 3] * op).astype(np.uint8)
                    cell = Image.fromarray(a)
                cv.alpha_composite(cell, (L - ax, T - ay))
        out.append(np.array(cv))
    return out, (L, T)


def sample(stages):
    new, (ax, ay) = layered()
    fx = json.loads((bp.ROOT / "art/fx/fx.json").read_text(encoding="utf-8"))["fx"]["parry"]
    old_sh = np.array(Image.open(bp.ROOT / "art/fx" / fx["file"]).convert("RGBA"))
    old = [old_sh[:, fx["cell"][0] * i:fx["cell"][0] * (i + 1)] for i in range(fx["frames"])]
    body = Image.open(bp.ROOT / "art/frames/gladiator/idle.png").convert("RGBA").crop((0, 0, 256, 160))
    W, H = 220, 150
    frames, still = [], None
    n = max(len(old), len(new)) * 2 + 8          # game frames (ticks 2)
    for g in range(n):
        rows = []
        for m in ("colosseum", "castle"):
            far = Image.open(stages / m / "far.png").convert("RGBA")
            fw, fh = far.size
            bg = far.crop((fw // 2 - W // 2, int(fh * 0.55), fw // 2 + W // 2, int(fh * 0.55) + H))
            pair = []
            for label, seq, anc in (("old", old, fx["anchor"]), ("new", new, (ax, ay))):
                img = bg.copy()
                img.alpha_composite(body, (W // 2 - 112, H - 10 - 144))
                i = g // 2
                if i < len(seq):
                    spr = Image.fromarray(seq[i])
                    x, y = W // 2 + 22 - anc[0], H - 10 - 44 - anc[1]
                    img.alpha_composite(spr, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
                ImageDraw.Draw(img).text((3, 2), f"{label} parry  frame {g}", fill=(255, 255, 255, 255))
                pair.append(np.array(img))
            rows.append(np.concatenate([pair[0], np.full((H, 4, 4), 20, np.uint8), pair[1]], 1))
        page = np.concatenate([rows[0], np.full((4, rows[0].shape[1], 4), 20, np.uint8), rows[1]], 0)[..., :3]
        im = Image.fromarray(page).resize((page.shape[1] * 2, page.shape[0] * 2), Image.NEAREST)
        frames.append(im)
        if g == 4:
            still = im
    dst = bp.ROOT / "art/previews/fx"
    frames[0].save(dst / "parry_sample.gif", save_all=True, append_images=frames[1:], duration=100, loop=0)  # 6x slow
    still.save(dst / "parry_sample.png")
    print("PARRY SAMPLE OK", len(new), "drawings, cell", new[0].shape[1::-1], "anchor", (ax, ay))


def build():
    new, (ax, ay) = layered()
    Image.fromarray(np.concatenate(new, 1)).save(bp.ROOT / "art/fx/parry.png")
    p = bp.ROOT / "art/fx/fx.json"
    man = json.loads(p.read_text(encoding="utf-8"))
    man["fx"]["parry"] = {"file": "parry.png", "cell": [int(new[0].shape[1]), int(new[0].shape[0])], "frames": len(new),
                          "ticks": bp.TICKS, "anchor": [int(ax), int(ay)], "use": USE,
                          "source": "pixelfx impacts/crit-hit + impacts/parry + impacts/hit-spark, layered by parry_fx.py"}
    p.write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    print("PARRY OK", man["fx"]["parry"]["cell"], len(new))


if __name__ == "__main__":
    if sys.argv[1] == "sample":
        sample(pathlib.Path(sys.argv[2]))
    elif sys.argv[1] == "build":
        build()

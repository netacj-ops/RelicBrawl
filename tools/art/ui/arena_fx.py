"""The select screen's motion, from real pixelfx frames (the owner: "use the pixleFX skill so it's pixel type transitions").
pixelfx (https://github.com/patch-gg/pixelfx, MIT) draws the effects in code; agent-sprite-forge's fx_pixelfx.py renders
them. This cuts them to the arena's sizes and colours -> art/ui/arena/fx/<name>.png, fx.json, pixelfx_CREDITS.txt.
Needs PIXELFX_DIR (the pixelfx checkout) and Node 18+. Run from the repo root: python -B tools/art/ui/arena_fx.py
"""
import json, os, pathlib, shutil, subprocess, sys, tempfile
import numpy as np
from PIL import Image
ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / "art/ui/arena/fx"
TOOL = pathlib.Path.home() / ".claude/plugins/cache/agent-sprite-forge/agent-sprite-forge/0.7.0/skills/generate2dsprite/scripts/fx_pixelfx.py"
SAND = "#4e4436,#6e604e,#a89478,#d4c3a2,#efe4c8"
GOLD = "#6a4a18,#c08a30,#f0cc70,#fff2c8,#ffffff"
EMBER = "#6e1a1a,#d2462a,#f5a03c,#ffe08a,#ffffff"


def render(tmp, name, pid, ramp, opts=None):
    out = pathlib.Path(tmp) / name
    cmd = [sys.executable, str(TOOL), "render", "--id", pid, "--output-dir", str(out), "--ramp", ramp]
    if opts:
        cmd += ["--opts", json.dumps(opts)]
    r = subprocess.run(cmd, capture_output=True, text=True, env={**os.environ})
    assert r.returncode in (0, 4), f"{name}: {r.stdout[-300:]} {r.stderr[-300:]}"
    return [np.array(Image.open(f).convert("RGBA")) for f in sorted((out / "frames").glob("*.png"))], out


def strip(name, ims, ticks, anchor, use, source):
    Image.fromarray(np.concatenate(ims, axis=1)).save(OUT / f"{name}.png")
    h, w = ims[0].shape[:2]
    return {"file": f"{name}.png", "cell": [w, h], "frames": len(ims), "ticks": ticks, "anchor": anchor, "use": use, "source": "pixelfx " + source}


if __name__ == "__main__":
    os.environ.setdefault("PIXELFX_DIR", "C:/Users/netac/pixelfx")
    OUT.mkdir(parents=True, exist_ok=True)
    man = {}
    with tempfile.TemporaryDirectory() as tmp:
        # dust off the sand when a fighter steps into his gate: the landing's dust without its white floor flash
        ims, src = render(tmp, "dust", "impacts/heavy-landing", SAND, {"stone": "#6e604e", "height": 16})
        ims = ims[6:30:2]
        for a in ims:
            a[(a[..., :3].min(-1) > 235)] = 0  # no white: nothing flashes
        ys, xs = np.nonzero(np.any([a[..., 3] for a in ims], axis=0))
        x0, x1 = max(xs.min(), 88 - 80), min(xs.max() + 1, 88 + 80)
        ims = [a[ys.min():ys.max() + 1, x0:x1] for a in ims]
        man["gate_dust"] = strip("gate_dust", ims, 2, [int(88 - x0), int(ims[0].shape[0] - 1)], "a fighter appears in a gate, or his chip drops: on the sand at his feet", "impacts/heavy-landing")
        shutil.copy(src / "CREDITS.txt", OUT / "pixelfx_CREDITS.txt")
        # a chip dropping on a tile: the pickup's ring of sparkles, after its white flash
        ims, _ = render(tmp, "glint", "pickups/collect-burst", GOLD)
        ims = ims[5:23:2]
        ys, xs = np.nonzero(np.any([a[..., 3] for a in ims], axis=0))
        cx, cy = 56, 54
        r = 26
        ims = [a[cy - r:cy + r, cx - r:cx + r] for a in ims]
        man["chip_drop"] = strip("chip_drop", ims, 2, [r, r], "a chip drops on a tile: centred on it (its first four cells alone when it lifts)", "pickups/collect-burst")
        # embers adrift in the torchlight: the fireflies, the meadow and the night keyed away
        ims, _ = render(tmp, "motes", "weather/fireflies", EMBER)
        cut = []
        for a in ims[0:120:3]:
            b = a[40:88, 60:144].copy()
            l = b[..., :3].astype(float) @ [0.299, 0.587, 0.114]
            on = l > 120
            near = sum(np.roll(np.roll(on, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1))
            b[..., 3] = np.where(on & (near <= 2), 255, 0)  # single embers only: a big glowing one read as a stray sparkle
            cut.append(b)
        man["motes"] = strip("motes", cut, 6, [0, 0], "looped in each gate at 2x, over the glow", "weather/fireflies")
        # the torch: its flame's size, frame by frame, as the glow's three strengths
        ims, _ = render(tmp, "torch", "fire/torch", EMBER)
        lit = np.array([int((a[..., 3] > 0).sum()) for a in ims[::2]], float)
        lo, hi = np.percentile(lit, 20), np.percentile(lit, 80)
        man["torch"] = {"levels": [0 if v < lo else (2 if v > hi else 1) for v in lit], "ticks": 4,
                        "use": "which glow_<w>_<level>.png shows: the pixelfx torch's own rhythm, held 4 game frames a step", "source": "pixelfx fire/torch"}
        # the torches on the arcade's piers: the same flame, every third drawing, cut to its own box
    (OUT / "fx.json").write_text(json.dumps({"_note": "The select screen's motion. Strips are `frames` cells of `cell` in a row, `ticks` game frames a cell. Code-drawn by pixelfx (MIT, pixelfx_CREDITS.txt), cut by tools/art/ui/arena_fx.py.", "fx": man}, indent=1) + "\n", encoding="utf-8")
    for n, e in man.items():  # self-check: whole cells, and something in the first one
        if "file" in e:
            im = Image.open(OUT / e["file"])
            assert im.size == (e["cell"][0] * e["frames"], e["cell"][1]), n
            assert im.getbbox(), n
    assert set(man["torch"]["levels"]) <= {0, 1, 2}
    print("ARENA FX OK", {n: (e.get("cell"), e.get("frames")) for n, e in man.items()})

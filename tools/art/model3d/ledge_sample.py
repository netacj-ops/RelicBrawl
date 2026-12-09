"""ledge_sample.py: the owner's sample of the ledge catch: a fall, the grab and the hang on the swamp's left ledge,
as the game shows it now (left) and with the catch drawing and the hand effect (right). Staged by hand from the
sim's rules (core/fighter_ledge.gd: the grab frame is drawn halfway to the hang point), not run in the sim.
Run: python -B tools/art/model3d/ledge_sample.py -> art/previews/model3d/refine/ledge_catch_sample.gif
"""
import json, pathlib, sys
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/art/stages"))
import build_swamp as bs

R = ROOT / "art/previews/model3d/refine"
man = json.loads((bs.OUT / "stage.json").read_text(encoding="utf-8"))
fxm = json.loads((ROOT / "art/fx/fx.json").read_text(encoding="utf-8"))["fx"]["ledge_catch"]
fx = Image.open(ROOT / "art/fx" / fxm["file"]).convert("RGBA")
strip = {m: (Image.open(R / f"{m}_A.png").convert("RGBA"),
             [d["at"] for d in json.loads((R / "raw" / f"{m}_A.json").read_text(encoding="utf-8"))["drawings"]])
         for m in ("fall", "ledge_hang", "ledge_catch")}
LEN = {"fall": 24, "ledge_hang": 60, "ledge_catch": 12}


def cell(m, f):
    im, at = strip[m]
    f = f % LEN[m] if m != "ledge_catch" else min(f, LEN[m] - 1)
    i = max(k for k, t in enumerate(at) if t <= f)
    return im.crop((192 * i, 0, 192 * i + 192, 160))


CORNER = (bs.MAIN[0] * 2, bs.MAIN[1] * 2)               # the left ledge, art px
HANG = (CORNER[0] - 16, CORNER[1] + 64)                 # his ground point when hanging (the corner is at cell 112, 80)
GRAB, OFF = 26, (-36, 14)                               # the grab frame; where he was when he grabbed, from the hang point
BOX = (40, 250, 360, 520)
frames = []
for t in range(GRAB + 60):
    row = Image.new("RGB", ((BOX[2] - BOX[0]) * 2, BOX[3] - BOX[1] + 14), (30, 30, 36))
    for side, new in enumerate((False, True)):
        img = bs.stage(man, t)
        k = t - GRAB
        if k < 0:                                       # falling in from outside and above
            p = (HANG[0] + OFF[0] + 2.2 * k, HANG[1] + OFF[1] + 6.0 * k)
            c = cell("fall", t)
        else:
            p = (HANG[0] + OFF[0] / 2, HANG[1] + OFF[1] / 2) if k == 0 else HANG
            c = cell("ledge_catch", k) if new and k < LEN["ledge_catch"] else cell("ledge_hang", k - (LEN["ledge_catch"] if new else 0))
        img.alpha_composite(c, (round(p[0]) - 96, round(p[1]) - 144))
        i = (k - 1) // fxm["ticks"]
        if new and k >= 1 and i < fxm["frames"]:
            w, h = fxm["cell"]
            img.alpha_composite(fx.crop((w * i, 0, w * i + w, h)), (CORNER[0] - fxm["anchor"][0], CORNER[1] - fxm["anchor"][1]))
        row.paste(img.crop(BOX).convert("RGB"), (side * (BOX[2] - BOX[0]), 14))
        ImageDraw.Draw(row).text((side * (BOX[2] - BOX[0]) + 6, 1), "with the catch and the hand effect" if new else "now", fill=(255, 255, 255))
    frames.append(row.resize((row.width * 2, row.height * 2), Image.NEAREST))
slow = [f for f in frames[GRAB - 4:GRAB + 22] for _ in range(4)]         # the grab again at quarter speed
ImageDraw.Draw(slow[0])
seq = [frames[k * 6 // 5] for k in range(len(frames) * 5 // 6)] + slow
pal = seq[30].quantize(200, dither=Image.Dither.NONE)
seq = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in seq]
seq[0].save(R / "ledge_catch_sample.gif", save_all=True, append_images=seq[1:], duration=20, loop=0)
frames[GRAB].save(R / "_g0.png"); frames[GRAB + 2].save(R / "_g2.png")
print("ledge_catch_sample.gif", len(seq))

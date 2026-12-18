"""Do a fighter's hitboxes sit on what is drawn?  (audit ANIM-7: "attacks hit beyond anything drawn")

  python tools/art/model3d/hitfit.py ronin content/moves/katana.json [--fit] [--sheet out.png]

For every hitbox and every game frame it is active, takes the drawing on screen that frame (art/frames/<fighter>) and
measures, in art pixels, how far each hitbox centre is from the nearest drawn pixel (with the move's slash-effect
sheet from art/fx/<fighter>/slash.json laid over it, if it has one). A centre more than GAP off the
drawing is reported; exit code 1 if any. Hitbox numbers are game px from the feet, y up negative, 2 art px each.
--sheet writes one picture per drawing that is on screen while a hitbox is out, with the hitboxes drawn on it, to look at.
--fit first pulls each off-drawing centre just onto the drawing (see fit).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from redraw import sword  # noqa: E402
from strips import cell_box  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
GAP = 5          # art px a hitbox centre may sit off the drawing (a swing's blur is not drawn)


def drawing(man, strip, f, name):
    a = man["anims"][name]
    cw, ch = man["cell"]
    i = max(k for k, t in enumerate(a["at"]) if t <= f)
    return i, strip.crop(cell_box(man, i))  # strips wrap into rows of 16 (stream 12)


def fit(fighter, moves_path):
    """Moves each hitbox centre that sits more than GAP off the drawing straight toward the nearest drawn pixel, only
    until it is GAP away: the smallest change, so the moves keep the reach the balance check tuned. A hitbox that stays
    out over several drawings becomes one entry per drawing (same id, so it still hits once). Sizes, frames and
    strengths are not touched."""
    frames = ROOT / "art/frames" / fighter
    man = json.loads((frames / f"{fighter}.json").read_text("utf-8"))
    (ax, ay) = man["anchor"]
    text = (ROOT / moves_path).read_text("utf-8")
    moves = json.loads(text)["moves"]
    pos = 0
    for name, mv in moves.items():
        pos = text.index(f'"{name}": {{', pos)
        strip = Image.open(frames / man["anims"][name]["png"]).convert("RGBA")
        for hb in mv.get("hitboxes", []):
            segs = []                                    # [drawing, first frame, last frame]
            for f in range(hb["from"], hb["to"] + 1):
                i = drawing(man, strip, f, name)[0]
                if segs and segs[-1][0] == i:
                    segs[-1][2] = f
                else:
                    segs.append([i, f, f])
            pos = text.index('{"id":', pos)
            end = text.index("}", pos) + 1
            indent = text[text.rindex(chr(10), 0, pos) + 1:pos]
            lines = []
            for i, f0, f1 in segs:
                ys, xs = np.nonzero(np.array(drawing(man, strip, f0, name)[1])[..., 3])
                line = text[pos:end]
                if len(segs) > 1:
                    old = f'"from": {hb["from"]}, "to": {hb["to"]},'
                    assert line.count(old) == 1, f"{name} hitbox {hb['id']}: {old} not found once"
                    line = line.replace(old, f'"from": {f0}, "to": {f1},')
                for key in ("x", "x2"):
                    if key not in hb:
                        continue
                    yk = "y" + key[1:]
                    px, py = ax + 2 * hb[key], ay - 1 + 2 * hb[yk]
                    d = np.hypot(xs - px, ys - py)
                    k = int(d.argmin())
                    if d[k] <= GAP:
                        continue
                    t = (d[k] - GAP + 1) / d[k]          # +1: whole game px round toward the drawing
                    nx = round((px + (xs[k] - px) * t - ax) / 2)
                    ny = round((py + (ys[k] - py) * t - (ay - 1)) / 2)
                    old = f'"{key}": {hb[key]}, "{yk}": {hb[yk]},'
                    assert line.count(old) == 1, f"{name} hitbox {hb['id']}: {old} not found once"
                    line = line.replace(old, f'"{key}": {nx}, "{yk}": {ny},')
                lines.append(line)
            block = ("," + chr(10) + indent).join(lines)
            text = text[:pos] + block + text[end:]
            pos += len(block)
    json.loads(text)
    (ROOT / moves_path).write_text(text, "utf-8")


def main(fighter, moves_path, sheet=None):
    frames = ROOT / "art/frames" / fighter
    man = json.loads((frames / f"{fighter}.json").read_text("utf-8"))
    (cw, ch), (ax, ay) = man["cell"], man["anchor"]
    moves = json.loads((ROOT / moves_path).read_text("utf-8"))["moves"]
    fxj = ROOT / "art/fx" / fighter / "slash.json"       # slash-effect sheets drawn over the frames count as drawn
    fx = json.loads(fxj.read_text("utf-8"))["slash"] if fxj.exists() else {}
    bad, shots = 0, {}
    for name, mv in moves.items():
        strip = Image.open(frames / man["anims"][name]["png"]).convert("RGBA")
        for hb in mv.get("hitboxes", []):
            for f in range(hb["from"], hb["to"] + 1):
                i, cell = drawing(man, strip, f, name)
                e = fx.get(name)
                if e and 0 <= (f - e["start"]) // e["ticks"] < e["frames"]:
                    k = (f - e["start"]) // e["ticks"]
                    fxs = Image.open(fxj.parent / e["file"]).convert("RGBA")
                    cell = cell.copy()
                    cell.alpha_composite(fxs.crop((cw * k, 0, cw * k + cw, ch)))
                ys, xs = np.nonzero(np.array(cell)[..., 3])
                pts = [(hb["x"], hb["y"])] + ([(hb["x2"], hb["y2"])] if "x2" in hb else [])
                shot = shots.setdefault((name, i), (cell.copy(), f))
                for x, y in pts:
                    px, py, r = ax + 2 * x, ay - 1 + 2 * y, 2 * hb["r"]
                    d = float(np.hypot(xs - px, ys - py).min())
                    if d > GAP:
                        bad += 1
                        print(f"{name} hitbox {hb['id']} frame {f} (drawing {i}): centre ({x},{y}) is {d:.0f} art px off the drawing")
                    if shot[1] == f:
                        ImageDraw.Draw(shot[0]).ellipse((px - r, py - r, px + r, py + r), outline=(255, 40, 40, 255))
    if sheet and shots:
        cols = 6
        im = Image.new("RGB", (cw * cols, ch * -(-len(shots) // cols)), (200, 200, 205))
        for k, ((name, i), (s, _)) in enumerate(shots.items()):
            im.paste(s, (cw * (k % cols), ch * (k // cols)), s)
            ImageDraw.Draw(im).text((cw * (k % cols) + 4, ch * (k // cols) + 4), f"{name} {i}", fill=(0, 0, 0))
        im.save(sheet)
    print(f"{fighter}: {bad} hitbox centres off the drawing")
    return 1 if bad else 0


if __name__ == "__main__":
    if "--fit" in sys.argv:
        fit(sys.argv[1], sys.argv[2])
    sys.exit(main(sys.argv[1], sys.argv[2], sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else None))

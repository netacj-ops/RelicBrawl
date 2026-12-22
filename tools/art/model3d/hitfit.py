"""Do a fighter's hitboxes sit on what is drawn?  (audit ANIM-7: "attacks hit beyond anything drawn")

  python tools/art/model3d/hitfit.py ronin content/moves/katana.json [--fit] [--sheet out.png]
  python tools/art/model3d/hitfit.py --check        every fighter in content/fighters (run_checks.ps1's art gate)

For every hitbox and every game frame it is active, takes the drawing on screen that frame (art/frames/<fighter>) and
measures, in art pixels, how far each hitbox centre is from the nearest drawn pixel (with the move's slash-effect
sheet from art/fx/<fighter>/slash.json laid over it, if it has one). A centre more than GAP off the
drawing is reported; exit code 1 if any. Hitbox numbers are game px from the feet, y up negative, 2 art px each.
--sheet writes one picture per drawing that is on screen while a hitbox is out, with the hitboxes drawn on it, to look at.
--fit first pulls each off-drawing centre just onto the drawing (see fit). It measures exactly what the check measures,
so after --fit the check passes. It knows only the art, not the game: it can pull a sweetspot inside its own move's
other hitbox or cost reach a test counts on, so after a fit run the suite (tests/core/test_content.gd checks every
sweetspot still lands with a band of 4 px or more, and the short-hop and reach targets).
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from strips import cell_box  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
GAP = 5          # art px a hitbox centre may sit off the drawing (a swing's blur is not drawn)


def drawing(man, strip, f, name):
    a = man["anims"][name]
    i = max(k for k, t in enumerate(a["at"]) if t <= f)
    return i, strip.crop(cell_box(man, i))  # strips wrap into rows of 16 (stream 12)


def load(fighter):
    """The fighter's frame manifest and slash-effect entries, and the folder of each."""
    frames = ROOT / "art/frames" / fighter
    man = json.loads((frames / f"{fighter}.json").read_text("utf-8"))
    fxj = ROOT / "art/fx" / fighter / "slash.json"       # slash-effect sheets drawn over the frames count as drawn
    fx = json.loads(fxj.read_text("utf-8"))["slash"] if fxj.exists() else {}
    # a trail the view hides (FramePlayer.TRAIL_FROM) is not drawn: read from the one table, "from" = its first shown frame
    table = re.search(r"^const TRAIL_FROM := \{(.*)\}", (ROOT / "view/frame_player.gd").read_text("utf-8"), re.M).group(1)
    for who, name, n, shift in re.findall(r'"(\w+)/(\w+)": (\d+)(?: << (\d+))?', table):
        if who == fighter and name in fx:
            fx[name]["from"] = int(n) << int(shift or 0)
    return man, frames, fx, fxj.parent


def on_screen(man, strip, fx, fxdir, name, f):
    """What is drawn on move frame f: (drawing, slash cell or -1, picture). The check and the fit both measure this."""
    i, cell = drawing(man, strip, f, name)
    e = fx.get(name)
    k = (f - e["start"]) // e["ticks"] if e else -1
    if e and 0 <= k < e["frames"] and f >= e.get("from", 0):
        (cw, ch), cols = e["cell"], e.get("cols", 1 << 30)  # the slash's own cell and anchor (wrap_slash.py crops them)
        x, y = k % cols * cw, k // cols * ch
        over = Image.new("RGBA", cell.size)
        over.paste(Image.open(fxdir / e["file"]).convert("RGBA").crop((x, y, x + cw, y + ch)),
                   (man["anchor"][0] - e["anchor"][0], man["anchor"][1] - e["anchor"][1]))
        cell = cell.copy()
        cell.alpha_composite(over)
    else:
        k = -1
    return i, k, cell


def fit(fighter, moves_path):
    """Moves each hitbox centre that sits more than GAP off the drawing straight toward the nearest drawn pixel, only
    until it is GAP away: the smallest change, so the moves keep the reach the balance check tuned. A hitbox whose
    centre must sit in different places on different frames becomes one entry per run of frames that share a place
    (same id, so it still hits once); a hitbox that needs no move is left as it is. Sizes, frames and strengths are
    not touched."""
    man, frames, fx, fxdir = load(fighter)
    (ax, ay) = man["anchor"]
    text = (ROOT / moves_path).read_text("utf-8")
    moves = json.loads(text)["moves"]
    pos = 0
    for name, mv in moves.items():
        pos = text.index(f'"{name}": {{', pos)
        strip = Image.open(frames / man["anims"][name]["png"]).convert("RGBA")
        for hb in mv.get("hitboxes", []):
            groups = []                                  # [{key: (x, y)}, first frame, last frame]
            for f in range(hb["from"], hb["to"] + 1):
                ys, xs = np.nonzero(np.array(on_screen(man, strip, fx, fxdir, name, f)[2])[..., 3])
                new = {}
                for key in ("x", "x2"):
                    if key not in hb:
                        continue
                    yk = "y" + key[1:]
                    new[key] = (hb[key], hb[yk])
                    px, py = ax + 2 * hb[key], ay - 1 + 2 * hb[yk]
                    d = np.hypot(xs - px, ys - py)
                    k = int(d.argmin())
                    if d[k] <= GAP:
                        continue
                    t = (d[k] - GAP + 1) / d[k]          # +1: whole game px round toward the drawing
                    new[key] = (round((px + (xs[k] - px) * t - ax) / 2), round((py + (ys[k] - py) * t - (ay - 1)) / 2))
                if groups and groups[-1][0] == new:
                    groups[-1][2] = f
                else:
                    groups.append([new, f, f])
            pos = text.index('{"id":', pos)
            end = text.index("}", pos) + 1
            indent = text[text.rindex(chr(10), 0, pos) + 1:pos]
            lines = []
            for new, f0, f1 in groups:
                line = text[pos:end]
                if len(groups) > 1:
                    old = f'"from": {hb["from"]}, "to": {hb["to"]},'
                    assert line.count(old) == 1, f"{name} hitbox {hb['id']}: {old} not found once"
                    line = line.replace(old, f'"from": {f0}, "to": {f1},')
                for key, (nx, ny) in new.items():
                    yk = "y" + key[1:]
                    if (nx, ny) == (hb[key], hb[yk]):
                        continue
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
    man, frames, fx, fxdir = load(fighter)
    (cw, ch), (ax, ay) = man["cell"], man["anchor"]
    moves = json.loads((ROOT / moves_path).read_text("utf-8"))["moves"]
    bad, shots = 0, {}
    for name, mv in moves.items():
        strip = Image.open(frames / man["anims"][name]["png"]).convert("RGBA")
        for hb in mv.get("hitboxes", []):
            for f in range(hb["from"], hb["to"] + 1):
                i, _, cell = on_screen(man, strip, fx, fxdir, name, f)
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


def check():
    """Every fighter in content/fighters against his own moves: 1 if any centre is off his drawings."""
    worst = 0
    for p in sorted((ROOT / "content/fighters").glob("*.json")):
        data = json.loads(p.read_text("utf-8"))
        if data.get("draft"):  # no drawings yet (the Knight): nothing to check against
            continue
        if "sheets" in json.loads((ROOT / f"art/frames/{p.stem}/{p.stem}.json").read_text("utf-8")):
            continue  # drawings packed on sheets: tests/view/test_hitfit.gd measures those
        moves = data["moves"]
        worst = max(worst, main(p.stem, f"content/moves/{moves}.json"))
    return worst


if __name__ == "__main__":
    if "--check" in sys.argv:
        sys.exit(check())
    if "--fit" in sys.argv:
        fit(sys.argv[1], sys.argv[2])
    sys.exit(main(sys.argv[1], sys.argv[2], sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else None))

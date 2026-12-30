"""loops.py: packs the moving pictures of a map's grass or water for the game (view/stage_view.gd, "loop").
Usage: python -B tools/art/stages/loops.py <map> <r|g|f> <name> <folder of pictures> [fade] [--ticks 5]
       python -B tools/art/stages/loops.py --check
The folder holds one closed loop as numbered PNGs, each the WHOLE painting (far.png's crop; another size is scaled to it), the
camera locked. `fade`: this many pictures at the end run past the loop and are faded into its first ones, for a film that is not closed.
Only what lies in moves.py's outlines r (grass), g (water) or f (what stands before the deck's foot) is kept, each px in one of 255
colours of the painting itself. Writes art/stages/<map>/<name>_0.png, _1 ... (each px a number, 0 = clear, at most 4096 px) and
<name>_palette.png, and prints the layer for stage.json: r and g go right after far.png's, f right after main.png's.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

import moves

SHEET = 4096
HOLD = 6.0  # a px keeps its colour until another fits this much better: no flicker


def pack(paint, on, pictures, fade=0, colours_of=None):
    """(sheets, palette, where the cell lies, its size) of pictures as large as `paint`, kept where `on`; colours_of: (picture, where) to take the colours from, not `paint`"""
    ys, xs = np.nonzero(on)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    on, w, h = on[y0:y1, x0:x1], x1 - x0, y1 - y0
    assert w <= SHEET and h <= SHEET
    seen = Image.fromarray((np.asarray(colours_of[0])[colours_of[1]] if colours_of else np.asarray(paint)[y0:y1, x0:x1][on])[None])
    colours = np.array(seen.quantize(255, Image.MEDIANCUT).getpalette()[:765], float).reshape(-1, 3)
    near = cKDTree(colours)
    films = np.array([np.asarray(p.convert("RGB").resize(paint.size, Image.LANCZOS) if p.size != paint.size else p.convert("RGB"), float)[y0:y1, x0:x1][on] for p in pictures], np.float32)
    for k in range(fade):
        t = (k + 1) / (fade + 1)
        films[k] = films[len(films) - fade + k] * (1 - t) + films[k] * t
    films = films[:len(films) - fade]
    now = near.query(films[-1])[1]
    for _ in range(2):  # twice round, so the last leads into the first
        got = []
        for f in films:
            off, best = near.query(f)
            now = np.where(np.linalg.norm(colours[now] - f, axis=1) < off + HOLD, now, best)
            got.append(now)
    across, down = SHEET // w, SHEET // h
    sheets = []
    for first in range(0, len(got), across * down):
        part = got[first:first + across * down]
        s = np.zeros((-(-len(part) // across) * h, across * w), np.uint8)
        for k, n in enumerate(part):
            s[k // across * h:k // across * h + h, k % across * w:k % across * w + w][on] = n + 1
        sheets.append(Image.fromarray(s))
    palette = np.zeros((1, 256, 3), np.uint8)
    palette[0, 1:1 + len(colours)] = colours
    return sheets, Image.fromarray(palette), (int(x0), int(y0)), (int(w), int(h))


def check():
    y, x = np.mgrid[:60, :90]
    paint = Image.fromarray(np.dstack([x * 2, y * 4, x + y]).astype(np.uint8))
    on = (y > 20) & (x > 9) & (x < 70)
    films = [Image.fromarray(np.roll(np.asarray(paint), k * 3, 1)) for k in range(8)]
    sheets, palette, at, size = pack(paint, on, films)
    assert at == (10, 21) and size == (60, 39) and len(sheets) == 1 and sheets[0].size[0] <= SHEET
    s, p = np.asarray(sheets[0]), np.asarray(palette)[0]
    for k in (0, 5):  # read back as the shader does
        n = s[:39, k * 60:k * 60 + 60]
        assert (n > 0).all() and np.abs(p[n].astype(int) - np.asarray(films[k])[21:, 10:70]).mean() < 8
    assert len(pack(paint, on, films, 3)[0][0].getcolors(999)) > 1
    print("ok")


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        check()
        sys.exit()
    args = sys.argv[1:]
    ticks = int(args.pop(args.index("--ticks") + 1)) if "--ticks" in args else 5
    args = [a for a in args if a != "--ticks"]
    sid, channel, name, folder = args[:4]
    fade = int(args[4]) if len(args) > 4 else 0
    home = moves.ART / sid
    paint = Image.open(home / "far.png").convert("RGB")
    files = sorted(Path(folder).glob("*.png"))
    sheets, palette, at, size = pack(paint, np.asarray(moves.plane(sid, channel)) > 0, [Image.open(f) for f in files], fade)
    for old in home.glob(name + "_[0-9].png"):
        old.unlink()
    for n, s in enumerate(sheets):
        s.save(home / ("%s_%d.png" % (name, n)), optimize=True)
    palette.save(home / (name + "_palette.png"))
    place = json.loads((home / "stage.json").read_text(encoding="utf-8"))["layers"][0]["at"]
    print(json.dumps({"file": name + "_0.png", "at": [place[0] + at[0], place[1] + at[1]], "parallax": 1.0,
                      "loop": {"cell": size, "count": len(files) - fade, "ticks": ticks, "palette": name + "_palette.png"}}))

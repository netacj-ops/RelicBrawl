"""wrap_slash.py: lays a slash sheet's cells in rows of `cols`, so no sheet is over 4096 px (WebGL's texture limit),
the way fighter strips already are (tools/art/model3d/strips.py). native_slash.py and pfx_trail.py save through sheet();
run alone, it re-cuts any art/fx/<fighter>/<move>.png already over the limit and adds "cols" to its slash.json entry.
crop() then cuts the empty space off every sheet: a trail fills about a tenth of the fighter's cell it is drawn in, and
the rest was texture memory (230 MB over the five fighters). Each trail tool ends with it; a second run changes nothing.

  python -B tools/art/fx/wrap_slash.py
"""
import json
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
MAX = 4096
MARGIN = 2  # px kept clear round the drawn part: view/sharp_pixels.gdshader reads a pixel past the one it draws


def sheet(cells):
    """(RGBA image, cols or None): the cells in one row, or in rows of the most that fit in MAX when one row is wider."""
    h, w = cells[0].shape[:2]
    if len(cells) * w <= MAX:
        return Image.fromarray(np.concatenate(cells, 1)), None
    cols = MAX // w
    blank = np.zeros_like(cells[0])
    rows = [cells[i:i + cols] for i in range(0, len(cells), cols)]
    rows[-1] = rows[-1] + [blank] * (cols - len(rows[-1]))
    return Image.fromarray(np.concatenate([np.concatenate(r, 1) for r in rows], 0)), cols


def recut():
    """Re-cuts every single-row slash sheet over MAX; returns the files changed."""
    done = []
    for man_path in sorted((ROOT / "art/fx").glob("*/slash.json")):
        man = json.loads(man_path.read_text(encoding="utf-8"))
        for e in man["slash"].values():
            if "rects" in e:
                continue
            png = man_path.parent / e["file"]
            old = np.array(Image.open(png).convert("RGBA"))
            w = e["cell"][0]
            if "cols" in e or old.shape[1] <= MAX:
                continue
            cells = [old[:, w * k:w * (k + 1)] for k in range(e["frames"])]
            img, e["cols"] = sheet(cells)
            new = np.array(img)
            for k, c in enumerate(cells):  # each cell sits where frame_player.gd reads it, byte for byte
                r, q = divmod(k, e["cols"])
                assert (new[r * c.shape[0]:(r + 1) * c.shape[0], q * w:(q + 1) * w] == c).all(), (png, k)
            img.save(png)
            done.append(f"{png.relative_to(ROOT).as_posix()} {old.shape[1]}x{old.shape[0]} -> {img.width}x{img.height}")
        man_path.write_text(json.dumps(man, indent=1) + chr(10), encoding="utf-8")
    return done


def crop(folder):
    """Cuts every slash sheet of art/fx/<fighter> down to the box all its cells' drawn pixels share, plus MARGIN, and
    moves "cell" and "anchor" of its slash.json entry with it, so every pixel is drawn where it was. Returns the
    textures' bytes in memory (before, after)."""
    man_path = pathlib.Path(folder) / "slash.json"
    raw = man_path.read_bytes()
    man = json.loads(raw.decode("utf-8"))
    before = after = 0
    for e in man["slash"].values():
        if "rects" in e:
            continue  # cut close already
        png = man_path.parent / e["file"]
        old = np.array(Image.open(png).convert("RGBA"))
        before += old.shape[0] * old.shape[1] * 4
        after += old.shape[0] * old.shape[1] * 4
        (w, h), cols = e["cell"], e.get("cols", e["frames"])
        cells = [old[k // cols * h:(k // cols + 1) * h, k % cols * w:(k % cols + 1) * w] for k in range(e["frames"])]
        ys, xs = np.nonzero(np.max([c[..., 3] for c in cells], 0))
        if len(xs) == 0:
            continue  # nothing drawn: left as it is
        x0, y0 = max(int(xs.min()) - MARGIN, 0), max(int(ys.min()) - MARGIN, 0)
        x1, y1 = min(int(xs.max()) + 1 + MARGIN, w), min(int(ys.max()) + 1 + MARGIN, h)
        if (x0, y0, x1, y1) == (0, 0, w, h):
            continue
        new = [c[y0:y1, x0:x1] for c in cells]
        for k, (c, n) in enumerate(zip(cells, new)):  # put back where it was cut from, each cell is the old one
            back = np.zeros_like(c)
            back[y0:y1, x0:x1] = n
            assert (back[..., 3] == c[..., 3]).all() and (back[c[..., 3] > 0] == c[c[..., 3] > 0]).all(), (png, k)
        img, wrapped = sheet(new)
        e.pop("cols", None)
        if wrapped:
            e["cols"] = wrapped
        e["cell"], e["anchor"] = [x1 - x0, y1 - y0], [e["anchor"][0] - x0, e["anchor"][1] - y0]
        img.save(png)
        after += img.width * img.height * 4 - old.shape[0] * old.shape[1] * 4
    if after != before:
        text = json.dumps(man, indent=1) + "\n"
        man_path.write_bytes(text.replace("\n", "\r\n" if b"\r\n" in raw else "\n").encode("utf-8"))
    return before, after


if __name__ == "__main__":
    print("WRAP SLASH OK", recut())
    for d in sorted((ROOT / "art/fx").glob("*/slash.json")):
        b, a = crop(d.parent)
        print(f"CROP SLASH OK {d.parent.name}: {b / 1e6:.1f} -> {a / 1e6:.1f} MB in memory")

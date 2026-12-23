"""The tops the Ronin's up air and up smash trails lost at the edge of the 160 px cell (a straight cut in the game). The same
arcs drawn by native_slash.py in a cell HEAD px taller; only the rows above today's sheet are added, in its own colours.

  python -B tools/art/fx/slash_tops.py     (once: a sheet with its top is left alone)
"""
import json

import numpy as np
from PIL import Image

import native_slash as ns
import pfx_trail as pt
import wrap_slash

HEAD, OUT = 48, ns.bp.ROOT / "art/fx/ronin"
usual = pt.ronin


def taller(m):
    blades, at, active, length, (w, h) = usual(m)
    return [b and {k: [b[k][0], b[k][1] + HEAD] for k in ("hilt", "tip")} for b in blades], at, active, length, (w, h + HEAD)


raw = (OUT / "slash.json").read_bytes()
man = json.loads(raw)
pt.ronin = taller
for m in ("uair", "usmash"):
    e = man["slash"][m]
    (w, h), (ax, ay) = e["cell"], e["anchor"]
    if ay != 144:
        continue
    old = np.array(Image.open(OUT / e["file"]).convert("RGBA"))
    start, cells, _ = ns.move_cells("ronin", m, {})
    assert (start, len(cells)) == (e["start"], e["frames"]), m
    new = np.concatenate([c[:HEAD + h, 112 - ax:112 - ax + w] for c in cells], 1)
    under, seen = new[HEAD:], old[..., 3] > 0
    assert ((under[..., 3] > 0) != seen).sum() < 0.06 * seen.sum(), (m, "not the arc of the sheet")
    top = new[:HEAD]
    for a in np.unique(top[..., 3][top[..., 3] > 0]):      # a step of the ramp has its own strength
        there = (under[..., 3] == a) & (old[..., 3] == a)
        top[..., :3][top[..., 3] == a] = np.median(old[there][:, :3], 0)
    Image.fromarray(np.concatenate([top, old])).save(OUT / e["file"])
    e["cell"], e["anchor"] = [w, h + HEAD], [ax, ay + HEAD]
text = json.dumps(man, indent=1) + "\n"
(OUT / "slash.json").write_bytes(text.replace("\n", "\r\n" if b"\r\n" in raw else "\n").encode())
wrap_slash.crop(OUT)

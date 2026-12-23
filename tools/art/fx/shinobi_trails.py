"""The Shinobi's sickle trails: python tools/art/fx/shinobi_trails.py <folder with S1_sickle_small_b.png and S2_sickle_big.png>
Torn shadow with a burning red edge (redesigns/fx/shinobi_shadow/ORDERS.md), drawn in stages by an image model. Here a stage is only turned with
the blade, shortened to the way the blade really goes, brought to size and timed: art/fx/shinobi/<move>_back.png and slash.json, shown behind him.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[3] / "art/fx/shinobi"
# The drawing: six crescents, three a line, on a circle; its thick end leads, clockwise, at END degrees; its thin end is SPAN degrees before it.
PANELS = [((x, y), (x + 458, y + 384)) for y in (0, 384) for x in (0, 458, 917)]
MIDDLE = [(234, 219), (232, 219), (232, 219), (232, 203), (232, 203), (232, 203)]
RADIUS, END, SPAN = 172, -75, 255
STAGE = [0, 1, 2, 2, 3, 3, 4, 4, 5, 5]      # the drawing on each frame from the start
# move: first frame, middle of the blow (world px from his ground point, x ahead, y down), radius, the blade's angle on each frame (0 ahead, 90 up;
# the last one stays), -1 clockwise or 1 the other way, how many degrees of way it leaves, flattened,
# how many times thinner than drawn
SWINGS = {
    "jab1": (3, (5, -26), 21, [5, -25, -40], -1, 130, 1.0, 1.9),
    "jab2": (4, (6, -25), 22, [0, 60, 75], 1, 120, 1.0, 1.9),
    "utilt": (5, (1, -27), 25, [0, 55, 130, 190], 1, 200, 1.0, 1.6),
    "dtilt": (5, (14, -8), 20, [0, -70, -110], -1, 150, 0.45, 1.6),
    "dash_attack": (8, (2, -24), 23, [-10, 25, 60, 70], 1, 150, 1.0, 1.7),
    "nair": (5, (1, -23), 23, [-35 - 40 * k for k in range(12)], -1, 240, 1.0, 1.7),
    "getup_attack": (18, (-5, -13), 21, [150, 190, 205], 1, 130, 0.8, 1.7)}
BIG = {"dash_attack"}
TURNING = {"nair": [0, 1, 1, 2, 1, 2, 2, 1, 2, 2, 3, 3, 4, 4, 5, 5]}


def drawn(file: Path) -> np.ndarray:
    a = np.asarray(Image.open(file).convert("RGB")).astype(float)
    other = a[..., [0, 2]].max(-1)
    a[..., 1] = np.where(a[..., 1] - other > 40, -999, np.minimum(a[..., 1], other))
    return a


def main(folder: Path) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    slash = {}
    for move, (start, (cx, cy), r, blade, way, span, flat, thin) in SWINGS.items():
        a = drawn(folder / ("S2_sickle_big.png" if move in BIG else "S1_sickle_small_b.png"))
        stages = TURNING.get(move, STAGE)
        w = 2 * int(2 * r * 1.12) + 2                                # art px: two a world px
        cells = []
        for k, stage in enumerate(stages):
            lead = blade[min(k, len(blade) - 1)]
            (left, top), (right, low) = PANELS[stage]
            ys, xs = (np.mgrid[:w * 4, :w * 4] + 0.5) / 4 - w / 2     # four samples an art px each way, the commonest wins
            ys = ys / flat
            behind = ((np.degrees(np.arctan2(-ys, xs)) - lead) * -way + 12) % 360 - 12  # degrees behind the blade
            at = np.radians(END + behind * SPAN / span)
            far = np.hypot(xs, ys) / (2 * r) * RADIUS
            far = RADIUS + (far - RADIUS) * thin
            px, py = MIDDLE[stage][0] + left + far * np.cos(at), MIDDLE[stage][1] + top - far * np.sin(at)
            ok = (px >= left) & (px < right) & (py >= top) & (py < low) & (behind < span + 10) & (far > 40)
            v = a[py.clip(0, a.shape[0] - 1).astype(int), px.clip(0, a.shape[1] - 1).astype(int)]
            ok &= v[..., 1] >= 0
            v = v.reshape(w, 4, w, 4, 3).transpose(0, 2, 1, 3, 4).reshape(w, w, 16, 3)
            ok = ok.reshape(w, 4, w, 4).transpose(0, 2, 1, 3).reshape(w, w, 16)
            on = ok.sum(-1) >= 8
            tone = np.where(ok, v.sum(-1), -1)                        # its middle tone, no blend of two
            pick = np.take_along_axis(np.argsort(tone, -1), (15 - ok.sum(-1).clip(1) // 2)[..., None], 2)
            cell = np.take_along_axis(v, pick[..., None], 2)[:, :, 0]
            cells.append(np.dstack([cell, on * 255.0]))
        strip = np.concatenate(cells, 1).clip(0, 255).astype(np.uint8)
        used = np.nonzero(np.max([c[..., 3] for c in cells], 0).any(1))[0]
        strip = strip[used[0]:used[-1] + 1]
        Image.fromarray(strip, "RGBA").save(OUT / f"{move}_back.png", optimize=True)
        slash[move + "_back"] = {"file": f"{move}_back.png", "cell": [w, len(strip)], "anchor": [w // 2 - 2 * cx, w // 2 - 2 * cy - int(used[0])],
                                 "frames": len(stages), "ticks": 1, "start": start}
    text = ",\n".join(f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in slash.items())
    (OUT / "slash.json").write_text('{\n "_note": "Written by tools/art/fx/shinobi_trails.py. As the other fighters\' slash.json; _back: behind him.",\n "slash": {\n' + text + "\n }\n}\n",
                                    encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main(Path(sys.argv[1]))

"""Blackbeard's cutlass trails: a thin bright edge behind the tip that breaks into fine steel grains and is gone in a few ticks.
Writes art/fx/pirate/<move>.png and slash.json, on his own drawings' pixels.

  python -B tools/art/fx/pirate_trails.py

SWINGS: "5=24,-85" is the tip of his cutlass in drawing 5 of the packed move (from 1), screen px from his ground point; read off
the drawings, so a drawing moved, added or resized in the pack needs its tip read again. A drawing named twice: the way passes there.
"""
import json

import numpy as np
from PIL import Image

import axe_trails as at
import wrap_slash

at.use("pirate", "cutlass")
Z = at.Z
SIZE, ANCHOR = (620, 400), (280, 360)  # drawn px
PIVOT = np.array([2.0, -58.0])  # his chest: the arm swings round it
LONG = np.radians(125)  # as far back as a trail reaches from the tip: nothing behind him
LIFE = 6  # ticks
LIGHT, HEAVY = 8.0, 12.0  # drawn px, the trail at its widest
STEEL = np.array([(250, 253, 255), (214, 228, 238), (160, 180, 198), (112, 134, 156)], float)  # edge to inside
SWINGS = {
    "fsmash": (HEAVY, "5=-45,-51 6=-18,-51 7=24,-85 9=80,-7"),
    "nair": (LIGHT, "2=-1,-98 3=52,-86 3=70,-33"),
    "uair": (LIGHT, "1=17,-25 2=70,-70 3=-39,-118 4=-82,-49"),
    "fair": (HEAVY, "2=-50,-92 3=71,-70 4=69,-70 5=19,-19"),
    "dair": (HEAVY, "3=10,-97 4=54,-21"),
    "usmash": (HEAVY, "7=41,-8 8=24,-104 9=-4,-135 10=-68,-63"),
    "jab1": (LIGHT, "1=-45,-68 2=40,-95 2=84,-23"),
    "jab2": (LIGHT, "1=-20,-95 2=30,-97 2=59,-68"),
    "jab3": (LIGHT, "2=-43,-5 3=15,-4 3=68,-24"),
    "jab_end": (HEAVY, "2=-48,-56 3=-10,-118 3=55,-100 3=89,-20"),
    "dtilt": (LIGHT, "1=-20,-10 2=30,-2 2=69,-15"),
    "utilt": (HEAVY, "1=-3,-82 2=50,-112 2=90,-7"),
    "dsmash": (HEAVY, "3=-46,-81 5=-85,-14"),
}


def way(move, swing):
    """The tip's way, finely: [angle, reach, the tick it was there, the tick its drawing comes] round his chest."""
    begin = at.MAN["anims"][move]["at"]
    pts = [(int(n) - 1, [float(v) for v in p.split(",")]) for n, p in (t.split("=") for t in swing.split())]
    rel = np.array([p for _, p in pts]) - PIVOT
    ang, far = np.unwrap(np.arctan2(rel[:, 1], rel[:, 0])), np.hypot(rel[:, 0], rel[:, 1])
    out = []
    for k in range(1, len(pts)):
        n = max(int(abs(ang[k] - ang[k - 1]) * max(far[k], far[k - 1]) / Z * 2), 2)
        f = np.linspace(0, 1, n)
        there = begin[pts[k][0]] - 0.5 * sum(p[0] == pts[k][0] for p in pts[k + 1:])  # one drawing, two points: the first a little earlier
        out.append(np.stack([ang[k - 1] + (ang[k] - ang[k - 1]) * f, far[k - 1] + (far[k] - far[k - 1]) * f, there - 1.5 * (1 - f), np.full(n, begin[pts[k][0]])], 1))
    return np.concatenate(out), int(begin[pts[1][0]]), int(begin[pts[-1][0]]), at.MAN["anims"][move]["len"]


def cells(move, wide, swing, dice):
    line, start, last, length = way(move, swing)
    grain = dice.random((len(line), 2))
    out = []
    for g in range(start, int(min(last + LIFE, length))):
        cell = np.zeros((SIZE[1], SIZE[0], 4), "uint8")
        q = line[line[:, 3] <= g]  # never ahead of his arms
        r = grain[: len(q)]
        turn = np.abs(np.diff(q[:, 0], append=q[-1, 0]))[::-1].cumsum()[::-1]  # how far behind the tip
        old = np.clip((g - q[:, 2]) / LIFE, 0, 1)
        left = np.clip(1 - turn / LONG, 0, 1) * (1 - old) ** 1.3
        for step in range(int(wide), -1, -1):  # inside first, the edge last
            deep = step / wide
            # whole near the tip, then only grains, fewer and fewer; inward they thin sooner
            on = (left > 0.02) & (deep < left ** 0.7) & (r[:, 0] < np.maximum((left - 0.14 - 0.45 * deep) * 3.2, 0.1 * left * (deep < 0.5)))
            loose = np.where(left < 0.45, ((r[:, 1] - 0.5) * 9 + 3) * old, 0)  # grains drift off and sink a little
            far = q[:, 1] / Z - step + loose
            px = (PIVOT[0] / Z + ANCHOR[0] + np.cos(q[:, 0]) * far)[on].astype(int)
            py = (PIVOT[1] / Z + ANCHOR[1] + np.sin(q[:, 0]) * far + 4 * old * (left < 0.45))[on].astype(int)
            ok = (px >= 0) & (px < SIZE[0]) & (py >= 0) & (py < SIZE[1])
            tone = STEEL[np.clip(deep * 3 + (1 - left) * 1.6, 0, 3).astype(int)][on][ok]
            strength = ((235 if deep < 0.25 else 150) * np.clip(left * 1.7, 0.35, 1))[on][ok]
            cell[py[ok], px[ok]] = np.concatenate([tone, strength[:, None]], 1).astype("uint8")
        out.append(cell)
    while not out[-1][..., 3].any():
        out.pop()
    assert out[0][..., 3].any(), move
    return start, out


if __name__ == "__main__":
    folder = at.ROOT / "art/fx/pirate"
    man = {"_note": "His cutlass's trails (tools/art/fx/pirate_trails.py); same format as native_slash.py's.", "slash": {}}
    for move, (wide, swing) in SWINGS.items():
        start, cs = cells(move, wide, swing, np.random.default_rng(len(move)))
        full = cs + [np.zeros_like(cs[0])] * (-len(cs) % 6)
        Image.fromarray(np.concatenate([np.concatenate(full[i:i + 6], 1) for i in range(0, len(full), 6)], 0)).save(folder / f"{move}.png")
        man["slash"][move] = {"file": f"{move}.png", "cell": list(SIZE), "anchor": list(ANCHOR), "frames": len(cs), "cols": 6, "ticks": 1, "start": start, "zoom": Z}
        if move not in at.ATTACKS:
            man["slash"][move]["any"] = True  # shown outside an attack too (view/frame_player.gd)
    (folder / "slash.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(wrap_slash.crop(folder))

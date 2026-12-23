"""The thin smoke the Shinobi leaves when he moves, into art/fx/move/: python -B tools/art/fx/shinobi_smoke.py  (after move/cut.py)
The owner, 23 Dec 2026: "like wispy smoke", the dark shadow was too big, dark and long. So the drawn shadows are made small, their thick
places are opened up, and their black and violet become three greys of violet; a dark red point only here and there.
W2 and on were drawn as smoke."""
import json
import pathlib
import sys

import numpy as np
from scipy import ndimage as nd

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE)]
from shinobi_pfx import OUT, sheet  # noqa: E402
from shinobi_specials import RAW, cutout, shrink  # noqa: E402

SMOKE = np.array([[74, 66, 88], [112, 102, 128], [152, 143, 166]])
RED = [112, 40, 52]
W, H = 1376, 768
# name: file, the boxes of its stages, how high the tallest is in art px, turn (degrees), stands on the floor
ROWS = {
    "sm_heel": ("A1_smoulder", [(180, 0, 460, 330), (460, 0, 688, 330), (0, 345, 230, 730), (230, 345, 460, 730)], 30, 0, True),
    "sm_puff": ("W2_run_wisps", [(480, 0, 900, 384), (900, 0, W, 384), (0, 384, 480, H), (480, 384, 900, H)], 10, 0, False),
    "sm_fall": ("A5_fall_wisps", [(0, 0, 340, H), (340, 0, 690, H), (690, 0, 1030, H), (1030, 0, W, H)], 34, 0, True),
    "sm_land": ("A6_landing", [(0, 0, 540, 330), (580, 0, W, 330), (0, 345, 480, 735)], 17, 0, True),
    "sm_dodge": ("A7_dodge", [(450, 0, 880, 384), (880, 0, W, 384), (0, 384, 460, H), (460, 384, 900, H), (900, 384, W, H)], 34, 0, False),
}


def thin(c):
    """No place thicker than its rim: inside it every second px, deeper in none. Lighter toward its ends and from stage to stage."""
    on = c[..., 3] > 0
    d = nd.distance_transform_cdt(np.pad(on, 1), "chessboard")[1:-1, 1:-1]
    y, x = np.indices(on.shape)
    keep = on & ((d == 1) | (d == 2) & ((x + y) % 2 == 0))
    red = c[..., 0].astype(int) - c[..., 2] > 45
    out = np.zeros_like(c)
    out[..., :3] = SMOKE[np.clip((d == 1).astype(int) + (nd.uniform_filter(on.astype(float), 5) < .45), 0, 2)]
    out[red & ((x * 7 + y * 3) % 11 == 0), :3] = RED
    out[..., 3] = keep * 255
    spots, n = nd.label(keep, np.ones((3, 3)))
    if n:
        size = nd.sum(keep, spots, range(1, n + 1))
        out[np.isin(spots, 1 + np.nonzero(size < 3)[0]), 3] = 0
    out[out[..., 3] == 0] = 0
    return out


def drawn(c):
    """Ordered thin already (W2 and on): as it is, its red squares grey, half see-through in the rules."""
    c[(c[..., 0].astype(int) - c[..., 2] > 25) & (c[..., 3] > 0), :3] = SMOKE[1]
    return c


def main():
    man = json.loads((OUT / "fx.json").read_text(encoding="utf-8"))
    for name, (file, boxes, high, turn, floor) in ROWS.items():
        cuts = []
        for l, t, r, b in boxes:
            c = cutout(RAW + file + ".png", (l, t, r, b))
            if "smoulder" in file:                          # without the line it stands on
                c = c[:-8]
            cuts.append(np.rot90(c, turn // 90))
        f = high / max(c.shape[1 if turn else 0] for c in cuts)
        cells = [(drawn if file[0] == "W" else thin)(shrink(c.copy(), f)) for c in cuts]
        h, w = (max(c.shape[i] for c in cells) for i in (0, 1))
        out = []
        for c in cells:
            o = np.zeros((h + 2, w + 2, 4), "uint8")
            y = h - c.shape[0] if floor else (h - c.shape[0]) // 2
            x = w - c.shape[1] if turn else (w - c.shape[1]) // 2
            o[y + 1:y + 1 + c.shape[0], x + 1:x + 1 + c.shape[1]] = c
            out.append(o)
        man["fx"][name] = sheet(name, out, w if turn else w // 2 + 1, h if floor else h // 2 + 1)
    with open(OUT / "fx.json", "w", newline="\n") as o:
        json.dump(man, o, indent=1)
        o.write("\n")


if __name__ == "__main__":
    main()

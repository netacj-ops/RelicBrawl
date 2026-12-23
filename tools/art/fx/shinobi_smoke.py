"""The thin smoke the Shinobi leaves when he moves, into art/fx/move/: python -B tools/art/fx/shinobi_smoke.py  (after move/cut.py)
The owner, 23 Dec 2026: "like wispy smoke", the dark shadow was too big, dark and long. So the drawn shadows are made small, their thick
places are opened up, and their black and violet become three greys of violet; a dark red point only here and there.
W2 and on were drawn as smoke."""
import json
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE)]
from shinobi_pfx import OUT, sheet  # noqa: E402
from shinobi_specials import RAW, cutout, shrink  # noqa: E402

SMOKE = np.array([[74, 66, 88], [112, 102, 128], [152, 143, 166]])
RED = [112, 40, 52]
W, H = 1376, 768
SQUARE = {"sm_dash": 10.7, "sm_dodge": 11}  # px of the picture a drawn square is wide
DASH = 32  # art px the dash's threads reach behind him
# name: file, the boxes of its stages, how high the tallest is in art px, turn (degrees), stands on the floor
ROWS = {
    "sm_heel": ("A1_smoulder", [(180, 0, 460, 330), (460, 0, 688, 330), (0, 345, 230, 730), (230, 345, 460, 730)], 30, 0, True),
    "sm_puff": ("W2_run_wisps", [(480, 0, 900, 384), (900, 0, W, 384), (0, 384, 480, H), (480, 384, 900, H)], 10, 0, False),
    "sm_fall": ("A5_fall_wisps", [(0, 0, 340, H), (340, 0, 690, H), (690, 0, 1030, H), (1030, 0, W, H)], 34, 0, True),
    "sm_land": ("A6_landing", [(0, 0, 540, 330), (580, 0, W, 330), (0, 345, 480, 735)], 17, 0, True),
    "sm_dash": ("W3_dash_wisps", [(60, 40, 300, 340), (340, 40, 780, 340), (800, 40, 1290, 340), (60, 420, 660, 700)], 20, 0, False),
    "sm_dodge": ("W7_dodge_wisps", [(80, 0, 400, 360), (520, 0, 900, 360), (960, 0, 1300, 360), (80, 440, 380, 710), (520, 440, 800, 710)], 31, 0, True),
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
    """Ordered thin already (W2 and on): only its shades, to be seen on a light map as on a dark one, and its red squares grey."""
    light = c[..., :3].astype(int).min(-1)
    light[c[..., 0].astype(int) - c[..., 2] > 25] = 130
    c[..., :3] = SMOKE[np.digitize(light, (135, 172))]
    c[c[..., 3] == 0] = 0
    return c


def squares(c, a):
    """A picture drawn in squares of `a` px, one art px a square: each square's middle."""
    y, x = (((np.arange(max(round(n / a), 1)) + .5) * n / max(round(n / a), 1)).astype(int) for n in c.shape[:2])
    return c[y][:, x]


def drift():
    """The three threads of W5's first stage, each rising on its own, thin as it comes and as it goes, then again from below: it loops."""
    whole = drawn(squares(cutout(RAW + "W5_fall_wisps.png", (0, 0, 330, H)), 21))
    spots, n = nd.label(whole[..., 3], np.ones((3, 3)))
    size = nd.sum(whole[..., 3] > 0, spots, range(1, n + 1))
    big = np.argsort(-size)[:3]
    x = np.array([m[1] for m in nd.center_of_mass(whole[..., 3], spots, range(1, n + 1))])
    thread = np.r_[-1, np.abs(x[:, None] - x[big]).argmin(1)][spots]  # its loose squares go with the thread they stand over
    cells = []
    for n in range(6):
        o = np.zeros((whole.shape[0] + 14, whole.shape[1] + 2, 4), "uint8")
        for k in range(3):
            age = (n - 2 * k) % 6
            if age == 5:
                continue
            t = whole * (thread == k)[..., None].astype("uint8")
            if age in (0, 4):
                t[::2] = 0
            y = 13 - 3 * age
            o[y:y + len(t), 1:-1] = np.where(t[..., 3:] > 0, t, o[y:y + len(t), 1:-1])
        cells.append(o)
    return cells


def veil(o):
    """A thin haze round the threads, in two steps, so they are smoke and not string."""
    near = nd.gaussian_filter((o[..., 3] > 0).astype(float), 1.6)
    out = np.zeros_like(o)
    out[near > .1] = [*SMOKE[1], 60]
    out[near > .22] = [*SMOKE[1], 115]
    return np.where(o[..., 3:] > 0, o, out)


def main():
    man = json.loads((OUT / "fx.json").read_text(encoding="utf-8"))
    for name, (file, boxes, high, turn, floor) in ROWS.items():
        cuts = []
        for l, t, r, b in boxes:
            c = cutout(RAW + file + ".png", (l, t, r, b))
            if "dash" in file:                              # the threads spread away from him
                c = c[:, ::-1]
            if "smoulder" in file:                          # without the line it stands on
                c = c[:-8]
            cuts.append(np.rot90(c, turn // 90))
        f = high / max(c.shape[1 if turn else 0] for c in cuts)
        cells = [drawn(squares(c, SQUARE[name])) if name in SQUARE else (drawn if file[0] == "W" else thin)(shrink(c.copy(), f)) for c in cuts]
        if "dash" in file:                                  # its loose ends end sooner, it is not squeezed
            cells = [c[:, -DASH:] for c in cells]
        h, w = (max(c.shape[i] for c in cells) for i in (0, 1))
        out = []
        for c in cells:
            o = np.zeros((h + 6, w + 6, 4), "uint8")
            y = h - c.shape[0] if floor else (h - c.shape[0]) // 2
            x = w - c.shape[1] if turn else (w - c.shape[1]) // 2
            o[y + 3:y + 3 + c.shape[0], x + 3:x + 3 + c.shape[1]] = c
            out.append(veil(o))
        man["fx"][name] = sheet(name, out, w + 2 if turn else w // 2 + 3, h + 2 if floor else h // 2 + 3)
    cells = [veil(np.pad(c, ((2, 2), (2, 2), (0, 0)))) for c in drift()]
    man["fx"]["sm_drift"] = sheet("sm_drift", cells, cells[0].shape[1] // 2, len(cells[0]) - 3)
    with open(OUT / "fx.json", "w", newline="\n") as o:
        json.dump(man, o, indent=1)
        o.write("\n")


if __name__ == "__main__":
    main()

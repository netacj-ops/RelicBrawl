"""menu_knight.py: the larger Knight for the menu alone (the owner: "he can be bigger on the menu", not in the game), from his raw drawings on pink:
tools/art/ui/menu_knight/knight.png and .json, which pack_menu.py takes instead of the game's drawings.
Usage: python -B tools/art/ui/menu_knight.py <raw folder>, then pack_menu.py
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parent / "menu_knight"
PX = 5.76  # picture px one of his own px is drawn with
ZOOM = 0.49  # game px one of them is, as tall as in a fight: only the light asks


def drawing(path):
    """RGBA at his own pixels: the middle of each drawn square, the pink gone."""
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    h, w = (round(n / PX) for n in a.shape[:2])
    ys, xs = ((np.arange(n) + 0.5) * PX for n in (h, w))
    near = [a[(ys + dy).astype(int)][:, (xs + dx).astype(int)] for dy in (-1, 0, 1) for dx in (-1, 0, 1)]
    c = np.median(near, axis=0).astype(int)
    tinge = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]
    pink = tinge > 0.65 * tinge[1, 1]  # each picture has its own pink
    c[~pink & (tinge > 8)] = 32, 30, 36  # its shine on the outline
    lab, n = ndimage.label(~pink)
    body = lab == 1 + np.argmax(ndimage.sum(~pink, lab, range(1, n + 1)))
    return np.dstack([c, body * 255]).astype(np.uint8)


def blade(o):
    """The proud pose's sword, one even taper from the guard to a clean point: each edge comes in a px in turn. The picture had steps and a notch."""
    was, dark = o.copy(), o[130, 101].copy()
    left, right = 100, 108
    for y in range(104, 188):
        if y in (118, 146, 172):
            right -= 1
        if y in (132, 160, 180):
            left += 1
        inside = [x for x in range(100, 109) if was[y, x, 3] and was[y, x, :3].max() > 60 and x > 101 - (y < 123)]
        if y < 178:
            o[y, 100:109] = 0  # below that the toe is beside it
        o[y, right:109] = 0
        if y < 185:
            for x in range(left + 1, right):
                o[y, x] = was[y, min(max(x, inside[0]), inside[-1])]
            o[y, left] = o[y, right] = dark
        else:  # the last three
            o[y, 102:106] = 0
            o[y, 103:106] = dark if y == 185 else 0
            o[y, 104] = was[182, 105] if y == 185 else dark
    return o


def breath(still, o, up):
    """The still one with only what moves taken from `o`: chest, shoulders and hem; and with the helm of `o`, `up` px higher than the still one's."""
    y, x = np.mgrid[:o.shape[0], :o.shape[1]]
    moves = ((y >= 38) & (y < 87) & (x < 92)) | ((y >= 94) & (y < 137) & (x < 99) & ~((x > 90) & (y < 107)))
    out = np.where(moves[..., None], o, still)
    for col in range(54, 90):
        low = 39 + round((col - 57) * 5 / 27)  # the helm's lower edge
        out[:low + 1, col] = o[up:low + 1 + up, col]
    return out


def low(still, chest, hem):
    """Breathed out: chest and shoulders of one drawing, the hem of another, and the still one's helm a px lower."""
    y = np.mgrid[:still.shape[0], :still.shape[1]][0]
    out = breath(still, np.where((y < 90)[..., None], chest, hem), 0)
    for col in range(54, 90):
        edge = 39 + round((col - 57) * 5 / 27)
        out[1:edge + 2, col] = still[:edge + 1, col]
    return out


def main(folder):
    folder = Path(folder)
    still = blade(drawing(folder / "knight_proud.png"))
    drawn = [drawing(folder / ("proud_idle_%d.png" % k)) for k in (1, 2, 3)]
    for o in drawn:  # the still one's helm for all: theirs lies half a px lower, and in 3 it turned to the viewer
        o[:46, 54:90] = np.where((np.mgrid[:46, 54:90][0] <= 39 + (np.mgrid[:46, 54:90][1] - 57) * 5 / 27 + 1)[..., None], still[:46, 54:90], o[:46, 54:90])
    cells = [still] + [breath(still, o, up) for o, up in zip(drawn, (0, 1, 1))]
    five, six = (drawing(folder / ("proud_idle_%d.png" % k)) for k in (5, 6))  # in 4 the helm turns; in 5 the shoulders had not sunk
    cells += [low(still, six, five), low(still, six, six)]
    y, x = np.where(still[..., 3])
    foot = int(y.max()) - 5  # between his two soles, as deep as the point of his sword
    middle = (int(x[y > foot - 15].min()) + 100) // 2
    out = Image.new("RGBA", (150 * len(cells), still.shape[0]))
    rects = []
    for k, o in enumerate(cells):
        out.paste(Image.fromarray(o), (150 * k, 0))
        rects.append([0, 150 * k, 0, 150, still.shape[0], -middle, -foot])
    out.save(OUT / "knight.png", optimize=True)
    turn = [0, 1, 2, 3, 2, 1, 0, 5, 4, 5]  # in, out again, a little lower than he stands, and back
    at = [0, 20, 34, 48, 72, 86, 100, 116, 130, 154]
    man = {"zoom": ZOOM, "sheets": ["knight.png"], "anims": {"idle": {"len": 168, "loop": True, "at": at, "rects": [rects[k] for k in turn]}}}
    (OUT / "knight.json").write_text(json.dumps(man, separators=(",", ":")), encoding="utf-8", newline="\n")
    print("%d drawings, ground at %d, %d" % (len(cells), middle, foot))


if __name__ == "__main__":
    main(sys.argv[1])

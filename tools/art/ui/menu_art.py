"""The painted loader plate, menu backdrop and emblems (ChatGPT images, MENU_ART.md EN1-2, EN4-1, RESULTS-3), pixel-finished:
area average down to the 960 x 540 game grid, hard alpha, a small palette with no dither, lone pixels folded away.

  python -B tools/art/ui/menu_art.py [paint|own]   # the palette: menu_paint.json, or (default) the painting's own colours
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).parent))
from en1_backdrop import lone_to_neighbours
from painted_finish import to_palette

RAW = Path("art/ui/raw")
PAINTED = Path("art/ui/painted")
PLATE = Path("tools/net/loader/loader_plate.png")
WALL, FACE = (245, 163, 715, 331), (259, 177, 701, 317)  # the wall course and, inside it, the plate with its rim (x0, y0, x1, y1)
KEY = (319, 248, 322, 9)  # the Greek key strip: x, y, w, h
FILL = (328, 295, 304, 3)  # the groove's fillable run between the painted studs, as tools/net/web_shell.html draws it
TEXT = (218, 742)  # the columns the menu's text stands on (MENU_ART.md EN4-1)
INK, INK_HI, BRONZE_D, BRONZE, DARK = (74, 20, 18), (226, 202, 168), (84, 54, 24), (190, 134, 58), (52, 40, 36)
EMPTY, CUT = (60, 46, 34), (46, 34, 26)


def finish(rgb: np.ndarray, colours: int, paint: bool) -> np.ndarray:
    """rgb in few colours; a lone pixel close to its neighbours' colour takes it, a sharp one is detail and stays."""
    if paint:
        rgb = to_palette(rgb)
    q = Image.fromarray(rgb, "RGB").quantize(min(colours, 256), method=Image.Quantize.MAXCOVERAGE, kmeans=3, dither=Image.Dither.NONE)
    idx = np.asarray(q)
    if paint:  # the palette already did the counting: keep its exact colours
        flat, idx = np.unique(rgb.reshape(-1, 3), axis=0, return_inverse=True)
        idx = idx.reshape(rgb.shape[:2])
    else:
        flat = np.array(q.getpalette(), np.uint8).reshape(-1, 3)
    for _ in range(3):
        new = lone_to_neighbours(idx)
        near = np.abs(flat[new].astype(int) - flat[idx]).sum(-1) < 60
        idx = np.where(near, new, idx)
    return flat[idx].astype(np.uint8)


def save(im: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    cols = len(im.getcolors(1 << 20))
    if im.mode == "RGB" and cols <= 256:
        im = im.quantize(cols, dither=Image.Dither.NONE)
    im.save(path, optimize=True)
    print(f"{path}: {im.size}, {cols} colours, {path.stat().st_size} bytes")


def backdrop(paint: bool) -> Image.Image:
    im = Image.open(RAW / "en4_bg.png").convert("RGB").resize((960, 540), Image.BOX)
    rgb = finish(np.asarray(im), 96, paint)
    mid = rgb[:, TEXT[0]:TEXT[1]]  # wave crests and bricks behind the menu's text: no brighter than 5:1 under Tempest.MUTED
    cap = (luminance(np.array([179, 168, 184])) + 0.05) / 5.0 - 0.05
    for c in np.unique(mid.reshape(-1, 3), axis=0):
        dark = c.astype(float)
        while luminance(dark) > cap:
            dark *= 0.98
        mid[(mid == c).all(-1)] = dark.astype(np.uint8)
    assert luminance(mid).max() <= cap
    return Image.fromarray(rgb)


def luminance(rgb: np.ndarray) -> np.ndarray:
    """WCAG relative luminance, for the contrast of text over the painting."""
    c = rgb / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) @ (0.2126, 0.7152, 0.0722)


def cinzel(size: int, weight: str) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype("art/ui/fonts/cinzel/Cinzel.ttf", size)
    f.set_variation_by_name(weight)
    return f


def plate(paint: bool) -> Image.Image:
    src = np.asarray(Image.open(RAW / "en1_plate.png").convert("RGB")).astype(np.float32)
    # the raw's own alpha has holes in the crimson cloth: key on the flat magenta instead
    # (the cut takes the painter's soft magenta edge with it)
    solid = (np.minimum(src[..., 0], src[..., 2]) - src[..., 1] < 50).astype(np.float32)
    small = lambda c: np.asarray(Image.fromarray(c).resize((960, 540), Image.BOX))
    a = small(solid)
    rgb = np.stack([small(src[..., k] * solid) for k in range(3)], -1) / np.maximum(a, 1e-3)[..., None]
    rgb[..., 2] = np.minimum(rgb[..., 2], rgb[..., 1] + 22)  # no magenta left in the outlines; the crimson cloth is under this
    solid = a >= 0.5
    lum = rgb @ (0.299, 0.587, 0.114)
    wall = np.zeros_like(solid)
    wall[WALL[1]:WALL[3], WALL[0]:WALL[2]] = True
    wall[FACE[1]:FACE[3], FACE[0]:FACE[2]] = False
    # the magenta behind the painting got into the wall: keep its light and shade, on the arena's dark stone
    rgb[wall] = np.minimum(lum[wall], 110)[:, None] * 0.85 * np.array(DARK) / np.dot(DARK, (0.299, 0.587, 0.114))
    rgb = np.where(solid[..., None], np.clip(rgb, 0, 255), 0).astype(np.uint8)
    # each piece has its own colours, so the broad stone does not eat the gilt's; the wall's rows last, then the plate on it
    for (x0, y0, x1, y1), n in (((190, 160, 235, 295), 32), ((725, 160, 770, 295), 32), (WALL, 24)):
        keep = rgb[FACE[1]:FACE[3], FACE[0]:FACE[2]].copy()
        rgb[y0:y1, x0:x1] = finish(rgb[y0:y1, x0:x1], n, paint)
        rgb[FACE[1]:FACE[3], FACE[0]:FACE[2]] = keep
    gilt = [(286, 198, 325, 238), (636, 198, 675, 238)]
    kept = [finish(rgb[b:e, a:c], 32, paint) for a, b, c, e in gilt]
    rgb[FACE[1]:FACE[3], FACE[0]:FACE[2]] = finish(rgb[FACE[1]:FACE[3], FACE[0]:FACE[2]], 48, paint)
    for (a0, b, c, e), g in zip(gilt, kept):
        rgb[b:e, a0:c] = g
    im = Image.fromarray(np.dstack([rgb, np.where(solid, 255, 0)]).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(im)
    d.fontmode = "1"  # hard-edged letters
    # the key at 6 px a turn, exact: the painting's does not land on the pixel grid
    x, y, w, h = KEY
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=DARK, outline=BRONZE_D)
    turn = ["XXXXXX", "XXXXX.", "X...X.", "X.X.X.", "X.XXX.", "X.....", "XXXXXX"]
    for k in range(w - 2):
        for r, row in enumerate(turn):
            if row[k % 6] == "X":
                d.point((x + 1 + k, y + 1 + r), BRONZE)
    x, y, w, h = FILL  # the channel: flat and dark, so an empty bar reads empty
    d.rectangle((x, y - 2, x + w - 1, y - 1), fill=CUT)
    d.rectangle((x, y, x + w - 1, y + h), fill=EMPTY)
    for at, text, font, ink, anchor in (((480, 216), "BLOODLINES", cinzel(38, "Bold"), INK, "mm"),
                                        ((480, 270), "THE  TEMPEST", cinzel(14, "Bold"), INK, "mm"),
                                        ((480, 290), "LOADING", cinzel(10, "Black"), BRONZE_D, "ms")):  # Bold breaks the L's foot
        d.text((at[0] + 1, at[1] + 1), text, font=font, fill=INK_HI, anchor=anchor)
        d.text(at, text, font=font, fill=ink, anchor=anchor)
    assert set(np.unique(np.asarray(im)[..., 3])) == {0, 255}
    return im


def emblem(name: str) -> Image.Image:
    a = np.asarray(Image.open(RAW / f"{name}.png").convert("RGBA")).copy()
    a[..., :3] = to_palette(a[..., :3])
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a, "RGBA")


if __name__ == "__main__":
    use_paint = "paint" in sys.argv[1:]
    save(plate(use_paint), PLATE)
    save(backdrop(use_paint), PAINTED / "en4_bg.png")
    save(emblem("results_laurel_small"), PAINTED / "results_laurel_small.png")

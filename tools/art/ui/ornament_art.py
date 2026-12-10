"""The UI's depth pieces (the owner: "enhance the UI it looks kinda flat and bland"), into art/ui/orn/.

From the Higgsfield pictures in art/ui/raw/ornament (docs/ai_assets.md), keyed and pixelled to game scale:
  frame_l.png  128 x 128 bronze filigree frame, corner scrolls; a 9-slice panel (margins 24)
  frame_s.png   64 x 64 the same, smaller, for cards and plates (margins 12)
  frame_o.png  128 x 128 the outline and corners alone, to lay over a picture (margins 24)
  stone.png    128 x 128 dark stone, tiled faintly under panels and backdrops
  divider.png  the gilt flourish under headings
Drawn here, pixel-exact (24 x 24, 9-slice margins 6): bevelled button plates, each a vertical gradient with a 1 px
top light and bottom shade inside a bronze edge:
  btn_normal.png, btn_hover.png (gold edge, warm, an inner glow), btn_pressed.png (sunk), field.png (inset)
    python tools/art/ui/ornament_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

RAW = Path("art/ui/raw/ornament")
OUT = Path("art/ui/orn")


def keyed(path: Path) -> Image.Image:
    """The picture with its magenta ground made clear, cropped to what is left."""
    a = np.asarray(Image.open(path).convert("RGBA")).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    a[..., 3] = np.where((r > 180) & (b > 180) & (g < 110), 0, 255)
    im = Image.fromarray(a)
    return im.crop(im.getbbox())


def pixel(im: Image.Image, size: tuple[int, int], colours: int) -> Image.Image:
    """Down to game scale, palette-reduced, alpha cut hard (no soft edges at 2x)."""
    small = im.resize(size, Image.LANCZOS)
    alpha = small.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    rgb = small.convert("RGB").quantize(colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def frame(size: int, inset: int) -> Image.Image:
    im = pixel(keyed(RAW / "frame.png"), (size, size), 24)
    a = np.asarray(im).copy()
    a[inset:-inset, inset:-inset, 3] = 226  # the panel's inside lets a little of the scene through
    return Image.fromarray(a)


def plate(top: tuple, bottom: tuple, edge: tuple, light: float, shade: float, glow: tuple | None = None,
          sunk: bool = False) -> Image.Image:
    n = 24
    a = np.zeros((n, n, 4), float)
    for y in range(n):
        k = y / (n - 1)
        a[y, :, :3] = np.array(top[:3]) * (1 - k) + np.array(bottom[:3]) * k
    a[..., 3] = top[3] if len(top) > 3 else 0.86
    a[..., :3] = a[..., :3] * 255
    a = a[..., :4]
    lit, dark = (n - 2, 1) if sunk else (1, n - 2)
    a[lit, 1:-1, :3] = a[lit, 1:-1, :3] * (1 - light) + 255 * light  # the 1 px light along the top
    a[dark, 1:-1, :3] *= 1 - shade  # and the shade along the bottom
    if glow is not None:  # a faint gold line inside the edge
        for y, x in [(1, slice(1, -1)), (n - 2, slice(1, -1))]:
            a[y, x, :3] = a[y, x, :3] * 0.7 + np.array(glow[:3]) * 255 * 0.3
        for x in (1, n - 2):
            a[1:-1, x, :3] = a[1:-1, x, :3] * 0.7 + np.array(glow[:3]) * 255 * 0.3
    e = np.array(edge[:3]) * 255
    a[0, 1:-1, :3] = a[-1, 1:-1, :3] = e
    a[1:-1, 0, :3] = a[1:-1, -1, :3] = e
    a[0, :, 3] = a[-1, :, 3] = a[:, 0, 3] = a[:, -1, 3] = edge[3] * 255
    for y, x in [(0, 0), (0, -1), (-1, 0), (-1, -1)]:  # the corners cut by one pixel
        a[y, x, 3] = 0
    a[..., 3] = np.where(a[..., 3] > 255, 255, a[..., 3])
    a[1:-1, 1:-1, 3] = (top[3] if len(top) > 3 else 0.86) * 255
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    frame(128, 10).save(OUT / "frame_l.png")
    frame(64, 6).save(OUT / "frame_s.png")
    o = np.asarray(frame(128, 4)).copy()  # frame_o: the outline alone, to lay over a picture (its plum inside cut out)
    inner = o[4:-4, 4:-4]
    lum = inner[..., :3].astype(float) @ [0.3, 0.5, 0.2]
    inner[..., 3] = np.where(lum < 70, 0, 255)
    Image.fromarray(o).save(OUT / "frame_o.png")
    stone = Image.open(RAW / "stone.png").convert("RGB").resize((128, 128), Image.LANCZOS)
    stone.quantize(16, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(OUT / "stone.png")
    div = keyed(RAW / "divider.png")
    div = pixel(div, (200, max(6, round(div.height * 200 / div.width))), 12)
    a = np.asarray(div).astype(float)  # by brightness onto bronze..gold..cream: no magenta fringe left
    lum = (a[..., :3] @ [0.3, 0.5, 0.2]) / 255
    ramp = np.array([[0.36, 0.22, 0.1], [0.69, 0.48, 0.2], [0.93, 0.77, 0.43], [1.0, 0.95, 0.8]]) * 255
    k = np.clip(lum * 2.5, 0, 2.999)
    i = k.astype(int)
    a[..., :3] = ramp[i] * (1 - (k - i))[..., None] + ramp[np.minimum(i + 1, 3)] * (k - i)[..., None]
    Image.fromarray(a.astype(np.uint8)).save(OUT / "divider.png")
    plum_t, plum_b = (0.17, 0.12, 0.16, 0.86), (0.08, 0.06, 0.09)
    bronze, gold = (0.69, 0.48, 0.2, 0.6), (0.93, 0.77, 0.43, 0.95)
    plate(plum_t, plum_b, bronze, 0.10, 0.35).save(OUT / "btn_normal.png")
    plate((0.28, 0.19, 0.16, 0.92), (0.13, 0.09, 0.1), gold, 0.16, 0.35, glow=gold).save(OUT / "btn_hover.png")
    plate((0.07, 0.05, 0.07, 0.95), (0.2, 0.14, 0.12), gold, 0.08, 0.3, sunk=True).save(OUT / "btn_pressed.png")
    plate((0.04, 0.03, 0.05, 0.9), (0.08, 0.06, 0.09), bronze, 0.05, 0.0, sunk=True).save(OUT / "field.png")
    for f in ["btn_normal", "btn_hover", "btn_pressed"]:
        assert Image.open(OUT / f"{f}.png").getpixel((0, 0))[3] == 0, f  # the cut corners
    print("written", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()

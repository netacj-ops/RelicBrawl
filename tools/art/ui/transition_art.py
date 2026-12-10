"""The transitions' art (view/transition.gd) from the Higgsfield pictures in art/ui/raw/transition (docs/ai_assets.md).

cover.png: the storm the veil is made of, 480 x 270 (the stages' pixel size), toned to the UI's plum, 32 colours.
maps.png: 160 x 90, one 6 px block a pixel; R = the storm front (clears from the left), G = the ink bloom (from the
middle), B = the rain curtain (from the bottom). Each is equalized, so the veil clears at an even pace.
    python tools/art/ui/transition_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageOps

RAW = Path("art/ui/raw/transition")
OUT = Path("art/ui/transition")


Y, X = np.mgrid[0:90, 0:160] / np.array([89.0, 159.0])[:, None, None]
BASE = {  # each picture's broad shape, blended in so its flat areas (solid black or white) still clear in order
    "sweep": X * 255,
    "bloom": np.hypot((X - 0.5) * 1.6, Y - 0.5) / 0.95 * 255,
    "rain": (1 - Y) * 255,
}


def ranked(im: Image.Image, invert: bool, base: str) -> np.ndarray:
    g = np.asarray(ImageOps.grayscale(im).resize((160, 90), Image.LANCZOS), float)
    if invert:
        g = 255 - g
    g = 0.6 * g + 0.4 * BASE[base] + np.random.default_rng(7).uniform(0, 6, g.shape)  # the noise breaks ties
    order = g.flatten().argsort(kind="stable")  # equalize: each value's rank, spread over 0..255
    out = np.empty(order.size)
    out[order] = np.linspace(0, 255, order.size)
    return out.reshape(g.shape).astype(np.uint8)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    cover = Image.open(RAW / "cover.png").convert("RGB").resize((480, 270), Image.LANCZOS)
    cover = ImageEnhance.Brightness(ImageEnhance.Color(cover).enhance(0.62)).enhance(0.78)
    cover.quantize(32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(OUT / "cover.png")
    r = ranked(Image.open(RAW / "sweep.png"), invert=True, base="sweep")  # white on the left: the left clears first
    g = ranked(Image.open(RAW / "bloom.png"), invert=False, base="bloom")  # black in the middle: the middle clears first
    b = ranked(Image.open(RAW / "rain.png"), invert=False, base="rain")  # black at the bottom: it drains from the bottom up
    assert r[45, 0] < r[45, 159] and g[45, 80] < g[0, 0] and b[89].mean() < b[0].mean()
    Image.fromarray(np.dstack([r, g, b])).save(OUT / "maps.png")


if __name__ == "__main__":
    main()

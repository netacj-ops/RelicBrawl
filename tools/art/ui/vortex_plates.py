"""vortex_plates.py: the painted cloud plates for the screen transitions (view/transition.gd), pixel-finished.

The owner: "I want spinning and swirling clouds" and, of the painted dusk vortex, "Yes looks good for clouds". The
three plates were painted by ChatGPT for the supervisor's worker in the causeway's style (docs/ai_assets.md):
art/ui/raw/transition/vortex_dusk.png, vortex_night.png (1254 square) and vortex_band.png (1672 x 941).
Finish: scaled to the size the game shows them at (about 2 screen px a pixel, like the game's skies; a quarter of the
memory, for the web), then stepped to 32 levels a channel: the paintings are smooth, the game's skies are stepped.

    python tools/art/ui/vortex_plates.py
"""
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
RAW = ROOT / "art/ui/raw/transition"
OUT = ROOT / "art/ui/transition"
SIZES = {"vortex_dusk": (640, 640), "vortex_night": (640, 640), "vortex_band": (854, 480)}
LEVELS = 32

if __name__ == "__main__":
    for name, size in SIZES.items():
        im = Image.open(RAW / f"{name}.png").convert("RGB").resize(size, Image.LANCZOS)
        a = np.floor(np.asarray(im).astype(float) / 255 * LEVELS + 0.5) / LEVELS
        out = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
        out.save(OUT / f"{name}.png", optimize=True)
        flat = float((np.diff(np.asarray(out).astype(int), axis=1) == 0).all(axis=2).mean())
        assert 0.3 < flat < 0.9, f"{name}: {flat:.2f} of its neighbours match; the game's skies have about half"
        print(f"{name}: {size[0]} x {size[1]}, {len(out.getcolors(1 << 20))} colours, {flat:.2f} flat, "
              f"{(OUT / (name + '.png')).stat().st_size // 1024} KB")

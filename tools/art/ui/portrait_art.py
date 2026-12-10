"""The fighter select's roster portraits, into art/ui/portraits/<fighter>.png (96 x 96, 48 colours).

Painted by Higgsfield from each fighter's idle sprite (docs/ai_assets.md); raw in art/ui/raw/portraits/.
    python tools/art/ui/portrait_art.py
"""
from pathlib import Path

from PIL import Image

RAW = Path("art/ui/raw/portraits")
OUT = Path("art/ui/portraits")
CROP = {"gladiator": (40, 0, 940, 900), "ronin": (100, 0, 1000, 900)}  # head and shoulders, the weapon in frame


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, box in CROP.items():
        im = Image.open(RAW / f"{name}.png").convert("RGB").crop(box).resize((96, 96), Image.LANCZOS)
        im = im.quantize(48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        im.save(OUT / f"{name}.png")
        assert im.size == (96, 96)
    print("written", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()

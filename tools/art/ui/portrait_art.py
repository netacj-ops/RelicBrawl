"""The fighter select's roster portraits, into art/ui/portraits/<fighter>.png (96 x 96, 48 colours).

Pixel busts (the owner: "Replace them all with the [pixel] ones", then of these drawings "The portraits are good"):
each a large pixel drawing cut off its grey backdrop, toned to dusk, on one stormy plum sky. The Knight from his
victory key pose; the Gladiator and the Ronin from busts ChatGPT drew in his style (the supervisor's, no credits).
Raw (420 px) in art/ui/raw/portraits/.
    python tools/art/ui/portrait_art.py
"""
from pathlib import Path

from PIL import Image

RAW = Path("art/ui/raw/portraits")
OUT = Path("art/ui/portraits")
CROP = {f.stem: (0, 0, 420, 420) for f in sorted(RAW.glob("*.png")) if not f.stem.endswith("_old")}  # the raws are already busts (tools/art/ui/bust_raws.py)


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

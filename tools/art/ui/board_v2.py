"""Style board v2: three directions for the title card and a menu background, made to match the stages.

The owner found the first board "cheesey and not a nice matching art style". These pictures were made on Higgsfield
with the stages' own far.png (and a Gladiator frame) as references (docs/ai_assets.md). Like the stages they are drawn
at 1 art px per screen px: scaled to 960 x 540 and cut to a 64-colour palette with no dithering. The name is plain type,
no chrome; the font is a stand-in (Georgia, not shippable) until a pixel font is picked.

Usage: python tools/art/ui/board_v2.py <out_dir>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
RAW = ROOT / "art/ui/raw/v2"
W, H = 960, 540
PARCH = (226, 216, 194)
MUTED = (160, 150, 136)
SERIF = "C:/Windows/Fonts/georgia.ttf"
SERIF_B = "C:/Windows/Fonts/georgiab.ttf"
DIRECTIONS = [("A", "The arena in the rain", "a"), ("B", "Two warriors, one causeway", "b"),
              ("C", "Where the eras meet", "c")]


def pixel(path, dim=1.0):
    im = Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS)
    if dim != 1.0:
        im = im.point(lambda v: int(v * dim))
    return im.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")


def spaced(d, centre, s, f, fill, track):
    """Letter-spaced text centred on `centre`, with a one-pixel drop shadow."""
    widths = [d.textlength(c, font=f) for c in s]
    x = centre[0] - (sum(widths) + track * (len(s) - 1)) / 2
    for c, w in zip(s, widths):
        d.text((x + 1, centre[1] + 2), c, font=f, fill=(10, 8, 12), anchor="lm")
        d.text((x, centre[1]), c, font=f, fill=fill, anchor="lm")
        x += w + track


def title(key):
    im = pixel(RAW / f"{key}_title.png")
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    y = 118
    spaced(d, (W / 2, y), "BLOODLINES", ImageFont.truetype(SERIF_B, 64), PARCH, 10)
    f = ImageFont.truetype(SERIF, 18)
    spaced(d, (W / 2, y + 52), "THE TEMPEST", f, MUTED, 9)
    for side in (-1, 1):  # thin rules either side of the subtitle
        x0 = W / 2 + side * 140
        d.line((x0, y + 52, x0 + side * 70, y + 52), fill=MUTED, width=1)
    spaced(d, (W / 2, 470), "PRESS START", ImageFont.truetype(SERIF, 16), PARCH, 5)
    return im


def menu(key):
    im = pixel(RAW / f"{key}_menu.png", 0.8)
    band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(band).rectangle((0, 0, 330, H), fill=(8, 8, 12, 150))
    im.alpha_composite(band)
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    spaced(d, (165, 70), "BLOODLINES", ImageFont.truetype(SERIF_B, 28), PARCH, 5)
    spaced(d, (165, 98), "THE TEMPEST", ImageFont.truetype(SERIF, 11), MUTED, 5)
    f = ImageFont.truetype(SERIF, 20)
    for n, s in enumerate(["Local play", "Host online", "Join with code", "Controls"]):
        y = 190 + n * 44
        focus = n == 0
        if focus:  # a faint lit bar, blended, with a bronze edge
            bar = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ImageDraw.Draw(bar).rectangle((40, y - 17, 290, y + 17), fill=(226, 216, 194, 30))
            im.alpha_composite(bar)
            d.rectangle((40, y - 17, 290, y + 17), outline=(176, 140, 84))
            d.polygon([(52, y - 5), (60, y), (52, y + 5)], fill=(214, 172, 96))
        d.text((72, y), s, font=f, fill=PARCH if focus else MUTED, anchor="lm")
    return im


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    gap, head = 12, 40
    board = Image.new("RGB", (W * 2 + gap, (H + head) * 3), (12, 12, 15))
    d = ImageDraw.Draw(board)
    f = ImageFont.truetype(SERIF_B, 22)
    for i, (letter, name, key) in enumerate(DIRECTIONS):
        y = i * (H + head)
        d.text((10, y + 8), f"{letter}   {name}", font=f, fill=(214, 172, 96))
        d.text((W + gap + 10, y + 12), "menu background", font=ImageFont.truetype(SERIF, 16), fill=MUTED)
        t, m = title(key), menu(key)
        board.paste(t, (0, y + head))
        board.paste(m, (W + gap, y + head))
        t.convert("RGB").save(out / f"v2_{key}_title.png")
        m.convert("RGB").save(out / f"v2_{key}_menu.png")
    board.save(out / "style_board_v2.png")


if __name__ == "__main__":
    main()

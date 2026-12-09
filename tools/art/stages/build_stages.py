"""build_stages.py: the five stages after the swamp, art/stages/<name>/, with build_swamp.py's fitting and manifest.

Each: far.png (the background picture, darkened), near.png (two framing pieces, keyed and darkened), a code-drawn
particle tile that scrolls (embers, snow, sand, petals, rain), main.png fitted to core/stage.gd's solid box,
thumb.png and stage.json. Pictures: art/previews/stages/<name>/raw/ (Higgsfield, docs/ai_assets.md).
Run: python -B tools/art/stages/build_stages.py      (also writes the contact sheets, plain and with the boxes)
"""
import json
import pathlib
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import build_swamp as bs

PREV = bs.ROOT / "art/previews/stages"
S, MAIN = bs.S, bs.MAIN
W, H = 480 * S, 270 * S
# name shown on stage select; the background's brightness and contrast; the near layer's brightness;
# the particles: file, how many, colour, (width, height, slant) of one, art px a game frame sideways and down
STAGES = {
    "colosseum": ("Colosseum at Sunset", 0.85, 1.0, 0.6, ("embers.png", 40, (240, 160, 80, 200), (2, 2, 0), 0.15, -0.4)),
    "fjord": ("Frozen Fjord", 0.85, 1.0, 0.7, ("snow.png", 90, (220, 230, 240, 210), (2, 2, 0), -0.3, 0.8)),
    "temple": ("Temple of the Sun", 0.68, 0.8, 0.4, ("sand.png", 60, (225, 200, 150, 150), (8, 2, 0), 1.6, 0.1)),
    "castle": ("Castle of Blossoms", 0.85, 1.0, 0.7, ("petals.png", 45, (225, 170, 195, 220), (4, 2, 0), -0.5, 0.6)),
    "pyramid": ("Serpent Pyramid", 0.85, 1.0, 0.6, ("rain.png", 120, (170, 190, 200, 110), (2, 14, -4), -3.0, 10.0)),
}


def particles(n, colour, shape, seed):
    """A W x H tile of n specks that wraps both ways (each is drawn again one tile over where it crosses an edge)."""
    rng = np.random.default_rng(seed)
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)
    w, h, slant = shape
    for _ in range(n):
        x, y = int(rng.integers(0, W)), int(rng.integers(0, H))
        for ox in (0, -W):
            for oy in (0, -H):
                if slant:
                    d.line((x + ox, y + oy, x + ox + slant, y + oy + h), fill=colour, width=w)
                else:
                    d.rectangle((x + ox, y + oy, x + ox + w - 1, y + oy + h - 1), fill=colour)
    return im


def build(name):
    title, bright, contrast, near_dark, (pfile, n, colour, shape, dx, dy) = STAGES[name]
    raw, out = PREV / name / "raw", bs.ROOT / "art/stages" / name
    out.mkdir(parents=True, exist_ok=True)
    far = Image.open(raw / "bg.png").convert("RGB")
    w = far.height * 16 // 9
    far = far.crop(((far.width - w) // 2, 0, (far.width - w) // 2 + w, far.height)).resize((W, H), Image.BOX)
    far = ImageEnhance.Brightness(ImageEnhance.Contrast(far).enhance(contrast)).enhance(bright)
    far.quantize(40, dither=Image.Dither.NONE).convert("RGB").save(out / "far.png")
    near = bs.layer(raw / "near.png", W + 96, 24, near_dark)            # 48 art px to spare each side
    near.save(out / "near.png")
    particles(n, colour, shape, len(name)).save(out / pfile)
    bs.fitted(raw / "slab.png").save(out / "main.png")                  # asserts the fit
    man = {"_note": "Layers in draw order, all behind the fighters and the effects; same format as "
                    "art/stages/swamp/stage.json. `scroll` and `scroll_y` are art px a game frame sideways and down, "
                    "wrapping both ways (the tile is the view's size). Made by tools/art/stages/build_stages.py from "
                    "Higgsfield pictures (docs/ai_assets.md); the particle tile is drawn by that script.",
           "name": title, "thumb": "thumb.png", "size": [W, H], "geometry": bs.geometry(),
           "layers": [{"file": "far.png", "at": [0, 0], "parallax": 0.1},
                      {"file": "near.png", "at": [-48, H - near.height], "parallax": 0.6},
                      {"file": pfile, "at": [0, 0], "parallax": 0.8, "scroll": dx, "scroll_y": dy},
                      {"file": "main.png", "at": [MAIN[0] * S, MAIN[1] * S], "parallax": 1.0}]}
    (out / "stage.json").write_text(json.dumps(man, indent=1), encoding="utf-8")
    bs.stage(man, 30, out).convert("RGB").resize((160, 90), Image.LANCZOS).save(out / "thumb.png")
    return man, out


def still(name, man, out, boxes):
    img = bs.stage(man, 30, out)
    glad = Image.open(bs.ROOT / "art/frames/gladiator/idle.png").convert("RGBA").crop((0, 0, 192, 160))
    img.alpha_composite(glad, (150 * S - 96, 200 * S - 144))
    img.alpha_composite(glad.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (330 * S - 96, 200 * S - 144))
    d = ImageDraw.Draw(img)
    if boxes:
        x0, y0, x1, y1 = (v * S for v in MAIN)
        d.rectangle((x0, y0, x1 - 1, y1 - 1), outline=(255, 60, 60, 255))
        for x in (x0, x1):
            d.ellipse((x - 4, y0 - 4, x + 4, y0 + 4), outline=(0, 255, 255, 255))
    d.text((10, 8), STAGES[name][0], fill=(255, 255, 255, 255))
    return img.convert("RGB")


if __name__ == "__main__":
    built = {n: build(n) for n in STAGES}
    for boxes in (False, True):
        sheet = Image.new("RGB", (W * 2, H * 3))
        for i, n in enumerate(built):
            sheet.paste(still(n, *built[n], boxes), (i % 2 * W, i // 2 * H))
        thumbs = [Image.open(bs.ROOT / "art/stages" / n / "thumb.png") for n in ["swamp", *built]]
        for i, t in enumerate(thumbs):                                   # the six thumbnails in the empty corner
            sheet.paste(t.resize((320, 180), Image.NEAREST), (W + 20 + i % 2 * 340, 2 * H + 10 + i // 2 * 176))
        sheet.save(PREV / ("stages_sample_overlay.png" if boxes else "stages_sample.png"))
    print("built", *built)

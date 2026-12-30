"""pack_close.py: every map from close by, as the win screen (view/results_screen.gd) and the main menu show it: art/ui/close/<map>.png, 960 x 540,
the floor's middle on row 460; the shine on the Causeway's wet stones (causeway_shine.png) and the thin blade under a title (blade.png).
Raw folders: the maps' drawings (W<n>_<map>.png, V_<map>.png, as tools/art/stages/build_maps6.py and build_old3.py, which give the colours); and
causeway_deep.png, the Causeway with a deeper deck. The three oldest maps are put together from their layers in art/stages/.
Usage: python -B tools/art/ui/pack_close.py <raw folder> <deep raw folder>
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "art/ui/close"
STAGES = ROOT / "art/stages"
CUT = {  # map: its drawing, and where the screen lies in it
    "montsaintmichel": ("W7_montsaintmichel", 250, 98), "cloudstep": ("W1_cloudstep", 230, 112), "hotgates": ("W2_hotgates", 150, 106),
    "steppe": ("W3_steppe", 208, 71), "citadel": ("W4_citadel", 205, 86), "oldstones": ("W5_oldstones", 238, 116),
    "quay": ("W6_quay", 340, 52), "pyramid": ("W13_pyramid", 206, 85), "harlech": ("W8_harlech", 330, 108), "hohenwerfen": ("W9_hohenwerfen", 150, 63),
    "malbork": ("W10_malbork", 130, 108), "grove": ("W11_grove", 240, 121), "fleet": ("W12_fleet", 230, 90), "fjord": ("V_fjord", 240, 108), "swamp": ("V_swamp", 214, 104)}
OLD = {"colosseum": 340, "temple": 330, "castle": 330}  # map: where its deck starts
DOWN = 52  # px the three are moved down, their sky drawn out to the top
SKY = {"castle": (0, 72), "temple": (125, 230)}  # the rows drawn out, as StageView.SKY_BANDS
DEEP = 372, 122  # the Causeway's: the title shows the same drawing at 0.5928
BACK, EDGE = 430, 495  # the back and the front edge of the bridge's deck on the screen
DARK = 18, 10, 12


def save(im, name):
    im.quantize(200, dither=0).save(OUT / (name + ".png"), optimize=True)


def bare(im, clean, name):
    """The drawing without its platforms: their spots (build_maps6.py, SPEC "bare") from the clean picture of it."""
    sys.path.insert(0, str(ROOT / "tools/art/stages"))
    import build_maps6 as b
    k = im.width / (b.SPEC[name]["size"][0] if "size" in b.SPEC[name] else 960)  # its outlines are in px of that width
    spot = Image.new("L", im.size)
    for one in b.SPEC[name]["bare"]:
        ImageDraw.Draw(spot).polygon([(x * k, y * k) for x, y in one], fill=255)
    return Image.composite(clean.convert("RGB").resize(im.size, Image.LANCZOS), im, spot.filter(ImageFilter.GaussianBlur(2)))


def sharp(im):
    return im.filter(ImageFilter.UnsharpMask(1, 70, 4))


def old_map(name, x):
    far = Image.open(STAGES / name / "far.png").convert("RGB")
    deck = [l for l in json.loads((STAGES / name / "stage.json").read_text(encoding="utf-8"))["layers"] if l["file"] == "main.png"][0]
    a, b = SKY.get(name, (0, 130))
    out = Image.new("RGB", (960, 540))
    out.paste(far.crop((0, 0, 960, a)), (0, 0))
    out.paste(far.crop((0, a, 960, b)).resize((960, b - a + DOWN), Image.BICUBIC), (0, a))
    out.paste(far.crop((0, b, 960, 540 - DOWN)), (0, b + DOWN))
    main = Image.open(STAGES / name / "main.png").convert("RGBA")
    out.paste(main, (x, deck["at"][1] + DOWN), main)
    return out


def causeway(title, deep):
    sys.path.insert(0, str(ROOT / "tools/art/stages"))
    import build_old3 as old
    import build_maps6 as b
    far = Image.open(title / "V_causeway_sides.png").convert("RGB")
    im = Image.open(deep / "causeway_deep.png").convert("RGB").resize(far.size, Image.NEAREST)
    save(sharp(old.veiled(b.matched(im, far)).crop((*DEEP, DEEP[0] + 960, DEEP[1] + 540))), "causeway")
    y, x = np.mgrid[:540, :960]
    p = np.asarray(Image.open(OUT / "causeway.png").convert("RGB"), float)
    g = p.mean(axis=2)
    soft = np.asarray(Image.fromarray(g.astype(np.uint8)).filter(ImageFilter.BoxBlur(12)), float)
    k = np.round(np.clip((g - soft - 5) / 22, 0, 1) * np.clip(1 - np.abs(x - 560) / 420, 0, 1) ** 0.5 * 8) / 8
    shine = np.dstack([np.clip(p * 1.5 + 50, 0, 255), k * 160]).astype(np.uint8)
    shine[shine[..., 3] == 0] = 0
    Image.fromarray(shine[BACK:EDGE]).save(OUT / "causeway_shine.png", optimize=True)


def blade(n, thick=3):
    """A thin blade n px long, its bright edge over a dark one, running out to a point on the right."""
    o = np.zeros((9, n, 4), np.uint8)
    for i in range(n):
        w = min(1, (n - i) / 125)
        h = thick * w
        o[4, i] = (*((255, 246, 220) if h > 0.55 else (226, 178, 110)), int(255 * min(1, 0.35 + w)))
        if h > 1.5:
            o[5, i] = 214, 158, 84, 255
        if h > 2.4:
            o[6, i] = 120, 72, 44, 255
        if h > 0.8:
            o[7 if h > 2.4 else 6 if h > 1.5 else 5, i] = (*DARK, 190)
    return Image.fromarray(o)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    raw, deep = Path(sys.argv[1]), Path(sys.argv[2])
    for name, (file, x, y) in CUT.items():
        im, clean = Image.open(raw / (file + ".png")).convert("RGB"), raw / (file + "_clean.png")
        save(sharp(im.crop((x, y, x + 960, y + 540))), name)
        if clean.exists():
            save(sharp(bare(im, Image.open(clean), name).crop((x, y, x + 960, y + 540))), name + "_bare")
    for name, x in OLD.items():
        save(old_map(name, x), name)
    causeway(raw, deep)
    blade(960).save(OUT / "blade.png", optimize=True)
    print([(q.name, q.stat().st_size // 1024) for q in sorted(OUT.glob("*.png"))])

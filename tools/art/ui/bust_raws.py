"""A drawn bust -> art/ui/raw/portraits/<fighter>.png (420 x 420), the form portrait_art.py, arena_art.py and
hud_heads.py read: cut off its flat grey backdrop and set on the roster's stormy plum sky.
    python -B tools/art/ui/bust_raws.py <folder of <fighter>_bust_1.png> <fighter> [<fighter> ...]
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

OUT = Path("art/ui/raw/portraits")
KEY = (255, 0, 255)
POCKETS = {"horse_archer": [(0.82, 0.47), (0.82, 0.3), (0.82, 0.62)]}  # backdrop shut in by the drawing (between bow and string), as fractions


def plum_sky(n: int = 420) -> Image.Image:
    """The causeway's own dusk clouds, in the three plum tones the other tools know as sky."""
    far = Image.open("art/stages/causeway/far.png").convert("L").crop((400, 20, 610, 230)).resize((n, n), Image.NEAREST)
    l = np.asarray(far).astype(float); l = (l - l.min()) / max(l.max() - l.min(), 1)
    ramp = np.array([(70, 46, 72), (84, 55, 85), (98, 64, 98)], float)
    return Image.fromarray(ramp[np.clip((l * 3).astype(int), 0, 2)].astype(np.uint8))


def raw(src: Path) -> Image.Image:
    im = Image.open(src).convert("RGB")
    back0 = np.array(im.getpixel((0, 0)), int)
    for fx, fy in POCKETS.get(src.stem.replace("_bust_1", ""), []):
        at = (int(fx * im.width), int(fy * im.height))
        if np.abs(np.array(im.getpixel(at), int) - back0).max() < 36:  # only where it really is backdrop
            ImageDraw.floodfill(im, at, KEY, thresh=36)
    for corner in ((0, 0), (im.width - 1, 0), (0, im.height - 1), (im.width - 1, im.height - 1)):
        if im.getpixel(corner) != KEY:
            ImageDraw.floodfill(im, corner, KEY, thresh=36)  # the backdrop, up to the drawing's dark outline
    im = im.resize((420, 420), Image.NEAREST)
    a = np.asarray(im); back = (a == KEY).all(-1)
    assert 0.08 < back.mean() < 0.7, (src.name, back.mean())  # a backdrop was found, and the fighter was not eaten
    out = np.where(back[..., None], np.asarray(plum_sky()), a)
    return Image.fromarray(out.astype(np.uint8))


if __name__ == "__main__":
    for name in sys.argv[2:]:
        raw(Path(sys.argv[1]) / f"{name}_bust_1.png").save(OUT / f"{name}.png")
        print("raw", name)

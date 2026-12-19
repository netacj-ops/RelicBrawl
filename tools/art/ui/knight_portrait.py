"""The Knight's portrait in his fight look, and everything cut from it.
    python -B tools/art/ui/knight_portrait.py new <drawn bust on flat grey>   cut it, recolour it with the fight palette, build his pieces
    python -B tools/art/ui/knight_portrait.py old                            back to the bust before it (raw/portraits/knight_old.png)
Writes art/ui/raw/portraits/knight.png (420 px), portraits/knight.png, portraits/hud/knight_{bust,stock}.png and arena/
{relief,tile,slot,slot_off}_knight.png with the tools that make everybody's: portrait_art, hud_heads, arena_art, causeway_art.
After `old`, put hud_heads.py's HEADS["knight"] back to OLD_HEAD. Run from the repo root.
"""
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path[:0] = [str(Path(__file__).parent), str(Path(__file__).parents[1])]
import arena_art  # noqa: E402
import causeway_art  # noqa: E402
import hud_heads  # noqa: E402
import keys  # noqa: E402
import portrait_art  # noqa: E402

RAW = Path("art/ui/raw/portraits")
OLD_HEAD = (16, 1, 46)


def dusk():
    """The playable fighters' rainy dark plum ground: where two of their busts show the same pixel, that is the ground;
    what none of them shows is filled with its blurred surroundings."""
    a = [np.asarray(Image.open(RAW / f"{n}.png").convert("RGB")).astype(float) for n in ("gladiator", "ronin", "knight_old")]
    out, known = np.zeros_like(a[0]), np.zeros(a[0].shape[:2], bool)
    for i, j in ((0, 1), (0, 2), (1, 2)):
        same = (np.abs(a[i] - a[j]).sum(-1) <= 6) & (a[i][..., 2] > a[i][..., 1] + 8)
        same = ndimage.binary_erosion(ndimage.binary_closing(same), iterations=4, border_value=1) & ~known   # off the drawn outlines
        out[same], known = a[i][same], known | same
    soft = lambda v: ndimage.gaussian_filter(v, 25, truncate=8)   # noqa: E731
    fill = np.stack([soft(np.where(known, out[..., c], 0)) for c in range(3)], -1) / np.maximum(soft(known.astype(float)), 1e-12)[..., None]
    return np.where(known[..., None], out, fill)


def cut(src):
    """The drawing in the fight palette (keys.RAMPS: the same steel as his sprite) on the dusk ground, 420 px."""
    im = np.array(Image.open(src).convert("RGB")).astype(int)
    back = ~keys.cut(im)
    fig = keys.PAL[keys.palette_index(im)]
    size = (420, 420)
    small = np.asarray(Image.fromarray(fig.astype(np.uint8)).resize(size, Image.NEAREST))
    gone = np.asarray(Image.fromarray(back).resize(size, Image.NEAREST))
    return Image.fromarray(np.where(gone[..., None], dusk(), small).astype(np.uint8))


if __name__ == "__main__":
    raw = RAW / "knight.png"
    if sys.argv[1] == "old":
        shutil.copyfile(RAW / "knight_old.png", raw)
        hud_heads.HEADS["knight"] = OLD_HEAD
    else:
        if not (RAW / "knight_old.png").exists():
            shutil.copyfile(raw, RAW / "knight_old.png")
        cut(sys.argv[2]).save(raw)
    im = Image.open(raw).convert("RGB")
    portrait_art.CROP = {"knight": (0, 0, 420, 420)}
    portrait_art.main()
    part = lambda x, y, s: im.crop(tuple(round(v * 420 / 96) for v in (x, y, x + s, y + s)))  # noqa: E731
    hud_heads.vote(part(*hud_heads.BUST), 42, 24, 0.85 if np.asarray(im.convert("L")).mean() < 80 else 0.9,
                   top=0.9 if np.asarray(im.convert("L")).mean() < 80 else 0.0).save(hud_heads.OUT / "knight_bust.png")
    hud_heads.vote(part(*hud_heads.HEADS["knight"]), 15, 6, 0.8, True).save(hud_heads.OUT / "knight_stock.png")
    arena = Path("art/ui/arena")
    arena_art.relief_of_bust(raw).save(arena / "relief_knight.png")
    n = arena_art.TILE
    im.resize((n, n), Image.LANCZOS).quantize(48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(arena / "tile_knight.png")
    slots = causeway_art.slots()
    for name in ("slot_knight", "slot_off_knight"):
        slots[name].save(arena / f"{name}.png")
    print("KNIGHT PORTRAIT OK", sys.argv[1])

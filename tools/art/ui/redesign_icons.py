"""The roster icons of the owner's redesigns (2026-12-21), cropped and reduced from his own pictures; nothing is redrawn.
    python -B tools/art/ui/redesign_icons.py <folder of warrior_<picture>.png> <folder for the Ronin's new icons>
Each picture is 200 x 200 drawn pixels shown at 1024. A square round his head and shoulders is cut off its grey
backdrop and set on the roster's plum sky (art/ui/raw/portraits, 420 px), then goes through the tools that make
everybody's: portrait_art, hud_heads, arena_art, causeway_art. The Gladiator, the Knight and the Ronin are not touched:
the Ronin's new icons wait in the second folder until his new fighting art is in the game. No 15 px stock heads: cut from
the pictures they do not read; each needs a hand-set one before he is playable (hud_heads.py). Run from the repo root.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import arena_art  # noqa: E402
import bust_raws  # noqa: E402
import causeway_art  # noqa: E402
import hud_heads  # noqa: E402

PX = 1024 / 200  # one drawn pixel of the pictures
# roster id: the picture, his head's middle, the square's top and its side (drawn pixels): the 42 px bust shows that square
# (the Jaguar's ends at x 132: the owner has him lose the shield beyond it)
BOX = {
    "hoplite": ("spartan", 102, 10, 66), "huscarl": ("danish_warlord", 103, 12, 56), "celtic_champion": ("celtic_warrior", 105, 15, 60),
    "shinobi": ("shinobi", 102, 18, 56), "horse_archer": ("mongol_archer", 102, 12, 64), "jaguar": ("jaguar_aztec", 97, 20, 58),
    "medjay": ("medjay_elite", 102, 13, 56), "immortal": ("arab_immortal", 101, 8, 62), "iklwa": ("zulu", 105, 12, 62),
    "chief": ("chief", 97, 16, 66), "hussar": ("hussar", 97, 20, 64), "monk": ("monk", 103, 15, 52),
    "bestiarii": ("bestiarii", 53, 12, 58), "han_vanguard": ("han_vanguard", 107, 13, 60), "pirate": ("pirate", 100, 12, 60),
    "napoleonic": ("napoleonic", 93, 17, 62),
    "hero_of_rome": ("maximus", 103, 17, 55),  # ends short of his cape and his sword: the owner wants neither
}
MONKEY = (121, 30, 145, 62)  # its tail beside the Pirate's face, left out
RONIN = ("nodachi_samurai", 105, 15, 54)


def raw(src: Path, mid: int, top: int, side: int) -> Image.Image:
    im = Image.open(src).convert("RGB")
    n = im.width - 1
    for at in ((n // 2, 20), (3, n // 2), (n, n // 2), (3, n), (n, n)):  # not the top left: the picture's label is there
        if im.getpixel(at) != bust_raws.KEY:
            ImageDraw.floodfill(im, at, bust_raws.KEY, thresh=30)
    if src.stem == "warrior_pirate":
        im.paste(bust_raws.KEY, tuple(round(v * PX) for v in MONKEY))
    whole = side * 96 / hud_heads.BUST[2]  # the 96 px portrait round the bust's square
    x, y = mid - side / 2 - whole * hud_heads.BUST[0] / 96, float(top)
    a = np.asarray(im.crop(tuple(round(v * PX) for v in (x, y, x + whole, y + whole))).resize((420, 420), Image.NEAREST))
    parts, count = ndimage.label(~(a == bust_raws.KEY).all(-1))
    him = parts == 1 + np.argmax(ndimage.sum_labels(np.ones_like(parts), parts, range(1, count + 1)))  # no loose axe or tail
    assert 0.3 < him.mean() < 0.92, (src.name, him.mean())  # a backdrop was found, and the fighter was not eaten
    return Image.fromarray(np.where(him[..., None], a, np.asarray(bust_raws.plum_sky())).astype(np.uint8))


def pieces(name: str, im: Image.Image, ui: Path) -> None:
    """Every picture cut from his raw bust, in art/ui's own folders under `ui`."""
    for d in ("raw/portraits", "portraits/hud", "arena"):
        (ui / d).mkdir(parents=True, exist_ok=True)
    flat = lambda n: im.resize((n, n), Image.LANCZOS).quantize(48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")  # noqa: E731
    at, bust = ui / f"raw/portraits/{name}.png", ui / f"portraits/hud/{name}_bust.png"
    im.save(at)
    flat(96).save(ui / f"portraits/{name}.png")
    flat(arena_art.TILE).save(ui / f"arena/tile_{name}.png")
    arena_art.relief_of_bust(at).save(ui / f"arena/relief_{name}.png")
    dark = np.asarray(im.convert("L")).mean() < 80
    hud_heads.vote(im.crop(tuple(round(v * 420 / 96) for v in (8, 0, 88, 80))), 42, 24, 0.85 if dark else 0.9, top=0.9 if dark else 0.0).save(bust)
    for kind, cut in zip(("slot_", "slot_off_"), causeway_art.slot(bust, at)):
        assert 0.3 < (np.asarray(cut)[..., 3] > 0).mean() < 0.97, (name, "his bust lost its figure or kept its sky")
        cut.save(ui / f"arena/{kind}{name}.png")


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    for fighter, (picture, *box) in BOX.items():
        pieces(fighter, raw(folder / f"warrior_{picture}.png", *box), Path("art/ui"))
    pieces("ronin", raw(folder / f"warrior_{RONIN[0]}.png", *RONIN[1:]), Path(sys.argv[2]))
    print("REDESIGN ICONS OK", len(BOX), "and the Ronin's, aside")

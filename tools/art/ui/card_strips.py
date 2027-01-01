"""The stand-in strips of the player cards (view/player_card.gd): each card of view/profile.gd that has no picture of its own yet gets
one cut from its map's close painting, art/ui/cards/<id>.png, 320 x 56, one px a dot. A card never reads a map's painting itself:
those come in packs of their own after the game has started. A file that is there is left alone.
python tools/art/ui/card_strips.py [<folder with finished strips, 640 x 112, <id>.png>]"""
import pathlib
import re
import sys

from PIL import Image, ImageOps

ROOT = pathlib.Path(__file__).parents[3]
OUT = ROOT / "art/ui/cards"
# where the strip lies in the painting, in dots, and whether it is turned round, so that what there is to see is on the right
AT = {"castle": (160, 108, 0), "causeway": (160, 88, 0), "citadel": (160, 112, 0), "cloudstep": (0, 92, 1), "colosseum": (160, 82, 0),
      "fjord": (120, 96, 0), "grove": (90, 84, 0), "harlech": (160, 70, 0), "hohenwerfen": (0, 70, 1), "hotgates": (40, 110, 1),
      "malbork": (0, 104, 1), "montsaintmichel": (160, 92, 0), "oldstones": (100, 124, 0), "pyramid": (160, 112, 0), "quay": (160, 104, 0),
      "steppe": (160, 120, 0), "swamp": (160, 84, 0), "temple": (100, 126, 0)}
AGAIN = {"castle": (0, 14, 1), "cloudstep": (150, 50, 0), "quay": (0, 52, 1), "causeway": (150, 66, 0), "citadel": (0, 70, 1), "colosseum": (0, 60, 1), "fjord": (0, 50, 1), "grove": (40, 20, 1),
         "harlech": (0, 40, 1), "hotgates": (150, 20, 0), "malbork": (150, 44, 0), "montsaintmichel": (100, 20, 0), "oldstones": (60, 20, 0),
         "pyramid": (0, 14, 1), "steppe": (100, 30, 0), "swamp": (0, 60, 1), "temple": (110, 8, 0)}  # a second card of the map

seen: dict = {}
for card, of in re.findall(r'^\t"(\w+)": \["[^"]+", "(\w+)"\]', (ROOT / "view/profile.gd").read_text("utf-8"), re.M):
    path = OUT / (card + ".png")
    own = pathlib.Path(sys.argv[1], card + ".png") if len(sys.argv) > 1 else path
    x, y, turned = (AGAIN if of in seen else AT)[of]
    y += 34 * max(seen.get(of, 0) - 1, 0)
    seen[of] = seen.get(of, 0) + 1
    if own != path and own.exists():
        strip = Image.open(own).convert("RGB").resize((320, 56), Image.NEAREST)
    elif path.exists():
        continue
    else:
        strip = Image.open(ROOT / f"art/ui/close/{of}.png").convert("RGB").crop((2 * x, 2 * y, 2 * x + 640, 2 * y + 112)).resize((320, 56), Image.BOX)
        strip = ImageOps.mirror(strip) if turned else strip
    strip.quantize(64, dither=Image.Dither.NONE).save(path, optimize=True)
print(len(list(OUT.glob("*.png"))), "cards,", sum(p.stat().st_size for p in OUT.glob("*.png")), "bytes")

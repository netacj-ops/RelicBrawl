"""moves.py: the mask of a living map, art/stages/<id>/moves.png, for view/living.gdshaderinc: red bends as grass, green rolls as
water, blue brightens as light (soft at its edges). Outlines in px of the map's far.png, which it is as large as; read off the painting by eye.
Usage: python -B tools/art/stages/moves.py [id ...]
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[3] / "art/stages"
# id: [(channel, on or off, outline), ...], each over the ones before
MAPS = {
    "causeway": [
        ("g", 1, [(0, 498), (1408, 498), (1408, 720), (0, 720)]),
        ("g", 0, [(188, 480), (1236, 480), (1236, 530), (1166, 540), (1166, 600), (1122, 600), (1112, 556), (1090, 548), (1036, 548), (1014, 560), (1012, 600), (964, 600), (962, 560), (944, 548), (896, 548), (880, 560),
                   (876, 594), (834, 594), (826, 560), (806, 548), (742, 548), (728, 562), (726, 594), (680, 594), (676, 560), (656, 548), (610, 548), (598, 560), (592, 596), (530, 596), (524, 562), (506, 552), (462, 552),
                   (446, 566), (442, 602), (390, 602), (388, 562), (372, 550), (326, 550), (306, 566), (300, 602), (222, 602), (250, 580), (250, 540), (188, 526)]),
        ("g", 0, [(384, 640), (398, 610), (440, 594), (500, 578), (524, 580), (566, 622), (556, 634), (500, 636)]),  # the fallen stones
        ("g", 0, [(890, 636), (905, 606), (960, 588), (1000, 560), (1016, 596), (1030, 636), (980, 646)]),
        ("g", 0, [(1244, 594), (1262, 570), (1304, 562), (1344, 510), (1384, 488), (1408, 488), (1408, 632), (1334, 630), (1296, 602)]),  # the shore's rocks
        ("g", 0, [(0, 644), (40, 646), (96, 670), (126, 700), (126, 720), (0, 720)]),
        ("g", 0, [(150, 720), (196, 684), (238, 684), (276, 706), (280, 720)]),
        ("g", 0, [(300, 720), (330, 690), (396, 670), (440, 678), (510, 684), (560, 720)]),
        ("b", 1, [(1020, 340), (1090, 360), (980, 480), (700, 480)]),  # the rays under the sun
    ],
    "montsaintmichel": [
        ("r", 1, [(0, 442), (1280, 442), (1280, 720), (0, 720)]),
        ("r", 0, [(352, 488), (928, 488), (962, 518), (960, 548), (950, 592), (820, 604), (460, 604), (328, 588), (320, 548), (320, 518)]),  # the deck; the blades before its foot bend
        ("b", 1, [(960, 180), (1000, 240), (860, 470), (560, 470)]),  # the shaft from the spire
    ],
}


def mask(sid):
    size = Image.open(ART / sid / "far.png").size
    planes = {c: Image.new("L", size, 0) for c in "rgb"}
    for channel, on, outline in MAPS[sid]:
        ImageDraw.Draw(planes[channel]).polygon(outline, fill=255 * on)
    planes["b"] = planes["b"].filter(ImageFilter.GaussianBlur(24))
    return Image.merge("RGB", [planes[c] for c in "rgb"])


if __name__ == "__main__":
    for sid in sys.argv[1:] or MAPS:
        mask(sid).save(ART / sid / "moves.png", optimize=True)
        print(sid)

"""build_maps6.py: the new maps in the look of the seven (redesigns/stages2/PLAN.md, the style rules at its top) from the drawn
pictures to art/stages/<id>/, as build_stages_v2.py makes the seven.

Pictures in the raw folder, 16:9, n the map's place in MAPS:
  B<n>_<id>.png  the backdrop
  G<n>_<id>.png  the deck with its platforms on flat magenta or green; until it is there plain slabs stand in ("stand_in")
  W<n>_<id>.png  or, in place of both, one painting with its deck in it, as the seven have; WHOLE says where its deck is
  W<n>_<id>_2.png, _3.png  the same painting with only its grass, water or cloud drawn further on: the deck's foot then moves
  W<n>_<id>_clean.png  the same painting without the platforms that are painted into it, for a match without them; SPEC's "bare" says where
                 they are: polygons round each with its legs and shadow, in the px of WHOLE. Only those spots are taken from it
  L_blades.png   loose grass blades on flat magenta, for Mont-Saint-Michel's wind; until then small pixelfx petals in green
  pfx/           pixelfx frames, from pfx_frames.mjs
Drop one in and run this again. All of it goes through pixel(), so backdrop, deck and platforms have one pixel grid.
The drawing is fitted to the layout's numbers (core/stage.gd DECKS and THIN), never the numbers to the drawing: each
piece is cut out, moved and stretched sideways by 8 % at most. Over that it says REDRAW, and the edge test fails.
Layers: far, glow (added light on the backdrop's own light spot, a slow pulse), mist, weather in two depths, main,
foot. Nothing that moves is drawn by script: pixelfx (MIT) or Firefly, here only cut, tinted and laid out. fighter_lights.json gets the light.
Usage: python -B tools/art/stages/build_maps6.py <raw folder> [id ...]      or --check for its own test
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import thumbs  # noqa: E402

ART = thumbs.ROOT / "art/stages"
W, H = 960, 540
FLOOR = 400  # art px: the walking line
LIVES = 376  # art px: under this row a painting may have moving grass or water
UP = 96  # art px of sky over the screen on a map with platforms: the camera follows a fighter 48 px up there
LIGHTS = Path(__file__).parent / "fighter_lights.json"
GRAIN = 2.5  # of 255, in smooth places only
MOST = 0.08  # the most a piece may be stretched
MAPS = ["cloudstep", "hotgates", "steppe", "citadel", "oldstones", "quay", "montsaintmichel", "harlech", "hohenwerfen", "malbork", "grove", "fleet", "pyramid", "causeway", "temple", "castle",
        "fjord", "swamp", "colosseum"]
UNDER = 112 + 68
ROOM = (224, 112, 68)  # art px past each side, over and under the screen: the widest view of a large map (view/fight_camera.gd FRAME)
# Which take of a picture is used where it is not the plain one.
PICK = {"B7": "B7a_montsaintmichel"}
# Where the deck is in a W picture, in px of it at 960 wide: the row the fighters walk on, and its outline.
WHOLE = {
    "W1": (512, [[(366, 494), (918, 494), (930, 508), (934, 513), (950, 524), (956, 542), (950, 552), (946, 565), (946, 590), (337, 590), (337, 565), (333, 560), (329, 544),
                  (332, 526), (349, 513), (353, 504)],
                 [(422, 416), (541, 416), (552, 430), (552, 443), (407, 443), (406, 430), (414, 420)], [(575, 327), (700, 327), (712, 341), (712, 354), (570, 354), (568, 341), (573, 330)],
                 [(741, 416), (859, 416), (874, 430), (874, 443), (730, 443), (729, 430), (735, 420)]]),
    "W2": (512, [(413, 493), (863, 493), (883, 511), (884, 516), (898, 527), (898, 540), (895, 541), (895, 590), (880, 600), (388, 600), (388, 560), (386, 541), (383, 540),
                 (383, 527), (394, 516), (398, 506)]),
    "W3": (512, [(371, 490), (1033, 490), (1082, 526), (1082, 546), (1077, 549), (1077, 609), (338, 609), (338, 549), (328, 546), (328, 526)]),
    "W4": (512, [(337, 493), (367, 493), (367, 449), (347, 445), (347, 430), (357, 418), (518, 418), (522, 432), (522, 445), (507, 449), (507, 493), (473, 493), (473, 449),
                 (402, 449), (402, 493), (775, 493), (775, 372), (758, 368), (758, 361), (761, 343), (904, 343), (910, 361), (910, 368), (893, 372), (893, 493), (947, 493),
                 (962, 513), (978, 525), (978, 542), (972, 548), (972, 614), (307, 614), (307, 548), (302, 542), (302, 525)]),
    "W5": (512, [[(361, 493), (923, 493), (938, 508), (948, 517), (956, 528), (956, 545), (952, 547), (952, 575), (328, 578), (328, 547), (327, 545), (327, 530), (334, 516), (345, 505)],
                 [(371, 420), (385, 412), (500, 411), (517, 420), (517, 428), (505, 441), (504, 445), (512, 480), (513, 493), (524, 493), (522, 503), (480, 508), (478, 498), (476, 470),
                  (479, 446), (409, 446), (411, 496), (408, 506), (376, 503), (375, 480), (380, 442), (371, 438)],
                 [(763, 424), (775, 415), (812, 411), (892, 412), (910, 421), (910, 433), (898, 441), (903, 458), (906, 500), (872, 506), (868, 490), (868, 462), (871, 446), (802, 446),
                  (804, 458), (803, 500), (770, 503), (767, 490), (771, 452), (774, 441), (763, 434)]]),
    # painted at its size, the outline in the picture's own px: the deck runs out at the left
    "W6": (512, [(0, 490), (1052, 490), (1097, 511), (1097, 496), (1127, 496), (1127, 522), (1151, 533), (1151, 545), (1140, 546), (1140, 560), (1127, 560), (1127, 651),
                 (1097, 651), (1097, 588), (1052, 560), (833, 560), (833, 651), (799, 651), (799, 560), (609, 560), (609, 651), (575, 651), (575, 560), (305, 560),
                 (305, 651), (271, 651), (271, 560), (107, 560), (107, 651), (76, 651), (76, 560), (0, 560)]),
    "W7": (512, [(356, 497), (918, 497), (944, 518), (955, 527), (955, 536), (952, 547), (950, 548), (949, 600), (330, 600), (330, 548), (326, 547), (326, 537),
                 (323, 536), (323, 527), (333, 517), (349, 502)]),
    "W8": (396, [(199, 381), (762, 381), (796, 411), (796, 423), (794, 424), (793, 470), (168, 470), (167, 424), (164, 423), (164, 411)]),
    "W9": (365, [(227, 353), (367, 353), (367, 321), (363, 320), (363, 308), (388, 289), (573, 289), (598, 308), (598, 320), (594, 321), (594, 353), (734, 353),
           (747, 379), (747, 400), (743, 402), (743, 440), (215, 440), (215, 402), (211, 400), (211, 379)]),
    "W10": (396, [(196, 388), (210, 388), (210, 349), (206, 348), (206, 337), (229, 324), (357, 324), (357, 334), (352, 337), (352, 388), (615, 388), (615, 337),
            (609, 334), (609, 324), (738, 324), (757, 338), (757, 348), (753, 349), (753, 388), (771, 388), (786, 405), (786, 418), (783, 420), (783, 466),
            (183, 466), (183, 420), (181, 418), (181, 405)]),
    "W11": (405, [(188, 398), (211, 396), (213, 380), (219, 366), (212, 363), (212, 336), (300, 338), (390, 338), (412, 334), (415, 344), (415, 363),
            (404, 366), (414, 389), (480, 387), (560, 389), (600, 384), (640, 384), (660, 389), (740, 389), (770, 398), (791, 411), (789, 430), (776, 448),
            (700, 450), (500, 456), (300, 456), (220, 448), (172, 428), (169, 413)]),
    "W12": (384, [(244, 360), (726, 360), (730, 373), (728, 384), (719, 401), (740, 436), (767, 446), (785, 471), (733, 483), (230, 481), (202, 467),
            (237, 440), (230, 412), (225, 394), (232, 384), (244, 373)]),
    "W13": (380, [(277, 364), (685, 364), (714, 396), (714, 409), (710, 412), (710, 498), (248, 498), (248, 412), (244, 409), (244, 396)]),
    "W14": (512, [(217, 502), (1192, 502), (1216, 518), (1216, 528), (192, 528), (192, 520)]),
    "W15": (508, [(361, 492), (911, 492), (925, 505), (932, 512), (946, 522), (946, 533), (943, 534), (943, 543), (941, 545), (941, 598), (344, 598), (344, 545), (341, 543), (341, 533),
                  (339, 532), (339, 522), (349, 512), (362, 500)]),
    "W16": (514, [(374, 493), (914, 493), (926, 506), (936, 517), (951, 531), (951, 547), (946, 549), (946, 610), (337, 610), (337, 549), (333, 546), (334, 533), (344, 518), (349, 512)]),
    "W17": (510, [(375, 490), (916, 490), (922, 505), (933, 511), (941, 521), (942, 530), (947, 532), (947, 546), (942, 547), (942, 563), (936, 568), (935, 577), (906, 598),
                  (838, 625), (752, 632), (587, 636), (472, 600), (390, 583), (353, 577), (352, 563), (348, 561), (348, 547), (344, 546), (344, 531), (347, 520), (353, 509), (363, 501)]),
    "W18": (512, [(363, 491), (914, 491), (925, 500), (944, 513), (955, 522), (966, 530), (966, 603), (316, 603), (316, 530), (324, 520), (339, 511), (339, 506)]),
    "W19": (516, [(374, 498), (907, 498), (917, 508), (941, 531), (941, 543), (940, 598), (341, 598), (341, 543), (339, 538), (339, 532), (362, 508)])}
# All that moves is a pixelfx frame or a Firefly drawing (the owner: "all the art for the effects is made with firefly and pixel fx"):
# three tiles of the seven that are pixelfx, and frames of pfx_frames.mjs in <raw>/pfx. The seven's other tiles were drawn by script.
PETALS, SAND, RAIN, SNOW = "castle/petals", "temple/sand", "causeway/rain", "fjord/snow"
MIST, MOTES0, MOTES1, LEAVES = "fog", "flies0", "flies1", "leaves"
GUST = lambda px: {"px": px, "period": 540}  # all of a map's wind swells together, 9 s
FLIES = {"period": 210, "min": 0.0, "max": 0.8}


def w(src, share, colour, parallax, scroll, scroll_y, alpha, y=0, pulse=None, most=999, gust=None):
    """One weather layer: whose tile, how much of it, its colour ("rim", "ambient" or its own), and how it moves; `most`: no speck
    of more px (the petals' tile without its open blossoms)."""
    return dict(tile=(src, share, colour, most), y=y, layer={"parallax": parallax, "scroll": scroll, "scroll_y": scroll_y, "alpha": alpha, **({"gust": gust} if gust else {})}
                if pulse is None else {"parallax": parallax, "pulse": pulse})


# Per map: its name (and a short one for the select's tile), main [left, right] and platforms [left, right, top] in world px
# (core/stage.gd), the glow's colour where it is not the sky's own, and its weather from the back to the front.
SPEC = {
    "cloudstep": dict(name="Monastery Above the Clouds", short="Cloud Monastery", main=[95, 385], room=(160, 112, 68), size=(1280, 720), foot="cloud", sun={"period": 1500, "min": 0.15, "max": 0.5},
        thin=[[125, 195, 156], [285, 355, 156], [205, 275, 112]],
        bare=[[(560, 318), (722, 318), (722, 364), (560, 364)], [(396, 406), (562, 406), (562, 454), (396, 454)], [(718, 406), (886, 406), (886, 454), (718, 454)],
              [(390, 499), (560, 499), (560, 530), (390, 530)], [(714, 499), (898, 499), (898, 536), (714, 536)]],  # the three stones and two shadows on the deck
        mood={"dir": [-0.75, -0.66], "key": "#faf0d0", "lit": 1.06, "ambient": "#98a4a0", "ambient_strength": 0.4, "exposure": 0.8, "shadow": "#34423e",
              "shade": 0.46, "outline": 0.35, "cast": {"lean": 0.4, "alpha": 0.5}, "haze": ["#e2e6dc", 0.12], "edges": 0.38, "front": 0.32, "pool": 0.12, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [84, 46], "colour": "#faf7e3", "reach": 460, "strength": 1.0}]},
        weather={
            "wisps": w(MIST, 1, "#d8dedc", 0.3, 0.1, 0, 0.4, 150), "mist": w(MIST, 1, "#dce2e0", 0.4, 0.2, 0, 0.6, 330),
            "weather_far": w(MOTES0, 0.2, "#f4ecd0", 0.5, 0.05, -0.05, 0.35), "weather": w(MOTES1, 0.12, "#f8f0d8", 0.8, 0.08, -0.06, 0.45)}),
    "hotgates": dict(name="The Hot Gates", main=[120, 360], thin=[], room=(160, 112, 68), size=(1280, 720), sun={"period": 1500, "min": 0.15, "max": 0.4}, glitter=(310, 606, 380), glow="#f0b070",
        mood={"dir": [0.86, -0.51], "key": "#fbd490", "lit": 1.08, "ambient": "#7c7064", "ambient_strength": 0.42, "exposure": 0.74, "shadow": "#1e1a18",
              "shade": 0.5, "outline": 0.5, "cast": {"lean": -0.55, "alpha": 0.62}, "haze": ["#b89c78", 0.12], "edges": 0.48, "front": 0.36, "pool": 0.12, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [385, 126], "colour": "#fbe49f", "reach": 460, "strength": 1.0}]},
        weather={
            "mist": w(MIST, 1, "#a09888", 0.4, 0.15, 0, 0.4, 330), "weather_far": w(SAND, 0.3, "#d8b080", 0.5, 0.45, -0.12, 0.25),
            "weather": w(MOTES0, 0.15, "#f0c080", 0.8, 0.1, -0.1, 0.5)}),
    "steppe": dict(name="Sea of Grass", main=[60, 420], thin=[], room=ROOM, size=(1408, 792), sun={"period": 960, "min": 0.1, "max": 0.7},
        mood={"dir": [0.82, -0.57], "key": "#fff2b4", "lit": 1.08, "ambient": "#8c8468", "ambient_strength": 0.42, "exposure": 0.75, "shadow": "#2e2a1c",
              "shade": 0.5, "outline": 0.4, "cast": {"lean": -0.5, "alpha": 0.62}, "haze": ["#d8c488", 0.12], "edges": 0.45, "front": 0.36, "pool": 0.14, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [433, 65], "colour": "#fdfcd4", "reach": 460, "strength": 1.0, "wave": [0.8, 1.0, 16]}]},
        weather={
            "mist": w(MIST, 1, "#c8b888", 0.4, 0.3, 0, 0.3, 330), "weather_far": w(SAND, 0.6, "#e8d8a0", 0.5, 0.6, 0.1, 0.35),
            "weather": w(PETALS, 0.25, "#d8c080", 0.8, 1.1, 0.25, 0.8, most=20)}),  # blown grass
    "citadel": dict(name="Citadel of Lamps", main=[80, 400], thin=[[96, 179, 157], [299, 374, 120]], room=(160, 112, 68), size=(1280, 720), foot="mist", glow="#f0b860",
        bare=[[(338, 408), (530, 408), (530, 488), (542, 492), (542, 521), (328, 521), (328, 492), (338, 488)],
              [(748, 333), (920, 333), (920, 488), (932, 492), (932, 521), (743, 521), (743, 492), (748, 488)]],
        sun={"period": 230, "min": 0.15, "max": 0.3}, lamps=[(94, 172, 130, 0.3), (396, 500, 44, 0.4), (604, 502, 44, 0.4)],
        mood={"dir": [-0.86, -0.51], "key": "#f8cc84", "lit": 1.06, "ambient": "#4e5a74", "ambient_strength": 0.42, "exposure": 0.78, "shadow": "#10162a",
              "shade": 0.52, "outline": 0.68, "cast": {"lean": 0.55, "alpha": 0.62}, "haze": ["#6c7e9c", 0.12], "edges": 0.55, "front": 0.4, "pool": 0.12, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "lamp", "kind": "fire", "at": [47, 85], "colour": "#fdc870", "reach": 420, "strength": 1.0, "wave": [0.93, 1.0, 2.2]},
                         {"id": "moon", "kind": "moon", "at": [153, 52], "colour": "#a4b2cc", "reach": 420, "strength": 0.3}]},
        weather={
            "mist": w(MIST, 1, "#5c6c88", 0.4, 0.12, 0, 0.4, 330),
            "weather_far": w(MOTES0, 0.35, "#e09040", 0.5, 0, 0, 1, 0, {**FLIES, "phase": 0.0}),  # lantern motes
            "weather": w(MOTES1, 0.35, "#f0a850", 0.8, 0, 0, 1, 0, {**FLIES, "period": 170, "phase": 0.5})}),
    "oldstones": dict(name="Ring of the Old Stones", short="Old Stones", main=[90, 390], thin=[[106, 178, 155], [301, 375, 155]],
        bare=[[(356, 400), (536, 400), (536, 484), (744, 484), (744, 400), (930, 400), (930, 484), (964, 516), (964, 584), (320, 584), (320, 516), (356, 484)]],  # and the whole deck: it came back a little otherwise
        room=(160, 112, 68), size=(1280, 720), foot="mist",
        sun={"period": 1080, "min": 0.1, "max": 0.45}, glow="#c4d4dc",
        mood={"dir": [0.12, -0.99], "key": "#e2eaf0", "lit": 1.06, "ambient": "#74808a", "ambient_strength": 0.42, "exposure": 0.75, "shadow": "#1c2226",
              "shade": 0.5, "outline": 0.5, "cast": {"lean": -0.08, "alpha": 0.58}, "haze": ["#a8b8c0", 0.13], "edges": 0.5, "front": 0.38, "pool": 0.16, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sky", "kind": "sun", "at": [262, 21], "colour": "#d6e0ea", "reach": 420, "strength": 1.0, "wave": [0.8, 1.0, 18]}]},
        weather={
            "mist": w(MIST, 1, "#94a4ac", 0.4, 0.12, 0, 0.6, 335), "weather_far": w(MOTES0, 0.2, "#c4d0d4", 0.5, -0.2, 0.02, 0.3),  # seeds on the wind
            "weather": w(PETALS, 0.12, "#a8a078", 0.8, -0.9, 0.2, 0.6, most=20)}),
    # the owner: "I like it running all the way to the side ... the bridge goes all the way to the left"
    "quay": dict(name="Smugglers' Cave", main=[-300, 450], thin=[[204, 276, 154]], sling=0, hung=[(83, 1292, 390, 290)], room=ROOM, foot="mist", glitter=(316, 600, 50), glow="#f7ce88",
        sun={"period": 1500, "min": 0.1, "max": 0.3},
        lamps=[(64, 374, 60, 0.45), (104, 141, 26, 0.3), (370, 148, 26, 0.3), (39, 204, 26, 0.3), (458, 251, 26, 0.3), (111, 71, 26, 0.3)],
        mood={"dir": [0.9, -0.43], "key": "#f7ce88", "lit": 1.08, "ambient": "#4c545a", "ambient_strength": 0.42, "exposure": 0.72, "shadow": "#10161a",
              "shade": 0.5, "outline": 0.55, "cast": {"lean": -0.6, "alpha": 0.62}, "haze": ["#5a5a54", 0.1], "edges": 0.5, "front": 0.36, "pool": 0.1, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "sun", "kind": "sun", "at": [507, 86], "colour": "#f7ce88", "reach": 460, "strength": 1.0},
                         {"id": "lamp", "kind": "fire", "at": [32, 187], "colour": "#ffa857", "reach": 110, "strength": 0.6, "wave": [0.94, 1.0, 2.6]}]},
        weather={
            "mist": w(MIST, 1, "#4e565a", 0.4, -0.1, 0, 0.3, 330), "weather_far": w(MOTES0, 0.3, "#d8b070", 0.5, -0.05, 0.03, 0.4),  # dust in the evening light
            "weather": w(MOTES1, 0.2, "#e8c080", 0.8, -0.08, 0.05, 0.5)}),
    # the owner: "It should be pale green with grass and wind"; it blows one way, to the right
    "montsaintmichel": dict(name="Mont-Saint-Michel", main=[90, 390], thin=[], room=(160, 112, 68), size=(1280, 720), sun={"period": 1080, "min": 0.1, "max": 0.45},
        mood={"dir": [0.74, -0.68], "key": "#fbfbed", "lit": 1.06, "ambient": "#8c9c80", "ambient_strength": 0.42, "exposure": 0.78, "shadow": "#28341f",
              "shade": 0.48, "outline": 0.45, "cast": {"lean": -0.42, "alpha": 0.54}, "haze": ["#d8e4c8", 0.12], "edges": 0.44, "front": 0.34, "pool": 0.14, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [399, 54], "colour": "#fbfbed", "reach": 460, "strength": 1.0, "wave": [0.8, 1.0, 18]}]},
        weather={
            "mist": w(MIST, 1, "rim", 0.4, 0.35, 0, 0.4, 335, gust=GUST(14)),
            "weather_far": w("blades", 0.6, "#84a078", 0.5, 0.8, 0.08, 0.45, gust=GUST(30)),
            "seeds": w(PETALS, 0.1, "#94ac80", 0.65, 1.1, 0.12, 0.6, most=9, gust=GUST(42)),
            "weather": w("blades", 1, "#678659", 0.8, 1.4, 0.16, 0.7, gust=GUST(55))}),
    # the large maps (the owner: "3 new historical medieval castle maps that are just larger in general"): `room` past the screen; `sun`: how its
    # light spot swells, a cloud that passes; `mood`: view/lighting.gd's block, "lights" its sources in world px
    "harlech": dict(name="Harlech, the Sea Castle", short="Harlech", main=[30, 450], thin=[], room=ROOM, foot="mist", glitter=(262, 380), sun={"period": 960, "min": 0.1, "max": 1.0},
        mood={"dir": [-0.85, -0.52], "key": "#f0d9a0", "ambient": "#7e8a94", "exposure": 0.74, "shadow": "#1e262e", "shade": 0.5,
              "cast": {"lean": 0.55, "alpha": 0.6}, "haze": ["#b9b7a6", 0.14], "edges": 0.4, "front": 0.34, "lit": 1.08, "pool": 0.12, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [-16, 72], "colour": "#f0d9a0", "reach": 460, "strength": 1.0, "wave": [0.65, 1.0, 16]}]},
        weather={
            "mist": w(MIST, 1, "#8c989e", 0.4, -0.2, 0, 0.5, 330), "weather_far": w(RAIN, 1, "#8c9aa0", 0.5, -0.4, 6.0, 0.22),
            "spray": w(SAND, 0.8, "#c8d4d4", 0.6, -0.7, -0.12, 0.3), "weather": w(RAIN, 1, "#a8b4b8", 0.8, -0.6, 9.0, 0.34)}),
    "hohenwerfen": dict(name="Hohenwerfen, the Winter Pass", short="Hohenwerfen", main=[57, 423], thin=[[166, 314, 154]], room=ROOM, foot="mist",
        bare=[[(356, 283), (606, 283), (606, 350), (742, 350), (754, 377), (754, 406), (204, 406), (204, 377), (216, 350), (356, 350)]],  # and all of the snow on the wall: it came back a little otherwise
        sun={"period": 1800, "min": 0.75, "max": 0.95},
        mood={"dir": [0.9, -0.44], "key": "#e8b088", "ambient": "#8c98a8", "exposure": 0.78, "shadow": "#2c3440", "shade": 0.46,
              "cast": {"lean": -0.62, "alpha": 0.52}, "haze": ["#c8ccd2", 0.14], "edges": 0.34, "front": 0.3, "lit": 1.06, "pool": 0.1, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [492, 90], "colour": "#e0a070", "reach": 460, "strength": 1.0, "wave": [0.95, 1.0, 30]}]},
        weather={
            "mist": w(MIST, 1, "#c0c8d0", 0.4, -0.15, 0, 0.6, 330), "weather_far": w(SNOW, 1, "#d4dae4", 0.5, -0.2, 0.45, 0.7),
            "weather": w(SNOW, 1, "#f0f0ee", 0.8, -0.35, 0.8, 0.85)}),
    "malbork": dict(name="Malbork, the Brick Courtyard", short="Malbork", main=[36, 444], thin=[[57, 152, 154], [328, 423, 154]], room=ROOM, foot="mist",
        bare=[[(198, 318), (364, 318), (364, 384), (372, 386), (372, 407), (194, 407), (194, 386), (198, 384)],
              [(600, 318), (764, 318), (764, 384), (770, 386), (770, 407), (604, 407), (600, 384)]],
        sun={"period": 130, "min": 0.55, "max": 0.8}, fire=[[27, 99, 2]],
        mood={"dir": [-0.9, -0.44], "key": "#f0a860", "lit": 1.08, "ambient": "#5c5a62", "ambient_strength": 0.42, "exposure": 0.72, "shadow": "#14100e",
              "shade": 0.5, "outline": 0.6, "cast": {"lean": 0.5, "alpha": 0.68}, "haze": ["#7c8088", 0.12], "edges": 0.55, "front": 0.4, "pool": 0.12, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "basket", "kind": "fire", "at": [26, 110], "colour": "#f0a048", "reach": 420, "strength": 1.0, "wave": [0.85, 1.0, 1]},
                         {"id": "moon", "kind": "moon", "at": [343, -50], "colour": "#8088a0", "reach": 520, "strength": 0.25},
                         *({"id": "torch%d" % n, "kind": "fire", "at": at, "colour": "#b87838", "reach": 40, "strength": 0.3, "wave": [0.8, 1.0, s]} for n, (at, s) in
                           enumerate([([-84, 22], 1.1), ([170, 47], 0.9), ([367, 47], 1.3), ([557, 22], 1.0), ([105, 135], 1.2), ([303, 134], 0.8)]))]},
        weather={
            "mist": w(MIST, 1, "#8a929a", 0.4, 0.15, 0, 0.5, 330), "weather_far": w(LEAVES, 0.05, "#7a4226", 0.5, 0.5, 0.4, 0.8),
            "weather": w(LEAVES, 0.04, "#98522c", 0.8, 0.8, 0.6, 0.9)}),
    "grove": dict(name="The Hidden Grove", main=[32, 448], thin=[[56, 196, 154]], room=ROOM, foot="mist",
        bare=[[(205, 328), (422, 328), (422, 380), (426, 400), (418, 416), (190, 416), (176, 404), (182, 392), (204, 384)]], sun={"period": 480, "min": 0.3, "max": 0.9},
        mood={"dir": [0.6, -0.8], "key": "#e4e8b0", "ambient": "#7c9080", "exposure": 0.74, "shadow": "#18261c", "shade": 0.48, "outline": 0.4,
              "cast": {"lean": -0.35, "alpha": 0.56}, "haze": ["#a8bca0", 0.14], "edges": 0.42, "front": 0.36, "lit": 1.08, "pool": 0.12, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [417, -49], "colour": "#e4e8b0", "reach": 420, "strength": 1.0, "wave": [0.8, 1.0, 8]}]},
        weather={
            "mist": w(MIST, 1, "#a4b8a4", 0.4, 0.12, 0, 0.7, 330), "weather_far": w(MOTES0, 0.4, "#c8d488", 0.5, 0.08, -0.05, 0.4),
            "weather": w(MOTES1, 0.6, "#e4e8b0", 0.8, 0.12, -0.08, 0.9)}),
    # painted anew for the wider view (the owner: "more detailed with a better pronounced light source"); its floor lies lower than the others'
    "pyramid": dict(name="The Summit at Dawn", main=[96, 385], floor=408, thin=[], room=(160, 112, 68), sun={"period": 1200, "min": 0.3, "max": 0.9},
        fire=[(154, 170, 1), (323, 170, 1)],
        mood={"dir": [-0.8, -0.6], "key": "#f4e4b0", "lit": 1.08, "ambient": "#6e746c", "ambient_strength": 0.38, "exposure": 0.76, "shadow": "#1c2420",
              "shade": 0.48, "outline": 0.4, "cast": {"lean": 0.5, "alpha": 0.6}, "haze": ["#c8bc98", 0.12], "edges": 0.45, "front": 0.36, "pool": 0.14, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [18, 28], "colour": "#f9f4cd", "reach": 460, "strength": 1.0, "wave": [0.8, 1.0, 20]},
                         {"id": "bowl0", "kind": "fire", "at": [154, 164], "colour": "#f0a048", "reach": 50, "strength": 0.3, "wave": [0.8, 1.0, 0.9]},
                         {"id": "bowl1", "kind": "fire", "at": [323, 164], "colour": "#f0a048", "reach": 50, "strength": 0.3, "wave": [0.8, 1.0, 1.2]}]},
        weather={
            "mist": w(MIST, 1, "#c4bca0", 0.4, 0.12, 0, 0.35, 330), "weather_far": w(SAND, 0.3, "#d8c890", 0.5, 0.3, -0.06, 0.3),
            "weather": w(MOTES0, 0.2, "#f0dc98", 0.8, 0.1, -0.12, 0.55)}),
    "fleet": dict(name="The Burning Fleet", main=[75, 405], thin=[[110, 180, 154], [300, 370, 154]], hung=[(28, 700, 440, 380), (758, 1296, 480, 270)], room=(160, 112, 68), foot="mist", sun={"period": 150, "min": 0.4, "max": 0.75},
        fire=[[424, 142, 2], [130, 138, 1]], glitter=(296, 528),
        mood={"dir": [0.93, -0.36], "key": "#f0985a", "lit": 1.08, "ambient": "#56606e", "ambient_strength": 0.42, "exposure": 0.73, "shadow": "#10141a",
              "shade": 0.5, "outline": 0.6, "cast": {"lean": -0.55, "alpha": 0.66}, "haze": ["#6c7684", 0.12], "edges": 0.5, "front": 0.4, "pool": 0.12, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "ship", "kind": "fire", "at": [425, 130], "colour": "#f08a3a", "reach": 420, "strength": 1.0, "wave": [0.85, 1.0, 1.2]},
                         {"id": "moon", "kind": "moon", "at": [30, 5], "colour": "#8c9ab0", "reach": 420, "strength": 0.3},
                         *({"id": "ship%d" % (n + 2), "kind": "fire", "at": at, "colour": "#d87830", "reach": 90, "strength": 0.3, "wave": [0.8, 1.0, s]} for n, (at, s) in
                           enumerate([([125, 133], 0.9), ([270, 136], 1.3), ([555, 142], 1.1)]))]},
        weather={
            "mist": w(MIST, 1, "#56616c", 0.4, -0.15, 0, 0.45, 330), "weather_far": w(MOTES0, 0.35, "#e07830", 0.5, -0.12, -0.3, 0.7),  # sparks off the ships
            "weather": w(MOTES1, 0.25, "#f09040", 0.8, -0.2, -0.45, 0.8)}),
    "temple": dict(name="Temple of the Sun", main=[97, 384], floor=396, thin=[], room=(160, 112, 68), size=(1280, 720), dust="#efe6e0", keep=("sand.png",), sun={"period": 1500, "min": 0.05, "max": 0.25},
        mood={"dir": [0.12, -0.99], "key": "#fff0c8", "lit": 1.05, "ambient": "#a88c68", "ambient_strength": 0.4, "exposure": 0.78, "shadow": "#4a3420",
              "shade": 0.5, "outline": 0.45, "cast": {"lean": -0.08, "alpha": 0.56}, "haze": ["#ecd09c", 0.12], "edges": 0.42, "front": 0.34, "pool": 0.12, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [272, -1], "colour": "#fff4d8", "reach": 480, "strength": 1.0}]},
        weather={"sand": dict(tile=None, y=0, layer={"parallax": 0.8, "scroll": 0.8, "scroll_y": 0.15, "alpha": 0.5})}),
    "castle": dict(name="Castle of Blossoms", main=[94, 387], floor=402, thin=[], room=(160, 112, 68), size=(1280, 720), dust="#b9b5b0", keep=("petals.png",), sun={"period": 1800, "min": 0.05, "max": 0.2},
        mood={"dir": [-0.82, -0.57], "key": "#cfd8ee", "lit": 1.06, "ambient": "#4c5878", "ambient_strength": 0.42, "exposure": 0.72, "shadow": "#0c1020",
              "shade": 0.52, "outline": 0.6, "cast": {"lean": 0.45, "alpha": 0.66}, "haze": ["#7484a8", 0.13], "edges": 0.52, "front": 0.4, "pool": 0.14, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "moon", "kind": "moon", "at": [48, 14], "colour": "#c4cada", "reach": 460, "strength": 1.0}]},
        weather={"petals": dict(tile=None, y=0, layer={"parallax": 0.8, "scroll": -0.3, "scroll_y": 0.5, "alpha": 0.6})}),
    "fjord": dict(name="Frozen Fjord", main=[96, 386], floor=398, thin=[], room=(160, 112, 68), size=(1280, 720), dust="#e8eef5", keep=("snow.png",), sun={"period": 1500, "min": 0.05, "max": 0.25},
        mood={"dir": [0.18, -0.98], "key": "#fbf0d8", "lit": 1.05, "ambient": "#8496a8", "ambient_strength": 0.42, "exposure": 0.8, "shadow": "#28323e",
              "shade": 0.5, "outline": 0.42, "cast": {"lean": -0.1, "alpha": 0.5}, "haze": ["#ccd6de", 0.12], "edges": 0.4, "front": 0.32, "pool": 0.12, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [253, 111], "colour": "#fbf9e7", "reach": 440, "strength": 1.0}]},
        weather={"snow": dict(tile=None, y=0, layer={"parallax": 0.8, "scroll": -0.3, "scroll_y": 0.8, "alpha": 0.8})}),
    "swamp": dict(name="Glowroot Swamp", main=[90, 390], thin=[], room=(160, 112, 68), size=(1280, 720), dust="#8f9a80", foot="mist", sun={"period": 1080, "min": 0.1, "max": 0.45},
        mood={"dir": [0.92, -0.4], "key": "#eef4d4", "lit": 1.08, "ambient": "#64745c", "ambient_strength": 0.42, "exposure": 0.76, "shadow": "#141e14",
              "shade": 0.5, "outline": 0.55, "cast": {"lean": -0.6, "alpha": 0.58}, "haze": ["#a4b494", 0.14], "edges": 0.5, "front": 0.4, "pool": 0.16, "mute": 0.03, "contrast": 0.25, "sink": 0.1,
              "lights": [{"id": "sun", "kind": "sun", "at": [402, 130], "colour": "#f8fce6", "reach": 440, "strength": 1.0, "wave": [0.85, 1.0, 18]}]},
        weather={
            "mist": w(MIST, 1, "#a8b89c", 0.4, 0.15, 0, 0.35, 330), "weather_far": w(MOTES0, 0.3, "#d8e08a", 0.5, 0.05, -0.04, 0.5),
            "weather": w(MOTES1, 0.3, "#d8e08a", 0.8, -0.08, -0.06, 0.7)}),
    "colosseum": dict(name="Colosseum at Sunset", main=[98, 382], floor=404, thin=[], room=(160, 112, 68), size=(1280, 720), sun={"period": 1080, "min": 0.1, "max": 0.45},
        mood={"dir": [0.73, -0.68], "key": "#f9b366", "lit": 1.08, "ambient": "#7c543c", "ambient_strength": 0.45, "exposure": 0.74, "shadow": "#22140f",
              "shade": 0.5, "outline": 0.55, "cast": {"lean": -0.45, "alpha": 0.64}, "haze": ["#c88850", 0.13], "edges": 0.5, "front": 0.38, "pool": 0.14, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "sun", "kind": "sun", "at": [380, 69], "colour": "#f9b366", "reach": 460, "strength": 1.0, "wave": [0.8, 1.0, 18]}]},
        weather={
            "mist": w(MIST, 1, "#d08c58", 0.4, 0.15, 0, 0.25, 330), "weather_far": w(SAND, 0.3, "#e8a868", 0.5, 0.5, -0.1, 0.25),
            "weather": w(MOTES0, 0.2, "#ffc078", 0.8, 0.12, -0.12, 0.6)}),
    "causeway": dict(name="The Drowned Causeway", main=[0, 480], thin=[], room=ROOM, size=(1408, 792), walk_off=True, dust="#9aa39a", keep=("rain.png",), glitter=(380, 600),
        glow="#e05d4c", sun={"period": 1500, "min": 0.1, "max": 0.35},
        mood={"dir": [0.89, -0.45], "key": "#f08a68", "lit": 1.1, "ambient": "#5e4c4c", "ambient_strength": 0.52, "exposure": 0.84, "shadow": "#1c1216",
              "shade": 0.5, "outline": 0.65, "cast": {"lean": -0.6, "alpha": 0.64}, "haze": ["#8c5a50", 0.14], "edges": 0.5, "front": 0.4, "pool": 0.12, "mute": 0.02, "contrast": 0.15, "sink": 0.06,
              "lights": [{"id": "sun", "kind": "sun", "at": [424, 106], "colour": "#e05d4c", "reach": 460, "strength": 1.0}]},
        weather={
            "mist": w(MIST, 1, "#6e5450", 0.4, -0.2, 0, 0.4, 330), "weather_far": w(MIST, 1, "#7a5850", 0.25, -0.12, 0, 0.12, 250),
            "rain": dict(tile=None, y=0, layer={"parallax": 0.8, "scroll": -0.6, "scroll_y": 9.0, "alpha": 0.3})}),
}

def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def path(folder, letter, sid):
    key = "%s%d" % (letter, MAPS.index(sid) + 1)
    return Path(folder) / (PICK.get(key, "%s_%s" % (key, sid)) + ".png")


def bilateral(a, r=3, sc=20, ss=2.0):
    """Edge-keeping smoothing (redesigns/stages2/pixel.py): the grain goes, spires and walls stay."""
    a = a.astype(np.float32)
    p = np.pad(a, ((r, r), (r, r), (0, 0)), "edge")
    h, wide = a.shape[:2]
    num, den = np.zeros_like(a), np.zeros((h, wide, 1), np.float32)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            b = p[r + dy:r + dy + h, r + dx:r + dx + wide]
            k = np.exp(-(dx * dx + dy * dy) / (2 * ss * ss) - ((b - a) ** 2).sum(-1, keepdims=True) / (2 * sc * sc))
            num += b * k
            den += k
    return (num / den).round().astype(np.uint8)


def pixel(a):
    """The owner's "more pixel style": pixel.py's smoothing and its crisp edges. The flat colours come as it is saved."""
    return np.asarray(Image.fromarray(bilateral(a)).filter(ImageFilter.UnsharpMask(1.0, 70, 4)))


def keyed(im, contrast=0.0, size=(W, H)):
    """A picture on magenta, cut out and scaled: float RGBA, alpha 0 or 1. The magenta is taken out of the edge pixels
    before they are scaled, so no pink rim is left and thin ropes stay. `contrast` lightens the light stone and darkens the dark."""
    a = np.asarray(im, float)
    key = np.median(np.concatenate([a[:8].reshape(-1, 3), a[:, :8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)]), axis=0)
    green = key[1] > max(key[0], key[2])
    tint = lambda c: c[..., 1] - np.maximum(c[..., 0], c[..., 2]) if green else np.minimum(c[..., 0], c[..., 2]) - c[..., 1]
    pink = tint(a)  # how much of the ground's colour is in a pixel
    full = tint(key)
    assert full > 90, "no magenta or green ground: %s" % key
    al = np.clip((0.85 * full - pink) / (0.5 * full), 0.0, 1.0)
    col = np.clip((a - (1 - al[..., None]) * key) / np.maximum(al[..., None], 0.05), 0, 255)
    parts = [np.asarray(Image.fromarray((c * al).astype(np.float32)).resize(size, Image.BOX)) for c in (col[..., 0], col[..., 1], col[..., 2])]
    al = np.asarray(Image.fromarray(al.astype(np.float32)).resize(size, Image.BOX))
    out = np.dstack([np.clip(p / np.maximum(al, 1e-3), 0, 255) for p in parts] + [(al > 0.45).astype(float)])
    solid = out[..., 3] > 0
    deep = ndimage.distance_transform_edt(np.pad(solid, 1, constant_values=True))[1:-1, 1:-1]
    pink = tint(out)
    own = min(np.percentile(pink[deep > 4], 90) if (deep > 4).any() else 0, 40)  # how pink the drawing itself is
    solid &= pink < own + 25  # a shaded bit of the ground in a small gap
    bad = solid & (deep <= 3.2) & (pink > own + 2)  # a pinker rim pixel takes its nearest clean neighbour's colour
    near = ndimage.distance_transform_edt(bad | ~solid, return_distances=False, return_indices=True)
    out[bad, :3] = out[near[0][bad], near[1][bad], :3]
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    col = out[near[0], near[1], :3]  # the drawing's own rim runs on outside it, so no edge darkens as it is smoothed
    out[..., :3] = pixel(np.clip(col + contrast * (col.mean(axis=2, keepdims=True) - 125), 0, 255))
    out[..., 3] = solid
    out[~solid] = 0
    return out


def run(row, lo=0, hi=None):
    """The longest opaque stretch of a row between lo and hi, gaps of up to 4 px closed: [start, end)."""
    r = ndimage.binary_closing(np.pad(row[lo:hi] > 0, 4), iterations=2)[4:-4]
    lab, n = ndimage.label(r)
    if n == 0:
        return lo, lo
    s = max(ndimage.find_objects(lab), key=lambda s: s[0].stop - s[0].start)[0]
    return lo + s.start, lo + s.stop


def back_row(al, lo, hi, y0, y1, width):
    """The first row from y0 to y1 that is a surface: solid over three quarters of `width`. None: there is none."""
    return next((y for y in range(y0, y1) if np.subtract(*run(al[y], lo, hi)[::-1]) >= 0.75 * width), None)


def warp(piece, anchors):
    """The piece with its columns moved so that each anchor's first x lands on its second, evenly in between."""
    was, to = zip(*sorted(anchors))
    was = (was[0] - 200, *was, was[-1] + 200)
    to = (to[0] - 200, *to, to[-1] + 200)
    src = np.floor(np.interp(np.arange(piece.shape[1]) + 0.5, to, was)).astype(int)
    out = np.zeros_like(piece)
    ok = (src >= 0) & (src < piece.shape[1])
    out[:, ok] = piece[:, src[ok]]
    return out


def down(piece, d):
    out = np.zeros_like(piece)
    if d >= 0:
        out[d:] = piece[:H - d]
    else:
        out[:d] = piece[-d:]
    return out


def over(under, top):
    m = top[..., 3:] > 0
    return np.where(m, top, under)


def evenly(im, spec, say):
    """The keyed G picture; one drawn too large or too small as a whole is first scaled evenly, its deck to the layout's width."""
    a = keyed(im, spec.get("contrast", 0.0))
    l, r = spec["main"][0] * 2, spec["main"][1] * 2
    back = back_row(a[..., 3], 0, W, 200, 480, r - l)
    s, e = run(a[back + 16, :, 3]) if back else (l, r)
    k = (r - l) / (e - s)
    if abs(k - 1) <= MOST:
        return a
    say("drawn %.0f %% too wide: scaled evenly" % (100 / k - 100))
    small = keyed(im, spec.get("contrast", 0.0), (round(W * k), round(H * k)))
    x, y = round((l + r) / 2 - (s + e) / 2 * k), FLOOR - round((back + 16) * k)
    out = np.zeros_like(a)
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + small.shape[1], W), min(y + small.shape[0], H)
    out[y0:y1, x0:x1] = small[y0 - y:y1 - y, x0 - x:x1 - x]
    return out


def unshaded(a, outline):
    """The drawing without the still shadow painted under a platform that moves: what lies in `outline` brought to the brightness of
    the deck's top beside it."""
    shape = Image.new("1", (W, H))
    ImageDraw.Draw(shape).polygon(outline, fill=1)
    shape = np.asarray(shape) & (a[..., 3] > 0)
    beside = np.roll(shape, 160, axis=1) | np.roll(shape, -160, axis=1)
    grey = a[..., :3].mean(axis=2)
    a = a.copy()
    a[shape, :3] = np.clip(a[shape, :3] * grey[beside & (a[..., 3] > 0)].mean() / grey[shape].mean(), 0, 255)
    return a


def fit(a, spec, say):
    """The keyed G picture moved onto the layout: (main, sling or None, lift, the platforms without the deck). Prints what each
    piece needed."""
    al = a[..., 3]
    l, r = spec["main"][0] * 2, spec["main"][1] * 2
    back = back_row(al, 0, W, 200, 480, r - l)
    assert back is not None, "no deck found"
    s, e = run(al[back + 16])
    grey = a[:, s + 30:e - 30, :3].mean(axis=(1, 2))
    step = [abs(grey[y:y + 4].mean() - grey[y - 4:y].mean()) for y in range(back + 16, back + 50)]
    lip = back + 16 + int(np.argmax(step))
    mid = (back + lip) // 2
    s, e = run(al[mid])

    def ends(what, s, e, l, r, dy):
        """The two anchors that bring a surface from s..e to l..r, or as near as MOST lets it."""
        k = (r - l) / (e - s)
        say("%s: %d to %d for %d to %d, %+.1f %% wide, %+d rows%s" % (what, s, e, l, r, 100 * (k - 1), dy, "" if abs(k - 1) <= MOST else "  REDRAW"))
        half = (e - s) * min(max(k, 1 - MOST), 1 + MOST) / 2
        return [(s, (l + r) / 2 - half), (e, (l + r) / 2 + half)]

    drop = FLOOR - mid
    if drop < 0 and al[H - 6:].any():  # drawn down to the picture's foot: he stands nearer its back edge, and nothing is missing below
        wide = lambda d: np.subtract(*run(al[FLOOR - d])[::-1])
        drop = next((d for d in range(min(0, FLOOR - back - 8), drop, -1) if (r - l) / wide(d) <= 1 + MOST), drop)
        s, e = run(al[FLOOR - drop])
    anchors = ends("deck", s, e, l, r, drop)
    deck = a.copy()
    pieces, sling = [], None
    for n, (pl, pr, pt) in enumerate(spec["thin"]):
        pl, pr, pt = pl * 2, pr * 2, pt * 2
        others = [o for j, o in enumerate(spec["thin"]) if j != n]
        lo = max([pl - 45] + [o[1] + pl // 2 for o in others if o[1] * 2 <= pl])  # half way to the next platform
        hi = min([pr + 45] + [o[0] + pr // 2 for o in others if o[0] * 2 >= pr])
        top = back_row(al, lo, hi, max(pt - 50, 0), min(pt + 45, back - 20), pr - pl)
        assert top is not None, "platform %d not found" % n
        stand = next((k for k in range(5, 10) if (pr - pl) / max(np.subtract(*run(al[top + k], lo, hi)[::-1]), 1) <= 1 + MOST), 5)
        ps, pe = run(al[top + stand], lo, hi)  # it widens toward the eye: the first row wide enough is walked on
        dy = pt - stand - top
        end = back
        if spec.get("sling") == n:  # hangs free: what is under it belongs to the deck
            end = next(y for y in range(top + 6, back) if al[y, lo:hi].sum() < 0.5 * (pe - ps))  # a grating is full of holes
        piece = np.zeros_like(a)
        piece[:end, lo:hi] = a[:end, lo:hi]
        deck[:end, lo:hi] = 0
        own = ends("platform %d" % n, ps, pe, pl, pr, dy)
        if spec.get("sling") == n:
            sling = down(warp(piece, own), dy)
            first = int(np.where(sling[..., 3].any(axis=1))[0][0])
            sling[:first] = sling[first]  # moved down: its ropes run on to the screen's top
            continue
        anchors += own  # the deck's paint under a platform moves with it, so its posts stay on their feet
        pieces.append((piece, dy))
    main = np.zeros_like(a)
    for piece, dy in pieces:
        piece = down(warp(piece, anchors), dy)
        for y in range(back + dy, back + drop + 2):  # its posts reach down to the deck's new back edge
            piece[y] = piece[back + dy - 1]
        main = over(main, piece)
    thin = main
    main = over(main, down(warp(deck, anchors), drop))
    low = np.where(main[..., 3].any(axis=1))[0][-1]
    say("deck: back row %d, lip row %d, painted down to row %d" % (back + drop, lip + drop, low))
    if low > H - 20:  # moved up a little: its face goes on to the screen's edge, mirrored
        n = H - low + 1
        main[low - 1:] = main[low - 1 - n:low - 1][::-1]
    return main, sling, FLOOR - drop - back, thin


def crop(a, colours, path):
    """Saves the painted part of an RGBA float picture in its own few colours; returns where it goes."""
    im = Image.fromarray(a.round().astype(np.uint8), "RGBA")
    box = im.getbbox()
    im = im.crop(box)
    alpha = im.getchannel("A")
    opaque = np.asarray(im)[np.asarray(alpha) > 0][:, :3]
    pal = Image.fromarray(opaque[None]).quantize(colours, method=Image.Quantize.MEDIANCUT, kmeans=2, dither=Image.Dither.NONE)
    out = im.convert("RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGBA")
    out.putalpha(alpha)
    out.save(path, optimize=True)
    return [box[0], box[1]]


def flat(a, spot=24, all_of=64):
    """The seven's 64 flat colours (a large map has more), `spot` of them kept for the lightest tenth, and the fine grain the seven have in their skies: in
    smooth places a pixel now and then takes the next colour, so no rings show round a light spot. Edges stay as they are."""
    cut = lambda px, n: Image.fromarray(px).quantize(n, method=Image.Quantize.MEDIANCUT, kmeans=2, dither=Image.Dither.NONE).getpalette()[:n * 3]
    grey = a.mean(axis=2)
    colours = cut(a, all_of - spot) + cut(a[grey > np.quantile(grey, 0.9)][None], spot)
    pal = Image.new("P", (1, 1))
    pal.putpalette(colours + colours[:3] * (256 - all_of))
    rough = ndimage.maximum_filter(grey, 5) - ndimage.minimum_filter(grey, 5)
    grain = np.random.default_rng(1).uniform(-1, 1, grey.shape) * np.clip((22 - rough) / 10, 0, 1) * GRAIN
    noisy = np.clip(a + grain[..., None], 0, 255).round().astype(np.uint8)
    return Image.fromarray(noisy).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")


def backdrop(im, side, up):
    """The backdrop as far.png: evenly scaled to the screen (and `side` px past it), its upper `up` rows mirrored on above
    it, as build_stages_v2.scene_plate fills them; the seven's 64 colours."""
    w = W + 2 * side
    k = max(w / im.width, H / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - H) // 2
    a = pixel(np.asarray(im)[y:y + H, x:x + w])
    a = np.concatenate([a[1:up + 1][::-1], a])
    return flat(a)


def onto(spec, box):
    """How a W picture lies on the screen: px of the screen a px of it at 960 wide, and the screen's corner in those."""
    row, outline = box
    shape = Image.new("L", (W, H))
    ImageDraw.Draw(shape).polygon(outline, fill=1)
    left, right = run(np.asarray(shape)[row])
    l, r = spec["main"][0] * 2, spec["main"][1] * 2
    k = (r - l) / (right - left)
    return k, round((left + right) / 2 * k - (l + r) / 2), round(row * k) - spec.get("floor", FLOOR)


def whole(im, spec, box, side, up, pad=0, low=0):
    """A painting with its deck in it, as the seven have: scaled evenly and moved so that the deck lies on the layout, what that
    uncovers mirrored on; main.png is the deck cut from it, so weather passes behind it. `pad`: px at 960 wide that
    the picture itself reaches past each side of the screen. (far, main, lift)."""
    row, outline = box
    floor = spec.get("floor", FLOOR)
    l, r = spec["main"][0] * 2, spec["main"][1] * 2
    k, x, y = onto(spec, box)
    wide = (W + 2 * pad) * k
    im = im.resize((round(wide), round(wide * im.height / im.width)), Image.LANCZOS)
    a = np.asarray(im)
    turn = lambda v, n: np.where((v := np.abs(v)) >= n, 2 * (n - 1) - v, v)
    rows = np.arange(-up, H + low) + y
    if low and rows[-1] > len(a) - 1:  # the ground before a large map's deck is drawn out to the lower edge: mirrored it would show
        first = floor + 30 + y
        rows = np.where(rows > first, first + (rows - first) * (len(a) - 1 - first) / (rows[-1] - first), rows)
        part = (rows % 1)[:, None, None]
        n = np.floor(rows).astype(int)
        a = (a[turn(n, len(a))] * (1 - part) + a[turn(np.minimum(n + 1, len(a) - 1), len(a))] * part).round().astype(np.uint8)
        rows = np.arange(len(rows))
    a = pixel(a[turn(rows, a.shape[0])][:, turn(np.arange(-side, W + side) + x + round(pad * k), a.shape[1])])
    far = flat(a, *((32, 192) if low else ()))
    shape = Image.new("L", (W, H))
    ImageDraw.Draw(shape).polygon([(px * k - x, py * k - y) for px, py in outline], fill=1)
    on = np.asarray(shape, float)[..., None]
    return far, np.dstack([np.asarray(far, float)[up:up + H, side:side + W] * on, on]), floor - int(np.where(on.sum(axis=(1, 2)) > (r - l) / 2)[0][0])  # what stands on it is narrower


def bare(im, clean, spec, box, side, up, low, main, lift, out):
    """The painting without its platforms: bare.png, their spots from the clean picture with a soft edge, for over far.png, and
    main_bare.png, the deck without what stands on it. Their two layers."""
    clean = clean.convert("RGB").resize(im.size, Image.LANCZOS)
    if drawn_at_size(spec, side):
        far, deck, _ = placed(clean, spec, box)
        k, x, y = 1, 0, 0
    else:
        far, deck, _ = whole(clean, spec, box, side, up, low=low)
        k, x, y = onto(spec, box)
        x, y = x - side, y - up
    spot = Image.new("L", far.size)
    for one in spec["bare"]:
        ImageDraw.Draw(spot).polygon([(px * k - x, py * k - y) for px, py in one], fill=255)
    soft = np.asarray(spot.filter(ImageFilter.GaussianBlur(2)), float)[..., None]
    x, y = crop(np.dstack([np.asarray(far, float), soft]), 192, out / "bare.png")
    if len(main) == H:
        soft = soft[up:up + H, side:side + W]
        corner = (0, 0)
    else:
        corner = (side, up)
    deck[..., :3] = main[..., :3] * (1 - soft / 255) + deck[..., :3] * soft / 255
    deck[..., 3] = main[..., 3]
    deck[:spec.get("floor", FLOOR) - lift + corner[1], :, 3] = 0
    dx, dy = crop(deck, 192, out / "main_bare.png")
    return [{"file": "bare.png", "at": [x - side, y - up], "parallax": 1.0, "platforms": False},
            {"file": "main_bare.png", "at": [dx - corner[0], dy - corner[1]], "parallax": 1.0, "platforms": False}]


def glow(far, colour, up=None):
    """The light spot of the backdrop's sky as a layer that adds light: its own bright clouds in eight flat steps, so whatever
    stands before the light stays dark. `up`: the rows of sky painted over the screen. (picture, its place on `far`)."""
    grey = np.asarray(far.convert("L"), float)
    at = slice(far.height - H, far.height - H + 330) if up is None else slice(0, up + 330)
    sky = grey[at]
    soft = ndimage.gaussian_filter(sky, 40)
    cy, cx = np.unravel_index(soft.argmax(), soft.shape)
    y, x = np.mgrid[:sky.shape[0], :sky.shape[1]]
    near = np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (2 * 130.0 ** 2))
    lo, hi = np.quantile(sky, (0.8, 0.995))
    t = np.clip((ndimage.median_filter(sky, 5) - lo) / max(hi - lo, 1), 0, 1) * near * np.clip((sky.shape[0] - 10 - y) / 100, 0, 1)
    al = np.floor(t / t.max() * 8.99) * np.clip((250 - hi) / 8, 2, 5)  # 40 of 255 at the most, less on a pale sky: never white
    a = np.zeros((far.height, far.width, 4), np.uint8)
    a[at][..., :3] = np.array(colour) * (al > 0)[..., None]
    a[at][..., 3] = al
    if up is None:
        up = far.height - H
        a[:up] = a[up + 1:2 * up + 1][::-1]  # as the sky over the screen is
    im = Image.fromarray(a, "RGBA")
    box = im.getbbox()
    return im.crop(box), box[:2]


def drifting(kind, main):
    """Cloud or ground mist over the deck's foot: pixelfx's fog bank, (name, first row, speed, alpha) of each layer."""
    on = main[..., 3] > 0
    cols = np.where(on.any(axis=0))[0]
    foot = int(np.median(H - 1 - on[::-1, cols].argmax(axis=0)))  # the deck's lowest row
    return [("foot", max(foot - 26, FLOOR + 26), 0.15, 0.5 if kind == "cloud" else 0.3)]  # thin: what is painted there shows through


def matched(im, to):
    """`im` with each channel's values spread as in `to`: a second drawing of one picture often comes back in another tint."""
    out = []
    for a, b in zip(im.split(), to.split()):
        a, b = (np.cumsum(np.bincount(np.asarray(c).ravel(), minlength=256)) / (c.width * c.height) for c in (a, b))
        out += np.interp(a, b, np.arange(256)).round().astype(int).tolist()
    return im.point(out)


def swaying(pictures, spec, box, side, pad=0):
    """What moves in a W picture, from it and its two sisters (W<n>_<id>_2.png and _3.png: the same picture, only its grass, water or
    cloud drawn further on): a strip of 3 drawings, played there and back (4 on the wide map would pass the
    4096 px some web devices take), painted only where the three differ and never on the deck, so that
    nothing else flickers. It lies on far.png. (picture, first row)."""
    cells = []
    for im in pictures:
        far, main, _ = whole(matched(im, pictures[0]), spec, box, side, 0, pad)
        cells.append(np.asarray(far, float)[LIVES:])
        if len(cells) == 1:
            stone = np.pad(main[LIVES:, :, 3], ((0, 0), (side, side))) > 0
    apart = [np.abs(c - cells[0]).mean(axis=2) for c in cells]
    order = np.argsort([d.mean() for d in apart])  # the picture, the sister nearer to it, the farther one, and back
    apart = np.max(apart, axis=0)
    moves = ndimage.binary_dilation(ndimage.gaussian_filter(apart, 7) > spec.get("moves", 5), iterations=4) & ~ndimage.binary_dilation(stone, iterations=2)
    lab, n = ndimage.label(moves)
    moves &= np.bincount(lab.ravel())[lab] > 1500  # water or grass, not a stone the drawer touched
    a = np.concatenate([cells[order[k]] for k in (0, 1, 2)], axis=1)
    return Image.fromarray(np.dstack([np.clip(a, 0, 255), 255 * np.tile(moves, 3)]).round().astype(np.uint8), "RGBA"), LIVES


def moving(folder, src):
    """A 960 px wide RGBA tile of what blows or drifts, before its colour."""
    if src == "blades":  # loose grass blades drawn on flat magenta
        small = keyed(Image.open(Path(folder) / "L_blades.png").convert("RGB"), 0, (W // 7, H // 7))
        a, dice = np.zeros((H, W, 4)), np.random.default_rng(5)
        for n, at in enumerate(ndimage.find_objects(ndimage.label(small[..., 3] > 0, np.ones((3, 3)))[0])):  # one in each field of 5 x 5
            one = small[at]
            y, x = (int((k + dice.uniform(0.1, 0.8)) * size / 5) for k, size in ((n % 5, H), (n // 5 % 5, W)))
            y, x = min(y, H - one.shape[0]), min(x, W - one.shape[1])
            a[y:y + one.shape[0], x:x + one.shape[1]] = one
        return np.dstack([a[..., :3], a[..., 3] * 255])
    frame = lambda name: np.asarray(Image.open(Path(folder) / "pfx" / (name + ".png")).convert("RGBA"), float)
    if src == MIST:
        a = np.tile(frame("fog_0")[92:178], (1, 3, 1))  # it wraps at its 320 px
        a[..., 3] = np.minimum(a[..., 3], np.median(a[..., 3][a[..., 3] > 0]))  # its crests as thin as its body: no lines
        a[..., :3] = 180
        a[..., 3] *= np.clip(np.minimum(np.arange(86) / 20, (85 - np.arange(86)) / 34), 0, 1)[:, None]  # no edge above or below
        return a
    if src in (MOTES0, MOTES1):  # the lights alone, out of the frame's dark haze
        rows = []
        for y in range(4):
            a = np.concatenate([frame("flies_%d" % ((x + y + int(src[-1])) % 4))[:135] for x in range(3)], axis=1)
            lit = a[..., :3].max(axis=2)
            a[..., 3] = np.clip((lit - np.median(lit, axis=1)[:, None] - 35) * 3, 0, 255)  # their hearts, not the wide shine
            for x in range(0, W, 320):  # none that a frame's edge cuts, and no large ones
                lab, n = ndimage.label(a[:, x:x + 320, 3] > 0, np.ones((3, 3)))
                rim = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
                a[:, x:x + 320][np.isin(lab, rim) | (np.bincount(lab.ravel())[lab] > 20)] = 0
            rows.append(a)
        return np.concatenate(rows)
    if src == LEAVES:  # those in the air, not the litter on the effect's own ground, and none that a frame's edge cuts
        rows = []
        for y in range(3):
            row = []
            for x in range(3):
                a = frame("leaves_%d" % ((x + 2 * y) % 6))
                a[..., 3] = np.where((a[..., 3] > 200) & (np.arange(180) < 158)[:, None], 255, 0)
                lab, _ = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
                a[np.isin(lab, np.unique(np.concatenate([lab[0], lab[157], lab[:, 0], lab[:, -1]])))] = 0
                row.append(a)
            rows.append(np.concatenate(row, axis=1))
        return np.concatenate(rows)
    a = np.asarray(Image.open(ART / (src + ".png")).convert("RGBA"), float).copy()
    if src == PETALS:  # laid out in cells of 320 x 135: without the petals cut there
        lab, _ = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
        a[np.isin(lab, np.unique(np.concatenate([lab[::135].ravel(), lab[134::135].ravel(), lab[:, ::320].ravel(), lab[:, 319::320].ravel()])))] = 0
    return a


def blaze(folder, x, y, big):
    """The fire over a basket's painted coals: pixelfx's brazier without its bowl, `big` times as large as drawn (2: the painting's own px), a little duller.
    (strip, layer); x, y: the middle of its foot, world px."""
    cells = [np.asarray(Image.open(Path(folder) / "pfx" / ("blaze_%d.png" % k)).convert("RGBA"), float)[36:110, 30:82].copy() for k in range(36)]
    a = np.concatenate(cells, axis=1)
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)  # its halo is the glow layer's part
    a[..., :3] = a[..., :3] * (0.94, 0.84, 0.72) * (a[..., 3:] > 0)
    a = a.repeat(big, 0).repeat(big, 1).round().astype(np.uint8)
    return Image.fromarray(a, "RGBA"), {"file": "blaze.png", "at": [2 * x - 26 * big, 2 * y - 74 * big], "parallax": 1.0, "frames": {"cells": 36, "ticks": 5}}


def weather(folder, src, share, colour, most, lit):
    """A weather tile that wraps, in this map's colour; `share` of its specks."""
    if src == "blades" and not (Path(folder) / "L_blades.png").exists():
        src, share, most = PETALS, share * 0.1, 20
    a = moving(folder, src)
    if share < 1:
        lab, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
        fit_ones = np.where(np.bincount(lab.ravel())[1:] <= most)[0] + 1
        a[~np.isin(lab, np.random.default_rng(3).permutation(fit_ones)[:int(n * share)])] = 0
    on = a[..., 3] > 0
    grey = a[..., :3].mean(axis=2)
    a[..., :3] = np.clip(np.array(rgb(lit.get(colour, colour))) * (grey / max(grey[on].mean(), 1))[..., None], 0, 255) * on[..., None]
    a = a.round().astype(np.uint8)
    a[..., :3] = a[..., :3] // 16 * 16 * on[..., None]  # few colours, as the select's picture is cut to them
    return Image.fromarray(a, "RGBA")


def hung(im, spec, up, path):
    """Platforms on ropes, drawn on magenta (raw folder: S<n>_<id>.png), `hung` for each: its left and right end on its walking row, that row and
    how far down its ropes are plain, in px of the drawing. The ropes run on past the painting's top. Returns where the picture goes."""
    top = up + 20
    a = np.zeros((top + H, W, 4))
    for (l, r, t), (x0, x1, row, plain) in zip(spec["thin"], spec["hung"]):
        k = 2 * (r - l) / (x1 - x0)
        past = round(24 * k)  # its front edge is wider
        one = keyed(im.crop((x0 - 24, 0, x1 + 24, im.height)), size=(2 * (r - l) + 2 * past, round(im.height * k)))
        rope = one[:int(plain * k)]
        y = top + 2 * t - round(row * k)
        one = np.concatenate([rope] * -(-y // len(rope)) + [one])[-y % len(rope):]
        n = min(len(one), len(a))
        a[:n, 2 * l - past:2 * r + past] = over(a[:n, 2 * l - past:2 * r + past], one[:n])
    if "sling" in spec:  # no rest of the magenta on its thin ropes
        a[..., 2] = np.minimum(a[..., 2], a[..., 1])
    a[..., 3] *= 255
    x, y = crop(a, 48, path)
    return [x, y - top]


def drawn_at_size(spec, side):
    """Whether the map's painting goes through placed(): its outline is in its own px."""
    return "size" in spec or spec["main"][0] * 2 < -side


def placed(im, spec, box):
    """A painting drawn on the ground plan: only brought to `size`, the rows over the widest view cut off above and below, nothing is moved; the outline in
    its px then; a list of outlines: the deck, and what stands on it or hangs over it. As whole(), but `main` is as large as the painting."""
    row, outline = box
    parts = outline if isinstance(outline[0], list) else [outline]
    if "size" in spec:
        im = im.resize(spec["size"], Image.LANCZOS)
        cut = (im.height - H - UNDER) // 2
        im = Image.fromarray(pixel(np.asarray(im.crop((0, cut, im.width, cut + H + UNDER)))))
    far = flat(np.asarray(im), 32, 192)
    shape = Image.new("L", im.size)
    for part in parts:
        ImageDraw.Draw(shape).polygon(part, fill=1)
    on = np.asarray(shape, float)[..., None]
    return far, np.dstack([np.asarray(far, float) * on, on]), row - min(y for (x, y) in parts[0] if y > row - 40)


def lamps(far, side, up, spots):
    """The painted lamps' own light once more, to be added and to breathe a little: (x, y, reach, how much) on the screen, in soft rings."""
    a = np.asarray(far.convert("RGB"), float)
    y, x = np.mgrid[:far.height, :far.width]
    al = np.max([much * np.clip(1 - np.hypot(x - cx - side, y - cy - up) / reach, 0, 1) for cx, cy, reach, much in spots], axis=0)
    al *= np.clip(np.maximum(a[..., 0] - a[..., 2], a.min(axis=2) - 180) / 60, 0, 1)  # what is warm, and a flame's white heart
    al = np.round(al * 24) / 24 * 255
    return Image.fromarray(np.dstack([a * (al > 0)[..., None], al]).astype(np.uint8), "RGBA")


def glitter(far, main, side, up, rows):
    """The sea's own lightest strokes between two rows of the screen, dealt out to two pictures that light up in turn: still paint
    glitters. Not on the deck, and where a third number is given only right of that column."""
    a = np.asarray(far.convert("RGB"), float)[up + rows[0]:up + rows[1]]
    grey = a.mean(axis=2)
    on = grey - ndimage.uniform_filter(grey, 25) > 14
    deck = np.zeros((far.height, far.width), bool)
    deck[(slice(None),) * 2 if len(main) > H else (slice(up, up + H), slice(side, side + W))] = main[..., 3] > 0
    on &= ~ndimage.binary_dilation(deck, iterations=6)[up + rows[0]:up + rows[1]]
    on[:, :side + rows[2] if len(rows) > 2 else 0] = False
    lab, n = ndimage.label(on)
    size = np.bincount(lab.ravel(), minlength=n + 1)
    deal = np.random.default_rng(5).integers(0, 2, n + 1)
    for k in range(2):
        mine = (lab > 0) & (size[lab] >= 4) & (deal[lab] == k)
        yield Image.fromarray(np.dstack([np.where(mine[..., None], a, 0), mine * 255]).astype(np.uint8), "RGBA")


def light(far, low=0):
    """The fighters' light: the band behind them, and the light spot in the sky, as fighter_lights.json has them for the seven."""
    a = np.asarray(far.convert("RGB"), float)[far.height - low - H:far.height - low]
    grey = a.mean(axis=2)
    band = a[200:430].reshape(-1, 3).mean(axis=0)
    spot = grey[:300] >= np.quantile(grey[:300], 0.97)
    rim = a[:300][spot].mean(axis=0)
    x = np.where(spot)[1].mean()
    hexed = lambda c: "#%02x%02x%02x" % tuple(int(round(v)) for v in c)
    return {"ambient": hexed(band), "ambient_strength": 0.42, "exposure": round(0.88 + 0.12 * min(band.mean() / 190, 1), 2),
            "rim": hexed(rim), "rim_strength": 0.75, "rim_dir": [-0.8 if x < far.width / 2 else 0.8, -0.6],
            "feet_dark": 0.14, "shade": 0.2}


def slabs(spec, far):
    """Plain slabs in the map's own colour, exactly on the layout, while the deck is not drawn: (main, sling, lift)."""
    tone = np.asarray(far, float)[-140:].reshape(-1, 3).mean(axis=0)
    def slab(l, r, y, up, low):
        a = np.zeros((H, W, 4))
        a[y - up:y + up, l:r] = [*(tone * 0.75), 1]
        a[y + up:low, l:r] = [*(tone * 0.45), 1]
        return a
    main = slab(spec["main"][0] * 2, spec["main"][1] * 2, FLOOR, 16, H)
    sling = None
    for n, (l, r, t) in enumerate(spec["thin"]):
        one = slab(l * 2, r * 2, t * 2, 5, t * 2 + 15)
        if spec.get("sling") == n:
            sling = one
        else:
            main = over(main, one)
    return main, sling, 16


def build(folder, sid, art=ART):
    spec = SPEC[sid]
    say = lambda text: print("  " + text)
    one, deck = path(folder, "W", sid), path(folder, "G", sid)
    one, deck = one if one.exists() else None, deck if deck.exists() else None
    if not one and not path(folder, "B", sid).exists():
        print("%s: no backdrop yet" % sid)
        return None, None
    assert not one or "W%d" % (MAPS.index(sid) + 1) in WHOLE, "%s: say in WHOLE where its deck is" % sid
    out = Path(art) / sid
    out.mkdir(parents=True, exist_ok=True)
    for old in list(out.glob("*.png")):
        if old.name not in spec.get("keep", ()):  # another screen shows it too
            old.unlink()
    m, thin, floor = spec["main"], spec["thin"], spec.get("floor", FLOOR) // 2
    print("%s: %s" % (sid, "one painting" if one else "backdrop and deck" if deck else "backdrop, slabs stand in for the deck"))
    side = 60 if sid == "steppe" else 0  # the wide map's camera sees 30 px past each side
    up, low = UP if thin else 0, 0
    if "room" in spec:
        side, up, low = spec["room"]
    sling = None
    if one:
        im, box = Image.open(one).convert("RGB"), WHOLE["W%d" % (MAPS.index(sid) + 1)]
        far, main, lift = placed(im, spec, box) if drawn_at_size(spec, side) else whole(im, spec, box, side, up, low=low)
        if "floats" in spec:  # its platforms hang free, drawn apart in the G picture
            _, sling, _, floats = fit(evenly(Image.open(deck).convert("RGB"), spec, say), spec, say)
            main = over(floats, main)
    else:
        far = backdrop(Image.open(path(folder, "B", sid)).convert("RGB"), side, up)
        if deck:
            a = evenly(Image.open(deck).convert("RGB"), spec, say)
            main, sling, lift, _ = fit(unshaded(a, spec["shadow"]) if "shadow" in spec else a, spec, say)
        else:
            main, sling, lift = slabs(spec, far)
    far.save(out / "far.png", optimize=True)
    lit = light(far, low)
    main[..., 3] *= 255
    shine, at = glow(far, rgb(spec.get("glow", lit["rim"])), up if low else None)
    shine.save(out / "glow.png", optimize=True)
    layers = [{"file": "far.png", "at": [-side, -up], "parallax": 0.1},
              {"file": "glow.png", "at": [at[0] - side, at[1] - up], "parallax": 1.0,  # with the plate, which moves with the stage
               "pulse": {**spec.get("sun", {"period": 260, "min": 0.15, "max": 0.9}), "phase": 0.0}, "blend": "add"}]
    sisters = [f for f in (one.with_name("%s_%d.png" % (one.stem, k)) for k in (2, 3)) if f.exists()] if one else []
    if len(sisters) == 2:
        strip, y = swaying([Image.open(f).convert("RGB") for f in [one, *sisters]], spec, WHOLE["W%d" % (MAPS.index(sid) + 1)], side)
        strip.save(out / "foot.png", optimize=True)
        layers.append({"file": "foot.png", "at": [-side, y], "parallax": 1.0, "frames": {"cells": 3, "ticks": 18, "back": True}})
    for k, picture in enumerate(glitter(far, main, side, up, spec["glitter"]) if "glitter" in spec else []):
        picture.save(out / ("glitter%d.png" % k), optimize=True)
        layers.append({"file": "glitter%d.png" % k, "at": [-side, spec["glitter"][0]], "parallax": 1.0,
                       "pulse": {"period": 150 + 40 * k, "min": 0.0, "max": 0.4, "phase": k / 2}, "blend": "add"})
    if "lamps" in spec:
        lamps(far, side, up, spec["lamps"]).save(out / "lamps.png", optimize=True)
        layers.append({"file": "lamps.png", "at": [-side, -up], "parallax": 1.0, "pulse": {"period": 170, "min": 0.45, "max": 0.8, "phase": 0.0}, "blend": "add"})
    for n, one_of in enumerate(spec.get("fire", [])):  # each a few drawings on, so no two burn alike
        strip, layer = blaze(folder, *one_of)
        layer["file"] = "blaze%d.png" % one_of[2]
        strip.save(out / layer["file"], optimize=True)
        layer["frames"]["phase"] = n * 13
        layers.append(layer)
    for name, one_of in spec["weather"].items():
        if one_of["tile"] is None:  # the picture it has
            layers.append({"file": name + ".png", "at": [0, 0], **one_of["layer"]})
            continue
        tile = np.asarray(weather(folder, *one_of["tile"], lit))
        if name == "weather_far":  # so that the two depths do not show the same specks one behind the other
            tile = np.roll(tile, (tile.shape[0] // 2, tile.shape[1] // 3), (0, 1)) if "scroll" in one_of["layer"] else tile
        Image.fromarray(tile).save(out / (name + ".png"), optimize=True)
        layers.append({"file": name + ".png", "at": [0, one_of["y"]], **{k: v for k, v in one_of["layer"].items() if v != 0}})
    if "hung" in spec and "sling" not in spec:
        layers.append({"file": "hung.png", "at": hung(Image.open(path(folder, "S", sid)).convert("RGB"), spec, up, out / "hung.png"), "parallax": 1.0, "platforms": True})
    clean = one.with_name(one.stem + "_clean.png") if one else None
    off = bare(im, Image.open(clean), spec, box, side, up, low, main, lift, out) if "bare" in spec and clean.exists() else []
    layers[1:1] = off[:1]
    x, y = crop(main, 192 if low else 64, out / "main.png")
    if len(main) > H:  # placed()
        x, y, main = x - side, y - up, main[up:up + H, side:side + W]
    layers += [{"file": "main.png", "at": [x, y], "parallax": 1.0, **({"platforms": True} if off else {})}, *off[1:]]
    if "foot" in spec and len(sisters) < 2:
        for name, y, speed, alpha in drifting(spec["foot"], main):
            weather(folder, MIST, 1, "rim", 999, lit).save(out / (name + ".png"), optimize=True)
            layers.append({"file": name + ".png", "at": [0, y], "parallax": 1.0, "scroll": speed, "alpha": alpha})
    if sling is not None:
        sling[..., 3] *= 255
        tall = np.concatenate([np.repeat(sling[:1], 110, axis=0), sling])  # its ropes run on above the screen, where the camera can go
        x, y = crop(tall, 32, out / "sling.png")
        layers.append({"file": "sling.png", "at": [x, y - 110], "parallax": 1.0, "platforms": True, "follow": spec["sling"]})
    elif "sling" in spec:
        at = hung(Image.open(path(folder, "S", sid)).convert("RGB"), spec, up, out / "sling.png")
        layers.append({"file": "sling.png", "at": at, "parallax": 1.0, "platforms": True, "follow": spec["sling"]})
    man = {"_note": "Made by tools/art/stages/build_maps6.py; run it again when a picture is added. Same format as the other "
                    "stages; geometry.platforms are core/stage.gd's thin platforms, [left, right, top]. stand_in: the deck is "
                    "not drawn yet, plain slabs on the layout stand in.",
           "name": spec["name"], **({"short": spec["short"]} if "short" in spec else {}), "thumb": "thumb.png", "size": [W, H],
           "geometry": {"main": [m[0], floor, m[1], 240], "ledges": [] if "walk_off" in spec else [[m[0], floor], [m[1], floor]], "platforms": thin},
           "layers": layers, "lift": int(lift), **({"dust": spec["dust"]} if "dust" in spec else {}), "light": lit, **({"mood": spec["mood"]} if "mood" in spec else {})}
    if side or up:
        man["wide"] = {"art_px_each_side": side, "art_px_top": up, **({"art_px_bottom": low} if low else {})}
    if not (deck or one):
        man["stand_in"] = True
    (out / "stage.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")
    if art == ART:
        lights = json.loads(LIGHTS.read_text(encoding="utf-8"))
        lights[sid] = lit
        LIGHTS.write_text(json.dumps(lights, indent=1) + "\n", encoding="utf-8", newline="\n")
    kept, thumbs.ROOT = thumbs.ROOT, Path(art).parents[1]
    thumbs.thumb(sid)
    thumbs.ROOT = kept
    small = Image.open(out / "thumb.png").convert("RGB")
    if small.getcolors(128) is None:
        small.quantize(128, dither=Image.Dither.NONE).convert("RGB").save(out / "thumb.png", optimize=True)
    if art == ART:  # what the wind moves there; not in this file's own test
        import gusts
        gusts.add(folder, sid)
    say("light %s, rim %s, %d KB" % (lit["ambient"], lit["rim"], sum(f.stat().st_size for f in out.glob("*.png")) / 1024))
    return out, man


def edges(out, man):
    """[what, drawn left, right, wanted left, right] on every surface's walking row, read back from the built pictures."""
    al = np.zeros((H, W))
    for l in man["layers"]:
        if l["file"] in ("main.png", "sling.png", "hung.png"):
            a = np.asarray(Image.open(out / l["file"]).convert("RGBA"))[..., 3]
            y0, x0 = max(0, -l["at"][1]), max(0, -l["at"][0])
            a = a[y0:, x0:]
            y, x = l["at"][1] + y0, l["at"][0] + x0
            al[y:y + a.shape[0], x:x + a.shape[1]] = np.maximum(al[y:y + a.shape[0], x:x + a.shape[1]], a[:H - y, :W - x])
    g = man["geometry"]
    rows = [["deck", *run(al[g["main"][1] * 2]), g["main"][0] * 2, g["main"][2] * 2]]
    for n, (l, r, t) in enumerate(g["platforms"]):
        rows.append(["platform %d" % n, *run(al[t * 2], l * 2 - 30, r * 2 + 30), l * 2, r * 2])
    return rows


def check():
    """The fit on made-up G pictures: the layout's shapes drawn 5 % too wide and 9 px too low must land on it; platforms
    20 % too wide on a right deck must not, and a deck alone 20 % too wide is scaled evenly."""
    import tempfile
    global pixel, moving
    pixel = lambda a: a.round().astype(np.uint8)  # the look costs seconds a picture and moves no edge
    moving = lambda folder, src: np.tile(np.pad(np.full((2, 2, 4), 255.0), ((0, 4), (0, 4), (0, 0))), (15, 160, 1))
    for sid in MAPS:
        spec = SPEC[sid]
        if "room" in spec:  # one painting, always
            continue
        for wide, good in ((1.05, True), (1.2, not spec["thin"])):
            a = np.zeros((H, W, 3), np.uint8)
            a[:] = (250, 4, 246)
            for l, r, t in spec["thin"]:
                c, w = l + r, (r - l) * wide
                a[t * 2 + 4:t * 2 + 24, round(c - w):round(c + w)] = (120, 90, 60)
                a[0 if "sling" in spec else t * 2 + 24:t * 2 + 4 if "sling" in spec else 395, c - 30:c - 26] = (90, 70, 50)  # rope or post
            c, w = sum(spec["main"]), (spec["main"][1] - spec["main"][0]) * (wide if good else 1)
            a[393:425, round(c - w):round(c + w)] = (150, 150, 150)
            a[425:530, round(c - w):round(c + w)] = (90, 90, 90)
            with tempfile.TemporaryDirectory() as tmp:
                n = MAPS.index(sid) + 1
                Image.linear_gradient("L").resize((1376, 768)).convert("RGB").save("%s/%s" % (tmp, path(tmp, "B", sid).name))
                Image.fromarray(a).resize((1376, 768), Image.NEAREST).save("%s/G%d_%s.png" % (tmp, n, sid))
                out, man = build(tmp, sid, Path(tmp) / "art/stages")
                off = max(max(abs(s - l), abs(e - r)) for _, s, e, l, r in edges(out, man))
                assert (off <= 4) == good, "%s at %.2f: %d px off" % (sid, wide, off)
    # one painting: a deck 520 wide with its walking row at 380 must come out 600 wide with it at 400
    a = np.asarray(Image.linear_gradient("L").resize((W, H)).convert("RGB")).copy()
    a[365:, 200:720] = (120, 40, 40)
    far, main, lift = whole(Image.fromarray(a), SPEC["montsaintmichel"], (380, [(200, 365), (719, 365), (719, 539), (200, 539)]), 0, 0)
    red = np.asarray(far, int)[FLOOR, :, 0] - np.asarray(far, int)[FLOOR, :, 1] > 40
    assert abs(red.argmax() - 180) <= 2 and abs(red.sum() - 600) <= 3 and 14 <= lift <= 20, (red.argmax(), red.sum(), lift)
    b = a.copy()
    for n, one in enumerate((a, b)):  # what moves on, beside the deck; and a stone of its front drawn otherwise
        one[460:, n * 90:n * 90 + 90] = (200, 220, 90)
        one[420:450, 400 + n * 50:450 + n * 50] = (200, 220, 90)
    box = (380, [(200, 365), (719, 365), (719, 539), (200, 539)])
    clear = np.asarray(swaying([Image.fromarray(a), Image.fromarray(b), Image.fromarray(b)], SPEC["montsaintmichel"], box, 0)[0])[..., 3] == 0
    assert clear.shape == (H - LIVES, 3 * W) and not clear[-4, 60] and clear[:, 185:775].all() and clear[:, 800:950].all()
    far, main, _ = whole(Image.fromarray(a), SPEC["montsaintmichel"], box, *ROOM[:2], low=ROOM[2])  # a large map: more on every side, the deck where it was
    red = np.asarray(far, int)[ROOM[1] + FLOOR, :, 0] - np.asarray(far, int)[ROOM[1] + FLOOR, :, 1] > 40
    assert far.size == (1408, 720) and main.shape[:2] == (H, W) and abs(red.argmax() - 224 - 180) <= 2, (far.size, red.argmax())
    print("ok")


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        check()
    else:
        for name in sys.argv[2:] or MAPS:
            folder, manifest = build(sys.argv[1], name)
            if manifest:
                for row in edges(folder, manifest):
                    print("  %s: drawn %d to %d, wanted %d to %d" % tuple(row))

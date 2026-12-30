"""gusts.py: the wind of the maps (view/stage_view.gd, gust()): what one gust moves on each map, as pictures and stage.json layers.
Nothing is drawn here: pixelfx frames (pfx_frames.mjs, MIT) and the maps' own Firefly paintings are cut, tinted and laid out.
Runs on a map as it is built and may run again: what it added before is taken out first. build_maps6.py calls it for its maps.
Usage: python -B tools/art/stages/gusts.py <raw folder with pfx/> [id ...]
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import build_maps6 as b  # noqa: E402

ADDED = ["gull.png", "crests.png", "wave.png", "gust_rain.png", "gust_dust.png", "gust_wisps.png", "gust_glow.png",
         "gust_motes.png", "foot_dust.png"]
ROUND = np.ones((3, 3))


def bird(x, y, scroll, push, alpha, phase):
    """One far bird: it flies on slowly and a gust pushes it back or along. A strip of 24 cells."""
    return {"file": "gull.png", "at": [x, y], "parallax": 0.3, "scroll": scroll, "wrap": 1200, "alpha": alpha, "wind": {"push": push},
            "frames": {"cells": 24, "ticks": 6, "phase": phase}}


def wave(x, y, at, alpha):
    return {"file": "wave.png", "at": [x, y], "parallax": 1.0, "alpha": alpha, "frames": {"cells": 14, "ticks": 4, "gust": at}}


def wisps(file, y, scroll, push, alpha, more):
    """Thin cloud high in the sky, far behind all."""
    return {"file": file, "at": [0, y], "parallax": 0.25, "scroll": scroll, "alpha": alpha, "wind": {"push": push, "alpha": more}}


def low(file, y, scroll, push, alpha, more, parallax=1.0):
    """Mist or dust near the ground."""
    return {"file": file, "at": [0, y], "parallax": parallax, "scroll": scroll, "alpha": alpha, "wind": {"push": push, "alpha": more}}


def driven(alpha):
    """Slanted rain that is there only in a gust."""
    return {"file": "gust_rain.png", "at": [0, 0], "parallax": 0.9, "scroll": -5.5, "scroll_y": 13.0, "alpha": 0.0, "wind": {"push": 0, "alpha": alpha}}


# Per map. "wind": the px a frame and the alpha a gust adds to a layer it has; "hurry": how much faster its foot then plays; "crests": the
# foot's lightest strokes light up, (rows from the strip's top left dark, more of them at the deck, alpha); "birds": their colours; "tiles": a
# moving tile of build_maps6.py, how much of it, its colour and how many rows; "sky": right over the painting; "near": before the deck, "front": over it (never over a fighter).
GUSTS = {
    "quay": {"wind": {"mist.png": (-1.6, 0.2), "spray.png": (-4.0, 0.4), "weather_far.png": (-0.9, 0.1), "weather.png": (-1.4, 0.1)},
             "hurry": 1.2, "crests": (104, 140, 0.3), "birds": ((44, 84, 94), (240, 252, 250)),
             "sky": [wisps("mist.png", 40, -0.3, -1.8, 0.1, 0.12), bird(330, 66, 0.22, -0.8, 0.75, 0), bird(385, 88, 0.2, -0.85, 0.7, 9),
                     bird(820, 48, 0.26, -0.75, 0.65, 15)],
             "near": [driven(0.4)],
             "front": [wave(740, 432, 140, 1.0), wave(566, 446, 172, 0.85), wave(120, 434, 216, 0.95)]},
    "harlech": {"wind": {"mist.png": (-1.6, 0.2), "foot.png": (-1.6, 0.2), "spray.png": (-4.0, 0.4), "weather_far.png": (-0.9, 0.1), "weather.png": (-1.4, 0.1)},
                "birds": ((58, 64, 70), (222, 222, 208)), "surf": ((112, 130, 134), (212, 222, 220)),
                "sky": [wisps("mist.png", 40, -0.3, -1.8, 0.08, 0.1), bird(560, 96, 0.22, -0.8, 0.75, 0), bird(612, 118, 0.2, -0.85, 0.7, 9), bird(900, 66, 0.26, -0.75, 0.65, 15)],
                "front": [wave(-70, 432, 140, 0.9), wave(900, 440, 172, 0.9)]},
    # snow dust off the rampart, two ravens far off
    "hohenwerfen": {"wind": {"mist.png": (-1.6, 0.2), "weather_far.png": (-1.6, 0.2), "weather.png": (-2.6, 0.1), "foot.png": (-2.0, 0.35)},
                    "birds": ((42, 46, 58), (112, 118, 130)),
                    "sky": [wisps("mist.png", 40, -0.2, -1.5, 0.1, 0.12), bird(420, 70, 0.2, -0.7, 0.85, 0), bird(452, 84, 0.2, -0.7, 0.8, 11)]},
    # a closed yard: the wind comes down into it now and then and takes some leaves along
    "malbork": {"wind": {"mist.png": (1.0, 0.15), "foot.png": (1.0, 0.2), "weather_far.png": (1.6, 0.1), "weather.png": (2.6, 0.1)},
                "sky": [wisps("mist.png", -60, 0.2, 1.2, 0.14, 0.14)]},
    # no gust under the crowns, only the mist breathes; now and then a single bird far back
    "grove": {"wind": {"mist.png": (0.7, 0.2), "foot.png": (0.6, 0.2)}, "birds": ((56, 76, 64), (150, 170, 146)),
              "sky": [{**bird(300, 128, 0.3, 0.2, 0.7, 5), "wrap": 3600}]},
    # the smoke's own way, to the left
    "fleet": {"wind": {"mist.png": (-1.0, 0.15), "foot.png": (-1.2, 0.2), "weather_far.png": (-1.4, 0.2), "weather.png": (-2.0, 0.1)}},
    # it blows to the right, as the wind there does already. No birds: among the blown blades they would be lost
    "montsaintmichel": {"wind": {"mist.png": (1.4, 0.2), "weather_far.png": (1.6, 0.15), "seeds.png": (2.2, 0.15), "weather.png": (2.8, 0.1)},
                        "hurry": 1.2, "crests": (40, 118, 0.16),
                        "sky": [{**wisps("mist.png", 36, 0.3, 1.8, 0.14, 0.16), "gust": {"px": 14, "period": 540}}]},
    # warm dust off the arena's floor
    "colosseum": {"wind": {"embers.png": (2.4, 0)}, "glow": "#f1b57f",
                  "tiles": {"gust_dust.png": (b.SAND, 1, "#ffd8a0", 230), "gust_wisps.png": (b.MIST, 1, "#f8a878", 86),
                            "foot_dust.png": (b.MIST, 1, "#f8a878", 86)},
                  "sky": [wisps("gust_wisps.png", 30, 0.25, 1.6, 0.12, 0.14)],
                  "near": [low("gust_wisps.png", 340, 0.3, 2.2, 0.15, 0.35, 0.4),
                           {"file": "gust_dust.png", "at": [0, 300], "parallax": 0.7, "scroll": 1.2, "alpha": 0.0,
                            "wind": {"push": 3.5, "alpha": 0.9}}],
                  "front": [low("foot_dust.png", 446, 0.5, 3.0, 0.12, 0.6)]},
    "steppe": {"wind": {"mist.png": (1.4, 0.2), "weather_far.png": (2.0, 0.2), "weather.png": (2.8, 0.1)}, "hurry": 1.2, "crests": (50, 118, 0.14),
               "sky": [wisps("mist.png", 30, 0.25, 1.8, 0.08, 0.12)]},
    # the surf runs up faster; no breaking wave: the sea lies on the side the wind blows to
    "hotgates": {"wind": {"mist.png": (1.2, 0.2), "weather_far.png": (2.2, 0.3), "weather.png": (1.8, 0)}, "hurry": 1.2, "crests": (50, 130, 0.17),
                 "sky": [wisps("mist.png", 40, 0.2, 1.5, 0.1, 0.12)]},
    # a night breeze: mist, thin cloud over the moon, sparks off the lamps
    "citadel": {"wind": {"mist.png": (1.0, 0.15), "foot.png": (1.0, 0.25)}, "tiles": {"gust_motes.png": (b.MOTES0, 0.6, "#f0a850", 540)},
                "sky": [wisps("mist.png", 34, 0.2, 1.4, 0.16, 0.2)],
                "near": [{"file": "gust_motes.png", "at": [0, 0], "parallax": 0.7, "scroll": 0.25, "scroll_y": -0.25, "alpha": 0.0,
                          "wind": {"push": 1.6, "alpha": 0.8}}]},
    "cloudstep": {"wind": {"wisps.png": (-1.0, 0.2), "mist.png": (-1.4, 0.15), "weather_far.png": (-1.3, 0.2), "weather.png": (-1.2, 0),
                           "foot.png": (-1.0, 0.2)}},
    "oldstones": {"wind": {"mist.png": (-1.4, 0.15), "weather_far.png": (-0.9, 0.12), "weather.png": (-1.4, 0.12), "foot.png": (-1.0, 0.2)},
                  "rain": ((139, 137, 148), (212, 210, 221)),
                  "sky": [wisps("mist.png", 36, -0.25, -1.6, 0.1, 0.12)],
                  "near": [driven(0.3)]},
    "temple": {"wind": {"sand.png": (3.0, 0.4)}, "tiles": {"gust_wisps.png": (b.MIST, 1, "#fff0d0", 86), "foot_dust.png": (b.MIST, 1, "#fff0d0", 86)},
               "sky": [wisps("gust_wisps.png", 40, 0.25, 1.6, 0.1, 0.14)],
               "near": [low("gust_wisps.png", 340, 0.3, 2.2, 0.12, 0.35, 0.4)], "front": [low("foot_dust.png", 452, 0.5, 3.0, 0.1, 0.5)]},
    # here and on the maps below its own weather stays the first layer (test_stages.gd): all that is new lies over it
    "castle": {"wind": {"petals.png": (-1.2, 0)}, "tiles": {"gust_wisps.png": (b.MIST, 1, "#8890b8", 86), "foot_dust.png": (b.MIST, 1, "#6870a0", 86)},
               "near": [wisps("gust_wisps.png", 60, -0.2, -1.4, 0.12, 0.16), low("gust_wisps.png", 336, -0.25, -1.6, 0.12, 0.25, 0.4)],
               "front": [low("foot_dust.png", 452, -0.3, -1.6, 0.1, 0.25)]},
    # a dry dawn over the lake: thin mist, a little dust, birds far off
    "pyramid": {"wind": {"mist.png": (1.2, 0.15), "weather_far.png": (2.0, 0.25), "weather.png": (1.2, 0.1)}, "birds": ((62, 60, 56), (176, 166, 138)),
                "sky": [wisps("mist.png", 150, 0.12, 0.8, 0.12, 0.1), bird(560, 90, 0.22, 0.6, 0.8, 0), bird(596, 108, 0.2, 0.6, 0.75, 9)]},
    # these three on their redrawn pictures (build_old3.py)
    "fjord": {"wind": {"snow.png": (-2.4, 0)}, "hurry": 1.2, "tiles": {"gust_wisps.png": (b.MIST, 1, "#e9ede3", 86), "foot_dust.png": (b.MIST, 1, "#f0f4f4", 86)},
              "near": [wisps("gust_wisps.png", 44, -0.25, -1.6, 0.1, 0.14), low("gust_wisps.png", 336, -0.3, -2.0, 0.14, 0.3, 0.4)],
              "front": [low("foot_dust.png", 456, -0.5, -3.0, 0.08, 0.45)]},
    # no wind under these trees: the mist breathes and the water stirs, no more; it is full as it is
    "swamp": {"wind": {"mist.png": (0.8, 0.3)}, "hurry": 0.8},
    "causeway": {"wind": {"rain.png": (-1.4, 0.1)}, "hurry": 1.2, "rain": ((128, 92, 88), (214, 170, 160)),
                 "tiles": {"gust_wisps.png": (b.MIST, 1, "#a07068", 86)},
                 "near": [wisps("gust_wisps.png", 40, -0.25, -1.6, 0.08, 0.12), driven(0.35)]},
}


def tint(a, dark, pale):
    """A picture's own light and shade between two of the map's colours. No soft rim: a pixel is there, half there, or not."""
    g = a[..., :3].max(axis=2, keepdims=True) / 255
    a = a.copy()
    a[..., :3] = np.array(dark) + (np.array(pale) - np.array(dark)) * g
    a[..., 3] = np.where(a[..., 3] > 150, 255, np.where(a[..., 3] > 60, 120, 0))
    a[a[..., 3] == 0] = 0
    return a


def frame(folder, name):
    return np.asarray(Image.open(Path(folder) / "pfx" / (name + ".png")).convert("RGBA"), float)


def gull(folder, dark, pale):
    """The pixelfx bird in four tones of the map, at half size."""
    cells = []
    for k in range(24):
        a = frame(folder, "gull_%d" % k)[20:62, 34:79].copy()
        lab, _ = ndimage.label(a[..., 3] > 60, ROUND)
        a[lab != np.argmax(np.bincount(lab.ravel())[1:]) + 1] = 0  # no loose feather
        a[..., :3] *= a[..., 3:] > 60
        a = np.asarray(Image.fromarray(a.astype(np.uint8), "RGBA").resize((23, 21), Image.BOX), float).copy()
        a[..., :3] = np.floor(np.clip((a[..., :3].max(axis=2) - 90) / 130, 0, 0.99) * 4)[..., None] * 85
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        cells.append(tint(a, dark, pale))
    return np.concatenate(cells, axis=1)


def breaking(folder, dark=(96, 150, 156), pale=(205, 243, 238)):
    """The wave from the moment it breaks, coming from the right, without the effect's own flat sea line."""
    cells = []
    for k in range(21, 35):
        a = frame(folder, "wave_%d" % k)[:, ::-1][8:92, 42:142].copy()
        a[77:] = 0
        a[74:, :22] = a[74:, 78:] = 0
        cells.append(tint(a, dark, pale))
    return np.concatenate(cells, axis=1)


def driving_rain(folder, dark, pale):
    """The storm's near rain, falling to the left: nine moments of it side by side, no streak cut by an edge."""
    rows = []
    for y in range(3):
        row = []
        for x in range(3):
            a = frame(folder, "storm_%d" % (y * 3 + x))[:160, ::-1].copy()
            lab, _ = ndimage.label(a[..., 3] > 0, ROUND)
            a[np.isin(lab, np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))] = 0
            row.append(a)
        rows.append(np.concatenate(row, axis=1))
    return tint(np.concatenate(rows), dark, pale)


def crests(out, man, quiet, deck_quiet):
    """The lightest strokes of the foot's drawings, each on its own drawing: they light up as the wind goes over them."""
    foot = np.asarray(Image.open(out / "foot.png").convert("RGBA"), float)
    main = np.asarray(Image.open(out / "main.png").convert("RGBA"))[..., 3] > 0
    layer = {l["file"]: l for l in man["layers"]}
    cells = layer["foot.png"]["frames"]["cells"]
    wide = foot.shape[1] // cells
    x, y = (layer["main.png"]["at"][k] - layer["foot.png"]["at"][k] for k in (0, 1))
    deck = np.zeros((foot.shape[0], wide), bool)
    main = main[max(-y, 0):foot.shape[0] - y]
    deck[max(y, 0):max(y, 0) + main.shape[0], x:x + main.shape[1]] = main
    made = np.zeros_like(foot)
    for c in range(cells):
        cell = foot[:, c * wide:(c + 1) * wide]
        g, on = cell[..., :3].mean(axis=2), cell[..., 3] > 0
        soft = ndimage.uniform_filter(np.where(on, g, 0), 25) / np.maximum(ndimage.uniform_filter(on.astype(float), 25), 0.05)
        light = on & (g - soft > 14) & ~ndimage.binary_dilation(deck, iterations=6)
        light[:quiet] = False
        light[:deck_quiet, x - 12:x + main.shape[1] + 12] = False
        lab, _ = ndimage.label(light, ROUND)
        light &= np.bincount(lab.ravel())[lab] >= 4
        light &= ndimage.binary_erosion(on, iterations=3, border_value=1)  # not the strip's own cut edge
        made[:, c * wide:(c + 1) * wide][light] = (*b.rgb(man["light"]["rim"]), 255)
    return made


def bare(man):
    """stage.json's layers without what a gust added."""
    seen, layers = set(), []
    for l in reversed(man["layers"]):  # the high wisps use a picture the map has: its own layer is the later one
        key = (l["file"], l.get("trial"), l.get("frames", {}).get("phase"))  # two fires of one strip
        if l["file"] in ADDED or key in seen:
            continue
        seen.add(key)
        l.pop("wind", None)
        l.get("frames", {}).pop("hurry", None)
        layers.append(l)
    return layers[::-1]


def add(folder, sid, art=b.ART):
    g, out = GUSTS[sid], Path(art) / sid
    man = json.loads((out / "stage.json").read_text(encoding="utf-8"))
    man["layers"] = bare(man)
    save = lambda a, name: Image.fromarray(a.round().clip(0, 255).astype(np.uint8), "RGBA").save(out / name, optimize=True)
    layer = {l["file"]: l for l in man["layers"]}
    for name, (push, alpha) in g.get("wind", {}).items():
        for l in man["layers"]:
            if l["file"] == name:  # the castle has its petals twice: now and on trial
                l["wind"] = {"push": push, **({"alpha": alpha} if alpha else {})}
    sky, near, front = (list(g.get(k, [])) for k in ("sky", "near", "front"))
    if "hurry" in g:
        layer["foot.png"]["frames"]["hurry"] = g["hurry"]
    if "crests" in g:
        quiet, deck_quiet, alpha = g["crests"]
        save(crests(out, man, quiet, deck_quiet), "crests.png")
        foot = layer["foot.png"]
        sky.append({"file": "crests.png", "at": foot["at"], "parallax": 1.0, "alpha": 0.0, "blend": "add", "wind": {"push": 0, "alpha": alpha},
                    "frames": dict(foot["frames"])})
    if "birds" in g:
        save(gull(folder, *g["birds"]), "gull.png")
    for name, (src, share, colour, rows) in g.get("tiles", {}).items():
        b.weather(folder, src, share, colour, 999, man["light"]).crop((0, 0, 960, rows)).save(out / name, optimize=True)
    if "glow" in g:
        shine, at = b.glow(Image.open(out / "far.png"), b.rgb(g["glow"]))
        shine.save(out / "gust_glow.png", optimize=True)
        sky.insert(0, {"file": "gust_glow.png", "at": list(at), "parallax": 1.0, "blend": "add",
                       "pulse": {"period": 260, "min": 0.15, "max": 0.9, "phase": 0.0}})
    used = {l["file"] for l in near + front}
    if "gust_rain.png" in used:
        save(driving_rain(folder, *g.get("rain", ((137, 178, 179), (199, 240, 236)))), "gust_rain.png")
    if "wave.png" in used:
        save(breaking(folder, *g.get("surf", ())), "wave.png")
    files = [l["file"] for l in man["layers"]]
    first = max((files.index(f) + 1 for f in ("far.png", "glow.png", "foot.png") if f in files and files.index(f) < files.index("main.png")))
    deck = files.index("main.png")
    man["layers"] = man["layers"][:first] + sky + man["layers"][first:deck] + near + [man["layers"][deck]] + front + man["layers"][deck + 1:]
    (out / "stage.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")
    print("%s: %d layers, %d KB added" % (sid, len(man["layers"]), sum((out / f).stat().st_size for f in ADDED if (out / f).exists()) / 1024))


if __name__ == "__main__":
    for one in sys.argv[2:] or GUSTS:
        add(sys.argv[1], one)

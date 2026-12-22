"""stage_touches.py: small repairs and trial looks on the shipped stage art (the swarm's stage findings, 22 Dec).

The raw paintings and pixelfx frames build_stages_v2.py reads (art/previews) are not kept with the game, so these work
on the shipped pictures; build_stages_v2.py calls the same functions, so a full rebuild gives the same result.
A layer with "trial": true is drawn only when view/stage_view.gd's TRIAL_LOOKS is on, one with "trial": false only
when it is off (the owner sees a before and after first).
Usage: python -B tools/art/stages/stage_touches.py <art/stages to read> <art/stages to write>
Run it once, on the causeway pictures as they were before 22 Dec: a second run would ease the joins again.
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image

WIDE = 128  # as build_stages_v2.py: art px the causeway is widened by on each side
FEATHER = 16  # art px outside each join that ease from the plate's mirrored edge to the widened painting
HAZE = ("#928486", 0.45, 120, 330)  # the causeway's rim colour, its strength at fighter height, rows it fades in over
MIST = {"colosseum": ("#f1b57f", 0.4), "fjord": ("#e0e4eb", 0.8)}  # rim colour, layer alpha: arena dust, blown snow
PETALS = 0.7  # the castle's petals in the trial look (now 1.0)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def feather(wide, far_w):
    """The widened plate with its two joins eased: the FEATHER columns outside each join are mixed with the middle's
    mirrored edge columns, most at the join, and cut back to the picture's own colours. The middle is untouched."""
    a = np.asarray(wide.convert("RGB")).copy()
    colours = np.unique(a.reshape(-1, 3), axis=0).astype(float)
    reach = np.repeat(np.random.default_rng(7).integers(FEATHER // 2, FEATHER + 1, a.shape[0] // 3 + 1), 3)[:a.shape[0]]
    for d in range(FEATHER):  # each band of 3 rows eases over 8 to 16 px, so the deck's end breaks off unevenly
        w = np.clip(1.0 - d / reach, 0.0, 1.0)[:, None]
        for out, mirror in ((WIDE - 1 - d, WIDE + d), (WIDE + far_w + d, WIDE + far_w - 1 - d)):
            mixed = a[:, out] * (1.0 - w) + a[:, mirror] * w
            a[:, out] = colours[((mixed[:, None, :] - colours[None]) ** 2).sum(axis=2).argmin(axis=1)]
    return Image.fromarray(a)


def haze(size):
    """A pale veil in the causeway's rim colour behind the fighters: nothing at the top, full from fighter height down."""
    colour, strength, y0, y1 = HAZE
    t = np.clip((np.arange(size[1]) - y0) / float(y1 - y0), 0.0, 1.0)
    alpha = (t * t * (3 - 2 * t) * strength * 255).round().astype(np.uint8)
    a = np.zeros((size[1], size[0], 4), np.uint8)
    a[..., :3] = rgb(colour)
    a[..., 3] = alpha[:, None]
    return Image.fromarray(a)


def tinted(mist, colour):
    """The swamp's mist band in another stage's rim colour, its own shape and steps of alpha kept."""
    a = np.asarray(mist.convert("RGBA")).copy()
    a[..., :3] = rgb(colour)
    return Image.fromarray(a)


def trial_layers(name, layers):
    """Stage `name`'s layers with its trial looks added (once: layers that carry "trial" are made anew)."""
    out = [dict(l) for l in layers if "trial" not in l or l["file"] == "petals.png" and not l["trial"]]
    for l in out:
        l.pop("trial", None)
    at = next(i for i, l in enumerate(out) if l["file"] == "far.png") + 1
    if name == "causeway":  # as wide as the plate and moving with it, under the rain so the rain is not dimmed
        out.insert(at, {"file": "haze.png", "at": list(out[0]["at"]), "parallax": 1.0, "trial": True})
    elif name in MIST:
        i = next(i for i, l in enumerate(out) if l["file"] == "main.png")
        out.insert(i, {"file": "mist.png", "at": [0, 330], "parallax": 0.4, "scroll": 0.15, "alpha": MIST[name][1], "trial": True})
    elif name == "castle":
        i = next(i for i, l in enumerate(out) if l["file"] == "petals.png")
        out[i]["trial"] = False
        out.insert(i + 1, {**out[i], "alpha": PETALS, "trial": True})
    return out


if __name__ == "__main__":
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    far = Image.open(src / "causeway/far.png").convert("RGB")
    main_h = Image.open(src / "causeway/main.png").height
    for name in ("causeway", "colosseum", "fjord", "castle"):
        (dst / name).mkdir(parents=True, exist_ok=True)
        text = (src / name / "stage.json").read_bytes().decode("utf-8")
        man = json.loads(text)
        man["layers"] = trial_layers(name, man["layers"])
        new = json.dumps(man, indent=1)
        (dst / name / "stage.json").write_bytes((new.replace("\n", "\r\n") if "\r\n" in text else new).encode("utf-8"))
    eased = feather(far, far.width - 2 * WIDE)
    eased.save(dst / "causeway/far.png")
    eased.crop((0, far.height - main_h, far.width, far.height)).convert("RGBA").save(dst / "causeway/main.png")  # main is the plate's deck strip
    haze(far.size).save(dst / "causeway/haze.png", optimize=True)
    mist = Image.open(src / "swamp/mist.png")
    for name, (colour, _alpha) in MIST.items():
        tinted(mist, colour).save(dst / name / "mist.png", optimize=True)

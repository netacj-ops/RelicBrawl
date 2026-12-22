"""Two small shared sheets cut from the dust that exists, into art/fx/fx.json: launch_puff (the smoke behind a heavy launch:
effects.gd always asked for it) and mist_pale, the thin mist at an ancestor's feet.

  python -B tools/art/fx/puffs.py
"""
import json
import pathlib

import numpy as np
from PIL import Image

FX = pathlib.Path(__file__).resolve().parents[3] / "art/fx"
GREY = [(92, 92, 96), (128, 128, 130), (162, 162, 162), (196, 194, 190)]
PALE = [(143, 164, 184), (180, 198, 212), (216, 228, 236)]


def ramp(a, colours):
    """The sheet's own shades, dark to light, put on the ramp's."""
    out, on = a.copy(), a[..., 3] > 0
    lum = a[..., :3].astype(float) @ [0.299, 0.587, 0.114]
    lo, hi = np.percentile(lum[on], [5, 95])
    k = np.clip((lum - lo) / max(hi - lo, 1) * len(colours), 0, len(colours) - 1).astype(int)
    out[..., :3][on] = np.array(colours, np.uint8)[k[on]]
    return out


def main():
    text = (FX / "fx.json").read_text(encoding="utf-8")
    man = json.loads(text)
    e = man["fx"]["land_dust"]
    a, (w, h) = np.array(Image.open(FX / e["file"]).convert("RGBA")), e["cell"]
    ax, ay = e["anchor"]

    puff = a[:, 12 * w:20 * w].reshape(h, 8, w, 4)[:, :, ax - 20:ax + 20].copy()   # its middle, 40 px a cell
    ys, xs = np.mgrid[0:h, 0:40]
    puff[(((xs - 19.5) / 19) ** 2 + ((ys - 24) / 15) ** 2 > 1)[:, None, :].repeat(8, 1)] = 0   # round, not cut off square
    puff = puff.reshape(h, 320, 4)
    Image.fromarray(ramp(puff, GREY)).save(FX / "launch_puff.png")
    man["fx"]["launch_puff"] = {"file": "launch_puff.png", "cell": [40, h], "frames": 8, "ticks": 2, "alpha": 0.4, "anchor": [20, 24],
                                "use": "behind a heavy launch, one each 16 px of his way", "source": "land_dust cells 12 to 19 (tools/art/fx/puffs.py)"}
    Image.fromarray(ramp(a[:, 8 * w:18 * w], PALE)).save(FX / "mist_pale.png")
    man["fx"]["mist_pale"] = {"file": "mist_pale.png", "cell": [w, h], "frames": 10, "ticks": 2, "alpha": 0.3, "anchor": [ax, ay],
                              "use": "an ancestor's feet as he comes and goes", "source": "land_dust cells 8 to 17 (tools/art/fx/puffs.py)"}
    (FX / "fx.json").write_text(json.dumps(man, indent=1) + ("\n" if text.endswith("\n") else ""), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()

"""make_real_ab.py: the B side of an A/B, not shipped: the approved metal layers and the GO and GAME calls remade with
recorded swords and a recorded low horn (all CC0). Same slots, same loudness as the files in art/sfx, so they can be
swapped in file for file. Prints each one's level against the approved file.

  python -B tools/art/sfx/make_real_ab.py <out dir>
"""
import pathlib
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import pick_sfx as P  # noqa: E402
from make_ko_sfx import CLASH, DL  # noqa: E402
from make_metal_sfx import blade, mix  # noqa: E402
from make_ui_sfx import loud  # noqa: E402

SR = P.SR
LIGHT = "oga_weapon_impacts/Dagger Katana Blade on Blade.wav"
HAFT = "oga_weapon_impacts/Seax Axe Blade on Haft.wav"
SCRAPE = "oga_tinysized/sfx-cc0/metal-knife-scrape-0%d.wav"
HORN = "oga_horn/theircoming3_0.ogg"


def cut(tmp, file, start, dur, pitch=1.0):
    """dur seconds from start (after the pitch change), faded out."""
    x = P.read(DL / file, tmp)[int(SR * start):int(SR * (start + dur * pitch))]
    x = signal.resample(x, int(len(x) / pitch))
    return x * np.linspace(1, 0, len(x)) ** 2


def build(out):
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        c = lambda *a: cut(tmp, *a)
        made = {}
        for k in range(4):
            made[f"metal_tick_{k}"] = mix([(c(LIGHT, (0.12, 0.99, 1.71, 2.7)[k], 0.09), 0), (c(SCRAPE % (k % 3 + 1), 0.1, 0.05), -10)], -6)
            made[f"metal_ring_{k}"] = mix([(c(CLASH, (0.24, 1.83, 3.88, 6.35)[k], 0.6), 0), (blade((640, 700, 590, 760)[k], 0.6, 7, rise=150), -6),
                                           (c(SCRAPE % (k % 3 + 1), 0.1, 0.15), -10)], -4, 0.03)
            made[f"shield_clank_{k}"] = mix([(c(HAFT, (0.64, 1.97, 3.62, 6.07)[k], 0.2, 0.75), 0),
                                             (c(f"oga_sword_clash/sword_clash.{k + 1}.ogg", 0, 0.15, 0.7), -9)], -5)
        # the horn's harmonics sit on 38.3 Hz: moved so the approved cornu's notes are among them
        for name, pitch, dur in (("count_go", 36.67 / 38.3, 1.3), ("game", 41.25 / 38.3, 2.4)):
            old = P.read(P.ROOT / f"art/sfx/ui/{name}.ogg", tmp)
            low = c(HORN, 0, dur, pitch)
            low = low / loud_gain(low) * loud_gain(old) * 10 ** (-3 / 20) * np.minimum(np.arange(len(low)) / (0.06 * SR), 1)
            n = max(len(old), len(low))
            made[name] = np.pad(old, (0, n - len(old))) + np.pad(low, (0, n - len(low)))
        print("| sound | approved: peak, loudest 50 ms | recorded: peak, loudest 50 ms |\n|---|---|---|")
        for name, x in made.items():
            p = P.ROOT / f"art/sfx/{name}.ogg"
            old = P.read(p if p.exists() else P.ROOT / f"art/sfx/ui/{name}.ogg", tmp)
            x = x * loud_gain(old) / loud_gain(x)
            x = x * min(1, 10 ** (-1 / 20) / np.abs(x).max())  # a recorded clash is spikier: never clip for the level
            P.write(x, tmp, out / f"{name}.ogg")
            print("| %s | %.1f, %.1f | %.1f, %.1f |" % ((name,) + loud(old) + loud(x)))


def loud_gain(x):
    return 10 ** (loud(x)[1] / 20)


if __name__ == "__main__":
    build(pathlib.Path(sys.argv[1]))

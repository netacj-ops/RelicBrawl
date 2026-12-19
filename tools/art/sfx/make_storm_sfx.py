"""make_storm_sfx.py: the two sounds under the cloud transitions (view/transition.gd), art/sfx/ui/storm_pass.ogg (the
tempest: wind swelling to the cover, one quiet beat, and away) and storm_drift.ogg (the breeze: one soft gust).
Made here in numpy: band-passed noise whose band and level follow the storm. No samples, no downloads.

  python -B tools/art/sfx/make_storm_sfx.py
"""
import pathlib
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import pick_sfx as P  # noqa: E402  the fight sounds' writer

SR = P.SR
RNG = np.random.default_rng(11)  # fixed: the same files every run


def wind(dur, level, lo, hi):
    """Noise through a band that opens with `level` (0..1 over time): a gust, not a hiss."""
    n = int(SR * dur)
    env = np.interp(np.arange(n) / n, *zip(*level))
    dark = signal.lfilter(*signal.butter(2, [lo, lo * 3], "band", fs=SR), RNG.standard_normal(n))
    bright = signal.lfilter(*signal.butter(2, [lo * 2, hi], "band", fs=SR), RNG.standard_normal(n))
    x = (dark + bright * env * 0.6) * env
    return x / np.abs(x).max()


if __name__ == "__main__":
    made = {
        # 44 frames: winds in over 14, shut and calm for 10, unwinds over 20
        "storm_pass": wind(0.85, [(0, 0), (0.25, 1.0), (0.38, 0.35), (0.5, 0.3), (0.65, 0.8), (1, 0)], 180, 1800) * 0.5,
        "storm_drift": wind(0.45, [(0, 0), (0.4, 1.0), (1, 0)], 300, 2400) * 0.3,
    }
    with tempfile.TemporaryDirectory() as tmp:
        for name, x in made.items():
            P.write(x, pathlib.Path(tmp), P.ROOT / f"art/sfx/ui/{name}.ogg")
            print(name, f"{len(x) / SR:.2f} s, peak {20 * np.log10(np.abs(x).max()):.1f} dB")

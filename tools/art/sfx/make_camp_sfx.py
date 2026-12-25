"""make_camp_sfx.py: the night at the select's camp (view/camp_sound.gd), art/sfx/ui/camp_*.ogg: two beds that loop (fire; crickets
and wind in the leaves) and what is heard now and then over them. The fire, the wind, the horse and the whoosh are made here in numpy;
the crickets and the owl are recordings of the US National Park Service (public domain), the clink Kenney's pots (CC0), the far talk
lines spoken by Kokoro (Apache 2.0) on our own PC, muffled until no word is left.

  python -B tools/art/sfx/make_camp_sfx.py <nps folder> <Kenney RPG Audio folder> <folder of the spoken lines>
"""
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import pick_sfx as P  # noqa: E402  the fight sounds' writer

SR = P.SR
RNG = np.random.default_rng(25)  # fixed: the same files every run


def read(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def band(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def noise(n, lo, hi):
    x = band(RNG.standard_normal(n), lo, hi)
    return x / x.std()


def slow(n, every, lo, hi):
    """A level that wanders between lo and hi, a new aim about every `every` seconds."""
    k = max(int(n / SR / every), 2) + 1
    at = np.sort(np.r_[0, RNG.uniform(0, n, k - 2), n])
    return np.interp(np.arange(n), at, RNG.uniform(lo, hi, k))


def loop(x, over=2.0):
    """Its end runs into its beginning."""
    n = int(over * SR)
    u = np.sqrt(np.linspace(0, 1, n))
    head = x[:n] * u + x[-n:] * u[::-1]
    return np.r_[head, x[n:-n]]


def level(x, rms_db, peak=0.7):
    x = x * 10 ** (rms_db / 20) / np.sqrt((x ** 2).mean())
    return np.tanh(x / peak) * peak


def far(x, wet=0.5, dark=1800):
    """Heard through the trees: a short dark echo of the wood."""
    n = int(1.1 * SR)
    room = RNG.standard_normal(n) * np.exp(-np.arange(n) / (0.22 * SR))
    room = signal.sosfilt(signal.butter(2, dark, fs=SR, output="sos"), room)
    out = signal.fftconvolve(np.r_[x, np.zeros(n)], room / np.sqrt((room ** 2).sum()))[: len(x) + n]
    return np.r_[x, np.zeros(n)] * (1 - wet) + out * wet


def fade(x, a=0.02, b=0.3):
    n, m = int(a * SR), int(b * SR)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m) ** 2
    return x


def snaps(n, a_second):
    """Wood that snaps: clicks of every size, most of them tiny, in clusters."""
    out = np.zeros(n + SR)
    busy = slow(n, 0.7, 0.1, 1.9)
    for at in np.where(RNG.random(n) < busy * a_second / SR)[0]:
        long = int(SR * RNG.uniform(0.002, 0.012))
        hit = RNG.standard_normal(long * 5) * np.exp(-np.arange(long * 5) / long)
        out[at:at + len(hit)] += band(hit, RNG.uniform(500, 1600), RNG.uniform(3500, 9000), 1) * min(RNG.pareto(1.7) * 0.25, 3.0)
    return out[:n]


def fire(dur):
    n = int(dur * SR)
    return noise(n, 60, 260) * 0.16 * slow(n, 0.5, 0.5, 1.4) + noise(n, 300, 1400) * 0.05 * slow(n, 0.3, 0.4, 1.6) + snaps(n, 26) * 0.9


def wind(dur):
    n = int(dur * SR)
    gust = slow(n, 3.5, 0.15, 1.0)
    return noise(n, 120, 500) * 0.5 * gust + noise(n, 1500, 5200) * 0.3 * gust ** 2  # the air, the leaves in it


def crickets(path, dur):
    x = read(path)[4 * SR:25 * SR]
    x = signal.sosfilt(signal.butter(6, [2600, 7500], "band", fs=SR, output="sos"), x)
    x = loop(x / x.std())
    return np.resize(x, int(dur * SR))


def snort(dur=1.0):
    """A horse blows: breath through lips that flap ever slower."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    flap = 0.5 + 0.5 * signal.sawtooth(2 * np.pi * np.cumsum(27 - 11 * t / dur + slow(n, 0.1, -2, 2)) / SR, 0.25)
    env = np.interp(t, [0, 0.05, 0.3, dur], [0, 1, 0.6, 0]) ** 1.3
    return (noise(n, 180, 900) + 0.35 * noise(n, 900, 2600)) * flap ** 1.6 * env


def talk(folder, dur=4.2):
    """Two men far off: lines on top of one another, turned round and muffled."""
    out = np.zeros(int((dur + 2) * SR))
    lines = [f for v in ["am_michael", "bm_george", "bm_lewis"] for f in sorted(folder.glob(v + "*.wav"))]
    for k in range(7):
        x = signal.resample_poly(read(lines[RNG.integers(len(lines))]), 100, 84)[::-1]
        at = int(SR * (k * dur / 7 + RNG.uniform(0, 0.25)))
        x = x[: len(out) - at]
        out[at:at + len(x)] += x * RNG.uniform(0.4, 1.0)
    return fade(signal.sosfilt(signal.butter(4, [110, 520], "band", fs=SR, output="sos"), out[: int(dur * SR)]), 0.4, 0.8)


def whoosh():
    """The fire leaps: a breath in, the soft thud as it catches, its rush, and the wood that snaps after."""
    n = int(1.7 * SR)
    t = np.arange(n) / SR
    rush = np.interp(t, [0, 0.09, 0.19, 0.4, 1.0, 1.7], [0.05, 0.12, 1, 0.55, 0.16, 0])
    body = noise(n, 70, 320) * rush + noise(n, 320, 1500) * 0.45 * rush ** 1.4 + noise(n, 1500, 5000) * 0.14 * rush ** 2.2
    thud = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.1, 0.5], [95, 95, 42])) / SR) * np.interp(t, [0, 0.09, 0.13, 0.6], [0, 0, 1.6, 0])
    flutter = 1 + 0.3 * signal.sosfilt(signal.butter(2, 14, fs=SR, output="sos"), RNG.standard_normal(n)) * 20
    return fade(body * np.clip(flutter, 0.4, 1.7) + thud + snaps(n, 40) * np.interp(t, [0, 0.2, 0.5, 1.7], [0, 0.4, 1, 0.1]), 0.01, 0.4)


if __name__ == "__main__":
    nps, kenney, spoken = map(pathlib.Path, sys.argv[1:4])
    pots = [read(kenney / f"metalPot{k}.ogg") for k in (1, 3)]
    clink = np.zeros(int(1.6 * SR))
    clink[: len(pots[0][: SR])] += pots[0][: SR]
    clink[int(0.45 * SR): int(0.45 * SR) + len(pots[1][: SR])] += 0.4 * pots[1][: SR]
    made = {
        "camp_fire": level(loop(fire(16.0)), -24),
        "camp_night": level(loop(wind(27.0) * 0.8 + crickets(nps / "nri-Cricket.mp3", 27.0) * 0.16), -25),
        "camp_owl": level(fade(far(signal.sosfilt(signal.butter(2, 1600, fs=SR, output="sos"), read(nps / "nri-SpottedOwlYOSE.mp3")), 0.6), 0.05, 0.5), -25),
        "camp_horse": level(fade(far(snort(), 0.45), 0.01, 0.4), -25),
        "camp_voices": level(fade(far(talk(spoken), 0.6, 700), 0.2, 0.8), -27),
        "camp_clink": level(fade(far(signal.sosfilt(signal.butter(2, 2600, fs=SR, output="sos"), clink), 0.6, 2600), 0.01, 0.5), -28),
        "camp_whoosh": level(whoosh(), -15),
    }
    with tempfile.TemporaryDirectory() as tmp:
        for name, x in made.items():
            P.write(x, pathlib.Path(tmp), P.ROOT / f"art/sfx/ui/{name}.ogg")
            print(name, f"{len(x) / SR:.1f} s, {20 * np.log10(x.std()):.0f} dB, peak {20 * np.log10(np.abs(x).max()):.1f}")

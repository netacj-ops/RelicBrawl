"""make_metal_sfx.py: the swords-and-metal layers under the hits (the owner: "make the hit sound effects sound like swords
and metal but subtle"). They go UNDER the existing hit files, which stay as they are; view/sfx.gd HIT_METAL turns them
off for an A/B. Four takes a slot, art/sfx/<slot>_<k>.wav:
  metal_tick   a light hit: a short tick of steel (a blade's first partials, 30-60 ms) and a breath of scrape
  metal_ring   a strong hit: a blade ring with a short tail, a scrape and a little of Kenney's metal impact
  shield_clank a shield hit: a dull, damped clank, bronze or wood, low and short
Every layer is low-passed at 4.5 kHz so nothing pierces. Sources: synthesis (a struck bar's partials) and CC0 samples
from the packs pick_sfx.py uses (art/sfx/SOURCES_metal.md). Prints the hit stacks with and without the layers.

  python -B tools/art/sfx/make_metal_sfx.py [packs dir, default D:/RelicBrawl-work/scratch/sfx_src]
"""
import pathlib
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import pick_sfx as P  # noqa: E402
from make_ui_sfx import loud, t  # noqa: E402

SR = P.SR
RNG = np.random.default_rng(11)
BAR = (1.0, 2.756, 5.404, 8.933)  # a free bar's partials (a blade struck flat), over its lowest
LP = signal.butter(4, 4500, fs=SR)


def blade(f, dur, decay, partials=BAR, beat=1.004, rise=2000):
    """A struck blade: the bar's partials, higher ones dying faster, two near-equal copies beating (the shimmer)."""
    tt = t(dur)
    x = sum((np.sin(2 * np.pi * f * p * tt + k) + 0.6 * np.sin(2 * np.pi * f * p * beat * tt)) * np.exp(-tt * decay * p ** 0.7) / (1 + k)
            for k, p in enumerate(partials))
    return x * (1 - np.exp(-tt * rise))


def scrape(dur, lo=1200, hi=4000):
    """Steel sliding on steel: band-passed noise with a rough, fast-wobbling level, quick in and out."""
    tt = t(dur)
    n = signal.lfilter(*signal.butter(2, [lo, hi], "band", fs=SR), RNG.standard_normal(len(tt)))
    rough = 0.6 + 0.4 * np.sin(2 * np.pi * RNG.uniform(60, 110) * tt + RNG.uniform(0, 6))
    return n * rough * np.sin(np.pi * tt / dur) ** 2


def sample(src, tmp, rows, slot, pack, file, pitch=1.0, keep=None):
    path = P.find(src, pack, file)
    x = P.read(path, tmp)
    if pitch != 1.0:
        x = signal.resample(x, int(len(x) / pitch))
    if keep:
        x = x[:int(SR * keep)]
        x = x * np.linspace(1, 0, len(x)) ** 2
    rows.add(f"| {slot} | {P.PACK_NAME[pack]} | {file} | CC0 1.0 |")
    return x / (np.abs(x).max() + 1e-9)


def mix(parts, peak, wait=0.0):
    """wait: seconds of silence first, so the layer rings just after the blow's own peak instead of on top of it."""
    n = max(len(p) for p, _ in parts)
    x = sum(np.pad(p / (np.abs(p).max() + 1e-9) * 10 ** (db / 20), (0, n - len(p))) for p, db in parts)
    x = signal.lfilter(*LP, x)
    end = len(x) - np.argmax(np.abs(x[::-1]) > 10 ** (-55 / 20))
    x = x[:end]
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    f = min(600, len(x))
    x[-f:] *= np.linspace(1, 0, f)
    return np.concatenate([np.zeros(int(SR * wait)), x])


# slot: (file peak dBFS, the dB effects.gd plays it at (see us.md), [take recipe, ...])
def recipes(src, tmp, rows):
    s = lambda slot, *a, **k: sample(src, tmp, rows, slot, *a, **k)
    return {
        "metal_tick": (-6, [lambda f=f, n=n: mix([(blade(f, 0.09, 60), 0), (scrape(0.035, 1500, 4200), -10),
                                                   (s("metal_tick", "impact", f"impactMetal_light_00{n}.ogg", 1.1, 0.06), -8)], -6)
                            for f, n in ((1180, 0), (1260, 1), (1100, 2), (1330, 3))]),
        "metal_ring": (-4, [lambda f=f, n=n, u=u: mix([(blade(f, 0.7, 7, rise=150), 0), (scrape(0.12, 1000, 3800), -9),
                                                        (s("metal_ring", "oga_rpg", f"sword-unsheathe{u}.wav", 1.2, 0.14), -12),
                                                        (s("metal_ring", "impact", f"impactMetal_medium_00{n}.ogg", 1.0, 0.25), -14)], -4, 0.03)
                            for f, n, u in ((640, 0, ""), (700, 1, 2), (590, 2, 3), (760, 3, 4))]),
        "shield_clank": (-5, [lambda f=f, n=n: mix([(blade(f, 0.18, 30, (1.0, 2.1, 3.4)), 0),
                                                     (s("shield_clank", "impact", f"impactPlate_heavy_00{n}.ogg", 0.75, 0.2), -2),
                                                     (s("shield_clank", "impact", f"impactWood_medium_00{n}.ogg", 0.9, 0.15), -6)], -5)
                              for f, n in ((290, 0), (320, 1), (270, 2), (340, 3))]),
    }


LAYER_DB = {"metal_tick": -10.0, "metal_ring": -5.5, "shield_clank": -2.0}  # the dB effects.gd plays each at (us.md hooks)
TRIM = {"mat_steel": 2.0, "mat_bronze": 2.0, "shield_block": 1.5}  # view/sfx.gd METAL_TRIM: with the layers on, these give way so the hit is no louder


def report(tmp):
    take = lambda s, k, db: P.read(P.ROOT / f"art/sfx/{s}_{k}.wav", tmp) * 10 ** ((db - 12) / 20)
    def stack(*xs):
        n = max(len(x) for x in xs)
        return sum(np.pad(x, (0, n - len(x))) for x in xs)
    def hf(x):
        X = np.abs(np.fft.rfft(x)) ** 2
        return 100 * X[np.fft.rfftfreq(len(x), 1 / SR) > 5000].sum() / X.sum()
    rows = (("light sword hit", lambda k, tr=0: [take("whiff_light", k, -1), take("mat_steel", k, -4.5 - tr * TRIM["mat_steel"])], "metal_tick"),
            ("strong hit", lambda k, tr=0: [take("whiff_heavy", k, -8), take("mat_steel", k, -4 - tr * TRIM["mat_steel"]), take("thump", k, 0)], "metal_ring"),
            ("shield hit", lambda k, tr=0: [take("shield_block", k, 4.5 - tr * TRIM["shield_block"])], "shield_clank"))
    print("| stack (mean of 3 takes) | peak before | RMS before | layer RMS | peak with layer (and trim) | RMS with layer (and trim) | >5 kHz energy with layer |")
    print("|---|---|---|---|---|---|---|")
    for name, mk, layer in rows:
        b, a, l = [], [], []
        for k in range(3):
            old = stack(*mk(k))
            lay = take(layer, k, LAYER_DB[layer])
            new = stack(*mk(k, 1), lay)
            b.append(loud(old)); a.append(loud(new) + (hf(new),)); l.append(loud(lay)[1])
        m = lambda rows, i: np.mean([r[i] for r in rows])
        print(f"| {name} + {layer} | {m(b, 0):.1f} | {m(b, 1):.1f} | {np.mean(l):.1f} | {m(a, 0):.1f} | {m(a, 1):.1f} | {m(a, 2):.1f}% |")


def build(src):
    dst = P.ROOT / "art/sfx"
    rows = set()
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        for slot, (peak, takes) in recipes(src, tmp, rows).items():
            for k, make in enumerate(takes):
                P.write(make(), tmp, dst / f"{slot}_{k}.wav")
        (dst / "SOURCES_metal.md").write_text(
            "# Metal layer sources (metal_tick, metal_ring, shield_clank)\n\nMade by tools/art/sfx/make_metal_sfx.py: "
            "struck-blade partials and scrapes synthesised in numpy (no source), layered with these CC0 samples "
            "(https://creativecommons.org/publicdomain/zero/1.0/), the same packs as SOURCES.md.\n\n"
            "| slot | pack | file | licence |\n|---|---|---|---|\n" + "\n".join(sorted(rows)) + "\n", encoding="utf-8")
        report(tmp)


if __name__ == "__main__":
    build(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/scratch/sfx_src"))

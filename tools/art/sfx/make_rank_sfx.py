"""make_rank_sfx.py: the sounds of ranks, duels, titles, cards, the Blood Oath and the random match, ui_<name>_0.ogg
(the owner: "Make sure the mmr and all that stuff has sound effects"). The menus' family: the drums, bronze and horn of
make_ui_sfx.py over Kenney's CC0 samples; no voice, no tune. Own seed, so the older files stay as they are. Writes its own
part of art/sfx/ui/SOURCES.md and prints lengths and loudness. The files go where tools/art/sfx/own_sounds.sh takes them from.

  python -B tools/art/sfx/make_rank_sfx.py [packs dir] [where to]
"""
import pathlib
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import make_ui_sfx as U  # noqa: E402

U.RNG = np.random.default_rng(31)
SR, drum, gong, frame, horn = U.SR, U.drum, U.gong, U.frame_drum, U.horn
HEAD = "\n## Ranks, duels, titles, cards, Blood Oath, random match\n"


def low(x, hz):
    return signal.lfilter(*signal.butter(2, hz, fs=SR), x)


def grains(dur, many, lo, hi, env):
    """Falling grit, embers, ash: short specks of noise, as thick at each moment as env (0 to 1) says."""
    out = np.zeros(int(SR * (dur + 0.05)))
    for at in U.RNG.uniform(0, dur, many):
        if U.RNG.uniform() < env(at / dur):
            n = int(SR * U.RNG.uniform(0.003, 0.012))
            out[int(at * SR):][:n] += U.RNG.standard_normal(n) * np.hanning(n) * U.RNG.uniform(0.2, 1)
    return signal.lfilter(*signal.butter(2, [lo, hi], "band", fs=SR), out)


def breath(dur, peak, lo, hi):
    """A soft rush of air that is strongest at `peak` of its way."""
    u = np.linspace(0, 1, int(SR * dur))
    env = np.where(u < peak, u / peak, (1 - u) / (1 - peak)) ** 1.6
    return signal.lfilter(*signal.butter(2, [lo, hi], "band", fs=SR), U.RNG.standard_normal(len(u))) * env


def unlock(m, name, deep, long, rms):
    """An iron latch falls, bronze answers: a title small, a card larger, a legendary one deep and long."""
    m = m(name).sample("rpg", "metalLatch.ogg", 1, 0, 0.95 * deep).add(drum(150 * deep, 70 * deep, 0.4 * long), -8, 0.09) \
        .add(gong(294 * deep, 0.9 * long, decay=3.8 / long), -2, 0.09).sample("impact", "impactPlate_medium_001.ogg", -4, 0.09, 0.75 * deep)
    if long > 1.5:
        m.add(drum(70, 38, 1.1, 0.3, 4), -6, 0.09).sample("impact", "impactBell_heavy_001.ogg", -5, 0.09, 0.5)
    return m.done(-9, (0.45 * long, 0.1 + 0.05 * long), rms=rms, lowpass=5000)


def recipes(m):
    return {
        # the running number: a fingertip on a small skin with a speck of bronze; the caller repeats and pitches it
        "rating_count": lambda: m("rating_count").add(drum(430, 330, 0.06, 0.12, 55), 0).add(gong(760, 0.06, decay=32), -15)
            .done(-14, rms=-42, lowpass=2600),
        "rating_up_end": lambda: m("rating_up_end").sample("impact", "impactPlate_medium_003.ogg", -1, 0, 0.7)
            .add(gong(247, 1.0, decay=3.6), 0).add(drum(140, 75, 0.35, 0.3), -9).done(-10, (0.5, 0.15), rms=-33, lowpass=4500),
        "rating_down_end": lambda: m("rating_down_end").sample("impact", "impactMetal_heavy_002.ogg", 0, 0, 0.7)
            .add(drum(110, 62, 0.35, 0.3, 9), -9).add(grains(0.95, 130, 400, 2400, lambda u: (1 - u) ** 1.5), -9, 0.08)
            .done(-10, rms=-34, lowpass=2400),
        # the new emblem: the hammer comes down on bronze, a low drum under it
        "rank_up": lambda: m("rank_up").sample("impact", "impactMetal_medium_001.ogg", 0, 0, 0.75)
            .sample("impact", "impactBell_heavy_001.ogg", -2, 0, 0.6).add(gong(196, 1.4, decay=3), -2).add(drum(95, 42, 0.9, 0.35, 5), -5)
            .done(-7, (0.7, 0.2), rms=-28.6, lowpass=6000),
        # the emblem cracks: two splits close together, then the thud and the crumbs
        "rank_down": lambda: m("rank_down").sample("impact", "impactMining_002.ogg", 2, 0, 0.85).sample("impact", "impactMining_004.ogg", 1, 0.08, 0.7)
            .add(drum(85, 42, 0.7, 0.3, 7), -5, 0.15).add(grains(0.7, 90, 500, 3000, lambda u: (1 - u) ** 2), -8, 0.17)
            .done(-8, (0.7, 0.15), rms=-29.5, lowpass=4200),
        "duel_offer": lambda: m("duel_offer").add(low(horn([(147, 1.0)], 0.9), 1000), 0).done(-12, (1.1, 0.55), rms=-32),
        # two blades laid on each other: one touches, the other slides along it; the drum seals it
        "duel_accept": lambda: m("duel_accept").sample("impact", "impactMetal_light_002.ogg", 0, 0, 0.8)
            .sample("rpg", "drawKnife1.ogg", -1, 0.05, 0.85).sample("impact", "impactMetal_light_004.ogg", 1, 0.17, 0.7)
            .add(drum(120, 52, 0.7, 0.3, 6), -5, 0.17).done(-9, (0.7, 0.18), rms=-30, lowpass=5000),
        # the stake: embers lift off, fly over and lie down on the winner's bronze
        "duel_stake": lambda: m("duel_stake").add(breath(0.95, 0.6, 180, 1100), -3).add(grains(0.95, 200, 700, 3200, lambda u: np.sin(np.pi * u)), -7)
            .add(gong(262, 0.7, decay=5), -6, 0.72).add(drum(130, 70, 0.3, 0.2), -10, 0.72).done(-12, (0.5, 0.12), rms=-33, lowpass=4000),
        "title_unlock": lambda: unlock(m, "title_unlock", 1.0, 1.0, -32.5),
        "card_unlock": lambda: unlock(m, "card_unlock", 0.84, 1.3, -31),
        "legendary_unlock": lambda: unlock(m, "legendary_unlock", 0.6, 1.8, -28.6),
        # the next of the line steps in: the drum calls, his foot comes down on stone
        "line_next": lambda: m("line_next").add(frame(118, 0.45, 0.7), 0).add(drum(85, 46, 0.5, 0.2, 7), -8)
            .sample("rpg", "footstep05.ogg", 3, 0.24, 0.75).add(drum(110, 62, 0.25, 0.3, 12), -9, 0.24).done(-9, (0.5, 0.15), rms=-31, lowpass=4000),
        # someone was found: two strokes, and a bell that carries
        "match_found": lambda: m("match_found").add(frame(145), -6).add(frame(145, 0.5), -3, 0.15)
            .sample("impact", "impactBell_heavy_003.ogg", 0, 0.15, 0.85).add(gong(220, 1.0, decay=3.6), -4, 0.15)
            .done(-9, (0.7, 0.18), rms=-29.5, lowpass=5500),
    }


def build(src, dst):
    rows = set()
    print("| sound | seconds | peak dBFS at play | loudest 50 ms at play | bright Hz | over 300 Hz, dB under the whole |\n|---|---|---|---|---|---|")
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        for name, make in recipes(lambda n: U.Mix(src, tmp, rows, n)).items():
            U.P.write(make(), tmp, dst / f"ui_{name}_0.ogg")
            x = U.P.read(dst / f"ui_{name}_0.ogg", tmp)  # as it will be heard, after the Ogg
            peak, rms = U.loud(x)
            s = np.abs(np.fft.rfft(x)) ** 2
            f = np.fft.rfftfreq(len(x), 1 / SR)
            print(f"| {name} | {len(x) / SR:.2f} | {peak + U.UI_DB:.1f} | {rms + U.UI_DB:.1f} | {(s * f).sum() / s.sum():.0f} | {10 * np.log10(s[f > 300].sum() / s.sum()):.1f} |")
    md = U.P.ROOT / "art/sfx/ui/SOURCES.md"
    md.write_text(md.read_text(encoding="utf-8").split(HEAD)[0] + HEAD + "\nThe files (own/ui_<name>_0.ogg) are not in git: tools/art/sfx/own_sounds.sh brings them into an export. Made by tools/art/sfx/make_rank_sfx.py, in the same way. Those not in the table "
        "(rating_count, duel_offer, duel_stake) use no sample.\n\n| sound | pack | file | licence |\n|---|---|---|---|\n" + "\n".join(sorted(rows)) + "\n",
        encoding="utf-8", newline="\n")


if __name__ == "__main__":
    build(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/scratch/sfx_src"),
        pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "D:/RelicBrawl-work/redesigns/sounds/free/game"))

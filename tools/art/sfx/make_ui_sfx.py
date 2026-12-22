"""make_ui_sfx.py: the menu and match-flow sounds, art/sfx/ui/<name>.ogg (the owner: "I like the count down but it needs
dynamic sound to everything"). Ancient feel: drums, bronze, stone. Each sound layers samples from the same CC0 packs
pick_sfx.py uses (Kenney Impact Sounds, Interface Sounds, RPG Audio; artisticdude's RPG Sound Pack) with tones made
here in numpy (a drum: a sine that falls in pitch over a noise slap; a gong: inharmonic partials; a crowd: band-passed
noise swells; a room tail: decaying noise convolved in). No new downloads. view/sfx.gd plays them (Sfx.ui) and varies
pitch and level per play. Also prints each sound's loudness next to the fight's hit sounds, at their in-game gain.

  python -B tools/art/sfx/make_ui_sfx.py [packs dir, default D:/RelicBrawl-work/scratch/sfx_src]
"""
import pathlib
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import pick_sfx as P  # noqa: E402  the packs, reader and writer the fight sounds use

SR = P.SR
import re  # noqa: E402
UI_DB = float(re.search(r"const UI_DB := (-?[\d.]+)", (P.ROOT / "view/sfx.gd").read_text(encoding="utf-8")).group(1))
RNG = np.random.default_rng(7)  # fixed: the same files every run


def t(sec):
    return np.arange(int(SR * sec)) / SR


def drum(f0, f1, dur, slap=0.25, decay=6.0):
    """A skin drum: a sine falling from f0 to f1 Hz, plus a short noise slap for the stick."""
    tt = t(dur)
    f = f1 + (f0 - f1) * np.exp(-tt * 30)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * decay)
    n = RNG.standard_normal(len(tt)) * np.exp(-tt * 60) * slap
    return x + signal.lfilter(*signal.butter(2, [200, 3000], "band", fs=SR), n)


def gong(f, dur, partials=(1.0, 1.52, 2.23, 2.76, 3.41, 4.18), decay=2.5):
    """Bronze: inharmonic partials, the higher ones dying sooner, a slow beat between two near-equal ones."""
    tt = t(dur)
    x = sum(np.sin(2 * np.pi * f * p * tt + k) * np.exp(-tt * decay * (0.6 + 0.5 * p)) / (1 + k)
            for k, p in enumerate(partials))
    x = x + 0.4 * np.sin(2 * np.pi * f * 1.007 * tt) * np.exp(-tt * decay * 0.7)
    return x * (1 - np.exp(-tt * 400))


def crowd(dur, rise=0.25):
    """An arena swell: band-passed noise with a ragged level (many voices), rising then falling."""
    tt = t(dur)
    n = signal.lfilter(*signal.butter(2, [300, 2200], "band", fs=SR), RNG.standard_normal(len(tt)))
    rag = 1 + 0.35 * signal.lfilter(*signal.butter(1, 9, fs=SR), RNG.standard_normal(len(tt))) * 8
    env = np.minimum(tt / rise, 1) * np.exp(-np.maximum(tt - rise, 0) * 2.2)
    return n * np.clip(rag, 0.2, 2) * env


def room(x, sec=0.9, wet=0.25):
    """A stone hall's tail: x convolved with decaying, darkened noise."""
    ir = RNG.standard_normal(int(SR * sec)) * np.exp(-t(sec) * 6 / sec)
    ir = signal.lfilter(*signal.butter(1, 2500, fs=SR), ir)
    y = signal.fftconvolve(x, ir)[:len(x) + len(ir)]
    y = y / (np.abs(y).max() + 1e-9) * np.abs(x).max()
    return np.pad(x, (0, len(y) - len(x))) * (1 - wet) + y * wet


def lyre(f, dur=0.9, bright=0.5, decay=0.996):
    """A gut-strung lyre or kithara pluck (Karplus-Strong): a noise burst in a delay line, averaged each pass, through
    a small wooden body (two soft resonances). bright 0-1: how hard the plectrum."""
    n, out = int(SR * dur), np.zeros(int(SR * dur))
    p = int(round(SR / f))
    buf = signal.lfilter(*signal.butter(1, 800 + 6000 * bright, fs=SR), RNG.uniform(-1, 1, p))
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = decay * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    body = sum(signal.lfilter(*signal.butter(2, [c * 0.8, c * 1.25], "band", fs=SR), out) * g for c, g in ((260, 0.6), (900, 0.35)))
    return out + body


def aulos(notes, bpm_gap=0.16, vib=5.5, drone=None):
    """The aulos, a double-reed pipe: a narrow pulse (a reed closing) with a breathy edge through two formants, a
    little vibrato, each note tongued; the second pipe can hold a drone. notes: [(Hz, seconds)]."""
    parts = []
    for f, d in notes:
        tt = t(d)
        ph = np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * vib * tt))) / SR
        pulse = (np.mod(ph, 1) < 0.18).astype(float) - 0.18
        env = np.minimum(tt / 0.025, 1) * np.minimum(1, (d - tt) / 0.04)
        parts.append((pulse + 0.08 * RNG.standard_normal(len(tt))) * env)
    x = np.concatenate(parts)
    if drone:
        tt = t(len(x) / SR)
        dr = (np.mod(drone * tt, 1) < 0.2).astype(float) - 0.2
        x = x + 0.45 * dr * np.minimum(tt / 0.05, 1)
    y = sum(signal.lfilter(*signal.butter(2, [c * 0.75, c * 1.3], "band", fs=SR), x) * g for c, g in ((1100, 1.0), (2600, 0.5)))
    return signal.lfilter(*signal.butter(2, 4500, fs=SR), y + 0.15 * x)


def horn(notes, scoop=0.94):
    """A cornu or buccina (a long bronze horn with no valves, so it plays its harmonics): a sawtooth whose brightness
    follows the breath (a low-pass that opens as the note swells), a lip scoop up into each note, one brass formant."""
    parts = []
    for f, d in notes:
        tt = t(d)
        fr = f * (1 - (1 - scoop) * np.exp(-tt * 40))
        saw = 2 * np.mod(np.cumsum(fr) / SR, 1) - 1
        env = np.minimum(tt / 0.06, 1) ** 1.5 * np.exp(-np.maximum(tt - d * 0.6, 0) * 6)
        # brightness with the breath: blend a dark and a bright copy by the envelope
        dark = signal.lfilter(*signal.butter(2, 500, fs=SR), saw)
        bright = signal.lfilter(*signal.butter(2, 2200, fs=SR), saw)
        parts.append((dark * (1 - env) + bright * env) * env)
    x = np.concatenate(parts)
    return x + 0.6 * signal.lfilter(*signal.butter(2, [700, 1400], "band", fs=SR), x)


def frame_drum(f0, dur=0.45, slap=0.5):
    """The tympanon, a wide frame drum struck by hand: a short pitch drop, more skin and palm than a deep drum."""
    tt = t(dur)
    f = f0 * (1 + 0.3 * np.exp(-tt * 50))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 9) + 0.35 * np.sin(2 * np.pi * np.cumsum(f * 1.59) / SR) * np.exp(-tt * 16)
    n = signal.lfilter(*signal.butter(2, [300, 2500], "band", fs=SR), RNG.standard_normal(len(tt))) * np.exp(-tt * 35) * slap
    return x + n


def cymbal(f=2100, dur=0.6):
    """Kymbala, small bronze finger cymbals: a few high inharmonic partials, kept under 5 kHz so nothing pierces."""
    tt = t(dur)
    x = sum(np.sin(2 * np.pi * f * p * tt + p) * np.exp(-tt * (5 + 3 * p)) / p for p in (1.0, 1.47, 1.83, 2.21))
    return signal.lfilter(*signal.butter(2, 4800, fs=SR), x * (1 - np.exp(-tt * 3000)))


class Mix:
    def __init__(self, src, tmp, rows, name):
        self.src, self.tmp, self.rows, self.name, self.parts = src, tmp, rows, name, []

    def sample(self, pack, file, db=0.0, at=0.0, pitch=1.0):
        path = P.find(self.src, pack, file)
        x = P.read(path, self.tmp)
        x = x[np.argmax(np.abs(x) > 0.02 * np.abs(x).max()):]  # no lead-in silence: the sound starts on the press
        if pitch != 1.0:
            x = signal.resample(x, int(len(x) / pitch))
        self.rows.add(f"| ui/{self.name} | {P.PACK_NAME[pack]} | {file} | CC0 1.0 |")
        return self.add(x / (np.abs(x).max() + 1e-9), db, at)

    def add(self, x, db=0.0, at=0.0):
        self.parts.append(np.concatenate([np.zeros(int(SR * at)), x / (np.abs(x).max() + 1e-9) * 10 ** (db / 20)]))
        return self

    def done(self, peak, tail=None, rms=None, lowpass=None):
        """peak: dBFS of the file; or rms: the loudest 50 ms RMS it must have at play (UI_DB on top), peak kept <= -1.
        lowpass: Hz, for a bright sample that should sit with the rest of the set."""
        n = max(len(p) for p in self.parts)
        x = sum(np.pad(p, (0, n - len(p))) for p in self.parts)
        x = signal.lfilter(*signal.butter(2, 40, "high", fs=SR), x)  # the lyre synth leaves a DC bias: a thump, lost headroom
        if lowpass:
            x = signal.lfilter(*signal.butter(2, lowpass, fs=SR), x)
        if tail:
            x = room(x, *tail)
        end = len(x) - np.argmax(np.abs(x[::-1]) > 10 ** (-55 / 20))
        x = x[:end]
        x = x / np.abs(x).max() * 10 ** (peak / 20)
        if rms is not None:  # the same loudness as the sound it replaces, whatever its shape
            x = x * 10 ** ((rms - UI_DB - loud(x)[1]) / 20)
            assert np.abs(x).max() < 10 ** (-1 / 20), self.name
        f = min(2000, len(x))
        x[-f:] *= np.linspace(1, 0, f)
        assert 0.03 < len(x) / SR < 3.0 and np.isfinite(x).all(), self.name
        return x


# name: (peak dBFS, recipe). Peaks are set so each sits under the hits at play (see the loudness table this prints).
def recipes(m):
    return {
        # the countdown: a frame drum (tympanon) each, higher and heavier toward GO, with small cymbals (kymbala) on top
        "count_3": lambda: m("count_3").add(frame_drum(150), 0).add(cymbal(2100, 0.5), -11).done(-10, (0.5, 0.15), rms=-29),
        "count_2": lambda: m("count_2").add(frame_drum(170), 0).add(cymbal(2350, 0.5), -10).done(-10, (0.5, 0.15), rms=-28),
        "count_1": lambda: m("count_1").add(frame_drum(195), 0).add(drum(95, 55, 0.6, 0.1), -7).add(cymbal(2640, 0.6), -9)
            .done(-8, (0.6, 0.18), rms=-27),
        # GO: a cornu call (a fifth up its harmonics) over drums, a gong and the arena rising under it
        "count_go": lambda: m("count_go").add(horn([(220, 0.16), (330, 0.75)]), 0).add(frame_drum(120, 0.8, 0.6), -2)
            .add(drum(110, 48, 1.0, 0.3, 4), -5).add(gong(110, 1.6), -9).add(cymbal(2100, 0.9), -13)
            .add(crowd(1.6, 0.2), -16).done(-6, (1.0, 0.2), rms=-25),
        # GAME: a drum flam into a rising cornu call and a low gong, with a long hall tail
        "game": lambda: m("game").add(drum(110, 45, 0.4, 0.4), -4).add(drum(100, 42, 1.4, 0.5, 3), -2, 0.09)
            .add(horn([(165, 0.16), (247, 0.16), (330, 1.0)]), 0, 0.09).add(gong(73, 2.2, decay=1.6), -6, 0.09)
            .sample("impact", "impactBell_heavy_001.ogg", -10, 0.09, 0.6).done(-5, (1.4, 0.3), rms=-26),
        # menus: a lyre pluck to move, two plucked lyre strings (a fifth) to confirm, a lower wooden knock to go back
        "menu_move": lambda: m("menu_move").add(lyre(587, 0.45, 0.35, 0.993), 0).done(-14, rms=-38),
        "menu_confirm": lambda: m("menu_confirm").add(lyre(330, 0.8, 0.5), 0).add(lyre(494, 0.75, 0.5), -2, 0.05)
            .done(-12, (0.3, 0.1), rms=-32),
        "menu_back": lambda: m("menu_back").sample("impact", "impactWood_light_002.ogg", 0, 0, 0.8).add(drum(180, 120, 0.2, 0.2, 16), -4).done(-12),
        # the fighter select's chips: lift a bronze token, set it on stone, a dull bump where it cannot go, and ready
        "chip_lift": lambda: m("chip_lift").sample("rpg", "handleCoins.ogg", 0, 0, 1.1).done(-9, lowpass=9000),
        "chip_drop": lambda: m("chip_drop").sample("impact", "impactPlate_light_004.ogg", -2, 0, 1.0)
            .sample("impact", "impactMining_001.ogg", 0, 0, 1.4).done(-11),
        "chip_blocked": lambda: m("chip_blocked").sample("impact", "impactWood_light_001.ogg", 0, 0, 0.6)
            .sample("impact", "impactWood_light_003.ogg", -3, 0.07, 0.55).done(-13),
        "ready": lambda: m("ready").add(drum(150, 80, 0.45), 0).add(drum(200, 110, 0.6), 0, 0.14)
            .add(gong(220, 1.2, decay=3), -9, 0.14).sample("rpg", "drawKnife2.ogg", -9, 0.1).done(-9, (0.7, 0.2)),
        # the versus splash: a stone slab slammed down with a deep drum, an aulos flourish over it
        "versus_slam": lambda: m("versus_slam").add(drum(90, 38, 1.0, 0.5, 4), 0).sample("impact", "impactMining_003.ogg", -4, 0, 0.55)
            .add(np.concatenate([np.zeros(int(SR * 0.05)), aulos([(330, 0.08), (392, 0.08), (440, 0.55)], drone=220)]), -2)
            .done(-7, (1.0, 0.25), rms=-24.2),
        # pause: a soft bronze tone falling in, rising out
        "pause_in": lambda: m("pause_in").add(gong(196, 0.6, decay=6), 0).add(drum(140, 70, 0.3, 0.1), -4).done(-15),
        "pause_out": lambda: m("pause_out").add(gong(262, 0.5, decay=7), 0).sample("impact", "impactPlate_light_002.ogg", -8, 0, 1.2).done(-15),
        # a lost stock: a small bronze pop; the KO glint: a high bronze shimmer
        "stock_pop": lambda: m("stock_pop").sample("impact", "impactPlate_light_000.ogg", 0, 0, 1.3).add(drum(500, 260, 0.1, 0.4, 30), -4).done(-12),
        "ko_glint": lambda: m("ko_glint").add(gong(1320, 0.7, (1.0, 2.41, 3.9), 5), 0)
            .sample("oga_rpg", "metal-ringing.wav", -6, 0, 1.6).done(-16),
        # the results: a short roll on the drum, then an aulos phrase over its drone and a gong
        "results_reveal": lambda: m("results_reveal").add(np.concatenate([drum(160 + 6 * k, 90, 0.07, 0.3, 30) * (0.35 + 0.05 * k) for k in range(8)]), -2)
            .add(drum(130, 55, 1.0, 0.4, 4), -2, 0.56).add(aulos([(294, 0.14), (330, 0.14), (392, 0.14), (330, 0.7)], drone=165), 0, 0.56)
            .add(gong(147, 1.6, decay=2), -8, 0.56).done(-8, (1.0, 0.22), rms=-28.6),
    }


def loud(x):
    """Peak and the loudest 50 ms RMS, dBFS: a short sound's punch (integrated LUFS needs 400 ms and under-reads blips)."""
    w = int(SR * 0.05)
    r = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "valid").max()) if len(x) > w else np.sqrt(np.mean(x ** 2))
    return 20 * np.log10(np.abs(x).max() + 1e-12), 20 * np.log10(r + 1e-12)


def report(made, tmp):
    """Each sound's level as heard: file level plus its play gain (fight -12 dB, UI Sfx.UI_DB)."""
    ui_db = UI_DB
    print("| sound | peak dBFS | loudest 50 ms RMS dBFS (at play) |\n|---|---|---|")
    take = lambda s, k, db: P.read(P.ROOT / f"art/sfx/{s}_{k}.wav", tmp) * 10 ** ((db - 12) / 20)
    def stack(*xs):
        n = max(len(x) for x in xs)
        return sum(np.pad(x, (0, n - len(x))) for x in xs)
    # the stacks view/effects.gd _hit and the "ko" event play, at their offsets, takes 0-2
    for name, mk in (("light sword hit (whiff_light -1, mat_steel -4.5)", lambda k: stack(take("whiff_light", k, -1), take("mat_steel", k, -4.5))),
                     ("strong hit (+ thump 0)", lambda k: stack(take("whiff_heavy", k, -8), take("mat_steel", k, -4), take("thump", k, 0))),
                     ("KO (ko + thump)", lambda k: stack(take("ko", k, 0), take("thump", k, 0)))):
        rows = [loud(mk(k)) for k in range(3)]
        print(f"| fight {name}, mean of 3 | {np.mean([r[0] for r in rows]):.1f} | {np.mean([r[1] for r in rows]):.1f} |")
    for name, x in made.items():
        p, r = loud(x)
        print(f"| ui/{name} | {p + ui_db:.1f} | {r + ui_db:.1f} |")


def build(src):
    dst = P.ROOT / "art/sfx/ui"
    dst.mkdir(parents=True, exist_ok=True)
    rows, made = set(), {}
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        for name, make in recipes(lambda n: Mix(src, tmp, rows, n)).items():
            made[name] = make()
            P.write(made[name], tmp, dst / f"{name}.ogg")
        (dst / "SOURCES.md").write_text(
            "# UI and match-flow sound sources\n\nMade by tools/art/sfx/make_ui_sfx.py: tones synthesised in numpy "
            "(drums, gongs, crowd, room tail; no source) layered with these CC0 samples "
            "(https://creativecommons.org/publicdomain/zero/1.0/), the same packs as art/sfx/SOURCES.md.\n\n"
            "| sound | pack | file | licence |\n|---|---|---|---|\n" + "\n".join(sorted(rows)) + "\n", encoding="utf-8")
        report(made, tmp)


if __name__ == "__main__":
    build(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/scratch/sfx_src"))

"""make_ko_sfx.py: the KO, made to hit hard (the owner: "The KO sounds need to be exiting and make the game more intense";
"Think about the smash chime"). These are layers on top of the existing ko and thump, which stay as they are. view/sfx.gd
KO_HYPE turns them off. art/sfx/<slot>_<k>.wav:
  ko_hit         on the finishing blow (the sim's finish hold): a deep thump, a sword clang and a sub boom, then the
                 rising whoosh of the launch after the 20-frame hold
  ko_boom[_last|_game]   a recorded explosion (the owner: "B but make it more of an explosion sound too"): a low thump on the
                 KO's own frame, a crackling blast, falling stone; lower, longer and heavier for a last stock, a game end
  ko_crowd[_last|_game]  a Colosseum roar swelling on the KO, two takes each, cut from Gregor Quendel's recorded crowd (CC BY
                 4.0: keep his line in CREDITS.md); bigger on a last stock, biggest on the game-winning KO
  ko_horn[_game] the last-stock stinger: war drums and a cornu call; the game end's is longer, with a gong
  ko_chime[_game] our own KO signature: a struck bronze hand bell ringing out over the blast, a moment after it. The blast
                 and the crowd are thinned around its notes. The game end's is a fourth higher and struck twice
  crowd_gasp     the crowd catching its breath when someone survives at the edge (view/feedback.gd): 0.9 s cut from the
                 two ko_crowd takes already in art/sfx, no new recording. `make_ko_sfx.py gasp` makes these two alone
Otherwise synthesis (numpy), the CC0 packs pick_sfx.py uses and recorded CC0 blade clashes (art/sfx/SOURCES_ko.md).
Prints the KO stacks. The recordings are read from DL.

  python -B tools/art/sfx/make_ko_sfx.py [packs dir, default D:/RelicBrawl-work/scratch/sfx_src]
"""
import pathlib
import sys
import tempfile

import numpy as np
from scipy import signal

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import pick_sfx as P  # noqa: E402
from make_ui_sfx import drum, gong, horn, loud, room, t  # noqa: E402
from make_metal_sfx import blade, sample  # noqa: E402

SR = P.SR
RNG = np.random.default_rng(23)
BELL = 1046.5  # C6, the KO bell's prime
GAME_BELL = BELL * 1.335  # a fourth up, for the game end
DL = pathlib.Path("D:/RelicBrawl-work/downloads/sfx")
QUENDEL = "oga_crowd_quendel/Gregor Quendel - Free Crowd Cheering Sounds - MP3/Gregor Quendel - Crowd Cheering Sounds - "
CLASH = "oga_weapon_impacts/Norse Sword Katana Blade on Blade.wav"


def norm(x):
    return x / (np.abs(x).max() + 1e-12)


def at(x, sec):
    return np.concatenate([np.zeros(int(SR * sec)), x])


def mixdown(parts):
    """parts: [(signal, dB)], each normalised first."""
    n = max(len(p) for p, _ in parts)
    return sum(np.pad(norm(p) * 10 ** (db / 20), (0, n - len(p))) for p, db in parts)


def sweep_noise(dur, f0, f1, q=0.7):
    """A whoosh: noise through a band-pass whose centre glides from f0 to f1 (a state-variable filter, sample by sample)."""
    n = int(SR * dur)
    x = RNG.standard_normal(n)
    fc = f0 * (f1 / f0) ** (np.arange(n) / n)
    out, lo, bp = np.zeros(n), 0.0, 0.0
    for i in range(n):
        f = 2 * np.sin(np.pi * fc[i] / SR)
        hi = x[i] - lo - q * bp
        bp += f * hi
        lo += f * bp
        out[i] = bp
    return out


def sub(f0, f1, dur, decay=4.0):
    tt = t(dur)
    f = f1 + (f0 - f1) * np.exp(-tt * 12)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * decay) * (1 - np.exp(-tt * 300))


def recorded(tmp, rows, slot, file, start, dur, credit):
    x = P.read(DL / file, tmp)[int(SR * start):int(SR * (start + dur))]
    rows.add(f"| {slot} | {credit} | {file.split('/')[-1]} from {start} s, {dur} s | {'CC BY 4.0' if 'Quendel' in credit else 'CC0 1.0'} |")
    return x


def roar(tmp, rows, slot, file, start, dur):
    """The recorded crowd, cut just as it peaks: a quick swell in, held, then a long fall."""
    x = recorded(tmp, rows, slot, QUENDEL + file, start, dur, "Free Crowd Cheering Sounds, Gregor Quendel")
    tt = np.arange(len(x)) / SR
    return x * np.minimum(tt / 0.3, 1) ** 1.5 * np.clip((dur - tt) / (dur * 0.6), 0, 1) ** 1.5


BANGS = "25 CC0 bang / firework SFX, rubberduck"
SEA = "Battle at sea, Thimras"
BOOM = "Muffled Distant Explosion, NenadSimic"


def slower(x, pitch):
    """Lower and longer, like a tape slowed down."""
    return signal.resample(x, int(len(x) / pitch))


def carve(x, f):
    """Opens a window for the bell: less of x around its prime and third, and its octave."""
    for lo, hi, g in ((0.9, 1.6, 0.8), (1.85, 2.2, 0.6)):
        x = x - g * signal.sosfiltfilt(signal.butter(2, [f * lo, f * hi], "band", fs=SR, output="sos"), x)
    return x


def blast(tmp, rows, slot, bangs, pitch, tail, f):
    """The explosion, all recorded: a low boom on the frame itself, then the crackling body (a firework or cannon bang a
    moment later, its top gone by the time the bell rings), then stone coming down, dark, under the bell. f: the bell."""
    low = lambda x, hz: signal.sosfilt(signal.butter(4, hz, fs=SR, output="sos"), x)
    thump = low(slower(recorded(tmp, rows, slot, "oga_muffled_explosion/muffled_distant_explosion.wav", 0, 0.7, BOOM), pitch), 150)
    thump *= np.linspace(1, 0, len(thump)) ** 2
    parts = [(thump, -5)]  # under the body, which is what a small speaker can play
    for i, bang in enumerate(bangs):
        x = slower(recorded(tmp, rows, slot, f"oga_bangs/{bang}.ogg", 0, 1.1, BANGS), pitch)
        open_ = np.clip(1 - (t(len(x) / SR)[:len(x)] - 0.10) / 0.10, 0, 1)
        x = x + 2 * signal.sosfilt(signal.butter(2, 1500, "high", fs=SR, output="sos"), x)  # more crackle
        x = low(x, 6000) * open_ + low(x, 600) * (1 - open_)
        parts.append((at(x, 0.03 + 0.09 * i), 0 - 3 * i))
    rubble = low(slower(recorded(tmp, rows, slot, "oga_battle_at_sea/cannon_hit_wall_no_splash.ogg", 0.25, 1.35, SEA), pitch), 900)
    rubble *= np.minimum(np.arange(len(rubble)) / (0.1 * SR), 1) * np.linspace(1, 0, len(rubble))
    parts.append((at(rubble, 0.22), -7))
    body = np.tanh(2.0 * norm(mixdown(parts)))  # packed, as a blast on tape is: louder without a higher peak
    return carve(room(body, tail, 0.15), f)


def bell(f=1046.5, double=False):
    """Our KO ring (the owner picked it, "B"): a struck bronze hand bell, hum, prime, tierce, quint and nominal, each a
    near-pair beating slowly. It rings 0.14 s after the hit, once the blast's crack is past. double: struck twice."""
    tt = t(1.4)
    x = np.zeros(len(tt))
    for p, g, d in ((0.5, 0.35, 1.6), (1.0, 1.0, 2.4), (1.19, 0.55, 3.0), (1.5, 0.35, 3.6), (2.0, 0.6, 4.2), (2.66, 0.2, 7.0)):
        x += g * (np.sin(2 * np.pi * f * p * tt) + 0.7 * np.sin(2 * np.pi * f * p * 1.0023 * tt + 1.0)) * np.exp(-tt * d)
    click = signal.lfilter(*signal.butter(2, [2500, 6000], "band", fs=SR), RNG.standard_normal(len(tt))) * np.exp(-tt * 400)
    x = norm(x) * (1 - np.exp(-tt * 3000)) + 0.3 * norm(click)
    x = signal.lfilter(*signal.butter(2, 9000, fs=SR), x)  # bright, but nothing painful up top
    if double:
        x = norm(x) + 0.85 * norm(np.pad(x, (int(SR * 0.11), 0))[: len(x)])
    return at(room(norm(x), 0.9, 0.18), 0.14)


def recipes(src, tmp, rows):
    s = lambda slot, *a, **k: sample(src, tmp, rows, slot, *a, **k)
    def ko_hit(k):
        clash = recorded(tmp, rows, "ko_hit", CLASH, (0.24, 2.85)[k], 0.6, "Medieval sound effects - Weapon impacts, Ben Jaszczak and Brian Nelson")
        clash = signal.lfilter(*signal.butter(2, 5500, fs=SR), clash) * np.linspace(1, 0, len(clash)) ** 2
        clang = mixdown([(blade(520 + 60 * k, 0.6, 5), -2), (clash, 0), (s("ko_hit", "impact", f"impactMetal_heavy_00{k}.ogg", 0.85), -3)])
        hit = mixdown([(drum(70, 38, 0.9, 0.6, 4), 0), (sub(70, 34, 1.0, 3.5), -2), (clang, -4),
                       (s("ko_hit", "impact", f"impactPunch_heavy_00{k}.ogg", 0.8), -2)])
        whoosh = at(sweep_noise(0.7, 250, 2800) * np.sin(np.pi * t(0.7) / 0.7) ** 1.5 * np.linspace(0.5, 1, int(SR * 0.7)), 20 / 60)
        return mixdown([(hit, 0), (whoosh, -8)])
    boom = lambda slot, f, *a: lambda: blast(tmp, rows, slot, *a, f)
    def stinger(game):
        hits = [0, 0.16, 0.32] + ([0.48, 0.56] if game else [])
        drums = mixdown([(at(drum(95, 50, 0.6, 0.5, 5), d), 0) for d in hits])
        call = horn([(110, 0.25), (165, 0.25), (220, 1.1)] if game else [(110, 0.2), (165, 0.7)])
        parts = [(drums, 0), (at(call, 0.2), -2)] + ([(at(gong(73, 2.4, decay=1.4), 0.48), -6)] if game else [])
        return room(mixdown(parts), 1.2 if game else 0.9, 0.25)
    cut = lambda slot, f, *a: lambda: carve(roar(tmp, rows, slot, *a), f)
    return {  # slot: (target loudest-50 ms RMS at play, with the dB effects.gd plays it at; [takes])
        "ko_hit": (-14.0, [lambda k=k: ko_hit(k) for k in range(2)]),
        "ko_boom": (-17.5, [boom("ko_boom", BELL, ["bang_06"], 1.0, 0.6), boom("ko_boom", BELL, ["bang_09"], 1.0, 0.6)]),
        "ko_boom_last": (-19.0, [boom("ko_boom_last", BELL, ["cannon_02"], 0.8, 0.9), boom("ko_boom_last", BELL, ["bang_07"], 0.8, 0.9)]),
        "ko_boom_game": (-12.5, [boom("ko_boom_game", GAME_BELL, ["cannon_02", "bang_06"], 0.62, 1.3), boom("ko_boom_game", GAME_BELL, ["bang_09", "bang_01"], 0.62, 1.3)]),
        "ko_crowd": (-25.0, [cut("ko_crowd", BELL, "05 - Soft cheering - I.mp3", 8.3, 2.4),
            cut("ko_crowd", BELL, "06 - Soft cheering - II.mp3", 7.3, 2.4)]),
        "ko_crowd_last": (-22.5, [cut("ko_crowd_last", BELL, "02 - Strong cheering and soft rhythmic cheering.mp3", 4.2, 3.4),
            cut("ko_crowd_last", BELL, "07 - Soft cheering and chatter.mp3", 20.0, 3.4)]),
        "ko_crowd_game": (-19.5, [cut("ko_crowd_game", GAME_BELL, "03 - Strong cheering - I.mp3", 6.2, 5.0),
            cut("ko_crowd_game", GAME_BELL, "01 - Strong cheering and strong rhythmic cheering.mp3", 5.3, 5.0)]),
        "ko_horn": (-21.0, [lambda: stinger(False)]),
        "ko_horn_game": (-21.0, [lambda: stinger(True)]),
        "ko_chime": (-21.0, [bell]),
        "ko_chime_game": (-22.5, [lambda: bell(GAME_BELL, True)]),
    }


# the dB each layer plays at over GAIN_DB (view/sfx.gd KO_DB): the files keep headroom, the voice lifts them
DB = {"ko_hit": 8.0, "ko_boom": 8.0, "ko_boom_last": 8.0, "ko_boom_game": 8.0, "ko_crowd": 4.0, "ko_crowd_last": 4.0,
      "ko_crowd_game": 4.0, "ko_horn": 4.0, "ko_horn_game": 4.0, "ko_chime": 4.0, "ko_chime_game": 4.0}


GASP_ROW = "| crowd_gasp | Free Crowd Cheering Sounds, Gregor Quendel | art/sfx/ko_crowd_%d.wav from 0.2 s, 0.9 s | CC BY 4.0 |"


def gasp(tmp, rows):
    """crowd_gasp_0 and _1: 0.9 s of each ko_crowd take from 0.2 s (its swell is up by then), 80 ms in, 300 ms out;
    the loudest 50 ms at -10 dBFS in the file, never over -1 dBFS (played at -14 dB under the fight's -12)."""
    dst = P.ROOT / "art/sfx"
    for k in range(2):
        x = P.read(dst / f"ko_crowd_{k}.wav", tmp)[int(SR * 0.2):int(SR * 1.1)]
        tt = np.arange(len(x)) / SR
        x = x * np.minimum(tt / 0.08, 1) * np.clip((0.9 - tt) / 0.3, 0, 1)
        x = x * 10 ** ((-10.0 - loud(x)[1]) / 20)
        x = x * min(1.0, 10 ** (-1.5 / 20) / np.abs(x).max())
        P.write(x, tmp, dst / f"crowd_gasp_{k}.wav")
        rows.add(GASP_ROW % k)
        print(f"crowd_gasp_{k}: {len(x) / SR:.2f} s, peak {loud(x)[0]:.1f} dBFS, loudest 50 ms {loud(x)[1]:.1f} dBFS")


def fit(x, rms):
    """Scaled so its loudest 50 ms is rms dBFS in the file (the caller takes off the play gain); never over -1 dBFS."""
    x = x * 10 ** ((rms - loud(x)[1]) / 20)
    end = len(x) - np.argmax(np.abs(x[::-1]) > 10 ** (-60 / 20))
    x = x[:end]
    x[-2000:] *= np.linspace(1, 0, 2000)
    assert np.abs(x).max() < 10 ** (-1 / 20), ("clips", loud(x))
    return x


def tier_game(extra):
    return "ko_boom_game" in extra


def report(tmp):
    take = lambda s, k=0: P.read(P.ROOT / f"art/sfx/{s}_{k}.wav", tmp) * 10 ** ((DB.get(s, 0.0) - 12) / 20)
    def stack(*xs):
        n = max(len(x) for x in xs)
        return sum(np.pad(x, (0, n - len(x))) for x in xs)
    def body(x):  # how long it sounds (above -40 dBFS) and its mean level over that time
        on = np.abs(x) > 10 ** (-40 / 20)
        n = len(x) - np.argmax(on[::-1])
        return n / SR, 10 * np.log10(np.mean(x[:n] ** 2) + 1e-12)
    print("| KO stack (take 0, at play) | peak dBFS | loudest 50 ms RMS | mean RMS while it sounds | lasts | worst case peak (every layer +1.5 dB, in phase) |\n|---|---|---|---|---|---|")
    old = stack(take("ko"), take("thump"))
    print(f"| today: ko + thump | {loud(old)[0]:.1f} | {loud(old)[1]:.1f} | {body(old)[1]:.1f} | {body(old)[0]:.1f} s | |")
    for name, extra in (("normal KO", ["ko_boom", "ko_crowd", "ko_chime"]), ("last-stock KO", ["ko_boom_last", "ko_crowd_last", "ko_horn", "ko_chime"]),
                        ("game-winning KO", ["ko_boom_game", "ko_crowd_game", "ko_horn_game", "ko_chime_game"])):
        xs = [take("ko"), take("thump")] + [take(e) for e in extra]
        x = stack(*xs)
        worst = 20 * np.log10(np.abs(x).max() * 10 ** (1.5 / 20) + 1e-12)
        print(f"| {name}: ko + thump + {' + '.join(extra)} | {loud(x)[0]:.1f} | {loud(x)[1]:.1f} | {body(x)[1]:.1f} | {body(x)[0]:.1f} s | {worst:.1f} |")
        f = GAME_BELL if tier_game(extra) else BELL
        band = lambda y: 10 * np.log10(np.mean(signal.sosfilt(signal.butter(2, [f * 0.95, f * 1.25], "band", fs=SR, output="sos"), y)[int(0.2 * SR):int(0.7 * SR)] ** 2))
        rest = stack(*[y for y, e in zip(xs[2:], extra) if "chime" not in e], *xs[:2])
        print(f"|   its bell over everything else, in the bell's band, 0.2 to 0.7 s: {band(xs[-1]) - band(rest):+.1f} dB; two of these KOs on one frame, "
              f"before the limiter: peak {worst + 6:.1f} | | | | | |")
    h = take("ko_hit")
    print(f"| finishing blow: ko_hit (impact, then the whoosh) | {loud(h)[0]:.1f} | {loud(h)[1]:.1f} | {body(h)[1]:.1f} | {body(h)[0]:.1f} s | |")
    for c in ("ko_crowd", "ko_crowd_last", "ko_crowd_game", "ko_chime", "ko_chime_game"):
        p, r = loud(take(c))
        print(f"| layer {c} | {p:.1f} | {r:.1f} | {body(take(c))[1]:.1f} | {body(take(c))[0]:.1f} s | |")


def build(src):
    dst = P.ROOT / "art/sfx"
    rows = set()
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        rec = recipes(src, tmp, rows)
        for slot, (rms, takes) in rec.items():
            for k, make in enumerate(takes):
                P.write(fit(make(), rms + 12 - DB.get(slot, 0.0)), tmp, dst / f"{slot}_{k}.wav")
        gasp(tmp, rows)
        (dst / "SOURCES_ko.md").write_text(
            "# KO layer sources (ko_hit, ko_boom*, ko_crowd*, ko_horn*, ko_chime*)\n\nMade by tools/art/sfx/make_ko_sfx.py: "
            "drums, sub booms, whooshes, a cornu, gongs and the bronze bell, all synthesised "
            "in numpy (no source), layered with the samples below: the CC0 packs of SOURCES.md, CC0 blade clashes "
            "(https://opengameart.org/node/146863), the CC0 explosion (https://opengameart.org/content/25-cc0-bang-firework-sfx, "
            "https://opengameart.org/content/muffled-distant-explosion, https://opengameart.org/content/battle-at-sea), and the crowd (https://opengameart.org/content/free-crowd-cheering-sounds, "
            "CC BY 4.0, https://creativecommons.org/licenses/by/4.0/: cut, faded, levelled and mixed to mono; credited in CREDITS.md).\n\n"
            "| slot | source | file | licence |\n|---|---|---|---|\n" + "\n".join(sorted(rows)) + "\n", encoding="utf-8")
        report(tmp)


if __name__ == "__main__" and sys.argv[1:] == ["gasp"]:  # the gasp alone: nothing else is rebuilt, no pack is read
    with tempfile.TemporaryDirectory() as d:
        new = set()
        gasp(pathlib.Path(d), new)
        notes = P.ROOT / "art/sfx/SOURCES_ko.md"
        text = notes.read_text("utf-8")
        notes.write_text(text + "".join(r + "\n" for r in sorted(new) if r not in text), encoding="utf-8", newline="\n")
elif __name__ == "__main__":
    build(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/scratch/sfx_src"))

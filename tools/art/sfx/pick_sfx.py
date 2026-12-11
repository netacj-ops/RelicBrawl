"""pick_sfx.py: the game's sounds from Kenney's CC0 packs (Impact Sounds, RPG Audio, Interface Sounds; the owner: "Do all
3" / "yes do it"). Each slot layers one to three recorded sounds (gain, delay, pitch), trims the tail, peak-normalises to
its slot's level and writes art/sfx/<slot>.ogg, plus art/sfx/SOURCES.md listing every file used and its licence.

  python -B tools/art/sfx/pick_sfx.py [packs dir, default D:/RelicBrawl-work/scratch/sfx_src]
"""
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
SR = 44100
PACKS = {"impact": "impact-sounds", "rpg": "rpg-audio", "ui": "interface-sounds"}
PACK_NAME = {"impact": "Kenney Impact Sounds", "rpg": "Kenney RPG Audio", "ui": "Kenney Interface Sounds"}

# slot: (peak dBFS, [(pack, file, gain dB, delay ms, pitch)]); pitch < 1 is lower and longer
RECIPE = {
    "whiff": (-9, [("rpg", "knifeSlice.ogg", 0, 0, 1.15)]),
    "hit_light": (-6, [("impact", "impactPunch_medium_000.ogg", 0, 0, 1.1), ("rpg", "knifeSlice2.ogg", -10, 0, 1.2)]),
    "hit_medium": (-4, [("impact", "impactPunch_heavy_001.ogg", 0, 0, 1.0), ("rpg", "chop.ogg", -8, 5, 1.0)]),
    "hit_heavy": (-2, [("impact", "impactPunch_heavy_003.ogg", 0, 0, 0.85), ("impact", "impactMetal_heavy_000.ogg", -9, 10, 0.9)]),
    "shield_block": (-6, [("impact", "impactWood_heavy_000.ogg", 0, 0, 0.9), ("impact", "impactPlate_light_001.ogg", -10, 0, 1.0)]),
    "parry": (-4, [("impact", "impactMetal_light_002.ogg", 0, 0, 1.0), ("impact", "impactBell_heavy_001.ogg", -12, 0, 1.3)]),
    "shield_break": (-3, [("impact", "impactGlass_heavy_000.ogg", 0, 0, 0.8), ("impact", "impactPlate_heavy_000.ogg", -4, 0, 0.9)]),
    "ko": (-1, [("impact", "impactPunch_heavy_004.ogg", 0, 0, 0.7), ("impact", "impactSoft_heavy_000.ogg", -2, 0, 0.55),
                ("impact", "impactMetal_heavy_004.ogg", -10, 20, 0.75)]),
    "jump": (-14, [("rpg", "cloth2.ogg", 0, 0, 1.1)]),
    "land": (-12, [("impact", "footstep_concrete_002.ogg", 0, 0, 0.9)]),
    "grab": (-10, [("rpg", "handleSmallLeather.ogg", 0, 0, 1.0)]),
    "throw": (-8, [("rpg", "cloth4.ogg", 0, 0, 1.0), ("impact", "impactSoft_medium_002.ogg", -4, 60, 1.0)]),
    "footstool": (-8, [("impact", "impactSoft_heavy_001.ogg", 0, 0, 1.1)]),
    "menu_click": (-12, [("ui", "click_002.ogg", 0, 0, 1.0)]),
    "menu_back": (-12, [("ui", "back_002.ogg", 0, 0, 1.0)]),
}


def find(src, pack, name):
    hits = list((src / PACKS[pack]).rglob(name))
    assert len(hits) == 1, (pack, name, hits)
    return hits[0]


def read(path, tmp):
    w = tmp / (path.stem + ".wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), str(w)], check=True)
    sr, x = wavfile.read(w)
    return x.astype(float) / 32768


def build(src):
    dst = ROOT / "art/sfx"
    dst.mkdir(parents=True, exist_ok=True)
    rows = []
    with tempfile.TemporaryDirectory() as t:
        tmp = pathlib.Path(t)
        for slot, (peak, layers) in RECIPE.items():
            parts = []
            for pack, name, gain, delay, pitch in layers:
                path = find(src, pack, name)
                x = read(path, tmp)
                if pitch != 1.0:   # resample: lower pitch plays longer, like a tape slowed down
                    x = signal.resample(x, int(len(x) / pitch))
                x = np.concatenate([np.zeros(int(SR * delay / 1000)), x * 10 ** (gain / 20)])
                parts.append(x)
                rows.append(f"| {slot} | {PACK_NAME[pack]} | {path.relative_to(src / PACKS[pack]).as_posix()} | CC0 1.0 |")
            n = max(len(p) for p in parts)
            x = sum(np.pad(p, (0, n - len(p))) for p in parts)
            lead = np.argmax(np.abs(x) > 10 ** (-50 / 20))            # trim silence before and after
            tail = len(x) - np.argmax(np.abs(x[::-1]) > 10 ** (-50 / 20))
            x = x[lead:tail]
            x = x / np.abs(x).max() * 10 ** (peak / 20)
            x[-min(300, len(x)):] *= np.linspace(1, 0, min(300, len(x)))
            assert 0.005 < len(x) / SR < 2.5 and np.isfinite(x).all(), slot
            w = tmp / f"_{slot}.wav"
            wavfile.write(w, SR, (x * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(w), "-c:a", "libvorbis", "-q:a", "5",
                            str(dst / f"{slot}.ogg")], check=True)
            print(slot, f"{len(x) / SR:.2f}s", f"{peak} dB")
    (dst / "SOURCES.md").write_text(
        "# Sound sources\n\nEvery sound in art/sfx is mixed by tools/art/sfx/pick_sfx.py from Kenney's audio packs "
        "(https://kenney.nl/assets: Impact Sounds, RPG Audio, Interface Sounds). Each pack's License.txt reads "
        "\"Creative Commons Zero, CC0\" (https://creativecommons.org/publicdomain/zero/1.0/): free to use, no credit "
        "required. Credit, given anyway: Kenney (www.kenney.nl).\n\n| slot | pack | file | licence |\n|---|---|---|---|\n"
        + "\n".join(rows) + "\n", encoding="utf-8")


if __name__ == "__main__":
    build(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/scratch/sfx_src"))

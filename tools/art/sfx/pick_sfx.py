"""pick_sfx.py: the game's sounds from Kenney's CC0 packs (Impact Sounds, RPG Audio, Interface Sounds; the owner: "Do all
3" / "yes do it"). Each slot layers one to three recorded sounds (gain, delay, pitch), trims the tail, peak-normalises to
its slot's level and writes art/sfx/<slot>.wav, plus art/sfx/SOURCES.md listing every file used and its licence.

  python -B tools/art/sfx/pick_sfx.py [packs dir, default D:/RelicBrawl-work/scratch/sfx_src]
"""
import json
import pathlib
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
SR = 44100
PACKS = {"impact": "impact-sounds", "rpg": "rpg-audio", "ui": "interface-sounds",
         "oga_hits": "../sfx_src2/hits", "oga_swish": "../sfx_src2/swishes", "oga_rpg": "../sfx_src2/rpg"}
PACK_NAME = {"impact": "Kenney Impact Sounds (kenney.nl)", "rpg": "Kenney RPG Audio (kenney.nl)",
             "ui": "Kenney Interface Sounds (kenney.nl)",
             "oga_hits": "37 hits/punches, Independent.nu (opengameart.org/content/37-hitspunches)",
             "oga_swish": "Swishes Sound Pack (opengameart.org/content/swishes-sound-pack)",
             "oga_rpg": "RPG Sound Pack, artisticdude (opengameart.org/content/rpg-sound-pack)"}

# slot: (peak dBFS, [variant, ...]); a variant is [(pack, file, gain dB, delay ms, pitch)]; pitch < 1 is lower and longer.
# Every fight slot has 3-5 variants: view/sfx.gd picks one per play from the sim frame and the fighter (the owner:
# "find much better sounds and make then dynamicly added"). Weights and materials: whiff_heavy is the Ronin's katana,
# whiff_light the Gladiator's gladius; mat_steel and mat_bronze ring quietly over a hit by who struck it.
def V(*layers):
    return list(layers)


HITS = lambda names, pitch: [V(("oga_hits", f"hit{n:02d}.mp3.flac", 0, 0, pitch)) for n in names]
RECIPE = {
    "hit_light": (-7, HITS([16, 23, 13, 6, 10], 1.05)),
    "thump": (-3, [V(("impact", f"impactSoft_heavy_00{n}.ogg", 0, 0, 0.6)) for n in range(4)]),
    "mat_steel": (-6, [V(("impact", f"impactMetal_light_00{n}.ogg", 0, 0, 1.0)) for n in range(5)]),
    "mat_bronze": (-6, [V(("impact", f"impactPlate_light_00{n}.ogg", 0, 0, 0.9)) for n in range(5)]),
    "mat_wood": (-7, [V(("impact", f"impactWood_medium_00{n}.ogg", 0, 0, 1.1)) for n in range(5)]),  # the Shaolin's staff
    "wood_crack": (-6, [V(("impact", f"impactPlank_medium_00{n}.ogg", 0, 0, 0.95), ("impact", f"impactWood_heavy_00{n}.ogg", -4, 0, 1.15))
                        for n in range(4)]),  # his strong blows, and his staff against a blade
    "whiff_light": (-9, [V(("oga_swish", f"swish-{n}.wav", 0, 0, 1.05)) for n in (12, 10, 13, 11)]),
    "whiff_heavy": (-7, [V(("oga_swish", f"swish-{n}.wav", 0, 0, 0.82)) for n in (2, 3, 8, 7)]),
    "clank": (-3, [V(("impact", f"impactMetal_medium_00{n}.ogg", 0, 0, 1.0), ("oga_rpg", f"sword-unsheathe{u}.wav", -8, 0, 1.3))
                   for n, u in ((0, ""), (1, 2), (2, 3), (3, 4))]),
    "parry": (-3, [V(("oga_rpg", "metal-ringing.wav", 0, 0, p), ("impact", f"impactMetal_light_00{n}.ogg", -3, 0, 1.2))
                   for n, p in ((0, 1.0), (2, 1.08), (4, 0.94))]),
    "shield_block": (-6, [V(("impact", f"impactWood_heavy_00{n}.ogg", 0, 0, 0.85)) for n in range(4)]),
    "shield_break": (-3, [V(("impact", f"impactPlate_heavy_00{n}.ogg", 0, 0, 0.9), ("impact", f"impactGlass_heavy_00{n}.ogg", -8, 0, 0.8))
                          for n in range(3)]),
    "ko": (-1, [V(("impact", f"impactMetal_heavy_00{a}.ogg", 0, 0, 0.75), ("impact", f"impactSoft_heavy_00{b}.ogg", -4, 0, 0.55))
                  for a, b in ((4, 0), (2, 1), (0, 2))]),
    "body_fall": (-6, [V(("impact", f"impactSoft_heavy_00{n}.ogg", 0, 0, 0.85), ("oga_rpg", "cloth-heavy.wav", -8, 0, 1.0))
                       for n in (1, 3, 4)]),
    "jump": (-15, [V(("rpg", f"cloth{n}.ogg", 0, 0, 1.1)) for n in (1, 2, 3, 4)]),
    "land": (-12, [V(("impact", f"impactSoft_medium_00{n}.ogg", 0, 0, 0.9)) for n in range(5)]),
    "grab": (-10, [V(("oga_rpg", "chainmail1.wav", 0, 0, 1.0)), V(("oga_rpg", "chainmail2.wav", 0, 0, 1.0)),
                   V(("oga_rpg", "armor-light.wav", 0, 0, 1.0)), V(("rpg", "handleSmallLeather.ogg", 0, 0, 1.0))]),
    "throw": (-7, [V(("impact", f"impactSoft_medium_00{n}.ogg", 0, 0, 1.0)) for n in (4, 0, 1)]),
    "footstool": (-8, [V(("impact", f"impactSoft_medium_00{n}.ogg", 0, 0, 1.1)) for n in range(4)]),
}
UI = {"menu_click": (-12, V(("ui", "click_002.ogg", 0, 0, 1.0))), "menu_back": (-12, V(("ui", "back_002.ogg", 0, 0, 1.0)))}


def find(src, pack, name):
    hits = [h for h in (src / PACKS[pack]).rglob(name) if "__MACOSX" not in h.parts]
    assert len(hits) == 1, (pack, name, hits)
    return hits[0]


def read(path, tmp):
    w = tmp / (path.stem + ".wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), str(w)], check=True)
    sr, x = wavfile.read(w)
    return x.astype(float) / 32768


def mixdown(src, layers, peak, tmp, slot, rows):
    parts = []
    for pack, name, gain, delay, pitch in layers:
        path = find(src, pack, name)
        x = read(path, tmp)
        if pitch != 1.0:   # resample: lower pitch plays longer, like a tape slowed down
            x = signal.resample(x, int(len(x) / pitch))
        parts.append(np.concatenate([np.zeros(int(SR * delay / 1000)), x * 10 ** (gain / 20)]))
        rows.add(f"| {slot} | {PACK_NAME[pack]} | {path.relative_to((src / PACKS[pack]).resolve() if False else src / PACKS[pack]).as_posix()} | CC0 1.0 |")
    n = max(len(p) for p in parts)
    x = sum(np.pad(p, (0, n - len(p))) for p in parts)
    lead = np.argmax(np.abs(x) > 10 ** (-50 / 20))            # trim silence before and after
    tail = len(x) - np.argmax(np.abs(x[::-1]) > 10 ** (-50 / 20))
    x = x[lead:tail]
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    x[-min(300, len(x)):] *= np.linspace(1, 0, min(300, len(x)))
    assert 0.005 < len(x) / SR < 2.5 and np.isfinite(x).all(), slot
    return x


def write(x, tmp, dst):
    w = tmp / (dst.stem + ".wav")
    wavfile.write(w, SR, (x * 32767).astype(np.int16))
    if dst.suffix == ".wav":  # the fight sounds: Ogg starts too late in the browser
        shutil.copy(w, dst)
        return
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(w), "-c:a", "libvorbis", "-q:a", "5", str(dst)], check=True)


def build(src):
    dst = ROOT / "art/sfx"
    dst.mkdir(parents=True, exist_ok=True)
    rows = set()
    with tempfile.TemporaryDirectory() as t:
        tmp = pathlib.Path(t)
        for slot, (peak, variants) in RECIPE.items():
            assert 3 <= len(variants) <= 5, slot
            for k, layers in enumerate(variants):
                write(mixdown(src, layers, peak, tmp, slot, rows), tmp, dst / f"{slot}_{k}.wav")
            print(slot, len(variants))
        for slot, (peak, layers) in UI.items():
            write(mixdown(src, layers, peak, tmp, slot, rows), tmp, dst / f"{slot}.ogg")
    (dst / "sfx.json").write_text(json.dumps({"_note": "Fight sound slots and their variant counts: art/sfx/<slot>_<k>.wav, "
                                              "played by view/sfx.gd. Made by tools/art/sfx/pick_sfx.py.",
                                              "slots": {s: len(v) for s, (p, v) in RECIPE.items()}}, indent=1) + "\n",
                                  encoding="utf-8")
    (dst / "SOURCES.md").write_text(
        "# Sound sources\n\nEvery sound in art/sfx is mixed by tools/art/sfx/pick_sfx.py from CC0 packs "
        "(https://creativecommons.org/publicdomain/zero/1.0/: free to use, no credit required): Kenney's Impact Sounds, "
        "RPG Audio and Interface Sounds (each License.txt reads \"Creative Commons Zero, CC0\"), and three OpenGameArt "
        "packs whose pages list CC0: 37 hits/punches, Swishes Sound Pack, RPG Sound Pack. Credit, given anyway: Kenney "
        "(www.kenney.nl), Independent.nu, artisticdude and the Swishes pack's author on OpenGameArt.\n\n"
        "| slot | pack | file | licence |\n|---|---|---|---|\n" + "\n".join(sorted(rows)) + "\n", encoding="utf-8")


if __name__ == "__main__":
    build(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/scratch/sfx_src"))

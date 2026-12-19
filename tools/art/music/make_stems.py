"""Makes the adaptive-music stems, art/music/<piece>/<stem>.ogg, small enough for the web download, and checks them.

The pieces and stems are the ones art/music/adaptive.json names (view/music.gd plays them). The composer kept only lossy
stems (D:/RelicBrawl-work/music/compose/<piece>/stems/<stem>.ogg), but his adaptive.py renders the same music every time,
so it is run again in a temporary copy and the stems are taken from it before any encoding: never from a lossy file.
They are stored at 24 kHz (under -54 dB of any stem lies above 12 kHz), resampled as a circle so the loop seam stays
whole, in stereo (the reverb is wide: mono would lose up to 3 dB), at the Vorbis quality in QUALITY.
Checked: the render is the approved music, every stem of a piece is the same sample length (they start together and stay
aligned), its loop seam has no click (the step from its last sample to its first is no bigger than its usual steps), its
level is the original's, and all of them fit in MAX_BYTES.
Needs ffmpeg, numpy, scipy, soundfile and pyloudnorm, and about 10 minutes. python tools/art/music/make_stems.py [compose dir]
"""
import json
import runpy
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SRC = Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/music/compose")
OUT = Path(__file__).resolve().parents[3] / "art" / "music"
RATE = 24000
# Vorbis quality: the bytes go where the coding noise is nearest to being heard, the bare piano first
QUALITY = {"drone": 1, "piano": 4, "cello_lament": 3.5, "cello_ostinato": 2.5, "tension": 1}
MAX_BYTES = 5_000_000
SEAM = 4.0  # a seam's sample step may be at most this many times the stem's 99.9th-percentile step


def db(a: np.ndarray) -> float:
    return 10 * np.log10(np.mean(a ** 2))


def render(piece: str, tmp: Path) -> tuple[dict[str, np.ndarray], int]:
    """The piece's stems as the composer's script mixes them, before its own encoding, and their rate."""
    shutil.copy(SRC / "adaptive.py", tmp)  # it writes beside itself, and his folder is read-only to us
    sys.argv = ["adaptive.py", piece]
    made = runpy.run_path(str(tmp / "adaptive.py"), run_name="__main__")
    return made["stems"], made["SR"]


def main() -> None:
    pieces = json.loads((OUT / "adaptive.json").read_text())["pieces"]
    bad = []
    total = 0
    for piece, info in pieces.items():
        if info["dir"] == "":  # the swamp song, art/music/theme.ogg, is made by make_loops.py
            continue
        lengths = set()
        with tempfile.TemporaryDirectory() as td:
            stems, rate = render(piece, Path(td))
            for stem in info["stems"]:
                approved = sf.read(SRC / piece / "stems" / f"{stem}.ogg")[0]
                if approved.shape != stems[stem].shape or db(stems[stem] - approved) - db(approved) > -25:
                    sys.exit(f"{piece}/{stem}: the render is not the approved stem")
                small = signal.resample(stems[stem], round(len(approved) * RATE / rate))  # by FFT, so circular
                wav = Path(td) / "stem.wav"
                sf.write(wav, small, RATE, subtype="PCM_24")
                out = OUT / info["dir"] / f"{stem}.ogg"
                out.parent.mkdir(parents=True, exist_ok=True)
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis",
                                "-q:a", str(QUALITY[stem]), "-fflags", "+bitexact", str(out)], check=True)
                a = sf.read(out)[0]
                lengths.add(len(a))
                total += out.stat().st_size
                step = np.abs(np.diff(a, axis=0)).max(axis=1)
                usual = float(np.percentile(step, 99.9))
                seam = float(np.abs(a[0] - a[-1]).max())
                level = db(a) - db(approved)
                ok = seam <= SEAM * max(usual, 1e-4)
                print(f"{piece}/{stem}: {len(a)} samples, {out.stat().st_size // 1000} KB, level {level:+.2f} dB, "
                      f"seam step {seam:.4f} vs usual {usual:.4f}{'' if ok else '  CLICK'}")
                if not ok:
                    bad.append(f"{piece}/{stem}: a click at the seam")
                if abs(level) > 0.5:
                    bad.append(f"{piece}/{stem}: level off by {level:+.2f} dB")
        if len(lengths) != 1:
            bad.append(f"{piece}: stems of different lengths {sorted(lengths)}")
    print(f"all stems: {total} bytes")
    if total > MAX_BYTES:
        bad.append(f"the stems are over {MAX_BYTES} bytes")
    if bad:
        sys.exit("\n".join(bad))


if __name__ == "__main__":
    main()

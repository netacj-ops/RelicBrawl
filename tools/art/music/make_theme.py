"""Makes the main theme, art/music/main_theme/full.ogg: "Bloodline", the piece the owner picked (2026-12-22), as he heard it.

It is the title mix of D:/RelicBrawl-work/music/theme/final/blood (all four stems at 0 dB), in one file. Only lossy files
were kept there, but its scripts render the same music every time, so it is rendered again and encoded once.
Checked: the render is the approved mix, its length is the piece's, its loop seam has no click, its level is unchanged.
Needs ffmpeg, numpy, scipy, soundfile and pyloudnorm, about 10 minutes.
bash D:/RelicBrawl-work/music/render_queue.sh python tools/art/music/make_theme.py [quality]
"""
raise SystemExit("this is the theme as it was until 23 Dec 2026; the one with the war drums comes from D:/RelicBrawl-work/music/theme/final/blood_drums2/round2.py and final.py")
import runpy
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf

SRC = Path("D:/RelicBrawl-work/music/theme/final/blood")
OUT = Path(__file__).resolve().parents[3] / "art" / "music" / "main_theme" / "full.ogg"
QUALITY = sys.argv[1] if len(sys.argv) > 1 else "5"
sys.path[:0] = [str(SRC), "D:/RelicBrawl-work/music/maps/kit"]
import kit  # noqa: E402
import play  # noqa: E402


def db(a: np.ndarray) -> float:
    return 10 * np.log10(np.mean(a ** 2))


def main() -> None:
    made = {}
    kit.render = play.render
    kit.encode = lambda x, dst, *_: made.setdefault(Path(dst).name, x)  # the mix before any encoding
    score = runpy.run_path(str(SRC / "score.py"))["SCORE"]
    with tempfile.TemporaryDirectory() as td:
        kit.build(score, td)
        full = made["blood_full.ogg"]
        approved = sum(sf.read(SRC / f"{stem}.ogg")[0] for stem in score["stems"])
        if approved.shape != full.shape or db(full - approved) - db(approved) > -25:
            sys.exit("the render is not the approved mix")
        wav = Path(td) / "full.wav"
        sf.write(wav, full, kit.SR, subtype="PCM_24")
        OUT.parent.mkdir(exist_ok=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", QUALITY,
                        "-fflags", "+bitexact", str(OUT)], check=True)
    a = sf.read(OUT)[0]
    usual = float(np.percentile(np.abs(np.diff(a, axis=0)).max(axis=1), 99.9))
    seam = float(np.abs(a[0] - a[-1]).max())
    print(f"{len(a)} samples, {OUT.stat().st_size} bytes, level {db(a) - db(approved):+.2f} dB, coding noise "
          f"{db(a - full) - db(full):.1f} dB, render against approved {db(full - approved) - db(approved):.1f} dB, "
          f"seam step {seam:.5f}, usual {usual:.5f}")
    if a.shape != full.shape or seam > usual or abs(db(a) - db(approved)) > 0.1:
        sys.exit("wrong length, a click at the seam or a changed level")


if __name__ == "__main__":
    main()

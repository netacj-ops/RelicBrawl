"""Makes the game's music loop (art/music/theme.ogg) from the owner's track (D:/RelicBrawl-work/music/stage_swamp.mp3).

The owner (2026-12-18): "Just make the swamp song the main title and have it keep playing." The song has its own
intro and fade-out ending: the trailing silence after the fade is cut (to GAP seconds), and the fade-out is mixed over
the intro's first seconds at the file's end, so the loop never goes quiet. The first pass plays the song as it is;
each later pass starts at the printed loop offset (art/music/theme.ogg.import loop_offset), under the last fade. Ogg Vorbis, because Godot loops it gaplessly (an MP3's encoder padding leaves a gap).
Needs ffmpeg and numpy. python tools/art/music/make_loops.py [source dir]
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SRC = Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/music")
OUT = Path(__file__).resolve().parents[3] / "art" / "music"
TRACKS = {"stage_swamp": "theme"}  # source -> art/music name
RATE = 44100
SILENT = 0.001  # RMS of a 0.1 s window counted as silence
GAP = 0.3  # s of quiet kept between the fade-out and the restart
FADE = 43.5  # s, where the song's own fade-out starts (Fable review, 2026-12-18)
QUALITY = "4"  # libvorbis -q:a, about 128 kbit/s


def decode(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2)


def make(src: str, name: str) -> None:
    a = decode(SRC / f"{src}.mp3")
    w = RATE // 10
    rms = np.sqrt(np.add.reduceat((a * a).mean(axis=1), np.arange(0, len(a), w)) / w)
    end = min(len(a), (int(np.nonzero(rms >= SILENT)[0][-1]) + 1) * w + int(GAP * RATE))
    loop = a[:end]
    fade = int(FADE * RATE)
    tail = loop[fade:]
    loop = np.concatenate([loop[:fade], tail + loop[:len(tail)]])  # the fade rings out over the restart
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", QUALITY, str(out)], input=np.clip(loop, -1, 1).tobytes(), check=True)
    print(f"{name}: {len(loop) / RATE:.2f} s of {len(a) / RATE:.2f} s, loop_offset={len(tail) / RATE:.4f}, "
          f"{out.stat().st_size / 1e6:.2f} MB")


if __name__ == "__main__":
    for source, track in TRACKS.items():
        make(source, track)

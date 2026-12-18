"""Makes the music loops (art/music/*.ogg) from the owner's tracks (D:/RelicBrawl-work/music/*.mp3).

Each track is a 90 s generation that stops dead at the end, so played as it is its loop jumps from a loud tail to
the head. This folds the last XFADE seconds over a stretch of the head, at the offset whose beat pattern best matches
the tail's, with an equal-power crossfade, and starts the file just after that stretch: the end runs on into the start
sample for sample. Then Ogg Vorbis (Godot loops it gaplessly; an MP3's encoder padding leaves a gap at the seam).
Needs ffmpeg and numpy. python tools/art/music/make_loops.py [source dir]
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SRC = Path(sys.argv[1] if len(sys.argv) > 1 else "D:/RelicBrawl-work/music")
OUT = Path(__file__).resolve().parents[3] / "art" / "music"
TRACKS = ["title_theme", "match_battle", "match_last_stock"]
RATE = 44100
XFADE = 2.0  # s
HEAD = (0.5, 8.0)  # s: where in the head the tail may land
HOP = 256
QUALITY = "4"  # libvorbis -q:a, about 128 kbit/s, the source's own rate


def decode(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2)


def onsets(a: np.ndarray) -> np.ndarray:
    m = a.mean(axis=1)
    env = np.sqrt(np.add.reduceat(m * m, np.arange(0, len(m), HOP)) / HOP)
    return np.maximum(np.diff(env, prepend=env[0]), 0.0)


def make(name: str) -> None:
    a = decode(SRC / f"{name}.mp3")
    n, x = len(a), int(XFADE * RATE)
    tail = onsets(a[n - x:])
    best, best_h = -2.0, 0
    for h in range(int(HEAD[0] * RATE), int(HEAD[1] * RATE), HOP):
        head = onsets(a[h:h + x])
        k = min(len(head), len(tail))
        c = np.corrcoef(head[:k], tail[:k])[0, 1]
        if c > best:
            best, best_h = c, h
    h = best_h
    t = np.linspace(0.0, np.pi / 2, x, dtype=np.float32)[:, None]
    seam = a[n - x:] * np.cos(t) + a[h:h + x] * np.sin(t)
    loop = np.concatenate([a[h + x:n - x], seam])
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", QUALITY, str(out)], input=np.clip(loop, -1, 1).tobytes(), check=True)
    print(f"{name}: head at {h / RATE:.2f} s (match {best:.2f}), loop {len(loop) / RATE:.2f} s, "
          f"{out.stat().st_size / 1e6:.2f} MB")


if __name__ == "__main__":
    for track in TRACKS:
        make(track)

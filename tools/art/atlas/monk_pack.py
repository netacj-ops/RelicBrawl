"""Packs the Shaolin from his drawing folder: python -B tools/art/atlas/monk_pack.py [snapshot|points|pack ...]   (no word: all three)

  snapshot  copies cut/ and moves.txt out of the drawing folder (the drawers keep working there) into the recipe's folder
  points    tools/art/fx/monk_points.json: both caps of his staff in each cut drawing, px of its canvas, from points.txt
  pack      tools/art/atlas/pack.py with monk.json; a move that is not drawn yet is shown by its "stand_in"

Then: python -B tools/art/fx/monk_trails.py, and the "stand_in" list of monk.json names what moves.txt may lack.
"""
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RECIPE = ROOT / "tools/art/atlas/monk.json"
DRAWN = Path("D:/RelicBrawl-work/redesigns/shaolin")
R = json.loads(RECIPE.read_text(encoding="utf-8"))


def snapshot() -> None:
    cut = Path(R["cut"])
    shutil.rmtree(cut, ignore_errors=True)
    cut.mkdir(parents=True)
    for p in sorted((DRAWN / "cut").glob("*.png")):
        shutil.copy2(p, cut)
    shutil.copy2(DRAWN / "moves.txt", R["moves"])
    print(f"snapshot: {len(list(cut.iterdir()))} drawings")


def points() -> None:
    """fin.py puts each drawn man on his canvas; the caps go the same way."""
    here = os.getcwd()
    os.chdir(DRAWN)  # fin.py reads by relative paths; nothing is written there
    sys.path.insert(0, str(DRAWN))
    import fin
    rows = json.loads((DRAWN / "scan.json").read_text(encoding="utf-8"))
    caps = {}
    for w in (l.split() for l in (DRAWN / "points.txt").read_text(encoding="utf-8").splitlines()):
        if w[:1] == ["caps"]:
            caps[w[1]] = [float(v) for v in w[2:6]]
    out, lost = {}, []
    for line in Path(R["moves"]).read_text(encoding="utf-8").splitlines():
        if ":" not in line or line.startswith("#"):
            continue
        move, rest = line.split(":", 1)
        for i, token in enumerate(rest.split()[1:], 1):
            mirror, key, size = re.fullmatch(r"(~?)([\w+-]+?(?:/\d)?)[RFCGBPS](?:[+-]\d+)?(?:\^-?\d+)?(?:@([\d.]+))?\*[\d.]+", token).groups()
            if key not in caps:
                lost.append(f"{move}_{i:02d}")
                continue
            im, _, _, _, (x0, f) = fin.man(key, rows, float(size or 1))
            if mirror:
                im = im.transpose(fin.Image.FLIP_LEFT_RIGHT)
            canvas = fin.place(token, rows)[1]
            dx, dy = (a - b for a, b in zip(canvas.getbbox()[:2], im.getbbox()[:2]))
            ends = [[(c[0] - x0) * f, c[1] * f] for c in (caps[key][:2], caps[key][2:])]
            out[f"{move}_{i:02d}"] = {n: [round(dx + (im.width - x if mirror else x)), round(dy + y)] for n, (x, y) in zip(("rear", "front"), ends)}
    os.chdir(here)
    by_hand = R.get("caps_by_hand", {})
    out.update({k: v for k, v in by_hand.items() if k not in out})
    text = ",\n".join(f"{json.dumps(k)}: {json.dumps(v)}" for k, v in out.items())
    (ROOT / "tools/art/fx/monk_points.json").write_text("{\n" + text + "\n}\n", encoding="utf-8")
    print(f"points: {len(out)} drawings; no caps for {len([k for k in lost if k not in by_hand])}: {' '.join(k for k in lost if k not in by_hand)}")


def lengths() -> None:
    """The game's lengths where the drawings' own differ (the last one stands), and the short kick's leg out on its hit, tick 4."""
    path = ROOT / "art/frames/monk/monk.json"
    text = path.read_text(encoding="utf-8")
    for move, end in {"uspecial": 57, "uspecial_air": 57, "short": 40, "stand": 34}.items():
        text, n = re.subn(rf'("{move}": {{.*?"len": )\d+', rf"\g<1>{end}", text)
        assert n == 1, move
    text, n = re.subn(r'("short": {.*?"at": )\[.*?\]', r"\g<1>[0.0, 1.0, 2.0, 4.0]", text)
    assert n == 1
    path.write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    for word in sys.argv[1:] or ["snapshot", "points", "pack"]:
        if word == "pack":
            subprocess.run([sys.executable, "-B", str(ROOT / "tools/art/atlas/pack.py"), str(RECIPE)], check=True)
            lengths()
            subprocess.run([sys.executable, "-B", str(ROOT / "tools/art/fx/monk_aura.py")], check=True)  # where his body is in each drawing
        else:
            {"snapshot": snapshot, "points": points, "lengths": lengths}[word]()

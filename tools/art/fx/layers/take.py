"""Takes the cut strips into the game: python -B tools/art/fx/layers/take.py <folder with fx_layers.json and its PNGs>
Copies each picture to art/fx/layers/ as it is and writes fx.json there: its cells, its anchor and the angles of its rows
(degrees up from the right). When and where each shows is not taken: that is content/fx_layers.json."""
import json, os, shutil, sys

SRC = sys.argv[1].rstrip("/\\") + "/"
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../art/fx/layers")) + "/"
os.makedirs(OUT, exist_ok=True)
fx = {}
for name, m in json.load(open(SRC + "fx_layers.json")).items():
    shutil.copyfile(SRC + m["file"], OUT + name + ".png")
    angles = m.get("rows", [0])
    fx[name] = dict(file=name + ".png", cell=m["cell"], anchor=m["anchor"], frames=m["frames"], rows=len(angles), angles=angles)
with open(OUT + "fx.json", "w", newline="\n") as f:
    json.dump({"_note": "Written by tools/art/fx/layers/take.py. When each shows: content/fx_layers.json.", "fx": fx}, f, indent=1)
    f.write("\n")
print(len(fx), "sheets:", " ".join(fx))

"""The fine layers of Blackbeard's monkey, real pixelfx frames (MIT, art/fx/CREDITS_pixelfx.txt) in the fighters' own pixels, into
art/fx/move/: python -B tools/art/fx/monkey_pfx.py   (needs Node 18+ and pixelfx, as dyn/build_dyn.py)
pet_fur: hairs in the air behind it; pet_claw: its scratches; pet_dust, pet_burst: a small puff at its feet, the view gives the floor's colour."""
import json
import pathlib
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "dyn"))
import build_dyn

OUT = HERE.parents[2] / "art/fx/move"
GREY = ["#8a8a8a", "#a8a8a8", "#c4c4c4", "#dcdcdc", "#f4f4f4"]
SHEETS = {"pet_fur": ("monkey", [{"kind": "fur", "seed": s} for s in (1, 2, 3)], 1), "pet_claw": ("monkey", [{"kind": "claw", "seed": 1}], 9),
          "pet_dust": ("air", [{"r": 5, "seed": s, "palette": GREY} for s in (1, 2)], 9), "pet_burst": ("air", [{"r": 8, "seed": 4, "palette": GREY}], 9)}


def main():
    sheets = {n: dict(rows=[(fx, o) for o in opts], n=len(opts), vars=1, hold=0, alpha=1, use="") for n, (fx, opts, _) in SHEETS.items()}
    lines = [l for l in (OUT / "fx.json").read_text(encoding="utf-8").split("\n") if not l.lstrip().startswith('"pet_')]   # its own, one a line; the rest stays as written
    at = next(k for k, l in enumerate(lines) if l.strip() == '"fx": {') + 1
    with tempfile.TemporaryDirectory() as tmp:
        build_dyn.render(sheets, tmp)
        for name, sh in sheets.items():
            img, e = build_dyn.assemble(sh)
            if SHEETS[name][2] == 1:   # a strip: one drawing a row
                img, e["frames"] = img[:, : e["cell"][0]], 1
            Image.fromarray(img).save(OUT / f"{name}.png", optimize=True)
            e = dict(file=f"{name}.png", anchor=e["anchor"], cell=e["cell"], frames=e["frames"], rows=e["rows"], px=0.886)
            lines.insert(at, f'  "{name}": {json.dumps(e)},')
            print(lines[at])
    (OUT / "fx.json").write_text("\n".join(lines), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()

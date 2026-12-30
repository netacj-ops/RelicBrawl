"""Lays a packed fighter's drawings out again on his sheets, by pack.py's place() and his recipe's `first`, from the
sheets themselves: no cut drawing is needed and no pixel of a drawing changes (checked, drawing by drawing).

  python -B tools/art/atlas/repack.py tools/art/atlas/chief.json

Rewrites art/frames/<fighter>/sheet_N.png and the "sheets" and "rects" of <fighter>.json; Godot imports a new sheet
as it did the old ones when the project is next opened or imported.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack  # noqa: E402


def write(path: Path, man: dict, crlf: bool) -> None:
    """The manifest as pack.py writes it: one animation a line."""
    text = ",\n".join(f'  {json.dumps(k)}: {json.dumps(v)}' for k, v in man["anims"].items())
    head = json.dumps({k: v for k, v in man.items() if k != "anims"}, ensure_ascii=False)[:-1]
    text = f'{head}, "anims": {{\n{text}\n}}}}\n'
    path.write_bytes(text.replace("\n", "\r\n" if crlf else "\n").encode("utf-8"))


def main(recipe: Path, root: Path = pack.ROOT) -> None:
    r = json.loads(recipe.read_text(encoding="utf-8"))
    out = root / "art/frames" / r["fighter"]
    path = out / f"{r['fighter']}.json"
    raw = path.read_bytes()
    man = json.loads(raw.decode("utf-8"))
    old = [np.array(Image.open(out / f).convert("RGBA")) for f in man["sheets"]]
    boxes: dict[tuple, int] = {}  # (sheet, x, y, w, h) of each stored drawing -> its number
    shown = {name: [boxes.setdefault(tuple(int(v) for v in q[:5]), len(boxes)) for q in e["rects"]] for name, e in man["anims"].items()}
    first = r.get("first", [])
    spots, sheets = pack.place([(b[3], b[4]) for b in boxes], pack.ranks(first, shown, len(boxes)), len(first))
    pages = [np.zeros((h, w, 4), np.uint8) for w, h in sheets]
    for (s0, x0, y0, w, h), (s, x, y) in zip(boxes, spots):
        pages[s][y:y + h, x:x + w] = old[s0][y0:y0 + h, x0:x0 + w]
    was = {name: [q[:5] for q in e["rects"]] for name, e in man["anims"].items()}
    for name, e in man["anims"].items():
        e["rects"] = [[*spots[k], *q[3:]] for k, q in zip(shown[name], e["rects"])]
        for q0, q in zip(was[name], e["rects"]):  # each drawing as it was, pixel for pixel
            assert (pages[q[0]][q[2]:q[2] + q[4], q[1]:q[1] + q[3]] == old[int(q0[0])][int(q0[2]):int(q0[2]) + q[4], int(q0[1]):int(q0[1]) + q[3]]).all(), (name, q)
    for f in man["sheets"]:
        (out / f).unlink()
    man["sheets"] = [f"sheet_{s}.png" for s in range(len(pages))]
    for s, page in enumerate(pages):
        Image.fromarray(page).save(out / man["sheets"][s])
    for f in out.glob("sheet_*.png.import"):  # of a sheet that is gone
        if f.name[:-7] not in man["sheets"]:
            f.unlink()
    write(path, man, b"\r\n" in raw)
    mb = [w * h * 4 / 1e6 for w, h in sheets]
    lead = sorted({spots[k][0] for k in shown.get(first[0], [])}) if first else []
    print(f"{r['fighter']}: {len(boxes)} drawings, {len(old)} sheets of {sum(a.shape[0] * a.shape[1] for a in old) * 4 / 1e6:.0f} MB -> "
          f"{len(pages)} of {sum(mb):.0f} MB, the largest {max(mb):.0f} MB; {first[0] if first else 'nothing'} leads on sheet {lead}")
    import light_map  # beside this file: the light's maps of the sheets just written (art/shaders/fighter_light.gdshader)
    light_map.make(str(out))


if __name__ == "__main__":
    main(Path(sys.argv[1]))

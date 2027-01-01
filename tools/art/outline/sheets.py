"""Gives a packed fighter's whole sheets the older fighters' dark edge (edge.py), at the size his manifest says he has now.

  python -B tools/art/outline/sheets.py <fighter> [<fighter> ...]

Run it last, after his sheets are packed and have their blood maps, and again whenever new drawings came in: a drawing that
has its edge is left as it is. Every drawing's box grows 1 px on each side, so all are laid out anew (pack.py's place(),
what leads stays in front). Rewrites sheet_N.png, sheet_N_light.png (light_map.py), sheet_N_blood.png, blood.png and the
"sheets" and "rects" of <fighter>.json. The blood maps are carried over texel for texel, not measured anew.
His pieces after a finishing blow (art/fx/finish) and his drawing against the glass (art/fx/ko_glass) get it too.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path[:0] = [str(Path(__file__).resolve().parent), str(Path(__file__).resolve().parents[1] / "atlas")]
import light_map  # noqa: E402
import pack  # noqa: E402
import repack  # noqa: E402
from edge import INK, edge, has_edge  # noqa: E402

SMALL = light_map.SMALL


def texels(x: int, w: int) -> np.ndarray:
    """The small map's texels whose middle lies in a box from x, w wide (as blood_map.py make())."""
    t = np.arange(x // SMALL, (x + w) // SMALL + 1)
    return t[(t * SMALL + 2 >= x) & (t * SMALL + 2 < x + w)]


def shown_apart(who: str, root: Path) -> None:
    """His pieces after a finishing blow and his drawing against the glass. The pieces keep their boxes (how they fly goes by
    those, view/finisher.gd), so their edge is drawn inward; where they are torn, blood and bone, they have none."""
    own = json.loads((root / "art/fx/finish/finish.json").read_text(encoding="utf-8")).get(who, {})
    if "chunks" in own:
        file = root / "art/fx/finish" / own["file"]
        a = np.array(Image.open(file).convert("RGBA"))
        x, y, w, h = own["chunks"][own["weapon"][0]][:4]
        if not has_edge(Image.fromarray(a[y:y + h, x:x + w])):
            for k, (x, y, w, h, *_) in enumerate(own["chunks"]):
                c = np.pad(a[y:y + h, x:x + w].astype(float), ((1, 1), (1, 1), (0, 0)))
                r, g, b, m = c[..., 0], c[..., 1], c[..., 2], c[..., 3] > 127
                torn = m & ((r > 45) & (g < 0.25 * r) & (b < 0.35 * r) | (r > 170) & (g > 0.8 * r) & (b > 0.55 * r))
                free = m & (k == own["weapon"][0] or ~nd.binary_dilation(torn, np.ones((3, 3)), 2))
                far = nd.distance_transform_edt(m)
                c[free & (far <= 1), :3] = INK
                c[free & (far > 1) & (far <= 1.5), :3] *= 0.75
                a[y:y + h, x:x + w] = c[1:-1, 1:-1].round()
            Image.fromarray(a).save(file, optimize=True)
            print(f"{who}: his pieces")
    file = root / "art/fx/ko_glass" / f"{who}.png"
    if file.exists() and not has_edge(Image.open(file)):
        im = edge(Image.open(file))
        im.crop((1, 1, im.width - 1, im.height - 1)).save(file, optimize=True)
        print(f"{who}: against the glass")


def main(who: str, root: Path = pack.ROOT) -> None:
    shown_apart(who, root)
    out = root / "art/frames" / who
    path = out / f"{who}.json"
    raw = path.read_bytes()
    man = json.loads(raw.decode("utf-8"))
    for name, e in man["anims"].items():
        assert all(len(q) == 7 for q in e["rects"]) and "blades" not in e, f"{name}: places in the drawing would have to move too"
    old = [np.array(Image.open(out / f).convert("RGBA")) for f in man["sheets"]]
    bled = (out / "blood.png").exists()
    blood = [np.array(Image.open(out / f"{Path(f).stem}_blood.png")) for f in man["sheets"]] if bled else []

    boxes: dict[tuple, int] = {}  # (sheet, x, y, w, h) of each stored drawing -> its number
    shown = {name: [boxes.setdefault(tuple(int(v) for v in q[:5]), len(boxes)) for q in e["rects"]] for name, e in man["anims"].items()}
    lit = {k for name, ks in shown.items() if name.startswith("ghost_") for k in ks}  # his dead have a rim of light instead
    arts, grown = [], []
    for s, x, y, w, h in boxes:
        a = old[s][y:y + h, x:x + w]
        im = Image.fromarray(a)
        new = bool((a[..., 3] > 127).any()) and len(arts) not in lit and not has_edge(im)
        arts.append(np.array(edge(im))[1:-1, 1:-1] if new else a)
        grown.append(int(new))
    if not any(grown):
        print(f"{who}: all {len(boxes)} drawings have their edge, nothing written")
        return
    # 3 px to spare, so that each drawing lies on the small maps' texels as before and its blood can be copied
    spots, sheets = pack.place([(a.shape[1] + 3, a.shape[0] + 3) for a in arts], [min(b[0], 2) for b in boxes], 2)
    spots = [(s, x + (b[1] - g - x) % SMALL, y + (b[2] - g - y) % SMALL) for (s, x, y), b, g in zip(spots, boxes, grown)]
    pages = [np.zeros((h, w, 4), np.uint8) for w, h in sheets]
    maps = [np.zeros((-(-h // SMALL), -(-w // SMALL), 4), np.uint8) for w, h in sheets]
    lead = grown[shown["idle"][0]]  # the measure of his blood is his first idle drawing: all places on it move with it
    for (s0, x0, y0, w, h), (s, x, y), a, g in zip(boxes, spots, arts, grown):
        page = pages[s][y:y + a.shape[0], x:x + a.shape[1]]
        assert not page.any(), "two drawings on one place"
        page[:] = a
        if bled:
            ys, xs = texels(y0, h), texels(x0, w)
            cell = blood[s0][np.ix_(ys, xs)]
            cell[..., :2] = np.where(cell[..., 3:] > 0, cell[..., :2].astype(int) + lead, 0).clip(0, 255)
            maps[s][np.ix_(ys + (y + g - y0) // SMALL, xs + (x + g - x0) // SMALL)] = cell
    for name, e in man["anims"].items():
        e["rects"] = [[*spots[k], arts[k].shape[1], arts[k].shape[0], q[5] - grown[k], q[6] - grown[k]] for k, q in zip(shown[name], e["rects"])]

    for f in man["sheets"]:
        for old_file in (out / f, out / f"{Path(f).stem}_blood.png"):
            old_file.unlink(missing_ok=True)
    was = len(man["sheets"])
    man["sheets"] = [f"sheet_{s}.png" for s in range(len(pages))]
    for f, page, m in zip(man["sheets"], pages, maps):
        Image.fromarray(page).save(out / f, optimize=True)
        if bled:
            Image.fromarray(m).save(out / f"{Path(f).stem}_blood.png", optimize=True)
    for f in out.glob("sheet_*.png.import"):  # of a sheet that is gone
        if f.name[:-7].replace("_light", "").replace("_blood", "") not in man["sheets"]:
            f.unlink()
    if bled and lead:
        worn = np.pad(np.array(Image.open(out / "blood.png")), ((1, 1), (1, 1), (0, 0)))
        assert max(worn.shape) <= 256, "the measure must fit a byte"
        Image.fromarray(worn).save(out / "blood.png", optimize=True)
    repack.write(path, man, b"\r\n" in raw)
    light_map.make(str(out))
    print(f"{who}: {sum(grown)} of {len(boxes)} drawings got their edge, {was} -> {len(pages)} sheets, {sum(w * h for w, h in sheets) * 4 / 1e6:.0f} MB in memory")


if __name__ == "__main__":
    for fighter in sys.argv[1:]:
        main(fighter)

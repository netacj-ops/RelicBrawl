"""Gives a packed fighter's whole sheets the older fighters' dark edge (edge.py) and, with --clear, their bold outline and clear
colours (clear.py), at the size his manifest says he has now.

  python -B tools/art/outline/sheets.py [--clear] <fighter> [<fighter> ...]

His colours get lighter with --clear: his "base" in view/main.gd ALTS has to move with them, or his dyes come out too light.
main(new=..., rows=...) puts new drawings on the sheets in the same pass.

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
from clear import clear, is_clear  # noqa: E402
from edge import INK, edge, has_edge  # noqa: E402

SMALL = light_map.SMALL


def texels(x: int, w: int) -> np.ndarray:
    """The small map's texels whose middle lies in a box from x, w wide (as blood_map.py make())."""
    t = np.arange(x // SMALL, (x + w) // SMALL + 1)
    return t[(t * SMALL + 2 >= x) & (t * SMALL + 2 < x + w)]


def shown_apart(who: str, root: Path, bold: bool = False) -> None:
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
        if bold:
            for x, y, w, h, *_ in own["chunks"]:
                was = a[y:y + h, x:x + w].copy()
                r, g, b, m = (was[..., i].astype(float) for i in range(4))
                torn = (m > 127) & ((r > 45) & (g < 0.25 * r) & (b < 0.35 * r) | (r > 170) & (g > 0.8 * r) & (b > 0.55 * r))
                now = np.array(clear(Image.fromarray(was), who))
                by = (now.shape[0] - h) // 2
                now = now[by:by + h, by:by + w]
                now[nd.binary_dilation(torn, np.ones((3, 3)), 2) | (m <= 127)] = was[nd.binary_dilation(torn, np.ones((3, 3)), 2) | (m <= 127)]
                a[y:y + h, x:x + w] = now
            Image.fromarray(a).save(file, optimize=True)
    file = root / "art/fx/ko_glass" / f"{who}.png"
    if file.exists() and not has_edge(Image.open(file)):
        im = edge(Image.open(file))
        im.crop((1, 1, im.width - 1, im.height - 1)).save(file, optimize=True)
        print(f"{who}: against the glass")
    if bold and file.exists():
        clear(Image.open(file), who).save(file, optimize=True)


def exchange(old: np.ndarray, rect: list, im: Image.Image, left: int, top: int, whole: bool) -> tuple[np.ndarray, tuple[int, int]]:
    """A new drawing for an old one: with its edge, its corner a whole number of the small maps' texels from the old one's, and the old
    box kept if it is the measure of his blood (`whole`) or he stands on a foot shadow. Also how far the corner moved, x and y."""
    a = np.array(edge(im))[1:-1, 1:-1]
    left, top, l0, t0 = left - 1, top - 1, rect[5], rect[6]
    foot = top + a.shape[0] > -14  # he stands: the shadow under him is drawn inside his box
    x0, y0, x1, y1 = (min(left, l0), min(top, t0), max(left + a.shape[1], l0 + old.shape[1]), max(top + a.shape[0], t0 + old.shape[0])) if whole else (
        l0 + (min(left, max(l0, -52) if foot else left) - l0) // SMALL * SMALL, t0 + (top - t0) // SMALL * SMALL,
        max(left + a.shape[1], min(l0 + old.shape[1], 52) if foot else left), max(top + a.shape[0], t0 + old.shape[0]))
    assert not whole or (x0, y0, x1, y1) == (l0, t0, l0 + old.shape[1], t0 + old.shape[0]), "the measure of his blood has to keep its box"
    out = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
    out[top - y0:top - y0 + a.shape[0], left - x0:left - x0 + a.shape[1]] = a
    return out, (x0 - l0, y0 - t0)


def main(who: str, root: Path = pack.ROOT, bold: bool = False, new: dict | None = None, rows: dict | None = None) -> None:
    """`new`: {(animation, number): (picture, left, top)} in the place of a drawing, wherever that is shown; the same man, so his
    blood maps stay where he is unchanged. `rows`: {animation: [(tick, picture or (animation, number) of one he has, left, top)]}, whole new rows; their blood maps
    are blank (blood_map.py --only). Left and top from the ground point, without the edge."""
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
    swap = {shown[name][i]: v for (name, i), v in (new or {}).items()}
    shift: dict[int, tuple[int, int]] = {}  # how far a new drawing's corner lies from the old one's, whole texels of the small maps
    arts, grown = [], []
    for k, (s, x, y, w, h) in enumerate(boxes):
        a = old[s][y:y + h, x:x + w]
        if k in swap:
            a, shift[k] = exchange(a, next(q for n, e in man["anims"].items() for j, q in zip(shown[n], e["rects"]) if j == k), *swap[k], k == shown["idle"][0])
        im = Image.fromarray(a)
        bare = bool((a[..., 3] > 127).any()) and k not in lit and not has_edge(im)
        arts.append(np.array(edge(im))[1:-1, 1:-1] if bare else a)
        grown.append(int(bare))
    fresh, was_shown, was_rects = len(boxes), dict(shown), {n: e["rects"] for n, e in man["anims"].items()}
    made: dict[int, int] = {}  # a picture shown more than once is stored once
    for name, row in (rows or {}).items():
        e = man["anims"][name]
        e["at"], e["frames"], e["rects"], shown[name] = [float(t) for t, *_ in row if t != "len"], len([r for r in row if r[0] != "len"]), [], []
        e["len"] = next((r[1] for r in row if r[0] == "len"), e["len"])
        row = [r for r in row if r[0] != "len"]
        for _, im, left, top in row:
            if isinstance(im, tuple):  # (animation, number): a drawing he has, where it lies there
                shown[name].append(was_shown[im[0]][im[1]])
                e["rects"].append(was_rects[im[0]][im[1]])
                continue
            if id(im) in made:
                shown[name].append(made[id(im)])
                e["rects"].append([0, 0, 0, 0, 0, left - 1, top - 1])
                continue
            made[id(im)] = len(arts)
            edged = np.array(edge(im))[1:-1, 1:-1]
            if top - 1 + edged.shape[0] > -14:  # room for the shadow under his feet, which is drawn inside his box
                l, r, b = max(0, left - 1 + 52), max(0, 52 - left + 1 - edged.shape[1]), max(0, 12 - top + 1 - edged.shape[0])
                edged, left = np.pad(edged, ((0, b), (l, r), (0, 0))), left - l
            shown[name].append(len(arts))
            e["rects"].append([0, 0, 0, 0, 0, left - 1, top - 1])
            boxes[(0, 0, 0, edged.shape[1], edged.shape[0], len(arts))] = len(arts)
            arts.append(edged)
            grown.append(0)
    swapped = {k: arts[k] for k in swap}
    first = bold and not is_clear(Image.fromarray(arts[shown["idle"][0]]))
    done = []
    for k, a in enumerate(arts):  # a spear or a caltrop is too thin to tell whether it has the look: those go by his idle
        if bold and k not in lit and (a[..., 3] > 127).any() and not is_clear(Image.fromarray(a)) and (first or nd.distance_transform_edt(a[..., 3] > 127).max() > 7.5):
            arts[k] = np.array(clear(Image.fromarray(a), who))
            assert arts[k].shape == a.shape
            done.append(k)
    if first:
        shown_apart(who, root, True)
    if not any(grown) and not done and not swap and not rows:
        print(f"{who}: all {len(boxes)} drawings have their edge, nothing written")
        return
    # 3 px to spare, so that each drawing lies on the small maps' texels as before and its blood can be copied
    spots, sheets = pack.place([(a.shape[1] + 3, a.shape[0] + 3) for a in arts], [min(b[0], 2) if len(b) == 5 else 2 for b in boxes], 2)
    spots = [(s, x + (b[1] - g - x) % SMALL, y + (b[2] - g - y) % SMALL) for (s, x, y), b, g in zip(spots, boxes, grown)]
    pages = [np.zeros((h, w, 4), np.uint8) for w, h in sheets]
    maps = [np.zeros((-(-h // SMALL), -(-w // SMALL), 4), np.uint8) for w, h in sheets]
    lead = grown[shown["idle"][0]]  # the measure of his blood is his first idle drawing: all places on it move with it
    for k, ((s0, x0, y0, w, h, *_), (s, x, y), a, g) in enumerate(zip(boxes, spots, arts, grown)):
        page = pages[s][y:y + a.shape[0], x:x + a.shape[1]]
        assert not page.any(), "two drawings on one place"
        page[:] = a
        if bled and k < fresh:
            ys, xs = texels(y0, h), texels(x0, w)
            dx, dy = shift.get(k, (0, 0))
            if k in shift:  # only where the new drawing shows the same as the old
                ys, xs = (t[(t * SMALL + 2 - o - d >= 0) & (t * SMALL + 2 - o - d < n)] for t, o, d, n in ((ys, y0, dy, a.shape[0]), (xs, x0, dx, a.shape[1])))
            cell = blood[s0][np.ix_(ys, xs)]
            cell[..., :2] = np.where(cell[..., 3:] > 0, cell[..., :2].astype(int) + lead, 0).clip(0, 255)
            if k in shift:
                then = np.pad(old[s0][y0:y0 + h, x0:x0 + w].astype(float), ((8, 8), (8, 8), (0, 0)))
                now = np.zeros_like(then)
                top, left = max(0, 8 + dy), max(0, 8 + dx)
                part = swapped[k][top - 8 - dy:, left - 8 - dx:][:now.shape[0] - top, :now.shape[1] - left]
                now[top:top + part.shape[0], left:left + part.shape[1]] = part
                far = nd.uniform_filter(np.abs(now[..., :3] - then[..., :3]).sum(2) + 2 * np.abs(now[..., 3] - then[..., 3]), 5)
                cell[far[np.ix_(ys * SMALL + 2 - y0 + 8, xs * SMALL + 2 - x0 + 8)] > 90] = 0
            maps[s][np.ix_(ys + (y + g - y0 - dy) // SMALL, xs + (x + g - x0 - dx) // SMALL)] = cell
    for name, e in man["anims"].items():
        e["rects"] = [[*spots[k], arts[k].shape[1], arts[k].shape[0], *(q[i + 5] - grown[k] + shift.get(k, (0, 0))[i] for i in (0, 1))] for k, q in zip(shown[name], e["rects"])]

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
    print(f"{who}: {sum(grown)} of {len(boxes)} drawings got their edge, {len(done)} their clear look, {len(swap) + len(arts) - fresh} are new, {was} -> {len(pages)} sheets, {sum(w * h for w, h in sheets) * 4 / 1e6:.0f} MB in memory")


if __name__ == "__main__":
    for fighter in [a for a in sys.argv[1:] if a != "--clear"]:
        main(fighter, bold="--clear" in sys.argv)

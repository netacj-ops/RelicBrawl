"""The owner's side by side: the free test (plain shapes, tools/art/trial3d) and the Higgsfield model, gear A, same
3x scale, same game timing.

  python tools/art/model3d/compare_hf.py        (run_hf.sh runs it at the end)

Writes to art/previews/model3d/: compare_walk.gif, compare_run.gif, compare_jab1.gif, compare_fsmash.gif (columns
"free test" = art/previews/trial3d/<move>_A.png and "Higgsfield model" = art/previews/model3d/<move>_A.png, each
timed by its raw/<move>_A.json) and compare_rest.png (the native reference, the free test's rest, his rest with gear
A and with gear B). It reuses tools/art/trial3d/compare.py for the cells, labels and GIF timing: one picture every
20 ms, each the game frame due at that moment; one-shot moves pause 0.5 s on their last frame.
"""
import json, pathlib, sys
sys.dont_write_bytecode = True                  # no __pycache__ in the trial folder
import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "tools/art/trial3d"))
import compare                                  # the trial's comparison: cells, labels, gif()

OUT, TRIAL = ROOT / "art/previews/model3d", ROOT / "art/previews/trial3d"
REF = ROOT / "art/reference/gladiator/concept_b_native.png"
MOVES = (("walk", "walk at 60 fps"), ("run", "run at 60 fps"), ("jab1", "jab 1 at 60 fps"),
         ("fsmash", "forward smash at 60 fps"))


def strip(out, move, gear):
    meta = json.loads((out / "raw" / f"{move}_{gear}.json").read_text(encoding="utf-8"))
    return compare.strip_cells(out / f"{move}_{gear}.png"), [d["at"] for d in meta["drawings"]], meta["len"]


def columns(move):
    return [("free test", strip(TRIAL, move, "A")), ("Higgsfield model", strip(OUT, move, "A"))]


def rest():
    """Reference, free test and his two gear sets standing, feet on one row; labels give the height in game px."""
    ref = np.array(Image.open(REF).convert("RGBA"))
    cells = [compare.strip_cells(d / f"rest_{g}.png")[0] for d, g in ((TRIAL, "A"), (OUT, "A"), (OUT, "B"))]
    foot = np.nonzero(cells[0][..., 3].any(1))[0].max()
    ys, xs = np.nonzero(ref[..., 3])
    c = np.zeros_like(cells[0])
    c[foot - ys.max() + ys, 96 - (xs.min() + xs.max() + 1) // 2 + xs] = ref[ys, xs]     # as pixelize.py compare()
    cells.insert(0, c)
    tall = [np.ptp(np.nonzero(f[..., 3].any(1))[0]) + 1 for f in cells]
    labels = [f"{n}: {h} px" for n, h in zip(("reference", "free test", "Higgsfield A", "Higgsfield B"), tall)]
    box = compare.box_of([(l, ([f], [0], 1)) for l, f in zip(labels, cells)])
    compare.picture([(l, None) for l in labels], cells, box, "standing, same scale, feet on one row").save(OUT / "compare_rest.png")
    print(f"COMPARE compare_rest.png: {', '.join(labels)}")


def main():
    compare.OUT, compare.columns = OUT, columns  # gif() reads timing from OUT/raw and writes to OUT
    for move, title in MOVES:
        compare.gif(move, f"compare_{move}.gif", title)
    rest()


if __name__ == "__main__":
    main()

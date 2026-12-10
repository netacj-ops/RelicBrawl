"""tools/art/trial3d/pixelize.py (imported and run, not copied) with one more step after its despeckle: calm().

  python -B tools/art/model3d/pixelize_hf.py --raw art/previews/model3d/raw --anim walk --gear A --out art/previews/model3d

Same arguments and output as pixelize.py. His textures leave about twice the trial's single-pixel specks (a pixel
more than ORPHAN, summed RGB, from all 8 neighbours; a transparent neighbour counts as far), new in every drawing, so
the body shimmers in motion. calm() gives each such pixel with at least 5 opaque neighbours its neighbours' most
common colour, before the inner lines and the outline. Edge pixels (fewer opaque neighbours) keep their colour.
"""
import json, pathlib, sys
sys.dont_write_bytecode = True                  # no __pycache__ in the trial folder
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "trial3d"))
import numpy as np
import pixelize                                 # tools/art/trial3d: palette vote, inner lines, outline, files

ORPHAN = 30                                     # summed |RGB| difference: the review's "visible speck"
NB = [(dy, dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy, dx) != (0, 0)]


def calm(a):
    on = a[..., 3] > 0
    H, W = on.shape
    c = a[..., :3].astype(int)
    P, O = np.pad(c, ((1, 1), (1, 1), (0, 0))), np.pad(on, 1)
    near = lambda X, dy, dx: X[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
    lone, opaque = on.copy(), np.zeros(on.shape, int)
    for dy, dx in NB:
        o = near(O, dy, dx)
        opaque += o
        lone &= ~o | (np.abs(near(P, dy, dx) - c).sum(-1) > ORPHAN)
    out = a.copy()
    for y, x in zip(*np.nonzero(lone & (opaque >= 5))):
        cols = [tuple(c[y + dy, x + dx]) for dy, dx in NB if O[y + 1 + dy, x + 1 + dx]]
        out[y, x, :3] = max(set(cols), key=lambda k: (cols.count(k), k))     # ties: the same pick every run
    return out


_despeckle = pixelize.despeckle
pixelize.despeckle = lambda a: calm(_despeckle(a))     # pixelize.frame() looks despeckle up at call time


def selfcheck():
    a = np.zeros((5, 5, 4), np.uint8)
    a[..., 3] = 255; a[..., :3] = 100
    a[1:4, 3, :3] = 160                         # a 3 px strip of another colour: not lone, kept
    a[2, 1, :3] = 10                            # a lone speck inside: takes the neighbours' colour
    a[0, 0, :3] = 200                           # a lone corner pixel (3 opaque neighbours): kept
    b = calm(a)
    assert tuple(b[2, 1, :3]) == (100, 100, 100) and tuple(b[0, 0, :3]) == (200, 200, 200)
    assert (b[1:4, 3, :3] == 160).all() and (b[..., 3] == 255).all()


def own_palette(name):
    """Another fighter's colours (--fighter <name>, fighters/<name>.json): his listed colours ("palette" "list") or a
    median cut of his reference picture ("ref"), every colour his painted parts use ("parts", parts.py), and the
    steel greys all gear shares."""
    cfg = json.loads((pathlib.Path(__file__).resolve().parent / "fighters" / f"{name}.json").read_text(encoding="utf-8"))
    P = cfg.get("palette", {})
    hx = lambda hs: np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in hs], float).reshape(-1, 3)
    own = [h for plist in cfg.get("parts", {}).get("models", {}).values() for p in plist for h in p["ramp"] + p.get("rows", [])]
    base = pixelize.palette_of(P["ref"], P.get("colours", 30)) if "ref" in P else hx(P.get("list", []))
    return lambda: np.unique(np.concatenate([base, hx(own), hx(P.get("extra", []) + pixelize.EXTRA)]), axis=0)


if __name__ == "__main__":
    selfcheck()
    if "--fighter" in sys.argv:                 # pixelize.main() looks palette up at call time
        i = sys.argv.index("--fighter")
        pixelize.palette = own_palette(sys.argv[i + 1])
        del sys.argv[i:i + 2]
    pixelize.main()

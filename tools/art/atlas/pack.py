"""Packs a fighter's big cut drawings into trimmed sheets: art/frames/<fighter>/sheet_N.png and <fighter>.json.

  python tools/art/atlas/pack.py tools/art/atlas/chief.json

The recipe names the cut drawings (<cut>/<move>_NN.png, all one canvas with one ground point), the timing list (moves.txt:
"move: once|loop token*ticks ..."), `detail` (how much of the drawn size is kept, by averaging) and `height` (game px per
drawn px, so his size on the stage never depends on `detail`). `names` gives a move's name in the game where it differs;
several names may share one move. `pins` puts a drawing on the frame its hit is on (retime()). `lift` raises a move's
drawings, in drawn px (a list: each of them, its last for the rest). `scenes` joins moves, or runs of their drawings (name[first:last]), into one; `loops` names those that
repeat. `loose` adds pieces the list does not name (his axe in flight): [loop|once, drawings, ticks each], placed
by the picture's `middle`. `corner` is for drawings made round the stage's corner (view/main.gd _at_corner()): [x, y, until], the ground point's
place right of and under the corner in px of the screen's 960x540, up to frame `until`.
`stand_in` gives a move that the timing list does not have yet [its length, drawings of others as in `scenes`]; once it is drawn
the entry does nothing. The manifest names those still in use.
`mirror` names moves drawn facing the other way from what the game shows (the canvas is turned round its middle, his ground point).
`first` names the animations (the game's names) whose drawings lead, in that order, on sheets of their own, the first of
them alone: the fighter select shows "idle" before anything else is read, so what it reads must be small.
repack.py lays out again without the cut drawings.
Every drawing is scaled on the same grid from the ground point, so nothing shimmers; equal drawings are stored once.
view/frame_player.gd reads the manifest: "rects" is [sheet, x, y, w, h, left, top] a drawing, left and top from the ground point,
and "cuts" the name of each (a fighter with a stripes.json: view/stripes.gd finds a drawing's stripes by it).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
# A sheet is read whole when one drawing of it is first shown: one of 4096 px stopped the fighter select for half a second.
MAX, GAP = 2048, 6  # the shader's rim light looks 2 game px past an edge
SHADOW = (21, 5)  # game px: the foot shadow is drawn inside the drawing's own box


def shrink(im: Image.Image, detail: float, ground: tuple[int, int]) -> tuple[np.ndarray, tuple[int, int]]:
    """The drawing at `detail` of its size, averaged with its transparency, and its ground point there."""
    n = round(1 / detail)
    assert abs(n * detail - 1) < 1e-9 and ground[0] % n == 0 and ground[1] % n == 0, "detail must divide the ground point"
    a = np.asarray(im.convert("RGBA"), dtype=np.float64)
    a[..., :3] *= a[..., 3:] / 255
    h, w = a.shape[0] // n, a.shape[1] // n
    a = a[:h * n, :w * n].reshape(h, n, w, n, 4).mean((1, 3))
    a[..., :3] = np.where(a[..., 3:] > 0, a[..., :3] * 255 / np.maximum(a[..., 3:], 1e-9), 0)
    return a.round().astype(np.uint8), (ground[0] // n, ground[1] // n)


def read_moves(path: Path) -> dict[str, tuple[bool, list[float]]]:
    out = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.startswith("#"):
            name, rest = line.split(":", 1)
            kind, *tokens = rest.split()
            out[name] = (kind == "loop", [float(t.rsplit("*", 1)[1]) for t in tokens])
    return out


def place(sizes: list[tuple[int, int]], rank: list[int] | None = None, rest: int = -1) -> tuple[list[tuple[int, int, int]], list[tuple[int, int]]]:
    """Shelves, lowest `rank` first and then tallest first: (sheet, x, y) of each box and the sheets' sizes.
    The boxes of rank 0 have sheets to themselves, and those of rank `rest` begin a sheet of their own."""
    rank = rank or [0] * len(sizes)
    spots, sheets = [(0, 0, 0)] * len(sizes), []
    x = y = MAX
    shelf, last = 0, -1
    for i in sorted(range(len(sizes)), key=lambda i: (rank[i], -sizes[i][1], -sizes[i][0])):
        w, h = sizes[i]
        assert w + 2 * GAP <= MAX and h + 2 * GAP <= MAX, f"a drawing of {w}x{h} is too big for a sheet"
        if x + w + GAP > MAX or y + h + GAP > MAX:  # the next shelf
            x, y, shelf = GAP, y + shelf + GAP, 0
        if not sheets or y + h + GAP > MAX or (last not in (-1, rank[i]) and (last == 0 or rank[i] == rest)):
            sheets.append((0, 0))
            x, y, shelf = GAP, GAP, 0
        spots[i], last = (len(sheets) - 1, x, y), rank[i]
        sheets[-1] = (max(sheets[-1][0], x + w + GAP), max(sheets[-1][1], y + h + GAP))
        shelf = max(shelf, h)  # ranks mix heights on one shelf
        x += w + GAP
    return spots, sheets


def ranks(first: list[str], drawings: dict[str, list[int]], count: int) -> list[int]:
    """Each stored drawing's place in the queue: that of the earliest animation in `first` showing it, else behind them all."""
    rank = [len(first)] * count
    for name, ids in drawings.items():
        if name in first:
            for k in ids:
                rank[k] = min(rank[k], first.index(name))
    return rank


def retime(e: dict, pin: dict) -> dict:
    """{"7": 11, "len": 53}: drawing 7 comes on frame 11 and the move ends on 53; the rest is spread evenly between."""
    old = [0.0] + [e["at"][int(k) - 1] for k in pin if k != "len"] + [float(e["len"])]
    new = [0.0] + [float(v) for k, v in pin.items() if k != "len"] + [float(pin.get("len", e["len"]))]
    assert old == sorted(old) and new == sorted(new), f"pins out of order: {pin}"
    return dict(e, at=[round(float(np.interp(a, old, new)), 2) for a in e["at"]], len=round(new[-1]))


def main(recipe: Path) -> None:
    r = json.loads(recipe.read_text(encoding="utf-8"))
    moves, detail, ground = read_moves(Path(r["moves"])), r["detail"], tuple(r["ground"])
    zoom = r["height"] / detail  # game px per kept px
    keep: dict[bytes, int] = {}
    arts, anims = [], {}
    lifts = r.get("lift", {})
    for name, (kind, count, ticks) in r.get("loose", {}).items():
        moves[name] = (kind == "loop", [float(ticks)] * count)
    gone = [f"{m}_{i:02d}" for m, (_, t) in moves.items() for i in range(1, len(t) + 1) if not (Path(r["cut"]) / f"{m}_{i:02d}.png").exists()]
    assert not gone, f"not cut yet: {gone}"
    for move, (loop, ticks) in moves.items():
        ids, point = [], r["middle"] if move in r.get("loose", {}) else ground
        for i in range(1, len(ticks) + 1):
            a, g = shrink(Image.open(Path(r["cut"]) / f"{move}_{i:02d}.png"), detail, tuple(point))
            if move in r.get("mirror", []):
                assert g[0] * 2 == a.shape[1], "the ground point is not the canvas's middle"
                a = a[:, ::-1]
            up = lifts.get(move, 0)
            up = (up[min(i, len(up)) - 1] if isinstance(up, list) else up) * detail
            assert up == int(up), f"{move}: the lift is no whole kept px"
            ys, xs = np.nonzero(a[..., 3])
            left, top, right, bottom = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
            if abs(bottom - g[1]) * zoom < 6:  # he stands: room for the foot shadow
                sx, sy = round(SHADOW[0] / zoom), round(SHADOW[1] / zoom)
                left, right = min(left, g[0] - sx), max(right, g[0] + sx)
                bottom = max(bottom, g[1] + sy)
            left, top, right, bottom = max(left, 0), max(top, 0), min(right, a.shape[1]), min(bottom, a.shape[0])
            box = a[top:bottom, left:right]
            offset = (int(left - g[0]), int(top - g[1] - up))
            key = repr((box.shape, offset)).encode() + box.tobytes()
            if key not in keep:
                keep[key] = len(arts)
                arts.append((box, offset))
            ids.append(keep[key])
        starts = np.concatenate([[0], np.cumsum(ticks)])
        anims[move] = {"frames": len(ids), "at": [round(float(s), 2) for s in starts[:-1]], "len": max(1, round(float(starts[-1]))), "loop": loop, "ids": ids,
                       "cuts": [f"{move}_{i:02d}" for i in range(1, len(ids) + 1)]}

    def join(name: str, parts: list[str]) -> dict:
        at, ids, cuts, t = [], [], [], 0.0
        for p in parts:
            move, _, run = p.rstrip("]").partition("[")
            e = anims[move]
            first, last = map(int, run.split(":")) if run else (1, e["frames"])
            starts = e["at"] + [e["len"]]
            at += [round(t + s - starts[first - 1], 2) for s in starts[first - 1:last]]
            ids += e["ids"][first - 1:last]
            cuts += e["cuts"][first - 1:last]
            t += starts[last] - starts[first - 1]
        return {"frames": len(ids), "at": at, "len": round(t), "loop": name in r.get("loops", []), "ids": ids, "cuts": cuts}

    drawn = set(anims)
    stand_in = {k: v for k, v in r.get("stand_in", {}).items() if k not in drawn}
    for name, (length, *parts) in stand_in.items():
        anims[name] = retime(join(name, parts), {"len": length})
    scenes = {name: join(name, parts) for name, parts in r.get("scenes", {}).items()}
    shown = {name: e["ids"] for move, e in [*anims.items(), *scenes.items()] for name in r.get("names", {}).get(move, [move])}
    spots, sheets = place([(b.shape[1], b.shape[0]) for b, _ in arts], ranks(r.get("first", []), shown, len(arts)), len(r.get("first", [])))
    out = ROOT / "art/frames" / r["fighter"]
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("sheet_*.png"):
        old.unlink()
    pages = [np.zeros((h, w, 4), np.uint8) for w, h in sheets]
    for (box, _), (s, x, y) in zip(arts, spots):
        pages[s][y:y + box.shape[0], x:x + box.shape[1]] = box
    for s, page in enumerate(pages):
        Image.fromarray(page).save(out / f"sheet_{s}.png")
    names = r.get("names", {})
    final = {}
    for move, e in [*anims.items(), *scenes.items()]:
        ids = e.pop("ids")
        if not (out / "stripes.json").exists():
            del e["cuts"]
        e["rects"] = [[spots[k][0], spots[k][1], spots[k][2], arts[k][0].shape[1], arts[k][0].shape[0], *arts[k][1]] for k in ids]
        for name in names.get(move, [move]):
            final[name] = e
    for name, pin in r.get("pins", {}).items():
        final[name] = e = retime(final[name], pin)
        gaps = np.diff(e["at"] + [e["len"]])
        if gaps.min() < 1:
            print(f"{name}: drawings under 1 frame: {[int(i) + 1 for i in np.nonzero(gaps < 1)[0]]}")
    for name, corner in r.get("corner", {}).items():
        if name in stand_in:
            continue
        final[name] = dict(final[name], corner=corner)
    for name, step in r.get("steps", {}).items():  # view px of ground a drawing of the walk and run covers (view/main.gd _advance_phase())
        final[name] = dict(final[name], ground=step)
    man = {"zoom": round(zoom, 6), "sheets": [f"sheet_{s}.png" for s in range(len(pages))], "art_source": r["art_source"], **({"stand_in": sorted(stand_in)} if stand_in else {}), "anims": final}
    text = ",\n".join(f'  {json.dumps(k)}: {json.dumps(v)}' for k, v in final.items())
    head = json.dumps({k: v for k, v in man.items() if k != "anims"}, ensure_ascii=False)[:-1]
    (out / f"{r['fighter']}.json").write_text(f'{head}, "anims": {{\n{text}\n}}}}\n', encoding="utf-8")
    used = sum(b.shape[0] * b.shape[1] for b, _ in arts)
    total = sum(w * h for w, h in sheets)
    print(f"{r['fighter']}: {len(final)} animations, {sum(len(e['rects']) for k, e in anims.items() if k in drawn)} drawings, {len(arts)} stored, "
          f"{len(pages)} sheets, {total * 4 / 1e6:.0f} MB in memory ({used / total:.0%} filled), zoom {zoom:.4f}")
    import light_map  # beside this file: the light's maps of the sheets just written (art/shaders/fighter_light.gdshader)
    light_map.make(str(out))


if __name__ == "__main__":
    main(Path(sys.argv[1]))

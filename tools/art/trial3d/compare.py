"""Side by side for the owner: the paper doll, the drawn frames and this trial's 3D renders, same scale, same game timing.

  python tools/art/trial3d/compare.py        (run_all.sh runs it at the end of a full run)

Writes to art/previews/trial3d/: compare_run.gif, compare_walk.gif, compare_jab.gif, compare_fsmash.gif, overview.png.
Columns (a column is left out when its source has no such move):
- old puppet: the paper doll the owner turned down, the "after" panel of art/previews/proto/gladiator_<move>_before_after.gif
  (4x pixels, one picture per game frame)
- rebuilt puppet: today's paper doll (tools/art/doll.py on art/anims/gladiator/), one picture per game frame, no weapon trail
- drawn frames: art/frames/gladiator/<move>.png, timed by its gladiator.json
- 3D gear A, 3D gear B: this trial's strips, timed by raw/<move>_<gear>.json
Every column is a 192 x 160 game cell with the ground point at (96, 144), all cut to one box and shown 3x.
The GIFs show one picture every 20 ms (the shortest delay browsers honour), each the game frame due at that moment,
so every column runs at real game speed. One-shot moves then pause 0.5 s on their last frame.
"""
import json, os, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / os.environ.get("TRIAL3D_OUT", "art/previews/trial3d")     # run_all.sh may point it elsewhere
CELL, GROUND, K = (192, 160), 144, 3
BG, LINE, DARK, INK = (176, 176, 186), (110, 110, 122), (60, 60, 68), (255, 255, 255)
STEP, HOLD = 20, 500                              # ms per GIF picture, pause after a one-shot


def strip_cells(path):
    a = np.array(Image.open(path).convert("RGBA"))
    return [a[:, i * CELL[0]:(i + 1) * CELL[0]] for i in range(a.shape[1] // CELL[0])]


def trial(move, gear):
    meta = json.loads((OUT / "raw" / f"{move}_{gear}.json").read_text(encoding="utf-8"))
    return strip_cells(OUT / f"{move}_{gear}.png"), [d["at"] for d in meta["drawings"]], meta["len"]


def drawn(move):
    g = json.loads((ROOT / "art/frames/gladiator/gladiator.json").read_text(encoding="utf-8"))["anims"].get(move)
    return g and (strip_cells(ROOT / "art/frames/gladiator" / g["png"]), g["at"], g["len"])


def old_puppet(move):
    """The "after" panel of the proto GIF: 4x pixels from (412, 22), 100 x 100 game px, its ground line on panel row 93,
    the doll's origin assumed at panel x 50."""
    p = ROOT / f"art/previews/proto/gladiator_{move}_before_after.gif"
    if not p.exists():
        return None
    im, out = Image.open(p), []
    for k in range(im.n_frames):
        im.seek(k)
        a = np.array(im.convert("RGBA"))[22:422:4, 412:812:4]
        assert (np.array(im.convert("RGB"))[22:422, 412:812].reshape(100, 4, 100, 4, 3).std((1, 3)) == 0).all(), "not a 4x grid"
        a[(a[..., :3] == a[2, 2, :3]).all(-1)] = 0; a[93:] = 0          # background and ground line out
        c = np.zeros((CELL[1], CELL[0], 4), np.uint8)
        c[GROUND - 93:GROUND + 7, 46:146] = a
        out.append(c)
    return out, list(range(len(out))), len(out)


def puppet(move):
    sys.path.insert(0, str(ROOT / "tools/art"))
    import doll
    anim, items = doll.library("gladiator").get(move), doll.loadout("gladiator")
    if not anim:
        return None
    out = []
    for t in range(anim["len"]):
        pose, root, hidden = doll.pose_at(items, anim, t)
        out.append(np.array(doll.compose(items, pose, root, hidden, size=CELL, origin=(96, GROUND))))
    return out, list(range(anim["len"])), anim["len"]


def columns(move):
    cols = [("old puppet", old_puppet(move)), ("rebuilt puppet", puppet(move)), ("drawn frames", drawn(move)),
            ("3D gear A", trial(move, "A")), ("3D gear B", trial(move, "B"))]
    return [(lab, src) for lab, src in cols if src]


def shown(src, g, loop):
    """The picture a column shows on game frame g."""
    frames, at, n = src
    g = g % n if loop else min(g, n - 1)
    return frames[max(i for i, a in enumerate(at) if a <= g)]


def box_of(cols):
    on = np.zeros(CELL[::-1], bool)
    for _, (frames, _, _) in cols:
        for f in frames:
            on |= f[..., 3] > 0
    ys, xs = np.nonzero(on)
    return max(xs.min() - 6, 0), max(ys.min() - 6, 0), min(xs.max() + 7, CELL[0]), min(max(ys.max(), GROUND) + 5, CELL[1])


def cell_img(f, box):
    im = Image.new("RGBA", CELL, BG + (255,))
    ImageDraw.Draw(im).line([(0, GROUND), (CELL[0], GROUND)], fill=LINE)
    if f is not None:
        im.alpha_composite(Image.fromarray(f))
    im = im.crop(box)
    return im.resize((im.width * K, im.height * K), Image.NEAREST)


def font(size):
    return ImageFont.load_default(size=size)


def picture(cols, pics, box, title):
    """One row of labelled cells under a title line."""
    w, h = (box[2] - box[0]) * K, (box[3] - box[1]) * K
    gap, top = 8, 62
    im = Image.new("RGB", (len(cols) * w + (len(cols) - 1) * gap, h + top), DARK)
    d = ImageDraw.Draw(im); d.fontmode = "1"                          # no anti-aliased text: keeps the GIF palette exact
    d.text((6, 4), title, fill=INK, font=font(20))
    for n, ((lab, _), f) in enumerate(zip(cols, pics)):
        x = n * (w + gap)
        d.text((x + 6, 32), lab, fill=INK, font=font(22))
        im.paste(cell_img(f, box).convert("RGB"), (x, top))
    return im


def gif(move, name, title):
    cols = columns(move)
    meta = json.loads((OUT / "raw" / f"{move}_A.json").read_text(encoding="utf-8"))
    loop, active, n = meta["loop"], meta["active"], max(src[2] for _, src in cols)
    lens = sorted({src[2] for _, src in cols})
    title += (f", loops of {' and '.join(map(str, lens))} frames" if loop else
              f", {n} frames, hit {', '.join(f'{a}-{b}' for a, b in active)}" + (f", charge hold {meta['charge']}" if meta["charge"] else ""))
    box = box_of(cols)
    span = 3 * n if loop else n                                        # loops: three cycles of the longest column
    pics, durs, seen = [], [], set()
    for k in range(-(-span * 1000 // (60 * STEP))):
        g = k * STEP * 60 // 1000                                      # the game frame due at k * 20 ms
        f = g % n if loop else min(g, n - 1)
        hit = "   HIT" if any(a <= f <= b for a, b in active) else ""
        pics.append(picture(cols, [shown(src, g, loop) for _, src in cols], box, f"{title}   game frame {f}{hit}"))
        durs.append(STEP)
        seen |= {(c, id(shown(src, g, loop))) for c, (_, src) in enumerate(cols)}
    for c, (lab, (frames, at, _)) in enumerate(cols):                   # 20 ms steps skip every 6th game frame:
        if at != list(range(len(at))):                                  # no held drawing may be lost that way
            assert all((c, id(f)) in seen for f in frames), f"{name}: a drawing of {lab} is never shown"
    if not loop:
        durs[-1] += HOLD
    pal = Image.new("RGB", (pics[0].width, pics[0].height * len(pics)))
    for i, p in enumerate(pics):
        pal.paste(p, (0, i * p.height))
    pal = pal.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)   # one palette for every picture
    ps = [p.quantize(palette=pal, dither=Image.Dither.NONE) for p in pics]
    ps[0].save(OUT / name, save_all=True, append_images=ps[1:], duration=durs, loop=0)
    print(f"COMPARE {name}: {len(cols)} columns ({', '.join(c for c, _ in cols)}), {len(ps)} pictures, {sum(durs)} ms")


def overview():
    """Per version: the hit drawing of the forward smash that reaches furthest forward, and the walk's first drawing
    (the drawn frames have no walk: their run's first drawing)."""
    meta = json.loads((OUT / "raw/fsmash_A.json").read_text(encoding="utf-8"))
    act = [g for a, b in meta["active"] for g in range(a, b + 1)]
    labels = ["old puppet", "rebuilt puppet", "drawn frames", "3D gear A", "3D gear B"]
    hit, walk = dict(columns("fsmash")), dict(columns("walk"))
    walk.setdefault("drawn frames", drawn("run"))
    reach = lambda f: np.nonzero(f[..., 3].any(0))[0].max()
    row1 = [max((shown(hit[l], g, False) for g in act), key=reach) if l in hit else None for l in labels]
    row2 = [shown(walk[l], 0, True) if l in walk else None for l in labels]
    box = box_of([(l, ([f for f in (a, b) if f is not None], [0], 1)) for l, a, b in zip(labels, row1, row2)])
    a = picture([(l, None) for l in labels], row1, box, "forward smash, the hit drawing (frames 14-17) that reaches furthest")
    b = picture([(l, None) for l in labels], row2, box, "walk, first drawing (drawn frames: run, no walk was drawn)")
    d = ImageDraw.Draw(a); d.fontmode = "1"
    d.text((10, 100), "no attack\nwas saved", fill=(40, 40, 48), font=font(20))   # the old puppet's empty hit cell
    im = Image.new("RGB", (a.width, a.height + b.height + 8), DARK)
    im.paste(a, (0, 0)); im.paste(b, (0, a.height + 8))
    im.save(OUT / "overview.png")
    print(f"COMPARE overview.png: {im.size[0]} x {im.size[1]}")


def main():
    gif("run", "compare_run.gif", "run at 60 fps")
    gif("walk", "compare_walk.gif", "walk at 60 fps")
    gif("jab1", "compare_jab.gif", "jab 1 at 60 fps")
    gif("fsmash", "compare_fsmash.gif", "forward smash at 60 fps")
    overview()


if __name__ == "__main__":
    main()

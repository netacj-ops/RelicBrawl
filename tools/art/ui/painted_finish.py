"""Painted select pieces -> art/ui/painted/select_<name>.png, cut so they can never cover a live area.

A painter cannot be trusted with exact transparency, so every piece is cut here with its code-drawn twin's alpha
(art/ui/arena/<name>.png: the gate's arch opening, the top plate's empty margins) or, for a frame, with its window.
Input: the painted piece at the final size or larger in the same shape; it is brought to the pixel grid here
(nearest sampling, the palette, then every game pixel the commonest colour of its cell: a vote, never a blend).
Colours: every pixel is moved to its nearest colour of art/ui/palettes/menu_paint.json (plus the piece's own
colours where that palette has nothing close), luminance-weighted, no dither: the approved Colosseum ramps (64 colours cut from the code-drawn arena pieces: sandstone, bronze, crimson,
gold) plus the causeway stage's dusk (64 cut from its two plates). The causeway is the painter's reference image
(the owner: "the causeway is the a reference for chat art"), not a palette to force: nothing is recoloured to plum.

  python -B tools/art/ui/painted_finish.py cut <name> <painted.png> [mirror]   # e.g. cut gate_216 D:/in/gate.png
  python -B tools/art/ui/painted_finish.py palette                    # (re)build art/ui/palettes/menu_paint.json
  python -B tools/art/ui/painted_finish.py check                      # every piece in art/ui/painted; exit 1 on a fault
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ARENA = Path("art/ui/arena")
OUT = Path("art/ui/painted")
PALETTE = Path("art/ui/palettes/menu_paint.json")
# two sources, 64 colours each: the approved arena look, then the causeway's dusk
SOURCES = [[ARENA / f"{n}.png" for n in ("top", "gate_216", "gate_empty_216", "tile_random", "tile_locked", "plaque_small",
                                         "coin_rim_15", "box_panel", "box_button", "box_button_hover", "box_field")],
           [Path("art/stages/causeway/far.png"), Path("art/stages/causeway/main.png")]]
# pieces with no code-drawn twin: size, and the window that must stay clear (x, y, w, h) or None
EXTRA = {"bg": ((960, 540), None), "side_l": ((124, 154), None), "side_r": ((124, 154), None),
         "tile_frame": ((70, 70), (3, 3, 64, 64)), "tile_frame_off": ((70, 70), (3, 3, 64, 64)),
         "tile_frame_on": ((70, 70), (3, 3, 64, 64)), "random_frame": ((70, 140), (3, 3, 64, 134)),
         "random_frame_on": ((70, 140), (3, 3, 64, 134))}


def clear_mask(name: str):
    """(size, bool array true where the piece must be transparent) for piece `name`."""
    if name in EXTRA:
        size, win = EXTRA[name]
        m = np.zeros((size[1], size[0]), bool)
        if win:
            m[win[1]:win[1] + win[3], win[0]:win[0] + win[2]] = True
        return size, m
    twin = ARENA / f"{name}.png"
    if not twin.exists():
        raise SystemExit(f"error: no piece named {name} (no {twin}, not in EXTRA)")
    a = np.asarray(Image.open(twin).convert("RGBA"))[..., 3]
    return (a.shape[1], a.shape[0]), a == 0


def faults(name: str, im: Image.Image) -> list:
    size, clear = clear_mask(name)
    if im.size != size:
        return [f"size {im.size}, wants {size}"]
    a = np.asarray(im.convert("RGBA"))[..., 3]
    out = []
    if (a[clear] > 0).any():
        out.append(f"{int((a[clear] > 0).sum())} opaque px inside a live area")
    if ((a > 0) & (a < 255)).any():
        out.append("half-transparent px (alpha must be 0 or 255)")
    return out


def palette() -> np.ndarray:
    """The paint palette as an (n, 3) array, built once: 64 colours from each of SOURCES."""
    if not PALETTE.exists():
        cols = set()
        for group in SOURCES:
            px = []
            for f in group:
                a = np.asarray(Image.open(f).convert("RGBA")).reshape(-1, 4)
                px.append(a[a[:, 3] > 200][:, :3])
            px = np.concatenate(px)
            strip = Image.fromarray(px[:: max(1, len(px) // 400000)][None, :, :].astype(np.uint8), "RGB")
            q = strip.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
            cols |= {tuple(q.getpalette()[i * 3:i * 3 + 3]) for i in set(np.asarray(q).ravel().tolist())}
        cols |= {(236, 196, 110), (250, 220, 150), (124, 28, 32), (98, 20, 26), (160, 44, 44), (190, 134, 58), (84, 54, 24)}  # gold, gilt, crimson, bronze: exact
        order = sorted(cols, key=lambda c: 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2])
        PALETTE.write_text(json.dumps({"schema": "generate2dsprite.palette.v1", "name": "menu_paint",
                                       "source": "the arena pieces (art/ui/arena) and the causeway stage's plates",
                                       "colors": [{"hex": "#%02x%02x%02x" % c} for c in order]}, indent=1) + "\n", encoding="utf-8")
    return np.array([[int(c["hex"][i:i + 2], 16) for i in (1, 3, 5)] for c in json.loads(PALETTE.read_text(encoding="utf-8"))["colors"]], float)


def to_palette(rgb: np.ndarray) -> np.ndarray:
    """Each pixel's nearest colour (luminance-weighted RGB), no dither: the paint palette, plus the piece's own colours
    where the palette has nothing close (its 96-colour cut, kept when more than NEED from every palette colour), so a
    torch stays orange and dusk stone stays mauve."""
    NEED = 8.0
    pal = palette()
    w = np.array([0.299, 0.587, 0.114]) ** 0.5
    q = Image.fromarray(rgb.astype(np.uint8), "RGB").quantize(96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    own = np.array(q.getpalette()[:288], float).reshape(-1, 3)[sorted(set(np.asarray(q).ravel().tolist()))]
    far = np.sqrt((((own[:, None, :] - pal[None, :, :]) * w) ** 2).sum(-1)).min(1) > NEED
    pal = np.concatenate([pal, own[far]])
    flat = rgb.reshape(-1, 3).astype(float)
    out = np.empty(len(flat), int)
    for i in range(0, len(flat), 20000):
        d = ((flat[i:i + 20000, None, :] - pal[None, :, :]) * w) ** 2
        out[i:i + 20000] = d.sum(-1).argmin(1)
    return pal[out].reshape(rgb.shape).astype(np.uint8)


def cut(name: str, src: str, mirror: bool = False) -> None:
    size, clear = clear_mask(name)
    im = Image.open(src).convert("RGBA")
    k = min(im.width // size[0], im.height // size[1])
    if k < 1 or abs(im.width / im.height - size[0] / size[1]) > 0.02:
        raise SystemExit(f"error: {src} is {im.size}; wants {size} or larger in the same shape")
    if mirror:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    # to the pixel grid: k source px a cell, the palette first, then each cell its commonest colour (a vote, no blend)
    a = np.asarray(im.resize((size[0] * k, size[1] * k), Image.NEAREST)).copy()
    rgb = to_palette(a[..., :3])
    key = (rgb[..., 0].astype(np.int64) << 16) | (rgb[..., 1].astype(np.int64) << 8) | rgb[..., 2]
    cells = key.reshape(size[1], k, size[0], k).transpose(0, 2, 1, 3).reshape(size[1], size[0], -1)
    cells.sort(axis=-1)
    if k > 1:  # the mode of each sorted cell: the value that starts the longest run
        runs = np.concatenate([np.ones(cells.shape[:2] + (1,), bool), cells[..., 1:] != cells[..., :-1]], -1)
        idx = np.maximum.accumulate(np.where(runs, np.arange(k * k), 0), -1)
        length = np.arange(k * k) - idx + 1
        best = cells[np.arange(size[1])[:, None], np.arange(size[0])[None, :], length.argmax(-1)]
    else:
        best = cells[..., 0]
    out = np.zeros((size[1], size[0], 4), np.uint8)
    out[..., 0], out[..., 1], out[..., 2] = best >> 16, (best >> 8) & 255, best & 255
    alpha = a[..., 3].reshape(size[1], k, size[0], k).mean((1, 3))
    out[..., 3] = np.where(alpha >= 128, 255, 0)  # binary alpha
    out[clear] = 0  # the twin's alpha wins: the opening, the window, the margins
    OUT.mkdir(parents=True, exist_ok=True)
    res = Image.fromarray(out, "RGBA")
    assert not faults(name, res)
    res.save(OUT / f"select_{name}.png")
    print(f"cut select_{name}.png {size} from {im.size} ({k} px a cell), {int(clear.sum())} px kept clear")


def check() -> int:
    bad = 0
    for f in sorted(OUT.glob("select_*.png")):
        got = faults(f.stem[len("select_"):], Image.open(f))
        print(f.name, "ok" if not got else "FAULT: " + "; ".join(got))
        bad += bool(got)
    return bad


if __name__ == "__main__":
    if len(sys.argv) in (4, 5) and sys.argv[1] == "cut":
        cut(sys.argv[2], sys.argv[3], sys.argv[-1] == "mirror")
    elif len(sys.argv) == 2 and sys.argv[1] == "palette":
        PALETTE.unlink(missing_ok=True)
        print("menu paint palette:", len(palette()), "colours")
    elif len(sys.argv) == 2 and sys.argv[1] == "check":
        sys.exit(1 if check() else 0)
    else:
        raise SystemExit(__doc__)

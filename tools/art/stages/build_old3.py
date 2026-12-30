"""build_old3.py: the title screen's plate, waves and rain from the old Causeway's whole picture, with the tools of build_maps6.py.
Raw folder: V_causeway_sides.png (it reaches 184 of its 1744 px past each side) and its sisters _2 and _3 (only the waves drawn on).
Usage: python -B tools/art/stages/build_old3.py <raw folder>
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
import build_maps6 as b

VEIL = ("#a08078", 0.35)  # the Causeway's own mist, a little thicker behind the fighters, so that the dark ones stand off it


def veiled(im):
    """The picture with more of its mist over the hills: from nothing at a third of its height to VEIL behind the fighters, none on the bridge."""
    a = np.asarray(im, float)
    y, x = np.mgrid[:a.shape[0], :a.shape[1]] / np.array(a.shape[:2])[:, None, None]
    over_bridge = (x > 0.112) & (x < 0.885)
    ends = np.where(over_bridge, np.clip((0.7225 - y) / 0.004, 0, 1), np.clip((0.85 - y) / 0.13, 0, 1))  # at its back edge; thinning out over the sea beside it
    much = VEIL[1] * np.clip((y - 0.36) / 0.24, 0, 1) * ends
    dark = b.ndimage.binary_opening(a.mean(axis=2) < np.where(over_bridge, 52, 66), iterations=1)
    much[dark & (y > 0.684) & (x > 0.07) & (x < 0.93)] = 0  # its posts and its ragged ends
    much = much[..., None]
    return Image.fromarray((a * (1 - much) + np.array(b.rgb(VEIL[0])) * much).round().astype(np.uint8))


def title(folder):
    """shortcut: it reads the Causeway's old foot.png and stage.json; to draw the title anew, take them from git before the map was painted anew.
    The title's picture (view/title_screen.gd): the Causeway from further off, its walking line on the screen's row 437, the cloud mirrored on
    over its top; title_waves.png: the sea's three drawings, one under the other, only where the map's foot.png moves."""
    size, line = 0.85, 437
    foot = Image.open(b.ART / "causeway" / "foot.png")
    y0 = json.loads((b.ART / "causeway" / "stage.json").read_text(encoding="utf-8"))["layers"][-1]["at"][1]
    ims = [Image.open(Path(folder) / ("V_causeway_sides%s.png" % n)).convert("RGB") for n in ("", "_2", "_3")]
    n = foot.width // 3
    wide = round(n * size)
    views = []
    for im in ims:
        im = veiled(b.matched(im, ims[0]))
        im = im.resize((wide, round(wide * im.height / im.width)), Image.LANCZOS)
        up = line - round(b.FLOOR * size)
        rows = np.arange(b.H) - up
        a = np.asarray(im)[np.abs(rows)][:, (wide - b.W) // 2:][:, :b.W]
        views.append(b.pixel(a))
    out = b.ART.parent / "ui" / "bg"
    Image.fromarray(views[0]).save(out / "title_plate.png", optimize=True)
    moves = np.zeros((b.H, b.W), bool)
    on = foot.crop((0, 0, n, foot.height)).getchannel("A").resize((wide, round(foot.height * size)), Image.NEAREST)
    top = up + round(y0 * size)
    on = np.asarray(on)[:b.H - top, (wide - b.W) // 2:][:, :b.W] > 0
    moves[top:top + on.shape[0]] = on
    first = np.where(moves.any(axis=1))[0][0]
    order = np.argsort([np.abs(v.astype(int) - views[0]).mean() for v in views])  # as in b.swaying()
    Image.fromarray(np.concatenate([np.dstack([views[k], moves * np.uint8(255)])[first:] for k in order])).save(out / "title_waves.png", optimize=True)
    storm(folder, views[0], line, out)
    print("title: the waves from row", first)


def storm(folder, plate, line, out):
    """The title's rain. title_rain.png: pixelfx's storm (pfx_frames.mjs), a dense tile for far off over a thin one for near; title_drops.png: its
    drops landing, a row a moment, crowns on stone left and rings on water right; title_lit.png: the plate's own clouds, alight from within, and
    under them its wet deck's lightest strokes, both laid over the plate in place."""
    import gusts as g  # here: it imports build_maps6 and is not needed by the maps above
    dark, pale = (150, 122, 126), (226, 208, 210)
    cells = []
    for k in range(9):
        a = g.frame(folder, "storm_%d" % k)[:160, ::-1].copy()
        lab, _ = ndimage.label(a[..., 3] > 0, g.ROUND)
        a[np.isin(lab, np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))] = 0
        cells.append(a)
    tile = np.zeros((320, 640, 4), cells[0].dtype)
    for k in range(15):  # far: each cell laid down many times, shifted, so that no gap runs along its edges
        a = np.zeros_like(tile)
        a[:160, :320] = cells[k % 9]
        a = np.roll(a, (k * 97, k * 211), (0, 1))
        tile = np.where(a[..., 3:] > tile[..., 3:], a, tile)
    near = np.zeros_like(tile)
    for k in range(3):
        a = np.zeros_like(tile)
        a[:160, :320] = cells[(k * 4 + 1) % 9]
        near = np.maximum(near, np.roll(a, (k * 109, k * 223), (0, 1)))
    Image.fromarray(np.concatenate([g.tint(tile, dark, pale), g.tint(near, dark, pale)]).astype(np.uint8)).save(out / "title_rain.png", optimize=True)
    drops = np.concatenate([g.frame(folder, "drops_%d" % k) for k in range(12)])
    Image.fromarray(g.tint(drops, dark, (240, 226, 224)).astype(np.uint8)).save(out / "title_drops.png", optimize=True)
    grey = plate.astype(float).mean(axis=2)
    y, x = np.mgrid[:b.H, :b.W]
    soft = ndimage.gaussian_filter(grey, 26)
    cloud = np.clip((ndimage.gaussian_filter(grey, 1.2) - soft + 5) / 13, 0, 1)
    spots = [(190, 232, 200, 74), (820, 228, 148, 68)]
    glow = sum(np.clip(1 - ((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2, 0, 1) ** 1.3 for cx, cy, rx, ry in spots)
    level = np.round(cloud * glow * 7) / 7  # flat steps, as the plate's own colours
    lit = np.dstack([np.full((b.H, b.W, 3), (226, 186, 182), np.uint8), (level * 150).astype(np.uint8)])[:320]
    top, low = line - 11, line + 9
    deck = plate[top:low].astype(float)
    shine = np.clip((grey[top:low] - ndimage.uniform_filter(grey, (5, 41))[top:low] - 3) / 16, 0, 1)
    shine[:, :56] = shine[:, 902:] = 0
    wet = np.dstack([np.clip(deck * 1.5 + 60, 0, 255), shine * 220]).astype(np.uint8)
    Image.fromarray(np.concatenate([lit, wet])).save(out / "title_lit.png", optimize=True)


if __name__ == "__main__":
    title(sys.argv[1])

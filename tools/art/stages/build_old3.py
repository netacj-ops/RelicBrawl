"""build_old3.py: the Fjord, the Swamp and the Causeway from their redrawn whole pictures (the owner approved them on 22 Dec 2026), with the
tools of build_maps6.py. Only pictures, light and weather change: each stage.json's geometry stays as it is, and the drawn deck stays where it was.
Raw folder: V_fjord.png, V_swamp.png, V_causeway_sides.png (it reaches 184 of its 1744 px past each side), and its sisters (only reeds, water or waves drawn on), when they are there.
Usage: python -B tools/art/stages/build_old3.py <raw folder> [id ...]
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
import build_maps6 as b

ROW = 398  # the walking line in the pictures at 960 wide; measured against the old decks: no shift sideways, no scaling
DECK = {
    "fjord": [(220, 377), (770, 378), (800, 412), (801, 432), (795, 454), (792, 466), (760, 498), (700, 506), (600, 520), (525, 508),
              (430, 525), (350, 508), (300, 483), (232, 470), (185, 462), (185, 448), (178, 432), (179, 412), (205, 384)],
    "swamp": [(180, 398), (779, 398), (779, 474), (180, 474)],
    "causeway": [(0, 371), (959, 371), (959, 534), (0, 534)]}
SISTERS = {"fjord": ("_4_b", "_5_b")}  # else _2 and _3
STILL = {"swamp": (0, 478, 0, 960)}  # rows and columns where the sisters differ by chance: far water
STALKS = 868, 952  # the Fjord's tuft that bends with its snow, to the left; the first one bends the other way in _5_b, the second has another snow bank behind it: still
# the Causeway's stone at 960 wide, arches open, so that the sea under it moves; as wide as DECK on the walking line
BRIDGE = [(0, 371), (959, 371), (959, 425), (0, 425)]
FIREFLY = "#d8e08a"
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


def stalks(strip):
    """The strip with nothing left but the tuft in STALKS: what is darker than the snow and the haze around it in any of the three."""
    a = np.asarray(strip).copy()
    cells = [a[:, k * b.W:(k + 1) * b.W] for k in range(3)]
    on = np.zeros(cells[0].shape[:2], bool)
    for c in cells:
        grey = c[..., :3].mean(axis=2)
        on |= np.abs(grey - b.ndimage.median_filter(grey, 21)) > 14
    on = b.ndimage.binary_dilation(on, iterations=2)
    keep = np.zeros_like(on)
    at = np.s_[:130, slice(*STALKS)]
    keep[at] = on[at]
    for c in cells:
        c[~keep] = 0
    return Image.fromarray(a, "RGBA")


def build(folder, sid):
    out = b.ART / sid
    man = json.loads((out / "stage.json").read_text(encoding="utf-8"))
    side = man.get("wide", {}).get("art_px_each_side", 0)
    name = "V_" + sid + ("_sides" if side else "")
    pictures = [Image.open(Path(folder) / (name + s + ".png")).convert("RGB") for s in ("",) + SISTERS.get(sid, ("_2", "_3")) if (Path(folder) / (name + s + ".png")).exists()]
    if sid == "causeway":
        pictures = [veiled(im) for im in pictures]
    outline = b.Image.new("L", (b.W, b.H))
    b.ImageDraw.Draw(outline).polygon(DECK[sid], fill=1)
    left, right = b.run(np.asarray(outline)[ROW])
    spec, box = {"main": [left / 2, right / 2], "moves": 2.5 if sid == "swamp" else 5}, (ROW, DECK[sid])  # as wide as it is drawn: whole() only moves it to the walking line
    far, main, lift = b.whole(pictures[0], spec, box, side, 0, side)
    far.save(out / "far.png", optimize=True)
    man["light"] = lit = b.light(far)
    old = {l["file"]: l for l in man["layers"]}
    layers = [old["far.png"]]
    if len(pictures) == 3:
        strip, y = b.swaying(pictures, spec, (ROW, BRIDGE) if side else box, side, side)
        if sid in STILL:
            y0, y1, x0, x1 = STILL[sid]
            for k in range(3):
                strip.paste((0, 0, 0, 0), (k * b.W + x0, max(y0 - y, 0), k * b.W + x1, y1 - y))
        if sid == "fjord":  # the snow bank behind the reeds came out higher: only the stalks themselves
            strip = stalks(strip)
        strip.save(out / "foot.png", optimize=True)
        foot = {"file": "foot.png", "at": [-side, y], "parallax": 1.0, "frames": {"cells": 3, "ticks": 18, "back": True}}
        layers += [] if side else [foot]
    if sid == "swamp":  # its trees are in the picture now; mist and fireflies from pixelfx, as in the new maps
        for gone in ("mid.png", "near.png"):
            for f in out.glob(gone + "*"):
                f.unlink()
        b.weather(folder, b.MIST, 1, "rim", 999, lit).save(out / "mist.png", optimize=True)
        layers.append({**old["mist.png"], "at": [0, 366], "alpha": 0.3})
        for k, src in enumerate((b.MOTES0, b.MOTES1)):
            b.weather(folder, src, 0.4, FIREFLY, 20, lit).save(out / ("fireflies%d.png" % k), optimize=True)
            layers.append(old["fireflies%d.png" % k])
    else:
        layers += [l for f, l in old.items() if f not in ("far.png", "foot.png", "main.png")]
    main[..., 3] *= 255
    at = b.crop(main, 64, out / "main.png")
    if side:  # the bridge crosses the whole screen: all under its back edge, to the picture's ends, so the rain stops nowhere in between
        at = [-side, b.FLOOR - int(lift)]
        far.crop((0, at[1], far.width, b.H)).save(out / "main.png", optimize=True)
    layers.append({"file": "main.png", "at": at, "parallax": 1.0})
    if side and len(pictures) == 3:  # its main.png has the sea in it
        layers.append(foot)
    if sid == "swamp":  # what glows on the drawn deck, under its lip
        a = main.copy()
        lit_up = (np.minimum(a[..., 1], a[..., 2]) - a[..., 0] > 35) & (a[..., 3] > 0)
        lit_up[:b.FLOOR + 6] = False
        a[~lit_up] = 0
        a[..., :3] *= 0.5  # added to itself: half as bright again at the most
        layers.append({**old["main_glow.png"], "at": b.crop(a, 8, out / "main_glow.png")})
    man["layers"] = layers
    man["_note"] = "Made by tools/art/stages/build_old3.py from the redrawn picture V_%s.png. Same format as the other stages; `geometry` is unchanged." % sid
    if "lift" in man:
        man["lift"] = int(lift)
    (out / "stage.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")
    lights = json.loads(b.LIGHTS.read_text(encoding="utf-8"))
    lights[sid] = lit
    b.LIGHTS.write_text(json.dumps(lights, indent=1) + "\n", encoding="utf-8", newline="\n")
    b.thumbs.thumb(sid)
    print("%s: lift %d, light %s, rim %s, main at %s" % (sid, lift, lit["ambient"], lit["rim"], at))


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
    for stage in sys.argv[2:] or ["fjord", "swamp", "title"]:
        title(sys.argv[1]) if stage == "title" else build(sys.argv[1], stage)

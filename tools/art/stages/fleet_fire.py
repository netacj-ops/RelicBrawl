"""The Burning Fleet's moving fire: one closed loop of whole pictures of the burning ships, the flames behind their masts, sails and rails, for
stage_view.gd's "loop". Every flame is pixelfx's brazier (build_maps6.py's blaze_<k>.png), grown on the painting's own 2 px grid, bent with the smoke and
in the painting's own colours; where flames meet they are one fire. The painted fire under them is quietened, so it does not stand there as a frozen twin.
add(folder, out, layers): the light on the water and the two loops into `out`, and their layers. They go right after the sea's.
Usage: python -B tools/art/stages/fleet_fire.py <raw folder>   (into art/stages/fleet; prints the layers for its stage.json)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

COUNT, TICKS, PX = 36, 5, 2
RAMP = np.array([(96, 38, 20), (134, 52, 22), (176, 70, 26), (212, 96, 36), (236, 126, 52), (243, 154, 74), (249, 196, 104), (252, 220, 132)], float)  # the painted fire's
# x, y of its foot on far.png, its height, its width, how many pictures on. `behind`: masts, sails and rail stand before it; `front`: before the ship.
# `on_it`: up the sails and out of the ports: only `rails` stand before those.
SHIPS = {
    "fire": dict(box=(768, 60, 1280, 440), solid=[
        [(889, 276), (888, 226), (911, 191), (969, 191), (957, 227), (961, 262), (966, 270)], [(1025, 176), (1096, 163), (1080, 187), (1083, 233), (1102, 266), (1048, 252), (1012, 260), (1013, 226)],
        [(1111, 216), (1146, 216), (1146, 274), (1122, 274), (1103, 246)], [(788, 310), (882, 218), (858, 315)], [(1085, 340), (1142, 273), (1187, 225), (1184, 293), (1188, 327), (1142, 334)],
        [(1048, 288), (1059, 288), (1059, 392), (1049, 392)], [(934, 296), (943, 296), (941, 350), (937, 376), (928, 376), (932, 340)], [(1063, 72), (1069, 72), (1069, 176), (1062, 176)], [(941, 112), (949, 112), (949, 194), (939, 194)]],
        rails=[[(841, 370), (912, 378), (952, 380), (985, 388), (1018, 395), (1052, 396), (1062, 390), (1098, 385), (1128, 370), (1208, 346), (1207, 393), (1188, 413), (1186, 438), (882, 438)],  # hull
               [(890, 283), (984, 283), (966, 297), (908, 297)], [(1010, 276), (1119, 271), (1116, 279), (1076, 290), (1028, 287)]],
        ports=402,
        behind=[(862, 378, 24, 18, 3), (884, 380, 44, 28, 17), (906, 384, 72, 36, 30), (932, 386, 108, 46, 9), (956, 388, 140, 50, 22), (980, 392, 176, 62, 1), (1006, 396, 150, 60, 14),
                (1030, 398, 186, 62, 27), (1056, 398, 146, 56, 6), (1080, 394, 160, 54, 19), (1104, 388, 112, 44, 33), (1130, 376, 66, 34, 11), (1156, 368, 46, 26, 25), (1180, 362, 28, 18, 4),
                (1088, 296, 150, 44, 12), (1106, 284, 104, 34, 29), (1072, 292, 84, 40, 20), (946, 300, 84, 38, 35), (984, 302, 64, 34, 16), (1152, 334, 62, 32, 8),
                (944, 200, 44, 18, 23), (1072, 178, 52, 20, 34), (1098, 200, 60, 20, 5), (1128, 224, 50, 22, 15),
                (1254, 398, 18, 14, 10), (1264, 398, 32, 18, 24), (1275, 398, 38, 20, 2)],
        on_it=[(900, 287, 28, 22, 5), (914, 288, 40, 26, 21), (930, 288, 56, 28, 32), (948, 288, 38, 24, 11), (1018, 284, 30, 22, 13), (1034, 284, 52, 30, 28), (1052, 284, 66, 32, 2), (1076, 284, 46, 28, 7), (1096, 282, 58, 26, 18),
               (1112, 280, 30, 18, 30), (1118, 338, 34, 24, 15), (1136, 338, 44, 26, 0), (1158, 334, 30, 22, 26), (858, 316, 18, 14, 10),
               (954, 411, 14, 9, 0), (983, 413, 28, 13, 15), (1035, 414, 34, 15, 8), (1062, 415, 16, 10, 21), (1112, 412, 24, 12, 25)]),
    "fire_far": dict(box=(326, 280, 756, 414), solid=[
        [(365, 352), (372, 325), (398, 325), (396, 352)], [(411, 334), (424, 315), (442, 314), (435, 334), (442, 346), (411, 346)], [(336, 368), (371, 332), (366, 368)], [(425, 356), (429, 356), (429, 391), (425, 391)]],
        rails=[[(357, 387), (380, 391), (402, 392), (445, 390), (481, 378), (478, 410), (368, 410)], [(371, 355), (402, 355), (396, 361), (372, 361)], [(411, 351), (445, 351), (442, 356), (415, 356)],
               [(664, 393), (692, 397), (720, 396), (742, 390), (735, 407), (672, 407)]],
        ports=398,
        behind=[(377, 392, 20, 13, 5), (389, 394, 36, 18, 19), (402, 395, 52, 26, 31), (416, 396, 66, 28, 10), (430, 396, 56, 26, 24), (443, 394, 42, 20, 2), (456, 390, 22, 14, 15), (446, 360, 48, 18, 28), (436, 354, 34, 16, 8),
                (690, 397, 18, 12, 22), (701, 398, 36, 18, 12), (712, 398, 30, 16, 33), (722, 397, 20, 11, 4), (719, 377, 24, 11, 17), (733, 395, 10, 8, 26)],
        on_it=[(378, 356, 14, 12, 9), (388, 356, 20, 13, 29), (418, 353, 18, 13, 23), (432, 353, 26, 15, 35), (402, 401, 8, 6, 3), (426, 402, 10, 7, 20)]),
}


def flames(folder):
    """The brazier's flame alone, how hot each px is"""
    out = []
    for k in range(COUNT):
        a = np.asarray(Image.open(Path(folder) / "pfx" / ("blaze_%d.png" % k)).convert("RGBA"), float)[66:110, 36:76]
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        lab, _ = ndimage.label((a[..., 3] > 170) & (r > 185) & (r - b > 50), np.ones((3, 3)))
        size = np.bincount(lab.ravel())
        size[0] = 0
        out.append(np.where(size[lab] > 24, 0.35 + 0.65 * g / 255, 0))  # without its sparks and its smoke
    return out


def heat(shape, corner, list_, own, k, seed):
    """How hot each square of the grid is in picture `k`: where two flames meet, one fire"""
    cold = np.ones(shape)
    for x, y, high, wide, on in list_:
        f = own[(k + on) % COUNT]
        h, w = max(high // PX, 3), max(wide // PX, 3)
        one = np.clip(np.asarray(Image.fromarray(f.astype(np.float32)).resize((round(w * 40 / 29), h), Image.BICUBIC), float), 0, 1)
        up = 1 - np.arange(h) / h  # 1 at its tip
        one *= 0.98 - 0.55 * up[:, None] ** 1.2
        low = 1 - np.abs(np.linspace(-1, 1, one.shape[1]))  # its foot is round, not cut
        one *= np.clip((np.arange(h)[::-1, None] + 1) / (1 + 0.22 * h * (1 - low)), 0, 1) ** 1.5
        x0, y0 = (x - corner[0]) / PX - one.shape[1] / 2, (y - corner[1]) // PX - h
        bend = 0.3 * h * up ** 1.4 + 0.045 * h * up * np.sin(2 * np.pi * (k / COUNT * 2 + on / 9) - 5 * up)
        for r in range(h):
            row, c = y0 + r, int(round(x0 + bend[r]))
            a, b = max(c, 0), min(c + one.shape[1], shape[1])
            if 0 <= row < shape[0] and a < b:
                cold[row, a:b] = np.minimum(cold[row, a:b], 1 - one[r, a - c:b - c]) * (1 - 0.22 * one[r, a - c:b - c])
    # it streams up and to the side: streaks that close with the loop
    tall = shape[0] + 36
    n = np.random.default_rng(seed).random((36 * 2, shape[1] + tall))
    n = ndimage.gaussian_filter(n, (3.2, 1.1), mode="wrap")
    n = (n - n.mean()) / n.std()
    yy, xx = np.mgrid[:shape[0], :shape[1]]
    return (1 - cold) * (1 + 0.09 * n[(yy + 4 * k) % 72, (xx + (yy * 0.3).astype(int)) % n.shape[1]])


def painted(far, spec):
    """(the box of the painting, what stands before the fire, the same box with its own fire quietened)"""
    x0, y0, x1, y1 = spec["box"]
    a = np.asarray(far.convert("RGB"), float)[y0:y1, x0:x1]
    lum = a @ [0.35, 0.45, 0.2]
    def drawn(polygons):
        im = Image.new("L", (x1 - x0, y1 - y0))
        for p in polygons:
            ImageDraw.Draw(im).polygon([(x - x0, y - y0) for x, y in p], fill=1)
        return (np.asarray(im) > 0) & (a[..., 0] < 150)
    rails = drawn(spec["rails"])
    solid = drawn(spec["solid"]) | rails
    thin = ndimage.grey_closing(lum, (9, 9)) - lum > np.clip(lum * 0.32, 13, 40)  # masts, yards, shrouds, ropes: darker than what is round them
    front = solid | (thin & (a[..., 0] < 150)) | (lum < 40) & ndimage.binary_dilation(solid, iterations=6)
    lab, _ = ndimage.label(front, np.ones((3, 3)))
    front &= np.bincount(lab.ravel())[lab] > 5
    burns = np.clip((a[..., 0] - a[..., 2] - 45) / 70, 0, 1) * ~front  # the painted fire
    burns[spec["ports"] - y0:] *= 0.5  # the ports go on glowing
    burns = np.maximum(burns, ndimage.gaussian_filter(burns, 2.5) * ~front)
    quiet = a * (1 - burns[..., None]) + burns[..., None] * (np.array([74, 34, 24]) + 0.12 * a)
    return a, front, rails, quiet


def loops(folder, far):
    """name -> (pictures as numbers, palette, where, its kept px)"""
    own = flames(folder)
    for seed, (name, spec) in enumerate(SHIPS.items()):
        a, front, rails, quiet = painted(far, spec)
        grid = ((a.shape[0] + 1) // PX, (a.shape[1] + 1) // PX)
        big = lambda h: h.repeat(PX, 0).repeat(PX, 1)[:a.shape[0], :a.shape[1]]
        y0 = spec["box"][1]
        films = []
        for k in range(COUNT):
            p = quiet.copy()
            soft = np.zeros(grid)
            layers = []
            for n_, (list_, before) in enumerate(((spec["behind"], front), (spec["on_it"], rails & (np.arange(len(a))[:, None] < spec["ports"] - y0)))):
                h = heat(grid, spec["box"][:2], list_, own, k, seed * 2 + n_)
                layers.append((h, before))
                soft = np.maximum(soft, ndimage.gaussian_filter(h, 3))
            glow = np.floor(np.clip(soft * 1.5, 0, 1) * 6) / 6  # the light in the smoke round them, in steps
            lit = ~front & (np.arange(len(a))[:, None] < spec["ports"] - y0)
            p += (big(glow) * lit)[..., None] * (62, 22, 5)
            for h, before in layers:
                n = np.clip((big(h) - 0.2) / 0.72 * len(RAMP), -1, len(RAMP) - 1)
                on = (n >= 0) & ~before
                p[on] = RAMP[n[on].astype(int)]
            films.append(p)
        films = [np.clip(p, 0, 255) for p in films]
        kept = np.any([np.abs(p - a).max(-1) > 5 for p in films], axis=0)
        yield name, films, kept, a, front, quiet


def add(folder, out, first):
    """Packs the loops into `out`; their layers, `first` the painting's corner on the screen"""
    import loops as packer
    far = Image.open(Path(out) / "far.png").convert("RGB")
    x, y = np.arange(300), np.arange(96)[:, None]  # its light on the water and in the smoke low over it: many faint steps, brightest at the hull
    al = np.clip(1 - np.hypot((x - 150) / 150, (y - 20) / np.where(y < 20, 20, 76)), 0, 1) ** 1.4 * 46
    Image.fromarray(np.dstack([np.broadcast_to(np.uint8([240, 122, 48]), (96, 300, 3)), al.astype(np.uint8)]), "RGBA").save(Path(out) / "fire_light.png", optimize=True)
    layers = [{"file": "fire_light.png", "at": [882 + first[0], 418 + first[1]], "parallax": 1.0, "pulse": {"period": 150, "min": 0.4, "max": 0.85, "phase": 0.0}, "blend": "add"}]
    for name, films, kept, *_ in loops(folder, far):
        x0, y0, x1, y1 = SHIPS[name]["box"]
        whole = []
        for p in films:
            im = far.copy()
            im.paste(Image.fromarray(p.round().astype(np.uint8)), (x0, y0))
            whole.append(im)
        on = np.zeros((far.height, far.width), bool)
        on[y0:y1, x0:x1] = kept
        shades = Image.fromarray(np.concatenate([np.asarray(w) for w in whole[::12]]))  # the colours of the fire, not of the still painting
        sheets, palette, at, cell = packer.pack(far, on, whole, colours_of=(shades, np.concatenate([on] * len(whole[::12]))))
        for n, sheet in enumerate(sheets):
            sheet.save(Path(out) / ("%s_%d.png" % (name, n)), optimize=True)
        palette.save(Path(out) / (name + "_palette.png"), optimize=True)
        layers.append({"file": name + "_0.png", "at": [at[0] + first[0], at[1] + first[1]], "parallax": 1.0, "full": False,
                       "loop": {"cell": list(cell), "count": COUNT, "ticks": TICKS, "palette": name + "_palette.png"}})
    return layers


if __name__ == "__main__":
    import json
    for layer in add(sys.argv[1], Path(__file__).resolve().parents[3] / "art/stages/fleet", [-160, -112]):
        print(json.dumps(layer))

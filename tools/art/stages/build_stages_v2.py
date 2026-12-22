"""build_stages_v2.py: stages in the owner's chosen look ("this is th eperspective and feel i want the maps to have":
the direction B title card). Side-on at eye level, a low horizon, a big dusk sky, haze between the layers, and a
platform with 3D volume (its top seen slightly from above, a deep front face) under the flat 2D fighters.

Same format and geometry as tools/art/stages/build_stages.py (docs/handoff/stages-wiring.md); art only, no rule
changes. One difference: the platform's top surface has depth, so main.png starts `lift` px above the collision
line (art y 400) and the fighters stand mid-deck, not on its back edge. stage.json gives that as main's `at`.

Pictures: art/previews/stages_v2/raw/ (Higgsfield, docs/ai_assets.md). Mist and rain tiles: pixelfx (MIT,
art/ui/fx/pixelfx_CREDITS.txt) weather/fog and weather/rain frames from art/previews/ui/pfx/.
Usage: python -B tools/art/stages/build_stages_v2.py <out_root> <ronin_frames_dir>   (out_root: art/stages for real)
"""
import json
import os
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageEnhance, ImageOps

sys.path.insert(0, str(Path(__file__).parent))
import build_swamp as bs  # noqa: E402
import stage_touches as touches  # noqa: E402

ROOT = bs.ROOT
RAW = ROOT / "art/previews/stages_v2/raw"
PFX = ROOT / "art/previews/ui/pfx"
W, H = 960, 540
X0, TOP = bs.MAIN[0] * bs.S, bs.MAIN[1] * bs.S  # 180, 400: the collision line's left end, art px
WIDTH = (bs.MAIN[2] - bs.MAIN[0]) * bs.S  # 600
# name, the far plate's brightness, how far into the deck top the fighters stand (0 back edge, 1 front edge;
# a whole number is art px below the deck's back edge, where the lip finder misses),
# the particle layer (file, from) and its scroll
STAGES = {
    # mood (the owner, on Elden Ring): grand, ancient, deep misty depth, pale gold-grey light; inspiration only
    # the owner, on the title card: "it should look just like this" (the causeway only): the B title plate itself
    "causeway": ("The Drowned Causeway", 1.0, None, ("rain", "pixelfx"), (-0.6, 9.0)),
    "colosseum": ("Colosseum at Sunset", 0.95, 11, ("embers", ROOT / "art/stages/colosseum/embers.png"), (0.15, -0.4)),
    "fjord": ("Frozen Fjord", 0.95, 0.5, ("snow", ROOT / "art/stages/fjord/snow.png"), (-0.3, 0.8)),
    # the old sand and petal tiles drew as dash marks across the sky; pixelfx weather instead
    "temple": ("Temple of the Sun", 0.95, 0.5, ("sand", ("sand", 0.55)), (0.8, 0.15)),
    "castle": ("Castle of Blossoms", 0.95, 0.5, ("petals", ("petals", 0.7)), (-0.3, 0.5)),
    "pyramid": ("Serpent Pyramid", 0.95, 0.5, ("rain", "pixelfx"), (-0.6, 9.0)),  # the old blocky rain "looks wrong"
}


# The owner, on the causeway: "it should go all the way to the edge of the screen", and chose a solid floor to both
# edges (a wider fighting floor: a rule change for Game to wire). Its deck repeats one arch-and-pier unit, edge to edge.
FULL = {"causeway": None}  # its deck is the title plate's, already edge to edge


TONE = {"temple": (0.65, 0.9)}
WEATHER_ALPHA = {"causeway": 0.5, "pyramid": 0.5, "temple": 0.6}  # dark rain and sand read as screen noise (QA style #14)


def geometry(name):
    if name not in FULL:
        return bs.geometry()
    return {"main": [0, 200, 480, 240], "ledges": [], "platforms": []}  # a walk-off: no ledges (core/stage.gd)


def deck_top(a):
    """The rows of the platform's top surface: from its first solid row down to where the front face's lip starts,
    found as the first row after the top whose brightness drops (the lip's shadow)."""
    al = a[..., 3] > 0
    rows = np.where(al.mean(axis=1) > 0.8)[0]
    t = rows[0]
    lum = (a[..., :3].astype(int).sum(axis=2) * al).sum(axis=1) / np.maximum(al.sum(axis=1), 1)
    for y in range(t + 3, t + a.shape[0] // 3):
        if lum[y] < 0.8 * lum[t + 1:y].mean():
            return t, y
    return t, t + a.shape[0] // 8


def platform(name, stand):
    """main.png at true scale, 600 px wide, and its lift above the collision line."""
    a = bs.keyed(RAW / f"{name}_main.png")
    box = Image.fromarray(a).getbbox()
    if name in FULL:  # one unit between pier centres, at the scale the 600 px section had, tiled; a pier at mid-screen
        k = WIDTH / (box[2] - box[0])
        u = Image.fromarray(a[box[1]:box[3], FULL[name][0]:FULL[name][1]])
        u = u.resize((round(u.width * k), round(u.height * k)), Image.BOX)
        row = Image.new("RGBA", (u.width * 6, u.height))
        for i in range(6):
            row.paste(u, (i * u.width, 0))
        a = np.array(row.crop((3 * u.width - W // 2, 0, 3 * u.width + W // 2, u.height)))
        box = (0, 0, W, a.shape[0])
    a = a[box[1]:box[3], box[0]:box[2]]
    im = Image.fromarray(a)
    if name in TONE:  # a platform more saturated than its pale plate, toned toward it (colour, brightness)
        al = im.getchannel("A")
        c, b = TONE[name]
        im = ImageEnhance.Brightness(ImageEnhance.Color(im.convert("RGB")).enhance(c)).enhance(b).convert("RGBA")
        im.putalpha(al)
    w = W if name in FULL else WIDTH
    h = round(im.height * w / im.width)
    im = bs.pixels(im.resize((w, h), Image.BOX), 48)
    t, lip = deck_top(np.array(im))
    lift = t + stand if isinstance(stand, int) else round(t + (lip - t) * stand)
    return im.crop((0, int(t), w, h)), int(lift - t)


def plate(name, bright):
    im = Image.open(RAW / f"{name}_far.png").convert("RGB").resize((W, H), Image.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(bright)
    return im.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")


def frames(name):
    d = PFX / name / "frames"
    return [Image.open(d / f).convert("RGBA") for f in sorted(os.listdir(d)) if f.endswith(".png")]


def fade(im, a):
    im = im.copy()
    im.putalpha(im.getchannel("A").point(lambda v: int(v * a)))
    return im


def mist():
    """A 960-wide band of pixelfx fog: one frame's bank, tiled three times (it wraps at its 320 px)."""
    bank = fade(frames("fog")[0].crop((0, 96, 320, 180)), 0.5)
    out = Image.new("RGBA", (W, bank.height))
    for i in range(3):
        out.alpha_composite(bank, (i * 320, 0))
    return out


def rain():
    """A 960 x 540 tile of pixelfx rain streaks (its falling layer, not its floor), softened."""
    fs = frames("rain")
    out = Image.new("RGBA", (W, H))
    for i in range(3):
        for j in range(5):
            out.alpha_composite(fade(fs[(i * 37 + j * 61) % len(fs)].crop((0, 0, 320, 112)), 0.7), (i * 320, j * 108))
    return out


TITLE_PLATE = ROOT / "art/ui/raw/v2/b_plate.png"  # Higgsfield, docs/ai_assets.md (direction B, figures removed)
PLATE_DECK, PLATE_POSTS = 437, 410  # on the plate at 960 x 540: where the title's fighters stand, the posts' tops


def title_plate():
    """The B title plate raised so its deck meets the collision line (art y 400); the bottom rows it leaves are
    filled with the sea just above them, mirrored. Returns the whole picture and its deck strip (main.png)."""
    im = Image.open(TITLE_PLATE).convert("RGB").resize((W, H), Image.LANCZOS)
    im = im.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    d = PLATE_DECK - TOP
    out = Image.new("RGB", (W, H))
    out.paste(im, (0, -d))
    out.paste(ImageOps.flip(out.crop((0, H - 2 * d, W, H - d))), (0, H - d))
    top = PLATE_POSTS - d
    return out, out.crop((0, top, W, H)).convert("RGBA"), TOP - top


# The owner chose to widen the causeway ("yesfix ALL"): at the walk-off ends a fighter fell out of view where the
# bridge still looked solid. causeway_wide.png (Higgsfield, docs/ai_assets.md) paints the plate out to 21:9, the
# bridge breaking off just past each end of the floor; its sides are toned to the plate, pixelled with the plate's own
# palette, and the plate goes back in its middle unchanged.
WIDE = 128  # art px added on each side (64 world px)
PAD = 150  # where the plate sat in the 1260 x 540 picture sent to be painted


def widen(far):
    """The plate with WIDE px of painted sea, sky and broken bridge on each side; its middle is `far`, pixel for pixel."""
    wide = Image.open(TITLE_PLATE.parent / "causeway_wide.png").convert("RGB").resize((W + 2 * PAD, H), Image.LANCZOS)
    a = np.asarray(wide, dtype=float)
    ref = np.asarray(far, dtype=float)
    mid = a[:, PAD:PAD + W]
    for c in range(3):  # the painter's colours, matched to the plate's (mean and spread per channel)
        a[..., c] = (a[..., c] - mid[..., c].mean()) / max(mid[..., c].std(), 1.0) * ref[..., c].std() + ref[..., c].mean()
    band = 12  # then row by row at each seam: the painted side's edge brought to the plate's edge, easing off outward
    for x0, side, edge in ((PAD - band, slice(0, PAD), slice(0, band)), (PAD + W, slice(PAD + W, W + 2 * PAD), slice(W - band, W))):
        off = ref[:, edge].mean(axis=1) - a[:, x0:x0 + band].mean(axis=1)  # rows x 3
        k = np.ones(15) / 15
        off = np.stack([np.convolve(np.pad(off[:, c], 7, mode="edge"), k, "valid") for c in range(3)], axis=1)
        n = side.stop - side.start
        d = np.arange(n) if side.start > 0 else np.arange(n)[::-1]  # px from the seam
        w = 1.0 - 0.6 * np.clip(d / n, 0, 1)
        a[:, side] += off[:, None, :] * w[None, :, None]
    wide = Image.fromarray(a.clip(0, 255).astype(np.uint8)).crop((PAD - WIDE, 0, PAD + W + WIDE, H))
    pal = far.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    wide = wide.quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    wide.paste(far, (WIDE, 0))
    wide = touches.feather(wide, W)  # no straight line at the two joins (the swarm's stage finding 2)
    assert np.array_equal(np.asarray(wide.crop((WIDE, 0, WIDE + W, H))), np.asarray(far))
    return wide


def scene_plate(name, main, lift):
    """The owner: "remake all maps" (after "this looks wrong use gis for the maps"): each stage is one Higgsfield
    painting with its platform inside it (<name>_scene.png, painted over a guide of far + main). The painter moves the
    platform a little, so find the shift that best lines its edges up with the guide's platform, apply it (rows it
    uncovers are mirrored), and cut main.png from the painting with the platform's own shape."""
    sc = Image.open(RAW / f"{name}_scene.png").convert("RGB").resize((W, H), Image.LANCZOS)
    guide = Image.new("RGB", (W, H))
    guide.paste(Image.open(RAW / f"{name}_far.png").convert("RGB").resize((W, H), Image.LANCZOS))
    guide.paste(main, (X0, TOP - lift), main)
    def edges(im):
        g = np.asarray(im.convert("L"), dtype=float)
        return np.abs(np.diff(g, axis=0))[:, :-1] + np.abs(np.diff(g, axis=1))[:-1]
    eg, es = edges(guide), edges(sc)
    y0, y1 = TOP - lift - 30, min(H - 14, TOP - lift + main.height + 10)  # room for the shifts tried
    ref = eg[y0:y1, X0:X0 + WIDTH]
    best = min(((np.abs(es[y0 - dy:y1 - dy, X0 - dx:X0 + WIDTH - dx] - ref).mean(), dx, dy)
                for dy in range(-12, 61, 2) for dx in range(-16, 17, 4)))
    _, dx, dy = best
    arr = np.asarray(sc)
    ys = np.abs(np.arange(H) - dy)  # rows the shift uncovers at the top: the sky above them, mirrored
    ys = np.where(ys > H - 1, 2 * (H - 1) - ys, ys)
    xs = np.abs(np.arange(W) - dx)
    xs = np.where(xs > W - 1, 2 * (W - 1) - xs, xs)
    far = Image.fromarray(arr[ys][:, xs])
    if dy > 0:  # soften the mirror's seam: blur the uncovered band, fading back to sharp sky below it
        from PIL import ImageFilter
        band = dy + 16
        soft = far.crop((0, 0, W, band)).filter(ImageFilter.GaussianBlur(5))
        ramp = Image.linear_gradient("L").resize((W, band)).point(lambda v: 255 - v)
        far.paste(soft, (0, 0), ramp)
    far = far.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    m = far.crop((X0, TOP - lift, X0 + WIDTH, TOP - lift + main.height)).convert("RGBA")
    m.putalpha(main.getchannel("A"))
    return far, m, (dx, dy)


def specks(im):
    """Only the small specks of a frame: a pixel stays when its 5 x 5 neighbourhood holds at most 3 solid pixels
    (pixelfx snow recoloured to sand keeps its grains and drops its big star-shaped flakes)."""
    a = np.asarray(im).copy()
    on = (a[..., 3] > 0).astype(int)
    p = np.pad(on, 2)
    n = sum(p[y:y + on.shape[0], x:x + on.shape[1]] for y in range(5) for x in range(5))
    a[..., 3] = np.where(n <= 3, a[..., 3], 0)
    return Image.fromarray(a)


def pfx_tile(name, alpha):
    """A 960 x 540 tile of a pixelfx weather render (its falling layer, not the pile on its floor): 3 x 4 crops of
    different frames, faded."""
    fs = frames(name)
    if name == "sand":  # grains a shade darker than the temple's pale sky, so they read against it
        fs = [ImageEnhance.Brightness(specks(f)).enhance(0.62) for f in fs[::25]]
    out = Image.new("RGBA", (W, H))
    for i in range(3):
        for j in range(4):
            if name == "petals" and (i + j) % 2:  # half the tiles: a light drift, not a flurry
                continue
            out.alpha_composite(fade(fs[(i * 37 + j * 61) % len(fs)].crop((0, 0, 320, 135)), alpha), (i * 320, j * 135))
    return out


def build(out_root, name):
    title, bright, stand, (pname, psrc), (sx, sy) = STAGES[name]
    out = Path(out_root) / name
    out.mkdir(parents=True, exist_ok=True)
    if name == "causeway":
        far, main, lift = title_plate()
        far = widen(far)
        main = far.crop((0, TOP - lift, far.width, H)).convert("RGBA")
        far.save(out / "far.png")
    else:
        plate(name, bright).save(out / "far.png")
    if psrc == "pixelfx":
        rain().save(out / f"{pname}.png")
    elif isinstance(psrc, tuple):
        pfx_tile(*psrc).save(out / f"{pname}.png")
    elif psrc == "ash":  # the colosseum's embers, greyed and faded into drifting ash
        e = Image.open(ROOT / "art/stages/colosseum/embers.png").convert("RGBA")
        g = ImageOps.grayscale(e.convert("RGB")).point(lambda v: 150 + v // 3).convert("RGBA")
        g.putalpha(e.getchannel("A").point(lambda v: v * 45 // 100))
        g.save(out / f"{pname}.png")
    else:
        Image.open(psrc).copy().save(out / f"{pname}.png")
    if name != "causeway":
        main, lift = platform(name, stand)
        if (RAW / f"{name}_scene.png").exists():
            far, main, shift = scene_plate(name, main, lift)
            far.save(out / "far.png")
            print(name, "scene shift", shift)
    main.save(out / "main.png")
    if name == "causeway":  # the trial looks: drawn only with view/stage_view.gd's TRIAL_LOOKS on
        touches.haze(far.size).save(out / "haze.png", optimize=True)
    if name in touches.MIST:
        touches.tinted(Image.open(ROOT / "art/stages/swamp/mist.png"), touches.MIST[name][0]).save(out / "mist.png", optimize=True)
    man = {"_note": "Made by tools/art/stages/build_stages_v2.py in the owner's chosen look (the direction B title card). "
                    "Same format as the other stages; main.png starts `lift` px above the collision line, so its `at` y "
                    "is 400 - lift. Mist and particle tiles scroll and wrap as in docs/handoff/stages-wiring.md.",
           "name": title, "thumb": "thumb.png", "size": [W, H], "geometry": geometry(name),
           "layers": [{"file": "far.png", "at": [0, 0], "parallax": 0.1},
                      {"file": f"{pname}.png", "at": [0, 0], "parallax": 0.8, "scroll": sx, "scroll_y": sy,
                       **({"alpha": WEATHER_ALPHA[name]} if name in WEATHER_ALPHA else {})},
                      {"file": "main.png", "at": [-WIDE if name == "causeway" else 0 if name in FULL else X0, TOP - lift],
                       "parallax": 1.0}],
           "lift": lift}
    if name == "causeway":
        man["layers"][0]["at"] = [-WIDE, 0]
        man["wide"] = {"art_px_each_side": WIDE, "note": "far and main reach WIDE art px past both screen edges; the "
                       "floor (geometry.main) is unchanged and the bridge breaks off just past its ends"}
    man["layers"] = touches.trial_layers(name, man["layers"])
    if name in LIGHTS:  # the fighters' light on this map (fable-refine's values, approved: "Yes, wire it")
        man["light"] = LIGHTS[name]
    (out / "stage.json").write_text(json.dumps(man, indent=1), encoding="utf-8")
    thumb(scene(out, man, 0)).save(out / "thumb.png")
    return out, man


LIGHTS = json.loads((Path(__file__).parent / "fighter_lights.json").read_text(encoding="utf-8"))


def thumb(im):
    """The select's 160 x 90 tile: the platform and the landmark behind it (the middle of the picture), at the
    painting's own light (the owner: "not brighter")."""
    return im.convert("RGB").crop((140, 110, 820, 492)).resize((160, 90), Image.LANCZOS)


def scene(out, man, t, fighters=None):
    """The stage at game frame t as the view draws it (layers in order; scrolling tiles wrap)."""
    im = Image.new("RGBA", (W, H))
    for L in man["layers"]:
        if L.get("trial"):
            continue
        src = Image.open(out / L["file"]).convert("RGBA")
        x, y = L["at"]
        if "scroll" in L:
            dx, dy = round(L.get("scroll", 0) * t) % src.width, round(L.get("scroll_y", 0) * t) % src.height
            for ox in (dx - src.width, dx):
                for oy in ((dy - src.height, dy) if "scroll_y" in L else (0,)):
                    im.alpha_composite(src, (x + ox, y + oy))
        else:
            im.alpha_composite(src, (x, y))
        if L["file"] == "main.png" and fighters:
            for img, (fx, fy) in fighters(t):
                im.alpha_composite(img, (fx, fy))
    return im


def fighter(dir_, name, flip=False):
    meta = json.loads((Path(dir_) / f"{name}.json").read_text(encoding="utf-8"))
    a, (cw, ch) = meta["anims"]["idle"], meta["cell"]
    sheet = Image.open(Path(dir_) / a["png"]).convert("RGBA")
    cells = [sheet.crop((cw * i, 0, cw * i + cw, ch)) for i in range(a["frames"])]
    if flip:
        cells = [ImageOps.mirror(c) for c in cells]
    ax = cw - meta["anchor"][0] if flip else meta["anchor"][0]
    seq = [cells[max(i for i, s in enumerate(a["at"]) if s <= f)] for f in range(a["len"])]
    return seq, (ax, meta["anchor"][1])


def sample(out, man, ronin_dir, notes):
    g, ga = fighter(ROOT / "art/frames/gladiator", "gladiator")
    r, ra = fighter(ronin_dir, "ronin", flip=True)
    feet = TOP

    def both(t):
        return [(g[t % len(g)], (390 - ga[0], feet - ga[1])), (r[(t + 23) % len(r)], (570 - ra[0], feet - ra[1]))]

    shots = [scene(out, man, t, both).convert("RGB") for t in range(0, 150, 2)]  # 2.5 s at 30 fps
    shots[0].save(Path(notes) / f"stage_{out.name}.png")
    shots[0].save(Path(notes) / f"stage_{out.name}.gif", save_all=True, append_images=shots[1:], duration=33, loop=0,
                  optimize=True)


if __name__ == "__main__":
    root, ronin = sys.argv[1], sys.argv[2]
    notes = sys.argv[3] if len(sys.argv) > 3 else root
    for n in STAGES:
        o, m = build(root, n)
        assert m["geometry"]["main"] == ([0, 200, 480, 240] if n in FULL else [90, 200, 390, 240]) and m["lift"] >= 0, m
        sample(o, m, ronin, notes)
        print(n, "lift", m["lift"], "main", Image.open(o / "main.png").size)

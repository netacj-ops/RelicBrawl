"""build_swamp.py: art/stages/swamp/ from Higgsfield pictures (docs/ai_assets.md), fitted to core/stage.gd.

Stage art is in art px: 2 a world px (the view shows the 480x270 world at 960x540). The main slab's body is
resized to the solid rectangle exactly; a thin platform's top row is on its line. Also writes the sample stills,
with and without the collision boxes. Run: python -B tools/art/stages/build_swamp.py
"""
import json
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

ROOT = pathlib.Path(__file__).resolve().parents[3]
RAW, OUT, PREV = ROOT / "art/previews/stages/swamp/raw", ROOT / "art/stages/swamp", ROOT / "art/previews/stages/swamp"
S = 2                                               # art px a world px
MAIN = (90, 200, 390, 240)                          # core/stage.gd: the solid platform, world px
THIN = []      # (left, right, top); the owner: "also no more platforms" (beam.png stays in raw/, unused)
LIP = 4                                             # the slab's top rows, art px: its lit stone edge
THICK = 12                                         # a thin platform's drawn thickness, art px (it has no depth in the sim)


def keyed(name):
    """The picture with its magenta background made transparent."""
    a = np.array(Image.open(RAW / name if isinstance(name, str) else name).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    alpha = ~((r - g > 45) & (b - g > 45))        # magenta and its purple fringe; no stone, moss or glow is that
    return np.dstack([a, alpha * 255]).astype(np.uint8)


def body(a):
    """(left, top, right, bottom) of the piece's solid body: the rows nine tenths covered, the columns half."""
    al = a[..., 3] > 0
    box = Image.fromarray(a).getbbox()
    rows = np.where(al[:, box[0]:box[2]].mean(axis=1) > 0.9)[0]      # 0.9: chains and banners under a slab pass 0.5
    cols = np.where(al[rows[0]:rows[-1] + 1].mean(axis=0) > 0.5)[0]
    return cols[0], rows[0], cols[-1] + 1, rows[-1] + 1


def pixels(im, colours):
    """Hard alpha and a small palette."""
    al = im.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    q = im.convert("RGB").quantize(colours, dither=Image.Dither.NONE).convert("RGB")
    q.putalpha(al)
    return q


SLAB = "slab_b.png"            # the main platform's picture; `options` tries slab_a, slab_b, slab_c


def layer(name, width, colours, dark=1.0, tint=None):
    """A keyed picture at `width` art px wide, darkened, with hard alpha and a small palette. tint = (dark colour,
    light colour): its greys mapped onto that ramp (the mid trees came out purple from the magenta key)."""
    from PIL import ImageOps
    im = Image.fromarray(keyed(name))
    im = im.resize((width, round(im.height * width / im.width)), Image.BOX)
    rgb = im.convert("RGB")
    if tint:
        rgb = ImageOps.colorize(ImageOps.autocontrast(rgb.convert("L")), tint[0], tint[1])
    rgb = ImageEnhance.Brightness(rgb).enhance(dark)
    rgb.putalpha(im.getchannel("A"))
    return pixels(rgb, colours)


def fitted(slab):
    """The main platform from its picture (a file name in RAW, or a path): the body resized to the solid rectangle
    exactly, what hangs under it kept. Asserts the fit: a full top row, the body filling the box."""
    a = keyed(slab)
    l, t, r_, b = body(a)
    assert (a[t:b, l:r_, 3] > 0).mean() > 0.93, slab                  # a slab-shaped body, before its ends are squared
    for row in a[t:b, l:r_]:                                          # square the ends (a slab drawn with slanted
        on = np.where(row[:, 3] > 0)[0]                               # corners would leave the ledge points in the air)
        row[:on[0]], row[on[-1] + 1:] = row[on[0]], row[on[-1]]
    tw, th = (MAIN[2] - MAIN[0]) * S, (MAIN[3] - MAIN[1]) * S
    below = a.shape[0] - b
    im = Image.fromarray(a).crop((l, t, r_, a.shape[0])).resize((tw, th + round(below * th / (b - t))), Image.BOX)
    main = pixels(im, 32)
    main = main.crop((0, 0, tw, main.getbbox()[3]))
    m = np.array(main)[..., 3] > 0
    assert main.width == tw and m[0].mean() > 0.97 and m[:th].mean() > 0.97, (slab, m[0].mean(), m[:th].mean())
    return main


def geometry():
    """core/stage.gd's layout in world px, carried in each stage.json so later stages can differ."""
    return {"main": list(MAIN), "ledges": [[MAIN[0], MAIN[1]], [MAIN[2], MAIN[1]]], "platforms": [list(t) for t in THIN]}


def build(slab=None):
    OUT.mkdir(parents=True, exist_ok=True)
    W, H = 480 * S, 270 * S
    rng = np.random.default_rng(7)
    far = Image.open(RAW / "far.png").convert("RGB")
    w = far.height * 16 // 9
    far = far.crop(((far.width - w) // 2, 0, (far.width - w) // 2 + w, far.height)).resize((W, H), Image.BOX)
    far = ImageEnhance.Brightness(far).enhance(0.95).quantize(40, dither=Image.Dither.NONE).convert("RGB")
    far.save(OUT / "far.png")
    WIDE = W + 96                                   # the mid and near layers have 48 art px to spare each side
    mid = layer("mid.png", WIDE, 8, 1.0, tint=((38, 54, 54), (78, 100, 94)))
    mid = mid.crop((0, mid.getbbox()[1], WIDE, mid.getbbox()[3]))
    mid.save(OUT / "mid.png")
    near = layer("near.png", WIDE, 24, 0.5)
    near.save(OUT / "near.png")
    # mist, code-drawn: three alpha steps of smooth noise in a strip that tiles sideways
    n = rng.random((6, 24))
    n = np.concatenate([n, n[:, :1]], axis=1)
    m = np.array(Image.fromarray((n * 255).astype(np.uint8)).resize((W + W // 24, 96), Image.BICUBIC))[:, :W] / 255.0
    m = m * np.sin(np.linspace(0, np.pi, 96))[:, None]                  # thin at its top and bottom
    alpha = np.select([m > 0.62, m > 0.5, m > 0.4], [110, 70, 36], 0).astype(np.uint8)
    mist = np.zeros((96, W, 4), np.uint8)
    mist[..., :3], mist[..., 3] = (150, 170, 160), alpha
    Image.fromarray(mist).save(OUT / "mist.png")
    # fireflies, code-drawn: two sets that glow in turn, kept off the platform's top and the fighters' ground
    for k in range(2):
        f = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(f)
        for _ in range(9):
            x, y = int(rng.integers(40, W - 40)), int(rng.integers(120, 380))
            d.rectangle((x - 2, y - 2, x + 3, y + 3), fill=(190, 220, 90, 60))
            d.rectangle((x, y, x + 1, y + 1), fill=(230, 245, 150, 255))
        f.save(OUT / f"fireflies{k}.png")

    main = fitted(slab or SLAB)
    tw, th = main.width, (MAIN[3] - MAIN[1]) * S
    main.save(OUT / "main.png")
    glow(main).save(OUT / "main_glow.png")

    x0, y0 = MAIN[0] * S, MAIN[1] * S
    man = {"_note": "The swamp stage. Layers in draw order, all behind the fighters and the effects. `at` is art px "
                    "on the 960x540 view (2 a world px). `parallax` is the share of a camera move the layer follows "
                    "(1 = fixed to the stage; the view has no camera yet, mid and near have 48 px to spare each "
                    "side). `scroll` is art px a game frame sideways, wrapping. `pulse` is the layer's alpha as "
                    "min + (max - min) * (0.5 + 0.5 * sin(2 pi (frame / period + phase))). Made by "
                    "tools/art/stages/build_swamp.py from Higgsfield pictures (docs/ai_assets.md); the mist and the "
                    "fireflies are drawn by that script. `name` and `thumb` (160x90) are for stage select; `geometry` "
                    "is core/stage.gd's layout in world px.",
           "name": "Glowroot Swamp", "thumb": "thumb.png", "size": [W, H],
           "geometry": geometry(),
           "layers": [
               {"file": "far.png", "at": [0, 0], "parallax": 0.1},
               {"file": "mid.png", "at": [-48, 392 - mid.height], "parallax": 0.3},
               {"file": "mist.png", "at": [0, 330], "parallax": 0.4, "scroll": 0.15},
               {"file": "near.png", "at": [-48, H - near.height], "parallax": 0.6},
               {"file": "fireflies0.png", "at": [0, 0], "parallax": 0.8, "pulse": {"period": 150, "min": 0.0, "max": 1.0, "phase": 0.0}},
               {"file": "fireflies1.png", "at": [0, 0], "parallax": 0.8, "pulse": {"period": 190, "min": 0.0, "max": 1.0, "phase": 0.5}},
               {"file": "main.png", "at": [x0, y0], "parallax": 1.0},
               {"file": "main_glow.png", "at": [x0, y0], "parallax": 1.0, "pulse": {"period": 120, "min": 0.0, "max": 0.9, "phase": 0.0}, "blend": "add"}]}
    (OUT / "stage.json").write_text(json.dumps(man, indent=1), encoding="utf-8")
    stage(man, 30).convert("RGB").resize((160, 90), Image.LANCZOS).save(OUT / "thumb.png")      # for stage select
    # the fit itself: the slab's top row is full and the body fills the solid rectangle's width
    m = np.array(main)[..., 3] > 0
    assert main.width == tw and m[0].mean() > 0.97 and m[:th].mean() > 0.97, (m[0].mean(), m[:th].mean())
    return man


def glow(main):
    """The mushrooms' light alone, to pulse over main.png (added). Not the slab's pale top lip: it is stone, and the
    glow added on it made a pure white line along the whole platform (QA style audit #16)."""
    g = np.array(main).astype(int)
    lit = (g[..., 1] > 140) & (g[..., 2] > 100) & (g[..., 0] < g[..., 1] - 40) & (g[..., 3] > 0)
    lit[:LIP] = False
    out = np.zeros_like(g)
    out[lit] = g[lit]
    return Image.fromarray(out.astype(np.uint8))


def stage(man, t=0, out=None):
    """The stage's layers at game frame t, as the manifest says to draw them (from folder `out`, the swamp's if none)."""
    img = Image.new("RGBA", tuple(man["size"]))
    for L in man["layers"]:
        im = Image.open((out or OUT) / L["file"]).convert("RGBA")
        if "scroll" in L or "scroll_y" in L:
            shift = (round(L.get("scroll_y", 0) * t) % im.height, round(L.get("scroll", 0) * t) % im.width)
            im = Image.fromarray(np.roll(np.array(im), shift, axis=(0, 1)))
        if "pulse" in L:
            p = L["pulse"]
            k = p["min"] + (p["max"] - p["min"]) * (0.5 + 0.5 * np.sin(2 * np.pi * (t / p["period"] + p["phase"])))
            im.putalpha(im.getchannel("A").point(lambda v: int(v * k)))
        if L.get("blend") == "add":
            a = np.array(img).astype(int)
            b = np.array(im).astype(int)
            x, y = L["at"]
            reg = a[y:y + b.shape[0], x:x + b.shape[1]]
            reg[..., :3] = np.minimum(255, reg[..., :3] + b[..., :3] * b[..., 3:] // 255)
            img = Image.fromarray(a.astype(np.uint8))
        else:
            img.alpha_composite(im, (max(0, L["at"][0]), max(0, L["at"][1])),
                                (max(0, -L["at"][0]), max(0, -L["at"][1])))
    return img


def sample(man, tag=""):
    """The stage with the Gladiator on the main platform's two outer spawn points; then the same with
    core/stage.gd's boxes drawn over it."""
    img = stage(man, 30)
    glad = Image.open(ROOT / "art/frames/gladiator/idle.png").convert("RGBA").crop((0, 0, 192, 160))
    for (x, y), flip in (((150, 200), False), ((330, 200), True)):
        g = glad.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else glad
        img.alpha_composite(g, (x * S - 96, y * S - 144))
    img.convert("RGB").save(PREV / f"swamp_sample{tag}.png")
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = (v * S for v in MAIN)
    d.rectangle((x0, y0, x1 - 1, y1 - 1), outline=(255, 60, 60, 255))
    for x0, x1, y in THIN:
        d.line((x0 * S, y * S, x1 * S - 1, y * S), fill=(255, 230, 0, 255))
    for x in (MAIN[0], MAIN[2]):                                        # the ledges
        d.ellipse((x * S - 4, MAIN[1] * S - 4, x * S + 4, MAIN[1] * S + 4), outline=(0, 255, 255, 255))
    img.convert("RGB").save(PREV / f"swamp_sample{tag}_overlay.png")
    print(f"swamp_sample{tag}.png and _overlay")


def fight(man, n=170):
    """A preview only, staged by hand (not the sim): he dashes and runs in, a forward smash, the other is hit and
    sent flying, with the game's effect sheets. Every second game frame, 30 a second."""
    G, FXD = ROOT / "art/frames/gladiator", ROOT / "art/fx"
    gm = json.loads((G / "gladiator.json").read_text(encoding="utf-8"))["anims"]
    fm = json.loads((FXD / "fx.json").read_text(encoding="utf-8"))["fx"]
    strips = {}

    def glad(anim, f, x, y, flip, img):
        m = gm[anim]
        f = f % m["len"] if anim in ("idle", "run", "fall", "tumble") else min(f, m["len"] - 1)
        i = max(k for k, t in enumerate(m["at"]) if t <= f)
        st = strips.setdefault(anim, Image.open(G / f"{anim}.png").convert("RGBA"))
        c = st.crop((192 * i, 0, 192 * i + 192, 160))
        img.alpha_composite(c.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else c,
                            (round(x * S) - 96, round(y * S) - 144))

    def fx(name, age, x, y, img, flip=False):
        m = fm[name]
        i = age // m["ticks"]
        if 0 <= age and i < m["frames"]:
            w, h = m["cell"]
            c = Image.open(FXD / m["file"]).convert("RGBA").crop((w * i, 0, w * i + w, h))
            ax = m["anchor"][0]
            if flip:
                c, ax = c.transpose(Image.Transpose.FLIP_LEFT_RIGHT), w - 1 - ax
            x, y = round(x * S) - ax, round(y * S) - m["anchor"][1]
            img.alpha_composite(c, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))

    DASH, RUN, HIT = 20, 30, 67 + 14                # he starts, the run starts, the smash's first active frame
    frames = []
    for t in range(0, n, 2):
        img = stage(man, t)
        x1 = 150 + (0 if t < DASH else 4.05 * min(t - DASH, 10) + 3.68 * max(0, min(t, 67) - RUN))
        if t < DASH:
            glad("idle", t, x1, 200, False, img)
        elif t < RUN:
            glad("dash", t - DASH, x1, 200, False, img)
        elif t < 67:
            glad("run", t - RUN, x1, 200, False, img)
        elif t < 67 + 46:
            glad("fsmash", t - 67, x1, 200, False, img)
        else:
            glad("idle", t, x1, 200, False, img)
        k = t - HIT
        if k < 0:
            glad("idle", t, 362, 200, True, img)
        elif k < 8:                                 # hitlag: he holds the hit drawing
            glad("hit", 2, 362, 200, True, img)
        else:
            k -= 8
            glad("tumble", k, 362 + 5.2 * k, 200 - 3.4 * k + 0.02 * k * k, True, img)
        fx("dash_dust", t - DASH, 147, 200, img)
        fx("hit_strong", t - HIT, 348, 178, img)
        fx("ko_burst", t - HIT - 8 - 26, 480, 110, img, flip=True)
        frames.append(img.convert("RGB"))
    pal = frames[40].quantize(200, dither=Image.Dither.NONE)
    frames = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(PREV / "swamp_fight.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)
    print(f"swamp_fight.gif: {len(frames)} frames")


def options():
    """The three platform options one under another, plain and with the boxes, for the owner's pick."""
    for kind in ("", "_overlay"):
        ims = []
        for k in "abc":
            sample(build(f"slab_{k}.png"), f"_{k}")
            im = Image.open(PREV / f"swamp_sample_{k}{kind}.png").crop((60, 300, 900, 540))
            ImageDraw.Draw(im).text((8, 6), f"option {k.upper()}", fill=(255, 255, 255))
            ims.append(im)
        out = Image.new("RGB", (840, 240 * 3))
        for i, im in enumerate(ims):
            out.paste(im, (0, 240 * i))
        out.save(PREV / f"swamp_platform_options{kind}.png")


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["options"]:
        options()
    elif sys.argv[1:] == ["glow"]:  # main_glow.png again from today's main.png (the raw pictures need not be here)
        glow(Image.open(OUT / "main.png").convert("RGBA")).save(OUT / "main_glow.png")
    else:
        man = build()
        sample(man)
        fight(man)

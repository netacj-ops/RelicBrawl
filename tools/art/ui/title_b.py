"""Direction B, polished (the owner's pick, "two warriors one causeway"): the title card and the menu, with motion.

At the game's own pixel size, 1 art px per screen px on 960 x 540, like the fighters and stages:
- the plate: Higgsfield's causeway with its drawn figures removed (docs/ai_assets.md), cut to 64 colours;
- the two warriors: the game's real idle animations (art/frames/gladiator, art/frames/ronin) at game scale and timing;
- the weather and UI effects: pixelfx (MIT, CREDITS.txt), rendered by agent-sprite-forge fx_pixelfx.py into
  art/previews/ui/pfx/<name>/: weather/rain (its falling streaks, tiled), weather/fog (a bank over the sea),
  a soft swell of light in the far clouds (no bolt), and nothing else: the owner asked for "more subtle", so the focus spark,
  the confirm star and the blinds were cut for a gliding bar, a soft brighten and a short fade, recoloured to art/ui/palettes/.
Type: Cinzel and Alegreya (OFL, art/ui/fonts/). The fighters are graded into the dusk (grade()).

Usage: python tools/art/ui/title_b.py <out_dir> <ronin_frames_dir>
"""
import json
import math
import os
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[3]
PFX = ROOT / "art/previews/ui/pfx"
W, H, FPS = 960, 540, 25
DECK = 437  # the causeway's walking surface on the plate
PARCH, MUTED, BRONZE = (226, 216, 194), (160, 150, 136), (214, 172, 96)
FONTS = ROOT / "art/ui/fonts"  # OFL, licences beside them


def head(size, weight="Regular"):
    """Cinzel, the name and headings."""
    f = ImageFont.truetype(str(FONTS / "cinzel/Cinzel.ttf"), size)
    f.set_variation_by_name(weight)
    return f


def body(size):
    """Alegreya, menus and text."""
    return ImageFont.truetype(str(FONTS / "alegreya/Alegreya.ttf"), size)


def grade(cell):
    """The fighters into the dusk: a third less colour, a soft mauve multiply, alpha kept, the same every frame."""
    a = cell.getchannel("A")
    rgb = ImageEnhance.Color(cell.convert("RGB")).enhance(0.7)
    r, g, b = rgb.split()
    rgb = Image.merge("RGB", (r.point(lambda v: int(v * 0.86)), g.point(lambda v: int(v * 0.8)),
                              b.point(lambda v: int(v * 0.88))))
    rgb.putalpha(a)
    return rgb


def pfx(name, crop=None):
    d = PFX / name / "frames"
    out = []
    for f in sorted(os.listdir(d)):
        im = Image.open(d / f).convert("RGBA")
        out.append(im.crop(crop) if crop else im)
    return out


def fighter(dir_, name):
    """The idle animation as one image per game frame (60 a second), with its feet anchor."""
    meta = json.loads((Path(dir_) / f"{name}.json").read_text(encoding="utf-8"))
    a, (cw, ch) = meta["anims"]["idle"], meta["cell"]
    sheet = Image.open(Path(dir_) / a["png"]).convert("RGBA")
    cells = [grade(sheet.crop((cw * i, 0, cw * i + cw, ch))) for i in range(a["frames"])]
    per_frame = [cells[max(i for i, t in enumerate(a["at"]) if t <= f)] for f in range(a["len"])]
    return per_frame, meta["anchor"]


def plate(path, dim=1.0):
    im = Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS)
    if dim != 1.0:
        im = im.point(lambda v: int(v * dim))
    return im.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")


def faded(im, a):
    if a >= 1.0:
        return im
    im = im.copy()
    im.putalpha(im.getchannel("A").point(lambda v: int(v * a)))
    return im


def spaced(d, centre, s, f, fill, track):
    widths = [d.textlength(c, font=f) for c in s]
    x = centre[0] - (sum(widths) + track * (len(s) - 1)) / 2
    for c, w in zip(s, widths):
        d.text((x + 1, centre[1] + 2), c, font=f, fill=(10, 8, 12, fill[3] if len(fill) > 3 else 255), anchor="lm")
        d.text((x, centre[1]), c, font=f, fill=fill, anchor="lm")
        x += w + track


class Scene:
    def __init__(self, ronin_dir):
        self.plate = plate(ROOT / "art/ui/raw/v2/b_plate.png")
        self.sky = Image.new("RGBA", (W, H), (0, 0, 0, 0))  # the cloud light a far strike throws
        g = Image.linear_gradient("L").resize((W, H)).point(lambda v: 0 if v > 170 else int(110 * (1 - v / 170)))
        self.sky = Image.merge("RGBA", (Image.new("L", (W, H), 200), Image.new("L", (W, H), 190),
                                        Image.new("L", (W, H), 230), g))
        self.rain = pfx("rain", (0, 0, 320, 112))
        self.fog = pfx("fog", (0, 96, 320, 180))
        storm = pfx("storm")
        self.bolts = [self.bolt_only(storm[k]) for k in (75, 76, 77, 79, 81, 83)]
        self.glad, self.glad_at = fighter(ROOT / "art/frames/gladiator", "gladiator")
        r, ra = fighter(ronin_dir, "ronin")
        self.ronin = [ImageOps.mirror(c) for c in r]
        self.ronin_at = (r[0].width - ra[0], ra[1])  # the anchor, mirrored

    @staticmethod
    def bolt_only(frame):
        """The storm frame's bolt: its bright blue-white pixels, recoloured pale violet and dimmed (far away)."""
        px = frame.load()
        out = Image.new("RGBA", frame.size, (0, 0, 0, 0))
        po = out.load()
        for y in range(frame.height - 14):  # not the splash on its floor
            for x in range(frame.width):
                r, g, b, a = px[x, y]
                if a and b > 200 and r > 90 and g > 140:
                    v = (r + g + b) // 3
                    po[x, y] = (min(255, v + 20), min(255, v + 10), 255, 120)
        return Scene.largest(out)

    @staticmethod
    def largest(im):
        """Only the biggest 8-connected shape (the bolt; the storm's own rain streaks go)."""
        a = im.getchannel("A").load()
        w, h = im.size
        seen, best = set(), []
        for y in range(h):
            for x in range(w):
                if a[x, y] and (x, y) not in seen:
                    comp, stack = [], [(x, y)]
                    seen.add((x, y))
                    while stack:
                        cx, cy = stack.pop()
                        comp.append((cx, cy))
                        for dx in (-1, 0, 1):
                            for dy in (-1, 0, 1):
                                n = (cx + dx, cy + dy)
                                if 0 <= n[0] < w and 0 <= n[1] < h and n not in seen and a[n]:
                                    seen.add(n)
                                    stack.append(n)
                    if len(comp) > len(best):
                        best = comp
        out = Image.new("RGBA", im.size, (0, 0, 0, 0))
        src, dst = im.load(), out.load()
        for p in best:
            dst[p] = src[p]
        return out.crop(out.getbbox()) if out.getbbox() else out

    def world(self, t, rain_alpha=0.3):
        """Plate, a soft glow in the far clouds, fog, the two warriors and the rain at GIF frame t. Quiet: the owner
        found the first cut "to much is going on more subtle"."""
        im = self.plate.copy()
        k = t - 45  # one soft swell of light inside the far clouds, no bolt; it never reaches the fighters
        if 0 <= k < 20:
            im.alpha_composite(faded(self.sky, 0.22 * math.sin(math.pi * k / 20)))
        fog = self.fog[(t // 2) % len(self.fog)]  # a quarter of the speed it had
        for i in range(3):
            im.alpha_composite(faded(fog, 0.22), (i * 320, 330))
        f = t * 60 // FPS  # game frames
        g = self.glad[f % len(self.glad)]
        im.alpha_composite(g, (300 - self.glad_at[0], DECK - self.glad_at[1]))
        r = self.ronin[(f + 23) % len(self.ronin)]
        im.alpha_composite(r, (660 - self.ronin_at[0], DECK - self.ronin_at[1]))
        for i in range(3):  # sparse: every other tile of the rain, fainter
            for j in range(5):
                if (i + j) % 2 == 0:
                    drop = self.rain[(t + i * 37 + j * 61) % len(self.rain)]
                    im.alpha_composite(faded(drop, rain_alpha), (i * 320, j * 112))
        return im

    def title(self, t):
        im = self.world(t)
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.fontmode = "1"
        y = 112
        spaced(d, (W / 2, y), "BLOODLINES", head(60, "Bold"), PARCH + (255,), 10)
        spaced(d, (W / 2, y + 52), "THE TEMPEST", head(18), MUTED + (255,), 9)
        for side in (-1, 1):
            x0 = W / 2 + side * 140
            d.line((x0, y + 52, x0 + side * 70, y + 52), fill=MUTED, width=1)
        a = int(255 * (0.8 + 0.2 * math.cos(t / FPS * math.tau / 2.4)))  # PRESS START breathes gently, 2.4 s
        if a > 20:
            spaced(d, (W / 2, 500), "PRESS START", head(16), PARCH + (a,), 5)
        im.alpha_composite(layer)
        return im


class Menu:
    ITEMS = ["Local play", "Host online", "Join with code", "Controls"]

    def __init__(self, scene):
        self.scene = scene
        self.bg = plate(ROOT / "art/ui/raw/v2/b_menu.png", 0.85)
        band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(band).rectangle((0, 0, 330, H), fill=(8, 8, 12, 160))
        self.bg.alpha_composite(band)

    def draw(self, t, bar_y, focus, flash=0.0):
        im = self.bg.copy()
        for i in range(2):  # the same rain, lighter, over the menu's own causeway (not on the band)
            for j in range(5):
                if (i + j) % 2 == 0:
                    drop = self.scene.rain[(t + i * 37 + j * 61) % len(self.scene.rain)]
                    im.alpha_composite(faded(drop, 0.25), (330 + i * 320, j * 112))
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.fontmode = "1"
        spaced(d, (165, 70), "BLOODLINES", head(27, "Bold"), PARCH + (255,), 5)
        spaced(d, (165, 98), "THE TEMPEST", head(11), MUTED + (255,), 5)
        y0 = round(bar_y)
        d.rectangle((40, y0 - 17, 290, y0 + 17), fill=(226, 216, 194, int(30 + 90 * flash)))
        d.rectangle((40, y0 - 17, 290, y0 + 17), outline=BRONZE)
        d.polygon([(52, y0 - 5), (60, y0), (52, y0 + 5)], fill=BRONZE)
        f = body(22)
        for n, s in enumerate(self.ITEMS):
            d.text((72, 190 + n * 44), s, font=f, fill=PARCH if n == focus else MUTED, anchor="lm")
        im.alpha_composite(layer)
        return im

    def frames(self, title_last):
        shots = []
        ys = [190 + n * 44 for n in range(4)]
        for k in range(8):  # the dissolve from the title into the menu, at double speed
            shots.append(self.blend(title_last, self.draw(k, ys[0], 0), k / 8))
        for t in range(10):
            shots.append(self.draw(t, ys[0], 0))
        for step in range(1, 3):  # focus moves down twice: the bar glides over 5 frames, nothing else
            a, b = ys[step - 1], ys[step]
            for k in range(16):
                u = min(k / 5, 1.0)
                ease = 1 - (1 - u) ** 3
                shots.append(self.draw(10 + step * 16 + k, a + (b - a) * ease, step if k >= 2 else step - 1))
        for k in range(12):  # confirm on Join with code: the bar brightens a little and settles
            shots.append(self.draw(44 + k, ys[2], 2, 0.4 * max(0.0, 1 - k / 8)))
        last = shots[-1]
        black = Image.new("RGBA", (W, H), (8, 7, 10, 255))
        for k in range(1, 11):  # a short fade out to the next screen, 0.4 s
            shots.append(Image.blend(last, black, k / 10))
        shots += [black] * 6
        return shots

    @staticmethod
    def blend(a, b, u):
        return Image.blend(a, b, u)


def save(shots, path):
    rgb = [s.convert("RGB") for s in shots]
    rgb[0].save(path, save_all=True, append_images=rgb[1:], duration=1000 // FPS, loop=0, optimize=True)
    print(path.name, len(rgb), "frames")


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    sc = Scene(sys.argv[2])
    title = [sc.title(t) for t in range(100)]  # 4 s
    title[0].convert("RGB").save(out / "b_title.png")
    title[42].convert("RGB").save(out / "b_title_strike.png")
    save(title, out / "b_title_motion.gif")
    m = Menu(sc)
    shots = m.frames(title[-1])
    shots[20].convert("RGB").save(out / "b_menu.png")
    save(shots, out / "b_menu_motion.gif")


if __name__ == "__main__":
    main()

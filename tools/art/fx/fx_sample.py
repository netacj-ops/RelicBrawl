"""fx_sample.py: the owner's sample for the effects upgrade, art/previews/fx/v2/fx_sample.gif.

Left: the game's effects now (art/fx/). Right: the new 9-drawing sheets (art/previews/fx/v2/px/, not in the game
yet) and the Ronin's slash arcs (art/fx/ronin/). Staged by hand on the swamp, not run in the sim: positions and
frames follow the moves' own active frames. Run: python -B tools/art/fx/fx_sample.py
"""
import json
import pathlib
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/art/stages"))
import build_swamp as bs

V2 = ROOT / "art/previews/fx/v2"
NEW_TICKS = 2                      # 7 drawings x 2 = 14 game frames (the old sheets: 4 x 3 = 12)
# the drawings kept of each 9: the speck-only tails go (softer, shorter); the strong hit also loses its second, larger
# white disc, so the pop is one drawing (the owner: "more refined nice but subtle")
KEEP = {"hit_strong": [0, 2, 3, 4, 5, 6, 7], "hit_medium": [1, 2, 3, 4, 5, 6, 7], "shield_ring": [0, 1, 2, 3, 4, 5, 6],
        "land_dust": [0, 1, 2, 3, 4, 5, 6]}
TRAIL = ((150, 170, 190), (235, 240, 245))   # strips.py's baked slash colours, left out of the NEW Ronin


def lone(a):
    """Clears pixels with no opaque 4-neighbour: the stray specks."""
    o = a[..., 3] > 0
    p = np.pad(o, 1)
    n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    a[o & ~n] = 0
    return a
P2 = (64, 112, 217)                # PLAYER_COLOURS[1], the shield's tint


def old_fx():
    man = json.loads((ROOT / "art/fx/fx.json").read_text(encoding="utf-8"))["fx"]
    return {n: (Image.open(ROOT / "art/fx" / m["file"]).convert("RGBA"), m["cell"], m["frames"], m["ticks"], m["anchor"])
            for n, m in man.items()}


PFX = ROOT / "art/previews/fx/pfx"
# pixelfx (MIT) frames at its 30 fps = 2 game frames each; kept up to where only faint specks are left
CUT = {"hit_medium": 12, "hit_strong": 18, "shield_ring": 20, "land_dust": 26}


def new_fx():
    """pixelfx's renders (tools/art/fx/build_pfx.py's sources): the hits and the shield ring sit on their first flash's
    centre (the contact point), the dust on pixelfx's own pivot (the floor under the feet)."""
    out = {}
    for n, cut in CUT.items():
        ims = [np.array(Image.open(f).convert("RGBA")) for f in sorted((PFX / n / "frames").glob("*.png"))][:cut]
        if n == "land_dust":
            ax, ay = json.loads((PFX / n / "sheet.json").read_text(encoding="utf-8"))["meta"]["pixelfx"]["pivot"]
        else:
            first = next(a for a in ims if a[..., 3].any())
            ys, xs = np.nonzero(first[..., 3])
            ax, ay = (xs.min() + xs.max()) // 2, (ys.min() + ys.max()) // 2
        w, h = ims[0].shape[1], ims[0].shape[0]
        out[n] = (Image.fromarray(np.concatenate(ims, axis=1)), [w, h], len(ims), NEW_TICKS, [int(ax), int(ay)])
    return out


def draw_fx(img, fx, name, age, at, tint=None):
    sheet, (w, h), n, ticks, (ax, ay) = fx[name]
    i = age // ticks
    if age < 0 or i >= n:
        return
    c = sheet.crop((w * i, 0, w * i + w, h))
    if tint:
        a = np.array(c).astype(int)
        a[..., :3] = a[..., :3] * np.array(tint) // 255
        c = Image.fromarray(a.astype(np.uint8))
    img.alpha_composite(c, (round(at[0] - ax), round(at[1] - ay)))


class Fighter:
    def __init__(self, who):
        d = ROOT / "art/frames" / who
        self.m = json.loads((d / f"{who}.json").read_text(encoding="utf-8"))
        self.cell = self.m.get("cell", [192, 160])
        self.anc = self.m.get("anchor", [96, 144])
        self.d, self.strips = d, {}

    def draw(self, img, anim, f, x, y, flip=False, clean=False):
        e = self.m["anims"][anim]
        f = f % e["len"] if e["loop"] else min(max(f, 0), e["len"] - 1)
        i = max(k for k, t in enumerate(e["at"]) if t <= f)
        st = self.strips.setdefault(anim, Image.open(self.d / e["png"]).convert("RGBA"))
        w, h = self.cell
        c = st.crop((w * i, 0, w * i + w, h))
        if clean:
            a = np.array(c)
            for t in TRAIL:
                a[(a[..., :3] == t).all(axis=2)] = 0
            c = Image.fromarray(a)
        ax = self.anc[0]
        if flip:
            c, ax = c.transpose(Image.Transpose.FLIP_LEFT_RIGHT), w - 1 - ax
        img.alpha_composite(c, (round(x) - ax, round(y) - self.anc[1]))


GLAD, RONIN = Fighter("gladiator"), Fighter("ronin")
SLASH = json.loads((ROOT / "art/fx/ronin/slash.json").read_text(encoding="utf-8"))["slash"]
SLASH_IM = {m: Image.open(ROOT / "art/fx/ronin" / s["file"]).convert("RGBA") for m, s in SLASH.items()}
TW, TH, FEET = 300, 170, 150       # a tile, art px; the ground row in it
X1, X2 = 110, 180                  # attacker and target ground points, art px in the tile


def tile_bg():
    man = json.loads((bs.OUT / "stage.json").read_text(encoding="utf-8"))
    st = bs.stage(man, 30).crop((330, 400 - FEET, 330 + TW, 400 - FEET + TH))
    return st


def scene(row, new, t, fx, bg):
    img = bg.copy()
    if row in ("hit_medium", "hit_strong", "shield_ring"):
        anim, hit = {"hit_medium": ("ftilt", 8), "hit_strong": ("fsmash", 14), "shield_ring": ("jab1", 4)}[row]
        k = t - 10
        GLAD.draw(img, anim if 0 <= k else "idle", k if k >= 0 else t, X1, FEET)
        if row == "shield_ring":
            GLAD.draw(img, "shield", t, X2, FEET, flip=True)
            draw_fx(img, fx, "shield_ring", k - hit, (X2 - 10, FEET - 44), P2)
        else:
            GLAD.draw(img, "hit" if k >= hit else "idle", k - hit if k >= hit else t, X2, FEET, flip=True)
            draw_fx(img, fx, row, k - hit, (X2 - 14, FEET - 46))
    elif row == "land_dust":
        k = t - 10
        if k < 0:
            GLAD.draw(img, "fall", t, (X1 + X2) / 2, FEET - 80 + max(0, t) * 0)
        elif k < 10:
            GLAD.draw(img, "fall", t, (X1 + X2) / 2, FEET - 80 + 8 * k)
        elif k < 18:
            GLAD.draw(img, "land", k - 10, (X1 + X2) / 2, FEET)
        else:
            GLAD.draw(img, "idle", t, (X1 + X2) / 2, FEET)
        draw_fx(img, fx, "land_dust", k - 10, ((X1 + X2) / 2, FEET))
    else:                                       # a Ronin attack on the Gladiator
        move = row.split(":")[1]
        e = RONIN.m["anims"][move]
        hit = e["active"][0][0]
        k = t - 10
        RONIN.draw(img, move if k >= 0 else "idle", k if k >= 0 else t, X1 - 10, FEET, clean=new)
        GLAD.draw(img, "hit" if k >= hit else "idle", k - hit if k >= hit else t, X2 + 22, FEET, flip=True)
        if new:
            s = SLASH[move]
            j = k - s["start"]
            if 0 <= j < s["frames"]:
                w, h = s["cell"]
                img.alpha_composite(SLASH_IM[move].crop((w * j, 0, w * j + w, h)),
                                    (round(X1 - 10) - s["anchor"][0], FEET - s["anchor"][1]))
        draw_fx(img, fx, "hit_strong" if move == "fsmash" else "hit_medium", k - hit, (X2 + 8, FEET - 46))
    return img


ROWS = [("hit_medium", "medium hit (Gladiator ftilt)"), ("hit_strong", "strong hit (Gladiator fsmash)"),
        ("shield_ring", "shield hit (P2 blue)"), ("land_dust", "landing dust"),
        ("ronin:ftilt", "Ronin ftilt"), ("ronin:fsmash", "Ronin fsmash")]


def main():
    old, new = old_fx(), new_fx()
    bg = tile_bg()
    L = 72
    frames = []
    for t in range(L):
        out = Image.new("RGB", (TW * 2 + 6, (TH + 14) * len(ROWS)), (24, 24, 30))
        d = ImageDraw.Draw(out)
        for r, (row, label) in enumerate(ROWS):
            y = r * (TH + 14)
            for side in (0, 1):
                fx = new if side else old
                img = scene(row, bool(side), t, fx, bg)
                out.paste(img.convert("RGB"), (side * (TW + 6), y + 14))
                d.text((side * (TW + 6) + 4, y + 2), ("pixelfx: " if side else "now: ") + label, fill=(255, 255, 255))
        frames.append(out)
    seq = [frames[k * 6 // 5] for k in range(L * 5 // 6)]                       # game speed: 5 frames in 6 at 50/s
    slow = [f for f in frames[16:50] for _ in range(3)]                           # then a third speed
    seq += [Image.new("RGB", seq[0].size, (24, 24, 30))] * 10 + slow
    pal = seq[20].quantize(255, dither=Image.Dither.NONE)
    seq = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in seq]
    seq[0].save(V2 / "fx_sample.gif", save_all=True, append_images=seq[1:], duration=20, loop=0)
    for k in (18, 19, 22, 23, 25, 28):
        frames[k].crop((0, 4 * (TH + 14), TW * 2 + 6, 6 * (TH + 14))).save(V2 / f"_s{k}.png")
    print("fx_sample.gif", len(seq), seq[0].size)


if __name__ == "__main__":
    main()

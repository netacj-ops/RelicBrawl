"""fx_set_gif.py: the finished effect set, staged on the swamp -> art/previews/fx/fx_set.gif (review only).

Every sheet of art/fx/fx.json (pixelfx, MIT) at its use point, and the Ronin's attacks with their slash arcs
(art/fx/ronin/), his strips shown without strips.py's baked trails as they will be rebuilt. Staged by hand, not run in
the sim. Run: python -B tools/art/fx/fx_set_gif.py
"""
import json
import pathlib
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import fx_sample as fs

ROOT = fs.ROOT
P = [(217, 64, 64), (64, 112, 217)]           # PLAYER_COLOURS 1 and 2
TW, TH, FEET = fs.TW, fs.TH, fs.FEET
L = 60


def light(c, k):
    return tuple(int(v + (255 - v) * k) for v in c)


def tile(kind, t, fx, bg):
    img = bg.copy()
    k = t - 8
    x = TW // 2
    if kind in ("hit_weak", "hit_medium", "hit_strong", "hit_meteor"):
        fs.GLAD.draw(img, "idle", t, x - 35, FEET)
        fs.GLAD.draw(img, "hit" if k >= 0 else "idle", k if k >= 0 else t, x + 35, FEET, flip=True)
        fs.draw_fx(img, fx, kind, k, (x + 22, FEET - 46))
    elif kind in ("shield_ring", "shield_break"):
        fs.GLAD.draw(img, "shield" if kind == "shield_ring" or k < 0 else "idle", t, x, FEET, flip=True)
        fs.draw_fx(img, fx, kind, k, (x, FEET - 40), light(P[1], 0.5))
    elif kind == "ko_burst":
        fs.draw_fx(img, fx, kind, k, (0, FEET - 70), light(P[0], 0.3))
    elif kind == "land_dust":
        fs.GLAD.draw(img, "fall" if k < 0 else "land" if k < 8 else "idle", t, x, FEET - max(0, -k) * 9)
        fs.draw_fx(img, fx, kind, k, (x, FEET))
    elif kind == "dash_dust":
        fs.GLAD.draw(img, "dash", max(k, 0), x - 30 + max(k, 0) * 3, FEET)
        fs.draw_fx(img, fx, kind, k, (x - 33, FEET))
    elif kind == "ledge_catch":
        fs.draw_fx(img, fx, kind, k, (x, FEET - 60))
        ImageDraw.Draw(img).text((6, TH - 14), "(at the ledge corner)", fill=(220, 220, 220))
    elif kind == "fastfall_glint":
        fs.GLAD.draw(img, "fall", t, x, FEET - 90 + max(k, 0) * 6)
        fs.draw_fx(img, fx, kind, k, (x, FEET - 90 - 24))
    elif kind == "clank":
        fs.GLAD.draw(img, "ftilt", 9, x - 30, FEET)
        fs.GLAD.draw(img, "ftilt", 9, x + 30, FEET, flip=True)
        fs.draw_fx(img, fx, kind, k, (x, FEET - 46))
    ImageDraw.Draw(img).text((4, 2), kind, fill=(255, 255, 255))
    return img


def ronin(move, t, fx, bg):
    img = bg.copy()
    e, s = fs.RONIN.m["anims"][move], fs.SLASH[move]
    k = t - 6
    x, y = TW // 2 - 40, FEET - (40 if move in ("nair", "fair", "bair", "uair", "dair") else 0)
    fs.RONIN.draw(img, move if k >= 0 else "idle", k if k >= 0 else t, x, y, clean=True)
    j = k - s["start"]
    if 0 <= j < s["frames"]:
        w, h = s["cell"]
        img.alpha_composite(fs.SLASH_IM[move].crop((w * j, 0, w * j + w, h)), (x - s["anchor"][0], y - s["anchor"][1]))
    ImageDraw.Draw(img).text((4, 2), "Ronin " + move, fill=(255, 255, 255))
    return img


def main():
    fx = fs.old_fx()                                  # art/fx/fx.json: now the pixelfx set
    kinds = list(fx)
    moves = ["jab1", "ftilt", "utilt", "dtilt", "fsmash", "usmash", "dsmash", "dash_attack", "nair", "fair", "bair",
             "uair", "dair", "getup_attack"]
    for m in moves:
        if m not in fs.SLASH_IM:
            fs.SLASH_IM[m] = Image.open(ROOT / "art/fx/ronin" / fs.SLASH[m]["file"]).convert("RGBA")
    bg = fs.tile_bg()
    tiles = [("fx", k) for k in kinds] + [("ronin", m) for m in moves]
    cols, rows = 4, -(-len(tiles) // 4)
    sc = 0.5                                           # the GIF at half size: 4 tiles a row
    tw, th = int(TW * sc), int(TH * sc)
    frames = []
    for t in range(L):
        out = Image.new("RGB", (tw * cols, th * rows), (24, 24, 30))
        for i, (what, name) in enumerate(tiles):
            img = tile(name, t, fx, bg) if what == "fx" else ronin(name, t, fx, bg)
            out.paste(img.convert("RGB").resize((tw, th), Image.NEAREST), (tw * (i % cols), th * (i // cols)))
        frames.append(out)
    pal = frames[16].quantize(255, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    q[0].save(ROOT / "art/previews/fx/fx_set.gif", save_all=True, append_images=q[1:], duration=33, loop=0)
    frames[16].save(ROOT / "art/previews/fx/_set_still.png")
    print("fx_set.gif", len(q), q[0].size)


if __name__ == "__main__":
    main()

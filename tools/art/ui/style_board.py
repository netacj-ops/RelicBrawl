"""Style board for the Bloodlines: The Tempest UI (docs/ai_assets.md, UI section).

Cuts the Higgsfield sheets in art/ui/raw/ and lays out four mock screens at the game's native 480 x 270, scaled x2
with nearest neighbour (the game's own pixel size at 960 x 540), then x2 again into one 1920 x 1080 board:
title, main menu, stage select, the fight HUD. Also writes the title's motion as a GIF.
Fonts here are stand-ins (Windows fonts, not shippable) until the owner picks the shipped pixel font.

Usage: python tools/art/ui/style_board.py <out_dir> <fight_frame.png>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

ROOT = Path(__file__).resolve().parents[3]
RAW = ROOT / "art/ui/raw"
W, H = 480, 270
GOLD = (236, 196, 110)
PARCH = (232, 222, 200)
DIM = (150, 150, 170)
PLAYERS = [(0xD9, 0x40, 0x40), (0x40, 0x70, 0xD9), (0xE0, 0xC0, 0x30), (0x40, 0xB0, 0x50)]
FONT_HEAD = "C:/Windows/Fonts/georgiab.ttf"
FONT_NUM = "C:/Windows/Fonts/impact.ttf"
FONT_SMALL = str(Path.home() / "AppData/Local/Microsoft/Windows/Fonts/VT323-Regular.ttf")  # OFL
HI = []  # small text, drawn at 2x after the scale-up: (at 1x, text, px at 2x, colour, anchor)


def font(path, size):
    return ImageFont.truetype(path, size)


def key_magenta(im):
    """Magenta sheet -> RGBA; edge pixels tinted by the key lose the tint."""
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if r > 150 and b > 150 and g < 110:
                px[x, y] = (0, 0, 0, 0)
            elif r > 120 and b > 120 and g < r - 60 and g < b - 60:
                m = g + 20
                px[x, y] = (min(r, m + 40), g, min(b, m + 40), a)
    return im


def key_black(im, soft=48):
    """Black background -> alpha from brightness (the logo's dark clouds stay as a soft glow)."""
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, _ = px[x, y]
            m = max(r, g, b)
            px[x, y] = (r, g, b, 255 if m >= soft else int(255 * m / soft))
    return im


def crop(im, box, size):
    """A piece of a sheet, resized to `size` at the game's 1x."""
    return im.crop(box).resize(size, Image.LANCZOS)


def fit(im, size):
    return im.resize(size, Image.LANCZOS)


def text(d, at, s, f, fill, outline=(14, 10, 18), anchor="la", stroke=1):
    d.text(at, s, font=f, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=outline)


def pixel_layer(size):
    """A 1x layer for text, drawn without anti-aliasing so it stays pixel-crisp."""
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.fontmode = "1"
    return layer, d


def x2(im):
    return im.resize((im.width * 2, im.height * 2), Image.NEAREST)


def big(im):
    """The screen at 960 x 540 with the small text on top, then the HI list emptied."""
    out = x2(im)
    d = ImageDraw.Draw(out)
    d.fontmode = "1"
    for (x, y), s, px, fill, anchor in HI:
        d.text((x * 2, y * 2), s, font=font(FONT_SMALL, px), fill=fill, anchor=anchor, stroke_width=1,
               stroke_fill=(14, 10, 18))
    HI.clear()
    return out


def percent_colour(p):
    u = max(0.0, min(p / 300.0, 1.0))
    white, red, maroon = (255, 255, 255), (242, 31, 20), (107, 0, 15)
    a, b, t = (white, red, u * 2) if u < 0.5 else (red, maroon, u * 2 - 1)
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def load():
    kit = key_magenta(Image.open(RAW / "kit.png"))
    hud = key_magenta(Image.open(RAW / "hud.png"))
    s = {
        "btn": crop(kit, (44, 22, 550, 132), (150, 30)),
        "btn_focus": crop(kit, (40, 150, 554, 266), (150, 32)),
        "btn_down": crop(kit, (44, 284, 550, 394), (150, 30)),
        "panel": kit.crop((578, 10, 1282, 392)),
        "ribbon": crop(kit, (174, 400, 1170, 562), (230, 37)),
        "icons": [crop(kit, (40 + i * 162, 600, 170 + i * 162, 728), (20, 20)) for i in range(8)],
        "cards": [crop(hud, box, (112, 30)) for box in
                  [(26, 24, 656, 190), (690, 24, 1320, 190), (26, 216, 656, 382), (690, 216, 1320, 382)]],
        "frame": hud.crop((128, 400, 730, 742)),
        "plate": crop(hud, (828, 524, 1218, 628), (130, 34)),
        "logo_a": key_black(Image.open(RAW / "logo_a.png")),
        "logo_b": key_black(Image.open(RAW / "logo_b.png")),
        "cliff": fit(Image.open(RAW / "keyart_cliff.png").convert("RGBA"), (W, H)),
        "arena": fit(Image.open(RAW / "keyart_arena.png").convert("RGBA"), (W, H)),
    }
    return s


def nine(im, size, margin, cm, hollow=False):
    """Stretches a frame to `size` keeping its corners (the board's stand-in for Godot's StyleBoxTexture)."""
    w, h = size
    src = im
    sw, sh = src.size
    m = margin
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    corners = [(0, 0, m, m), (sw - m, 0, sw, m), (0, sh - m, m, sh), (sw - m, sh - m, sw, sh)]
    dests = [(0, 0), (w - cm, 0), (0, h - cm), (w - cm, h - cm)]
    edges = [((m, 0, sw - m, m), (cm, 0, w - cm, cm)), ((m, sh - m, sw - m, sh), (cm, h - cm, w - cm, h)),
             ((0, m, m, sh - m), (0, cm, cm, h - cm)), ((sw - m, m, sw, sh - m), (w - cm, cm, w, h - cm)),
             ((m, m, sw - m, sh - m), (cm, cm, w - cm, h - cm))][:4 if hollow else 5]
    for sb, db in edges:
        piece = src.crop(sb).resize((db[2] - db[0], db[3] - db[1]), Image.LANCZOS)
        out.alpha_composite(piece, (db[0], db[1]))
    for sb, dp in zip(corners, dests):
        out.alpha_composite(src.crop(sb).resize((cm, cm), Image.LANCZOS), dp)
    return out


def title(s, flash=0.0, start_alpha=1.0):
    im = s["cliff"].copy()
    if flash:
        im = ImageEnhance.Brightness(im).enhance(1.0 + flash)
    logo = s["logo_b"].crop((20, 0, 1324, 640))
    logo = fit(logo, (300, int(300 * logo.height / logo.width)))
    im.alpha_composite(logo, ((W - logo.width) // 2 + 40, 14))
    layer, d = pixel_layer((W, H))
    if start_alpha > 0:
        c = tuple(int(v) for v in GOLD) + (int(255 * start_alpha),)
        text(d, (W // 2 + 40, 214), "PRESS START", font(FONT_HEAD, 16), c, anchor="mm")
    HI.append(((W - 6, H - 5), "v0.1", 18, DIM, "rd"))
    im.alpha_composite(layer)
    return im.convert("RGB")


def menu(s, focus=0, pressed=2, glow=1.0):
    bg = s["arena"].filter(ImageFilter.GaussianBlur(1.2))
    bg = ImageEnhance.Brightness(bg).enhance(0.55)
    im = bg.copy()
    logo = s["logo_a"].crop((0, 0, 1344, 752))
    logo = fit(logo, (150, 84))
    im.alpha_composite(logo, (14, 8))
    panel = nine(s["panel"], (200, 186), 120, 34)
    px, py = 262, 46
    im.alpha_composite(panel, (px, py))
    rib = s["ribbon"]
    im.alpha_composite(rib, (px + (200 - rib.width) // 2, py - 18))
    layer, d = pixel_layer((W, H))
    text(d, (px + 100, py - 1), "MAIN MENU", font(FONT_HEAD, 12), GOLD, anchor="mm")
    rows = [(t, ic, "btn_focus" if k == focus else ("btn_down" if k == pressed else "btn"))
            for k, (t, ic) in enumerate([("Local play", 0), ("Host online", 3), ("Join with code", 2), ("Controls", 4)])]
    f = font(FONT_HEAD, 12)
    for n, (label, icon, kind) in enumerate(rows):
        b = s[kind]
        y = py + 22 + n * 38
        im.alpha_composite(b, (px + 25, y - (1 if kind == "btn_focus" else 0)))
        im.alpha_composite(s["icons"][icon], (px + 33, y + 5))
        col = (255, 236, 190) if kind == "btn_focus" else (PARCH if kind == "btn" else (170, 160, 140))
        text(d, (px + 60, y + 15 + (1 if kind == "btn_down" else 0)), label, f, col, anchor="lm")
    HI.append(((W // 2, H - 10), "Arrows / stick: choose     Enter / A: select     Esc / B: back", 20, DIM, "mm"))
    im.alpha_composite(layer)
    return im.convert("RGB")


def stage_select(s):
    im = Image.new("RGBA", (W, H), (16, 18, 28, 255))
    vign = ImageEnhance.Brightness(s["arena"]).enhance(0.22).filter(ImageFilter.GaussianBlur(3))
    im.alpha_composite(vign)
    rib = fit(s["ribbon"], (190, 30))
    im.alpha_composite(rib, (20, 12))
    prev = Image.open(ROOT / "art/stages/colosseum/far.png").convert("RGBA")
    main = Image.open(ROOT / "art/stages/colosseum/main.png").convert("RGBA")
    prev.alpha_composite(main, (180, 400))
    prev = fit(prev, (240, 135))
    fx, fy = 20, 56
    im.alpha_composite(prev, (fx, fy))
    frame = nine(s["frame"], (256, 151), 64, 22, hollow=True)
    im.alpha_composite(frame, (fx - 8, fy - 8))
    plate = fit(s["plate"], (170, 30))
    im.alpha_composite(plate, (fx + 35, fy + 146))
    layer, d = pixel_layer((W, H))
    text(d, (115, 27), "CHOOSE A STAGE", font(FONT_HEAD, 12), GOLD, anchor="mm")
    text(d, (fx + 120, fy + 161), "COLOSSEUM AT SUNSET", font(FONT_HEAD, 10), (40, 22, 10), outline=(232, 190, 120),
         anchor="mm")
    ids = ["swamp", "colosseum", "fjord", "temple", "castle", "pyramid"]
    for k in range(7):
        col, row = k % 2, k // 2
        x, y = 300 + col * 86, 44 + row * 52
        focus = k == 1
        if focus:
            d.rectangle((x - 3, y - 3, x + 76, y + 44), outline=GOLD, width=2)
        if k < 6:
            t = fit(Image.open(ROOT / f"art/stages/{ids[k]}/thumb.png").convert("RGBA"), (74, 42))
            if not focus:
                t = ImageEnhance.Brightness(t).enhance(0.55)
        else:
            t = Image.new("RGBA", (74, 42), (34, 38, 56, 255))
        im.alpha_composite(t, (x, y))
        d.rectangle((x - 1, y - 1, x + 74, y + 42), outline=(120, 86, 44) if not focus else (255, 226, 150))
        if k == 6:
            text(d, (x + 37, y + 21), "?", font(FONT_HEAD, 20), PARCH, anchor="mm")
    HI.append(((W // 2, H - 10), "Arrows / stick: choose     Enter / A: fight     Esc / B: back", 20, DIM, "mm"))
    im.alpha_composite(layer)
    return im.convert("RGB")


def hud(s, fight):
    im = fit(Image.open(fight).convert("RGBA"), (W, H))
    portrait = Image.open(ROOT / "art/frames/gladiator/idle.png").convert("RGBA").crop((40, 20, 150, 110))
    layer, d = pixel_layer((W, H))
    percents = [0.0, 47.3, 128.6, 212.9]
    lives = [3, 3, 2, 1]
    for i in range(4):
        x, y = 8 + i * 118, H - 36
        im.alpha_composite(s["cards"][i], (x, y))
        im.alpha_composite(fit(portrait, (21, 17)), (x + 6, y + 7))
        p = percents[i]
        whole, tenth = f"{p:.1f}".split(".")
        f_big, f_small = font(FONT_NUM, 17), font(FONT_NUM, 10)
        c = percent_colour(p)
        out = (255, 216, 204) if sum(c) < 250 else (14, 10, 18)
        right = x + 92
        text(d, (right, y + 23), whole, f_big, c, outline=out, anchor="rs")
        text(d, (right + 1, y + 23), "." + tenth + "%", f_small, c, outline=out, anchor="ls")
        HI.append(((x + 33, y + 12), f"P{i + 1}", 18, tuple(min(255, v + 90) for v in PLAYERS[i]), "lm"))
        for k in range(lives[i]):
            cx = x + 36 + k * 6
            d.ellipse((cx - 2, y + 24, cx + 2, y + 28), fill=PLAYERS[i], outline=(240, 230, 210))
    im.alpha_composite(layer)
    return im.convert("RGB")


def label(board, at, s):
    d = ImageDraw.Draw(board)
    f = font(FONT_HEAD, 22)
    x, y = at
    tw = d.textlength(s, font=f)
    d.rectangle((x, y, x + tw + 20, y + 34), fill=(10, 10, 14))
    d.text((x + 10, y + 5), s, font=f, fill=GOLD)


def main():
    out = Path(sys.argv[1])
    fight = sys.argv[2]
    out.mkdir(parents=True, exist_ok=True)
    s = load()
    screens = [("1  Title screen", big(title(s))), ("2  Main menu: focus, normal, pressed", big(menu(s))),
               ("3  Stage select", big(stage_select(s))), ("4  Fight HUD: damage cards", big(hud(s, fight)))]
    board = Image.new("RGB", (1920, 1080 + 40), (10, 10, 14))
    for k, (name, im) in enumerate(screens):
        x, y = (k % 2) * 960, (k // 2) * 540 + (k // 2) * 40
        board.paste(im, (x, y))
        label(board, (x + 8, y + 8), name)
        x2(im).save(out / f"screen_{k + 1}.png")
    board.save(out / "style_board.png")
    return  # the title motion is tools/art/ui/motion_sample.py now
    frames = []  # the title: a lightning flash and a blinking PRESS START, 2 s at 10 fps
    for n in range(20):
        flash = {6: 0.7, 7: 0.25, 9: 0.45, 10: 0.1}.get(n, 0.0)
        frames.append(big(title(s, flash, 1.0 if (n // 5) % 2 == 0 else 0.0)))
    frames[0].save(out / "title.gif", save_all=True, append_images=frames[1:], duration=100, loop=0)


if __name__ == "__main__":
    main()

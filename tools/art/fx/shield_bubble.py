"""shield_bubble.py: the held shield bubble, old vs new, for the owner (art/shaders/shield_bubble.gdshader in numpy).

  python -B tools/art/fx/shield_bubble.py <stages dir>   art/previews/fx/shield_sample.gif (+ .png): up, hits, shrinking,
                                                          break, on the colosseum and the castle; old | new
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
PLAYER = [(0xd9, 0x40, 0x40), (0x40, 0x70, 0xd9)]       # view/main.gd PLAYER_COLOURS[0], [1]
SIZE = 25                                                 # content/tuning.json shield_size, world px; art px = 2x


def new_bubble(colour, health, t):
    """The shader: an RGBA float quad, `px` art px across."""
    r_art = 2 * SIZE * (health * 0.85 + 0.15)
    px = int(round(2 * r_art + 2))
    ys, xs = np.mgrid[0:px, 0:px]
    p = np.stack([xs + 0.5 - px / 2, ys + 0.5 - px / 2], -1)
    r, d = px / 2 - 1, np.hypot(p[..., 0], p[..., 1])
    col = np.array(colour) / 255
    col = col + (np.array([0.55, 0.12, 0.10]) - col) * (1 - health) ** 1.5 * 0.7
    pulse = 1 + 0.08 * np.sin(t * 3)
    k = d / r
    a = np.floor((0.07 + 0.23 * k ** 3) * pulse * 16 + 0.5) / 16
    out = np.zeros((px, px, 4))
    out[..., :3], out[..., 3] = col, np.where(d < r, a, 0)
    rim = (d < r) & (d >= r - 1)
    out[rim, :3], out[rim, 3] = col + (1 - col) * 0.45, 0.85
    ang = np.arctan2(p[..., 1], p[..., 0])
    span = 1 - np.abs(ang - (-2.2 + 0.15 * np.sin(t * 1.3))) / 0.75
    hi = (d >= r - 4) & (d < r - 2) & (span > 0)
    out[hi, :3], out[hi, 3] = col + (1 - col) * 0.75, 0.55 * np.minimum(1, span[hi] * 2)
    return out


def old_bubble(colour, health):
    """view/main.gd now: draw_circle at 0.35 and a 1 world px (2 art px) arc, lightened 0.5."""
    r_art = 2 * SIZE * (health * 0.85 + 0.15)
    px = int(round(2 * r_art + 4))
    ys, xs = np.mgrid[0:px, 0:px]
    d = np.hypot(xs + 0.5 - px / 2, ys + 0.5 - px / 2)
    col = np.array(colour) / 255
    out = np.zeros((px, px, 4))
    out[..., :3], out[..., 3] = col, np.where(d < r_art, 0.35, 0)
    rim = (d < r_art + 1) & (d >= r_art - 1)
    out[rim, :3], out[rim, 3] = col + (1 - col) * 0.5, 1.0
    return out


def paste(img, rgba, cx, cy):
    """rgba (float) over img (float RGB) centred on cx, cy."""
    h, w = rgba.shape[:2]
    x0, y0 = int(round(cx - w / 2)), int(round(cy - h / 2))
    sx0, sy0 = max(0, -x0), max(0, -y0)
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(img.shape[1], x0 + w - sx0), min(img.shape[0], y0 + h - sy0)
    src = rgba[sy0:sy0 + y1 - y0, sx0:sx0 + x1 - x0]
    a = src[..., 3:]
    img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - a) + src[..., :3] * a


def main():
    stages = pathlib.Path(sys.argv[1])
    fx = json.loads((ROOT / "art/fx/fx.json").read_text(encoding="utf-8"))["fx"]
    sheets = {k: (np.array(Image.open(ROOT / "art/fx" / fx[k]["file"]).convert("RGBA")) / 255, fx[k])
              for k in ("shield_ring", "shield_break")}
    body = np.array(Image.open(ROOT / "art/frames/gladiator/shield.png").convert("RGBA")) / 255
    hits, drain, n = (20, 44, 68, 92), 0.0035, 150
    frames, stills = [], []
    hp, gone = 1.0, None
    states = []
    for f in range(n):
        if gone is None:
            hp -= drain + (0.2 if f in hits else 0)
            if hp <= 0:
                gone = f
        states.append((max(hp, 0), gone))
    for f in range(0, n, 2):
        hp, gone = states[f]
        rows = []
        for m, colour in (("colosseum", PLAYER[0]), ("castle", PLAYER[1])):
            far = np.array(Image.open(stages / m / "far.png").convert("RGB")) / 255
            fh, fw = far.shape[:2]
            bg = far[int(fh * 0.55):int(fh * 0.55) + 150, fw // 2 - 110:fw // 2 + 110]
            pair = []
            for style in ("old", "new"):
                img = bg.copy()
                cell = body[:, 192 * ((f // 10) % 4):192 * ((f // 10) % 4 + 1)]
                feet = (110, 136)
                paste(img, cell, feet[0], feet[1] - 144 + 80)
                centre = (feet[0], feet[1] - 40)
                if gone is None or f < gone:
                    bub = old_bubble(colour, hp) if style == "old" else new_bubble(colour, hp, f / 60)
                    paste(img, bub, *centre)
                for k, at in [("shield_ring", h) for h in hits if gone is None or h < gone] + \
                             ([("shield_break", gone)] if gone is not None else []):
                    sh, e = sheets[k]
                    i = (f - at) // e["ticks"]
                    if 0 <= i < e["frames"]:
                        cw, ch = e["cell"]
                        spr = sh[:, cw * i:cw * (i + 1)].copy()
                        spr[..., :3] *= (np.array(colour) / 255 * 0.5 + 0.5)
                        paste(img, spr, centre[0] + cw / 2 - e["anchor"][0], centre[1] + ch / 2 - e["anchor"][1])
                pair.append(img)
            rows.append(np.concatenate([pair[0], np.full((150, 4, 3), 0.1), pair[1]], 1))
        page = (np.concatenate([rows[0], np.full((4, rows[0].shape[1], 3), 0.1), rows[1]], 0) * 255).astype(np.uint8)
        im = Image.fromarray(page).resize((page.shape[1] * 2, page.shape[0] * 2), Image.NEAREST)
        frames.append(im)
        if f in (10, 46, 80):
            stills.append(page)
    dst = ROOT / "art/previews/fx"
    frames[0].save(dst / "shield_sample.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)
    s = np.concatenate(stills, 1)
    Image.fromarray(s).resize((s.shape[1] * 2, s.shape[0] * 2), Image.NEAREST).save(dst / "shield_sample.png")
    print("SHIELD SAMPLE OK", "break at frame", states[-1][1])


if __name__ == "__main__":
    main()

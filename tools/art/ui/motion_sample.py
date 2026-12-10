"""Motion sample for the Bloodlines: The Tempest UI: two GIFs at the game's pixel size (480 x 270 drawn x2).

title_motion.gif: embers on the wind, a lightning strike through the logo with a screen flash, PRESS START pulsing
with a glint. menu_motion.gif: focus moves down with a glint, confirm presses the button, a burst, then a dithered
pixel wipe into the stage select. The effect drawings come from the agent-sprite-forge pixel FX route
(art/ui/fx/, docs/ai_assets.md); the wipe and the timings are code.

Usage: python tools/art/ui/motion_sample.py <out_dir> <fight_frame.png>
"""
import math
import random
import sys
from pathlib import Path
from PIL import Image, ImageEnhance

sys.path.insert(0, str(Path(__file__).parent))
import style_board as sb  # noqa: E402

FX = sb.ROOT / "art/ui/fx"  # sheets from art/previews/ui/px_<name>/sheet.png (git-ignored), copied
FPS = 25
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def frames(name):
    sheet = Image.open(FX / f"{name}.png").convert("RGBA")
    n = {"lightning": 6}.get(name, 4)
    w = sheet.width // n
    return [sheet.crop((w * i, 0, w * i + w, sheet.height)) for i in range(n)]


def put(im, fx, centre):
    im.alpha_composite(fx, (round(centre[0] - fx.width / 2), round(centre[1] - fx.height / 2)))


def wipe(a, b, u):
    """Dithered pixel wipe from a to b, u from 0 to 1, sweeping left to right on a 4 x 4 Bayer pattern."""
    out = a.copy()
    pa, pb = out.load(), b.load()
    for y in range(a.height):
        for x in range(a.width):
            t = u * 1.6 - x / a.width * 0.6  # the edge runs left to right
            if BAYER[y // 2 % 4][x // 2 % 4] / 16 < t:  # on the game's 2-screen-px pixels
                pa[x, y] = pb[x, y]
    return out


def title_gif(s, out):
    ember, bolt, glint = frames("ember"), frames("lightning"), frames("glint")
    rng = random.Random(3)
    motes = [[rng.uniform(0, 480), rng.uniform(0, 270), rng.uniform(0.6, 1.4), rng.randrange(4)] for _ in range(14)]
    bolt_at = 18  # the strike's first frame; drawings shown 1, 1, 2, 1, 1, 2 frames
    bolt_seq = [0, 1, 2, 2, 3, 4, 5, 5]
    flash = {bolt_at + 2: 0.55, bolt_at + 3: 0.35, bolt_at + 4: 0.15, bolt_at + 5: 0.05}
    shots = []
    for t in range(75):  # 3 s
        pulse = 0.55 + 0.45 * math.cos(t / FPS * math.tau / 1.4)  # PRESS START breathes, 1.4 s
        im = sb.title(s, flash.get(t, 0.0), pulse).convert("RGBA")
        for m in motes:  # embers ride the wind up and to the right, wrapping
            m[0] = (m[0] + m[2] * 1.6) % 500 - 10
            m[1] = (m[1] - m[2] * 0.9) % 290 - 10
            put(im, ember[(t // 3 + m[3]) % 4], (m[0], m[1]))
        k = t - bolt_at
        if 0 <= k < len(bolt_seq):
            put(im, bolt[bolt_seq[k]], (258, 62))
        g = (t % 35) - 10  # a glint on the P of PRESS START once every 1.4 s, at the pulse's peak
        if 0 <= g < 8 and pulse > 0.6:
            put(im, glint[g // 2], (213, 207))
        shots.append(sb.big(im.convert("RGB")))
    save(shots, out / "title_motion.gif")


def menu_gif(s, out, fight):
    glint, burst = frames("glint"), frames("burst")
    px, py = 262, 46
    centre = lambda n: (px + 25 + 75, py + 22 + n * 38 + 15)
    stage = sb.stage_select(s)
    sb.HI.clear()
    stage_big = sb.big(stage)
    shots = []
    focus, pressed = 0, None
    plan = [(0, 12, None), (1, 14, None), (1, 4, 1)]  # (focus, frames, pressed): rest, move down, press
    for f, n, p in plan:
        for t in range(n):
            im = sb.menu(s, f, p if p is not None else -1).convert("RGBA")
            if p is None and t < 10:  # the glint runs along the focused button's top edge
                x0, y0 = px + 30, py + 22 + f * 38
                put(im, glint[min(t // 2, 3)], (x0 + t * 14, y0 + 2))
            shots.append(sb.big(im.convert("RGB")))
    last = None
    for k in range(8):  # the burst on the confirmed button, 2 frames a drawing
        im = sb.menu(s, 1, -1).convert("RGBA")
        put(im, burst[k // 2], centre(1))
        last = sb.big(im.convert("RGB"))
        shots.append(last)
    for k in range(12):  # dithered wipe to the stage select, 0.5 s
        shots.append(wipe(last, stage_big, (k + 1) / 12))
    shots += [stage_big] * 15
    save(shots, out / "menu_motion.gif")


def save(shots, path):
    shots[0].save(path, save_all=True, append_images=shots[1:], duration=1000 // FPS, loop=0)
    print(path.name, len(shots), "frames")


if __name__ == "__main__":
    o = Path(sys.argv[1])
    st = sb.load()
    title_gif(st, o)
    menu_gif(st, o, sys.argv[2])

"""The fighter select's own pieces, drawn in code; the scene behind them is the Causeway stage itself (the owner: "just
use the 3d causeway map for the select"). Other screens share the light (view/tempest.gd field(), plaque()).
  slot_<id>.png, slot_off_<id>.png   the roster's 40 px busts, cut out with no box: in colour, and as a stone relief
  field.png    a fighter's light: BLOOM cells bring the glow up, LOOP cells breathe; row 1 the glow, row 2 its motes
  ring.png, glow.png, shadow.png   the circle cut in the stone at his feet, his colour pooled in it, his shadow
  medallion.png, title.png
into art/ui/arena/. Run from the repo root, after arena_art.py and hud_heads.py: python -B tools/art/ui/causeway_art.py
"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image, ImageDraw
import arena_art as A
import bust_raws
import hud_heads

OUT = 'art/ui/arena/'
T = A.T
FACE = 40
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
FAR = 'art/stages/causeway/far.png'


def slot(bust, raw):
    """A 42 px HUD bust as a 40 px cut-out (its plum sky cleared), and the same as a dim stone relief."""
    a = np.asarray(Image.open(bust).convert('RGB').crop((1, 1, 41, 41))).astype(int)
    sky = (a[..., 2] > a[..., 1] * 1.2) & (a[..., 0] > a[..., 1] * 1.05) & (a.mean(-1) < 125)
    x, y, n = hud_heads.BUST; k = 420 / 96
    big = np.asarray(Image.open(raw).convert('RGB')); drawn = (big == np.asarray(bust_raws.plum_sky())).all(-1)
    if drawn.mean() > 0.08:  # set on bust_raws' own sky: that is the sky, so no plume or cloth in its colours is eaten
        part = Image.fromarray(np.where(drawn, 255, 0).astype(np.uint8)).crop((round(x * k), round(y * k), round((x + n) * k), round((y + n) * k)))
        sky = np.asarray(part.resize((42, 42), Image.BOX))[1:41, 1:41] > 127
    fig = ~sky; col = np.dstack([a, np.where(fig, 255, 0)]).astype(np.uint8)
    lum = a.mean(-1); lum = np.clip(lum * (118.0 / max(lum[fig].mean(), 1)), 0, 255)  # every relief the same depth of grey
    l = np.round(lum / 255 * 5) / 5
    st = np.array([70, 60, 60.]) + (np.array([176, 162, 152.]) - np.array([70, 60, 60.])) * l[..., None]
    rel = np.dstack([st, np.where(fig, 255, 0)]).astype(np.uint8)
    return Image.fromarray(col), Image.fromarray(rel)


def slots():
    out = {}
    for f in sorted(os.listdir('art/ui/portraits/hud')):
        if f.endswith('_bust.png'):
            out['slot_' + f[:-9]], out['slot_off_' + f[:-9]] = slot('art/ui/portraits/hud/' + f, 'art/ui/raw/portraits/' + f.replace('_bust', ''))
    return out


FIELD = (80, 92); BLOOM = 5; LOOP = 12  # view/tempest.gd's FIELD_*


def field():
    """A fighter's light in a scene (the owner: "Make the field more like a glow from the ground"): his colour rising
    off the stone round him in dithered steps, fading by his head. White, for the game to tint. BLOOM cells bring it
    up fast, LOOP cells shimmer: the dither breathes in rising bands, motes climb. Two rows: the glow behind the
    fighter, the motes in front of him."""
    w, h = FIELD; out = np.zeros((2 * h, (BLOOM + LOOP) * w, 4), np.uint8); out[..., :3] = 255
    ys, xs = np.mgrid[0:h, 0:w]; rng = np.random.default_rng(7); cx = (w - 1) / 2; base = h - 6
    motes = [(rng.uniform(-0.6, 0.6), int(rng.integers(0, LOOP)), rng.uniform(0.5, 0.9)) for _ in range(9)]
    for f in range(BLOOM + LOOP):
        s = (0.3, 0.6, 0.9, 1.0, 1.0)[f] if f < BLOOM else 1.0; boost = (1.9, 1.6, 1.35, 1.15, 1.0)[f] if f < BLOOM else 1.0
        ph = (f - BLOOM) / LOOP if f >= BLOOM else 0.0
        up = np.clip((base - ys) / ((base - 2) * s), 0, None)  # 0 at the stone, 1 at the glow's top
        half = (w / 2 - 2) * np.sqrt(np.clip(1 - np.minimum(up, 1) ** 2, 0, 1))  # an arch: widest on the ground
        side = np.abs(xs - cx) / np.maximum(half, 0.01)
        v = np.clip(1 - up, 0, 1) ** 0.9 * np.clip(1 - side ** 2, 0, 1) * (ys <= base + 2) * (up <= 1)
        v = v * boost * (1 + 0.14 * np.sin(ys * 0.35 + ph * 2 * np.pi))  # the shimmer: the steps breathe upward
        lv = np.floor(np.clip(v, 0, 1) * 4 + BAYER[ys % 4, xs % 4]) / 4
        out[:h, f * w:(f + 1) * w, 3] = (lv * 235).astype(np.uint8)
        front = np.zeros((h, w))
        if f >= BLOOM:
            for dx, at, top in motes:  # a mote climbs the glow in a loop and thins out
                t = ((f - BLOOM - at) % LOOP) / LOOP
                x, y = int(round(cx + dx * (w / 2 - 6) * (1 - 0.4 * t))), int(round(base - 4 - t * top * (base - 10)))
                if t < 0.85: front[y, x] = 0.9 * (1 - t)
                if t < 0.3: front[y - 1, x] = 0.5
        out[h:, f * w:(f + 1) * w, 3] = (front * 255).astype(np.uint8)
    return Image.fromarray(out)


def ellipse(w, h, kind):
    """ring: a circle cut in the stone at a fighter's feet. glow: white, tinted: his colour pooled in it. shadow: his."""
    ys, xs = np.mgrid[0:h, 0:w]; g = ((xs - (w - 1) / 2) / (w / 2)) ** 2 + ((ys - (h - 1) / 2) / (h / 2)) ** 2
    out = np.zeros((h, w, 4), np.uint8); lv = np.clip(1 - g, 0, 1)
    if kind == 'ring':
        out[(g <= 1) & (g > 0.75)] = (24, 16, 20, 255); out[g <= 0.75] = (40, 30, 36, 120)
    elif kind == 'glow':
        out[..., :3] = 255; out[..., 3] = (np.floor(np.clip(lv * 2.2, 0, 1) * 3 + BAYER[ys % 4, xs % 4]) / 3 * 215).astype(np.uint8)
    else:
        out[..., :3] = (10, 6, 10); out[..., 3] = np.where(g <= 1, 150, 0)
    return Image.fromarray(out)


def medallion(r=21):
    im = Image.new('RGBA', (48, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im); cx = cy = 24
    d.ellipse((cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2), fill=(18, 12, 14)); d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=T['trim'])
    d.ellipse((cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3), fill=(98, 22, 26), outline=T['trim_d'])
    for k in range(16):
        d.point((cx + (r - 1.5) * np.cos(k * np.pi / 8), cy + (r - 1.5) * np.sin(k * np.pi / 8)), fill=(250, 220, 150))
    return im


def title():
    im = Image.new('RGBA', (430, 30), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.fontmode = '1'
    A.carve(d, (215, 14), 'CHOOSE YOUR FIGHTER', A.bold(20), (250, 220, 150), (20, 12, 12))
    return im


if __name__ == '__main__':
    made = {'medallion': medallion(), 'title': title(), 'field': field(), 'ring': ellipse(80, 9, 'ring'), 'glow': ellipse(70, 7, 'glow'),
            'shadow': ellipse(46, 4, 'shadow'), **slots()}
    for n, img in made.items(): img.save(OUT + n + '.png')
    fa = np.asarray(made['field'])[..., 3]; assert made['field'].size == ((BLOOM + LOOP) * FIELD[0], 2 * FIELD[1])
    assert all(fa[:, f * FIELD[0]:(f + 1) * FIELD[0]].any() for f in range(BLOOM + LOOP)) and not fa[:, ::FIELD[0]].any(), 'a field cell is empty or touches its edge'
    for n, img in made.items():  # self-check: every bust kept a figure and lost its sky
        if n.startswith('slot_'):
            al = np.asarray(img)[..., 3] > 0; assert img.size == (FACE, FACE) and 0.3 < al.mean() < 0.97 and not al[0, 0], (n, al.mean())
    print('written', len(made), 'causeway pieces')

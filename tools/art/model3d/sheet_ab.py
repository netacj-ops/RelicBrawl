"""Side-by-side GIFs and a sheet for the owner, made from the pixel frames render_hf.py wrote.

  python tools/art/model3d/sheet_ab.py [new frames folder]
    art/previews/model3d/gladiator_AB.gif   walk, run, jab 1 and forward smash, gear A over gear B, moving
    art/previews/model3d/gladiator_AB.png   every drawing, 2x, hit drawings underlined in red
    art/previews/model3d/before_after_<walk|run|jab1>.gif   when art/previews/model3d/before/ exists: the free
        test's motion (before/, frames and raw timing kept from the first renders) against this model's own
        (anims/, make_anims.py)
GIFs are 3x, nearest neighbour, at game speed (60 frames a second). The optional folder (default
art/previews/model3d) is where the new frames are read from and these files are written.
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'art', 'previews', 'model3d')
MOVES = [('walk', 'walk'), ('run', 'run'), ('jab1', 'jab 1'), ('fsmash', 'forward smash')]
SETS = ('A', 'B')
BG = (176, 178, 190, 255)
LOOP = 120  # game frames in a GIF: walk plays 3 times, run 6, jab 1 4, forward smash 2
PAUSE = {'jab1': 12, 'fsmash': 14}  # attacks hold their last drawing this long before they repeat
FONT = ImageFont.load_default(size=16)


def load(base, anim, g):
    with open(os.path.join(base, 'raw', f'{anim}_{g}.json')) as f:
        m = json.load(f)
    return m, [Image.open(os.path.join(base, 'frames', d['file'])).convert('RGBA') for d in m['drawings']]


def box(seqs):
    bs = [im.getbbox() for _, ims in seqs for im in ims]
    return min(b[0] for b in bs) - 2, min(b[1] for b in bs) - 2, max(b[2] for b in bs) + 2, max(b[3] for b in bs) + 2


def cell(im, bx, scale):
    c = Image.new('RGBA', (bx[2] - bx[0], bx[3] - bx[1]), BG)
    c.alpha_composite(im.crop(bx))
    return c.resize((c.width * scale, c.height * scale), Image.NEAREST)


def text(img, xy, s):
    d = ImageDraw.Draw(img)
    d.fontmode = '1'  # no anti-aliasing, so the GIF keeps one small palette
    d.text(xy, s, fill=(20, 20, 24, 255), font=FONT)


def drawing_at(m, t):
    f = t % (m['len'] + PAUSE.get(m['anim'], 0))
    return max(d['i'] for d in m['drawings'] if d['at'] <= f)  # past the end the last drawing holds


def grid_gif(rows, col_names, row_names, path):
    """rows[r][c] = (timing json, drawings); every cell loops on its own timing for LOOP game frames."""
    seqs = [s for row in rows for s in row]
    bx = box(seqs)
    cw, ch, top = (bx[2] - bx[0]) * 3, (bx[3] - bx[1]) * 3, 24
    cells = [[[cell(im, bx, 3) for im in ims] for _, ims in row] for row in rows]
    keys = [tuple(drawing_at(m, t) for m, _ in seqs) for t in range(LOOP)]
    starts = [t for t in range(LOOP) if t == 0 or keys[t] != keys[t - 1]]
    frames, durations, prev = [], [], 0
    for k, t in enumerate(starts):
        img = Image.new('RGBA', (cw * len(col_names), top + ch * len(rows)), BG)
        for c, name in enumerate(col_names):
            text(img, (c * cw + 8, 4), name)
        for r, row in enumerate(rows):
            for c, (m, _) in enumerate(row):
                img.paste(cells[r][c][drawing_at(m, t)], (c * cw, top + r * ch))
            text(img, (8, top + r * ch + 4), row_names[r])
        frames.append(img.convert('RGB'))
        nxt = starts[k + 1] if k + 1 < len(starts) else LOOP
        end = max(prev + 2, round(nxt * 10 / 6))  # in 1/100 s; browsers slow any GIF frame under 20 ms to 100 ms
        durations.append((end - prev) * 10)
        prev = end
    colors = set()
    for fr in frames:
        colors.update(c for _, c in fr.getcolors(1 << 16))
    assert len(colors) <= 256, f'{len(colors)} colours do not fit one GIF palette'
    pal = Image.new('P', (1, 1))
    pal.putpalette([v for c in sorted(colors) for v in c])
    frames = [fr.quantize(palette=pal, dither=Image.Dither.NONE) for fr in frames]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durations, loop=0, disposal=1, optimize=False)
    assert sum(durations) == round(LOOP * 1000 / 60, -1), 'GIF loop time drifted from the game timing'
    print(f'{os.path.basename(path)}: {len(frames)} frames, {sum(durations)} ms a loop')


def sheet(labelled, path):
    """labelled: [(label, (timing json, drawings))], one row each."""
    bx = box([s for _, s in labelled])
    cw, ch, labw, bar = (bx[2] - bx[0]) * 2, (bx[3] - bx[1]) * 2, 210, 8
    most = max(len(ims) for _, (_, ims) in labelled)
    img = Image.new('RGBA', (labw + most * cw, len(labelled) * (ch + bar)), BG)
    d = ImageDraw.Draw(img)
    for r, (label, (m, ims)) in enumerate(labelled):
        y = r * (ch + bar)
        text(img, (8, y + ch // 2 - 8), label)
        for i, (dr, im) in enumerate(zip(m['drawings'], ims)):
            img.paste(cell(im, bx, 2), (labw + i * cw, y))
            if any(dr['at'] <= e and dr['at'] + dr['hold'] - 1 >= s for s, e in m['active']):
                d.rectangle((labw + i * cw + 4, y + ch + 1, labw + (i + 1) * cw - 4, y + ch + bar - 3), fill=(200, 30, 30, 255))
    img.convert('RGB').save(path)
    print(f'{os.path.basename(path)}: {len(labelled)} rows')


def main():
    new = sys.argv[1] if len(sys.argv) > 1 else OUT
    seq = {(a, g): load(new, a, g) for a, _ in MOVES for g in SETS}
    grid_gif([[seq[(a, g)] for a, _ in MOVES] for g in SETS], [n for _, n in MOVES], [f'gear {g}' for g in SETS],
             os.path.join(new, 'gladiator_AB.gif'))
    sheet([(f'{n}, gear {g}', seq[(a, g)]) for a, n in MOVES for g in SETS], os.path.join(new, 'gladiator_AB.png'))
    old = os.path.join(OUT, 'before')
    if os.path.isdir(old):
        for anim, gears, name in (('walk', SETS, 'walk'), ('run', SETS, 'run'), ('jab1', SETS, 'jab1')):
            grid_gif([[load(old, anim, g), seq[(anim, g)]] for g in gears], ['before', 'after'],
                     [f'gear {g}' for g in gears], os.path.join(new, f'before_after_{name}.gif'))


if __name__ == '__main__':
    main()

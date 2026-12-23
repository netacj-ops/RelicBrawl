"""The HUD's own portraits, drawn at the size they show: art/ui/portraits/hud/<fighter>_bust.png (42 x 42) and
<fighter>_stock.png (15 x 15). The style audit: the 96 px portrait scaled to 42 and 15 px in the HUD turned to mush.
Each is cut from the approved bust (art/ui/raw/portraits, 420 px): a few flat colours, every output pixel the colour
covering most of its cell (a vote, never a blend), levels lifted so a dark fighter still reads at 15 px.
Run from the repo root: python -B tools/art/ui/hud_heads.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

RAW = Path("art/ui/raw/portraits")
OUT = Path("art/ui/portraits/hud")
HEADS = {"gladiator": (18, 1, 47), "knight": (23, 9, 55)}  # the head's square in the 96 px portrait (hud.gd's old HEADS). The Ronin's and the Warchief's 15 px heads are hand-drawn (docs/ai_assets.md), so they are not cut here
# The fighters not in the game yet have busts but no 15 px head: a first cut failed its review (unreadable); each
# needs a hand-set box and an outline before he ships.
BUST = (8, 0, 80)  # the square of the 96 px portrait the damage card shows


def vote(im: Image.Image, n: int, colours: int, lift: float, flat_sky: bool = False, top: float = 0.0) -> Image.Image:
    """im as n x n pixel art: `colours` flat tones, each cell its commonest one. flat_sky: the purple dusk behind
    him becomes one dark plum, cut out at the end, so a 15 px head is a clean shape with nothing behind it."""
    side = im.width // n * n
    im = im.resize((side, side), Image.LANCZOS)
    a = np.asarray(im.convert("RGB")).astype(float) / 255.0
    lum = a @ [0.299, 0.587, 0.114]
    lo, hi = np.percentile(lum, 2), max(np.percentile(lum, 99.5), top)  # top: how far a dark bust may be stretched, or iron turns to cream
    sky = (a[..., 2] > a[..., 1] * 1.2) & (a[..., 0] > a[..., 1] * 1.05)
    a = np.clip((a - lo) / max(hi - lo, 1e-3), 0, 1) ** lift  # full range, then the mid-tones up
    if flat_sky:
        a[sky] = (0.36, 0.24, 0.36)
    q = Image.fromarray((a * 255).astype(np.uint8)).quantize(colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    idx = np.asarray(q).reshape(n, side // n, n, side // n).transpose(0, 2, 1, 3).reshape(n, n, -1)
    out = np.array([[np.bincount(c, minlength=colours).argmax() for c in row] for row in idx], np.uint8)
    res = Image.fromarray(out, "P")
    res.putpalette(q.getpalette())
    res = res.convert("RGBA" if flat_sky else "RGB")
    if flat_sky:
        res.putdata([(0, 0, 0, 0) if p[:3] == (91, 61, 91) else p for p in res.getdata()])
    return res


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for f in sorted(RAW.glob("*.png")):
        if f.stem.endswith("_old"):  # a portrait kept to switch back to (knight_portrait.py)
            continue
        raw = Image.open(f).convert("RGB")
        k = raw.width / 96.0
        box = lambda x, y, s: raw.crop((round(x * k), round(y * k), round((x + s) * k), round((y + s) * k)))
        dark = np.asarray(raw.convert("L")).mean() < 80
        vote(box(*BUST), 42, 24, 0.85 if dark else 0.9, top=0.9 if dark else 0.0).save(OUT / f"{f.stem}_bust.png")
        if f.stem in HEADS:
            vote(box(*HEADS[f.stem]), 15, 6, 0.8, True).save(OUT / f"{f.stem}_stock.png")
    for f in OUT.glob("*.png"):  # self-check: the sizes hud.gd draws unscaled
        assert Image.open(f).size == ((42, 42) if f.stem.endswith("_bust") else (15, 15)), f
    print("HUD HEADS OK", sorted(p.name for p in OUT.glob("*.png")))

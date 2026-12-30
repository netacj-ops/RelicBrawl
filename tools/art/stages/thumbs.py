"""thumbs.py: each stage's 160 x 90 select tile (art/stages/<id>/thumb.png) from its own layers.

The old tiles were shrunk by 4.25 or 6 with smoothing and held 1,000 to 4,500 colours beside stage art of 32 to 64
(QA style audit #7). Here: the stage drawn as the view draws it, a 640 x 360 window round the platform and its
landmark (the swamp: the whole screen), each 4 x 4 (6 x 6) block averaged, an exact fraction, then cut to the
colours of the stage's own layers with no dither, so the tile is as crisp as the stage.
Usage: python -B tools/art/stages/thumbs.py [id ...]   (no id: all seven)
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
IDS = ["colosseum", "fjord", "temple", "castle", "pyramid", "causeway", "swamp"]
W, H = 960, 540
WINDOW = (160, 121, 800, 481)  # 4 x 160 by 4 x 90, round the platform (the old tiles' centre)
WHOLE = {"swamp"}  # its old tile showed the whole screen, the tree frame included: 6 x 160 by 6 x 90


def scene(folder, man):
    """The stage at game frame 0, as view/stage_view.gd draws it: layers in order, `at` may be negative, `add` adds."""
    img = np.zeros((H, W, 4), float)
    img[..., 3] = 255
    for L in man["layers"]:
        if L.get("platforms") is False:  # its picture without the platforms
            continue
        if L.get("loop") or L.get("bits"):  # these move in a fight only
            continue
        if L.get("trial"):  # a trial look (view/stage_view.gd TRIAL_LOOKS) is not the stage's tile yet
            continue
        src = np.array(Image.open(folder / L["file"]).convert("RGBA")).astype(float)
        src = src[:, :src.shape[1] // L.get("frames", {}).get("cells", 1)]  # a strip: its first drawing
        x, y = L["at"]
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + src.shape[1], W), min(y + src.shape[0], H)
        if x1 <= x0 or y1 <= y0:
            continue
        s = src[y0 - y:y1 - y, x0 - x:x1 - x]
        p = L.get("pulse")
        a = s[..., 3:] / 255.0 * L.get("alpha", 1.0) * (p["min"] + (p["max"] - p["min"]) * (0.5 + 0.5 * np.sin(2 * np.pi * p["phase"])) if p else 1.0)
        d = img[y0:y1, x0:x1, :3]
        img[y0:y1, x0:x1, :3] = np.minimum(255, d + s[..., :3] * a) if L.get("blend") == "add" else d * (1 - a) + s[..., :3] * a
    return img[..., :3]


def palette(folder, man):
    """The colours of the stage's own pictures (opaque pixels), as a PIL palette image; a layer of more than 64 (the
    castle's petals) gives its 32 that stand for it best, so its few pink petals keep their pink."""
    cols = set()
    for f in [L["file"] for L in man["layers"] if not L.get("trial") and not L.get("loop") and not L.get("bits") and L.get("platforms") is not False]:
        a = np.array(Image.open(folder / f).convert("RGBA")).reshape(-1, 4)
        own = {tuple(c[:3]) for c in np.unique(a[a[:, 3] > 0], axis=0)}
        if len(own) > 64:
            q = Image.fromarray(np.array(sorted(own), np.uint8)[None]).quantize(32, dither=Image.Dither.NONE)
            own = {tuple(q.getpalette()[k * 3:k * 3 + 3]) for k in range(32)}
        cols |= own
    assert len(cols) <= 256, len(cols)
    pal = Image.new("P", (1, 1))
    pal.putpalette([v for c in sorted(cols) for v in c] + [0, 0, 0] * (256 - len(cols)))
    return pal


def thumb(sid):
    folder = ROOT / "art/stages" / sid
    man = json.loads((folder / "stage.json").read_text(encoding="utf-8"))
    x0, y0, x1, y1 = (0, 0, W, H) if sid in WHOLE else WINDOW
    step = (x1 - x0) // 160
    win = scene(folder, man)[y0:y1, x0:x1]
    small = win.reshape(90, step, 160, step, 3).mean(axis=(1, 3))
    pal = palette(folder, man)
    out = Image.fromarray(small.round().astype(np.uint8)).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    if len(out.getcolors(99999)) > 128:  # tests/view/test_new_maps.gd
        out = out.quantize(128, dither=Image.Dither.NONE).convert("RGB")
    out.save(folder / "thumb.png")
    return out


if __name__ == "__main__":
    for sid in sys.argv[1:] or IDS:
        t = thumb(sid)
        print(sid, len(t.getcolors(99999)), "colours")

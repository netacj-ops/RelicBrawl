"""What the select's painted camp lacked, made out of the camp itself (art/ui/select/): python tools/art/ui/select_finish.py, after select_pack.py.
ground(): the trodden earth where the painted logs and fire were cut out. It was one strip laid in mirror images, and looked it; now
patches of the earth and grass about it are laid over each other and cut along the line where they differ least (image quilting).
pit(): stones round the back of the pit, where a flat patch stood in for them, and the firewood (camp_wood.png), cut from the logs."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

DIR = Path(__file__).resolve().parents[3] / "art/ui/select"
rng = np.random.default_rng(11)


def load(name):
    return np.array(Image.open(DIR / f"{name}.png").convert("RGBA"))


def seam(cost):
    """For each row the column of the cheapest way down through `cost`."""
    c = cost.copy()
    for y in range(1, len(c)):
        c[y] += np.minimum(np.minimum(np.r_[np.inf, c[y - 1, :-1]], c[y - 1]), np.r_[c[y - 1, 1:], np.inf])
    way = [int(c[-1].argmin())]
    for y in range(len(c) - 2, -1, -1):
        x = way[-1]
        lo = max(x - 1, 0)
        way.append(lo + int(c[y, lo:x + 2].argmin()))
    return np.array(way[::-1])


def quilt(high, wide, sources, bh=30, bw=52, lap=14):
    """`high` x `wide` of what is in `sources`, no patch beside its like."""
    out = np.zeros((high + bh, wide + bw, 3))
    used = []
    for y in range(0, high, bh - lap):
        for x in range(0, wide, bw - lap):
            best = None
            for _ in range(160):
                k = int(rng.integers(len(sources)))
                s = sources[k]
                sy, sx = int(rng.integers(s.shape[0] - bh + 1)), int(rng.integers(s.shape[1] - bw + 1))
                p = s[sy:sy + bh, sx:sx + bw]
                at = s.shape[1] - sx - bw if k % 2 else sx  # where that is in the picture, mirrored or not
                e = 0.0
                if x:
                    e += ((p[:, :lap] - out[y:y + bh, x:x + lap]) ** 2).mean()
                if y:
                    e += ((p[:lap] - out[y:y + lap, x:x + bw]) ** 2).mean()
                e += sum(400.0 for a in used[-40:] if a[0] == k // 2 and abs(a[1] - sy) < 20 and abs(a[2] - at) < 34)
                if best is None or e < best[0]:
                    best = (e, p, (k // 2, sy, at))
            _, p, at = best
            used.append(at)
            m = np.ones((bh, bw), bool)
            old = out[y:y + bh, x:x + bw]
            d = ((p - old) ** 2).sum(-1)
            if x:
                m &= np.arange(bw)[None] >= np.r_[seam(d[:, :lap])][:, None]
            if y:
                m &= np.arange(bh)[:, None] >= seam(d[:lap].T)[None]
            old[m] = p[m]
    return out[:high, :wide]


def ground():
    a = load("camp_ground")
    rgb = a[..., :3].astype(float)
    top, foot, left, right = 48, 140, 176, 820  # what is laid anew
    free = [rgb[140:200, 618:745], rgb[138:196, 236:362]]  # without the bowls
    free = [f[:, ::k] for f in free for k in (1, -1)]
    even = [f / np.maximum(nd.gaussian_filter(f, (16, 16, 0)).mean(-1, keepdims=True), 1) for f in free]  # their own light and shade taken off
    new = quilt(foot - top, right - left, even)
    y = np.linspace(0, 1, foot - top)[:, None]
    was = nd.gaussian_filter(rgb[:200], (12, 26, 0))[top:foot, left:right]  # as light as it was there, and toward the meadow its colour
    light = was.mean(-1, keepdims=True)
    new = new * np.maximum(light, 36)
    far = (1 - y)[..., None] ** 1.2
    new = new * (1 - far) + far * (new.mean(-1, keepdims=True) * was / light)
    soft = nd.gaussian_filter(rng.standard_normal((foot - top, right - left)), (2.2, 4.5))
    soft = soft / soft.std() * 0.22
    yy, xx = np.mgrid[top:foot, left:right]
    edge = np.minimum(np.minimum(yy - top, foot - 1 - yy) / 11.0, np.minimum(xx - left, right - 1 - xx) / 46.0)
    on = edge + soft > 0.5
    rgb[top:foot, left:right][on] = new[on]
    # the patch of light under the old fire's foot, left over in the foreground
    py, px, h, w = 198, 446, 28, 84
    p = quilt(h, w, even) * 40
    yy, xx = np.mgrid[0:h, 0:w]
    on = np.hypot((yy - h / 2) / (h / 2), (xx - w / 2) / (w / 2)) + soft[:h, :w] < 0.92
    rgb[py:py + h, px:px + w][on] = p[on]
    a[..., :3] = rgb.clip(0, 255)
    Image.fromarray(a).save(DIR / "camp_ground.png", optimize=True)


def pit():
    a = load("camp_pit")
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(float)
    # round the back: the front stones once more, seen from inside, in the fire's light
    row = rgb[35:56, 34:150][::-1]
    back = np.array(Image.fromarray(row.clip(0, 255).astype("uint8")).resize((88, 15), Image.LANCZOS)).astype(float)
    back = back * np.array([1.5, 1.05, .72]) * np.linspace(.62, 1.1, 15)[:, None, None]
    y, x = np.mgrid[0:15, 0:88]
    arch = 3.0 * ((x - 43.5) / 44.0) ** 2
    on = (y >= arch) & (y < 13.5)
    rgb[0:15, 50:138][on] = back[on]
    rgb[13:16, 50:138] = rgb[13:16, 50:138] * .3 + np.array([44, 12, 8]) * .7
    a[..., :3] = rgb.clip(0, 255)
    Image.fromarray(a).save(DIR / "camp_pit.png", optimize=True)


def wood():
    log = Image.fromarray(load("camp_log_left")).crop((26, 0, 236, 64)).rotate(-6.4, Image.BICUBIC)
    bark = np.array(log.crop((24, 16, 184, 40)))
    out = Image.new("RGBA", (132, 62))
    # middle of its foot, how long, how thick, how steep, how light
    for cx, cy, long, thick, turn, lit in [(50, 36, 86, 11, 30, .55), (84, 35, 84, 11, -33, .6), (66, 45, 104, 12, 5, .72), (42, 47, 68, 10, -14, .8), (90, 49, 66, 9, 13, .85)]:
        b = np.array(Image.fromarray(bark).resize((long, thick), Image.LANCZOS)).astype(float)
        ys = np.linspace(-1, 1, thick)[:, None]
        round_ = np.sqrt(np.clip(1 - ys ** 2 * .82, 0, 1))
        c = b[..., :3].mean(-1) / 120.0
        rgb = c[..., None] * np.array([92, 58, 42]) * lit * (.35 + .9 * round_[..., None])
        crack = nd.gaussian_filter(rng.standard_normal((thick, long)), (.6, 2.6))
        crack = crack / crack.std()
        glow = np.clip((crack - .75) * 1.6, 0, 1) * (np.abs(np.linspace(-1, 1, long))[None] < .8)
        glow = np.maximum(glow, np.clip(ys * 1.6 - .75, 0, 1) * .8)[..., None]  # from below, and in its cracks
        rgb = rgb * (1 - glow) + np.array([232, 92, 26]) * glow
        ends = np.minimum(np.arange(long), np.arange(long)[::-1])[None] < 2
        rgb = np.where(ends[..., None], np.array([120, 74, 44]) * lit, rgb)
        piece = Image.fromarray(np.dstack([rgb.clip(0, 255), np.full((thick, long), 255.0)]).astype("uint8"))
        piece = piece.resize((long * 4, thick * 4), 0).rotate(turn, Image.BICUBIC, expand=True)
        piece = piece.resize((piece.width // 4, piece.height // 4), Image.BOX)
        p = np.array(piece)
        p[..., 3] = (p[..., 3] > 127) * 255
        rim = nd.binary_erosion(p[..., 3] > 0) ^ (p[..., 3] > 0)
        p[rim, :3] = (p[rim, :3] * .45).astype("uint8")
        piece = Image.fromarray(p)
        out.paste(piece, (cx - piece.width // 2, cy - piece.height // 2), piece)
    out.save(DIR / "camp_wood.png", optimize=True)
    at = json.loads((DIR / "camp.json").read_text())
    at["camp_wood"] = [at["camp_pit"][0] + 94 - 66, at["camp_pit"][1] + 34 - 50]
    (DIR / "camp.json").write_text(json.dumps(at, separators=(",", ":")) + "\n", newline="\n")


if __name__ == "__main__":
    ground()
    pit()
    wood()

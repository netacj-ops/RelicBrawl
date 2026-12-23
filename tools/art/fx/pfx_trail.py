"""pfx_trail.py: weapon trails in pixelfx's sword-slash look, bent along each fighter's own drawn blade (the owner:
"both characters wepon trails look bad use pixle fx").

pixelfx's sword slash (C:/Users/netac/pixelfx src/fx/melee/sword-slash.js, MIT; its crescent recipe is from Sprite
Fusion's slash, MIT, Hugo Duprez) draws a crescent on an ellipse round its own stand-in. Here the same crescent is laid
along the band the blade's outer part sweeps (ronin_slash.path: the tip swinging round the hilt between drawings):
pointed at both ends (width W * sin(pi v^2.2)^0.6 along it), a white rim on the leading edge while young, cooling down
the ramp inward, with age and toward the tail, the tail fading in; a thinner echo just inside, a beat behind; a glint
at the tip as the edge arrives. Timed like ronin_slash (LEAD frames before the first active frame, FADE after).

  python -B tools/art/fx/pfx_trail.py sample   art/previews/fx/pfx_trail_sample.gif (+ .png): current trail vs this
"""
import json
import os
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import ronin_slash as rs  # noqa: E402
import wrap_slash  # noqa: E402

rs.BLADES = rs.ROOT / "tools/art/fx/ronin_blades.json"   # ronin_slash reads argv[1] as its blades file

ROOT = rs.ROOT
# the owner: "also subtle sword trails": the blade's own steel and bronze, no white top, a faint smear not a shape
STEEL_BLUE = [(44, 50, 62), (60, 68, 82), (78, 88, 104), (98, 108, 124), (118, 128, 144), (136, 146, 162), (152, 162, 178)]
BRONZE = [(64, 38, 24), (84, 52, 30), (106, 68, 38), (128, 86, 48), (148, 104, 60), (166, 120, 72), (180, 134, 84)]
WIDTH = 0.08      # the crescent's widest, as a share of the blade from the tip in (the owner: "make them less prominent")
OPACITY = 0.42    # a light trace behind the blade, not a bright shape
TAIL = 5          # path samples kept behind the head (ronin_slash's 14): a shorter arc
FADE = 3          # game frames after the last active frame (ronin_slash's 6): a quicker fade
ECHO = (0.62, 0.35, 2)
REACH = False     # no straight reach spokes to off-arc hitbox centres: under the zoomed camera they read as glitches
                  # (owner screenshot art/reference/bug_camera_3.png); the trail follows the blade arc only
MINL = 18         # px: a short or foreshortened blade still gets a crescent this deep (the Gladiator's gladius)   # the echo: inset and width as shares of WIDTH, and frames behind


def crescent(img, tips, hilts, wmax, age, ramp, alpha=1.0, inset=0.0):
    """pixelfx's crescent() along the swept tip path (tail first); writes into img (H x W x 4 float, 0-1 alpha)."""
    if len(tips) < 3:
        return
    n = len(ramp)
    T, Hh = np.array(tips, float), np.array(hilts, float)
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(T, axis=0).T))])   # resample the tip path every 0.5 px
    m = np.linspace(0, run[-1], max(3, int(run[-1] / 0.5) + 1))
    T = np.stack([np.interp(m, run, T[:, j]) for j in (0, 1)], 1)
    Hh = np.stack([np.interp(m, run, Hh[:, j]) for j in (0, 1)], 1)
    L = np.maximum(np.hypot(*(Hh - T).T), MINL)
    U = (Hh - T) / L[:, None]                                   # inward, toward the hilt
    v = np.linspace(0, 1, len(T))
    w = wmax * L * np.sin(np.pi * v ** 2.2) ** 0.6
    T = T + U * (inset * wmax * L)[:, None]
    x0, y0 = np.floor(T.min(0) - wmax * L.max() - 2).astype(int)
    x1, y1 = np.ceil(T.max(0) + wmax * L.max() + 2).astype(int)
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, img.shape[1]), min(y1, img.shape[0])
    if x1 <= x0 or y1 <= y0:
        return
    ys, xs = np.mgrid[y0:y1, x0:x1]
    P = np.stack([xs + 0.5, ys + 0.5], -1).reshape(-1, 1, 2)
    D = P - T[None]                                             # pixels x samples x 2
    s = (D * U[None]).sum(-1)                                   # depth inward from the rim
    lat = np.abs(D[..., 0] * U[None, :, 1] - D[..., 1] * U[None, :, 0])
    q = s / np.maximum(w[None], 1e-6)
    ok = (q >= -0.5 / np.maximum(w[None], 1e-6)) & (q <= 1) & (w[None] >= 0.35) & (lat <= 0.75)
    k = np.where(ok.any(1), np.argmax(np.where(ok, -lat, -1e9), 1), -1)
    on = k >= 0
    kk, qq = k[on], np.clip(q[np.arange(len(k))[on], k[on]], 0, 1)
    vv = v[kk]
    ci = np.where((qq < 0.15) & (age < 0.25), 1, np.round(qq * (n - 1) * 0.75 + age * 2.4 - vv * 0.8 + 1.4))   # a softer rim: one step down
    col = np.array(ramp, float)[n - 1 - np.clip(ci, 0, n - 1).astype(int)] / 255
    a = np.minimum(1, vv / 0.4) * alpha
    flat = img[y0:y1, x0:x1].reshape(-1, 4)
    idx = np.nonzero(on)[0]
    keep = a > flat[idx, 3]
    flat[idx[keep], :3], flat[idx[keep], 3] = col[keep], a[keep]
    img[y0:y1, x0:x1] = flat.reshape(y1 - y0, x1 - x0, 4)


def glint(img, x, y, r, ramp, a):
    """pixelfx's sparkle: a small four-point star."""
    for k in range(-r, r + 1):
        for px, py, c in ((x + k, y, ramp[-2]), (x, y + k, ramp[-2])):
            if 0 <= px < img.shape[1] and 0 <= py < img.shape[0]:
                f = a * (1 - abs(k) / (r + 1))
                if f > img[py, px, 3]:
                    img[py, px] = (*(np.array(c if k else ramp[-1]) / 255), f)


def cells(blades, at, active, length, size, ramp, move=None, body=None):
    """One RGBA cell a game frame from `start`: the trail of every active range (blades: {hilt, tip} or None a drawing)."""
    start = max(0, active[0][0] - rs.LEAD)
    end = min(length - 1, active[-1][1] + FADE)
    out = []
    for g in range(start, end + 1):
        img = np.zeros((size[1], size[0], 4))
        for a0, a1 in active:
            g0 = max(0, a0 - rs.LEAD)
            if not g0 <= g <= a1 + FADE:
                continue
            first, last = rs.drawing_at(at, g0), rs.drawing_at(at, a1)
            pts, idx = rs.path(blades, first, last)
            if len(pts) < 2:
                continue
            fade = max(0, g - a1) / FADE
            age = (g - g0) / max(1, a1 + FADE - g0)
            for lag, inset, wid, alpha, rmp in ((0, 0.0, WIDTH, OPACITY, ramp),):   # no echo: subtle
                head = idx[rs.drawing_at(at, max(g0, min(g - lag, a1))) - first]
                tail = max(0, head - TAIL) + int(min(head, TAIL) * fade ** 0.7)
                seg = pts[tail:head + 1]
                crescent(img, [p[0] for p in seg], [p[1] for p in seg], wid * (1 - fade * 0.55), age, rmp, alpha,
                         inset)
        cell = (np.clip(img, 0, 1) * 255).astype(np.uint8)
        if move is not None:          # the Ronin: a hitbox centre the trail and blade miss gets a faint thin reach (ANIM-7)
            for a0, a1 in active:
                if a0 <= g <= a1:
                    pts, idx = rs.path(blades, rs.drawing_at(at, max(0, a0 - rs.LEAD)), rs.drawing_at(at, a1))
                    tip = pts[idx[rs.drawing_at(at, g) - rs.drawing_at(at, max(0, a0 - rs.LEAD))]][0] if pts else None
                    me = body[rs.drawing_at(at, g)] if body is not None else None
                    for c in rs.centres(move, g):
                        src = tip
                        if src is None and me is not None:   # no sword found in this swing: from his nearest drawn pixel
                            ys, xs = np.nonzero(me[..., 3])
                            k = int(np.hypot(xs - c[0], ys - c[1]).argmin())
                            src = np.array([xs[k], ys[k]], float)
                        if src is not None and rs.nearest(Image.fromarray(cell), c, blades[rs.drawing_at(at, g)]) > rs.GAP:
                            lay = Image.new("RGBA", size)
                            rs.reach(ImageDraw.Draw(lay), src, c, 0.4)
                            la = np.array(lay)
                            la[..., 3] = (la[..., 3] * OPACITY * 0.5).astype(np.uint8)   # fainter than the crescent: a hint
                            cell = over(cell, la)
                        if rs.nearest(Image.fromarray(cell), c, blades[rs.drawing_at(at, g)]) > rs.GAP + 0.5:
                            MISSES.append((g, c.tolist()))
        out.append(cell)
    return start, out


MISSES = []


def build():
    """All moves: art/fx/<fighter>/<move>.png + slash.json (the Ronin's replaces ronin_slash.py's arcs; the Gladiator's
    is new). Optional argv[2]: a folder with katana.json and short_sword.json (proposed hitboxes) instead of content/moves."""
    note = ("{}'s weapon trails, one sheet a move: `frames` cells of `cell` in a row, drawn in his own cell (anchor on "
            "his ground point, facing right; flip with facing), one cell a game frame (`ticks`) from the move's "
            "state_frame `start`. Over his frame, under the hit effects. Made by tools/art/fx/pfx_trail.py: pixelfx's "
            "sword-slash crescent (MIT) laid along his drawn blade.")
    mv = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "content/moves"   # a folder: katana.json, short_sword.json
    hits = {"ronin": json.loads((mv / "katana.json").read_text(encoding="utf-8"))["moves"],
            "gladiator": json.loads((mv / "short_sword.json").read_text(encoding="utf-8"))["moves"]}
    for who in sys.argv[3:] or ("ronin", "gladiator"):
        out = pathlib.Path(os.environ.get("TRAIL_OUT", ROOT / "art/fx")) / who   # TRAIL_OUT: a scratch folder for samples
        out.mkdir(parents=True, exist_ok=True)
        names = list(json.loads(rs.BLADES.read_text(encoding="utf-8"))["moves"])   # the 16 attacks, both fighters
        names = [m for m in names if m in os.environ.get("TRAIL_MOVES", m).split(",")]   # TRAIL_MOVES: a sample's few
        man = {"_note": note.format("The " + who.capitalize()), "slash": {}}
        for m in names:
            blades, at, active, length, size = (ronin if who == "ronin" else gladiator)(m)
            MISSES.clear()
            strip = np.array(Image.open(ROOT / ("tools/art/boxes/strips" if who == "ronin" else "art/frames") / who / f"{m}.png").convert("RGBA"))
            body = [strip[:, 256 * i:256 * (i + 1)] for i in range(strip.shape[1] // 256)]
            start, cs = cells(blades, at, active, length, size, STEEL_BLUE if who == "ronin" else BRONZE,
                              hits[who][m] if REACH else None, body)
            assert not MISSES, (who, m, MISSES)
            img, cols = wrap_slash.sheet(cs)
            img.save(out / f"{m}.png")
            man["slash"][m] = {"file": f"{m}.png", "cell": list(size), "anchor": [112, 144],
                               "frames": len(cs), "ticks": 1, "start": start}
            if cols:
                man["slash"][m]["cols"] = cols
        for f in out.glob("*.png"):
            if f.stem not in man["slash"]:
                f.unlink()
        (out / "slash.json").write_text(json.dumps(man, indent=1) + chr(10), encoding="utf-8")
        wrap_slash.crop(out)  # the empty space off every sheet
        print("PFX TRAIL OK", who, {m: e["frames"] for m, e in man["slash"].items()})


# ---------------------------------------------------------------- the two fighters' data
def ronin(move):
    b = json.loads(rs.BLADES.read_text(encoding="utf-8"))["moves"][move]
    return b["blades"], b["at"], b["active"], b["len"], (256, 160)


REF = ROOT / "art/previews/model3d/refine"
STEEL = [(138, 141, 146), (201, 202, 201), (236, 238, 232)]   # refine_frames.py's baked swoosh colours


def gsword(a):
    """The Gladiator's gladius in a cell: the most elongated bright grey run (his shield rim, skin and sleeves are
    coloured or compact). (hilt, tip) as (x, y), or None where it is edge-on or hidden."""
    from scipy import ndimage
    rgb = a[..., :3].astype(int)
    grey = (a[..., 3] > 0) & (rgb.max(-1) - rgb.min(-1) < 34) & (rgb.sum(-1) / 3 > 95)
    lab, n = ndimage.label(grey, np.ones((3, 3)))
    body = np.argwhere(a[..., 3] > 0).mean(0)
    best = None
    for k in range(1, n + 1):
        p = np.argwhere(lab == k).astype(float)
        if len(p) < 6:
            continue
        c = p.mean(0)
        w, v = np.linalg.eigh(np.cov((p - c).T) + np.eye(2) * 1e-6)
        u = v[:, -1]
        al = (p - c) @ u
        length, el = al.max() - al.min(), np.sqrt(w[-1] / max(w[0], 1e-3))
        if length >= 12 and el >= 3 and (best is None or length * el > best[0]):
            if (body - c) @ u > 0:
                u, al = -u, -al
            best = (length * el, c + u * al.min(), c + u * al.max())
    return None if best is None else (best[1][::-1], best[2][::-1])


def gladiator(move):
    """His dense-redraw strips (art/frames/gladiator, 256x160 cells, anchor 112,144), the blade measured in each."""
    e = json.loads((ROOT / "art/frames/gladiator/gladiator.json").read_text(encoding="utf-8"))["anims"][move]
    strip = np.array(Image.open(ROOT / "art/frames/gladiator" / e["png"]).convert("RGBA"))
    blades = []
    for i in range(e["frames"]):
        r = gsword(strip[:, 256 * i:256 * (i + 1)])
        blades.append({"hilt": [float(r[0][0]), float(r[0][1])], "tip": [float(r[1][0]), float(r[1][1])]} if r else None)
    return blades, e["at"], e["active"], e["len"], (256, 160)


def gladiator_old(move):
    """The old 3D-render strips (192 cells), for the first samples."""
    meta = json.loads((REF / "raw" / f"{move}_A.json").read_text(encoding="utf-8"))
    mirror = {d["at"]: bool(d.get("mirror")) for d in json.loads(
        (ROOT / "tools/art/model3d/anims_refine" / f"{move}.json").read_text(encoding="utf-8"))["drawings"]}
    blades = []
    for d in meta["drawings"]:
        hx, hy, tx, ty = d["blade"]
        if mirror.get(d["at"]):
            hx, tx = 191 - hx, 191 - tx
        blades.append({"hilt": [hx, hy], "tip": [tx, ty]} if np.hypot(tx - hx, ty - hy) > 3 else None)
    return blades, [d["at"] for d in meta["drawings"]], meta["active"], meta["len"], (192, 160)


def gladiator_clean(move, scratch):
    """His game strip without the baked swoosh: each swoosh pixel (a STEEL colour that a fresh pixelize of the raw
    render does not have there) takes the fresh render's pixel."""
    import subprocess
    subprocess.run([sys.executable, "-B", str(ROOT / "tools/art/model3d/pixelize_hf.py"), "--raw", str(REF / "raw"),
                    "--anim", move, "--gear", "A", "--out", str(scratch)], check=True, capture_output=True)
    meta = json.loads((REF / "raw" / f"{move}_A.json").read_text(encoding="utf-8"))
    mirror = {d["at"]: bool(d.get("mirror")) for d in json.loads(
        (ROOT / "tools/art/model3d/anims_refine" / f"{move}.json").read_text(encoding="utf-8"))["drawings"]}
    strip = np.array(Image.open(ROOT / f"art/frames/gladiator/{move}.png").convert("RGBA"))
    for i, d in enumerate(meta["drawings"]):
        fresh = Image.open(scratch / "frames" / d["file"]).convert("RGBA")
        if mirror.get(d["at"]):
            fresh = fresh.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        fresh = np.array(fresh)
        cell = strip[:, 192 * i:192 * (i + 1)]
        swoosh = np.zeros(cell.shape[:2], bool)
        for c in STEEL:
            swoosh |= (cell[..., :3] == c).all(-1) & (cell[..., 3] > 0)
        swoosh &= (fresh != cell).any(-1)
        cell[swoosh] = fresh[swoosh]
    return strip


# ---------------------------------------------------------------- the owner's sample
def over(a, b):
    """b over a, both RGBA uint8."""
    fa, fb = a[..., 3:] / 255, b[..., 3:] / 255
    o = fb + fa * (1 - fb)
    rgb = (b[..., :3] * fb + a[..., :3] * fa * (1 - fb)) / np.maximum(o, 1e-6)
    return np.concatenate([rgb, o * 255], -1).astype(np.uint8)


def old_cell(sheet, s, k, size):
    """Cell k of an existing trail sheet, in the body's cell: the sheet has its own cell and anchor (wrap_slash.crop)."""
    (w, h), cols = s["cell"], s.get("cols", 1 << 30)
    x, y = k % cols * w, k // cols * h
    out = Image.new("RGBA", size)
    out.paste(Image.fromarray(sheet[y:y + h, x:x + w]), (112 - s["anchor"][0], 144 - s["anchor"][1]))
    return np.array(out)


def sample():
    scratch = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path("D:/RelicBrawl-work/scratch/fable-refine/pfx")
    moves = [("ronin", m) for m in ("jab1", "jab2", "nair", "fair")] + \
            [("gladiator", m) for m in ("jab1", "jab2", "nair", "fair")]
    rows = []
    slash = json.loads((ROOT / "art/fx/ronin/slash.json").read_text(encoding="utf-8"))["slash"]
    for who, m in moves:
        blades, at, active, length, (cw, ch) = (ronin if who == "ronin" else gladiator)(m)
        start, new = cells(blades, at, active, length, (cw, ch), STEEL_BLUE if who == "ronin" else BRONZE)
        if who == "ronin":
            strip = np.array(Image.open(ROOT / f"tools/art/boxes/strips/ronin/{m}.png").convert("RGBA"))
            old_strip = strip
            s = slash[m]
            old_sheet = np.array(Image.open(ROOT / "art/fx/ronin" / s["file"]).convert("RGBA"))
        else:
            old_strip = np.array(Image.open(ROOT / f"art/frames/gladiator/{m}.png").convert("RGBA"))
            strip = gladiator_clean(m, scratch)
        frames = []
        for g in range(length):
            i = rs.drawing_at(at, g)
            body_new, body_old = strip[:, cw * i:cw * (i + 1)], old_strip[:, cw * i:cw * (i + 1)]
            if who == "ronin":
                k = g - s["start"]
                old = over(body_old, old_cell(old_sheet, s, k, (cw, ch))) if 0 <= k < s["frames"] else body_old
            else:
                old = body_old
            k = g - start
            t = new[k] if 0 <= k < len(new) else np.zeros_like(body_new)
            nw = over(body_new, t) if who == "ronin" else over(t, body_new)   # his old trail sat over / under him
            frames.append((old, nw))
        rows.append((who, m, frames, cw))
    # one GIF: per row the move's old | new, game speed, each move padded to the longest
    n = max(len(f) for _, _, f, _ in rows)
    BG = np.array([84, 72, 66, 255], np.uint8)
    out = []
    for g in range(n + 10):
        lines = []
        for who, m, frames, cw in rows:
            old, nw = frames[min(g, len(frames) - 1)]
            pad = np.zeros((160, 256 - cw, 4), np.uint8)
            line = np.concatenate([old, pad, nw, pad], 1)
            lines.append(line[40:160])
        page = np.concatenate([np.concatenate(lines[:4], 0), np.concatenate(lines[4:], 0)], 1)
        bg = np.broadcast_to(BG, page.shape).copy()
        out.append(Image.fromarray(over(bg, page)[..., :3]).resize((page.shape[1] * 2, page.shape[0] * 2), Image.NEAREST))
    dst = ROOT / "art/previews/fx"
    dst.mkdir(parents=True, exist_ok=True)
    out[0].save(dst / "pfx_trail_sample.gif", save_all=True, append_images=out[1:], duration=50, loop=0)
    # a still: each move at its first active frame + 1
    still = []
    for who, m, frames, cw in rows:
        a0 = (ronin if who == "ronin" else gladiator)(m)[2][0][0]
        old, nw = frames[min(a0 + 1, len(frames) - 1)]
        pad = np.zeros((160, 256 - cw, 4), np.uint8)
        still.append(np.concatenate([old, pad, nw, pad], 1)[40:160])
    page = np.concatenate([np.concatenate(still[:4], 0), np.concatenate(still[4:], 0)], 1)
    Image.fromarray(over(np.broadcast_to(BG, page.shape).copy(), page)[..., :3]).resize(
        (page.shape[1] * 2, page.shape[0] * 2), Image.NEAREST).save(dst / "pfx_trail_sample.png")
    print("PFX TRAIL SAMPLE OK", dst / "pfx_trail_sample.gif")


if __name__ == "__main__":
    if sys.argv[1:2] == ["sample"]:
        sample()
    if sys.argv[1:2] == ["build"]:
        build()

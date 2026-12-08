"""Turn drawn animation sheets (Higgsfield, PLAN §2.4) into game frames.

  python tools/art/frames.py art/frames/specs/gladiator.json [--only run fsmash] [--preview DIR] [--gif]

A sheet is a grid of figures on a flat background, read left to right, top to bottom. The image model's
"pixel art" has no true pixel grid, so each figure is re-pixelled here: every source pixel is snapped to
the warrior's own colours (taken from his reference still), and each game pixel takes the colour most of
its source pixels voted for. Frames are then lined up on one ground point and written as one strip per
animation, with the game frame each drawn frame starts on (from art/anims/timings.json for attacks).

Spec (art/frames/specs/<warrior>.json):
  {"warrior": "gladiator", "ref": "art/reference/gladiator/concept_b_native.png", "class": "short_sword",
   "px": 3.4,                 source pixels per game pixel at 1k (use 6.8 for a 2k sheet); "scale" on a sheet multiplies it
   "sheets": {"run": {"src": "art/reference/frames/gladiator_run.png", "grid": [4, 2], "art_job": "<job id>",
              "anims": [{"name": "run", "cells": [0, 1, 2, 3], "loop": true, "len": 20, "anchor": "body"}]},
              "fsmash": {"src": ..., "grid": [4, 2],
              "anims": [{"name": "fsmash", "cells": [0, 1, 2, 3, 4, 5, 6, 7],
                         "roles": ["ready", "windup", "windup", "swing", "hit", "follow", "recover", "ready"], "anchor": "back_foot"}]}}}
An anim may give "at": [game frame each drawn frame starts on] to set the timing by hand, "nudge": [[dx, dy], ...]
to shift single frames, "mirror": true to flip, and "air": true when the feet need not reach the ground line.
Anchors: "body" = middle of the hips (walks, runs, jumps), "back_foot" / "front_foot" = that foot stays put
(planted attacks), "centre" = middle of the figure.
"""
import argparse, json, pathlib
import numpy as np
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = ROOT / "art"
CELL = (192, 160)        # one frame's canvas in game pixels
ANCHOR = (96, 144)       # where the fighter's ground point sits in it
ROLES = ("ready", "windup", "swing", "hit", "follow", "recover")


def palette_of(ref, colours=30):
    """The warrior's colours: a median cut of his reference still's opaque pixels."""
    im = np.array(Image.open(ROOT / ref).convert("RGBA"))
    px = im[im[..., 3] > 0][:, :3]
    strip = Image.fromarray(px.reshape(1, -1, 3))
    q = strip.quantize(colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    pal = np.array(q.getpalette()[:colours * 3], np.uint8).reshape(-1, 3)
    used = np.unique(np.array(q))
    return pal[used].astype(float)


def find_figures(im, cols, rows, tol=60):
    """Each grid cell's figure box and the background mask. The figure is the tallest run of filled rows
    in its cell, so a frame number under it is left out."""
    H, W = im.shape[:2]
    bg = np.median(np.concatenate([im[:4].reshape(-1, 3), im[-4:].reshape(-1, 3)]), axis=0)
    mask = np.abs(im - bg).sum(-1) > tol
    boxes = []
    for r in range(rows):
        for c in range(cols):
            y0, y1, x0, x1 = r * H // rows, (r + 1) * H // rows, c * W // cols, (c + 1) * W // cols
            m = mask[y0:y1, x0:x1]
            filled, runs, s = m.sum(1) > 2, [], None
            for i, v in enumerate(list(filled) + [False]):
                if v and s is None:
                    s = i
                if not v and s is not None:
                    runs.append((s, i)); s = None
            if not runs:
                boxes.append(None); continue
            a, b = max(runs, key=lambda t: t[1] - t[0])
            xs = np.nonzero(m[a:b].sum(0) > 1)[0]
            boxes.append((x0 + xs[0], y0 + a, x0 + xs[-1] + 1, y0 + b))
    return boxes, mask


def repixel(im, mask, box, px, pal):
    """One figure at game size: (RGBA array, how sure the votes were 0..1). Tries a few grid phases and
    keeps the crispest."""
    x0, y0, x1, y1 = box
    pad = int(px * 2)
    x0, y0, x1, y1 = max(0, x0 - pad), max(0, y0 - pad), min(im.shape[1], x1 + pad), min(im.shape[0], y1 + pad)
    src, m = im[y0:y1, x0:x1], mask[y0:y1, x0:x1]
    idx = np.abs(src[:, :, None, :] - pal[None, None]).sum(-1).argmin(-1)      # nearest of the warrior's colours
    idx = np.where(m, idx, len(pal))                                           # the last index = background
    h, w = idx.shape
    best = None
    for fy in range(3):
        for fx in range(3):
            ox, oy = fx * px / 3, fy * px / 3
            gx = ((np.arange(w) + ox) / px).astype(int); gy = ((np.arange(h) + oy) / px).astype(int)
            nw, nh = gx.max() + 1, gy.max() + 1
            # votes count more near the middle of a game pixel, where the source is not blended with its neighbours
            wx = 1.0 - np.abs(((np.arange(w) + ox) / px) % 1 - 0.5) * 1.4; wy = 1.0 - np.abs(((np.arange(h) + oy) / px) % 1 - 0.5) * 1.4
            votes = np.zeros((nh, nw, len(pal) + 1))
            np.add.at(votes, (gy[:, None].repeat(w, 1), gx[None].repeat(h, 0), idx), wy[:, None] * wx[None])
            win = votes.argmax(-1); sure = (votes.max(-1) / (votes.sum(-1) + 1e-9))
            score = sure[win < len(pal)].mean() if (win < len(pal)).any() else 0
            if best is None or score > best[0]:
                best = (score, win)
    score, win = best
    out = np.zeros(win.shape + (4,), np.uint8)
    on = win < len(pal)
    out[on, :3] = pal[win[on]].astype(np.uint8); out[on, 3] = 255
    return despeckle(out), float(score)


def despeckle(a):
    """Drop single pixels that float alone and fill single-pixel holes."""
    on = a[..., 3] > 0
    p = np.pad(on, 1)
    n = sum(np.roll(np.roll(p, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy, dx) != (0, 0))[1:-1, 1:-1]
    a = a.copy()
    a[on & (n == 0)] = 0
    holes = ~on & (n == 8)
    for y, x in zip(*np.nonzero(holes)):
        a[y, x] = a[y, x - 1]
    return a


def anchor_of(fig, mode):
    """(x, ground y) in the figure's own pixels."""
    on = fig[..., 3] > 0
    ys, xs = np.nonzero(on)
    h = ys.max() + 1
    if mode == "centre":
        return float(xs.mean()), h
    if mode in ("back_foot", "front_foot"):
        fx = np.nonzero(on[int(h * 0.93):].any(0))[0]         # what touches the ground
        gaps = np.nonzero(np.diff(fx) > 3)[0]
        if len(gaps):                                         # two feet: take the back (left) or the front one
            foot = fx[:gaps[0] + 1] if mode == "back_foot" else fx[gaps[-1] + 1:]
        else:
            foot = fx
        return float(foot.mean()), h
    band = on[int(h * 0.48):int(h * 0.68)]                    # "body": the hips
    bx = np.nonzero(band.any(0))[0]
    return float(np.median(np.nonzero(band)[1])) if len(bx) else float(xs.mean()), h


def timing(anim, n, cls_t):
    """(the game frame each drawn frame starts on, the move's length, problems). Attacks are placed by role:
    the hit poses sit on the active frames, a swing takes the 1-2 frames just before, the wind-up shares the
    rest of the start-up, and the frames after the hit share the end lag."""
    length = anim.get("len") or cls_t.get("len")
    assert length, f"{anim['name']}: give len (it is not an attack with class timings)"
    if "at" in anim:
        return anim["at"], length, []
    roles, windows = anim.get("roles"), anim.get("active", cls_t.get("active"))
    if not roles or not windows:                              # a loop or a plain sequence: even spacing
        return [round(i * length / n) for i in range(n)], length, []
    assert len(roles) == n and all(r in ROLES for r in roles), f"{anim['name']}: roles must be one of {ROLES}, one per frame"
    hits = [i for i, r in enumerate(roles) if r == "hit"]
    assert hits, f"{anim['name']}: no hit frame"
    problems = []
    windows = windows[:len(hits)] if len(hits) < len(windows) else windows
    if len(hits) < len(anim.get("active", cls_t.get("active"))):
        problems.append(f"{len(anim.get('active', cls_t.get('active')))} active windows but only {len(hits)} hit frames")
    groups, k = [], 0                                         # hit frames shared among the windows, in order
    for w in range(len(windows)):
        take = max(1, round(len(hits) / len(windows))) if w < len(windows) - 1 else len(hits) - k
        groups.append(hits[k:k + take]); k += take
    at = [None] * n
    for g, (a, b) in zip(groups, windows):
        for j, i in enumerate(g):
            at[i] = a + round(j * (b - a + 1) / len(g))
    a0, a1 = windows[0][0], windows[-1][1]
    pre = list(range(hits[0]))                                # start-up: wind-up poses, then the swing
    swing = []
    while pre and roles[pre[-1]] == "swing":
        swing.insert(0, pre.pop())
    each = 2 if a0 - len(pre) >= 2 * len(swing) else 1
    s0 = a0 - each * len(swing)
    for j, i in enumerate(swing):
        at[i] = s0 + j * each
    if pre:
        lead = (1 if s0 <= 6 else 2) if roles[pre[0]] == "ready" and len(pre) > 1 else 0
        at[pre[0]] = 0
        rest = pre[1:] if lead else pre
        for j, i in enumerate(rest):
            at[i] = lead + round(j * (s0 - lead) / len(rest))
    for g0, g1, (_, b), (a, _) in zip(groups, groups[1:], windows, windows[1:]):   # between two hits
        mid = list(range(g0[-1] + 1, g1[0]))
        for j, i in enumerate(mid):
            at[i] = b + 1 + round(j * (a - b - 1) / len(mid))
    post = list(range(hits[-1] + 1, n))                       # end lag: the hit pose is held a moment first
    tail = length - (a1 + 1)
    hold = min(3, tail // 4)
    wts = [{"follow": 2.0, "recover": 3.0, "ready": 1.0}.get(roles[i], 2.0) for i in post]
    t = a1 + 1 + hold
    for i, w in zip(post, wts):
        at[i] = min(round(t), length - 1); t += (tail - hold) * w / sum(wts)
    want = list(at)
    for i in range(1, n):                                     # never out of order
        if at[i] <= at[i - 1]:
            at[i] = at[i - 1] + 1
    late = [i for i in hits if at[i] != want[i]]
    if late:
        problems.append(f"too many frames before the hit: the hit pose would show on frame {at[late[0]]}, not {want[late[0]]} (cut a wind-up frame)")
    if at[-1] >= length:
        problems.append(f"timing runs past the move's {length} frames: {at}")
    return at, length, problems


def build(spec_path, only=None, preview=None, gif=False):
    spec = json.loads(pathlib.Path(spec_path).read_text(encoding="utf-8"))
    w = spec["warrior"]
    pal = palette_of(spec["ref"])
    timings = json.loads((ART / "anims/timings.json").read_text(encoding="utf-8"))["classes"].get(spec.get("class", ""), {})
    out_dir = ART / "frames" / w; out_dir.mkdir(parents=True, exist_ok=True)
    man_path = out_dir / f"{w}.json"
    man = json.loads(man_path.read_text(encoding="utf-8")) if man_path.exists() else {}
    man.update({"warrior": w, "cell": list(CELL), "anchor": list(ANCHOR)}); man.setdefault("anims", {})
    report, waiting = {}, []
    for sname, sheet in spec["sheets"].items():
        if not any(only is None or a["name"] in only for a in sheet["anims"]):
            continue
        if not (ROOT / sheet["src"]).exists():
            waiting.append(sname); continue
        im = np.array(Image.open(ROOT / sheet["src"]).convert("RGB")).astype(float)
        cols, rows = sheet["grid"]
        boxes, mask = find_figures(im, cols, rows)
        px = spec["px"] * sheet.get("scale", 1.0) * im.shape[1] / 1344.0 if spec.get("px_at_1344", True) else spec["px"]
        ground = {}                                           # one ground line per sheet row: where the lowest feet stand
        for r in range(rows):
            bottoms = [b[3] for b in boxes[r * cols:(r + 1) * cols] if b]
            ground[r] = max(bottoms) if bottoms else None
        for anim in sheet["anims"]:
            name = anim["name"]
            if only is not None and name not in only:
                continue
            cells = anim["cells"]; n = len(cells)
            strip = Image.new("RGBA", (CELL[0] * n, CELL[1]))
            problems, sures = [], []
            for k, c in enumerate(cells):
                if boxes[c] is None:
                    problems.append(f"frame {k}: cell {c} is empty"); continue
                fig, sure = repixel(im, mask, boxes[c], px, pal); sures.append(sure)
                ys, xs = np.nonzero(fig[..., 3] > 0)
                fig = fig[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
                if anim.get("mirror"):
                    fig = fig[:, ::-1]
                mode = anim.get("anchor", "body")
                ax, h = anchor_of(fig, mode)
                if mode in ("back_foot", "front_foot"):       # that foot stays where it stood in the first frame, whose hips sit on the ground point
                    if k == 0:
                        foot0 = ax - anchor_of(fig, "body")[0]
                    ax -= foot0
                lift = round((ground[c // cols] - boxes[c][3]) / px)   # how far this frame's feet are above the sheet row's ground line
                dx, dy = (anim.get("nudge") or [[0, 0]] * n)[k]
                x = k * CELL[0] + ANCHOR[0] - round(ax) + dx; y = ANCHOR[1] - h - lift + dy
                if x < k * CELL[0] or x + fig.shape[1] > (k + 1) * CELL[0] or y < 0:
                    problems.append(f"frame {k}: does not fit the {CELL[0]} x {CELL[1]} cell")
                strip.alpha_composite(Image.fromarray(fig), (max(x, 0), max(y, 0)))
                if lift > 1 and not anim.get("air") and not anim.get("loop"):
                    problems.append(f"frame {k}: feet {lift} px above the ground line (set air, or nudge)")
            at, length, tp = timing(anim, n, timings.get(name, {}))
            problems += tp
            if sures and min(sures) < 0.45:
                problems.append(f"soft source: only {min(sures):.2f} of each pixel's votes agree (use a 2k sheet)")
            strip.save(out_dir / f"{name}.png")
            t = {**timings.get(name, {}), **({"active": anim["active"]} if "active" in anim else {})}
            man["anims"][name] = {"png": f"{name}.png", "frames": n, "at": at, "len": length, "loop": bool(anim.get("loop")),
                                  **({"active": t["active"]} if "active" in t else {}), **({"charge": t["charge"]} if "charge" in t else {}),
                                  **({"roles": anim["roles"]} if anim.get("roles") else {}),
                                  "art_source": f"higgsfield {sheet.get('model', 'gpt_image_2_6')} sheet (job {sheet.get('art_job', '?')}), re-pixelled and aligned by tools/art/frames.py"}
            report[name] = {"frames": n, "at": at, "len": length, "sure": round(min(sures), 2) if sures else 0, "problems": problems}
            if preview:
                show(strip, man["anims"][name], pathlib.Path(preview), name, gif)
    man_path.write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    if waiting:
        print(f"{w}: {len(waiting)} sheets not drawn yet: {' '.join(waiting)}")
    return report


def frame_at(entry, t):
    """Which drawn frame shows on game frame t. view/frame_player.gd does the same."""
    t = t % entry["len"] if entry["loop"] else min(max(t, 0), entry["len"] - 1)
    return max(i for i, a in enumerate(entry["at"]) if a <= t)


def show(strip, entry, out, name, gif, scale=3):
    """A contact strip with each frame's game-frame span (red = it covers an active frame), and a GIF at game speed."""
    out.mkdir(parents=True, exist_ok=True)
    n = entry["frames"]; W, H = CELL
    box = strip.getbbox() or (0, 0, W, H)                     # show only the part of the cell the frames use
    cols = np.nonzero(np.array(strip)[..., 3].reshape(H, n, W).any((0, 1)))[0]
    x0, x1, y0 = max(0, int(cols.min()) - 4), min(W, int(cols.max()) + 5), max(0, box[1] - 4)
    sheet = Image.new("RGB", ((x1 - x0) * scale * n, (H - y0) * scale + 14), (176, 178, 196))
    d = ImageDraw.Draw(sheet)
    act = [f for a, b in entry.get("active", []) for f in range(a, b + 1)]
    cells = []
    for k in range(n):
        c = Image.new("RGBA", (W, H), (176, 178, 196, 255)); ImageDraw.Draw(c).line([(0, ANCHOR[1]), (W, ANCHOR[1])], fill=(110, 112, 130, 255))
        ImageDraw.Draw(c).line([(ANCHOR[0], ANCHOR[1]), (ANCHOR[0], ANCHOR[1] + 3)], fill=(200, 60, 60, 255))
        c.alpha_composite(strip.crop((k * W, 0, (k + 1) * W, H))); c = c.crop((x0, y0, x1, H)).resize(((x1 - x0) * scale, (H - y0) * scale), Image.NEAREST)
        cells.append(c); sheet.paste(c.convert("RGB"), (k * (x1 - x0) * scale, 14))
        end = (entry["at"][k + 1] if k + 1 < n else entry["len"]) - 1
        hot = any(entry["at"][k] <= f <= end for f in act)
        d.rectangle([k * (x1 - x0) * scale, 0, (k + 1) * (x1 - x0) * scale - 2, 13], fill=(190, 50, 50) if hot else (60, 62, 76))
        d.text((k * (x1 - x0) * scale + 4, 1), f"{k}: f{entry['at'][k]}-{end}", fill="white")
    sheet.save(out / f"{name}.png")
    if gif:
        fr = [cells[frame_at(entry, t)].convert("RGB") for t in range(entry["len"])]
        pal = fr[0].quantize(128, dither=Image.Dither.NONE)
        q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
        q[0].save(out / f"{name}.gif", save_all=True, append_images=q[1:], duration=33, loop=0)   # 33 ms a game frame: half speed, GIFs cannot do 16.7


def self_check():
    """timing(): every drawn frame gets a start, in order, and the hit poses cover the active frames."""
    t = {"len": 46, "active": [[14, 17]], "charge": 6}
    at, n, pr = timing({"name": "x", "roles": ["ready", "windup", "windup", "swing", "hit", "follow", "recover", "ready"]}, 8, t)
    assert n == 46 and not pr and at == [0, 2, 7, 12, 14, 21, 29, 42], at
    at, n, pr = timing({"name": "j", "roles": ["windup", "hit", "recover"]}, 3, {"len": 18, "active": [[4, 5]]})
    assert not pr and at[0] == 0 and at[1] == 4 and 5 < at[2] < 18, at
    at, n, pr = timing({"name": "run", "len": 20, "loop": True}, 8, {})
    assert at == [0, 2, 5, 8, 10, 12, 15, 18] and frame_at({"at": at, "len": 20, "loop": True}, 21) == 0, at
    two = {"len": 46, "active": [[8, 10], [16, 18]]}                       # a front hit, then a back hit
    at, n, pr = timing({"name": "d", "roles": ["windup", "windup", "hit", "swing", "hit", "follow", "recover"]}, 7, two)
    assert not pr and at[2] == 8 and 10 < at[3] < 16 and at[4] == 16 and at[5] > 18, at
    at, n, pr = timing({"name": "late", "roles": ["ready", "windup", "windup", "windup", "windup", "swing", "hit", "recover"]}, 8, {"len": 18, "active": [[4, 5]]})
    assert pr and "before the hit" in pr[0], pr
    at, n, pr = timing({"name": "buff", "len": 50, "active": [], "roles": ["ready", "windup", "follow", "recover"]}, 4, {})
    assert at == [0, 12, 25, 38] and not pr, at


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("spec"); ap.add_argument("--only", nargs="*"); ap.add_argument("--preview"); ap.add_argument("--gif", action="store_true")
    a = ap.parse_args()
    self_check()
    rep = build(a.spec, a.only, a.preview, a.gif)
    bad = 0
    for name, r in rep.items():
        print(f"{name}: {r['frames']} frames over {r['len']} game frames, start at {r['at']}, vote share {r['sure']}" + ("".join(f"\n  PROBLEM {p}" for p in r["problems"])))
        bad += len(r["problems"])
    raise SystemExit(1 if bad else 0)

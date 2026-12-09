"""Render the quality pass (refine.py) next to the game's frames and make the owner's before/after files. Writes
only art/previews/model3d/refine/; the game's frames (art/frames/gladiator) are not touched.

  python -B tools/art/model3d/refine_frames.py render [move ...]   Blender (render_hf.py --blade), pixelize_hf.py, the
                                                                  swoosh (trail) -> art/previews/model3d/refine
  python -B tools/art/model3d/refine_frames.py show [move ...]     before_after_<move>.gif and .mp4 (game speed, 3x),
                                                                  <move>_sheet.png (every new drawing, 3x)
  python -B tools/art/model3d/refine_frames.py reach               reach.md: the blade tip in every attack's hit drawings,
                                                                  old blade and new, against the hitboxes (content/moves)
"Before" is art/previews/model3d/mvp (the game's strips). A GIF frame is 20 ms at best, so the GIFs show 5 game frames
in 6 (true speed, a little less smooth); the .mp4 files are 60 frames a second.
"""
import json, math, pathlib, shutil, subprocess, sys

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
from PIL import Image, ImageDraw
import mvp_frames as mf
import sheet_ab as sa
import refine

ROOT = HERE.parents[2]
OLD, NEW, ANIMS = mf.MVP, mf.PREV / "refine", HERE / "anims_refine"
BLADE = 1.2                     # the blade's new length against the bought model's (the owner: "a little longer")
SAMPLE = ["walk", "run", "fsmash", "hit"]
STEEL = [(138, 141, 146, 255), (201, 202, 201, 255), (236, 238, 232, 255)]     # the swoosh, oldest to newest
S = 3


def blender(anim, out, blade, only=None):
    mf.run([mf.BLENDER, "-b", HERE / "gladiator_hf.blend", "--factory-startup", "--python-exit-code", "1",
            "--python", HERE / "render_hf.py", "--", "--anim", anim, "--gear", "A", "--out", out, "--blade", blade,
            *(["--only", *only] if only is not None else [])], "RENDER OK", anim)


def trail(m):
    """Draw each swing drawing's swoosh under him: the outer part of the blade's path since the drawing before, widest
    and brightest where the blade is now, thinning to its tip where it was. Then rebuild the strip."""
    meta = json.loads((NEW / "raw" / f"{m}_A.json").read_text(encoding="utf-8"))
    for d in meta["drawings"]:
        if "trail" not in d:
            continue
        f = NEW / "frames" / d["file"]
        im = Image.open(f).convert("RGBA")
        under = Image.new("RGBA", im.size)
        dr, path = ImageDraw.Draw(under), d["trail"]
        n = len(path) - 1
        inner = lambda p, k: (p[0] + (p[2] - p[0]) * k, p[1] + (p[3] - p[1]) * k)
        for i in range(n):
            a, b = path[i], path[i + 1]
            ka, kb = 0.9 - 0.55 * i / n, 0.9 - 0.55 * (i + 1) / n          # from the tip only, to most of the blade
            dr.polygon([inner(a, ka), a[2:], b[2:], inner(b, kb)], fill=STEEL[min(2, i * 3 // n)])
        under.alpha_composite(im)
        under.save(f)
    files = [NEW / "frames" / d["file"] for d in meta["drawings"]]
    strip = Image.new("RGBA", (192 * len(files), 160))
    for i, f in enumerate(files):
        strip.paste(Image.open(f), (192 * i, 0))
    strip.save(NEW / f"{m}_A.png")


def render(moves):
    def one(m):
        blender(ANIMS / f"{m}.json", NEW / "raw", BLADE)
        mf.run([sys.executable, "-B", HERE / "pixelize_hf.py", "--raw", NEW / "raw", "--anim", m, "--gear", "A",
                "--out", NEW], "PIXELIZE OK", m)
        trail(m)
        return m
    import concurrent.futures as cf
    with cf.ThreadPoolExecutor(mf.WORKERS) as ex:
        for m in ex.map(one, moves):
            print("REFINE RENDER OK", m, flush=True)


# ---------------------------------------------------------------- before / after
def shown(meta, t):
    return max(i for i, d in enumerate(meta["drawings"]) if d["at"] <= t)


def ground_of(folder, m):
    act = json.loads(((ANIMS if folder == NEW else HERE / "anims") / f"{m}.json").read_text(encoding="utf-8"))
    return act.get("ground")


def before_after(m, pause=30):
    """Both versions at game speed, side by side. A cycle plays as view/main.gd plays it at the game's full speed
    (the phase moves by speed / the cycle's own "ground" a frame) over ground ticks moving at that speed."""
    sides = [("now in the game", OLD), (f"refined, blade x{BLADE}", NEW)]
    seqs = [sa.load(str(d), m, "A") for _, d in sides]
    bx = sa.box(seqs)
    bx = (bx[0], bx[1], bx[2], max(bx[3], 150))
    cw, ch, top = (bx[2] - bx[0]) * S, (bx[3] - bx[1]) * S, 22
    cyc = m in refine.SPEED
    P = refine.SPEED.get(m)
    total = 120 if cyc else max(meta["len"] for meta, _ in seqs) + pause
    frames = []
    for t in range(total):
        img = Image.new("RGBA", (cw * 2, top + ch + 8), sa.BG)
        dr = ImageDraw.Draw(img)
        for k, ((label, folder), (meta, ims)) in enumerate(zip(sides, seqs)):
            if cyc:
                i = int(t * P / ground_of(folder, m)) % len(ims)
                label += f" ({P / ground_of(folder, m):.2f} drawings a frame)"
            else:
                i = shown(meta, min(t, meta["len"] - 1))
            sa.text(img, (k * cw + 6, 3), label)
            tile = Image.new("RGBA", (bx[2] - bx[0], bx[3] - bx[1]), sa.BG)
            td = ImageDraw.Draw(tile)
            td.line((0, 144 - bx[1], tile.width, 144 - bx[1]), fill=mf.GROUND)
            if cyc:
                x = (-P * t) % 24
                while x < tile.width:
                    td.line((x, 145 - bx[1], x, 148 - bx[1]), fill=mf.GROUND)
                    x += 24
            tile.alpha_composite(ims[i].crop(bx))
            img.paste(tile.resize((cw, ch), Image.NEAREST), (k * cw, top))
            if not cyc and any(lo <= t <= hi for lo, hi in meta["active"]):
                dr.rectangle((k * cw + 4, top + ch + 1, (k + 1) * cw - 4, top + ch + 6), fill=mf.RED)
        frames.append(img.convert("RGB"))
    tmp = NEW / "_mp4"
    shutil.rmtree(tmp, ignore_errors=True); tmp.mkdir()
    for t, f in enumerate(frames):
        f.save(tmp / f"{t:04d}.png")
    w, h = frames[0].size
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "60", "-i", str(tmp / "%04d.png"),
                    "-vf", f"pad={w + w % 2}:{h + h % 2}", "-pix_fmt", "yuv420p", "-crf", "12",
                    str(NEW / f"before_after_{m}.mp4")], check=True)
    shutil.rmtree(tmp)
    gif = [frames[k * 6 // 5] for k in range(total * 5 // 6)]               # 50 a second: true speed
    pal = gif[0].quantize(255, dither=Image.Dither.NONE)
    gif = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in gif]
    gif[0].save(NEW / f"before_after_{m}.gif", save_all=True, append_images=gif[1:], duration=20, loop=0)
    print(f"before_after_{m}.gif / .mp4: {total} game frames")


def sheet(m):
    meta, ims = sa.load(str(NEW), m, "A")
    bx = sa.box([(meta, ims)])
    w, h, cols = (bx[2] - bx[0]) * S, (bx[3] - bx[1]) * S + 16, min(len(ims), 10)
    img = Image.new("RGBA", (cols * w, -(-len(ims) // cols) * h), sa.BG)
    for i, (d, im) in enumerate(zip(meta["drawings"], ims)):
        x, y = i % cols * w, i // cols * h
        tile = Image.new("RGBA", (bx[2] - bx[0], bx[3] - bx[1]), sa.BG)
        ImageDraw.Draw(tile).line((0, 144 - bx[1], tile.width, 144 - bx[1]), fill=mf.GROUND)
        tile.alpha_composite(im.crop(bx))
        img.paste(tile.resize((w, h - 16), Image.NEAREST), (x, y + 16))
        sa.text(img, (x + 4, y + 1), f"{d['at']}" + (" HIT" if mf.hits(meta, d) else ""))
    img.convert("RGB").save(NEW / f"{m}_sheet.png")
    print(f"{m}_sheet.png: {len(ims)} drawings")


# ---------------------------------------------------------------- the blade's reach against the hitboxes
def reach():
    """For every attack as the game plays it now (tools/art/model3d/anims): where the blade's tip is in the drawings
    shown on the active frames, with the old blade and the new, against the move's hitboxes. Game art px from the
    ground point, x forward, y up; a hitbox's numbers are sim px, and the view draws the world at 2 art px a sim px."""
    out = {}
    for k in (1.0, BLADE):
        d = NEW / f"probe_{k}"
        for m in mf.ATTACKS:
            src = HERE / "anims" / f"{m}.json"
            if not (d / f"{m}_A.json").exists() or (d / f"{m}_A.json").stat().st_mtime < src.stat().st_mtime:
                blender(src, d, k, only=[])                             # no drawing rendered: the blade's places only
        out[k] = {m: json.loads((d / f"{m}_A.json").read_text(encoding="utf-8")) for m in mf.ATTACKS}
    moves = json.loads((ROOT / "content/moves/short_sword.json").read_text(encoding="utf-8"))["moves"]
    rows = ["| Move | Hitbox (id, frames) | Hitbox middle, art px | Hitbox far edge, art px | Old tip | New tip | Tip to far edge, old / new | Reach grows, art px (sim px) |",
            "|---|---|---|---|---|---|---|---|"]
    for m in mf.ATTACKS:
        for hb in moves[m]["hitboxes"]:
            tips = []
            for k in (1.0, BLADE):
                meta = out[k][m]
                ds = [d for d in meta["drawings"] if d["at"] <= hb["to"] and d["at"] + d["hold"] - 1 >= hb["from"]]
                # the drawing whose tip is furthest along the hitbox's own direction from his middle
                ux, uy = hb["x"], -hb["y"] - 20
                n = math.hypot(ux, uy) or 1.0
                tip = max(((d["blade"][2] - 96, 144 - d["blade"][3]) for d in ds),
                          key=lambda p: (p[0] * ux + (p[1] - 40) * uy) / n)
                tips.append(tip)
            grow = math.hypot(tips[1][0] - tips[0][0], tips[1][1] - tips[0][1])      # how far the tip moved out
            cx, cy, rad = 2 * hb["x"], -2 * hb["y"], 2 * hb["r"]
            ux, uy = cx, cy - 40
            n = math.hypot(ux, uy) or 1.0
            far = (cx + rad * ux / n, cy + rad * uy / n)
            gap = [math.hypot(far[0] - t[0], far[1] - t[1]) * (1 if (far[0] - t[0]) * ux + (far[1] - t[1]) * uy > 0 else -1)
                   for t in tips]
            rows.append(f"| {m} | {hb['id']}, {hb['from']}-{hb['to']} | ({cx}, {cy}) r {rad} | ({far[0]:.0f}, {far[1]:.0f}) | "
                        f"({tips[0][0]:.0f}, {tips[0][1]:.0f}) | ({tips[1][0]:.0f}, {tips[1][1]:.0f}) | "
                        f"{gap[0]:+.0f} / {gap[1]:+.0f} | " + ("0 (a shield bash)" if m in ("jab2", "dash_attack") else
                                                               f"{grow:.1f} ({grow / 2:.1f})") + " |")
    (NEW / "reach.md").write_text("\n".join(rows) + "\n", encoding="utf-8")
    print("\n".join(rows))


if __name__ == "__main__":
    step, rest = (sys.argv[1], sys.argv[2:]) if len(sys.argv) > 1 else ("all", [])
    NEW.mkdir(exist_ok=True)
    if step in ("all", "render"):
        render(rest or SAMPLE)
    if step in ("all", "show"):
        for m in rest or SAMPLE:
            before_after(m)
            sheet(m)
    if step == "reach":
        reach()

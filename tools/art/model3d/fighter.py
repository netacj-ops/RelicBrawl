"""One fighter through the art steps of docs/pipeline/NEW_FIGHTER.md, from his settings file fighters/<name>.json.
The steps are the Gladiator's own scripts (build_hf.py, render_hf.py, pixelize_hf.py, refine_frames.py,
mvp_frames.py), pointed at the fighter's files; nothing here writes the Gladiator's.

  python -B tools/art/model3d/fighter.py <name> build             tools/art/model3d/<name>_hf.blend from art/models/<name>
                                                                  (git ignores *.blend: it is remade, never committed)
  python -B tools/art/model3d/fighter.py <name> anims [move ...]  fighters/<name>_anims.py -> anims_<name>/<move>.json
  python -B tools/art/model3d/fighter.py <name> render [move ...] Blender, pixels, swoosh -> art/previews/model3d/<name>
  python -B tools/art/model3d/fighter.py <name> sample [move ...] <name>_sample.gif and .mp4: him beside the Gladiator
                                                                  at game speed (default idle run jab1 fsmash)
"""
import importlib, json, pathlib, shutil, subprocess, sys

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent), str(HERE / "fighters")]
from PIL import Image, ImageDraw
import refine_frames as rf          # the Gladiator's refined pipeline; its mvp_frames (mf) and sheet_ab (sa)
mf, sa = rf.mf, rf.sa

ROOT = HERE.parents[2]
SAMPLE = ["idle", "run", "jab1", "fsmash"]


def setup(name):
    """Point the Gladiator's scripts at this fighter's files."""
    cfg = json.loads((HERE / "fighters" / f"{name}.json").read_text(encoding="utf-8"))
    prev, anims = ROOT / cfg["previews"], HERE / f"anims_{name}"
    rf.NEW = mf.MVP = prev
    rf.ANIMS = mf.ANIMS = anims
    rf.BLEND, rf.FIGHTER, rf.BLADE = HERE / f"{name}_hf.blend", ["--fighter", name], cfg.get("blade", 1.0)
    mf.FR = ROOT / cfg["frames"]
    mf.CLS = json.loads((ROOT / "art/anims/timings.json").read_text(encoding="utf-8"))["classes"][cfg["moves"]]
    prev.mkdir(parents=True, exist_ok=True)
    anims.mkdir(exist_ok=True)
    return cfg, prev, anims


def build(name):
    r = subprocess.run([mf.BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "--python",
                        str(HERE / "build_hf.py"), "--", "--fighter", name], capture_output=True, text=True)
    print("\n".join(l for l in r.stdout.splitlines() if l.startswith(("GEAR", "JOINT", "FEET", "BUILD"))))
    assert "BUILD OK" in r.stdout, r.stdout[-2000:] + r.stderr[-2000:]


def write_anims(name, anims, moves):
    gen = importlib.import_module(f"{name}_anims")
    for m in moves or gen.NAMES:
        a = gen.make(m)
        (anims / f"{m}.json").write_text(json.dumps(a, indent=1), encoding="utf-8")
        print(f"ANIMS OK {m}: {len(a['drawings'])} drawings at {[d['at'] for d in a['drawings']]}")


def sample(name, prev, moves):
    """Him and the Gladiator side by side at game speed, one move after another, each shown twice: the motion sample
    the owner sees before any big batch."""
    glad = mf.PREV / "refine"
    S, top, pause = 3, 22, 24
    seqs = {m: (sa.load(str(glad), m, "A"), sa.load(str(prev), m, "A")) for m in moves}
    bx = sa.box([s for pair in seqs.values() for s in pair])
    bx = (bx[0], bx[1], bx[2], max(bx[3], 150))
    cw, ch = (bx[2] - bx[0]) * S, (bx[3] - bx[1]) * S
    acts = {who: {m: json.loads((d / f"{m}.json").read_text(encoding="utf-8")) for m in moves}
            for who, d in (("gladiator", HERE / "anims_refine"), (name, rf.ANIMS))}
    frames = []
    for m in moves:
        pair = seqs[m]
        grounds = [acts[w][m].get("ground") for w in ("gladiator", name)]
        cyc = all(g is not None for g in grounds)
        total = 120 if cyc or all(meta["loop"] for meta, _ in pair) else 2 * (max(meta["len"] for meta, _ in pair) + pause)
        for t in range(total):
            img = Image.new("RGBA", (cw * 2, top + ch + 8), sa.BG)
            dr = ImageDraw.Draw(img)
            for k, ((meta, ims), who, g) in enumerate(zip(pair, ("Gladiator", name.capitalize()), grounds)):
                if cyc:                 # as view/main.gd plays a cycle at full speed: one drawing a frame
                    i, label = t % len(ims), f"{who}: {m}, {g:.2f} px a frame"
                else:
                    tt = t % meta["len"] if meta["loop"] else min(t % (total // 2), meta["len"] - 1)
                    i, label = rf.shown(meta, tt), f"{who}: {m}, {meta['len']} frames"
                    if not meta["loop"] and any(lo <= tt <= hi for lo, hi in meta["active"]):
                        dr.rectangle((k * cw + 4, top + ch + 1, (k + 1) * cw - 4, top + ch + 6), fill=mf.RED)
                sa.text(img, (k * cw + 6, 3), label)
                tile = Image.new("RGBA", (bx[2] - bx[0], bx[3] - bx[1]), sa.BG)
                td = ImageDraw.Draw(tile)
                td.line((0, 144 - bx[1], tile.width, 144 - bx[1]), fill=mf.GROUND)
                if cyc:
                    x = (-g * t) % 24
                    while x < tile.width:
                        td.line((x, 145 - bx[1], x, 148 - bx[1]), fill=mf.GROUND)
                        x += 24
                tile.alpha_composite(ims[i].crop(bx))
                img.paste(tile.resize((cw, ch), Image.NEAREST), (k * cw, top))
            frames.append(img.convert("RGB"))
    tmp = prev / "_mp4"
    shutil.rmtree(tmp, ignore_errors=True); tmp.mkdir()
    for t, f in enumerate(frames):
        f.save(tmp / f"{t:04d}.png")
    w, h = frames[0].size
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "60", "-i", str(tmp / "%04d.png"),
                    "-vf", f"pad={w + w % 2}:{h + h % 2}", "-pix_fmt", "yuv420p", "-crf", "12",
                    str(prev / f"{name}_sample.mp4")], check=True)
    shutil.rmtree(tmp)
    gif = [frames[k * 6 // 5] for k in range(len(frames) * 5 // 6)]         # 50 a second: true speed (a GIF's best)
    pal = gif[0].quantize(255, dither=Image.Dither.NONE)
    gif = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in gif]
    gif[0].save(prev / f"{name}_sample.gif", save_all=True, append_images=gif[1:], duration=20, loop=0)
    print(f"SAMPLE OK {prev / (name + '_sample.gif')} and .mp4: {len(frames)} game frames, {moves}")


if __name__ == "__main__":
    assert len(sys.argv) > 2, __doc__
    name, step, rest = sys.argv[1], sys.argv[2], sys.argv[3:]
    cfg, prev, anims = setup(name)
    if step == "build":
        build(name)
    elif step == "anims":
        write_anims(name, anims, rest)
    elif step == "render":
        write_anims(name, anims, rest)
        rf.render(rest or importlib.import_module(f"{name}_anims").NAMES)
    elif step == "sample":
        sample(name, prev, rest or SAMPLE)
    else:
        sys.exit(__doc__)

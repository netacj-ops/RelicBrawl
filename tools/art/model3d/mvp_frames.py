"""The Higgsfield Gladiator's MVP set: every move the game plays (docs/MVP.md 8.6) with gear A (sword and tall shield,
the short_sword class), rendered from his action files and written in the game's frame format (PLAN 12.4), so
view/frame_player.gd plays them with no code change.

  python -B tools/art/model3d/mvp_frames.py render [move ...]   Blender (render_hf.py), then pixelize_hf.py, WORKERS
                                                                moves at a time -> art/previews/model3d/mvp
  python -B tools/art/model3d/mvp_frames.py game                art/frames/gladiator/<move>.png + gladiator.json (the
                                                                drawn frames these replace go to art/frames/_drawn_backup)
  python -B tools/art/model3d/mvp_frames.py sheet               art/previews/model3d/gladiator_mvp.png (every drawing, 2x,
                                                                hit drawings underlined in red, ground or ledge drawn in)
                                                                and gladiator_mvp_attacks.gif (the 15 attacks, game speed),
                                                                gladiator_mvp_cycles.gif (walk and run on moving ground)
  python -B tools/art/model3d/mvp_frames.py check               check_hf.py on the moves he stands in (planted feet, the
                                                                ground row), then no drawing may touch its cell's edge
With no step: render, game, sheet. Action files: tools/art/model3d/anims/<move>.json (make_anims.py: walk run jab1
fsmash; make_mvp.py: the rest). Needs tools/art/model3d/gladiator_hf.blend (run_hf.sh builds it).
"""
import concurrent.futures as cf, json, math, pathlib, shutil, subprocess, sys

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]
import numpy as np
from PIL import Image, ImageDraw
import sheet_ab as sa                   # load, box, text, BG: the owner's sheets and GIFs look the same
import make_mvp as mm                   # corner(): where the ledge is in a ledge move's drawing
import frames as drawn                  # tools/art/frames.py frame_at(): as view/frame_player.gd

ROOT = HERE.parents[2]
BLENDER = "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
PREV = ROOT / "art/previews/model3d"
ANIMS = HERE / "anims"                  # the action files (refine_frames.py points this at anims_refine)
MVP, FR, BK = PREV / "mvp", ROOT / "art/frames/gladiator", ROOT / "art/frames/_drawn_backup"
CLS = json.loads((ROOT / "art/anims/timings.json").read_text(encoding="utf-8"))["classes"]["short_sword"]
ATTACKS = ["jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "usmash", "dsmash",
           "nair", "fair", "bair", "uair", "dair"]
MOVES = ["idle", "victory", "walk", "run", "skid", "crouch", "jumpsquat", "jump", "fall", "double_jump", "land",
         "tumble", "ledge_hang", "ledge_climb", "ledge_roll", "shield", "dizzy", "roll_f", "roll_b", "spot_dodge",
         "air_dodge", "hit"] + ATTACKS
AIR = {"jump", "fall", "double_jump", "tumble", "air_dodge", "nair", "fair", "bair", "uair", "dair"}
LEDGE = {"ledge_hang": 0, "ledge_climb": 40, "ledge_roll": 112}       # how far back the corner moves (make_mvp.corner)
STANDING = [m for m in MOVES if m not in AIR and m not in LEDGE]      # check_hf.py's ground checks apply
ROLES = {"jab1": ["ready", "windup", "hit", "follow", "recover", "ready"],                   # make_anims.py writes
         "fsmash": ["ready", "windup", "windup", "windup", "swing", "hit", "hit", "follow", "recover", "recover",
                    "ready"]}                                                                 # none for these two
SOURCE = ("3D: Higgsfield body and gear A (docs/ai_assets.md), posed by tools/art/model3d/anims/{}.json, "
          "rendered and pixelled by tools/art/model3d/mvp_frames.py")
WORKERS = 4
RED, GROUND, STAGE = (200, 30, 30, 255), (140, 140, 152, 255), (112, 104, 96, 255)


def run(cmd, ok, what):
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True)
    assert ok in r.stdout, f"{what}: {r.stdout[-1500:]}{r.stderr[-1500:]}"


def render(moves):
    def one(m):
        run([BLENDER, "-b", HERE / "gladiator_hf.blend", "--factory-startup", "--python-exit-code", "1",
             "--python", HERE / "render_hf.py", "--", "--anim", ANIMS / f"{m}.json", "--gear", "A",
             "--out", MVP / "raw"], "RENDER OK", m)
        run([sys.executable, "-B", HERE / "pixelize_hf.py", "--raw", MVP / "raw", "--anim", m, "--gear", "A",
             "--out", MVP], "PIXELIZE OK", m)
        mirror(m)
    bad = []
    with cf.ThreadPoolExecutor(WORKERS) as ex:
        jobs = {ex.submit(one, m): m for m in moves}
        for j in cf.as_completed(jobs):
            try:
                j.result()
                print("MVP RENDER OK", jobs[j], flush=True)
            except AssertionError as e:
                bad.append(jobs[j])
                print("MVP RENDER FAIL", e, flush=True)
    return bad


def mirror(m):
    """Flip the drawings the action file marks "mirror" left to right about the ground point (the cell's middle, as
    the game flips a fighter facing left), then rebuild the strip. The x3 GIF and 4x sheet pixelize wrote stay as
    rendered."""
    act = json.loads((ANIMS / f"{m}.json").read_text(encoding="utf-8"))
    flip = [i for i, d in enumerate(sorted(act["drawings"], key=lambda d: d["at"])) if d.get("mirror")]
    if not flip:
        return
    files = [MVP / "frames" / f"{m}_A_{i}.png" for i in range(len(act["drawings"]))]
    for i in flip:
        Image.open(files[i]).transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(files[i])
    strip = Image.new("RGBA", (192 * len(files), 160))
    for i, f in enumerate(files):
        strip.paste(Image.open(f), (192 * i, 0))
    strip.save(MVP / f"{m}_A.png")


def entry(m):
    """His game-frames entry for move m, as tools/art/frames.py writes one; checks the hit and charge drawings."""
    meta = json.loads((MVP / "raw" / f"{m}_A.json").read_text(encoding="utf-8"))
    act = json.loads((ANIMS / f"{m}.json").read_text(encoding="utf-8"))
    at = [d["at"] for d in meta["drawings"]]
    assert Image.open(MVP / f"{m}_A.png").size == (192 * len(at), 160), m
    t = CLS.get(m, {})
    e = {"png": f"{m}.png", "frames": len(at), "at": at, "len": meta["len"], "loop": meta["loop"],
         **({"active": t["active"]} if "active" in t else {}), **({"charge": t["charge"]} if "charge" in t else {}),
         **({"roles": act.get("roles") or ROLES[m]} if t else {}), **({"ground": act["ground"]} if "ground" in act else {}),
         "art_source": SOURCE.format(m)}
    if t:
        assert e["len"] == t["len"] and len(e["roles"]) == len(at), m
        for lo, hi in t["active"]:
            assert all(e["roles"][drawn.frame_at(e, f)] == "hit" for f in range(lo, hi + 1)), (m, lo, hi)
        assert "charge" not in t or e["roles"][drawn.frame_at(e, t["charge"])] == "windup", m
    return e


def game():
    man = json.loads((FR / "gladiator.json").read_text(encoding="utf-8"))
    old = {n: e for n, e in man["anims"].items() if not e["art_source"].startswith("3D:")}
    if old and not BK.exists():                 # once: keep the drawn frames these replace
        BK.mkdir(parents=True)
        (BK / ".gdignore").write_text("", encoding="utf-8")     # Godot leaves the folder alone
        for e in old.values():
            shutil.copyfile(FR / e["png"], BK / e["png"])
        (BK / "gladiator.json").write_text(json.dumps({**man, "anims": old}, indent=1) + "\n", encoding="utf-8")
    man["anims"] = {m: entry(m) for m in MOVES}
    for m in MOVES:
        shutil.copyfile(MVP / f"{m}_A.png", FR / f"{m}.png")
    (FR / "gladiator.json").write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8")
    print(f"MVP GAME OK {len(MOVES)} moves -> {FR}" + (f"; drawn {sorted(old)} kept in {BK}" if old else ""))


def scenery(m, meta, d, bx):
    """Behind a drawing: the ground row, or for a ledge move the stage where its corner is halfway through the hold."""
    def draw(dr):
        if m in LEDGE:
            cx, cz = mm.corner(d["at"] + (d["hold"] - 1) / 2, meta["len"], LEDGE[m]) if LEDGE[m] else mm.corner(0, 1, 0)
            dr.rectangle((96 + cx - bx[0], 144 - cz - bx[1], bx[2], bx[3]), fill=STAGE)
        else:
            dr.line((0, 144 - bx[1], bx[2] - bx[0], 144 - bx[1]), fill=GROUND)
    return draw


def tile(im, bx, s, under):
    c = Image.new("RGBA", (bx[2] - bx[0], bx[3] - bx[1]), sa.BG)
    under(ImageDraw.Draw(c))
    c.alpha_composite(im.crop(bx))
    return c.resize((c.width * s, c.height * s), Image.NEAREST)


def hits(m, d):
    return any(d["at"] <= hi and d["at"] + d["hold"] - 1 >= lo for lo, hi in m["active"])


def sheet(seqs, path, s=2, bar=8, labw=170):
    bx = sa.box(list(seqs.values()))
    cw, ch, most = (bx[2] - bx[0]) * s, (bx[3] - bx[1]) * s, max(len(ims) for _, ims in seqs.values())
    img = Image.new("RGBA", (labw + most * cw, len(seqs) * (ch + 18 + bar)), sa.BG)
    dr = ImageDraw.Draw(img)
    for r, (name, (meta, ims)) in enumerate(seqs.items()):
        y = r * (ch + 18 + bar)
        sa.text(img, (8, y + ch // 2), f"{name}\n{meta['len']} frames" + (", loop" if meta["loop"] else ""))
        for i, (d, im) in enumerate(zip(meta["drawings"], ims)):
            x = labw + i * cw
            sa.text(img, (x + 4, y), f"{d['at']}" + (f"-{d['at'] + d['hold'] - 1}" if d["hold"] > 1 else ""))
            img.paste(tile(im, bx, s, scenery(name, meta, d, bx)), (x, y + 18))
            if hits(meta, d):
                dr.rectangle((x + 4, y + 18 + ch + 1, x + cw - 4, y + 18 + ch + bar - 3), fill=RED)
    img.convert("RGB").save(path)
    print(f"{path.name}: {len(seqs)} moves, {img.width}x{img.height}")


def attacks_gif(seqs, path, s=2, cols=5, bar=6, pause=20):
    """The attacks side by side, each from frame 0 at once, held on its last drawing until the longest ends + pause;
    a red bar under an attack while it is active."""
    bx = sa.box(list(seqs.values()))
    cw, ch, top = (bx[2] - bx[0]) * s, (bx[3] - bx[1]) * s, 20
    rows = -(-len(seqs) // cols)
    loop = max(m["len"] for m, _ in seqs.values()) + pause
    tiles = {n: [tile(im, bx, s, scenery(n, m, d, bx)) for d, im in zip(m["drawings"], ims)]
             for n, (m, ims) in seqs.items()}
    shown = lambda m, t: max(i for i, d in enumerate(m["drawings"]) if d["at"] <= min(t, m["len"] - 1))
    live = lambda m, t: any(lo <= t <= hi for lo, hi in m["active"])
    keys = [tuple((shown(m, t), live(m, t)) for m, _ in seqs.values()) for t in range(loop)]
    starts = [t for t in range(loop) if t == 0 or keys[t] != keys[t - 1]]
    frames, durations, prev = [], [], 0
    for k, t in enumerate(starts):
        img = Image.new("RGBA", (cw * cols, rows * (top + ch + bar)), sa.BG)
        dr = ImageDraw.Draw(img)
        for n, (name, (m, _)) in enumerate(seqs.items()):
            x, y = n % cols * cw, n // cols * (top + ch + bar)
            sa.text(img, (x + 6, y + 2), name)
            img.paste(tiles[name][shown(m, t)], (x, y + top))
            if live(m, t):
                dr.rectangle((x + 4, y + top + ch + 1, x + cw - 4, y + top + ch + bar - 2), fill=RED)
        frames.append(img.convert("RGB"))
        nxt = starts[k + 1] if k + 1 < len(starts) else loop
        end = max(prev + 2, round(nxt * 10 / 6))    # 1/100 s; browsers slow any GIF frame under 20 ms to 100 ms
        durations.append((end - prev) * 10)
        prev = end
    colors = set()
    for f in frames:
        colors.update(c for _, c in f.getcolors(1 << 16))
    assert len(colors) <= 256, f"{len(colors)} colours do not fit one GIF palette"
    pal = Image.new("P", (1, 1))
    pal.putpalette([v for c in sorted(colors) for v in c])
    frames = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durations, loop=0, disposal=1, optimize=False)
    print(f"{path.name}: {len(frames)} frames, {sum(durations)} ms a loop")


def cycles_gif(seqs, path, s=3, tick=3, top=20):
    """The walk and run at full speed: one drawing a game frame over ground ticks moving back their "ground" px a
    frame, so a planted foot keeps still on the ticks. 20 ms a frame, the fastest a GIF plays (the game: 60 a second)."""
    bx = sa.box(list(seqs.values()))
    bx = (*bx[:3], max(bx[3], 144 + tick + 2))                                                 # room for the ticks
    cw, ch = (bx[2] - bx[0]) * s, (bx[3] - bx[1]) * s
    gr = {n: json.loads((ANIMS / f"{n}.json").read_text(encoding="utf-8"))["ground"] for n in seqs}
    gap = {n: m["len"] * gr[n] / round(m["len"] * gr[n] / 24) for n, (m, _) in seqs.items()}    # ticks loop each cycle
    frames = []
    for t in range(math.lcm(*(m["len"] for m, _ in seqs.values()))):
        img = Image.new("RGBA", (cw * len(seqs), top + ch), sa.BG)
        dr = ImageDraw.Draw(img)
        for k, (n, (m, ims)) in enumerate(seqs.items()):
            i = max(j for j, d in enumerate(m["drawings"]) if d["at"] <= t % m["len"])
            sa.text(img, (k * cw + 6, 2), f"{n}: ground {gr[n]:.2f} px a frame")
            img.paste(tile(ims[i], bx, s, scenery(n, m, m["drawings"][i], bx)), (k * cw, top))
            x, y = (-gr[n] * t) % gap[n], top + (144 - bx[1]) * s
            while x < bx[2] - bx[0]:
                dr.rectangle((k * cw + round(x * s), y, k * cw + round(x * s) + s - 1, y + tick * s), fill=GROUND)
                x += gap[n]
        frames.append(img.convert("RGB"))
    pal = Image.new("P", (1, 1))
    pal.putpalette([v for c in sorted({c for f in frames for _, c in f.getcolors(1 << 16)}) for v in c])
    frames = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=20, loop=0, disposal=1, optimize=False)
    print(f"{path.name}: {len(frames)} frames, {20 * len(frames)} ms a loop")


def sheets():
    seqs = {m: sa.load(str(MVP), m, "A") for m in MOVES}
    sheet(seqs, PREV / "gladiator_mvp.png")
    attacks_gif({m: seqs[m] for m in ATTACKS}, PREV / "gladiator_mvp_attacks.gif")
    cycles_gif({m: seqs[m] for m in ("walk", "run")}, PREV / "gladiator_mvp_cycles.gif")


def check():
    r = subprocess.run([sys.executable, "-B", HERE / "check_hf.py", "--dir", MVP, "--gears", "A", *STANDING])
    edge = []
    for m in MOVES:
        for d in json.loads((MVP / "raw" / f"{m}_A.json").read_text(encoding="utf-8"))["drawings"]:
            a = np.array(Image.open(MVP / "frames" / d["file"]).convert("RGBA"))[..., 3] > 0
            if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
                edge.append(d["file"])
    print(f"drawings touching their cell's edge (clipped): {edge or 'none'}")
    return 1 if r.returncode or edge else 0


def selfcheck():
    e = {"at": [0, 4, 9], "len": 18, "loop": False}
    assert [drawn.frame_at(e, f) for f in (0, 3, 4, 8, 9, 40)] == [0, 0, 1, 1, 2, 2]
    assert hits({"active": [[4, 5]]}, {"at": 2, "hold": 2}) is False and hits({"active": [[4, 5]]}, {"at": 2, "hold": 3})
    assert set(ROLES) | {m for m in ATTACKS if m not in ROLES} == set(ATTACKS) and len(MOVES) == len(set(MOVES)) == 37


if __name__ == "__main__":
    selfcheck()
    step, rest = (sys.argv[1], sys.argv[2:]) if len(sys.argv) > 1 else (None, [])
    if step == "check":
        sys.exit(check())
    if step in (None, "render") and render(rest or MOVES):
        sys.exit(1)
    if step in (None, "game"):
        game()
    if step in (None, "sheet"):
        sheets()

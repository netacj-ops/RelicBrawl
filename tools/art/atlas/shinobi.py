"""The Shinobi, from his raw drawings to the game, in one command. Run it again whenever new rows are drawn.

  python tools/art/atlas/shinobi.py            cut, place, pack: art/frames/shinobi/ (sheets, shinobi.json, chain.png, chain.json)
  python tools/art/atlas/shinobi.py look jump  a sheet of a move's cut drawings: <OUT>/look_jump.png

What is read (all under redesigns/shinobi): good.txt says which man of which raw row is a drawing, rows.txt which drawing serves for another
one, MOTIONS.md how many frames each is held. A drawing that is not there yet leaves its frames to the one before it; a move with no first
drawing at all, or fewer than HALF of its drawings, is left out and STAND_IN gives his own nearest one. The run prints both lists.
The placing of the forward tilt and the three smashes, his hands, and the way of the ball are those of the clips the owner approved
(clips/ftilt.py, fsmash.py, updown.py): they are run, not copied.
His body is only ever a whole drawing. view/chain_view.gd lays the free end of the chain and the ball from chain.json:
one row a game frame, texels from his ground point: [hand x, y, ball x, y, bow x, y, behind him, trail picture or -1], or 0 where the ball is drawn with him.
"""
import json
import re
import runpy
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
SRC = Path("D:/RelicBrawl-work/redesigns/shinobi")
OUT = Path("C:/RelicBrawl-work2/shinobi_build")
sys.path[:0] = [str(HERE), str(SRC / "clips")]
import pack  # noqa: E402
import wm  # noqa: E402  (clips/wm.py: a drawing with its hood 88 px wide, rear foot at x 0)

T = 176 / 450                   # texels a px of his raw size, as in the clips
MID = 157                       # the middle of his feet in the stand, raw px from the rear foot
CANVAS, GROUND = (720, 460), (360, 400)
HALF = 0.5
LOOPS = ["idle", "walk", "run", "crouch", "fall", "ledge_hang", "teeter", "tumble", "dizzy", "grabbed", "win", "lose", "grab_hold", "jab_rush"]
TILE = 0.4432                   # view px a texel, as the Warchief's

# Which part of him keeps its place: the rear foot (left out), "hood" its front edge (walk, run), "box" the middle of the drawing (rolling, lying),
# "air" the middle of the drawing AIR texels over the ground point.
BY = {"walk": "hood", "run": "hood", "tumble": "air", "air_dodge": "air", "hurt_air": "air", "hurt_spike": "air", "ko": "air", "thrown": "air",
      "stepped_air": "air", "footstool": "air", "lying": "box", "getup": "box", "roll_f": "box", "roll_b": "box", "tech": "box", "grabbed": "air", "grabbed_hit": "air"}
AIR = 88
HOOD = 88                       # raw px the hood's front edge is ahead of the ground point in the walk and run
# A calm breath, as in the clip shinobi_idle_calm.mp4
IDLE = [(f"idle_{n:02d}", 10) for n in (7, 3, 4, 5, 1, 5, 4, 3)]
FALL = [(f"fall_{n:02d}", 6) for n in (1, 2, 3, 4)]   # 06 to 08 sit upright: in the loop he would jerk between the two

# The measured hood (clips/look.py) is wrong where cloth or his back lies behind his eyes: only widths near the row's usual one count, else the usual
# one, by the row's height; rows of an own size have theirs here.
USUAL = {512: 91, 640: 109, 672: 112, 768: 109}
HOODS = {"dash_start_01_05_n": 75, "dash_attack_06_07_08_n": 76, "dash_attack_09_10_n": 84, "dash_attack_12_13_14_15_n": 95, "walk_run_mix_n": 89,
         "tumble_04_05_ko_01_02": 75, "air_dodge_05_06_hurt_air_03": 80, "air_dodge_01_02_03": 118, "stepped_air_01_grabbed_hit_01_grabbed_01": 85, "grabbed_02_03": 118,
         "jump_01_02_03_n": 98, "jump_02_03_04_05_n": 85, "jump_06_07_back_n": 71, "land_dj_mix3_n": 71, "double_jump_01_05_n2": 75, "double_jump_01_05_n": 78,
         "jumpsquat_land_n": 66, "fall_01_06_n": 74, "jsq_land_fall_fix_n": 72}
# The middle of the hood in the raw row, read by eye: it is what holds still in the jumps; in the air at its height in the stand.
HEAD = {"double_jump_01": 288, "double_jump_02": 640, "double_jump_03": 1167, "double_jump_04": 1444, "double_jump_05": 1803, "double_jump_06": 1084,
         "double_jump_07": 1495, "double_jump_08": 1999, "fall_01": 368, "fall_02": 822, "fall_03": 1274, "fall_04": 1741, "fall_06": 2086, "fall_07": 1349,
         "fall_08": 1765, "jump_01": 250, "jump_02": 284, "jump_03": 746, "jump_04": 1217, "jump_05": 1684, "jump_06": 359, "jump_07": 749, "jump_back_01":
         1091, "jump_back_02": 1587, "jump_back_03": 2009, "jumpsquat_01": 299, "jumpsquat_02": 287, "jumpsquat_03": 580, "land_01": 1034, "land_02": 2050,
         "land_03": 304, "land_04": 765}
IN_AIR = ("jump_", "double_jump", "fall")

STAND_IN = {  # a move not drawn yet: [its length, his own drawings instead], tools/art/atlas/pack.py
    "jumpsquat": [3, "crouch[1:2]"], "jump": [24, "footstool"], "jump_back": [18, "footstool"], "double_jump": [24, "air_dodge[1:3]"], "fall": [36, "footstool[2:2]"],
    "land": [15, "crouch[2:4]", "settle"], "turn": [10, "settle"], "ledge_hang": [48, "footstool[2:2]"], "ledge_climb": [34, "getup"], "teeter": [50, "shield"],
    "hurt_air": [15, "hurt_heavy[1:3]"], "grab_hold": [24, "pummel[1:1]"], "taunt": [94, "win"]}
NAMES = {"win": ["victory"], "hurt_light": ["hit"], "pummel": ["grab_pummel"], "grabbed": ["held"], "grabbed_hit": ["held_hit"], "footstool": ["footstool_jump"],
         "dash_start": ["dash"], "stepped_ground": ["stooled"], "stepped_air": ["tread_fall"], "land": ["land", "landing_lag"], "getup_rollf": ["getup_roll_f"], "getup_rollb": ["getup_roll_b"],
         "lying": ["lying", "down_wait"], "grab_reel": ["grab_pull"]}
STEPS = {"walk": 3.7, "run": 10.0}   # view px of ground a drawing
FIRST = ["idle", "walk", "run", "turn", "dash", "jump", "double_jump", "fall", "land", "crouch", "shield"]
LATER = r"p_|[nsud]b_|win$|lose$|ko$|jab_rush$|turn$"  # loose pieces and specials: not in this build yet; jab_rush 06 is to be redrawn; turn: its rows need their sizes and 06 is drawn mirrored; win, lose and ko are kept below
KEEP = ("win", "lose", "ko")

# One game move beside the clip's clock: (game frame, clip tick) pairs, even between them; the clip holds two turns of the charge, the game as many
# as he is held. Every number of frames is PLAN.md's: forward 19 / 5 / 34, up 13 / 5 / 33, down 10 / 11 / 30, tilt 11 / 2 / 23.
CLOCK = {"ftilt": [(0, 0), (36, 36)], "fsmash": [(0, 0), (6, 6), (6.001, 54), (19, 67), (24, 72), (58, 108)], "usmash": [(0, 0), (6, 6), (6.001, 54), (13, 60), (18, 65), (51, 102)],
         "dsmash": [(0, 0), (4, 4), (4.001, 48), (10, 54), (21, 65), (51, 97)]}
WHEEL = {"fsmash": (6, 24), "usmash": (6, 24), "dsmash": (4, 22)}   # the clip's first tick of the charge and how many a turn has
TURNS = [24, 18, 12]            # frames a turn: faster the longer it is held; the last one goes on
HELD = 181                      # tuning charge_max + charge_hold, and the frame it is let go
TRAIL = {"ftilt": (9, 15), "fsmash": (11, 23), "usmash": (9, 19), "dsmash": (8, 21)}   # game frames


def ticks() -> dict[str, list[tuple[str, int]]]:
    out: dict = {}
    for line in (SRC / "MOTIONS.md").read_text(encoding="utf-8").splitlines():
        m = re.match(r"\| (\w+?)_(\d\d) \|.*\| (\d+)[^|]*\|[^|]*\|\s*$", line)
        if m:
            out.setdefault(m[1], []).append((f"{m[1]}_{m[2]}", int(m[3])))
    return out


def alpha_box(im: Image.Image) -> tuple[int, int, int, int]:
    return im.getchannel("A").getbbox()


def small(im: Image.Image) -> Image.Image:
    """A raw drawing at game size: averaged with its transparency, hard edge."""
    return CLIP["fsmash"]["shrink"](np.asarray(im)[..., :3].astype(float), np.asarray(im)[..., 3] > 127, T)


def hood(row: str) -> None:
    """Sets the row's hood width for wm.world()."""
    im, men, *_ = wm.mc.CACHE[row]
    if row not in wm.HW and im.height in USUAL:
        near = [m[4] for m in men if 0.7 < m[4] / USUAL[im.height] < 1.3]
        wm.HW[row] = float(np.median(near)) if near else USUAL[im.height]


def placed(name: str, turned: int = 0, by: str = "") -> Image.Image:
    row = wm.mc.G[name][0]
    wm.mc.man(name)
    hood(row)
    im, ox, _ = wm.world(name)
    s = small(im)
    if turned:
        s = s.transpose(Image.ROTATE_180)
    x0, y0, x1, y1 = alpha_box(s)
    y = GROUND[1] - y1
    if name in HEAD:
        left = wm.mc.CACHE[row][1][int(wm.mc.G[name][1]) - 1][0]
        f = 88 / wm.HW[row] * T
        h = round((HEAD[name] - left) * f)
        x = GROUND[0] + round((HOOD - 44) * T) - h
        if name.startswith(IN_AIR):
            y = GROUND[1] - 176 - int(np.nonzero(np.asarray(s)[:, max(h - 4, 0):h + 5, 3].any(1))[0].min())
    elif by == "hood":
        a = np.asarray(s)[y0:y0 + round(95 * T), :, 3]
        x = GROUND[0] + round(HOOD * T) - int(np.nonzero(a.any(0))[0].max())
    elif by:
        x = GROUND[0] - (x0 + x1) // 2
        if by == "air":
            y = GROUND[1] - AIR - (y0 + y1) // 2
    else:
        x = GROUND[0] + round((ox - MID) * T)
    c = Image.new("RGBA", CANVAS)
    c.paste(s, (x, y), s)
    return c


def clip(name: str, *args: str) -> dict:
    was, sys.argv = sys.argv, [name, *args]
    try:
        return runpy.run_path(str(SRC / "clips" / (name + ".py")), run_name="clip")
    finally:
        sys.argv = was


def from_clip(k: str, e: dict) -> Image.Image:
    c = Image.new("RGBA", CANVAS)
    c.paste(e["s"], (GROUND[0] + e["p"][0] - round(MID * T), GROUND[1] + e["p"][1]), e["s"])
    return c


def tick_of(move: str, t: float) -> float:
    return float(np.interp(t, *zip(*CLOCK[move])))


def free_end(c: dict, move: str, q: float):
    """[hand, ball, bow, behind] at the clip's tick q; None where the ball is in the drawing."""
    i = int(q)
    k = c["seq"][i + c["I"]]
    if move == "ftilt":
        if k in ("d13", "s1", "s2", "st"):
            return None
        r, b = c["RUN"][i]
        h, bow = r[0], r[len(r) // 2] - (r[0] + r[-1]) / 2
    else:
        if k in c.get("NOFREE", {"s1", "s2"}):
            return None
        r, _ = c["free"](i)
        h, bow, b = r[0], r[len(r) // 2] - (r[0] + r[-1]) / 2, c["key_ball"](min(q, i + 0.999)) if i + 1 in c["B"] else c["B"][i]
    return h, np.asarray(b), bow, k in c.get("BACK", ())


def texels(p) -> list[float]:
    return [round(float((p[0] - MID) * T), 1), round(float(p[1] * T), 1)]


def phase(t: int) -> float:
    """Turns the ball has made after t held frames."""
    n = 0.0
    for turn in TURNS[:-1]:
        if t <= turn:
            return n + t / turn
        t, n = t - turn, n + 1
    return n + t / TURNS[-1]


def streak(points: list, clip_: dict) -> Image.Image | None:
    """The dark red trail behind the ball, on the canvas: its places on the last frames, oldest first."""
    a = np.zeros((CANVAS[1], CANVAS[0], 4))
    ys, xs = np.mgrid[:CANVAS[1], :CANVAS[0]]
    dark, red = np.zeros(ys.shape), np.zeros(ys.shape)
    n = len(points) - 1
    for j in range(n):
        for u in np.linspace(0, 1, 12, endpoint=False):
            g = (j + u) / n if n else 1
            p = np.asarray(points[j]) * (1 - u) + np.asarray(points[j + 1]) * u + GROUND
            w = 9 * g ** 0.7 + 1
            d = np.hypot(xs - p[0], ys - p[1]) + clip_["NOISE"][(ys // 2) % 64, (xs // 2) % 64] * w * 0.55
            v = np.ceil(g * 4) / 4
            dark[d < w] = np.maximum(dark[d < w], v)
            red[d < w * 0.55] = np.maximum(red[d < w * 0.55], v)
    al = 1 - (1 - dark * 0.42) * (1 - red * 0.5)
    for i, (c1, c2) in enumerate(zip((30, 20, 36), (112, 18, 28))):
        a[..., i] = np.where(al > 0, (c1 * dark * 0.42 * (1 - red * 0.5) + c2 * red * 0.5) / np.maximum(al, 1e-6), 0)
    a[..., 3] = al * 255
    return Image.fromarray(a.round().clip(0, 255).astype(np.uint8), "RGBA")


CLIP: dict = {}


def main() -> None:
    wm.HW.update(HOODS)
    CLIP.update(ftilt=clip("ftilt"), fsmash=clip("fsmash"), usmash=clip("updown", "u"), dsmash=clip("updown", "d"))
    cut = OUT / "cut"
    cut.mkdir(parents=True, exist_ok=True)
    for old in cut.glob("*.png"):
        old.unlink()
    lines, short, left = [], [], []

    def write(move: str, loop: bool, parts: list[tuple[Image.Image, float]]) -> None:
        for i, (im, _) in enumerate(parts, 1):
            im.save(cut / f"{move}_{i:02d}.png")
        lines.append(f"{move}: {'loop' if loop else 'once'} " + " ".join(f"d*{n:g}" for _, n in parts))

    # --- his moves without a flying ball ---
    alias = dict(wm.al)
    for move, rows in {**ticks(), "settle": [("settle_01", 5), ("settle_02", 5)]}.items():
        if move in CLOCK or move.endswith("smash_charge") or (re.match(LATER, move) and move not in KEEP):
            continue
        parts, gaps = [], []
        for name, n in {"idle": IDLE, "fall": FALL}.get(move, rows):
            turned, src = 0, name
            while src not in wm.mc.G and src in alias and alias[src] != "-":
                src, _, how = alias[src].partition("~")
                turned ^= how == "180"
            if src in wm.mc.G:
                try:
                    parts.append([placed(src, turned, BY.get(move, "")), n])
                    continue
                except ValueError as e:
                    print(f"NOT CUT: {e}")
            if alias.get(src) != "-":
                gaps.append(name[-2:])
            if parts:
                parts[-1][1] += n
            else:
                left.append(n)      # its frames go to the first drawing there is
        if parts and left:
            parts[0][1] += sum(left)
        left.clear()
        if len(gaps) > (1 - HALF) * len(rows):
            short.append(f"{move} ({len(rows) - len(gaps)} of {len(rows)})")
            continue
        if gaps:
            print(f"{move}: held longer for {' '.join(gaps)}")
        write(move, move in LOOPS, parts)

    # --- the forward tilt and the smashes: the clips' men, hands and ball ---
    chain: dict = {"anims": {}, "release": {}}
    trails: list[Image.Image] = []
    for move, clock in CLOCK.items():
        c = CLIP[move]
        length = clock[-1][0]
        rows, parts, last = [], [], None
        for t in range(length):
            q = tick_of(move, t) + 1e-6
            k = c["seq"][int(q) + c["I"]]
            if k != last:
                parts.append([from_clip(k, c["D"][k]), 0])
                last = k
            parts[-1][1] += 1
            f = free_end(c, move, q)
            rows.append([*texels(f[0]), *texels(f[1]), *(round(float(v * T), 1) for v in f[2]), int(f[3]), -1] if f else 0)
        lo, hi = TRAIL[move]
        for t in range(lo, hi + 1):
            pts = [rows[s][2:4] for s in range(max(lo - 1, t - 6), min(t, hi - 4) + 1) if rows[s]]
            if rows[t] and len(pts) > 1:
                rows[t][7] = len(trails)
                trails.append(streak(pts, c))
        write(move, False, parts)
        chain["anims"][move] = rows
        if move not in WHEEL:
            continue
        first, turn = WHEEL[move]
        rows, parts, last = [], [], None
        for t in range(HELD):
            q = first + phase(t) % 1 * turn + 1e-6
            k = c["seq"][int(q) + c["I"]]
            if k != last:
                parts.append([from_clip(k, c["D"][k]), 0])
                last = k
            parts[-1][1] += 1
            f = free_end(c, move, q)
            rows.append([*texels(f[0]), *texels(f[1]), *(round(float(v * T), 1) for v in f[2]), int(f[3]), -1])
        write(move + "_charge", False, parts)
        chain["anims"][move + "_charge"] = rows
        # let go in the middle of a turn, the ball runs on into the throw: it is ahead by the angle between, which goes in `over` frames
        start = clock[2][0]
        chain["release"][move] = {"from": int(start), "over": int(clock[3][0] - start) - 1, **({"pivot": texels((200, -34)), "flat": round(35 / 330, 3)} if move == "dsmash" else {})}

    # --- the links, the balls and the trails on one sheet ---
    c = CLIP["fsmash"]
    pieces = [c["link"](a) for a in range(0, 180, 4)] + list(c["BALLS"])
    boxes = [im.getbbox() for im in trails]
    pieces += [im.crop(b) for im, b in zip(trails, boxes)]
    spots, sheets = pack.place([im.size for im in pieces])
    assert len(sheets) == 1, "the chain's sheet is full"
    page = Image.new("RGBA", sheets[0])
    for im, (_, x, y) in zip(pieces, spots):
        page.paste(im, (x, y))
    out = pack.ROOT / "art/frames/shinobi"
    out.mkdir(parents=True, exist_ok=True)
    page.save(out / "chain.png")
    rects = [[x, y, *im.size] for im, (_, x, y) in zip(pieces, spots)]
    chain.update(links=rects[:45], balls=rects[45:49], trails=[[*r, b[0] - GROUND[0], b[1] - GROUND[1]] for r, b in zip(rects[49:], boxes)],
                 pitch=round(float(c["PITCH"] * T), 3), cap=round(c["CAP"] * T, 2))
    text = ",\n".join(f' {json.dumps(k)}: {json.dumps(v)}' for k, v in chain.items())
    (out / "chain.json").write_text("{\n" + text + "\n}\n", encoding="utf-8")

    (OUT / "moves.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    recipe = {"fighter": "shinobi", "first": FIRST, "cut": str(cut), "moves": str(OUT / "moves.txt"), "ground": GROUND, "detail": 1, "height": TILE, "names": NAMES,
              "stand_in": STAND_IN, "loops": LOOPS, "steps": STEPS, "art_source": "Drawn by an image model (docs/ai_assets.md), cut, placed and packed by tools/art/atlas/shinobi.py"}
    (OUT / "recipe.json").write_text(json.dumps(recipe), encoding="utf-8")
    print("left out, too few drawings:", ", ".join(short))
    pack.main(OUT / "recipe.json")


def look(move: str) -> None:
    files = sorted((OUT / "cut").glob(f"{move}_[0-9][0-9].png"))
    w, h = CANVAS
    sheet = Image.new("RGB", (5 * 380, (len(files) + 4) // 5 * 290), (118, 128, 112))
    d = ImageDraw.Draw(sheet)
    for i, f in enumerate(files):
        x, y = i % 5 * 380, i // 5 * 290
        im = Image.open(f).crop((GROUND[0] - 190, GROUND[1] - 250, GROUND[0] + 190, GROUND[1] + 40))
        d.line((x, y + 250, x + 380, y + 250), fill=(80, 90, 74))
        d.line((x + 190, y + 240, x + 190, y + 262), fill=(230, 60, 60))
        sheet.paste(im, (x, y), im)
        d.text((x + 4, y + 2), f.stem, fill="white")
    sheet.save(OUT / f"look_{move}.png")
    print(OUT / f"look_{move}.png")


if __name__ == "__main__":
    if sys.argv[1:2] == ["look"]:
        look(sys.argv[2])
    else:
        main()

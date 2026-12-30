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
import hashlib
import inspect
import json
import pickle
import re
import runpy
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.interpolate import CubicSpline, PchipInterpolator

HERE = Path(__file__).resolve().parent
SRC = Path("D:/RelicBrawl-work/redesigns/shinobi")
OUT = Path("C:/RelicBrawl-work2/shinobi_build")
FX = Path("C:/RelicBrawl-work2/fx_raw")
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
BY = {**{m: "air" for m in ("nair", "uair", "dair", *(a + b for a in ("fair", "bair") for b in ("", "_up", "_down")))}, **{m: "air" for m in ("nb_air", "nb_aopen", "sb_air", "sb_apull", "ub_acall", "ub_melt", "ub_out", "ub_fall", "db_air", "snare_hold")}, "sb_upper": "body", "dash_attack": "body", "grab_dash": "body", "walk": "hood", "run": "hood", "tumble": "air", "air_dodge": "air", "hurt_air": "air", "hurt_spike": "air", "ko": "air", "thrown": "air",
      "stepped_air": "air", "footstool": "air", "lying": "box", "turn": "box", "getup": "box", "roll_f": "box", "roll_b": "box", "tech": "box", "ledge_roll": "box", "grabbed": "air", "grabbed_hit": "air"}
AIR = 104
HOOD = 88                       # raw px the hood's front edge is ahead of the ground point in the walk and run
# A calm breath, as in the clip shinobi_idle_calm.mp4
IDLE = [(f"idle_{n:02d}", 10) for n in (7, 3, 4, 5, 1, 5, 4, 3)]
FALL = [(f"fall_{n:02d}", 6) for n in (1, 2, 3, 4)]   # 06 to 08 sit upright: in the loop he would jerk between the two

# The measured hood (clips/look.py) is wrong where cloth or his back lies behind his eyes: only widths near the row's usual one count, else the usual
# one, by the row's height; rows of an own size have theirs here.
USUAL = {512: 91, 640: 109, 672: 112, 768: 109}
HOODS = {"dash_start_01_05_n": 75, "dash_attack_06_07_08_n": 76, "dash_attack_09_10_n": 84, "dash_attack_12_13_14_15_n": 95, "walk_run_mix_n": 89,
         "tumble_04_05_ko_01_02": 71, "air_dodge_05_06_hurt_air_03": 106, "air_dodge_01_02_03": 107, "stepped_air_01_grabbed_hit_01_grabbed_01": 107, "grabbed_02_03": 105,
         "roll_b_04_db_throw_01": 126, "tumble_01_02_03": 107, "grab_08_11_pummel_02": 86, "shield_break_02_03_04": 100, "turn_02_04_05_06_n": 86,
         "bair_mid_05_06_bair_home_01_c": 84, "uair_06_07_c": 67, "dtilt_02_03_c": 116, "hurt_heavy_01_02_03": 99, "hurt_light_01_hurt_heavy_05_ko_01": 98,
         "nb_q1_n": 88, "nb_q2_n": 88, "nb_q3_n": 88, "rx2_n": 109, "nb_q5_n2": 92, "nb_q6_n": 96, "nb_sb_q7_n": 83, "sb_q8_n": 74, "sb_q9_n2": 87, "sb_q10_n": 87, "sb_r1_n": 92,
         "ub_call_01_02_03": 113, "ub_call_04_acall_01_02": 114, "ub_acall_03_out_01_02": 109, "ub_melt_01_02": 113, "ub_melt_03_04": 103, "ub_melt_05_06": 110,
         "ub_out_03_04_05": 104, "ub_out_06_fall_01": 124, "ub_fall_02_03": 115, "ub_land_01_02_throw_11": 113, "ub_land_03_04_throw_12": 104,
         "tumble_fix_n": 125, "snare_01_05": 71, "sb_miss_01": 100, "rx_n": 124, "sb_air_06": 98, "sb_apull_01": 108, "nb_aopen_02": 116,
         "jump_01_02_03_n": 98, "jump_02_03_04_05_n": 85, "jump_06_07_back_n": 71, "land_dj_mix3_n": 71, "double_jump_01_05_n2": 75, "double_jump_01_05_n": 78,
         "jumpsquat_land_n": 66, "fall_01_06_n": 74, "jsq_land_fall_fix_n": 72}
# The middle of the hood in the raw row, read by eye: it is what holds still in the jumps; in the air at its height in the stand.
HEAD = {"double_jump_01": 288, "double_jump_02": 640, "double_jump_03": 1167, "double_jump_04": 1444, "double_jump_05": 1803, "double_jump_06": 1084,
         "double_jump_07": 1495, "double_jump_08": 1999, "fall_01": 368, "fall_02": 822, "fall_03": 1274, "fall_04": 1741, "fall_06": 2086, "fall_07": 1349,
         "fall_08": 1765, "jump_01": 250, "jump_02": 284, "jump_03": 746, "jump_04": 1217, "jump_05": 1684, "jump_06": 359, "jump_07": 749, "jump_back_01":
         1091, "jump_back_02": 1587, "jump_back_03": 2009, "jumpsquat_01": 299, "jumpsquat_02": 287, "jumpsquat_03": 580, "land_01": 1034, "land_02": 2050,
         "land_03": 304, "land_04": 765}
# Repairs of single drawings, in the raw row's pixels: ["wipe", corner points], ["chain", from, to, how far it sags], ["ball", place], ["piece", a drawing of the row it is in, corner points there, how far it moves], ["floor"]: the floor line drawn under him.
REPAIR = {
    "grab_11": [["wipe", (925, 100), (1400, 100), (1400, 710), (960, 710), (960, 500), (940, 470), (925, 440)], ["piece", "grab_cross_05", [(1234, 335), (1330, 335), (1330, 440), (1290, 440), (1262, 386), (1246, 386), (1234, 372)], (-317, 63)]],
    "grab_hold_02": [["wipe", (105, 445), (150, 432), (158, 434), (162, 440), (170, 455), (130, 500), (105, 500)]],
    "grab_hold_03": [["wipe", (540, 480), (578, 478), (588, 484), (590, 500), (560, 530), (540, 530)]],
    "grab_dash_09": [["wipe", (40, 560), (94, 551), (102, 560), (106, 572), (70, 605), (40, 605)]],
    "throw_u_02": [["wipe", (1274, 100), (1340, 100), (1340, 160), (1284, 150), (1276, 140)], ["wipe", (1192, 140), (1222, 138), (1226, 170), (1192, 172)], ["chain", (1190, 158), (1234, 148), 0]],
    "throw_u_03": [["wipe", (75, 480), (120, 480), (126, 490), (126, 512), (75, 512)]],
    "ledge_hang_01": [["piece", "ledge_hang_01", [(955, 25), (1125, 25), (1125, 95), (955, 95)], (-816, -43)]],
    "ledge_hang_03": [["piece", "ledge_hang_01", [(955, 25), (1125, 25), (1125, 95), (955, 95)], (-408, -43)]],
    "uair_06": [["wipe", (392, 95), (720, 95), (720, 215), (470, 215), (392, 140)]],
    "uair_07": [["wipe", (1394, 95), (1700, 95), (1700, 250), (1394, 250)]],
    "dair_08": [["wipe", (1155, 303), (1200, 303), (1200, 430), (1155, 430)]],
    "utilt_13": [["wipe", (1206, 100), (1500, 100), (1500, 430), (1206, 430)]],
    "utilt_10": [["wipe", (1455, 150), (1545, 150), (1570, 185), (1545, 205), (1500, 200), (1500, 290), (1455, 290)]],
    "dtilt_05": [["wipe", (1030, 385), (1092, 385), (1092, 450), (1030, 450)], ["chain", (1008, 408), (1094, 418), 10]],
    "nair_land_01": [["wipe", (775, 462), (1000, 448), (1012, 440), (1012, 490), (775, 490)]],
    "double_jump_03": [["wipe", (905, 165), (985, 165), (985, 255), (905, 255)], ["ball", (948, 212)]],
    "lose_06": [["wipe", [612, 281], [632, 281], [633, 295], [624, 309], [612, 301]], ["wipe", [647, 298], [659, 298], [659, 312], [643, 312]], ["wipe", [487, 420], [542, 412], [553, 424], [503, 474], [487, 474]]],
    "lose_07": [["wipe", [1139, 355], [1157, 355], [1157, 367], [1140, 370]], ["wipe", [1147, 382], [1164, 380], [1164, 394], [1147, 394]], ["wipe", [949, 399], [1000, 391], [1001, 415], [960, 427], [949, 421]]],
    "ko_01": [["wipe", (985, 380), (1036, 380), (1034, 400), (1000, 414), (985, 410)]],
    "dash_attack_13": [["wipe", (908, 484), (928, 484), (928, 499), (908, 499)]],
    "dash_attack_14": [["wipe", (1409, 484), (1430, 484), (1430, 500), (1409, 500)]],
    "dash_attack_15": [["wipe", (1923, 484), (1945, 484), (1945, 500), (1923, 500)]],
    "dsmash_17": [["wipe", (1356, 575), (1380, 575), (1380, 591), (1356, 591)]],
    "footstool_02": [["chain", (553, 360), (600, 388), 8]],
    "taunt_06": [["wipe", (70, 512), (70, 470), (122, 428), (127, 440), (129, 478), (110, 512)]],
    "taunt_08": [["wipe", (500, 512), (500, 470), (555, 430), (560, 440), (563, 480), (540, 512)]],
    "taunt_09": [["wipe", (930, 512), (930, 470), (979, 430), (985, 440), (988, 485), (965, 512)]],
    "nb_air_01": [["wipe", (101, 253), (117, 261), (96, 290), (75, 290), (75, 270)]],
    "nb_air_02": [["wipe", (415, 268), (440, 277), (420, 302), (405, 302), (405, 280)]],
    "nb_air_03": [["wipe", (790, 265), (812, 273), (795, 296), (778, 296), (778, 278)]],
    "nb_air_04": [["wipe", (1188, 293), (1212, 295), (1200, 322), (1178, 322), (1178, 305)]],
    "nb_air_05": [["wipe", (1592, 282), (1612, 286), (1600, 313), (1580, 313), (1580, 298)]],
    "air_dodge_01": [["wipe", (86, 448), (101, 448), (100, 465), (97, 480), (85, 512), (55, 512), (55, 485)]],
    "air_dodge_02": [["wipe", (541, 458), (548, 457), (556, 468), (556, 478), (545, 508), (522, 508), (522, 485)]],
    "hurt_spike_01": [["wipe", (393, 397), (412, 404), (450, 385), (450, 350), (410, 350)]],
    "bair_mid_02": [["wipe", (690, 185), (925, 190), (957, 222), (950, 250), (900, 245), (690, 262)]],
    "nb_whirl_12": [["chain", (548, 385), (692, 118), (-90, 20)]],
    "bair_land_01": [["floor"]], "bair_land_02": [["floor"]], "dair_land_01": [["floor"]], "dair_land_03": [["floor"]], "dtilt_09": [["floor"]], "dtilt_10": [["floor"]]}
IN_AIR = ("jump_", "double_jump", "fall")

STAND_IN = {  # a move not drawn yet: [its length, his own drawings instead], tools/art/atlas/pack.py
    "jumpsquat": [3, "crouch[1:2]"], "jump": [24, "footstool"], "jump_back": [18, "footstool"], "double_jump": [24, "air_dodge[1:3]"], "fall": [36, "footstool[2:2]"],
    "land": [15, "crouch[2:4]", "settle"], "turn": [10, "settle"], "ledge_hang": [48, "footstool[2:2]"], "ledge_climb": [34, "getup"], "teeter": [50, "shield"],
    "hurt_air": [15, "hurt_heavy[1:3]"], "grab_hold": [24, "pummel[1:1]"], "taunt": [94, "win"]}
NAMES = {"win": ["victory"], "hurt_light": ["hit"], "pummel": ["grab_pummel"], "grabbed": ["held"], "grabbed_hit": ["held_hit"], "footstool": ["footstool_jump"],
         "dash_start": ["dash"], "stepped_ground": ["stooled"], "stepped_air": ["tread_fall"], "land": ["land", "landing_lag"], "getup_rollf": ["getup_roll_f"], "getup_rollb": ["getup_roll_b"],
         "grab_reel": ["grab_pull"]}
PLATE, VEST = 118, 62           # brightest channel, middle value, of his steel and vest in the stand
# The aimed air attacks: one wind-up and one way home, three casts between them.
# He holds one right under him: two heavy pulls, he coils, he rips him up. The drawings change on the blows of the moves file.
SNARE = [("snare_01", 8), ("snare_02", 4), ("snare_01", 4), ("snare_02", 4), ("snare_04", 6), ("snare_05", 2)]
SCENES = {       # his specials, from the clips' parts (pack.py joins them); the ticks are the clips'
    "nspecial": ["nb_start", *[f"nb_whirl[{k // 2 + 1}:{k // 2 + 1}]" for k in range(24)], *["nb_whirl"] * 4, "nb_open"], "nspecial_air": ["nb_air"] * 5 + ["nb_aopen", "fall[1:2]"],
    "knockdown": ["lying[1:2]"], "down_wait": ["lying[2:3]"],
    "sspecial": ["sb_throw", *["sb_throw[9:9]"] * 3, "sb_miss"], "reel": ["sb_pull", "sb_upper"],
    "throw_air": ["sb_air", *["sb_air[6:6]"] * 3, "sb_apull[3:3]", "fall[1:3]"], "reel_air": ["sb_apull[1:3]", "sb_apull[3:3]", "sb_upper[4:11]"],
    "uspecial": ["ub_call", "ub_melt", *["ub_melt[6:6]"] * 8, "ub_out"], "uspecial_air": ["ub_acall", "ub_acall[3:3]", "ub_melt", *["ub_melt[6:6]"] * 8, "ub_out"],
    "snare": ["snare_hold", "ub_melt", *["ub_melt[6:6]"] * 8, "ub_out"],
    "dspecial": ["db_throw"], "toss_air": ["db_air"]}
JOIN = {a + s: [f"{a}_wind", f"{a}_{m}", f"{a}_home"] for a in ("fair", "bair") for s, m in (("", "mid"), ("_up", "up"), ("_down", "down"))}
# The moves whose drawings end at the far fist (shinobi_hands.json: where that is in the raw row): there the free end is laid from the ball's column of MOTIONS.md,
# "angle:eighths of the free chain", T taut. A ball on the floor or at the foe: how many eighths off it is, drawing by drawing.
FISTS = json.loads((HERE / "shinobi_hands.json").read_text())
EIGHTH = 67.5                   # raw px
OFF = {"floor": [5, 4, 3, 1.5], "out": [4, 2.8, 1.7, 0.8]}
MIRROR = ("turn_06",)
PINS = {"getup_roll_f": {"len": 35}, "getup_roll_b": {"len": 35}, "ledge_roll": {"len": 45}}   # as long as the sim's
STEPS = {"walk": 3.7, "run": 10.0}   # view px of ground a drawing
# Packed first, so that the drawings a match needs at once and those of one move lie together on few sheets.
FIRST = ["idle", "walk", "run", "turn", "dash", "jump", "double_jump", "fall", "land", "crouch", "shield", "uspecial", "uspecial_air", "snare", "nspecial", "nspecial_air",
         "sspecial", "throw_air", "reel", "reel_air", "dspecial", "toss_air", "jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack", "fsmash", "fsmash_charge", "usmash", "usmash_charge",
         "dsmash", "dsmash_charge", "nair", "fair", "fair_up", "fair_down", "bair", "bair_up", "bair_down", "uair", "dair", "grab", "getup_attack"]
PARTS = r"(nb|sb|ub|db)_|snare_hold$"   # only joined into his specials: not in the game's files by themselves
# The sickle's point (62 texels behind and 201 over his ground point in ledge_hang_01) hooked over the stage's corner; from frame `until` on he is on the stage (pack.py, corner).
HOOK = [round((62 + 12) * TILE, 1), round((201 + 1) * TILE, 1)]
CORNER = {"ledge_hang": HOOK, "ledge_climb": [*HOOK, 12], "ledge_roll": [*HOOK, 8], "ledge_jump": [*HOOK, 6], "ledge_attack": [*HOOK, 4]}
# How far a drawing is moved so that the point stays where it is while he pulls, then his body goes on up over the edge: texels.
MOVED = {("ledge_hang", 2): (0, -4), ("ledge_climb", 1): (-9, -23), ("ledge_climb", 2): (-32, -92), ("ledge_climb", 3): (-59, -167), ("ledge_roll", 1): (-9, -23), ("ledge_roll", 2): (-32, -92),
         ("ledge_jump", 1): (-9, -23), ("ledge_jump", 2): (-32, -92), ("ledge_attack", 1): (-38, 4)}
LEDGE_ROLL = [("ledge_climb_01", 4), ("ledge_climb_02", 4), ("ledge_roll_01", 5), ("ledge_roll_02", 5), ("ledge_roll_03", 5), ("ledge_roll_04", 5), ("roll_f_05", 3), ("roll_f_06", 3),
              ("ledge_climb_06", 4), ("ledge_climb_07", 4), ("ledge_climb_08", 3)]
LATER = r"p_|ub_fall$|ub_land$|win$|lose$|ko$|jab_rush$"  # loose pieces and specials: not in this build yet; jab_rush 06 is to be redrawn; turn: its rows need their sizes and 06 is drawn mirrored; win, lose and ko are kept below
KEEP = ("win", "lose", "ko")

# One game move beside the clip's clock: (game frame, clip tick) pairs, even between them; the clip holds two turns of the charge, the game as many
# as he is held. Every number of frames is PLAN.md's: forward 19 / 5 / 34, up 13 / 5 / 33, down 10 / 11 / 30, tilt 11 / 2 / 23.
CLOCK = {"ftilt": [(0, 0), (36, 36)], "fsmash": [(0, 0), (6, 6), (6.001, 54), (19, 67), (24, 72), (58, 108)], "usmash": [(0, 0), (6, 6), (6.001, 54), (13, 60), (18, 65), (51, 102)],
         "dsmash": [(0, 0), (4, 4), (4.001, 48), (10, 54), (21, 65), (51, 97)]}
WHEEL = {"fsmash": (6, 24), "usmash": (6, 24), "dsmash": (4, 22)}   # the clip's first tick of the charge and how many a turn has
TURNS = [24, 18, 12]            # frames a turn: faster the longer it is held; the last one goes on
HELD = 181                      # tuning charge_max + charge_hold, and the frame it is let go


def balls() -> dict[str, tuple[str, float, bool]]:
    """What MOTIONS.md says of the ball in each drawing: (angle or palm, floor, out; eighths; taut)."""
    out: dict = {}
    for line in (SRC / "MOTIONS.md").read_text(encoding="utf-8").splitlines():
        m = re.match(r"\| (\w+?_\d\d) \|.*?\| [^|]*?/ (?:(-?\d+):(\d)(\w?)|(palm|floor|out))[^|]*\|", line)
        if m:
            out[m[1]] = (m[5] or m[2], float(m[3] or 0), m[4] == "T")
    return out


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


def raw(name: str) -> None:
    """The raw row in wm.mc.CACHE, kept on disk: finding the men in it is the slow part."""
    row = wm.mc.G[name][0]
    if row in wm.mc.CACHE:
        return
    src = next(p for p in (SRC / "raw" / f"{row}.png", Path("C:/RelicBrawl-work2/shinobi_raw") / f"{row}.png") if p.exists())
    kept = OUT / "rows" / f"{row}.pkl"
    if kept.exists() and kept.stat().st_mtime > src.stat().st_mtime:
        wm.mc.CACHE[row] = pickle.loads(zlib.decompress(kept.read_bytes()))
        return
    MAN(name)
    kept.parent.mkdir(exist_ok=True)
    kept.write_bytes(zlib.compress(pickle.dumps(wm.mc.CACHE[row]), 1))


MAN = wm.mc.man


def man(name: str) -> tuple:
    """wm.mc.man(), the same man, without a walk through every speck of the row."""
    raw(name)
    row, i = wm.mc.G[name]
    im, men, mask, labels = wm.mc.CACHE[row]
    x0, y0, x1, y1 = (int(v) for v in men[int(i) - 1][:4])
    own = labels[y0:y1 + 1, x0:x1 + 1]
    on = mask[y0:y1 + 1, x0:x1 + 1] & (own == np.bincount(own.ravel())[1:].argmax() + 1)
    c = im.convert("RGB").crop((x0, y0, x1 + 1, y1 + 1)).convert("RGBA")
    c.putalpha(Image.fromarray((on * 255).astype(np.uint8)))
    wide = 94 if "14_15_16" in row else wm.mc.HW[row] if row in wm.mc.HW else 108 if "idle_0" in row and "09_11" not in row else np.median([m[4] for m in men])
    return c, on, wide


wm.mc.man = man


def mend(name: str) -> None:
    """The wipes of REPAIR, in the row's mask, once."""
    row, i = wm.mc.G[name]
    im, men, mask, labels = wm.mc.CACHE[row]
    for op, *pts in REPAIR.get(name, []):
        if op == "wipe":
            gone = Image.new("1", im.size)
            ImageDraw.Draw(gone).polygon(pts, fill=1)
            labels[np.asarray(gone)] = 0
        elif op == "floor":
            x0, y0, x1, y1 = map(int, men[int(i) - 1][:4])
            part = labels[y1 - 24:y1 + 1, x0:x1 + 1]
            part[-8:][:, (part[:10] == 0).any(0) & (part[10:16] == 0).any(0)] = 0


def even(im: Image.Image, wide: float) -> Image.Image:
    """The steel of his forearms and the brown of his vest brought down to the master's: broad bright patches only, so the blade and the handle stay."""
    a = np.asarray(im).astype(float)
    top, low = a[..., :3].max(-1), a[..., :3].min(-1)
    on = a[..., 3] > 0
    grey = on & (top - low < 0.2 * top + 6) & (top > 92)
    brown = on & (a[..., 0] > a[..., 2] * 1.22) & (a[..., 0] >= a[..., 1]) & (top > 34) & (top < 120)
    for mask, size, want in ((grey, 0.07, PLATE), (brown, 0.12, VEST)):
        thick = nd.distance_transform_edt(nd.binary_closing(mask, iterations=2)) > size * wide
        if not thick.any():
            continue
        core = (nd.distance_transform_edt(~thick) < size * wide + 3) & mask
        if core.sum() > 60:
            is_ = float(np.median(top[core]))
            if is_ > want * 1.06:
                a[core, :3] *= want / is_
    return Image.fromarray(a.round().astype(np.uint8), "RGBA")


def hood(row: str) -> None:
    """Sets the row's hood width for wm.world()."""
    im, men, *_ = wm.mc.CACHE[row]
    if row not in wm.HW and im.height in USUAL:
        near = [m[4] for m in men if 0.7 < m[4] / USUAL[im.height] < 1.3]
        wm.HW[row] = float(np.median(near)) if near else USUAL[im.height]


DONE: set = set()


def redraw(s: Image.Image, name: str, row: str) -> Image.Image:
    """The chains and balls of REPAIR, laid at game size with the links and balls of the clips."""
    ops = [op for op in REPAIR.get(name, []) if op[0] in ("chain", "ball", "piece")]
    if not ops:
        return s
    x0, y0, x1, y1 = (int(v) for v in wm.mc.CACHE[row][1][int(wm.mc.G[name][1]) - 1][:4])
    f = 88 / wm.HW[row] * T
    pad = 60
    out = Image.new("RGBA", (s.width + 2 * pad, s.height + 2 * pad))
    out.paste(s, (pad, pad))
    c = CLIP["fsmash"]
    at = lambda p: np.array([(p[0] - x0) * f + pad, (p[1] - y0) * f + pad])  # noqa: E731

    def lay(piece: Image.Image, p) -> None:
        out.alpha_composite(piece, (round(p[0] - piece.width / 2), round(p[1] - piece.height / 2)))

    for op, *arg in ops:
        if op == "ball":
            lay(c["BALLS"][0], at(arg[0]))
            continue
        if op == "piece":
            raw(arg[0])
            im, _, mask, _ = wm.mc.CACHE[wm.mc.G[arg[0]][0]]
            on = Image.new("L", im.size)
            ImageDraw.Draw(on).polygon(arg[1], fill=255)
            p = im.convert("RGB").convert("RGBA")
            p.putalpha(Image.fromarray((np.asarray(on) * mask.astype(bool)).astype(np.uint8)))
            x, y, *_ = box = p.getbbox()
            p = p.crop(box).convert("RGBa")
            p = p.resize((round(p.width * f), round(p.height * f)), Image.BOX).convert("RGBA")
            p.putalpha(p.getchannel("A").point(lambda v: 255 * (v > 127)))
            out.alpha_composite(p, tuple(int(v) for v in at((x + arg[2][0], y + arg[2][1])).round()))
            continue
        a, b, sag = at(arg[0]), at(arg[1]), np.array(arg[2] if isinstance(arg[2], tuple) else (0, arg[2])) * f
        line = [a + (b - a) * u + sag * 4 * u * (1 - u) for u in np.linspace(0, 1, 200)]
        far = np.concatenate([[0], np.cumsum([np.hypot(*(q - p)) for p, q in zip(line, line[1:])])])
        for d in np.arange(c["PITCH"] * T / 2, far[-1], c["PITCH"] * T):
            i = min(int(np.searchsorted(far, d)), 198)
            way = line[i + 1] - line[max(i - 1, 0)]
            lay(c["link"](round(np.degrees(np.arctan2(-way[1], way[0])) / 4) * 4 % 180), line[i])
    out.info["pad"] = pad
    return out


def placed(name: str, turned: int = 0, by: str = "") -> Image.Image:
    row = wm.mc.G[name][0]
    raw(name)
    if name not in DONE:
        DONE.add(name)
        mend(name)
    hood(row)
    wm.HW.setdefault(row, float(wm.mc.man(name)[2]))
    usual = wm.HW[row]
    wm.HW[row] = HOODS.get(name, usual)
    key = repr((name, turned, by, REPAIR.get(name), wm.HW[row], HEAD.get(name), FISTS.get(name), CODE) + ((row,) if row.endswith("_r2") else ()))
    kept = OUT / "men" / (hashlib.sha1(key.encode()).hexdigest() + ".pkl")
    if not kept.exists():
        kept.parent.mkdir(exist_ok=True)
        kept.write_bytes(pickle.dumps(put(name, row, turned, by)))
    wm.HW[row] = usual
    out = deepen(pickle.loads(kept.read_bytes()))
    if name in ("lose_05b", "lose_06", "lose_07"):
        laid_down(out)
    return out


def laid_down(c: Image.Image) -> None:
    """His sickle on the floor before him, on its chain: he has let go of it."""
    im = wm.mc.man("p_fang_01")[0].convert("RGBa")
    im = im.resize((round(im.width * 0.235), round(im.height * 0.235)), Image.BOX).convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 255 * (v > 127)))
    im = im.crop(im.getbbox()).transpose(Image.FLIP_TOP_BOTTOM)     # the handle on the floor
    link, ball = CLIP["fsmash"]["link"](0), CLIP["fsmash"]["BALLS"][0]
    for x in np.arange(66, 84, CLIP["fsmash"]["PITCH"] * T):
        c.alpha_composite(link, (round(GROUND[0] + x), GROUND[1] - link.height))
    c.alpha_composite(ball, (GROUND[0] + 62 - ball.width // 2, GROUND[1] - ball.height + 1))
    c.alpha_composite(im, (GROUND[0] + 80, GROUND[1] - im.height + 1))


def put(name: str, row: str, turned: int, by: str) -> Image.Image:
    im, ox, _ = wm.world(name)
    s = small(even(im, 88))
    s = redraw(s, name, row)
    pad = s.info.get("pad", 0)
    if turned:
        s = s.transpose(Image.ROTATE_180)
    if name in MIRROR:
        s = s.transpose(Image.FLIP_LEFT_RIGHT)
    x0, y0, x1, y1 = alpha_box(s)
    y = GROUND[1] - y1
    if name in HEAD:
        left = wm.mc.CACHE[row][1][int(wm.mc.G[name][1]) - 1][0]
        f = 88 / wm.HW[row] * T
        h = round((HEAD[name] - left) * f)
        x = GROUND[0] + round((HOOD - 44) * T) - h - pad
        if name.startswith(IN_AIR):
            y = GROUND[1] - 176 - int(np.nonzero(np.asarray(s)[:, max(h - 4, 0) + pad:h + 5 + pad, 3].any(1))[0].min())
    elif by == "hood":
        a = np.asarray(s)[y0:y0 + round(95 * T), :, 3]
        x = GROUND[0] + round(HOOD * T) - int(np.nonzero(a.any(0))[0].max())
    elif by:
        x = GROUND[0] - (x0 + x1) // 2
        if by == "air":  # his body without chain and sickle
            cy, cx = nd.center_of_mass(nd.binary_opening(np.asarray(s)[..., 3] > 0, iterations=5))
            x, y = GROUND[0] - round(cx), GROUND[1] - AIR - round(cy)
        elif by == "body":  # the same, his feet on the floor
            x = GROUND[0] - round(nd.center_of_mass(nd.binary_opening(np.asarray(s)[..., 3] > 0, iterations=5))[1])
    else:
        x = GROUND[0] + round((ox - MID) * T) - pad
    c = Image.new("RGBA", CANVAS)
    c.paste(s, (x, y), s)
    if name in FISTS:
        x0, y0 = (int(v) for v in wm.mc.CACHE[row][1][int(wm.mc.G[name][1]) - 1][:2])
        f = 88 / wm.HW[row] * T
        c.info["fist"] = (x - GROUND[0] + pad + (FISTS[name][0] - x0) * f, y - GROUND[1] + pad + (FISTS[name][1] - y0) * f)
    return c


def flight(parts: list, side: int, behind: int, floor: bool, drag: bool, round_: bool) -> list:
    """The free end's rows, a frame each, through the marks of the drawings that end at the fist. parts: [drawing, frames, its name, (ball)]."""
    rows, t, group, seen = [], 0, [], {"floor": 0, "out": 0}

    def close() -> None:
        if not group:
            return
        at = [g[0] for g in group] + [t]
        fists = np.array([g[1] for g in group] + [group[-1][1]])
        turn = np.unwrap([g[2] for g in group] + [group[-1][2]])
        far = [g[3] for g in group] + [group[-1][3]]
        if round_:      # a loop: the end is the beginning, one turn on
            fists[-1], far[-1] = fists[0], far[0]
            turn = np.unwrap([g[2] for g in group] + [group[0][2]])
        curve = [PchipInterpolator(at, v) if len(at) > 2 else (lambda q, v=v: np.interp(q, at, v)) for v in (fists[:, 0], fists[:, 1], turn, far)]
        slack = [0.0 if g[4] else 1.0 for g in group] + [0.0 if group[-1][4] else 1.0]
        old = None
        for q in range(at[0], t):
            hx, hy, w, d = (float(c(q)) for c in curve)
            ball = np.array([hx + d * np.cos(w), min(hy - d * np.sin(w), -14 if floor else 999)])
            hand = next(g[1] for g in reversed(group) if g[0] <= q)
            loose = float(np.interp(q, at, slack))
            bow = np.array([0, 0.16 * d]) * loose - (0 if old is None else (ball - old) * 0.35 * loose)
            bow *= min(1.0, 0.3 * d / max(float(np.hypot(*bow)), 1e-6))
            old = ball
            rows.append([round(float(v), 1) for v in (*hand, *ball, *bow)] + [behind, -1])
        group.clear()

    for im, n, name, (what, eighths, taut) in parts:
        n = int(round(n))
        fist = im.info.get("fist")
        if fist is None or what == "palm":
            close()
            rows += [0] * n
        else:
            if what in OFF:
                far = (3.5 if drag else OFF[what][min(seen[what], 3)]) * EIGHTH * T
                seen[what] += 1
                to = np.array([-far if drag else side * far, (-14 if what == "floor" else fist[1]) - fist[1]])
                turn, far = float(np.arctan2(-to[1], to[0])), float(np.hypot(*to))
            else:
                turn, far = np.radians(float(what) if side > 0 else 180 - float(what)), eighths * EIGHTH * T
            group.append((t, fist, turn, far, taut))
        t += n
    close()
    return rows


def clip(name: str, *args: str) -> dict:
    was, sys.argv = sys.argv, [name, *args]
    try:
        return runpy.run_path(str(SRC / "clips" / (name + ".py")), run_name="clip")
    finally:
        sys.argv = was


def from_clip(k: str, e: dict) -> Image.Image:
    c = Image.new("RGBA", CANVAS)
    c.paste(e["s"], (GROUND[0] + e["p"][0] - round(MID * T), GROUND[1] + e["p"][1]), e["s"])
    return deepen(c)


def deepen(im: Image.Image) -> Image.Image:
    """A pale drawing without its dark lines gets the darks of the others: his lower and upper quarter of tones laid on those of the stance."""
    a = np.asarray(im).astype(float)
    on = a[..., 3] > 0
    low, high = np.percentile(a[on][:, :3], [25, 75], axis=0)
    if low[0] <= 26:
        return im
    v = a[..., :3]
    v = np.where(v < high, (v - low) * (np.array([60, 57, 56]) - [21, 16, 31]) / np.maximum(high - low, 8) + [21, 16, 31], v)
    out = Image.fromarray(np.dstack([v.clip(0, 255), a[..., 3]]).round().astype(np.uint8), "RGBA")
    out.info = im.info
    return out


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


COMET = FX / "B2_comet_arc_b.png"   # six stages of the ball's trail, drawn flying right, two a line; the ball's own place is the round it is open for
EYES = [(616, 134), (1275, 134), (616, 370), (1275, 370), (616, 615), (1275, 615)]
TOP, LOW_END = 160, 80              # texels over and under the canvas the trail may reach: the upward smash throws the ball that high, the down airs that low
LINES = [(0, 262), (262, 490), (490, 768)]


def comet(way: list, frame: int, reach: int = 215, floor: bool = False) -> Image.Image | None:
    """A drawn stage of the trail laid along the ball's way, at half his texels (its own squares are two texels): its places on the last frames, oldest first. None where it is slow."""
    way = [np.asarray(p, float) for i, p in enumerate(way) if i == 0 or np.hypot(*(np.asarray(p) - way[i - 1])) > 1]
    if len(way) < 3:
        return None
    long = sum(np.hypot(*(q - p)) for p, q in zip(way, way[1:]))
    if long < 35:
        return None
    quiet = long < 75           # he only moves it: the small streak, half as strong
    stage = frame // 3 % 6 if quiet else (5 if long < 110 else 0) if long < 160 else (1, 4, 2, 3)[frame // 2 % 4]
    f = 14 / (48 if quiet else 38)                                             # texels a px of the drawing
    line = CubicSpline(range(len(way)), way)(np.linspace(0, len(way) - 1, 60 * len(way)))
    ahead = line[-1] - line[-4]
    ahead /= max(np.hypot(*ahead), 1e-6)        # a little way on, so that what lies before the ball is told from what is beside it
    line = np.vstack([line, line[-1] + ahead * np.arange(1, 24)[:, None]])
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    far = far[-24] - far                                    # texels behind the ball
    a = QUIET if quiet else LOW if floor else COMETS
    (x0, y0), (x1, y1) = ((line + GROUND).min(0) - 60).astype(int), ((line + GROUND).max(0) + 60).astype(int)
    x0, y0, x1, y1 = max(x0, 0), max(y0, -TOP), min(x1, CANVAS[0]), min(y1, CANVAS[1] + LOW_END)
    x0, y0, x1, y1 = x0 // 2 * 2, y0 // 2 * 2, x1 // 2 * 2, y1 // 2 * 2
    ys, xs = np.mgrid[y0 * 2:y1 * 2, x0 * 2:x1 * 2] / 2.0 + 0.25
    dots = np.full(xs.shape, -1)
    dx, dy = ((line + GROUND - [x0, y0]) * 2).astype(int).T
    dots[dy.clip(0, len(xs) - 1), dx.clip(0, xs.shape[1] - 1)] = np.arange(len(line))
    near, at = nd.distance_transform_edt(dots < 0, return_indices=True)
    near, i = np.where(near < 72, near / 2, np.inf), dots[at[0], at[1]]
    ok = np.isfinite(near)
    i = i.clip(0, len(line) - 1)
    d = np.gradient(line, axis=0)[i]
    off = np.stack([xs, ys], -1) - GROUND - line[i]
    side = np.sign(d[..., 0] * off[..., 1] - d[..., 1] * off[..., 0]) * np.where(ok, near, 0)
    if floor:       # its dust lies under it, whichever way it goes
        side = side * np.where(d[..., 0] < 0, -1, 1)
    reach = long + 20 if quiet else min(long, reach)
    px = EYES[stage][0] - far[i] / f * max(1.0, 580 * f / reach if quiet or stage not in (0, 5) else 1.0)
    py = EYES[stage][1] + side / f
    top, low = LINES[stage // 2]
    left = 0 if stage % 2 == 0 else 690
    ok &= (px >= left) & (px < left + 686) & (py >= top) & (py < low) & (far[i] < reach + 20) & (np.arange(len(line))[i] > 1) & (far[i] > -5)
    v = a[py.clip(0, 767).astype(int), px.clip(0, 1375).astype(int)] * ok[..., None]
    v = v.reshape((y1 - y0) // 2, 4, (x1 - x0) // 2, 4, 4).transpose(0, 2, 1, 3, 4).reshape((y1 - y0) // 2, (x1 - x0) // 2, 16, 4)
    on = v[..., 3].sum(-1) >= 8
    out = np.dstack([v[..., :3].sum(-2) / np.maximum(v[..., 3].sum(-1), 1)[..., None], on * 255 * (0.5 if quiet else 0.92)])
    im = Image.new("RGBA", (CANVAS[0] // 2, (CANVAS[1] + TOP + LOW_END) // 2))
    im.paste(Image.fromarray(out.round().clip(0, 255).astype(np.uint8), "RGBA"), (x0 // 2, (y0 + TOP) // 2))
    return im if im.getbbox() else None


def trail(rows: list, turn: int = 0, floor: bool = False, reach: int = 215) -> list[Image.Image]:
    """Gives every row its picture of the trail; turn: the rows go round with so many frames, and share the pictures of one."""
    out: list = []
    for t in range(turn or len(rows)):
        if not rows[t]:
            continue
        back = [rows[(s % turn) if turn else s] for s in range(t - (9 if reach > 215 else 6), t + 1) if turn or s >= 0]
        back = back[max((i + 1 for i, r in enumerate(back) if not r), default=0):]
        way = [[float(v) for v in r[2:4]] for r in back]
        kept = OUT / "men" / (hashlib.sha1(repr((way, t // 2 % 4, reach, floor, inspect.getsource(comet))).encode()).hexdigest() + ".pkl")
        if not kept.exists():
            kept.parent.mkdir(exist_ok=True)
            kept.write_bytes(pickle.dumps(comet(way, t, reach, floor)))
        im = pickle.loads(kept.read_bytes())
        if im:
            for s in range(t, len(rows), turn or len(rows)):
                rows[s][7] = len(out)
            out.append(im)
    return out


def green(im: Image.Image) -> np.ndarray:
    """A drawn effect without its green ground: colour (0 where it was) and 1 or 0."""
    a = np.asarray(im.convert("RGB")).astype(float)
    on = a[..., 1] - a[..., [0, 2]].max(-1) < 40
    a[..., 1] = np.minimum(a[..., 1], a[..., [0, 2]].max(-1))
    return np.dstack([a * on[..., None], on])


COMETS, LOW = green(Image.open(COMET)), green(Image.open(FX / "B3_comet_floor.png"))
QUIET = green(Image.open(FX / "T1_ball_trail.png"))
for line_ in (214, 460, 707):       # a thin black line the model drew under each stage
    LOW[line_:line_ + 9] = 0
CLIP: dict = {}
CODE = hashlib.sha1("".join(inspect.getsource(f) for f in (put, even, mend, redraw, small, man)).encode()).hexdigest() + repr((AIR, PLATE, VEST, HOOD))


def main() -> None:
    wm.HW.update(HOODS)
    for d in (wm.HW, wm.mc.HW):     # a repaired row stands as the first one did
        d.update({k + "_r2": v for k, v in d.items() if not k.endswith("_r2")})
    CLIP.update(ftilt=clip("ftilt"), fsmash=clip("fsmash"), usmash=clip("updown", "u"), dsmash=clip("updown", "d"))
    cut = OUT / "cut"
    cut.mkdir(parents=True, exist_ok=True)
    for old in cut.glob("*.png"):
        old.unlink()
    lines, short, left = [], [], []

    def write(move: str, loop: bool, parts: list[tuple[Image.Image, float]]) -> None:
        for i, (im, _) in enumerate(parts, 1):
            if (move, i) in MOVED:
                on = np.asarray(im)[..., 3] > 0
                im = im.transform(im.size, Image.AFFINE, (1, 0, -MOVED[move, i][0], 0, 1, -MOVED[move, i][1]))
                assert (np.asarray(im)[..., 3] > 0).sum() == on.sum(), f"{move} {i} is moved off the canvas"
            im.save(cut / f"{move}_{i:02d}.png")
        lines.append(f"{move}: {'loop' if loop else 'once'} " + " ".join(f"d*{n:g}" for _, n in parts))

    # --- his moves without a flying ball ---
    alias = dict(wm.al)
    held, says = {**ticks(), "snare_hold": SNARE, "ledge_roll": LEDGE_ROLL}, balls()
    held["lose"] = [p for d, n in held["lose"] for p in ([("lose_05b", 5), (d, n - 5)] if d == "lose_06" else [(d, n)])]     # a drawing between, from his heels to his hands
    chain: dict = {"anims": {}, "release": {}}
    for move, three in JOIN.items():
        held[move + "!"] = [d for part in three for d in held[part]]
    for part in {p for three in JOIN.values() for p in three}:
        del held[part]
    for move, rows in {**held, "settle": [("settle_01", 5), ("settle_02", 5)]}.items():
        move = move.rstrip("!")
        if move in CLOCK or move.endswith("smash_charge") or (re.match(LATER, move) and move not in KEEP):
            continue
        parts, gaps = [], []
        for name, n in {"idle": IDLE, "fall": FALL, "nb_whirl": [(d, 1) for d, _ in rows]}.get(move, rows):
            turned, src = 0, name
            while src not in wm.mc.G and src in alias and alias[src] != "-":
                src, _, how = alias[src].partition("~")
                turned ^= how == "180"
            if src in wm.mc.G:
                try:
                    parts.append([placed(src, turned, BY.get(name[:-3] if move == "ledge_roll" else move, "")), n, name, says.get(name, ("palm", 0, False))])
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
        write(move, move in LOOPS, [p[:2] for p in parts])
        if move == "snare_hold":        # shinobi_specials.py lays that chain
            chain["snared"] = [[p[1], *(round(v, 1) for v in p[0].info["fist"])] for p in parts]
        elif any("fist" in p[0].info for p in parts):
            chain["anims"][NAMES.get(move, [move])[0]] = flight(parts, -1 if move == "grab_pivot" else 1, int(move.startswith("bair")), BY.get(move) != "air", move == "dash_attack", move in ("nb_whirl", "nb_air"))

    # --- the forward tilt and the smashes: the clips' men, hands and ball ---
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
    moved: list = []
    for move, rows in chain["anims"].items():
        if move.endswith("_charge"):    # the pictures of its fastest turn for all
            n = TURNS[-1]
            at = trail(rows[-n:], turn=n, floor=move.startswith("dsmash"), reach=100)
            of = {round(phase(t) % 1 * n) % n: rows[t][:] for t in range(HELD - n, HELD)}
            for t, row in enumerate(rows):
                k = of.get(round(phase(t) % 1 * n) % n)
                row[7] = k[7] if k else -1
                if k and row[7] >= 0 and row[2:4] != k[2:4]:     # between two pictures: the nearer one, moved onto the ball
                    moved.append((row, row[7] + len(trails), round(row[2] - k[2]), round(row[3] - k[3])))
        else:
            at = trail(rows, turn=len(rows) if move in ("nb_whirl", "nb_air") else 0, floor=move == "dsmash", reach=380 if move in ("nb_whirl", "nb_air") else 215)      # the force field: nearly a whole ring
        for row in rows:
            if row and row[7] >= 0:
                row[7] += len(trails)
        trails += at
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
    chain.update(links=rects[:45], balls=rects[45:49], trails=[[*r, b[0] * 2 - GROUND[0], b[1] * 2 - TOP - GROUND[1]] for r, b in zip(rects[49:], boxes)],
                 pitch=round(float(c["PITCH"] * T), 3), cap=round(c["CAP"] * T, 2))
    for row, k, dx, dy in moved:
        e = [*chain["trails"][k][:4], chain["trails"][k][4] + dx, chain["trails"][k][5] + dy]
        if e not in chain["trails"]:
            chain["trails"].append(e)
        row[7] = chain["trails"].index(e)
    text = ",\n".join(f' {json.dumps(k)}: {json.dumps(v)}' for k, v in chain.items())
    (out / "chain.json").write_text("{\n" + text + "\n}\n", encoding="utf-8")

    (OUT / "moves.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    recipe = {"fighter": "shinobi", "first": FIRST, "cut": str(cut), "moves": str(OUT / "moves.txt"), "ground": GROUND, "detail": 1, "height": TILE, "names": NAMES,
              "stand_in": STAND_IN, "scenes": SCENES, "loops": LOOPS, "steps": STEPS, "pins": PINS, "corner": CORNER, "art_source": "Drawn by an image model (docs/ai_assets.md), cut, placed and packed by tools/art/atlas/shinobi.py"}
    (OUT / "recipe.json").write_text(json.dumps(recipe), encoding="utf-8")
    print("left out, too few drawings:", ", ".join(short))
    pack.main(OUT / "recipe.json")
    import shinobi_specials
    shinobi_specials.main()
    for file, key in ((out / "chain.json", "anims"), (out / "shinobi.json", "anims")):
        d = json.loads(file.read_text(encoding="utf-8"))
        kept = {k: v for k, v in d[key].items() if not re.match(PARTS, k)}
        d.pop("snared", None)
        head = {k: v for k, v in d.items() if k != key}
        file.write_text(json.dumps(head, ensure_ascii=False)[:-1] + ', "anims": {\n' + ",\n".join(f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in kept.items()) + "\n}}\n", encoding="utf-8")
    import light_map  # beside this file: the light's maps of the sheets just written (art/shaders/fighter_light.gdshader)
    light_map.make(str(out))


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

"""knight_specials_cells.py: the Knight's body in his specials: his manifest, the small strips his boxes are baked from, and
one row a drawing for tools/art/atlas/fine.py, which cuts the big drawings.

  python tools/art/knight_specials_cells.py <redesigns/knight_specials/cut> <handoff/knight_specials/cells_source.json>

TABLE is the clips' timing (NEUTRAL_B, UP_B_CORKSCREW, DOWN_B_LANDING, SIDE_B_THRUST): per animation [frame it starts on, cell, dx, dy, lean x,
lean y, mirrored], art px. The cells are 256x160 with his ground point at (112,143), as tools/art/keys.py makes them; so a
finer cut needs only the same table and, from cells_source.json, where each big drawing stands on that point. Run
tools/art/atlas/fine.py knight, tools/art/boxes/bodies.py knight and tools/art/fx/knight_specials.py after it.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import keys as K  # noqa: E402

OUT, STRIPS = K.ROOT / "art/frames/knight", K.ROOT / "tools/art/boxes/strips/knight"
ROWS = K.ROOT / "tools/art/atlas/knight_cells.json"
MOVES = json.loads((K.ROOT / "content/moves/longsword.json").read_text("utf-8"))["specials"]
UP, MAX, FIRE, HOT = 15, 150, 60, 105  # the burning sword's ticks, as tools/art/fx/knight_specials.py
# The corkscrew's axle: where the sword's line and his hands are in each cell of the turn. The sword never wobbles.
AXIS, HANDS = {1: 5, 2: 6, 3: 1, 4: 3, 5: 1}, {1: -101, 2: -97, 3: -100, 4: -97, 5: -100}
HILT = 102  # shortcut: the clip has 108; his boxes are baked from the small strips, whose cells are 160 px high and would cut the point off. 108 once they are baked from the big drawings
TURN = [(2, 0), (3, 0), (4, 0), (5, 0), (4, 1), (3, 1), (2, 1), (1, 0)]
BLADES = {"SB_draw": [20, -49, 47, -60], "SB_back": [20, -42, 49, -43], "SB_charge2": [20, -59, 36, -70], "SB_coil": [23, -67, 44, -80], "SB_thrust": [42, -34, 75, -35],
          "SB_push": [46, -57, 75, -88], "SB_fly": [49, -81, 81, -114], "SB_over": [34, -67, 66, -100], "SB_sink": [21, -60, 55, -60],
          "UB_fair_k1b": [32, -72, 46, -110], "UB_fair_k1c": [40, -65, 69, -94], "UB_fair_k2": [35, -47, 72, -32], "UB_fair_k3": [29, -31, 63, 0],
          "KD19_gather": [-19, -40, -49, -12], "KD10_hop": [-27, -68, -61, -34], "KD11_tuck": [-26, -67, -3, -106], "KD5_dive": [-3, -104, -3, -136],
          "KD1_impact": [-4, -54, -37, -88], "KD17_sunk": [-11, -30, -41, -8], "KD7_rise": [-11, -33, -41, -2]}


def hold_pose(charge):
    c, held = charge % 52, charge + UP
    lean = (0, 1) if c < 9 else (0, -1) if 26 <= c < 34 else (0, 0)
    q = 5 if held >= HOT else 9 if held >= FIRE else 0
    if q and charge // q % 2:
        lean = (lean[0] + 1, lean[1])
    return ("NB_breath" if 18 <= c < 38 else "NB_hold", 0, 0, *((-1, 1) if held > MAX - 14 else lean), 0)


def drill(frame):
    u = frame - 16
    n, flip = TURN[(u // 2 if u < 16 else 8 + (u - 16) // 3) % 8]
    return f"UB_turn{n}", AXIS[n] if flip else -AXIS[n], -HILT - HANDS[n], 0, 0, flip


def runs(length, pose, start=0):
    out = []
    for t in range(start, length):
        if not out or out[-1][1:] != pose(t):
            out.append((t, *pose(t)))
    return out


def still(*steps):
    return [(t, name, 0, 0, *(lean or (0, 0)), 0) for t, name, *lean in steps]


TABLE = {
    "nspecial": still((0, "NB_in1"), (4, "NB_in2"), (8, "NB_lift"), (12, "NB_lift2"), (15, "NB_hold", -1, 1), (17, "NB_push"),
                      (19, "NB_push", -1, 1), (22, "NB_top"), (23, "NB_over"), (24, "NB_level"), (25, "NB_low"), (26, "NB_hit", 1, 1),
                      (30, "NB_hit"), (42, "NB_heave"), (56, "NB_up2"), (64, "NB_up3"), (69, "NB_up4"), (74, "NB_up5")),
    "nspecial_hold": runs(136, hold_pose),
    "sspecial_air": still((0, "SB_draw"), (3, "SB_back"), (6, "SB_charge2"), (10, "SB_coil"), (12, "SB_thrust"), (15, "SB_push"), (17, "SB_fly"), (26, "SB_over"), (31, "SB_sink")),
    "uspecial": [*still((0, "UB_start1"), (5, "UB_start3")), (13, "UB_pushoff", 9, -5, 0, 0, 0), *runs(43, drill, 16), (43, "fall", 0, 0, 0, 0, 0)],
    "cleave": still((0, "UB_fair_k1"), (8, "UB_fair_k1b"), (10, "UB_fair_k1c"), (12, "UB_fair_k2"), (14, "UB_fair_k3")),
    "cleave_land": still((0, "NB_hit"), (16, "NB_heave"), (26, "NB_up1"), (31, "NB_up2"), (35, "NB_up3"), (39, "NB_up4"), (43, "NB_up5")),
    "dspecial": still((0, "KD19_gather"), (10, "KD10_hop"), (18, "KD11_tuck"), (30, "KD5_dive")),
    "plunge": still((0, "KD11_tuck"), (14, "KD5_dive")),
    "crash": still((0, "KD1_impact"), (5, "KD17_sunk"), (27, "KD7_rise"), (36, "landing_lag4"), (41, "landing_lag5")),
}


def windows(move):
    """[first, last] of each run of frames with a box out: a drawing starts on the first."""
    return [[a, b] for a, b in K.windows(MOVES[move])] if move in MOVES else []


def main(cut, source):
    man_path = OUT / "knight.json"
    man = json.loads(man_path.read_text("utf-8"))
    nb = json.loads((cut / "NB.json").read_text("utf-8"))
    big, rows = json.loads(source.read_text("utf-8"))["cells"], json.loads(ROWS.read_text("utf-8"))

    def picture(name):
        for own in ("landing_lag", "fall"):
            if name.startswith(own):
                i = int(name[len(own):] or 0)
                x, y = i % K.COLS * 256, i // K.COLS * 160
                return Image.open(STRIPS / f"{own}.png").convert("RGBA").crop((x, y, x + 256, y + 160)), man["anims"][own]["blades"][i]
        if name.startswith("UB_turn"):
            n = int(name[-1])
            return Image.open(cut / f"{name}.png").convert("RGBA"), [AXIS[n], HANDS[n], AXIS[n], HANDS[n] - 42]
        return Image.open(cut / f"{name}.png").convert("RGBA"), nb.get(name[3:]) if name.startswith("NB_") else BLADES.get(name)

    def row(name, dx, dy, lx, ly, flip):
        for own in ("landing_lag", "fall"):
            if name.startswith(own):
                return rows[own][int(name[len(own):] or 0)]
        b = big[name]
        return [b["drawing"], *b["anchor"], b["px_per_art_px"], -dx if flip else dx, dy, lx, ly, flip]  # fine.py moves a mirrored one before it turns it

    for anim, steps in TABLE.items():
        length = 136 if anim == "nspecial_hold" else MOVES[anim]["len"]
        hit = windows(anim)
        for a, _ in hit:
            if a not in [s[0] for s in steps]:  # the drawing that is up starts again there
                steps = sorted([*steps, (a, *max(s for s in steps if s[0] < a)[1:])])
        rows[anim] = [row(*s[1:]) for s in steps]
        strip, blades = Image.new("RGBA", (256 * min(len(steps), K.COLS), 160 * -(-len(steps) // K.COLS))), []
        for i, (_, name, dx, dy, lx, ly, flip) in enumerate(steps):
            im, b = picture(name)
            a = np.asarray(im)
            if lx or ly:  # K.lean moves rows of palette numbers: each colour is its own number here
                flat, back = np.unique(a.reshape(-1, 4), axis=0, return_inverse=True)
                clear = int(np.flatnonzero(flat[:, 3] == 0)[0])
                c = back.reshape(160, 256).astype(int)
                c[c == clear] = -1
                c = K.lean(c, lx, ly)
                c[c < 0] = clear
                a = flat[c]
            if flip:
                a = np.roll(a[:, ::-1], 2 * K.ANCHOR[0] - 256, 1)
            cell = Image.new("RGBA", (256, 160))
            cell.paste(Image.fromarray(a.astype(np.uint8)), (dx, dy))
            strip.paste(cell, (i % K.COLS * 256, i // K.COLS * 160))
            side = -1 if flip else 1
            blades.append(b and [round(v) for x, y in (b[:2], b[2:]) for v in (lambda q: (side * q[0] + dx, q[1] + dy))(K.leaned(x, y, lx, ly))])
        strip.save(STRIPS / f"{anim}.png")
        e = {"frames": len(steps), "at": [s[0] for s in steps], "len": length, "loop": False, "blades": blades,
             "art_source": f"Firefly (Gemini 3.1) and key-pose drawings: {len({s[1] for s in steps})}, cut by tools/art/keys.py, laid out by tools/art/knight_specials_cells.py"}
        if hit:
            e["active"] = hit
        man["anims"][anim] = e
        print(anim, len(steps), "drawings, hits", hit)
    man_path.write_text(json.dumps(man, indent=1) + "\n", "utf-8")
    ROWS.write_text("{\n" + ",\n".join(f"{json.dumps(n)}: {json.dumps(r)}" for n, r in rows.items()) + "\n}\n", "utf-8")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

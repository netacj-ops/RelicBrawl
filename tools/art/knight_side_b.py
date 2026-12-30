"""knight_side_b.py: the Knight's side special on the ground, the Zwerchhau chain: which drawing stands when and where.

  python tools/art/knight_side_b.py          his rows for tools/art/atlas/fine.py, his manifest's entries, and how the moves step
                                             and strike (content/moves/longsword.json)

  python tools/art/knight_side_b.py sheet    then their drawings, cut as fine.py does it, on sheets of their own: side_b_N.png

Then tools/art/atlas/cloth.py knight and tools/art/boxes/bodies.py knight --only <the moves>. A new cut of all his sheets by fine.py takes these in too.
Whole drawings only. A drawing is set down by the heel of the foot that stands, so no foot slides: how far he steps is what is
drawn, and the sim moves him by it on the tick the drawing changes. Only after a blow his weight goes on a little (GOES). The fourth slash's first four drawings are the same for
every way it goes. The slash back is drawn to the right; he turns round on the tick before the blow, and the game mirrors him.
"""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "atlas"))
from repack import write  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SIZE = 1.13          # how he is shown: cut at 1.09 (tools/art/atlas/knight_fine.json), and his manifest's zoom does the rest
K = 7.01             # big px an art px in a drawing whose helm is 122 px
HEEL = 9.0           # his front heel ahead of his ground point as he stands, game px
GOES = [256, 256, 256, 192, 192, 128, 128, 128]  # after a blow that has a next one, 256ths of a game px a tick
BELT = 7.3           # and his buckle, in a step
WIDE = 6             # half as thick as a blow
HIGH = 9             # those at the height of his helm, that the Warchief and the Shaolin do not stand under them
# number: (file, his size in it by the helm, sole y, {foot: heel x}, buckle x, blade: guard x, y, tip x, y)
D = {
    1: ("SB01", .90, 963, dict(near=291, far=542), 505, (622, 600, 624, 320)),
    2: ("SB02", .97, 968, dict(far=419), 540, (605, 455, 218, 395)),
    3: ("SB03", .86, 971, dict(far=304, near=706), 530, (560, 434, 272, 462)),
    4: ("SB04", 1, 973, dict(far=117, near=450), 424, (562, 464, 218, 462)),
    5: ("SB05", 1, 973, dict(far=117, near=450), 430, (696, 490, 980, 488)),
    6: ("SB06", 1, 973, dict(far=117, near=450), 436, (686, 512, 936, 644)),
    7: ("SB07", .87, 973, dict(far=327, near=558), 540, (564, 466, 216, 490)),
    8: ("SB08", .90, 953, dict(far=261, near=583), 536, (608, 446, 268, 616)),
    9: ("SB09", 1, 968, dict(near=460), 540, (540, 290, 220, 486)),
    10: ("SB10", .95, 973, dict(near=276, far=719), 556, (562, 390, 186, 430)),
    11: ("SB11_b", 1, 973, dict(near=117, far=450), 438, (532, 444, 800, 500)),
    12: ("SB12_try4", 1, 968, dict(near=286, far=619), 552, (718, 488, 1008, 486)),
    13: ("SB13_b", 1, 953, dict(far=614), 470, (432, 420, 876, 424)),
    14: ("SB14", 1, 968, dict(near=286, far=619), 556, (388, 446, 104, 342)),
    15: ("SB15", .90, 968, dict(near=286, far=583), 512, (608, 592, 606, 332)),
    16: ("SB16", .88, 973, dict(near=297, far=578), 512, (604, 700, 846, 536)),
    17: ("SB17", .86, 973, dict(far=327, near=558), 530, (636, 556, 542, 208)),
    18: ("SB18", .86, 973, dict(far=327, near=558), 530, (636, 660, 874, 422)),
    19: ("SB19", 1, 948, dict(near=261, far=619), 556, (388, 444, 106, 342)),
    20: ("SB20", .97, 968, dict(far=419), 528, (604, 450, 192, 396)),
    21: ("SB21", .87, 972, dict(far=307, near=583), 536, (562, 442, 272, 460)),
    22: ("SB22", 1, 973, dict(far=117, near=450), 438, (562, 410, 216, 410)),
    23: ("SB23", 1, 973, dict(far=117, near=450), 438, (694, 406, 982, 406)),
    24: ("SB24", 1, 973, dict(far=117, near=450), 438, (664, 428, 948, 598)),
    25: ("SB25", .87, 973, dict(far=327, near=558), 532, (560, 450, 216, 452)),
    26: ("SB26", .86, 973, dict(far=327, near=558), 532, (626, 500, 486, 184)),
    27: ("SB27", .86, 973, dict(far=327, near=558), 532, (676, 570, 862, 284)),
    29: ("SB29", 1, 968, dict(near=455), 534, (538, 290, 218, 486)),
    30: ("SB30", .95, 973, dict(near=276, far=583), 536, (564, 410, 186, 430)),
    31: ("SB31", 1, 973, dict(near=117, far=450), 436, (564, 476, 176, 432)),
    32: ("SB32_b", 1, 973, dict(near=117, far=450), 436, (434, 420, 876, 424)),
    33: ("SB33_b", 1, 968, dict(near=250, far=619), 554, (390, 444, 104, 342)),
    34: ("SB34", 1, 968, dict(near=286, far=609), 552, (642, 514, 642, 184)),
    35: ("SB35", 1, 968, dict(near=286, far=609), 552, (650, 604, 888, 362)),
    36: ("SB36", 1, 968, dict(near=286, far=619), 550, (562, 340, 274, 162)),
    37: ("SB37", 1, 968, dict(near=286, far=619), 552, (602, 296, 600, 4)),
    38: ("SB38", 1, 968, dict(near=286, far=619), 552, (572, 300, 340, 68)),
    39: ("SB39", 1, 968, dict(near=286, far=619), 552, (616, 486, 616, 162)),
    40: ("SB40", 1, 968, dict(near=286, far=619), 552, (660, 592, 878, 330)),
    41: ("SB41", 1, 973, dict(near=117, far=450), 436, (614, 490, 424, 284)),
    42: ("SB42", 1, 973, dict(near=117, far=450), 440, (672, 834, 998, 842)),
    43: ("SB43", 1, 973, dict(near=117, far=450), 436, (554, 804, 228, 948)),
    44: ("SB44", 1, 973, dict(near=117, far=450), 428, (624, 762, 964, 912)),
    45: ("SB45", 1, 973, dict(near=117, far=450), 428, (611, 742, 985, 745)),
    46: ("SB46", 1, 953, dict(near=409, far=614), 466, (432, 280, 876, 286)),
    47: ("SB47", .97, 968, dict(far=286, near=619), 538, (564, 410, 186, 432)),
    48: ("SB48", 1, 968, dict(far=286, near=619), 548, (724, 454, 990, 362)),
    49: ("SB49", 1, 968, dict(far=286, near=619), 562, (390, 444, 104, 342)),
    50: ("SB50", 1, 968, dict(far=286, near=619), 548, (648, 532, 648, 228)),
    51: ("SB51", 1, 968, dict(far=286, near=619), 548, (686, 606, 928, 388)),
    # from here on: drawn between two others
    52: ("SB52", .97, 963, dict(far=543), 528, (614, 446, 287, 262)),
    53: ("SB53", .86, 971, dict(far=304, near=647), 530, (560, 434, 272, 460)),
    54: ("SB54", .88, 973, dict(far=307, near=559), 528, (588, 379, 492, 55)),
    55: ("SB55", 1, 953, dict(near=543), 528, (540, 290, 219, 487)),
    56: ("SB56", .95, 973, dict(near=276, far=588), 556, (608, 334, 377, 98)),
    57: ("SB57", 1, 968, dict(near=286, far=619), 556, (442, 424, 442, 53)),
    58: ("SB58", 1, 948, dict(far=619), 556, (651, 440, 209, 344)),
    59: ("SB59", 1, 973, dict(far=170, near=450), 446, (553, 328, 518, 14)),
    60: ("SB60_b", 1, 968, dict(near=250, far=619), 554, (371, 383, 371, 43)),
    61: ("SB61", 1, 968, dict(far=286, near=619), 548, (571, 422, 571, 70)),
    62: ("SB62", .87, 973, dict(far=327, near=558), 532, (600, 481, 319, 221)),
}
FAR, NEAR = "far", "near"
STEP4 = [(0, 8, NEAR), (3, 55, NEAR), (6, 29, NEAR), (11, 38, NEAR), (16, 30, NEAR)]  # the last one once high over his head and back again
# Slow to start, then it snaps out: he draws the blade back and holds it, the last drawings before the blow are as quick as ever.
# move: (length, [first tick, drawing, the foot that stands], the drawings that strike, the tick he turns round on, what it does)
CHAIN = {
    "sspecial": (47, [(0, 1, FAR), (2, 52, FAR), (5, 2, FAR), (10, 3, FAR), (15, 53, NEAR), (17, 4, NEAR), (18, 5, NEAR), (22, 6, NEAR), (24, 54, NEAR), (25, 7, NEAR), (28, 62, NEAR), (33, 17, NEAR), (40, 18, NEAR)], (5, 6), None,
                 {"damage": 40, "angle": 42, "bkb": 56, "kbg": 0, "hitlag": 45, "steady": True, "stun": 31}),
    "slash_2": (41, [(0, 8, NEAR), (2, 55, NEAR), (4, 9, NEAR), (8, 10, NEAR), (13, 56, FAR), (15, 11, FAR), (16, 12, FAR), (20, 13, FAR), (22, 57, FAR), (24, 14, FAR), (28, 15, FAR), (34, 16, FAR)], (12, 13), None,
                {"damage": 40, "angle": 55, "bkb": 57, "kbg": 0, "hitlag": 45, "steady": True, "stun": 31}),
    "slash_3": (42, [(0, 19, FAR), (2, 58, FAR), (5, 20, FAR), (9, 21, FAR), (15, 22, NEAR), (16, 23, NEAR), (20, 24, NEAR), (22, 59, NEAR), (23, 25, NEAR), (26, 62, NEAR), (30, 26, NEAR), (36, 27, NEAR)], (23, 24), None,
                {"damage": 60, "angle": 58, "bkb": 57, "kbg": 0, "hitlag": 45, "steady": True, "stun": 36}),
    "slash_4": (54, [*STEP4, (21, 31, FAR), (22, 32, FAR), (28, 60, FAR), (30, 33, FAR), (35, 34, FAR), (44, 35, FAR)], (32,), None, {"damage": 110, "angle": 40, "bkb": 62, "kbg": 78, "hitlag": 130}),
    "slash_4_back": (56, [*STEP4, (20, 46, FAR), (23, 47, NEAR), (24, 48, NEAR), (30, 61, NEAR), (32, 49, NEAR), (37, 50, NEAR), (46, 51, NEAR)], (48,), 23,
                     {"damage": 110, "angle": 42, "bkb": 62, "kbg": 80, "hitlag": 130}),
    "slash_4_up": (54, [*STEP4, (21, 36, FAR), (22, 37, FAR), (28, 38, FAR), (33, 39, FAR), (43, 40, FAR)], (37,), None, {"damage": 105, "angle": 88, "bkb": 58, "kbg": 94, "hitlag": 130}),
    "slash_4_down": (54, [*STEP4, (21, 41, FAR), (22, 42, FAR), (28, 45, FAR), (36, 44, FAR)], (42,), None, {"damage": 105, "angle": 28, "bkb": 58, "kbg": 75, "hitlag": 130}),
}
START = {"slash_2": "sspecial", "slash_3": "slash_2", "slash_4": "slash_3", "slash_4_back": "slash_3", "slash_4_up": "slash_3", "slash_4_down": "slash_3"}


def laid(name, feet):
    """[tick, file, px a game px, anchor x, y, his place in the game, blade], and where his feet stand at the end."""
    length, steps, strikes, turn, _ = CHAIN[name]
    snap = steps[next(i for i, s in enumerate(steps) if s[1] in strikes) - 1][0] if turn is None else turn  # his weight is over the front foot from here
    feet, rows, at, struck = dict(feet), [], 0.0, False
    for t, n, foot in steps:
        file, size, sole, heels, belt, blade = D[n]
        k, way = K * size * 2 / SIZE, -1 if turn is not None and t >= turn else 1
        if n == 46:                                                    # he turns on the front foot: the other one is his front foot now
            feet[NEAR] = feet[FAR] + (heels[NEAR] - heels[FAR]) / k
        if not struck:
            front = feet[foot] - way * HEEL
            at = 0.0 if not rows else front if t >= snap or n == 46 else max(at, feet[foot] + (belt - heels[foot]) / k - BELT)  # never back a step
        struck = struck or n in strikes
        x = heels[foot] + way * (at - feet[foot]) * k
        rows.append((t, file, k / 2 * SIZE, x, sole, at, [round(v) for v in ((blade[0] - x) / k * 2, (blade[1] - sole) / k * 2, (blade[2] - x) / k * 2, (blade[3] - sole) / k * 2)]))
        feet |= {f: feet[foot] + way * (h - heels[foot]) / k for f, h in heels.items()}
    return rows, {f: x - at for f, x in feet.items()}, at


def sheets():
    import numpy as np
    from PIL import Image
    import fine
    import pack
    out = ROOT / "art/frames/knight"
    recipe = json.loads((fine.HERE / "knight_fine.json").read_text("utf-8"))
    fine.ZOOM = recipe.get("zoom", fine.ZOOM)                       # as his other sheets were cut
    shown, arts = fine.cells("knight", tuple(CHAIN))
    sx, sy = round(pack.SHADOW[0] / fine.ZOOM), round(pack.SHADOW[1] / fine.ZOOM)
    boxes, where = {}, {}
    for n, cells in shown.items():
        for k, left, top in cells:
            h, w = arts[k].shape[:2]
            grow = (max(left + sx, 0), 0, max(sx - left - w, 0), max(sy - top - h, 0))  # room for the foot shadow
            where.setdefault(n, []).append((boxes.setdefault((k, grow), len(boxes)), [w + grow[0] + grow[2], h + grow[3], left - grow[0], top]))
    spots, pages = pack.place([(arts[k].shape[1] + g[0] + g[2], arts[k].shape[0] + g[3]) for k, g in boxes])
    pics = [np.zeros((h, w, 4), np.uint8) for w, h in pages]
    for (k, g), (s, x, y) in zip(boxes, spots):
        h, w = arts[k].shape[:2]
        pics[s][y:y + h, x + g[0]:x + g[0] + w] = arts[k]
    path = out / "knight.json"
    man = json.loads(path.read_text("utf-8"))
    names = [f"side_b_{s}.png" for s in range(len(pics))]
    man["sheets"] = [s for s in man["sheets"] if not s.startswith("side_b_")] + names
    for old in out.glob("side_b_*.png"):
        old.unlink()
    for name, pic in zip(names, pics):
        Image.fromarray(pic).save(out / name, optimize=True)
    first = len(man["sheets"]) - len(names)
    for n, cells in where.items():
        e = man["anims"][n]
        e.pop("png", None)
        e["art_source"] = recipe["art_source"]
        e["rects"] = [[spots[b][0] + first, *spots[b][1:], *q] for b, q in cells]
    write(path, man, b"\r\n" in path.read_bytes())
    print(f"{len(boxes)} drawings, sheets {pages}, {sum((out / n).stat().st_size for n in names) / 1e6:.1f} MB")


def main():
    cells, man_path, moves_path = ROOT / "tools/art/atlas/knight_cells.json", ROOT / "art/frames/knight/knight.json", ROOT / "content/moves/longsword.json"
    rows, man, ends, new = json.loads(cells.read_text("utf-8")), json.loads(man_path.read_text("utf-8")), {None: {FAR: HEEL, NEAR: -HEEL}}, {}
    cut = {r[0]: (r[1], at) for n in CHAIN if n in rows for r, at in zip(rows[n], man["anims"][n].get("rects", []))}  # new times alone need no new cut
    source = man["anims"]["sspecial"].get("art_source", "")
    if "sspecial_air" not in rows:                                     # his rising thrust, now only in the air
        rows["sspecial_air"], man["anims"]["sspecial_air"] = rows.pop("sspecial"), man["anims"].pop("sspecial")
    for name, (length, steps, strikes, turn, does) in CHAIN.items():
        got, ends[name], far = laid(name, ends[START.get(name)])
        rows[name] = [[f, round(x, 1), float(y), round(s, 4), 0, 0, 0, 0, 0] for _, f, s, x, y, _, _ in got]
        out = [i for i, s in enumerate(steps) if s[1] in strikes]
        until = [s[0] - 1 for s in steps[1:]] + [length - 1]
        window = [steps[out[0]][0], until[out[-1]]]
        kept = {}
        if all(r[0] in cut for r in rows[name]):
            kept = {"art_source": source, "rects": [[*cut[f][1][:5], cut[f][1][5] - round((x - cut[f][0]) * SIZE / s / man["zoom"]), cut[f][1][6]] for f, x, _, s, *_ in rows[name]]}
        man["anims"][name] = {"frames": len(steps), "at": [s[0] for s in steps], "len": length, "loop": False, "blades": [g[6] for g in got], "art_source": "", "active": [window]} | kept
        moved, was, boxes = [], 0.0, []
        for i, g in enumerate(got):
            go, was = round(g[5] * 256) - round(was * 256), g[5]
            if go:
                moved.append({"from": g[0], "to": g[0], "vx": go * (-1 if turn is not None and g[0] >= turn else 1)})
        by = [0] * length
        for m in moved:
            by[m["from"]] = m["vx"]
        if name in START:                                              # his weight went on after the last blow, and so much less is left to go
            less = 1 - (sum(GOES) + GOES[-1] * 2) / sum(abs(v) for v in by)
            by = [round(v * less) for v in by]
            by[0:2] = GOES[-1:] * 2
        if not name.startswith("slash_4"):
            by[window[0] + 1:window[0] + 1 + len(GOES)] = GOES
        stands = []
        for t, v in enumerate(by):
            if stands and stands[-1]["vx"] == v:
                stands[-1]["to"] = t
            else:
                stands.append({"from": t, "to": t, "vx": v})
        for i in out:
            hx, hy, tx, ty = [v / 2 for v in got[i][6]]
            long = ((tx - hx) ** 2 + (ty - hy) ** 2) ** .5
            hx, hy = hx - (tx - hx) / long * 5, hy - (ty - hy) / long * 5  # his hands with it: one who stands close is struck too
            wide = HIGH if name in ("slash_3", "slash_4", "slash_4_back") else WIDE
            tx, ty = tx - (tx - hx) / long * (wide - WIDE), ty - (ty - hy) / long * (wide - WIDE) + 3 * (turn is not None)  # as far as the thin ones; the slash back slants up, so a little lower
            if wide == HIGH:                                               # and with the flames under the blade: a foe who has just landed crouches
                hy, ty = hy + 5, ty + 5
            boxes.append({"id": 0, "from": steps[i][0], "to": until[i], "x": round(hx), "y": round(hy), "x2": round(tx), "y2": round(ty), "r": wide, **does, "flip": "F",
                          "tags": ["sweetspot"] if name.startswith("slash_4") else []})
        if name == "slash_4_up":                                       # on its way up it goes through the one before him, where the slash before has put him
            boxes.append({**boxes[0], "id": 1, "x": 10, "y": -38, "x2": 39, "y2": -39, "r": HIGH, "to": boxes[0]["from"] + 3, "tags": []})
        head = {"kind": "special", "len": length, "iasa": length}
        if name == "sspecial":
            head |= {"air": "sspecial_air"}
        if name in ("sspecial", "slash_2", "slash_3"):
            head |= {"next": {"sspecial": "slash_2", "slash_2": "slash_3", "slash_3": "slash_4"}[name], "next_from": window[0] + 8, "next_from_whiff": window[0] + 10}
        if name == "slash_3":
            head |= {"next_ways": {"back": "slash_4_back", "up": "slash_4_up", "down": "slash_4_down"}}
        if turn is not None:
            head |= {"turn": turn}
        head |= {"armour": {"from": 3, "to": window[0], "kb": 80} if name.startswith("slash_4") else {"from": window[0] - 9, "to": window[0] + 2, "kb": 80}}  # all the last wind-up; of the others no more than before they were slowed
        new[name] = (head, stands, boxes)
        print(name, "steps", round(far, 1), "strikes", window, [b[6] for b in got if b[1] in [D[s][0] for s in strikes]], [round(g[5], 1) for g in got])
    raw = moves_path.read_bytes().decode("utf-8")
    nl = "\r\n" if "\r\n" in raw else "\n"
    text = raw.replace("\r\n", "\n")
    if '"sspecial_air": {' not in text:
        text = text.replace('    "sspecial": {', '    "sspecial_air": {')
    for name in new:                                                   # written again: the old ones go
        text = re.sub(r',\n    "%s": \{\n.*?\n    \}(?=,?\n)' % name, "", text, flags=re.S)
    line = lambda d: "        " + json.dumps(d)  # noqa: E731
    said = [f'    "{n}": {{\n      {json.dumps(h)[1:-1]},\n      "movement": [\n' + ",\n".join(map(line, m)) + '\n      ],\n      "hitboxes": [\n' + ",\n".join(map(line, b)) + "\n      ]\n    }"
            for n, (h, m, b) in new.items()]
    at = text.rindex("\n    }\n  }\n}") + 6                              # after his last special
    text = text[:at] + ",\n" + ",\n".join(said) + text[at:]
    json.loads(text)
    moves_path.write_bytes(text.replace("\n", nl).encode("utf-8"))
    write(man_path, man, b"\r\n" in man_path.read_bytes())
    raw = cells.read_bytes()
    cells.write_bytes(("{\n" + ",\n".join(f"{json.dumps(n)}: {json.dumps(r)}" for n, r in rows.items()) + "\n}\n").replace("\n", "\r\n" if b"\r\n" in raw else "\n").encode("utf-8"))


if __name__ == "__main__":
    sheets() if sys.argv[1:] == ["sheet"] else main()

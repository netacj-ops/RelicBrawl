"""The Shaolin's weapon trails, made as the Jarl's (jarl_trails.py): writes art/fx/monk/<move>.png and slash.json.

  python -B tools/art/fx/monk_trails.py [moves,comma,separated | points]

SWINGS: "4f" is the front cap of his staff in drawing 4 of the packed move, "4r" the rear one (monk_points.json, written by
tools/art/atlas/monk_pack.py points), "4=44,-64" a point by hand; "~" lays the arc behind him. `points` prints them.
"t12=34,-60" is the drawing shown on tick 12: it stays right when drawings are added or moved, as hits keep their ticks.
"""
import json
import sys

import axe_trails as at
import jarl_trails as jt

jt.RECIPE = json.loads((at.ROOT / "tools/art/atlas/monk.json").read_text(encoding="utf-8"))
jt.POINTS = json.loads((at.ROOT / "tools/art/fx/monk_points.json").read_text(encoding="utf-8"))
at.use("monk", "staff")
at.Z, jt.RECIPE["height"] = 0.4432, 0.2216  # the points by hand were read at this size; `zoom` in slash.json shows the trails at his own
LIGHT, HEAVY = at.LIGHT, at.HEAVY
SWINGS = {
    "jab1": (LIGHT, ["3f 4f"]),
    "jab2": (LIGHT, ["3f 4f 5f 6f"]),
    "jab3": (HEAVY, ["2=0,-52 3f 4f"]),
    "ftilt": (LIGHT, ["3=32,-60 4f 5f"]),
    "utilt": (LIGHT, ["3f 4f 5f 6f 7f", "5r 6r 7r"]),
    "utilt2": (LIGHT, ["2f 3f 4f 5f"]),
    "dtilt": (LIGHT, ["1f 2f 3f"]),
    "dtilt2": (LIGHT, ["4f 5f"]),
    "dash_attack": (HEAVY, ["3=10,-20 4=30,-40 5=44,-64"]),  # his foot
    "fsmash": (HEAVY, ["7f 8f 9f"]),
    "usmash": (HEAVY, ["5=-30,-30 6=-20,-70 7=-4,-92 9=24,-84"]),  # his feet
    "dsmash": (HEAVY, ["5f 6f", "~6r 7r 8=0,-24 9f", "9f 10f 11f 12f"]),
    "nair": (LIGHT, ["3f 4f 5r 6r", "~3r 4r 5f 6f", "7f 8f 9f 10f", "~7r 8r 9r 10r", "11f 12f 13f 14f", "15f 16f 17f"]),
    "fair": (HEAVY, ["4f 5f 6f"]),
    "bair": (HEAVY, ["1=-30,-52 2r 3r"]),
    "uair": (LIGHT, ["2f 3f 4f", "2r 3r 4r"]),
    "dair": (HEAVY, ["4f 5f 6f"]),
    "getup_attack": (LIGHT, ["4=0,-80 5=45,-45", "6=0,-80 7=-42,-45"]),  # his feet
    "ftilt2": (LIGHT, ["2r 3f 4f 5f 6f", "6f 7f"]),
    "airkick": (HEAVY, ["t13=35,-34 t17=47,-49"]),  # his foot
    "throw_b": (LIGHT, ["t11=-3,-110 t13=-55,-88 t16=-73,-25"]),
    "throw_u": (LIGHT, ["t12=44,-45 t13=50,-74 t18=43,-105"]),
    "throw_d": (LIGHT, ["t13=32,-82 t17=72,-2"]),
    "uspecial": (LIGHT, ["fan"]), "uspecial_air": (LIGHT, ["fan"]), "uspecial_hold": (LIGHT, ["fan"]),  # fan()
}
FAINT = {  # half as strong, as the Warchief's touch: his bare hand and his sleeve
    "nspecial": ["t8=11,-64 t12=34,-60"], "nspecial_full": ["t8=11,-64 t12=34,-60"], "nspecial_air": ["t7=22,-53 t12=37,-67"],
    "dspecial_hit": ["t5=42,-42 t8=75,-65"], "bow": ["t3=22,-55 t10=75,-68"],
    "short": ["t2=20,-30 t4=35,-8"], "ledge_attack": ["t17=45,-24 t20=80,-14"],
    "grab": ["t0=20,-45 t3=45,-63"], "grab_dash": ["t3=38,-22 t7=52,-60"], "grab_pivot": ["t5=25,-40 t7=44,-60"],
    "double_jump": ["~t0=43,-16 t5=40,-37 t8=43,-44 t12=41,-55", "~t0=-47,-16 t5=-45,-37 t8=-42,-44 t12=-42,-55"],
}
FAN = {"uspecial": (8, 44, 1.0), "uspecial_air": (8, 44, 1.0), "uspecial_hold": (0, 40, 0.6)}  # the staff turning over his head: from, to, how strong
FAN_R, FAN_FLAT, FAN_TURN = 46, 11, 30  # px: half the staff, how flat its circle is seen; degrees a tick: a blow every 6


def path(anim, swing):
    out = []
    for token in swing.split():
        n, _, p = token.partition("=")
        i = max(k for k, a in enumerate(at.MAN["anims"][anim]["at"]) if int(a) <= int(n[1:])) if n[0] == "t" else int(n.rstrip("fr")) - 1
        out.append((i, at.np.array([float(v) for v in p.split(",")]) if p else jt.end(anim, i, {"f": "front", "r": "rear"}[n[-1]])))
        assert out[-1][1] is not None, f"{anim}: no cap marked in drawing {n}"
    return out


SINK = [((-42, -96), (40, -96)), ((-36, -80), (32, -104)), ((-39, -73), (31, -115)), ((-28, -102), (32, -87)), ((-33, -111), (37, -77)),
    ((-27, -104), (45, -79))]  # uspecial_hold's staff, its rear and front end in each drawing, read by eye


def caps(anim, i):
    """Both ends of the staff over his head in a drawing: the marked ones, else (few drawings) those of the one before."""
    if anim == "uspecial_hold":
        return tuple(at.np.array(p, float) for p in SINK[i])
    while i >= 0:
        rear, front = jt.end(anim, i, "rear"), jt.end(anim, i, "front")
        if rear is not None and front is not None:
            return rear, front
        i -= 1
    raise ValueError(f"{anim}: no staff marked")


def fan(anim, src, strength):
    """The circle of the turning staff, two of pixelfx's crescents a half turn apart, tilted as the staff is drawn, behind him."""
    np, begin, out = at.np, [int(a) for a in at.MAN["anims"][anim]["at"]], []
    first, last, weight = FAN[anim]
    grow = at.ns.FX["melee/sword-slash"][0][-1]
    sweep, at.ns.SWEEP = at.ns.SWEEP, 0  # a flat circle's ends are short ways on purpose
    for t in range(first, last):
        i = max(k for k, b in enumerate(begin) if b <= t % at.MAN["anims"][anim]["len"])
        rear, front = caps(anim, i)
        mid, along = (rear + front) / 2, front - rear
        if abs(along[1]) > abs(along[0]):
            along = np.array([1.0, 0.0])
        along = along / np.hypot(*along) * (1 if along[0] >= 0 else -1)
        cell = np.zeros((at.SIZE[1], at.SIZE[0], 4), np.uint8)
        for half in (0, 180):
            turn = np.radians(half + t * FAN_TURN + np.linspace(-110, 0, 12))
            pts = [mid + along * np.cos(a) * FAN_R + np.array([-along[1], along[0]]) * np.sin(a) * FAN_FLAT for a in turn]
            at.arc(cell, pts, LIGHT, src[grow], strength * weight, at.body(anim, i), mid)
        out.append(cell)
    at.ns.SWEEP = sweep
    return first, out


def cells(anim, depth, swings, src, strength, usual=at.cells):
    return fan(anim, src, strength) if anim in FAN else usual(anim, depth, swings, src, strength)


at.path, at.SWINGS, at.FAINT, at.cells = path, SWINGS, FAINT, cells

if __name__ == "__main__":
    if sys.argv[1:2] == ["points"]:
        for m in sys.argv[2:]:
            print(m, " ".join(f"{i + 1}@{a:g}" + "".join(f" {k[0]}{p.round().astype(int).tolist()}" for k in ("rear", "front") if (p := jt.end(m, i, k)) is not None)
                  for i, a in enumerate(at.MAN["anims"][m]["at"])))
    else:
        at.main(sys.argv[1].split(",") if len(sys.argv) > 1 else None)
        out = at.ROOT / "art/fx/monk/slash.json"
        man = json.loads(out.read_text(encoding="utf-8"))
        for e in man["slash"].values():
            e.setdefault("zoom", 0.88)
        out.write_text(json.dumps(man, indent=1) + "\n", encoding="utf-8", newline="\n")

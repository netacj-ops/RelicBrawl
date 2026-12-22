"""The Jarl's weapon trails, made as the Warchief's (axe_trails.py): writes art/fx/huscarl/<move>.png and slash.json.

  python -B tools/art/fx/jarl_trails.py [moves,comma,separated | points]

His mail is steel too, so the ends of his weapons are not found by colour but read from jarl_points.json: the middle of the axe
head and the tip of the sword in each cut drawing, px of its canvas (written from the art's own marks). SWINGS: "6a" is the
axe in drawing 6 of the packed move, "6s" the sword, "4=60,-56" a point by hand; "~" lays the arc behind him. `points` prints them.
"""
import json
import sys

import axe_trails as at

RECIPE = json.loads((at.ROOT / "tools/art/atlas/huscarl.json").read_text(encoding="utf-8"))
POINTS = json.loads((at.ROOT / "tools/art/fx/jarl_points.json").read_text(encoding="utf-8"))
at.use("huscarl", "dane_axe")
LIGHT, HEAVY = at.LIGHT, at.HEAVY
SWINGS = {
    "jab2": (LIGHT, ["2a 3a 4a"]),
    "jab3": (HEAVY, ["3a 4a 5a 6a 7a"]),
    "ftilt": (LIGHT, ["4a 5a 6a 7a"]),
    "utilt": (LIGHT, ["3a 4a 5a 6a"]),
    "dtilt": (LIGHT, ["1a 2a 3a 4a"]),
    "dash_attack": (HEAVY, ["4a 5a 6a 7a 8a 9a"]),
    "fsmash": (HEAVY, ["12s 13s 14s 15s 16s"]),
    "usmash": (HEAVY, ["10s 11s 12s 13s 14s"]),
    "dsmash": (HEAVY, ["9=-30,-40 10s 11s 12s", "14s 15s 16s"]),
    "getup_attack": (LIGHT, ["2=-58,-20 3a 4a 5a 6a"]),
    "nair": (LIGHT, ["2a 3a 4a 5a", "7a 8a 9a 10a"]),
    "fair": (HEAVY, ["5a 6a 7a 8a"]),
    "bair": (HEAVY, ["2a 3a 4a 5a"]),
    "uair": (LIGHT, ["2a 3a 4a 5a 6a"]),
    "dair": (HEAVY, ["5a 6a 7a 8a 9a"]),
    "nspecial": (HEAVY, ["6a 7a 8a 9a"]),
    "nspecial_air": (HEAVY, ["3a 4a 5a"]),
    "sspecial": (LIGHT, ["3a 4a 5a 6a"]),
    "sspecial_air": (LIGHT, ["3a 4a 5a"]),
    "uspecial": (HEAVY, ["4a 5a 6a 7a 8a", "12a 13a 14a 15a"]),
    "uspecial_air": (HEAVY, ["3a 4a 5a 6a", "10a 11a 12a 13a"]),
    "throw_b": (LIGHT, ["4a 5a 6a"]),
}


def cuts(anim):
    """The cut drawings of a packed animation, in order."""
    if anim in RECIPE["scenes"]:
        out = []
        for part in RECIPE["scenes"][anim]:
            move, _, run = part.rstrip("]").partition("[")
            first, last = map(int, run.split(":")) if run else (1, at.MAN["anims"][RECIPE["names"].get(move, [move])[0]]["frames"])
            out += [(move, i) for i in range(first, last + 1)]
        return out
    move = next((m for m, names in RECIPE["names"].items() if anim in names), anim)
    return [(move, i + 1) for i in range(at.MAN["anims"][anim]["frames"])]


def end(anim, i, which):
    move, n = cuts(anim)[i]
    p = POINTS.get(f"{move}_{n:02d}", {}).get(which)
    if p is None:
        return None
    lift = RECIPE["lift"].get(move, 0)
    lift = lift[min(n, len(lift)) - 1] if isinstance(lift, list) else lift
    x = (p[0] - RECIPE["ground"][0]) * (-1 if move in RECIPE["mirror"] else 1)
    return at.np.array([x, p[1] - RECIPE["ground"][1] - lift]) * RECIPE["height"]


def path(anim, swing):
    out = []
    for token in swing.split():
        n, _, p = token.partition("=")
        i = int(n.rstrip("as")) - 1
        out.append((i, at.np.array([float(v) for v in p.split(",")]) if p else end(anim, i, {"a": "axe", "s": "sword"}[n[-1]])))
        assert out[-1][1] is not None, f"{anim}: nothing marked in drawing {n}"
    return out


at.path, at.SWINGS = path, SWINGS

if __name__ == "__main__":
    if sys.argv[1:2] == ["points"]:
        for m in sys.argv[2:]:
            e = at.MAN["anims"][m]
            print(m, " ".join(f"{i + 1}@{a:g}" + "".join(f" {k[0]}{p.round().astype(int).tolist()}" for k in ("axe", "sword") if (p := end(m, i, k)) is not None)
                  for i, a in enumerate(e["at"])))
    else:
        at.main(sys.argv[1].split(",") if len(sys.argv) > 1 else None)

"""Blackbeard's weapon trails, made as the Warchief's (axe_trails.py): writes art/fx/pirate/<move>.png and slash.json.

  python -B tools/art/fx/pirate_trails.py [moves,comma,separated]

SWINGS: "5=24,-85" is the tip of his cutlass in drawing 5 of the packed move, screen px from his ground point; read off the
drawings, so a drawing moved or resized in the pack needs its tip read again.
"""
import sys

import axe_trails as at

at.use("pirate", "cutlass")
at.SIZE = (288, 176)  # his blade reaches further up than the Warchief's axes
at.ANCHOR = (128, 160)
at.USUAL = at.SIZE, at.ANCHOR, at.PIVOT
at.SWINGS = {
    "fsmash": (at.HEAVY, ["4=-45,-51 5=-18,-51 6=24,-85 7=38,-90 8=80,-7"]),
    "uair": (at.LIGHT, ["1=17,-25 2=70,-70 3=-39,-118 4=-82,-49"]),
    "fair": (at.HEAVY, ["1=-52,-58 2=-50,-92 3=71,-70 4=69,-70 5=19,-19"]),
    "dair": (at.HEAVY, ["2=10,-97 3=54,-21 4=64,-20"]),
    "usmash": (at.HEAVY, ["4=41,-8 5=24,-104 6=-4,-135 7=-68,-63"]),
}
at.PLACES = {}

if __name__ == "__main__":
    at.main(sys.argv[1].split(",") if len(sys.argv) > 1 else None)

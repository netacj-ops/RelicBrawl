"""Grab, throw and footstool strips for both fighters: cells -> art/frames/<fighter>/<anim>.png, entries added to
<fighter>.json. Only these animations are written; every other strip and manifest entry is left as it is
(strips.py would repack all of them).

  python tools/art/model3d/grabstrips.py

Cells: art/reference/<fighter>/grab_b/cell_NN.png (rig poses in D:/RelicBrawl-work/scratch/grab-sample/gb.py, order
below) and, for the Gladiator, the approved sample's grab_a/ (grab, pummel, forward throw). Timing: content/moves/
<weapon>.json "grab" (stand/dash/pivot box frames, pummel len, throw release and len) and core STOOL_GROUND /
TREAD_FALL_FRAMES. See docs/handoff/grab-anims.md for which game state plays what.
"""
import json
from pathlib import Path

from PIL import Image

from strips import lift  # noqa: E402  (same folder)

ROOT = Path(__file__).resolve().parents[3]
CELL = (256, 160)
ORDER = {  # grab_b drawing order, as gb.py built the poses
    "gladiator": ["grab_wind", "whiff", "dash_grab", "hold", "bthrow_turn", "bthrow_heave", "bthrow_follow",
                  "uthrow_crouch", "uthrow_launch", "uthrow_follow", "dthrow_lift", "dthrow_slam", "dthrow_pin",
                  "stool_jump", "v_grabbed", "v_pummeled", "v_thrown", "v_stooled", "v_treadfall"],
    "ronin": ["grab_wind", "grab", "whiff", "dash_grab", "hold", "pummel", "fthrow_brace", "fthrow_push",
              "bthrow_turn", "bthrow_heave", "bthrow_follow", "uthrow_crouch", "uthrow_launch", "uthrow_follow",
              "dthrow_lift", "dthrow_slam", "dthrow_pin", "stool_jump", "v_grabbed", "v_pummeled", "v_thrown",
              "v_stooled", "v_treadfall"],
}
SAMPLE = {"grab": 0, "pummel": 2, "fthrow_brace": 3, "fthrow_push": 4}  # the Gladiator's grab_a cells
WEAPON = {"gladiator": "short_sword", "ronin": "katana"}
STOOL_GROUND, TREAD_FALL = 20, 36  # core/fighter.gd


def cells(fighter):
    ref = ROOT / "art/reference" / fighter
    out = {p: ref / "grab_b" / f"cell_{k:02d}.png" for k, p in enumerate(ORDER[fighter])}
    if fighter == "gladiator":
        out.update({p: ref / "grab_a" / f"cell_{k:02d}.png" for p, k in SAMPLE.items()})
    return out


def anims(fighter):
    g = json.loads((ROOT / f"content/moves/{WEAPON[fighter]}.json").read_text("utf-8"))["grab"]
    t = g["throws"]
    rel = {d: t[d]["release"] for d in t}
    a = {  # name: (drawings as (pose, first frame), len, loop)
        "grab": ([("grab_wind", 0), ("grab", g["stand"]["from"] - 1), ("whiff", g["stand"]["to"] + 6)], g["stand"]["len"], False),
        "grab_dash": ([("grab_wind", 0), ("dash_grab", g["dash"]["from"] - 2), ("whiff", g["dash"]["to"] + 7)], g["dash"]["len"], False),
        "grab_hold": ([("hold", 0)], 1, True),
        "grab_pummel": ([("hold", 0), ("pummel", 1), ("hold", 4)], g["pummel"]["len"], False),
        "throw_f": ([("fthrow_brace", 0), ("fthrow_push", rel["f"])], t["f"]["len"], False),
        "throw_b": ([("bthrow_turn", 0), ("bthrow_heave", max(rel["b"] - 8, 4)), ("bthrow_follow", rel["b"])], t["b"]["len"], False),
        "throw_u": ([("uthrow_crouch", 0), ("uthrow_launch", rel["u"]), ("uthrow_follow", rel["u"] + 8)], t["u"]["len"], False),
        "throw_d": ([("dthrow_lift", 0), ("dthrow_slam", max(rel["d"] - 5, 4)), ("dthrow_pin", rel["d"])], t["d"]["len"], False),
        "held": ([("v_grabbed", 0)], 1, True),
        "held_hit": ([("v_pummeled", 0)], g["pummel"]["len"], False),
        "thrown": ([("v_thrown", 0)], 1, True),
        "stooled": ([("v_stooled", 0)], STOOL_GROUND, False),
        "tread_fall": ([("v_treadfall", 0)], TREAD_FALL, False),
        "footstool_jump": ([("stool_jump", 0)], 10, False),
    }
    # the pivot grab is the standing grab, drawn facing the way it reaches (the view flips it), on its own frames
    a["grab_pivot"] = ([("grab_wind", 0), ("grab", g["pivot"]["from"] - 2), ("whiff", g["pivot"]["to"] + 7)], g["pivot"]["len"], False)
    return a


def build(fighter):
    src, out = cells(fighter), ROOT / "art/frames" / fighter
    man_path = out / f"{fighter}.json"
    man = json.loads(man_path.read_text("utf-8"))
    for name, (draw, length, loop) in anims(fighter).items():
        at = [f for _, f in draw]
        assert at[0] == 0 and at == sorted(set(at)) and at[-1] < length, f"{fighter} {name}: bad frame starts {at}"
        png = "grab.png" if name == "grab_pivot" else f"{name}.png"
        if name != "grab_pivot":
            strip = Image.new("RGBA", (CELL[0] * len(draw), CELL[1]))
            for i, (pose, _) in enumerate(draw):
                c = Image.open(src[pose]).convert("RGBA")
                assert c.size == CELL and c.getbbox(), f"{src[pose]}: bad cell"
                strip.paste(c, (CELL[0] * i, 0))
            (lift(strip) if name == "stooled" else strip).save(out / png)   # stepped on: crumpled on the floor, not in it
        man["anims"][name] = {"png": png, "frames": len(draw), "at": at, "len": length, "loop": loop,
                              "art_source": "Redraw route: rig poses (grab-sample gb.py), drawn by an image model "
                                            "(docs/ai_assets.md, grab batch), cut by redraw.py, packed by grabstrips.py"}
    man_path.write_text(json.dumps(man, indent=1) + "\n", "utf-8")
    print(f"{fighter}: {len(anims(fighter))} grab/footstool anims")


if __name__ == "__main__":
    for f in ORDER:
        build(f)

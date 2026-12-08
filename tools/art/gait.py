"""Write a warrior's walk and run cycles from step paths, so the feet plant (docs/art/animation_guide.md).

  python tools/art/gait.py gladiator [--out art/previews/rig]     # rewrites "walk" and "run" in art/anims/gladiator/stance.json

Each foot follows a real step: it strikes heel first, lies flat while the body passes over it, rolls onto its
toe, lifts, swings forward and strikes again; the other foot does the same half a cycle later. While a foot is
down, the part of it on the ground moves back at one steady speed (the ground's), which is what "planted"
means; the script prints how far any frame is off that. The body sinks and rises once per step, the arms
counter the legs, and the weapon and the shield hold the angles of the warrior's ready stance (idle key 0).
The legs are solved with doll.solve(), the same solver as tools/art/pose_tool.py --foot-f / --foot-b.
With --out it draws <anim>.gif and <anim>_strip.png there: the ground ticks slide at the stride's own speed.

Each cycle covers the ground the game moves a fighter at full speed (core/fighter.gd WALK_SPEED, RUN_SPEED, times
view/main.gd VIEW_SCALE): a gait that leaves out "stance" gets the one that does, so after a speed change running the
script again is all it takes. The view plays a cycle at the fighter's speed over the cycle's (docs/art/animation_guide.md,
"Playback speed"). --game also draws <anim>_game_speed.gif, with the ground at the game's speed.
"""
import argparse, json, math, pathlib, re, sys
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll

# stride: how far a foot goes in front of and behind its middle (px). stance: the part of the cycle a foot is down;
# left out, it is the one that makes the cycle cover the game's speed (2 x stride / (speed x len)), so a planted foot
# keeps pace with the stage. Legs 26 px long put at most about 24 px of ground under a planted foot, so at the game's
# walk speed (4.8 px a frame) a foot is down 5 frames at most (4 here): the full-speed walk is a jog, both feet off the ground
# between steps. strike / toe_off: foot pitch when it lands / leaves (+ = heel up). flat: the parts of the stance where
# the foot has come down flat and where its heel starts to rise. lift: how high the swinging foot goes. kick (near,
# far): how far each foot folds up behind as it leaves: the near foot kicks high, knee forward, so it passes over
# the far leg, and the far foot trails low behind like a stride. mid: the middle of each foot's path (near, far),
# near its own hip (near hip x = 7, far hip x = -6). The body is drawn three-quarter on, so the feet run on two
# tracks: with the middles a little more than 2 x stride apart the near foot is always ahead of the far foot and the
# legs never make an X. reach: how far each foot (near, far) swings out ahead before it comes back to strike. drop, bob, low: how far the body
# sits, how much it bobs, and the phase after a strike at which it is lowest. A leg is 26 px and nearly straight
# at rest, so 1 px of drop bends a knee a lot: sit only as low as the stride needs (the script prints a leg that
# cannot reach), or the walk turns into a crouch. lean: forward lean (degrees).
# arm, shield: swing of the weapon arm and of the shield arm (degrees). carry: how far the shield arm is raised
# forward of the stance, so the shield does not hide the near leg. arm_back, blade_down: how far the weapon arm
# trails behind and the weapon points down (a run). every: frames between keys.
GAITS = {
    "gladiator": {
        "walk": dict(len=20, every=1, stride=9.5, strike=-12, toe_off=30, flat=(0.2, 0.7), lift=3.0, kick=(12.0, 4.0),
                     mid=(10.5, -11.5), drop=2.6, bob=1.0, low=0.1, lean=8, arm=22, shield=4, elbow=25, blade=5, carry=30),
        "run": dict(len=14, every=1, stride=10.0, strike=-8, toe_off=30, flat=(0.2, 0.7), lift=3.0, kick=(12.0, 6.0),
                    mid=(11.0, -11.0), drop=3.0, bob=0.6, low=0.1, lean=28, arm=16, shield=6, elbow=20, blade=8, carry=20, arm_back=25, blade_down=20),
    },
}
FEET = (("f", 0.0), ("b", 0.5))  # the near foot strikes at phase 0, the far foot half a cycle later
GROUND = {"f": 1.0, "b": -1.0}   # the style key stands with its near sole 2 px above its far sole: a step puts both on one line


def smooth(u):
    return u * u * (3 - 2 * u)


def step(phi, g, mid, reach=0.0, kick=0.0):
    """Foot target (x, y, pitch: see doll.ankle_for) at step phase phi, 0 = the strike. reach = how far the foot
    swings out ahead of where it will land before it comes back to strike; kick = how far it folds up as it leaves."""
    S, st = g["stride"], g["stance"]
    if phi < st:  # down: the ground carries it back at a steady speed
        u = phi / st
        a, b = g["flat"]
        pitch = g["strike"] * (1 - u / a) if u < a else 0.0 if u < b else g["toe_off"] * smooth((u - b) / (1 - b))
        return mid + S * (1 - 2 * u), 0.0, pitch
    u = (phi - st) / (1 - st)  # in the air: fold up behind, swing through, reach
    y = -(g["lift"] * math.sin(math.pi * u) + kick * math.sin(math.pi * min(1.0, u / 0.6)) * (1 - u))
    return mid + S * (2 * smooth(u) - 1) + reach * math.sin(math.pi * u ** 3), y, g["toe_off"] + (g["strike"] - g["toe_off"]) * smooth(min(1.0, u / 0.7))


def make(items, stance, g):
    """The cycle as an anim: a key every g["every"] frames."""
    n = g["len"]
    guard_blade = doll.fk(stance)[1]["main"] + doll.rest_weapon_angle(items)
    guard_shield = doll.fk(stance)[1]["off"]
    keys, worst = [], 0.0
    for f in range(0, n, g["every"]):
        ph = f / n
        sw = math.cos(2 * math.pi * ph)  # +1: the near leg is forward
        lean = g["lean"]
        pose = dict(stance)
        pose.update({"pelvis": lean * 0.3, "torso": stance.get("torso", 0) + lean * 0.7 + 1.5 * math.cos(4 * math.pi * (ph - g["low"])),
                     "uarm_b": stance.get("uarm_b", 0) - lean * 0.5 + g.get("arm_back", 0) - g["arm"] * sw,          # the weapon arm goes forward with the near leg
                     "farm_b": stance.get("farm_b", 0) - g["elbow"] - 6 * max(0.0, sw),
                     "uarm_f": stance.get("uarm_f", 0) - lean * 0.6 - g["carry"] + g["shield"] * sw,       # the shield arm a little back with it
                     "farm_f": stance.get("farm_f", 0) - g["elbow"] * 0.8})
        pose["head"] = stance.get("head", 0) - (pose["pelvis"] + pose["torso"] - stance.get("torso", 0)) * 0.75  # eyes on the enemy
        targets = {side: step((ph + off) % 1.0, g, g["mid"][i], g.get("reach", (0, 0))[i], g["kick"][i]) for i, (side, off) in enumerate(FEET)}
        targets = {side: (x, y + GROUND[side], pitch) for side, (x, y, pitch) in targets.items()}
        root = (0.0, g["drop"] + g["bob"] * math.cos(4 * math.pi * (ph - g["low"])))
        pose, miss = doll.solve(items, pose, root, blade=guard_blade + lean * 0.4 + g.get("blade_down", 0) - g["blade"] * sw, shield=guard_shield + lean * 0.35 + 2 * sw,
                                foot_f=targets["f"], foot_b=targets["b"], near=keys[-1]["pose"] if keys else stance)
        worst = max([worst] + [m for k, m in miss.items() if targets[k[-1]][1] == GROUND[k[-1]]])  # a foot in the air may reach past its leg
        keys.append({"f": f, "ease": "linear", "root": [round(root[0], 1), round(root[1], 1)], "pose": pose})
    return {"len": n, "loop": True, "keys": keys}, worst


def contact(pose, root, side):
    """World point of the part of a foot that is on the ground: its toe when pitched heel up, its heel when toe up, else under the ankle."""
    foot = f"foot_{side}"
    pos, ang = doll.fk(pose, root)
    sole = doll.rig()["sole"][foot]
    cx, cy = sole["toe"] if ang[foot] > 0.5 else sole["heel"] if ang[foot] < -0.5 else (0.0, sole["toe"][1])
    t = math.radians(ang[foot])
    return pos[foot][0] + cx * math.cos(t) - cy * math.sin(t) - cx, pos[foot][1] + cx * math.sin(t) + cy * math.cos(t) - doll.fk({})[0][foot][1] - sole["toe"][1] - GROUND[side]


def slip(anim, g):
    """(px a planted foot slides at worst, px it leaves or enters the ground at worst), over every drawn frame."""
    n, v = anim["len"], 2 * g["stride"] / (g["stance"] * anim["len"])
    dx = dy = 0.0
    for i, (side, off) in enumerate(FEET):
        for f in range(n):
            phi = (f / n + off) % 1.0
            if phi < g["stance"]:
                pose, root, _ = doll.sample(anim, f)
                x, y = contact(pose, root, side)
                dx = max(dx, abs(x - (g["mid"][i] + g["stride"] - v * phi * n)))
                dy = max(dy, abs(y))
    return dx, dy


def game_speed(name):
    """Px a frame the game moves a fighter who plays this cycle (core/fighter.gd, view/main.gd), or None."""
    try:
        const = lambda path, n: float(re.search(rf"const {n} := ([\d.]+)", (doll.ROOT / path).read_text(encoding="utf-8")).group(1))
        return const("core/fighter.gd", f"{name.upper()}_SPEED") / const("core/fighter.gd", "SUB") * const("view/main.gd", "VIEW_SCALE")
    except (OSError, AttributeError):
        return None


def draw(items, name, anim, v, out, every, scale=4, size=(110, 110), origin=(55, 98)):
    """<name>.gif and <name>_strip.png with the ground ticks moving back at v px a frame."""
    gap = v * anim["len"] / max(1, round(v * anim["len"] / (16 if v < 4 else 32)))  # a whole number of ticks a cycle: the loop has no jump
    ticks = int(size[0] / gap) + 2
    shown = list(range(0, anim["len"], every))
    cols = min(len(shown), 5)
    sheet = Image.new("RGBA", (size[0] * scale * cols, size[1] * scale * -(-len(shown) // cols)), (176, 178, 196, 255))
    frames = []
    for t in range(anim["len"]):
        im = Image.new("RGBA", size, (176, 178, 196, 255))
        d = ImageDraw.Draw(im)
        d.line([(0, origin[1]), (size[0], origin[1])], fill=(90, 92, 110, 255))
        for i in range(ticks):
            x = round((i * gap - t * v) % (ticks * gap) - gap / 2)
            d.line([(x, origin[1]), (x, origin[1] + 3)], fill=(90, 92, 110, 255))
        im.alpha_composite(doll.frame(items, anim, t, size=size, origin=origin))
        big = im.resize((size[0] * scale, size[1] * scale), Image.NEAREST)
        frames.append(big.convert("RGB").quantize(64, dither=Image.Dither.NONE))
        if t in shown:
            ImageDraw.Draw(big).text((4, 4), str(t), fill="black")
            k = shown.index(t)
            sheet.alpha_composite(big, ((k % cols) * big.width, (k // cols) * big.height))
    sheet.convert("RGB").save(out / f"{name}_strip.png")
    frames[0].save(out / f"{name}.gif", save_all=True, append_images=frames[1:], duration=20, loop=0)  # 50 fps: 17 % slower than the game


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("warrior", choices=sorted(GAITS))
    ap.add_argument("--out", help="folder for <anim>.gif and <anim>_strip.png")
    ap.add_argument("--dry", action="store_true", help="do not write the animation file")
    ap.add_argument("--game", action="store_true", help="with --out: also <anim>_game_speed.gif, the ground at the game's speed")
    a = ap.parse_args()
    items = doll.loadout(a.warrior)
    path = doll.ART / "anims" / a.warrior / "stance.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    stance = data["anims"]["idle"]["keys"][0].get("pose", {})
    for name, g in GAITS[a.warrior].items():
        gv = game_speed(name)
        if "stance" not in g:
            if not gv:
                sys.exit(f"{name}: cannot read {name.upper()}_SPEED from core/fighter.gd (or VIEW_SCALE from view/main.gd): give the gait a stance")
            g = dict(g, stance=2 * g["stride"] / (gv * g["len"]))
        anim, miss = make(items, stance, g)
        data["anims"][name] = anim
        dx, dy = slip(anim, g)
        v = 2 * g["stride"] / (g["stance"] * g["len"])
        print(f"{name}: {len(anim['keys'])} keys, {v:.2f} px a frame over the ground, a foot down {g['stance']:.3f} of the cycle; "
              f"a planted foot slides {dx:.2f} px and leaves the ground by {dy:.2f} px at worst; legs out of reach by {miss} px")
        if gv:
            print(f"  the game moves him {gv:.2f} px a frame at full speed: the view plays {gv / v:.2f} animation frames a game frame there "
                  f"(his ground speed / {v:.2f})")
        if a.out:
            pathlib.Path(a.out).mkdir(parents=True, exist_ok=True)
            draw(items, name, anim, v, pathlib.Path(a.out), 2 if g["len"] <= 24 else 4)
            if a.game and gv:
                draw(items, f"{name}_game_speed", anim, gv, pathlib.Path(a.out), 1)
    if not a.dry:
        rows = ",\n".join("  %s: {%s, \"keys\": [\n%s\n  ]}" % (json.dumps(n), json.dumps({k: v for k, v in an.items() if k != "keys"})[1:-1],
                                                               ",\n".join("   " + json.dumps(k) for k in an["keys"])) for n, an in data["anims"].items())
        path.write_text('{\n "_note": %s,\n "anims": {\n%s\n }\n}\n' % (json.dumps(data.get("_note", ""), ensure_ascii=False), rows), encoding="utf-8")


if __name__ == "__main__":
    main()

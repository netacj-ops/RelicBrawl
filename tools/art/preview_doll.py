"""Preview a paper-doll loadout in rig poses, rotating parts about their pivots with nearest sampling as Godot does.

  python tools/art/preview_doll.py NAME ITEM... [--pose rest windup thrust] [--scale 4]   # -> art/previews/NAME.png
"""
import argparse, json, math, pathlib
from PIL import Image

ART = pathlib.Path(__file__).resolve().parents[2] / "art"
RIG = json.loads((ART / "rig.json").read_text(encoding="utf-8"))


def world(pose):
    """Joint position and angle of every bone and hand, parents first."""
    pos, ang = {}, {}
    nodes = dict(RIG["bones"])
    nodes.update({h: {"parent": d["bone"], "offset": d["offset"]} for h, d in RIG["hands"].items()})
    while len(pos) < len(nodes):
        for b, d in nodes.items():
            par = d["parent"]
            if b in pos or (par is not None and par not in pos):
                continue
            ox, oy = d["offset"]
            if par is None:
                pos[b], a0 = (ox, oy), 0.0
            else:
                t = math.radians(ang[par]); px, py = pos[par]
                pos[b], a0 = (px + ox * math.cos(t) - oy * math.sin(t), py + ox * math.sin(t) + oy * math.cos(t)), ang[par]
            ang[b] = a0 + pose.get(b, 0)
    return pos, ang


def compose(manifests, pose, size=(150, 130)):
    scene = Image.new("RGBA", size)
    gx, gy = size[0] // 2, size[1] - 6
    pos, ang = world(pose)
    z = lambda part: (RIG["bones"].get(part) or RIG["hands"][part])["z"]
    draws = sorted(((z(part) + i * 0.01, m, part, p) for i, m in enumerate(manifests) for part, p in m["parts"].items()),
                   key=lambda d: d[0])
    for _, m, part, p in draws:
        img = Image.open(ART / "parts" / m["item"] / p["png"])
        c = 2 * max(img.size) + 2
        pad = Image.new("RGBA", (2 * c, 2 * c))
        pad.paste(img, (c - p["pivot"][0], c - p["pivot"][1]))
        pad = pad.rotate(-ang[part], resample=Image.NEAREST, center=(c, c))  # Godot turns a Sprite2D about its origin
        wx, wy = pos[part]
        scene.alpha_composite(pad, (gx + round(wx) - c, gy + round(wy) - c))
    return scene


def preview(name, items, poses, scale):
    mans = [json.loads((ART / "parts" / i / f"{i}.json").read_text(encoding="utf-8")) for i in items]
    shots = [compose(mans, RIG["poses"][p]) for p in poses]
    w, h = shots[0].size
    big = Image.new("RGBA", (w * scale * len(shots) + w + 8, h * scale), (150, 150, 158, 255))
    big.paste((96, 96, 110, 255), (0, (h - 6) * scale, big.width, big.height))  # ground under the feet
    for k, s in enumerate(shots):
        big.alpha_composite(s.resize((w * scale, h * scale), Image.NEAREST), (k * w * scale, 0))
    big.alpha_composite(shots[0], (w * scale * len(shots) + 4, h * scale - h))  # 1x: game size at 960 x 540
    (ART / "previews").mkdir(exist_ok=True)
    out = ART / "previews" / f"{name}.png"
    big.save(out)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("name"); ap.add_argument("items", nargs="+")
    ap.add_argument("--pose", nargs="+", default=["rest", "windup", "thrust"])
    ap.add_argument("--scale", type=int, default=3)
    a = ap.parse_args()
    print(preview(a.name, a.items, a.pose, a.scale))

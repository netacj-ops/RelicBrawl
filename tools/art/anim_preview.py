"""Draw and check paper-doll animations (PLAN §2.2): a frame strip per animation, an optional GIF, the numbers a
reviewer needs (qa.json), and a side-by-side of a frame against a Higgsfield pose-reference panel.

  python tools/art/anim_preview.py ronin --out art/previews/anims/ronin            # a warrior's own library
  python tools/art/anim_preview.py shared --warrior knight --anims jump land --gif --out DIR   # only these, and only their problems
  python tools/art/anim_preview.py ronin --match fsmash:15=ronin_ground:11 jab1:5=ronin_ground:2 --out FILE.png

A library is a folder of art/anims/. A warrior's library is checked against its weapon class's timings
(art/anims/timings.json): every move there, same length, same active frames, same charge frame.
Strips: red bar = active frame, blue = the smash charge frame, yellow dot = a key. GIFs play at 50 fps (the
format's limit), so they look 17 % slower than the game.
"""
import argparse, json, pathlib, sys
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import doll

ART = doll.ART
SIZE, ORIGIN = (300, 220), (150, 180)
BG = (176, 176, 186, 255)


def timings():
    return json.loads((ART / "anims" / "timings.json").read_text(encoding="utf-8"))


def timing_problems(lib, anims):
    """What a warrior's library is missing or times differently from its weapon class."""
    t = timings()
    w = doll.warriors().get(lib)
    if not w:
        want = {"shared": "shared_anims", "grab": "grab_anims", "abilities": "ability_anims"}.get(lib)
        return [f"{a}: missing" for a in t.get(want, []) if a not in anims] if want else []
    out = [f"{a}: missing" for a in t["warrior_anims"] if a not in anims]
    for move, want in t["classes"][w["class"]].items():
        a = anims.get(move)
        if not a:
            continue
        for k in ("len", "active", "charge"):
            if k in want and a.get(k) != want[k]:
                out.append(f"{move}: {k} is {a.get(k)}, the {w['class']} class says {want[k]}")
        if (move in t["air"]) != bool(a.get("air")):
            out.append(f"{move}: 'air' should be {move in t['air']}")
    return out


def bbox_of(items, anim):
    """The box every frame of the anim fits in, so strip cells are no bigger than needed."""
    box = None
    for t in range(anim["len"]):
        b = doll.frame(items, anim, t, size=SIZE, origin=ORIGIN).getbbox()
        if b:
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    box = box or (100, 60, 200, 190)
    return (max(box[0] - 4, 0), max(box[1] - 4, 0), min(box[2] + 4, SIZE[0]), min(max(box[3], ORIGIN[1]) + 6, SIZE[1]))


def cell(items, anim, t, box, scale):
    bg = Image.new("RGBA", SIZE, BG)
    ImageDraw.Draw(bg).line([(0, ORIGIN[1]), (SIZE[0], ORIGIN[1])], fill=(110, 110, 122, 255))
    bg.alpha_composite(doll.frame(items, anim, t, size=SIZE, origin=ORIGIN))
    c = bg.crop(box)
    return c.resize((c.width * scale, c.height * scale), Image.NEAREST)


def strip(items, name, anim, scale=2, cols=6, every=1):
    box = bbox_of(items, anim)
    frames = list(range(0, anim["len"], every))
    cw, ch = (box[2] - box[0]) * scale, (box[3] - box[1]) * scale + 14
    cols = max(1, min(cols, 1900 // cw))
    rows = -(-len(frames) // cols)
    img = Image.new("RGBA", (cols * cw, rows * ch + 14), (60, 60, 68, 255))
    d = ImageDraw.Draw(img)
    active = {t for a, b in anim.get("active", []) for t in range(a, b + 1)}
    keys = {k["f"] for k in anim["keys"]}
    d.text((3, 1), f"{name}  len {anim['len']}  active {anim.get('active', [])}" + (f"  charge {anim['charge']}" if "charge" in anim else "") +
           ("  loop" if anim.get("loop") else "") + ("  two_hand" if anim.get("two_hand") else ""), fill=(255, 255, 255))
    for i, t in enumerate(frames):
        x, y = (i % cols) * cw, (i // cols) * ch + 14
        img.alpha_composite(cell(items, anim, t, box, scale), (x, y + 14))
        bar = (220, 50, 50) if t in active else (70, 120, 230) if t == anim.get("charge") else (90, 90, 100)
        d.rectangle([x, y, x + cw - 2, y + 12], fill=bar)
        d.text((x + 3, y + 1), str(t), fill=(255, 255, 255))
        if t in keys:
            d.ellipse([x + cw - 14, y + 2, x + cw - 6, y + 10], fill=(250, 220, 60))
    return img


def gif(items, anim, path, scale=3):
    box = bbox_of(items, anim)
    frames = [cell(items, anim, t, box, scale).convert("P", palette=Image.ADAPTIVE, colors=64) for t in range(anim["len"])]
    hold = [] if anim.get("loop") else [frames[-1]] * 20  # a pause before a one-shot restarts
    frames[0].save(path, save_all=True, append_images=frames[1:] + hold, duration=20, loop=0)


def panel(sheet, n):
    """Panel n (from 1, left to right, top to bottom) of a pose-reference sheet."""
    img = Image.open(ART / "reference" / "poses" / f"{sheet}.png").convert("RGBA")
    cols, rows = (4, 3) if sheet.rsplit("_", 1)[1] in ("ground", "air") else (4, 4)
    cw, ch = img.width / cols, img.height / rows
    c, r = (n - 1) % cols, (n - 1) // cols
    assert 1 <= n <= cols * rows, f"{sheet} has {cols * rows} panels"
    return img.crop((round(c * cw), round(r * ch), round((c + 1) * cw), round((r + 1) * ch)))


def match(items, anims, pairs, path, height=330):
    """pairs: ['anim:frame=sheet:panel', ...] -> each doll frame beside its reference panel."""
    tiles = []
    for pair in pairs:
        left, right = pair.split("=")
        name, t = left.rsplit(":", 1)
        sheet, n = right.rsplit(":", 1)
        anim = anims[name]
        c = cell(items, anim, float(t), (40, 20, 260, 190), 1)
        c = c.resize((c.width * height // c.height, height), Image.NEAREST)
        p = panel(sheet, int(n))
        p = p.resize((p.width * height // p.height, height), Image.LANCZOS)
        tile = Image.new("RGBA", (c.width + p.width, height + 14), (60, 60, 68, 255))
        tile.alpha_composite(c, (0, 14)); tile.alpha_composite(p, (c.width, 14))
        ImageDraw.Draw(tile).text((3, 1), f"{name} frame {t}   |   {sheet} panel {n}", fill=(255, 255, 255))
        tiles.append(tile)
    cols = 2 if len(tiles) > 1 else 1
    w, h = max(t.width for t in tiles), tiles[0].height
    out = Image.new("RGBA", (cols * w, -(-len(tiles) // cols) * h), (60, 60, 68, 255))
    for i, t in enumerate(tiles):
        out.alpha_composite(t, ((i % cols) * w, (i // cols) * h))
    out.save(path)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("lib")
    ap.add_argument("--warrior", help="whose doll to draw (default: the library's own warrior, else gladiator)")
    ap.add_argument("--kind", default="full", choices=["full", "bare"])
    ap.add_argument("--anims", nargs="*")
    ap.add_argument("--out", required=True)
    ap.add_argument("--gif", action="store_true")
    ap.add_argument("--every", type=int, default=1, help="draw every Nth frame in the strips")
    ap.add_argument("--scale", type=int, default=2)
    ap.add_argument("--match", nargs="*")
    a = ap.parse_args()
    anims = doll.library(a.lib)
    who = a.warrior or (a.lib if a.lib in doll.warriors() else "gladiator")
    items = doll.loadout(who, a.kind)
    if a.match:
        match(items, anims, a.match, a.out)
        return 0
    out = pathlib.Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    qa, bad = {}, [b for b in timing_problems(a.lib, anims) if not a.anims or b.split(":")[0] in a.anims]  # --anims checks only those
    stance = doll.sample(anims["idle"], 0)[0] if "idle" in anims else {}  # a warrior's own ready stance; rest for shared libraries
    attacks = set(timings()["classes"]["katana"])
    for name in a.anims or anims:
        anim = anims[name]
        qa[name] = q = doll.check(anim, items)
        if not anim.get("loop"):  # one-shots start from the stance and come back to it (the game crossfades 3 frames)
            off = lambda t: round(max([abs((doll.sample(anim, t)[0].get(j, 0.0) - stance.get(j, 0.0) + 180) % 360 - 180) for j in doll.JOINTS]), 1)
            q["off_stance"] = {"start": off(0), "end": off(anim["len"] - 1)}
            if name in attacks and max(q["off_stance"].values()) > 30:
                q["problems"].append(f"starts {q['off_stance']['start']} and ends {q['off_stance']['end']} degrees off the idle stance (30 at most)")
        if name in attacks and q.get("tip_speed", {}).get("active_peak") is not None and q["tip_speed"]["active_peak"] < 5:
            q["problems"].append(f"weak strike: the weapon tip moves at most {q['tip_speed']['active_peak']} px a frame while active (5 at least)")
        bad += [f"{name}: {p}" for p in q["problems"]]
        strip(items, name, anim, a.scale, every=a.every).save(out / f"{name}.png")
        if a.gif:
            gif(items, anim, out / f"{name}.gif")
    (out / "qa.json").write_text(json.dumps({"library": a.lib, "warrior": who, "problems": bad, "anims": qa}, indent=1), encoding="utf-8")
    print(f"{a.lib} on {who}: {len(qa)} animations drawn to {out}, {len(bad)} problems")
    for b in bad:
        print("  " + b)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

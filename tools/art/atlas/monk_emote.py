"""The Shaolin's emote (his taunt: a handstand on his staff) his second idle (he twirls it) and his helpless fall on sheets of their own, beside what monk_pack.py packs:

  python -B tools/art/atlas/monk_emote.py     after every pack.py and stripes.py bake for him: both know nothing of it; then cloth.py

His cuts here are 768 x 1024 with the ground at 936, taller than the canvas of all his others (redesigns/shaolin/emote,
ORDER.md there; the twirl: STAFF_TWIRL.md; the fall: emote/cuthelpless.py, on the twirl's sheet). Writes art/frames/monk/emote.png and twirl.png, "taunt", "idle2" and "helpless" in monk.json, their stripes under those in stripes.png and
stripes.json, and its bodies in art/fx/monk/aura.json (monk_aura.py). A second run replaces the first.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack  # noqa: E402
import repack  # noqa: E402

DRAWN = Path("D:/RelicBrawl-work/redesigns/shaolin")
OUT = pack.ROOT / "art/frames/monk"
GROUND = (384, 936)
ORDER = [("round", 6), ("plant", 7), ("crouch", 9), ("spring", 4), ("swing1", 5), ("swing2", 5), ("up", 6), ("split", 12), ("knee", 10), ("tip", 6),
    ("scare", 11), ("back", 7), ("still", 24), ("crane", 8), ("perch", 10), ("drop", 5), ("sweep", 3), ("land", 13)]  # drawing, ticks
REST = ("taunt_09", 5)  # then his idle
ROUND = [(f"twirl_{i:02d}", 3) for i in range(5, 11)]  # half a turn of the staff
TWIRL = [("twirl_01", 6), ("twirl_02", 5), ("twirl_03", 4), ("twirl_04", 4), *ROUND, *ROUND, ("twirl_11", 4), ("twirl_12", 4), ("twirl_13", 5), ("twirl_14", 8)]
HELPLESS = [("helpless_01", 8), ("helpless_02", 7), ("helpless_03", 8), ("helpless_02", 7)]

order = [(n, t) for n, t in ORDER if (DRAWN / f"emote/cut/{n}.png").exists()]
recipe = json.loads((pack.ROOT / "tools/art/atlas/monk.json").read_text(encoding="utf-8"))
raw = (OUT / "monk.json").read_bytes()
man = json.loads(raw)
zoom = man["zoom"]



def sheet_of(file: str, names: list[str]) -> dict[str, list[int]]:
    """Packs these drawings into one sheet of his; the "rects" entry of each."""
    arts = []
    for n in names:
        a, g = pack.shrink(Image.open(DRAWN / f"emote/cut/{n}.png"), recipe["detail"], GROUND)
        ys, xs = np.nonzero(a[..., 3])
        left, top, right, bottom = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        if abs(bottom - g[1]) * zoom < 6:  # room for the foot shadow, as in pack.py
            sx, sy = round(pack.SHADOW[0] / zoom), round(pack.SHADOW[1] / zoom)
            left, right, bottom = min(left, g[0] - sx), max(right, g[0] + sx), min(max(bottom, g[1] + sy), a.shape[0])
        arts.append((a[top:bottom, left:right], int(left - g[0]), int(top - g[1])))
    spots, sizes = pack.place([(b.shape[1], b.shape[0]) for b, _, _ in arts])
    assert len(sizes) == 1
    page = np.zeros((sizes[0][1], sizes[0][0], 4), np.uint8)
    for (box, _, _), (_, x, y) in zip(arts, spots):
        page[y:y + box.shape[0], x:x + box.shape[1]] = box
    Image.fromarray(page).save(OUT / file, optimize=True)
    if file not in man["sheets"]:
        man["sheets"].append(file)
    return {n: [man["sheets"].index(file), x, y, b.shape[1], b.shape[0], left, top] for n, (b, left, top), (_, x, y) in zip(names, arts, spots)}


def anim(cuts: list[str], rects: list[list[int]], ticks: list[int], loop: bool) -> dict:
    return {"frames": len(ticks), "at": [float(sum(ticks[:i])) for i in range(len(ticks))], "len": sum(ticks), "loop": loop, "cuts": cuts, "rects": rects}


last = next(r for e in man["anims"].values() for c, r in zip(e["cuts"], e["rects"]) if c == REST[0])
at = sheet_of("emote.png", [n for n, _ in order])
man["anims"]["taunt"] = anim([f"emote_{n}" for n, _ in order] + [REST[0]], [at[n] for n, _ in order] + [last], [t for _, t in order] + [REST[1]], False)
man["anims"]["taunt"]["tall"] = True  # his name goes up with him (view/main.gd _raised())
at = sheet_of("twirl.png", sorted({n for n, _ in TWIRL + HELPLESS}))
man["anims"]["idle2"] = anim([f"emote_{n}" for n, _ in TWIRL], [at[n] for n, _ in TWIRL], [t for _, t in TWIRL], True)
man["anims"]["helpless"] = anim([f"emote_{n}" for n, _ in HELPLESS], [at[n] for n, _ in HELPLESS], [t for _, t in HELPLESS], True)
repack.write(OUT / "monk.json", man, b"\r\n" in raw)
drawn = [n for n, _ in order] + sorted({n for n, _ in TWIRL + HELPLESS})

# the stripes: stripes.py works on squares, so these cuts go on one of 1024 with the ground point at 512,936
sys.path[:0] = [str(DRAWN / "chi")]
import stripes as st  # noqa: E402
st.N, st.GX, st.GY = 512, 256, GROUND[1] // 2
for line in (DRAWN / "emote/marks.txt").read_text(encoding="utf-8").splitlines():
    w = line.split()
    if w and w[1] == "out":  # the staff before his arm: no stripe on it
        v = [float(x) / 2 for x in w[2:]]
        st.OUT.setdefault("emote_" + w[0], []).append([(x + 64, y) for x, y in zip(v[::2], v[1::2])])
    elif w and w[0] != "#":
        v = [float(x) / 2 for x in w[2:]]
        st.M["emote_" + w[0]] = ((v[0] + 64, v[1]), (v[2] + 64, v[3]), (v[4] + 64, v[5]), v[6])
with tempfile.TemporaryDirectory() as tmp:
    for n in drawn:
        q = Image.new("RGBA", (1024, 1024))
        q.paste(Image.open(DRAWN / f"emote/cut/{n}.png"), (128, 0))
        q.save(f"{tmp}/emote_{n}.png")
    st.bake(str(pack.ROOT / "tools/art/atlas/monk.json"), tmp + "/out", tmp)
    new = Image.open(tmp + "/out/stripes.png").convert("RGBA")
    mine = json.loads(Path(tmp + "/out/stripes.json").read_text(encoding="utf-8"))
sheet = Image.open(OUT / "stripes.png").convert("RGBA")
his = {k: v for k, v in json.loads((OUT / "stripes.json").read_text(encoding="utf-8")).items() if not k.startswith("emote_")}
end = max(r[1] + r[3] for v in his.values() for r in v if r) + 3
both = Image.new("RGBA", (sheet.width, end + new.height))
both.paste(sheet.crop((0, 0, sheet.width, end)), (0, 0))
both.paste(new, (0, end))
both.save(OUT / "stripes.png", optimize=True)
his.update({k: [[r[0], r[1] + end, *r[2:]] if r else 0 for r in v] for k, v in mine.items()})
(OUT / "stripes.json").write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(v)}" for k, v in his.items()) + "\n}\n", encoding="utf-8", newline="\n")
subprocess.run([sys.executable, "-B", str(pack.ROOT / "tools/art/fx/monk_aura.py")], check=True)
print(f"MONK EMOTE OK: {len(drawn)} drawings; taunt {man['anims']['taunt']['len']} ticks (\"taunt\" in content/moves/staff.json), idle2 {man['anims']['idle2']['len']}")

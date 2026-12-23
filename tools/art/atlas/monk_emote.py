"""The Shaolin's emote (his taunt: a handstand on his staff) on a sheet of its own, beside what monk_pack.py packs:

  python -B tools/art/atlas/monk_emote.py     after every pack.py and stripes.py bake for him: both know nothing of it

His cuts here are 768 x 1024 with the ground at 936, taller than the canvas of all his others (redesigns/shaolin/emote,
ORDER.md there). Writes art/frames/monk/emote.png, "taunt" in monk.json, its stripes under those in stripes.png and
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

order = [(n, t) for n, t in ORDER if (DRAWN / f"emote/cut/{n}.png").exists()]
recipe = json.loads((pack.ROOT / "tools/art/atlas/monk.json").read_text(encoding="utf-8"))
raw = (OUT / "monk.json").read_bytes()
man = json.loads(raw)
zoom = man["zoom"]

arts = []
for n, _ in order:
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
Image.fromarray(page).save(OUT / "emote.png", optimize=True)

man["sheets"] = [s for s in man["sheets"] if s != "emote.png"] + ["emote.png"]
last = next(r for e in man["anims"].values() for c, r in zip(e["cuts"], e["rects"]) if c == REST[0])
ticks = [t for _, t in order] + [REST[1]]
man["anims"]["taunt"] = {"frames": len(ticks), "at": [float(sum(ticks[:i])) for i in range(len(ticks))], "len": sum(ticks), "loop": False, "tall": True,  # his name goes up with him (view/main.gd _raised())
    "cuts": [f"emote_{n}" for n, _ in order] + [REST[0]],
    "rects": [[len(man["sheets"]) - 1, x, y, b.shape[1], b.shape[0], left, top] for (b, left, top), (_, x, y) in zip(arts, spots)] + [last]}
repack.write(OUT / "monk.json", man, b"\r\n" in raw)

# the stripes: stripes.py works on squares, so these cuts go on one of 1024 with the ground point at 512,936
sys.path[:0] = [str(DRAWN / "chi")]
import stripes as st  # noqa: E402
st.N, st.GX, st.GY = 512, 256, GROUND[1] // 2
for line in (DRAWN / "emote/marks.txt").read_text(encoding="utf-8").splitlines():
    w = line.split()
    if w and w[0] != "#":
        v = [float(x) / 2 for x in w[2:]]
        st.M["emote_" + w[0]] = ((v[0] + 64, v[1]), (v[2] + 64, v[3]), (v[4] + 64, v[5]), v[6])
with tempfile.TemporaryDirectory() as tmp:
    for n, _ in order:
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
print(f"MONK EMOTE OK: {len(order)} drawings, {sum(ticks)} ticks (\"taunt\" in content/moves/staff.json), sheet {page.shape[1]} x {page.shape[0]}")

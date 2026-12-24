"""The Shaolin's five stripes and his aura's place in his two drawings in the hole: python -B tools/art/fx/buried/monk_stripes.py
after every "stuck.py ... monk", and after monk_emote.py, which lets them be. As monk_emote.py does it for the emote's drawings."""
import json, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "art/frames/monk"
sys.path[:0] = ["D:/RelicBrawl-work/redesigns/shaolin/chi"]
import stripes as st  # noqa: E402

# his bare arm in each drawing, sheet px from the drawing's corner: the shoulder, its middle, the bandage's edge, half its width
ARM = [((46, 43), (43, 64), (45, 85), 8.0), ((48, 46), (49, 70), (50, 92), 7.0)]
st.N, st.GX, st.GY = 512, 256, 480
at = OUT / "monk.json"
text = at.read_bytes().decode("utf-8")
man = json.loads(text)
names = ["stuck_1", "stuck_2"]
with tempfile.TemporaryDirectory() as tmp:
    for name, r, (a, b, c, half) in zip(names, man["anims"]["stuck"]["rects"], ARM):
        left, top = st.GX + r[5], st.GY + r[6]
        q = Image.new("RGBA", (1024, 1024))
        p = Image.open(OUT / man["sheets"][r[0]]).crop((r[1], r[2], r[1] + r[3], r[2] + r[4]))
        q.paste(p.resize((r[3] * 2, r[4] * 2), Image.NEAREST), (left * 2, top * 2))
        q.save(f"{tmp}/{name}.png")
        st.M[name] = (*[(left + x, top + y) for x, y in (a, b, c)], half)
    st.bake(str(ROOT / "tools/art/atlas/monk.json"), tmp + "/out", tmp)
    new = Image.open(tmp + "/out/stripes.png").convert("RGBA")
    mine = json.loads(Path(tmp + "/out/stripes.json").read_text(encoding="utf-8"))
sheet = Image.open(OUT / "stripes.png").convert("RGBA")
his = {k: v for k, v in json.loads((OUT / "stripes.json").read_text(encoding="utf-8")).items() if k not in names}
end = max(r[1] + r[3] for v in his.values() for r in v if r) + 3
both = Image.new("RGBA", (max(sheet.width, new.width), end + new.height))
both.paste(sheet.crop((0, 0, sheet.width, end)), (0, 0))
both.paste(new, (0, end))
both.save(OUT / "stripes.png", optimize=True)
his.update({k: [[r[0], r[1] + end, *r[2:]] if r else 0 for r in v] for k, v in mine.items()})
(OUT / "stripes.json").write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(v)}" for k, v in his.items()) + "\n}\n", encoding="utf-8", newline="\n")
subprocess.run([sys.executable, "-B", str(ROOT / "tools/art/fx/monk_aura.py")], check=True)
print("MONK STUCK OK", mine)

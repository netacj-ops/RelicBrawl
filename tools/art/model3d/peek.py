"""peek.py: some cells of refined strips, 3x, with the ground line, to look at. python -B peek.py out.png move:cell,cell ..."""
import pathlib, sys
from PIL import Image, ImageDraw
D = pathlib.Path(__file__).resolve().parents[3] / "art/previews/model3d/refine"
rows = []
for arg in sys.argv[2:]:
    m, cells = arg.split(":")
    st = Image.open(D / f"{m}_A.png").convert("RGBA")
    n = st.width // 192
    idx = [int(c) for c in cells.split(",")] if cells else list(range(0, n, max(1, n // 6)))[:6] + [n - 1]
    row = Image.new("RGBA", (192 * len(idx), 110), (150, 150, 160, 255))
    ImageDraw.Draw(row).line((0, 94, row.width, 94), fill=(90, 90, 100, 255))
    for k, i in enumerate(idx):
        row.alpha_composite(st.crop((192 * i, 50, 192 * i + 192, 160)), (192 * k, 0))
    rows.append(row)
out = Image.new("RGB", (max(r.width for r in rows), 110 * len(rows)), (150, 150, 160))
for k, r in enumerate(rows):
    out.paste(r.convert("RGB"), (0, 110 * k))
out.resize((out.width * 3 // 2, out.height * 3 // 2), Image.NEAREST).save(sys.argv[1])

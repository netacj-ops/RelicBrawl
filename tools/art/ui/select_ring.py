"""The fighter select's camp and the men round its fire -> art/ui/select/camp.png, sit_<fighter>_<l|r>[_pick].png, sit.json (view/select_scene.gd, view/seated.gd).
python -B tools/art/ui/select_ring.py <folder>    the folder: camp.png, the empty camp, and man_<fighter>_<l|r>[_pick].png, the same picture with one man drawn into it.
What differs from the empty camp is the man, with the piece of log he sits on; his shadow on the ground is left out, the game lays its own.
Each is brought down once, here, to the three sizes the ring shows him in, side by side, his place in the ring at the middle of
the foot of each cell: nothing is scaled in the game. Cloth marks for his other colours: alpha 254, and 253 for the second one (tools/art/atlas/cloth.py)."""
import json, pathlib, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "atlas"))
from cloth import GOLD, MARK, at_least, hsv, within

OUT = pathlib.Path(__file__).resolve().parents[3] / "art/ui/select"
CUT = (48, 48, 1328, 768)  # the screen on the painting
SIZES = (.57, .475, .42)   # up to four men, five and six, seven and eight: view/seated.gd
UNDER = 12                 # rows of a cell below his place: a boot or a blade nearer to us
ALL = [[(0, 0), (1376, 0), (1376, 768), (0, 768)]]
DARKEST = (-181, 181, -1, 1.01, .10, 1.01)
# man: box he is in, his place (the middle of his seat, the sole nearest to us), how much larger than drawn, his mouth, his cloth: [mark, hue, fullness, brightness from, to; outlines; what lies over them]
MEN = {
    "knight_l": [(270, 296, 570, 662), (405, 646), 1.0, (420, 372), [(MARK, (-181, 181, -1, 1.01, .16, 1.01), [
        [(374, 398), (392, 402), (412, 408), (424, 400), (424, 420), (416, 440), (398, 438), (382, 424), (374, 410)],
        [(312, 372), (326, 388), (328, 420), (350, 452), (366, 478), (420, 480), (450, 474), (436, 488), (408, 492), (376, 502), (344, 524), (330, 546), (300, 538), (294, 510), (300, 470), (300, 420)]], [])]],
    "monk_l": [(360, 262, 606, 606), (490, 586), .91, (490, 340), [(MARK, (8, 48, .45, 1.01, .22, 1.01), ALL, [
        [(395, 279), (478, 279), (496, 350), (478, 400), (450, 420), (438, 440), (480, 470), (482, 478), (440, 470), (395, 440)], [(536, 430), (575, 430), (575, 466), (536, 466)],
        [(440, 470), (478, 474), (482, 545), (478, 595), (430, 595)], [(534, 470), (606, 470), (606, 595), (520, 595)], [(360, 262), (404, 262), (404, 606), (360, 606)], [(478, 279), (530, 279), (530, 352), (478, 352)]])]],
    "huscarl_r": [(780, 312, 1206, 690), (985, 672), .95, (950, 398), [(MARK, (62, 170, .14, 1.01, .05, 1.01), [
        [(1000, 360), (1030, 360), (1080, 420), (1130, 520), (1120, 600), (1090, 660), (1010, 640), (1010, 560), (1070, 500), (1040, 430), (950, 416), (940, 400)]], [])]],
    "medjay_r": [(750, 262, 1040, 606), (890, 590), .96, (868, 330), [
        (MARK, (-181, 181, -1, .46, .13, .72), [[(846, 352), (912, 352), (912, 418), (846, 418)]], []),
        (GOLD, (-20, 22, .5, 1.01, .2, 1.01), [[(850, 414), (914, 414), (914, 492), (850, 492)]], [])]],
}


def load(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(float)


def inside(outlines):
    im = Image.new("1", (1376, 768))
    for o in outlines: ImageDraw.Draw(im).polygon(o, fill=1)
    return np.array(im)


def man(a, camp, box):  # what differs from the empty camp, without ground that is only darker or lighter
    x0, y0, x1, y1 = box; m = np.zeros(a.shape[:2], bool); m[y0:y1, x0:x1] = (np.abs(a - camp).max(-1) > 14)[y0:y1, x0:x1]
    soft = lambda q: nd.uniform_filter(q, (9, 9)); s = soft((a * camp).sum(-1)) / np.maximum(soft((camp * camp).sum(-1)), 1)
    rest = np.sqrt(soft(((a - s[..., None] * camp) ** 2).sum(-1))) / np.maximum(np.sqrt(soft((a * a).sum(-1))), 1)
    m &= ~((rest < .15) & (s < 1.05) & (np.mgrid[:768, :1376][0] > 480))
    m = nd.binary_opening(nd.binary_closing(m, iterations=3), iterations=2); l, c = nd.label(m); size = nd.sum(m, l, range(1, c + 1))
    m = np.isin(l, 1 + np.where(size > max(size) * .03)[0]); hole, n = nd.label(~m)
    return m | np.isin(hole, 1 + np.where(nd.sum(~m, hole, range(1, n + 1)) < 900)[0])


def pack(folder):
    camp = load(folder / "camp.png"); small = Image.open(folder / "camp.png").convert("RGB").crop(CUT).resize((960, 540), Image.LANCZOS)
    small.save(OUT / "camp.png", optimize=True); mouths = {}
    for name, (box, (fx, fy), more, mouth, cloth) in MEN.items():
        a = load(folder / f"man_{name}.png"); m = man(a, camp, box); ys, xs = np.where(m); ks = [k * more for k in SIZES]
        half = int(np.ceil(max(fx - xs.min(), xs.max() - fx) * ks[0])) + 4; high = int(np.ceil((fy - ys.min()) * ks[0])) + 4
        h, s, v = hsv(a / 255.); marks = np.full(m.shape, 255)
        for mark, rule, where, over in cloth: marks[m & within(h, s, v, rule) & inside(where) & ~inside(over)] = mark
        marks_of = {t: (marks == t).astype("float32") for t in (MARK, GOLD)}; cells = []
        for k in ks:
            w, t = 2 * half, high + UNDER; at = (fx - half / k, fy - high / k, fx + half / k, fy + UNDER / k)
            down = lambda q: np.asarray(Image.fromarray(q.astype("float32")).resize((w, t), Image.BOX, box=(at[0] + PAD, at[1] + PAD, at[2] + PAD, at[3] + PAD)))
            wide = lambda q: np.pad(q, PAD); alpha = down(wide(m.astype(float)))
            rgb = np.dstack([down(wide(a[..., i] * m)) for i in range(3)]) / np.maximum(alpha, .01)[..., None]
            c = np.dstack([rgb, np.where(alpha > .5, 255, 0)]); c[alpha <= .5] = 0
            for t2, q in marks_of.items(): c[at_least((down(wide(q)) > .5) & (alpha > .5), 5), 3] = t2
            cells.append(c)
        Image.fromarray(np.clip(np.concatenate(cells, 1), 0, 255).astype("uint8")).save(OUT / f"sit_{name}.png", optimize=True)
        mouths[name] = [round((mouth[0] - fx) * ks[0]), round((mouth[1] - fy) * ks[0])]; print(name, 2 * half, high, [int((c[..., 3] == MARK).sum()) for c in cells], [int((c[..., 3] == GOLD).sum()) for c in cells])
    (OUT / "sit.json").write_text(json.dumps(mouths, separators=(",", ":")) + "\n", newline="\n")


PAD = 400  # a cell may reach over the painting's edge
if __name__ == "__main__":
    pack(pathlib.Path(sys.argv[1]))

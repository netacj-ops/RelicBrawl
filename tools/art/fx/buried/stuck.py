"""A fighter's own drawings in the hole: python -B tools/art/fx/buried/stuck.py <folder of the raw pictures> [fighter...]
raw picture on flat blue, two poses side by side (braced, pushing) -> art/frames/<fighter>/stuck.png and his strip "stuck", placed as if
the whole man stood there, so that main.gd lowers it by his "sink" in huscarl/carry.json like any other drawing of his."""
import json, re, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from cut import keyed, small

ROOT = Path(__file__).resolve().parents[4]
# size: raw px -> px of his sheets; floor: the raw row that lies `low` art px before the floor's line; middle: raw x of his hole in each pose
# waist: boxes [x from, x to, y, down to] in the raw picture where his body ends at y, raggedly: the front slabs show there, before him and
# under his hands and his weapon (the front edge is drawn before he is, view/buried.gd)
JOBS = {
    "knight": dict(raw="F1_knight_stuck", size=0.216, floor=655, low=7, middle=(300, 1000),
        waist=[(60, 134, 575, 646), (263, 480, 592, 648), (760, 830, 575, 646), (962, 1150, 592, 648)]),
    "monk": dict(raw="F6_monk_stuck", size=0.204, floor=655, low=7, middle=(300, 985),
        waist=[(110, 266, 575, 642), (338, 382, 585, 622), (790, 930, 575, 642), (990, 1028, 585, 622), (1028, 1054, 585, 642)]),
    "huscarl": dict(raw="F2_huscarl_stuck_try1", size=0.202, floor=520, low=5, middle=(330, 1022), lift=2, cut=(468, 481),
        level=dict(top=481, hands=(182, 876), slope=0.152, axis=512, low=0.5),
        waist=[(196, 440, 440, 482), (890, 1138, 440, 482)]),
    "chief": dict(raw="F3_chief_stuck", loose=3, size=0.224, floor=592, low=5, middle=(335, 1035),
        axes=dict(top=594, box=(350, 594, 664, 734), shaft=643, low=0.65, places=((8, 612, True), (372, 590, False))),
        waist=[(188, 456, 530, 562), (884, 1156, 530, 562)]),
    "shinobi": dict(raw="F7_shinobi_stuck", size=0.21, floor=596, low=4, middle=(345, 1040), every_other=(582, 642), loose=3,
        waist=[(222, 468, 486, 526), (906, 1166, 486, 526)]),
    "medjay": dict(raw="F8_medjay_stuck", size=0.2, floor=650, low=5, middle=(385, 1067), lift=1, loose=3, stand="medjay_stand",
        khopesh=dict(line=638, box=(84, 639, 604, 750), fist=((133, 638, 207, 703), (207, 638, 218, 651)), grip=(114, 131), axis=665, low=0.55, by=682),
        waist=[(207, 246, 600, 625), (218, 246, 600, 640), (246, 520, 596, 640), (886, 930, 600, 640), (930, 1170, 596, 640)]),
    "jaguar": dict(raw="F9_jaguar_stuck", size=0.212, floor=729, low=5, middle=(345, 1032), lift=1, loose=3, stand="jaguar_stand",
        waist=[(30, 62, 690, 722), (196, 500, 668, 722), (728, 758, 690, 722), (884, 1190, 668, 722)]),
    "celtic_champion": dict(raw="F10_highlander_stuck", size=0.292, floor=572, low=5, middle=(345, 1000), lift=1,
        waist=[(70, 305, 540, 580), (408, 450, 540, 580), (858, 1092, 540, 580)]),
}

INK = (12, 9, 16, 255)


def tidied(a, job):
    """Without the black line drawn along the cut, and the long axe, which slants out of his hand, level and lying flat on the floor."""
    y0, y1 = job["cut"]
    line = a[y0:y1, :, :3].max(-1) < 40
    for x in range(a.shape[1]):  # the line stands alone where nothing is above it
        if line[:, x].any() and not a[y0 - 8:y0 - 2, x, 3].any():
            a[y0:y1, x][line[:, x]] = 0
    lv, half = job["level"], a.shape[1] // 2
    under = a[lv["top"]:].copy()
    a[lv["top"]:] = 0
    axis = lv["axis"] - lv["top"]
    for x in range(a.shape[1]):
        up = max(0, round((x - lv["hands"][x // half]) * lv["slope"]))
        for y in range(under.shape[0]):
            from_y = y if y <= axis else axis + round((y - axis) / lv["low"])
            if from_y + up < under.shape[0] and under[from_y + up, x, 3]:
                a[lv["top"] + y, x] = under[from_y + up, x]
    return a


def laid(a, job):
    """The Warchief's two axes are one good one of the picture, as it is and mirrored, lying flat under his hands."""
    ax, half = job["axes"], a.shape[1] // 2
    x0, y0, x1, y1 = ax["box"]
    axe = a[y0:y1, x0:x1].copy()
    a[ax["top"]:] = 0
    mid = ax["shaft"] - y0
    rows = [mid + round(d / ax["low"]) for d in range(-int(mid * ax["low"]), int((y1 - ax["shaft"]) * ax["low"])) if abs(d) > 14]
    rows = [r for r in rows if r < mid - 14] + list(range(mid - 14, mid + 15)) + [r for r in rows if r > mid + 14]  # the shaft as thick as it is
    axe, up = axe[rows], rows.index(mid)
    for k in range(2):
        for x, y, mirrored in ax["places"]:
            to = a[y - up:y - up + axe.shape[0], half * k + x:half * k + x + axe.shape[1]]
            under = (axe[:, ::-1] if mirrored else axe)[:to.shape[0]]
            free = (to[..., 3] == 0) & (under[..., 3] > 0)
            to[free] = under[free]
    return a


def dropped(a, job):
    """Without the black line along the cut; the Medjay's khopesh, cut out of his fist, lies flat on the floor before him in both poses."""
    kh = job["khopesh"]
    x0, y0, x1, y1 = kh["box"]
    fists = [((x, y, r, b), a[y:b, x:r].copy()) for x, y, r, b in kh["fist"]]
    for x, y, r, b in kh["fist"]:
        a[y:b, x:r] = 0
    sword = a[y0:y1, x0:x1].copy()
    a[kh["line"]:] = 0
    guard = kh["fist"][1][2] - x0
    sword[:7, :guard] = 0  # the line ran here, and past the guard
    sword[:7, guard + 25:] = 0
    g0, g1 = kh["grip"][0] - x0, kh["grip"][1] - x0
    for x in range(g1, guard + 2):  # the grip that his fist hid
        sword[:, x] = sword[:, g0 + (x - g0) % (g1 - g0)]
    axis = kh["axis"] - y0
    rows = [axis + round(d / kh["low"]) for d in range(-int(axis * kh["low"]), int((y1 - kh["axis"]) * kh["low"]))]
    sword = sword[rows]
    top = kh["axis"] - int(axis * kh["low"])
    for (x, y, r, b), was in fists:
        a[y:b, x:r] = was
    for by in (0, kh["by"]):
        to = a[top:top + len(rows), x0 + by:x1 + by]
        free = (to[..., 3] == 0) & (sword[..., 3] > 0)
        to[free] = sword[free]
    return a


def toned(p, stand):
    """The brightness of his body brought to that of his standing drawing, at five points; metal and red cloth stay. His dark outline is
    made whole, for which the picture grows by one px on each side."""
    light = lambda q: q[..., :3].astype(float) @ [0.3, 0.59, 0.11]
    body = lambda q: (q[..., 3] > 0) & (light(q) > 22) & (light(q) < 112) & (q[..., 0].astype(float) - q[..., 2] < 75)
    at = (10, 30, 50, 70, 90)
    k, v = body(p), light(p)
    new = np.interp(v, [0, *np.percentile(v[k], at), 150, 255], [0, *np.percentile(light(stand)[body(stand)], at), 150, 255])
    k = v < 112
    p[k, :3] = (p[k, :3] * (new / np.maximum(v, 1))[k][:, None]).clip(0, 255)
    on = p[..., 3] > 0
    p[on & (light(p) < 22) & (p[..., 2] > p[..., 0] + 6.0)] = INK  # the blue that shone into the outline
    p = np.pad(p, ((1, 1), (1, 1), (0, 0)))
    on = p[..., 3] > 0
    bare = on & (light(p) > 50) & ndimage.binary_dilation(~on)  # light metal at the edge: its thin outline was lost in the shrinking
    p[ndimage.binary_dilation(bare, np.ones((3, 3))) & ~on] = INK
    return p


def main():
    src, only = Path(sys.argv[1]), sys.argv[2:]
    carry = json.loads((ROOT / "art/frames/huscarl/carry.json").read_text("utf-8"))["stuck"]
    for who, job in JOBS.items():
        if only and who not in only:
            continue
        a = keyed(sorted(src.glob(job["raw"] + ".*"))[-1])
        if "level" in job:
            a = tidied(a, job)
        for x0, x1, y0, y1 in job["waist"]:
            for x in range(x0, x1):
                a[y0 + (x // 17 * 7) % 20:y1, x] = 0
        if "every_other" in job:  # the chain lies flat on the floor: half the rows of its bend are left out
            y0, y1 = job["every_other"]
            a = np.vstack([a[:y0], a[y0:y1:2], a[y1:]])
        if "axes" in job:
            a = laid(a, job)
        if "khopesh" in job:
            a = dropped(a, job)
        at = ROOT / f"art/frames/{who}/{who}.json"
        text = at.read_bytes().decode("utf-8")
        man = json.loads(text)
        zoom, half = man.get("zoom", 1.0), a.shape[1] // 2
        n = man["sheets"].index("stuck.png") if "stuck.png" in man["sheets"] else len(man["sheets"])
        rects, cells, x = [], [], 4
        for k in range(2):
            c = a[:, half * k:half * (k + 1)]
            lab, m = ndimage.label(c[..., 3] > 0)
            c = c * np.isin(lab, 1 + np.argsort(-ndimage.sum(c[..., 3] > 0, lab, range(1, m + 1)))[:job.get("loose", 1)])[..., None]  # he, and what lies loose
            ys, xs = np.nonzero(c[..., 3])
            t, l, b, r = ys.min(), xs.min(), ys.max() + 1, xs.max() + 1
            p = small(c[t:b, l:r], round((r - l) * job["size"]), round((b - t) * job["size"]))
            if "stand" in job:
                p = toned(p, np.asarray(Image.open(src / (job["stand"] + ".png")).convert("RGBA")))
            grown = (p.shape[1] - round((r - l) * job["size"])) // 2
            sunk = (2 * carry[who]["sink"] - job["low"]) / zoom
            rects.append([n, x, 4, p.shape[1], p.shape[0], round((l + half * k - job["middle"][k]) * job["size"]) - grown, round((t - job["floor"]) * job["size"] - sunk) - k * job.get("lift", 0) - grown])
            cells.append(p)
            x += p.shape[1] + 6
        sheet = np.zeros((max(p.shape[0] for p in cells) + 8, x, 4), "uint8")
        for (_, x, y, w, h, _, _), p in zip(rects, cells):
            sheet[y:y + h, x:x + w] = p
        Image.fromarray(sheet).save(ROOT / f"art/frames/{who}/stuck.png", optimize=True)
        entry = json.dumps({"frames": 2, "at": [0, 1], "len": 2, "loop": False, **({"cuts": ["stuck_1", "stuck_2"]} if (at.parent / "stripes.json").exists() else {}), "rects": rects})
        nl = "\r\n" if "\r\n" in text else "\n"
        if "stuck" in man["anims"]:
            text = re.sub(r'  "stuck": \{.*?\]\]\}', lambda _: '  "stuck": ' + entry, text, count=1, flags=re.S)
        else:
            text = re.sub(r'"sheets": \[([^\]]*)\]', r'"sheets": [\1, "stuck.png"]', text, count=1)
            text = text.rstrip()
            assert text.endswith("}" + nl + "}}")
            text = text[:-len(nl + "}}")] + "," + nl + '  "stuck": ' + entry + nl + "}}" + nl
        json.loads(text)
        at.write_bytes(text.encode("utf-8"))
        print(who, rects)


if __name__ == "__main__":
    main()

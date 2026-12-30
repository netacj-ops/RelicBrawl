"""grounds.py: the moving ground of a map as particles (view/stage_view.gd, "loop"): sand and dust running low before the wind in
wisps, small drifts that creep, dust lifting off crests and edges. Every grain has its own way through one eddying wind, is born
and fades. The wind is the game's own (StageView.gust: 600 frames round, a gust from 120 to 450), so the loop closes with it.
  python -B tools/art/stages/grounds.py <map> mask | still <picture>... | film | sheets
Stills go to out/ in the current folder; after "sheets" put the printed layer after the deck in stage.json and run filled.py. Settings: grounds_maps.py."""
import sys, os, json, glob
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, binary_opening, binary_dilation, map_coordinates
from grounds_maps import MAPS
if os.name == "nt":
    import ctypes
    ctypes.windll.kernel32.SetPriorityClass(ctypes.windll.kernel32.GetCurrentProcess(), 0x4000)
HERE = os.path.dirname(os.path.abspath(__file__))
STAGES = os.path.join(HERE, "..", "..", "..", "art", "stages", "")
B, N, TICKS, SHEET = 2, 120, 5, 4096
sid = sys.argv[1]
M = MAPS[sid]
R = np.random.default_rng(M.get("seed", 7))
far = np.asarray(Image.open(STAGES + sid + "/far.png").convert("RGB")).astype(float)
H, W = far.shape[:2]
PAINT, LEFT = far, M.get("left", False)  # a wind to the left is worked out in the mirror and turned back at the end
if LEFT:
    far = far[:, ::-1]
    M["deck"] = [(W - x, y) for x, y in (M["deck"][k] for k in (1, 0, 3, 2))]
AT = json.load(open(STAGES + sid + "/stage.json", encoding="utf-8"))["layers"][0]["at"]
Y0, Y1 = M["rows"]
h, w = (Y1 - Y0) // B, W // B
small = far[Y0:Y1].reshape(h, B, w, B, 3).mean((1, 3))
lum = small @ [.3, .59, .11]


def gust(t):  # t in pictures: StageView.gust's shape, the mean of its three forces
    f = np.mod(np.asarray(t, float) * TICKS - 120, 600)
    return np.where(f < 330, np.sin(np.pi * f / 330) ** 2, 0.) * .85


def passing(x, t):
    """The gust and the squalls that run across the map with it: about one is always somewhere on the screen. 0 to about 1.6"""
    out = gust(t)
    for at, pace, wide, much in SQUALLS:
        d = np.mod(t - at - x / pace + N / 2, N) - N / 2
        out = out + much * np.exp(-(d / wide) ** 2)
    return out


SQUALLS = [(s0, 7.5, 5., m) for s0, m in ((2, .7), (40, .75), (80, .7)) if "fronts" in M]


def area(polys):
    im = Image.new("L", (W, H))
    d = ImageDraw.Draw(im)
    for p in polys:
        d.polygon([(W - x if LEFT else x, y) for x, y in p], fill=255)
    return np.asarray(im)[Y0:Y1:B, ::B] > 0


def faded(mask, s):  # 0 at its edge, full about 2 s cells inside: no dust ends at a line. The picture's own border is no edge.
    return np.clip(2 * gaussian_filter(mask.astype(float), s, mode="nearest") - 1, 0, 1)


ground = field = area(M["ground"]) & ~area(M.get("stones", []))
if "tone" in M:  # what is as bright as sand is sand; the rest are stones
    lo, hi = M["tone"]
    sand = binary_opening((gaussian_filter(lum, .8) > lo) & (gaussian_filter(lum, .8) < hi), iterations=2)
    ground = ground & sand
    sand = np.clip(gaussian_filter(sand.astype(float), 1.) * 2 - .8, 0, 1)
else:
    sand = 1.
near = .28 + .72 * np.clip((np.arange(h) * B + Y0 - M["horizon"]) / (Y1 - M["horizon"]), 0, 1)  # 0 at the horizon, 1 in front

DECK = np.zeros((H, W), bool)
for l in json.load(open(STAGES + sid + "/stage.json", encoding="utf-8"))["layers"]:
    if l["file"] == M.get("main", "main.png"):
        q = np.asarray(Image.open(STAGES + sid + "/" + l["file"]).convert("RGBA"))
        DX, DY = l["at"][0] - AT[0], l["at"][1] - AT[1]
        DECK[DY:DY + q.shape[0], DX:DX + q.shape[1]] = q[:H - DY, :W - DX, 3] > 100
DECK = DECK[Y0:Y1:B, ::B]
DECK = DECK[:, ::-1] if LEFT else DECK
top = area([[(W - x, y) for x, y in M["deck"]] if LEFT else M["deck"]])  # its upper side: left back, right back, right front, left front
(_, _), (ax, ay), (bx, by), _ = M["deck"]
lee = lambda y: (M["deck"][0][0] + (M["deck"][3][0] - M["deck"][0][0]) * np.clip((y * B + Y0 - ay) / (by - ay), 0, 1)) / B  # and where it comes from
brink = lambda y: (ax + (bx - ax) * np.clip((y * B + Y0 - ay) / (by - ay), 0, 1)) / B  # where the wind leaves it


# ---- one wind for all: even, with the gust, and eddies that drift along with it; all of it closes with the loop
T = N
EDDY = []
for wave, speed, n in ((90, .55, 7), (38, .5, 9), (15, .3, 9)):
    for _ in range(n):
        a = R.uniform(0, 2 * np.pi)
        k = 2 * np.pi / (wave * R.uniform(.75, 1.3))
        kx, ky = k * np.cos(a), k * np.sin(a)
        EDDY.append((kx, ky, np.round((kx * 1.6 + R.normal(0, .04)) * T / 2 / np.pi) * 2 * np.pi / T, R.uniform(0, 6.3), speed * np.sqrt(2 / n), k))


def eddies(x, y, t):
    u, v = np.zeros_like(x), np.zeros_like(x)
    for kx, ky, om, ph, am, k in EDDY:
        c = np.cos(kx * x + ky * y * 1.8 - om * t + ph) * am / k
        u -= ky * c
        v += kx * c
    return u, v


class Grains:
    """t0, x, y, life, own speed, weight, height above the ground and how fast it rises, tone (0 the ground's own light, 1 shade)"""
    def __init__(s):
        s.z = []

    def add(s, t0, x, y, life, own, m, lift=0., rise=0., tone=0, creep=1.):
        n = len(x)
        s.z.append(np.stack([np.broadcast_to(np.asarray(v, float), n) for v in (t0, x, y, life, own, m, lift, rise, tone, creep)], 1))

    def run(s):
        s.z = z = np.concatenate(s.z)
        long = int(z[:, 3].max()) + 2
        s.way = np.zeros((long + 1, len(z), 3), np.float32)  # x, y on the ground, height
        s.way[0] = z[:, [1, 2, 6]]
        s.way[0, z[:, 8] == 2, 2] = -14
        p, q, up, vz = z[:, 1].copy(), z[:, 2].copy(), z[:, 6].copy(), z[:, 7].copy()
        on_deck, down = z[:, 8] == 2, np.zeros(len(z))
        for i in range(long):
            t = z[:, 0] + i
            n = near[np.clip(q.astype(int), 0, h - 1)]
            u, v = eddies(p, q - up, t)
            g = passing(p, t)
            pace = M["wind"] * (.42 + 1.1 * g) * (.22 + .9 * n) * z[:, 4]
            slow = z[:, 9]
            p += (pace + u * (1 + 1.2 * g) * (.3 + n)) * slow
            q += v * .55 * (.25 + n) * slow * np.where(z[:, 7] > 0, .35, 1)
            up = np.maximum(up + vz * (.3 + n) + np.where(z[:, 7] > 0, -v * .8 * n, 0), 0)
            vz *= .9
            p = np.where(on_deck, s.way[i][:, 0] + z[:, 4] * (.8 + .2 * g) + u * .5, p)
            q = np.where(on_deck, s.way[i][:, 1] + v * .12, q)
            off = on_deck & (p > brink(q))  # past the brink it falls
            down += off * .22
            q += down
            to_go = np.clip(1 - (p - z[:, 1]) / np.where(on_deck, z[:, 9], 1), 0, 1)  # it comes up from beside the deck
            s.way[i + 1] = np.stack([p, q, np.where(on_deck, -14 * to_go ** 1.6, up)], 1)
        s.z = z.astype(np.float32)

    def field(s, f, tone):
        z = s.z
        t = (f - z[:, 0]) % N
        on = np.nonzero((t < z[:, 3]) & (z[:, 8] == tone))[0]
        t, z = t[on], z[on]
        i = t.astype(int)
        a = (t - i)[:, None]
        p = s.way[i, on] * (1 - a) + s.way[i + 1, on] * a
        g = t / z[:, 3]
        m = z[:, 5] * (np.minimum(1, t / 3) * np.minimum(1, (z[:, 3] - t) / 4) if tone == 2 else np.minimum(1, g / .18) * np.minimum(1, (1 - g) / .45))
        gx, gy, y = p[:, 0], p[:, 1], p[:, 1] - p[:, 2]
        ok = (gx >= 0) & (gx < w) & (y >= 0) & (y < h) & (gy >= 0) & (gy < h)
        gx, gy, y, m = gx[ok], gy[ok], y[ok], m[ok]
        d = np.zeros((h, w), np.float32)
        np.add.at(d, (y.astype(int), gx.astype(int)), m)
        return d


def pick(n, weight):  # n places on the ground, more where `weight` is high
    p = (weight / weight.sum()).ravel().cumsum()
    k = np.searchsorted(p, R.random(n))
    return k % w + R.random(n), k // w + R.random(n)


def when(n, calm):  # births follow the gust, but never stop
    t = np.linspace(0, N, 4096, endpoint=False)
    p = np.cumsum(calm + gust(t))
    return np.interp(np.sort(R.random(n)), p / p[-1], t)


def crossing(g, d):
    """The sand on the deck: none is born there. A gust brings it up over
    the windward edge in snakes, takes it over the stone from edge to edge and drops it over the far one."""
    r = np.random.default_rng(3)
    (lx, ly), _, _, (mx, my) = M["deck"]
    gusts = [(at + lx / B / pace, pace) for at, pace, _, _ in SQUALLS][:2] or [(22, 7.), (64, 7.)]
    for at, pace in gusts:
        for _ in range(d["n"]):
            q = (r.uniform(ly + 3, my - 3) - Y0) / B
            left = (lx + (mx - lx) * (q * B + Y0 - ly) / (my - ly)) / B
            k = int(d["grains"] * r.uniform(.4, 1.6))
            far_off = r.uniform(8, 34, k)
            speed = pace * r.uniform(.92, 1.06) * r.uniform(.95, 1.04, k)
            y = q + r.normal(0, .42, k)
            g.add(at - 3 + r.exponential(7) + r.uniform(0, 8, k), left - far_off, y, (far_off + brink(y) - left + 26) / speed, speed, r.uniform(.6, 1.2, k), tone=2, creep=far_off)


def sow():
    g = Grains()
    s = M["streams"]
    patch = gaussian_filter(R.normal(size=(h, w)), (3, 12))
    x, y = pick(s["n"], ground * (.35 + near[:, None]) * np.exp(1.4 * patch / patch.std()))
    for t0, x0, y0 in zip(when(s["n"], .3), x, y):  # a wisp: grains that set off one after the other from one place
        n = near[min(int(y0), h - 1)]
        big = R.uniform(.5, 1.6)
        k = int(s["grains"] * big * (.3 + n))
        lag = R.uniform(0, 6 + 12 * big, k)
        across = R.normal(0, .25 + .75 * n, k)
        g.add(t0 + lag, x0 + R.normal(0, 3 + 7 * n, k), y0 + across, R.uniform(.5, 1.2, k) * s["life"] * big ** .3, R.uniform(.8, 1.2, k), R.uniform(.5, 1.3, k))
    f = M.get("fronts")
    if f:  # a squall: thousands of grains it takes up as it comes by, torn by the ground, low, denser in patches
        for at, pace, wide, much in SQUALLS:
            k = f["grains"]
            torn = np.exp(1.5 * (lambda a: a / a.std())(gaussian_filter(R.normal(size=(h, w)), (2, 9))))
            x, y = pick(k, (ground | area(f.get("also", []))) * (.4 + near[:, None]) * torn)
            g.add(at + x / pace + R.normal(0, wide, k), x, y, R.uniform(.5, 1.2, k) * f["life"], R.uniform(.8, 1.2, k), R.uniform(.5, 1.3, k), rise=np.where(R.random(k) < .5, 0, R.uniform(0, 1, k) ** 2 * f["rise"]))
            k = f.get("back", 0)  # behind the deck, where a fight looks: it stands up higher
            if k:
                x = R.uniform(-30, w, k)
                clump = np.interp(x, np.linspace(-30, w, 60), np.exp(R.normal(0, .7, 60)))
                g.add(at + x / pace + R.normal(0, wide * 1.2, k), x, (R.uniform(*f["feet"], k) - Y0) / B, R.uniform(.5, 1.2, k) * f["life"], R.uniform(.8, 1.2, k), R.uniform(.4, 1., k) * clump, rise=R.uniform(0, 1, k) ** 1.8 * f["high"])
    for c in M.get("smokes", []):  # from a fire: it climbs, leans with the wind and thins
        k = c["n"]
        g.add(R.uniform(0, N, k), R.normal(c["at"][0] / B, c["wide"], k), np.full(k, (c["at"][1] - Y0) / B), R.uniform(.5, 1.1, k) * c["life"], R.uniform(*c.get("own", (.1, .3)), k), R.uniform(.4, 1., k), lift=R.uniform(*c.get("lift", (0, 2)), k), rise=R.uniform(.5, 1, k) * c["rise"])
    vs = M.get("veils", [])
    for v in vs if isinstance(vs, list) else [vs]:  # low sheets of dust that stand up from the ground farther back
        for t0 in when(v["n"], .25):
            x0, y0 = R.uniform(-20, w), (R.uniform(*v["feet"]) - Y0) / B
            k = int(v["grains"] * R.uniform(.5, 1.5))
            lag = R.uniform(0, 16, k)
            g.add(t0 + lag, x0 + R.normal(0, v.get("wide", 9), k), y0 + R.normal(0, 1, k), R.uniform(.6, 1.2, k) * v["life"], R.uniform(.8, 1.2, k), R.uniform(.4, 1.1, k), rise=R.uniform(0, 1, k) ** 1.6 * v["rise"])
    crossing(g, M["low"])
    c = M.get("drifts", {"n": 0})
    x, y = pick(max(c["n"], 1), ground * near[:, None] ** 1.5 + 1e-9)
    for k in range(c["n"]):  # a small drift: a thin crooked ridge that creeps, lit in front, dark behind
        n = near[min(int(y[k]), h - 1)]
        long, bow, m = R.uniform(9, 26) * (.3 + n), R.uniform(-2.2, 2.2) * n, int(c["grains"] * (.3 + n))
        u = R.uniform(-1, 1, m)
        yy = y[k] + bow * u * u + .5 * np.sin(u * 5 + k) + u * R.uniform(-1.5, 1.5)
        t0, life = R.uniform(0, N), R.uniform(38, 70)
        thick = 1 - np.abs(u) ** 2
        for tone, dy in ((0, 0), (1, 1.2)):
            g.add(t0 + R.uniform(0, 14, m) + 6 * u, x[k] + u * long, yy + dy + R.normal(0, .25, m), life, 1., R.uniform(.7, 1.2, m) * thick * (1 if tone else .8), tone=tone, creep=.055)
    for e in M.get("crests", []):  # dust torn off an edge: it rises, spreads and thins
        line = np.array([(W - x if LEFT else x, y) for x, y in e["line"]], float)
        seg = np.hypot(*np.diff(line, axis=0).T)
        at = np.r_[0, seg.cumsum()]
        for t0 in when(e["n"], .12):
            a = R.uniform(0, at[-1])
            x0, y0 = np.interp(a, at, line[:, 0]) / B, (np.interp(a, at, line[:, 1]) - Y0) / B
            k = int(e["grains"] * R.uniform(.5, 1.4))
            g.add(t0 + np.sort(R.uniform(0, 11, k)), x0 + R.normal(0, 3, k), y0 + R.normal(0, .5, k), R.uniform(.6, 1.2, k) * e.get("life", 24), R.uniform(.7, 1.15, k),
                  R.uniform(.4, 1.1, k), lift=R.uniform(0, 1, k), rise=R.uniform(.1, 1, k) * e.get("rise", .8))
    g.run()
    return g


# ---- the colours: the ground's own, in the light that falls there
GROUPS, STEPS = 14, 4
base = np.stack([gaussian_filter(small[..., k] * ground, 5) / (gaussian_filter(ground.astype(float), 5) + 1e-3) for k in range(3)], -1)
known = gaussian_filter(ground.astype(float), 5) > .02
key = base @ [.3, .59, .11]
key[~known] = gaussian_filter(lum, 7)[~known]  # dust in the air: lit where the light falls
edges = np.quantile(key[ground], np.linspace(0, 1, GROUPS + 1)[1:-1])
group = np.digitize(key + (R.random((h, w)) - .5) * 3, edges)
lit = np.array(M["lit"], float)
PAL = np.zeros((256, 4), np.uint8)
for v in range(GROUPS):
    m = ground & (group == v)
    c = small[m].mean(0)
    for k in range(STEPS):
        tint = c * M["gain"] * .28 + lit * max(c.max(), M.get("least", 0)) / lit.max() * M["gain"] * .66
        tint *= min(1, 246 / tint.max())  # a clipped red turns sand green
        PAL[1 + v * STEPS + k] = (*np.clip(tint, 0, 255).round(), round(255 * M["alpha"][k]))
    for k in range(2):
        PAL[1 + GROUPS * STEPS + v * 2 + k] = (*(c * M.get("shade", (.62, .62, .62))).round(), round(255 * (.22, .4)[k]))


DGROUPS, DBASE = 4, 1 + GROUPS * (STEPS + 2)
dkey = gaussian_filter(lum, 2)
dgroup = np.digitize(dkey, np.quantile(dkey[top], (.25, .5, .75)))
for v in range(DGROUPS):
    c = small[top & (dgroup == v)].mean(0)
    for k in range(3):
        PAL[DBASE + v * 4 + k] = (*np.clip(c * .35 + lit * min(1.05, .55 + c.max() / 255 * .75) * .65, 0, 250).round(), round(255 * M["low"]["alpha"][k]))
    PAL[DBASE + v * 4 + 3] = (*(c * .7).round(), 70)


LEAVES = None
if "leaves" in M:
    from grounds_leaves import Leaves, colours
    c = M["leaves"]
    LBASE = DBASE + DGROUPS * 4
    LIGHT = np.digitize(gaussian_filter(lum, 4), c["lights"][0])
    for k, v in enumerate(colours(c, c["lights"][1])):
        PAL[LBASE + k] = v
    LEAVES = Leaves(c, R, N, near, pick(c["n"], ((ground | area(c.get("also", []))) & ~DECK) * near[:, None]), passing, eddies, SQUALLS, (lee, brink, ay, by, B, Y0))


def picture(g, f):
    d = g.field(f, 2)
    d = d * .35 + gaussian_filter(d, (.5, 1.2)) * 1.5
    n = np.digitize(d, (.5, 1.3, 2.6))
    under = (np.roll(d, 2, 0) > 1.) & top & (n == 0)
    at_x, at_y = np.arange(w)[None], np.arange(h)
    fall = ((at_x > brink(at_y)[:, None]) | (at_x < lee(at_y)[:, None])) & ~DECK
    low = np.where((n > 0) & (top | fall), DBASE + dgroup * 4 + n - 1, np.where(under, DBASE + dgroup * 4 + 3, 0))
    rest = np.where(DECK, 0, behind(g, f))
    out = np.where(low > 0, low, rest).astype(np.uint8)
    if LEAVES:
        bits = LEAVES.draw(f, DECK, top, LIGHT, LBASE, w, h)
        out = np.where(bits > 0, bits, out)
    return out[:, ::-1] if LEFT else out


def behind(g, f):
    a, b = g.field(f, 0), g.field(f, 1)
    d = a * .35 + gaussian_filter(a, (.55, 1.1)) * 1.5
    free = np.maximum(sand * wide, OPEN) * SHUT
    n = np.digitize(d * free, M["cut"])
    dark = np.digitize((b * .5 + gaussian_filter(b, (.4, .9)) * 1.3) * soft * SHUT, (.55, 1.3))
    under = np.roll(gaussian_filter(a, (.7, 1.6)) * 1.9, (2, -1), (0, 1)) * soft * SHUT * M.get("under", 0)  # a wisp's own shade beside it: bright sand on bright sand is not seen without
    dark = np.maximum(dark, np.digitize(under, (.9, 2.4)))
    out = np.where(dark > 0, 1 + GROUPS * STEPS + group * 2 + dark - 1, 0)
    return np.where(n > 0, 1 + group * STEPS + n - 1, out).astype(np.uint8)


SHUT = 1 - np.clip(2 * gaussian_filter(area(M.get("shut", [])).astype(float), 3), 0, 1)  # what stands before the dust: it passes behind
OPEN = area(M.get("open", []))  # where dust may stand before what is painted behind
soft = sand * faded(field | DECK, 6)  # beside the deck it runs on behind it
wide = faded((field | OPEN & ~area(M.get("stones", []))) | DECK, 6)
OPEN = faded(OPEN | DECK, 10)
if "head" in M:  # and below the small platforms, which stand higher
    HEAD = np.clip((np.arange(h) * B + Y0 - M["head"][0]) / (M["head"][1] - M["head"][0]), 0, 1)[:, None]
    wide, OPEN = wide * HEAD, OPEN * HEAD
if "foot" in M:  # thins out below what a fight shows: nothing to draw there
    FADE = np.clip((M["foot"][1] - np.arange(h) * B - Y0) / (M["foot"][1] - M["foot"][0]), 0, 1)[:, None]
    soft, wide, OPEN = soft * FADE, wide * FADE, OPEN * FADE
up = lambda a: a.repeat(B, 0).repeat(B, 1)


def over(p, i):
    q = p[Y0:Y1]
    k = PAL[up(i)]
    a = k[..., 3:] / 255.
    q[:] = q * (1 - a) + k[..., :3] * a
    return p


def deck(p):
    for l in json.load(open(STAGES + sid + "/stage.json", encoding="utf-8"))["layers"]:
        if l["file"] == M.get("main", "main.png"):
            m = np.asarray(Image.open(STAGES + sid + "/" + l["file"]).convert("RGBA")).astype(float)
            x, y = l["at"][0] - AT[0], l["at"][1] - AT[1]
            q = p[y:y + m.shape[0], x:x + m.shape[1]]
            m = m[:q.shape[0], :q.shape[1]]
            q[:] = q * (1 - m[..., 3:] / 255) + m[..., :3] * m[..., 3:] / 255
    return p


if __name__ == "__main__":
    os.makedirs("out", exist_ok=True)
    if sys.argv[2] == "mask":
        p = PAINT.copy()
        p[Y0:Y1][up(ground)] = p[Y0:Y1][up(ground)] * .5 + np.array([0, 110, 60])
        for e in M.get("crests", []):
            im = Image.fromarray(p.astype(np.uint8))
            ImageDraw.Draw(im).line([tuple(q) for q in e["line"]], fill=(255, 40, 40), width=2)
            p = np.asarray(im).astype(float)
        Image.fromarray(p.astype(np.uint8)).save("out/%s_mask.png" % sid)
        sys.exit()
    G = sow()
    print(sid, len(G.z), "grains a loop, about", int(G.z[:, 3].sum() / N), "at a time")
    if sys.argv[2] == "still":
        for f in map(int, sys.argv[3:]):
            Image.fromarray(over(deck(PAINT.copy()), picture(G, f)).astype(np.uint8)).save("out/%s_%03d.png" % (sid, f))
    elif sys.argv[2] == "film":
        os.makedirs("out/film_" + sid, exist_ok=True)
        for f in range(N):
            Image.fromarray(over(deck(PAINT.copy()), picture(G, f)).astype(np.uint8)).save("out/film_%s/%03d.png" % (sid, f))
    elif sys.argv[2] == "sheets":
        home, hh = STAGES + sid + "/", Y1 - Y0
        for old in glob.glob(home + "ground_[0-9].png"):
            os.remove(old)
        across, down = SHEET // W, SHEET // hh
        all_of = np.stack([picture(G, f) for f in range(N)])
        cells = np.add.reduceat(np.add.reduceat((all_of > 0).mean(0), np.arange(0, h, 8), 0), np.arange(0, w, 8), 1) / 64
        keep = binary_dilation(cells > .004, np.ones((3, 3)))  # a few lone grains are not worth the drawing there
        all_of *= keep.repeat(8, 0).repeat(8, 1)[:h, :w]
        print(sid, "drawn on %.0f %% of the cell" % (keep.mean() * 100))
        for first in range(0, N, across * down):
            many = min(across * down, N - first)
            s = np.zeros((-(-many // across) * hh, across * W), np.uint8)
            for k in range(many):
                s[k // across * hh:k // across * hh + hh, k % across * W:k % across * W + W] = up(all_of[first + k])
            Image.fromarray(s).save(home + "ground_%d.png" % (first // (across * down)), optimize=True)
            print(s.shape, "clear %.0f %%" % ((s == 0).mean() * 100))
        Image.fromarray(PAL[None]).save(home + "ground_palette.png")
        print(json.dumps({"file": "ground_0.png", "full": False, "at": [AT[0], AT[1] + Y0], "parallax": 1.0, "loop": {"cell": [W, hh], "count": N, "ticks": TICKS, "palette": "ground_palette.png"}}))

"""Leaves and petals on the ground: they lie, a gust takes them, they skip, turn over and lie down again. Used by grounds.py."""
import numpy as np

# how a bit lies and turns over, in blocks (y, x): flat, on edge, half, end on
SHAPES = {"leaf": [[(0, 0), (0, 1), (-1, 1)], [(0, 0), (-1, 0)], [(0, 0), (0, 1)], [(0, 0), (-1, 0), (-1, 1)]],
          "big": [[(0, 0), (0, 1), (0, 2), (-1, 1), (-1, 2)], [(0, 0), (-1, 0), (-2, 1), (-1, 1)], [(0, 0), (0, 1), (0, 2)], [(0, 1), (-1, 0), (-1, 1), (-2, 1)]],
          "needle": [[(0, 0), (0, 1), (0, 2)], [(0, 0), (-1, 1), (-1, 2)], [(0, 0), (-1, 0), (-2, 1)], [(-1, 0), (0, 1), (0, 2)]],
          "petal": [[(0, 0), (0, 1)], [(0, 0)], [(-1, 0), (0, 1)], [(0, 0)]]}


class Leaves:
    """None appears on the spot: each comes flying in a squall, lies down, goes on with the next and is gone in the middle of one. Those for
    the deck fly in over its windward edge and leave over the far one."""
    def __init__(s, conf, R, N, near, places, gust, eddies, squalls, deck):
        lee, brink, ay, by, B, Y0 = deck
        s.conf, s.N, n, m = conf, N, conf["n"] + conf["deck"], conf["deck"]
        x, y = (np.concatenate([a, np.zeros(m)]) for a in places)
        s.on = np.arange(n) >= n - m
        y[s.on] = (R.uniform(ay + 3, by - 2, m) - Y0) / B
        x[s.on] = lee(y[s.on]) - R.uniform(16, 60, m)
        at = np.array(squalls)[R.integers(0, len(squalls), n)]
        s.t0 = at[:, 0] + x / at[:, 1] + R.normal(0, 2., n)
        s.life = np.where(R.random(n) < .5, N / 3, N * 2 / 3) + R.uniform(1, 6, n)
        s.life[s.on] = 0
        s.tone, s.turn, s.own = R.integers(0, len(conf["colours"]), n), R.integers(0, 4, n), R.uniform(.7, 1.3, n)
        s.size = R.random(n)
        hold, s.near = R.uniform(.25, .75, n), near
        h = len(near)
        many = near[np.clip(y.astype(int), 0, h - 1)]
        p, q, up, vy, spin = x.copy(), y.copy(), np.where(s.on, R.uniform(6, 16, n), R.uniform(1, 7, n) * many), np.zeros(n), s.turn.astype(float)
        s.way = np.zeros((N + 1, n, 4))
        s.way[0] = np.stack([p, q, up, spin], 1)
        vx, down = conf["wind"] * s.own * many, np.zeros(n)
        for i in range(N):
            t = s.t0 + i
            m = near[np.clip(q.astype(int), 0, h - 1)]
            g = gust(p, t)
            u, v = eddies(p, q, t)
            loose = np.clip((g * 1.15 + u * .25 - hold) * 1.6, 0, 1)  # each lets go at its own force of the wind
            loose = np.where(s.on & (p < lee(q)), 1, loose)
            vx += (conf["wind"] * loose * s.own * m * 1.25 - vx) * np.where(up > .3, .16, .4)
            kick = (up <= 0) & (loose > .1) & (R.random(n) < .22 * loose)
            vy = np.where(kick, R.uniform(.5, conf.get("hop", 1.6), n) * m, vy - .20)
            vy = np.where(s.on & (p < lee(q)), np.maximum(vy, -.25), vy)
            off = s.on & (p > brink(q))
            s.life = np.where(off & (s.life == 0), min(i + 9, N - 1), s.life)
            down += off * .3
            up = np.maximum(up + vy, 0)
            vy = np.where(up <= 0, np.maximum(vy, 0), vy)
            p, q = p + vx, q + v * np.where(s.on, .08, .35) * loose * m + down
            spin = spin + np.abs(vx) * .32 + (up > 0) * .12
            s.way[i + 1] = np.stack([p, q, up, spin], 1)

    def draw(s, f, solid, top, light, first, w, h):
        """the numbers of the palette for picture f: `first` + colour * 6 + light * 2 + (0 faint, 1 whole); the last number is its shadow"""
        out = np.zeros((h, w), np.uint8)
        t = (f - s.t0) % s.N
        on = np.nonzero(t < s.life)[0]
        i = t[on].astype(int)
        a = (t[on] - i)[:, None]
        pos = s.way[i, on] * (1 - a) + s.way[i + 1, on] * a
        shade = first + len(s.conf["colours"]) * 6
        foot = np.nonzero(solid.any(1))[0].max()  # what is nearer than the deck's foot passes before it
        for k in np.argsort(pos[:, 1]):
            n, (x, y, up, spin) = on[k], pos[k]
            gx, gy, y1 = int(x), int(y), int(y - up)
            if not (2 <= gx < w - 3 and 3 <= gy < h - 1 and y1 >= 3):
                continue
            see = s.on[n] or gy > foot
            near = s.near[gy]
            kind = s.conf["kind"]
            kind = kind if kind == "needle" else "petal" if near < .5 and s.size[n] < .8 else "leaf" if kind == "big" and s.size[n] < .55 else kind
            if up > 1.2 and (top[gy, gx] if s.on[n] else see or not solid[gy, gx]):
                out[gy, gx:gx + 2] = shade
            whole = 1 if 2 < t[n] < s.life[n] - 3 else 0
            for dy, dx in SHAPES[kind][int(spin) % 4]:
                if see or not solid[y1 + dy, gx + dx]:
                    out[y1 + dy, gx + dx] = first + s.tone[n] * 6 + light[gy, gx] * 2 + whole
        return out


def colours(conf, lights):
    """RGBA rows for draw(): each colour in three lights, faint and whole, and the shadow"""
    rows = []
    for c in conf["colours"]:
        for l in lights:
            tint = np.clip(np.array(c, float) * np.array(l, float), 0, 250).round()
            rows += [(*tint, 120), (*tint, 245)]
    return rows + [(8, 8, 12, 90)]

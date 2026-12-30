// The Knight's burning sword (view/sword_fire.gd), on pixelfx's own particles (MIT). part "strike": where it meets the floor
// grit flies, flames run low to both sides, sparks and embers lift; "smoke": the thin smoke after it; "lick": one tongue that
// tears off the blade; "puff": one breath of smoke off it. `step` 1 red, 2 flames, 3 hot. Four px of the sheet to one of
// the stage, twice as fine as the other sheets: time runs by the root of 2, so that everything falls as fast as there.
import { Particles, P, Rng, hex, fbm } from "pixelfx-core";

const K = 4, T = Math.SQRT2, V = K / T;
export const meta = { name: "Relic Brawl burning sword", size: [360, 200], origin: [180, 180], duration: 1.4, loop: false, fps: 30, bg: "none", options: { part: "strike", step: 2, seed: 1 } };
const FIRE = ["#fff3c4", "#ffd257", "#ff8a2a", "#d8481c"], EARTH = ["#6f6a58", "#4c4a3e", "#33342c"], ASH = hex("#8a827a"), PALE = hex("#a89f94");

export function create(o) {
  const R = new Rng(o.seed * 7919 + o.step), s = o.step - 1, ps = new Particles({ rng: R, ground: () => 0, sparks: FIRE }), long = T;
  const put = (k, x, y, vx, vy, life, col, size, delay = 0, flag = 0) => ps.spawn(k, x * K, y * K, vx * V, vy * V, life * long, col, size, delay * long, flag);
  const tongues = [];
  if (o.part === "strike") {
    for (let i = 0; i < [9, 15, 24][s]; i++) {
      const a = -Math.PI / 2 + R.range(-1.05, 1.15), v = R.range(50, 105 + 25 * s);
      put(P.GRIT, R.range(-5, 5), -1, Math.cos(a) * v, Math.sin(a) * v, R.range(0.35, 0.65), R.pick(EARTH), 2, R.range(0, 0.03));
    }
    for (let i = 0; i < [5, 9, 14][s]; i++) {  // out along the floor, few and uneven: no star
      const side = R.chance(0.62) ? 1 : -1, v = R.range(50, 120 + 20 * s), a = R.range(0.12, 0.85);
      put(P.SPARK, side * R.range(2, 9), -1, side * Math.cos(a) * v, -Math.sin(a) * v, R.range(0.16, 0.42), 0, 1, R.range(0, 0.07));
    }
    for (let i = 0; i < [3, 9, 16][s]; i++) put(P.EMBER, R.range(-16 - 7 * s, 16 + 7 * s), -R.range(1, 6), R.range(-14, 17), -R.range(14, 40), R.range(0.35, 0.65), 0, 2, R.range(0.04, 0.25));
    for (let i = 0; i < [0, 13, 22][s]; i++) {  // the wave: it leaves the blade to both sides and burns down behind
      const side = i % 2 ? 1 : -1, far = R.range(4, 24 + 9 * s);
      tongues.push({ x: side * far * K, born: (far / 34) * 0.2 * long, life: R.range(0.16, 0.34) * long * (1 - far / 90), h: R.range(5, 9 + 3 * s) * (1.15 - far / 45) * K, w: R.range(1.6, 2.8) * K, ph: R.range(0, 9) });
    }
  } else if (o.part === "lick") tongues.push({ x: 0, born: 0, life: 0.36 * long, h: 7 * K * (1 + 0.25 * s), w: 1.7 * K, ph: o.seed * 2.3, rise: 7 * K });
  const lumps = Array.from({ length: o.part === "smoke" ? [5, 8, 11][s] : o.part === "puff" ? 3 : 0 }, (_, i, all = o.part === "smoke") => ({
    x: all ? R.range(-18 - 7 * s, 18 + 7 * s) : R.range(-1, 1), y: all ? -R.range(1, 4) : -i * 2, vx: R.range(-4, 5), vy: -R.range(9, 21) * (all ? 1 : 0.7),
    r: all ? R.range(3.5, 6) : R.range(1.6, 2.4), born: all ? R.range(0.05, 0.3) : i * 0.06, life: all ? R.range(0.6, 0.9) : R.range(0.45, 0.6) }));
  let t = 0;
  const ramp = [s === 2 ? "#fffbe6" : "#fff0a8", s === 2 ? "#ffe07a" : "#ffc23d", "#ff8a2a", "#d8481c", "#8a1f17"].map((c) => hex(c));
  return {
    update(dt) { t += dt * T; ps.update(dt * T); },
    draw(p) {
      for (const m of tongues) {
        const a = t - m.born, u = a / m.life;
        if (a < 0 || u >= 1) continue;
        const h = m.h * Math.min(1, u * 5) * (1 - 0.45 * u), up = (m.rise ?? 0) * u + (u > 0.6 ? (u - 0.6) * m.h : 0);
        for (let y = 0; y <= h; y++) {
          const v = y / h, w = m.w * Math.pow(1 - v, 0.7) * (0.55 + 0.45 * Math.sin(Math.PI * Math.min(1, v * 2 + 0.35))) * (1 - 0.35 * u), sway = Math.sin(m.ph + a * 16 - v * 3.2) * v * 1.1 * K;
          for (let x = -w; x <= w; x++) {
            const eat = fbm((m.x + x) * 0.12 + m.ph * 9, (y - a * 90) * 0.08, 11, 2);
            if (eat < u * 0.85 - 0.12) continue;
            const cool = v * 1.7 + (Math.abs(x) / (w + 0.01)) * 0.9 + u * 2.1;
            p.dot(m.x + x + sway, -y - up - 1, ramp[Math.min(4, Math.max(0, Math.floor(cool)))]);
          }
        }
      }
      ps.draw(p);
      // smoke: one torn cloth of all its lumps, thinner as it rises; lit along the top
      const live = lumps.map((l) => ({ l, u: (t / T - l.born) / l.life })).filter((q) => q.u >= 0 && q.u < 1).map(({ l, u }) => {
        const age = u * l.life;
        return { x: (l.x + l.vx * age) * K, y: (l.y + l.vy * age) * K, r: l.r * K * (0.55 + 0.6 * u), eat: 0.12 + 0.95 * u * u };
      });
      if (!live.length) return;
      const there = (x, y) => {
        const n = fbm(x * 0.07 + 40, y * 0.1 + t * 5, o.seed * 13 + 5, 3);
        return y < 0 && live.some((l) => { const f = 1 - Math.hypot((x - l.x) * 0.9, y - l.y) / l.r; return f > 0 && f * 0.75 + n * 0.8 - 0.25 > l.eat; });
      };
      const [hx, hy] = o.part === "smoke" ? [178, 176] : [30, 80];
      for (let y = -hy; y < 0; y++) for (let x = -hx; x < hx; x++) if (there(x, y)) p.dot(x, y, there(x, y - 3) ? ASH : PALE);
    },
  };
}

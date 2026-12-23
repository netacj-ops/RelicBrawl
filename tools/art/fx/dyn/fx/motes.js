// What a blade or a ghost's hand sheds along its way: `path` is [[second, x, y], ...]. kind "steel": short glints thrown
// off along the cut that fall; "ghost": pale specks that hang, drift up and go out one by one, a few with a tail.
// `fly`: how fast they part from the way, `long`: how much longer they last, `big`: above it (0 to 1) one is three pixels, not one.
// Two of his own pixels to one of these (view/move_fx.gd).
import { Rng, hex } from "pixelfx-core";

export const meta = { name: "Relic Brawl motes", size: [520, 520], origin: [260, 400], duration: 0.6, loop: false, fps: 30, bg: "none", options: { seed: 1, n: 26, kind: "steel", path: [[0, 0, 0], [0.2, 60, 0]], palette: ["#4a5262", "#8a94a4", "#c4ccd6", "#f2f5f8"], spread: 6, fly: 14, long: 1, big: 0.65 } };

export function create(o) {
  const R = new Rng(o.seed * 104729 + 3), C = o.palette.map((c) => hex(c)), steel = o.kind === "steel", P = o.path, end = P[P.length - 1][0];
  const at = (s) => {
    let k = 1;
    while (k < P.length - 1 && P[k][0] < s) k++;
    const [a, b] = [P[k - 1], P[k]], f = (s - a[0]) / (b[0] - a[0] || 1);
    return [a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, (b[1] - a[1]) / (b[0] - a[0] || 1), (b[2] - a[2]) / (b[0] - a[0] || 1)];
  };
  const ms = Array.from({ length: o.n }, (_, i) => {
    const born = end * ((i + R.range(0, 0.9)) / o.n), [x, y, vx, vy] = at(born), k = steel ? R.range(0.04, 0.16) : R.range(0.01, 0.05);
    return { born, x: x + R.range(-o.spread, o.spread), y: y + R.range(-o.spread, o.spread), vx: vx * k + R.range(-o.fly, o.fly), vy: vy * k + (o.fly > 14 ? R.range(-o.fly, o.fly) * 0.7 : 0) + (steel ? R.range(-20, 12) : R.range(-24, -6)),
      life: o.long * (steel ? R.range(0.14, 0.3) : R.range(0.2, 0.4)), ph: R.range(0, 6.28), tail: R.chance(steel ? 0.6 : 0.35), hot: R.range(0, 1) };
  });
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      for (const m of ms) {
        const a = t - m.born;
        if (a < 0 || a > m.life) continue;
        const u = a / m.life, slow = steel ? 1 : (1 - Math.exp(-4 * a)) / (4 * a || 1), x = m.x + m.vx * a * slow + (steel ? 0 : Math.sin(m.ph + a * 9) * 3), y = m.y + m.vy * a + (steel ? 130 * a * a : 0);
        const c = Math.max(0, Math.min(C.length - 1, Math.round((1 - u) * (C.length - 1) - (m.hot < 0.4 ? 1 : 0))));
        if (m.tail && u < 0.75) {
          const vx = m.vx, vy = m.vy + (steel ? 260 * a : 0), v = Math.hypot(vx, vy) || 1, long = steel ? 2 + Math.floor((1 - u) * 3) : 3;
          for (let j = long; j > 0; j--) p.dot(x - (vx / v) * j, y - (vy / v) * j, C[Math.max(0, c - (j > 1 ? 2 : 1))]);
        }
        p.dot(x, y, C[c]);
        if (m.hot > o.big && u < (o.big < 0.65 ? 0.75 : 0.5)) { p.dot(x + 1, y, C[c]); p.dot(x, y + 1, C[Math.max(0, c - 1)]); }
      }
    },
  };
}

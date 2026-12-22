// Air he leaves behind as he flies: one round wisp of the smoke trail, swelling, then breaking into wisps.
import { Rng, fit, TAU, fbm } from "pixelfx-core";

export const meta = {
  name: "Relic Brawl launch air",
  size: [120, 120],
  origin: [60, 60],
  duration: 0.3,
  loop: false,
  fps: 30,
  bg: "none",
  options: { palette: ["#5c5c60", "#808082", "#a2a2a2", "#c4c2be", "#e6e4e0"], r: 8, seed: 1 },
};

export function create(o) {
  const C = fit(o.palette, 5), R = new Rng(o.seed * 104729 + 7), ph = R.range(0, TAU);
  const lobes = Array.from({ length: 4 }, (_, i) => ({ a: ph + (i / 4) * TAU + R.range(-0.4, 0.4), d: R.range(0.25, 0.5), r: R.range(0.55, 0.8), v: R.range(0.2, 0.6) }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = Math.floor(t * 30 + 0.01);
      if (k > 7) return;
      // one cloud of a body and its lobes, lit along its top left rim only. It swells for two drawings, then noise eats
      // it from the edge in while the lobes drift apart: ragged wisps, never a set of balls (they read as pebbles)
      const r0 = o.r * [0.6, 0.86, 1, 1.08, 1.14, 1.19, 1.23, 1.26][k], apart = 1 + k * 0.1, eat = [0.04, 0.14, 0.24, 0.36, 0.5, 0.64, 0.78, 0.9][k];
      const there = (x, y) => {
        let f = 1 - Math.hypot(x, y) / (r0 * 0.85);
        for (const l of lobes) f = Math.max(f, 1 - Math.hypot(x - Math.cos(l.a) * l.d * r0 * apart, y - Math.sin(l.a) * l.d * r0 * apart + k * 0.3) / (l.r * r0));
        return f > 0 && f + fbm(x * 2.4 / o.r + 40, y * 3.8 / o.r + 40, o.seed * 31, 2) * 0.62 > eat;
      };
      for (let y = Math.floor(-r0 * 2.2); y <= r0 * 2.2; y++) for (let x = Math.floor(-r0 * 2.2); x <= r0 * 2.2; x++) {
        if (there(x, y)) p.dot(x, y, !there(x - 1, y - 2) ? C[4] : !there(x + 1, y + 2) ? C[2] : C[3]);
      }
    },
  };
}

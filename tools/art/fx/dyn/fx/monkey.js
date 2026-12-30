// Blackbeard's monkey: kind "claw": three short curved scratches, torn open one after another and closing from both ends;
// kind "fur": the strip its flight leaves, loose hairs of its coat, thick at the right end where it is, one drawing a seed.
import { Rng, fit, fbm } from "pixelfx-core";

export const meta = {
  name: "Relic Brawl monkey",
  size: [72, 24],
  origin: [36, 12],
  duration: 0.2,
  loop: false,
  fps: 30,
  bg: "none",
  options: { kind: "claw", palette: ["#4a3020", "#7a5636", "#b08c62", "#e6d6b8"], seed: 1 },
};

export function create(o) {
  const C = fit(o.palette, 4), R = new Rng(o.seed * 7919 + 5);
  const hairs = Array.from({ length: 7 }, (_, i) => ({ y: (i - 3) * 1.15 + R.range(-0.4, 0.4), from: R.range(0, 9), long: R.range(20, 54), c: C[[0, 1, 2, 1, 3, 1, 0][i]], ph: R.range(0, 9) }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = Math.floor(t * 30 + 0.01);
      if (o.kind === "fur") {
        for (const h of hairs) for (let u = h.from; u < h.long; u++)
          if (fbm(u * 0.22 + h.ph, h.y * 3 + 20, o.seed * 13, 2) * 0.5 + 0.5 > 0.25 + 0.5 * (u / 56)) p.dot(27 - u, Math.round(h.y * (1 - u / 90) + Math.sin(u * 0.16 + h.ph) * 0.7), h.c);
        return;
      }
      for (let i = 0; i < 3; i++) {
        const age = k - i * 0.5;
        if (age < 0) continue;
        const lo = age < 2 ? 0 : (age - 1) * 0.13, hi = age < 1 ? 0.65 : 1 - (age < 2 ? 0 : (age - 1) * 0.1);
        for (let v = lo; v < hi; v += 0.04) {
          const x = Math.round(-5 + i * 4.5 + Math.sin(v * 2.4) * 3.4), y = Math.round(-6 + i + v * 12);
          p.dot(x, y, age < 2 ? C[3] : C[2]);
          if (v > 0.25 && v < 0.75 && age < 3) p.dot(x - 1, y, C[1]);
        }
      }
    },
  };
}

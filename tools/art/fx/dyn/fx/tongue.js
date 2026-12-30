// Tongues of flame, one after the other, each lying along its own way (pixelfx's flameBlade, src/fx/fire/_lib.js; MIT), four frames
// a tongue, one layer each: rim, orange, yellow, white heart. view/sword_fire.gd lays all rims down first, then all of the next
// layer, so that many tongues are one fire. `all`: [angle, len, wide, bend, seed] a tongue.
import { noise, WHITE } from "pixelfx-core";

export const meta = { name: "Relic Brawl tongues", size: [112, 112], origin: [56, 56], duration: 191 / 30, loop: false, fps: 30, bg: "none", options: { all: [[0, 10, 2, 0, 1]] } };
const LAYERS = [[1, 1], [0.78, 0.88], [0.54, 0.68], [0.3, 0.42]];

export function create(o) {
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = Math.round(t * 30);
      const [angle, len, wide, bend, seed] = o.all[Math.min(o.all.length - 1, k >> 2)], [lw, lh] = LAYERS[k % 4];
      const N = (rate, n, off = 0) => noise(rate * 1.7 + off + seed * 31, n), L = len * lh, ux = Math.cos(angle), uy = Math.sin(angle);
      for (let r = 0; r <= L; r += 0.5) {
        const u = r / Math.max(1, L);
        const half = wide * lw * Math.pow(1 - u, 0.85) * Math.min(1, (r + 1.5) / 3.5) + N(9, seed, r * 0.45) * 0.6;
        if (half < 0.3) continue;
        const off = bend * u * u * lh + N(4, seed + 7, r * 0.2) * u * (1.1 + len * 0.05);
        for (let q = -half; q <= half; q += 0.5) p.px(ux * r - uy * (off + q), uy * r + ux * (off + q), WHITE);
      }
    },
  };
}

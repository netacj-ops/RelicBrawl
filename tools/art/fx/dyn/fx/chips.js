// Stone chips off a floor that was struck: each flies, bounces once and rolls out, the quick ones with a thread of dust
// behind them. Two of his own pixels to one of these (view/move_fx.gd). Near-white, tinted by the view to the stage's floor.
// `n` chips, `reach` and `up`: how fast outward and up, px a second; `side`: 0 both ways, 1 ahead, -1 behind.
import { Rng, hex } from "pixelfx-core";

export const meta = { name: "Relic Brawl stone chips", size: [420, 170], origin: [210, 150], duration: 0.46, loop: false, fps: 30, bg: "none", options: { seed: 1, n: 12, reach: 170, up: 190, side: 0 } };
const LIGHT = hex("#ffffff"), BODY = hex("#c8c8c8"), SHADE = hex("#8c8c8c"), DEEP = hex("#5e5e5e"), G = 760;
// a chip as it turns over: rows of light, body, shade
const SHAPES = [["LB", "BD"], ["LBB", "BSD"], [".LB", "LBS", "BSD"], ["LB.", "BBS", ".SD"]], INK = { L: LIGHT, B: BODY, S: SHADE, D: DEEP };

export function create(o) {
  const R = new Rng(o.seed * 7919 + 5);
  const chips = Array.from({ length: o.n }, (_, i) => {
    const s = o.side || (i % 2 ? 1 : -1), k = R.range(0.35, 1);
    return { x: s * R.range(5, 20), vx: s * o.reach * k, vy: -o.up * R.range(0.4, 1) * (1.25 - k * 0.5), big: i < o.n * 0.25 ? R.pick([1, 2, 3]) : i < o.n * 0.65 ? 0 : -1, born: R.range(0, 0.05), life: R.range(0.26, 0.44), spin: R.range(6, 14) };
  });
  let t = 0;
  const where = (c, a) => {  // one bounce at a third of its speed
    const land = (-2 * c.vy) / G;
    if (a < land) return [c.x + c.vx * a, c.vy * a + 0.5 * G * a * a];
    const b = a - land, vy = c.vy * 0.34, hop = (-2 * vy) / G;
    return [c.x + c.vx * land + c.vx * 0.45 * b, b < hop ? vy * b + 0.5 * G * b * b : 0];
  };
  return {
    update(dt) { t += dt; },
    draw(p) {
      for (const c of chips) {
        const a = t - c.born;
        if (a < 0 || a > c.life) continue;
        const [x, y] = where(c, a);
        if (a < 0.2 && c.big >= 0) for (let j = 1; j < 6; j++) {  // the dust it drags
          const b = a - j * 0.011;
          if (b > 0 && (j + Math.floor(a * 30)) % 3) { const [u, v] = where(c, b); p.dot(Math.round(u), Math.round(v) - 1, j < 3 ? BODY : SHADE); }
        }
        if (c.big < 0 || a > c.life - 0.06) { p.dot(Math.round(x), Math.round(y) - 1, c.big < 0 ? BODY : SHADE); continue; }
        const f = SHAPES[(c.big + (c.big ? Math.floor(a * c.spin) : 0)) % 4];
        f.forEach((row, j) => [...row].forEach((h, i) => { if (h !== ".") p.dot(Math.round(x) + i - 1, Math.min(-1, Math.round(y) - f.length + j), INK[h]); }));
      }
    },
  };
}

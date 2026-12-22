// The mark a blow leaves at the hit point, drawn along +x (render.mjs turns it with `angle`, so every direction is
// its own real frame). kind "cut": a blade's thin lens of light, longer ahead; "chop": an axe's bite, a crescent
// front that runs on; "thud": a blunt blow's soft ring. `len` is its half length in art px: the blow's strength.
// The cooling order (white, down the ramp, dashes, specks) is pixelfx's hit-spark's (MIT, Sprite Fusion, Hugo Duprez).
import { Rng, fit, WHITE, clamp, TAU } from "pixelfx-core";

export const meta = {
  name: "Relic Brawl hit mark",
  size: [280, 280],
  origin: [140, 140],
  duration: 0.24,
  loop: false,
  fps: 30,
  bg: "none",
  options: { palette: ["#3a4250", "#5a6474", "#7a8494", "#b8c2d0", "#e8eef6", "#ffffff"], kind: "cut", len: 26, seed: 1 },
};
const at = (list, k) => list[Math.min(k, list.length - 1)];

export function create(o) {
  const C = fit(o.palette, 6), R = new Rng(o.seed), L = o.len, W = clamp(0.7 + L * 0.05, 1, 2.4), Wc = clamp(0.8 + L * 0.11, 1.2, 4.4);
  const tilt = R.range(-0.05, 0.05), cs = Math.cos(tilt), sn = Math.sin(tilt), ph = R.range(0, TAU);
  const specks = Array.from({ length: 6 }, () => [R.range(-0.55, 1.2) * L, R.range(-1.5, 1.5)]);
  const heart = (p, r) => { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (Math.abs(x) + Math.abs(y) <= r) p.dot(x, y, WHITE); };
  // a lens of light from -L*back to +L along x, w half-wide at its middle and pointed at both ends: a white core, the
  // metal round it, a darker rim; `gap` (0..1) burns its middle away, `a` dithers it out
  const lens = (p, len, back, w, core, body, rim, gap, a) => {
    const x0 = -len * back, x1 = len, mid = (x0 + x1) / 2, half = (x1 - x0) / 2;
    p.shade(x0 - 2, -w - 3, x1 + 2, w + 3, (lx, ly, out) => {
      const x = lx * cs + ly * sn, y = -lx * sn + ly * cs, u = (x - mid) / half;
      if (Math.abs(u) > 1 || Math.abs(u) < gap) return;
      const hw = Math.max(0.5, w * (1 - Math.pow(Math.abs(u), 1.7))), d = Math.abs(y);
      if (d > hw + (w > 1 ? 0.9 : 0)) return;
      out.c = d > hw ? rim : d < Math.max(0.5, hw * 0.5) ? core : body;
      out.a = d > hw ? a * 0.75 : a;
    });
  };
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = Math.floor(t * 30 + 0.01);  // the drawing
      if (o.kind === "cut") {
        // a blade's flash: a slim crescent bowed across the cut, full while he is frozen, metal with a thin white heart (all white, the big one glared), then it
        // thins from its tail, keeps only its leading part, breaks in two and is specks. Never a ruled line.
        if (k > 5) return;
        const len = L * at([0.82, 1, 1.06, 1.1, 1.14, 1.16], k), w = Wc * at([1, 0.8, 0.5, 0.34, 0.25, 0.2], k);
        const from = at([-1, -1, -1, -0.35, 0.05, 0.5], k), hole = at([0, 0, 0, 0, 0.3, 0], k);
        const cols = at([[WHITE, C[4], C[3]], [WHITE, C[3], C[2]], [C[5], C[4], C[2]], [C[4], C[3], C[2]], [C[3], C[2], C[1]], [C[2], C[2], C[1]]], k);
        const x0 = -len * 0.72, x1 = len, mid = (x0 + x1) / 2, half = (x1 - x0) / 2, bow = half * 0.2;
        p.shade(x0 - 2, -bow - w - 3, x1 + 2, w + 3, (lx, ly, out) => {
          const u = (lx - mid) / half;
          if (Math.abs(u) > 1 || u < from || (hole > 0 && Math.abs(u - 0.5) < hole * 0.4)) return;
          const hw = Math.max(0.5, w * (1 - Math.pow(Math.abs(u), 1.6))), d = Math.abs(ly + bow * (1 - u * u) - bow * 0.5);
          if (d > hw + (hw > 1 ? 0.9 : 0)) return;
          out.c = d > hw ? cols[2] : d < Math.max(0.5, hw * 0.32) ? cols[0] : cols[1];
          out.a = 1;
        });
        if (k === 5) for (const [x, y] of specks.slice(0, 3)) p.dot(x * 0.8, y - bow * 0.3, C[2], 1);
      } else if (o.kind === "chop") {
        // a crescent front across the blow, bulging ahead; it runs on along the blow as it cools and breaks
        if (k > 5) return;
        const Rr = L * 0.85, span = 0.66, run = at([0, 0.1, 0.22, 0.32, 0.4, 0.46], k) * L, th = at([W * 2.2, W * 1.6, W, 1, 1, 1], k);
        const al = at([1, 1, 0.95, 0.7, 0.45, 0.3], k), gap = at([0, 0, 0, 0.25, 0.5, 0.7], k);
        const cols = at([[WHITE, C[4], C[3]], [WHITE, C[4], C[2]], [C[5], C[3], C[2]], [C[4], C[3], C[2]], [C[3], C[2], C[1]], [C[2], C[1], C[1]]], k);
        p.shade(-Rr + run - 2, -Rr - 2, run + 3, Rr + 2, (lx, ly, out) => {
          const x = lx - (run - Rr), r = Math.hypot(x, ly), u = Math.atan2(ly, x) / span;
          if (Math.abs(u) > 1 || Math.abs(u) < gap) return;
          const w = Math.max(1, th * (1 - Math.pow(Math.abs(u), 2.2))), d = r - Rr;
          if (d > 0.9 || d < -w) return;
          out.c = d > 0 ? cols[2] : d > -Math.max(1, w * 0.55) ? cols[0] : cols[1];
          out.a = d > 0 ? al * 0.75 : al;
        });
      } else {
        // thud: a soft lump, then a ring seen half from the side (squashed along the blow), swelling and breaking up
        if (k > 5) return;
        const r = L * at([0.3, 0.46, 0.6, 0.7, 0.78, 0.84], k), sq = 0.55;
        const lump = (a) => 1 + 0.05 * Math.sin(3 * a + ph) + 0.03 * Math.sin(5 * a + ph * 2);
        const th = at([99, 2.2, 1.5, 1, 1, 1], k), al = at([1, 1, 0.9, 0.65, 0.45, 0.28], k), gap = at([0, 0, 0.12, 0.3, 0.5, 0.68], k);
        p.shade(-r * sq - 2, -r * 1.2 - 2, r * sq + 2, r * 1.2 + 2, (lx, ly, out) => {
          const a = Math.atan2(ly, lx / sq), rr = r * lump(a), d = Math.hypot(lx / sq, ly);
          if (d > rr || d < rr - th / (Math.abs(Math.cos(a)) * sq + Math.abs(Math.sin(a)))) return;
          if (k > 0 && Math.abs(Math.sin(a * 2.5 + ph)) < gap) return;
          out.c = k === 0 ? (d < rr * 0.5 ? WHITE : d < rr * 0.82 ? C[4] : C[3]) : d > rr - 0.8 && k < 3 ? C[5] : at([0, C[4], C[4], C[3], C[2], C[2]], k);
          out.a = al;
        });
      }
    },
  };
}

// What feet, falls and bodies raise from a stage's floor, by what the floor is made of. Near-white, tinted by the
// view to the stage. shape "billow": dry sand, a low rolling cloud and hopping grains; "powder": snow, a taller
// plume and flakes that hang; "grit": bare stone, thin dust and chips that tick off the floor; "splash": wet stone
// under rain, a crown of drops and a ring on the water; "soft": moss and roots, a dull puff and a few torn leaves.
// act "land", "slam" (a hard fall or a body), "jump" (a push-off), "dash" (behind a right-facing fighter's heel).
// The floor is y = 0; nothing is drawn under it. Lumps lit from the top left as pixelfx's dust is (MIT).
import { Particles, P, Rng, TAU, hex, fbm } from "pixelfx-core";

export const meta = {
  name: "Relic Brawl ground dust",
  size: [200, 80],
  origin: [100, 64],
  duration: 0.8,
  loop: false,
  fps: 30,
  bg: "none",
  options: { shape: "billow", act: "land", seed: 1 },
};
const LIGHT = hex("#ffffff"), BODY = hex("#d6d6d6"), SHADE = hex("#a4a4a4"), DEEP = hex("#787878");
//          lumps  vx          rise       r0..r1      life          bits  bit kind
const SHAPES = {
  billow: { n: 8, vx: [60, 175], vy: [4, 16], r: [2.4, 5.4], life: [0.3, 0.52], bits: 6 },
  powder: { n: 9, vx: [40, 120], vy: [18, 52], r: [2.2, 4.8], life: [0.38, 0.7], bits: 8 },
  grit: { n: 4, vx: [55, 130], vy: [3, 10], r: [1.8, 3.4], life: [0.2, 0.36], bits: 7 },
  splash: { n: 0, vx: [0, 0], vy: [0, 0], r: [0, 0], life: [0.5, 0.6], bits: 10 },
  soft: { n: 5, vx: [35, 95], vy: [6, 18], r: [2.4, 4.8], life: [0.32, 0.52], bits: 4 },
};
const ACTS = { land: { k: 1, v: 1, r: 1 }, slam: { k: 1.6, v: 1.3, r: 1.25 }, jump: { k: 0.6, v: 0.7, r: 0.85 }, dash: { k: 0.75, v: 1, r: 0.95 } };

export function create(o) {
  const S = SHAPES[o.shape], A = ACTS[o.act], R = new Rng(o.seed * 2654435 + 11), dash = o.act === "dash";
  const side = (i) => (dash ? -1 : i % 2 ? 1 : -1);
  const lumps = Array.from({ length: Math.round(S.n * A.k) }, (_, i) => ({
    x: R.range(-3, 3) + (dash ? -2 : 0), vx: side(i) * R.range(S.vx[0], S.vx[1]) * A.v * (dash && i % 3 === 0 ? 0.4 : 1), vy: -R.range(S.vy[0], S.vy[1]) * (o.act === "jump" ? 1.5 : 1),
    r0: S.r[0] * A.r * R.range(0.8, 1.1), r1: S.r[1] * A.r * R.range(0.8, 1.15), life: R.range(S.life[0], S.life[1]), born: R.range(0, 0.09), ph: R.range(0, TAU),
  }));
  const ps = new Particles({ rng: R, ground: () => 0, sparks: [LIGHT, BODY, SHADE, DEEP] });
  const drops = [];
  const nb = Math.round(S.bits * A.k);
  for (let i = 0; i < nb; i++) {
    const s = side(i);
    if (o.shape === "powder" || o.shape === "soft") {
      ps.spawn(P.FLAKE, R.range(-6, 6), -R.range(1, 5), s * R.range(30, 90) * A.v, -R.range(40, 110) * (o.shape === "soft" ? 0.7 : 1), R.range(0.4, 0.7), o.shape === "soft" ? R.pick([BODY, SHADE]) : LIGHT, o.shape === "powder" && R.chance(0.3) ? 1.5 : 1, R.range(0, 0.05));
    } else if (o.shape === "splash") {
      const a = -Math.PI / 2 + s * R.range(0.25, 1.05) * (dash ? 1 : 1), v = R.range(95, 190) * A.v;
      drops.push({ vx: Math.cos(a) * v, vy: Math.sin(a) * v, c: R.pick([LIGHT, LIGHT, BODY]), born: R.range(0, 0.04) });
    } else {
      ps.spawn(P.GRIT, R.range(-4, 4), -1, s * R.range(50, 150) * A.v, -R.range(60, 150) * A.v, R.range(0.3, 0.5), R.pick(o.shape === "grit" ? [LIGHT, BODY, SHADE] : [BODY, SHADE]), o.shape === "grit" && i < 2 ? 2 : 1);
    }
  }
  let t = 0;
  const G = 620;
  return {
    update(dt) { t += dt; ps.update(dt); },
    draw(p) {
      // one low cloud of lumps: out along the floor, slowing, swelling, then eaten by noise from the edge in. Lit along
      // its top rim only, never lump by lump: shaded balls in a row read as pebbles
      const live = lumps.filter((l) => t >= l.born && t < l.born + l.life).map((l) => {
        const age = t - l.born, u = age / l.life, f = (1 - Math.exp(-3.2 * age)) / 3.2;
        return { x: l.x + l.vx * f, y: l.vy * f - 1, r: (l.r0 + (l.r1 - l.r0) * Math.min(1, u / 0.35)) * 1.15, eat: u < 0.2 ? 0.05 : 0.05 + 0.8 * (u - 0.2) };
      });
      const there = (x, y) => {
        const n = fbm(x * 0.24 + 90, y * 0.4 + 90, o.seed * 17 + 3, 2) * 0.4;
        return y < 0 && live.some((l) => {
          const f = 1 - Math.hypot(x + 0.5 - l.x, (y + 0.5 - l.y) * 1.2) / l.r;
          return f > 0 && f + n > l.eat;
        });
      };
      for (let y = -40; y < 0; y++) for (let x = -98; x < 98; x++)
        if (there(x, y)) p.dot(x, y, !there(x, y - 2) ? LIGHT : y > -2 ? SHADE : BODY);
      if (o.shape === "splash") {
        // drops thrown up in a crown, each a short streak along its fall, and one ring (a slam: two) on the water
        for (const d of drops) {
          const age = t - d.born;
          if (age < 0) continue;
          const x = d.vx * age, y = d.vy * age + 0.5 * G * age * age - 1;
          if (y > -0.5) continue;
          const vy = d.vy + G * age, sp = Math.hypot(d.vx, vy) || 1;
          p.dot(x, y, d.c);
          p.dot(x - (d.vx / sp) * 1.2, y - (vy / sp) * 1.2, BODY, 0.9);
          if (sp > 150) p.dot(x - (d.vx / sp) * 2.4, y - (vy / sp) * 2.4, SHADE, 0.7);
        }
        for (const [t0, big] of o.act === "slam" ? [[0, 1], [0.1, 0.7]] : [[0, 1]]) {
          const age = t - t0, life = 0.42;
          if (age < 0 || age > life) continue;
          const u = age / life, rx = (5 + 24 * Math.sqrt(u)) * A.r * big * (dash ? 0.7 : 1), ry = Math.max(1, rx * 0.14), cx = dash ? -rx * 0.5 : 0;
          // whole pieces of a ring that shorten as it widens: thinned by alpha it was a dotted oval, a marker on the floor
          for (let a = 0; a < TAU; a += 0.5 / rx)
            if (Math.abs(Math.sin(a * 1.5 + o.seed)) > u * 0.95) p.dot(cx + Math.cos(a) * rx, Math.sin(a) * ry, Math.sin(a) < 0 ? SHADE : BODY);
        }
      }
      ps.draw(p);
    },
  };
}

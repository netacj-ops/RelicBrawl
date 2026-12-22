// What a blow knocks loose, thrown along it: sparks that streak, slow and fall, and from a heavy blow a few chips.
// Greys, tinted by the view to the weapon's metal. `aim` is the blow's direction (radians, y down), `amount` 0..3.
// The spark and chip physics are pixelfx's Particles (MIT; adapted there from Sprite Fusion's impact, Hugo Duprez).
import { Particles, P, Rng, hex } from "pixelfx-core";

export const meta = {
  name: "Relic Brawl hit spray",
  size: [300, 260],
  origin: [150, 120],
  duration: 0.5,
  loop: false,
  fps: 30,
  bg: "none",
  options: { aim: 0, amount: 1, seed: 1 },
};
const N = [3, 5, 8, 12], CH = [0, 0, 3, 5], V = [[80, 170], [110, 220], [140, 270], [160, 320]], LIFE = [[0.12, 0.2], [0.14, 0.24], [0.16, 0.28], [0.18, 0.32]];

export function create(o) {
  const R = new Rng(o.seed * 7919 + 13), A = o.aim, m = o.amount;
  const ps = new Particles({ rng: R, sparks: ["#ffffff", "#ececec", "#c4c4c4", "#8c8c8c"] });
  for (let i = 0; i < N[m]; i++) {
    const a = A + R.range(-0.3, 0.3), v = R.range(V[m][0], V[m][1]), b = R.range(1, 4 + m * 3);  // a narrow stream from along the blow, no star round one point
    ps.spawn(P.SPARK, Math.cos(A) * b, Math.sin(A) * b, Math.cos(a) * v, Math.sin(a) * v - 30, R.range(LIFE[m][0], LIFE[m][1]), "#ffffff", 1, i > N[m] - 3 ? R.range(0.01, 0.04) : 0);
  }
  for (let i = 0; i < CH[m]; i++) {
    const a = A + R.range(-0.5, 0.5), v = R.range(60, 150);
    ps.spawn(P.GRIT, 0, 0, Math.cos(a) * v, Math.sin(a) * v - R.range(30, 70), R.range(0.2, 0.3), R.pick(["#ffffff", "#d8d8d8", "#b0b0b0"]), i === 0 ? 2 : 1);
  }
  // the first drawing is empty: it is the one that rests while the foe is frozen, and the sparks fly as he does (held
  // still they were a solid bar across the mark)
  let t = 0;
  return { update(dt) { if (t > 0) ps.update(dt); t += dt; }, draw(p) { if (t > 0) ps.draw(p); } };
}

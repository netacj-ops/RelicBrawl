#!/usr/bin/env node
// pfx_frames.mjs <out dir>: the pixelfx frames build_maps6.py cuts its mist, cloud, motes and embers from (weather/fog and weather/fireflies),
// and gusts.py its birds, breaking waves and driving rain (critters/bird, water/wave-crash, weather/storm;
// https://github.com/patch-gg/pixelfx, MIT), each alone on transparency. PIXELFX_DIR is the checkout; nothing is written into it.
import { writeFileSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const PFX = process.env.PIXELFX_DIR ?? "C:/Users/netac/pixelfx", out = process.argv[2];
const lib = (f) => import(pathToFileURL(join(PFX, f)).href);
const { renderFrames } = await lib("tools/lib/fxlib.mjs"), { encodePNG } = await lib("tools/lib/png.mjs");
const night = Array(6).fill("#000000");
const soft = ["#808080", "#888888", "#909090", "#9a9a9a", "#a6a6a6", "#b2b2b2", "#bcbcbc", "#c4c4c4"];  // its crests a shade over its body, no bright lines
const sea = ["#3d6e78", "#4b7f88", "#5f959c", "#78aab0", "#93c0c4", "#b4d9da", "#d3efee", "#ecfaf8"];
const plume = ["#3f6b74", "#4a7780", "#54828a", "#648f96", "#87adb1", "#a5c6c8", "#bcd8d8"];
// name, effect, options, how many frames (0: every one), frames a second, only what it draws in front (the storm without its sky)
const JOBS = [["fog", "weather/fog", { palette: soft }, 1, 4], ["flies", "weather/fireflies", { grass: night }, 4, 4],
  ["gull", "critters/bird", { palette: plume, breast: plume.slice(2, 6) }, 0, 10], ["wave", "water/wave-crash", { palette: sea }, 0, 15],
  ["storm", "weather/storm", {}, 0, 1, true],
  ["leaves", "weather/falling-leaves", {}, 6, 4], ["blaze", "fire/brazier", {}, 0, 12]];  // Malbork's blown leaves and the fire in its basket
// the title's drops where they land: four crowns on stone, then four rings on water, one beside the other (weather/rain's crown, water/ripples' ring)
const { clip, crown } = await lib("src/fx/weather/_lib.js"), { ring } = await lib("src/fx/water/_lib.js"), { hex } = await lib("src/core/index.js");
const pale = Array(8).fill(hex("#d8d8d8")), lit = { white: hex("#ffffff"), hot: hex("#e8e8e8"), cool: hex("#b0b0b0") };
const drops = { meta: { size: [128, 16], origin: [0, 12], duration: 0.4, fps: 30, options: {} }, draw(p, t) {
  const q = clip(p, { size: [128, 16], origin: [0, 12] });
  for (let k = 0; k < 4; k++) crown(q, 8 + 16 * k, 0, t, 0.4 + 0.2 * k, lit, (k + 1) / 7), ring(q, 72 + 16 * k, 0, 1 + (4 + k * 0.7) * Math.sqrt(t / 0.4), 0.34, 1.1 - t / 0.44, pale, { n: 1, seed: k + 1 });
} };
JOBS.push(["drops", null, {}, 0, 30]);
mkdirSync(out, { recursive: true });
for (const [name, id, opts, some, fps, front] of JOBS) {
  const all = id ? await lib(`src/fx/${id}.js`) : drops, mod = front ? { ...all, drawBack: undefined } : all;
  const r = renderFrames({ id, mod, meta: mod.meta }, { bg: "none", actor: false, options: opts, margin: 0, fps }), count = some || r.n;
  for (let k = 0; k < count; k++) writeFileSync(join(out, `${name}_${k}.png`), encodePNG(r.w, r.h, r.frames[Math.floor((k * r.n) / count)].clear));
  console.log(name, r.w, r.h, r.n);
}

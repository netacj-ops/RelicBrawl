#!/usr/bin/env node
// pfx_frames.mjs <out dir>: the pixelfx frames build_maps6.py cuts its mist, cloud, motes and embers from (weather/fog and weather/fireflies,
// https://github.com/patch-gg/pixelfx, MIT), each alone on transparency. PIXELFX_DIR is the checkout; nothing is written into it.
import { writeFileSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const PFX = process.env.PIXELFX_DIR ?? "C:/Users/netac/pixelfx", out = process.argv[2];
const lib = (f) => import(pathToFileURL(join(PFX, f)).href);
const { renderFrames } = await lib("tools/lib/fxlib.mjs"), { encodePNG } = await lib("tools/lib/png.mjs");
const night = Array(6).fill("#000000");
const soft = ["#808080", "#888888", "#909090", "#9a9a9a", "#a6a6a6", "#b2b2b2", "#bcbcbc", "#c4c4c4"];  // its crests a shade over its body, no bright lines
const JOBS = [["fog", "weather/fog", { palette: soft }, 1], ["flies", "weather/fireflies", { grass: night }, 4]];
mkdirSync(out, { recursive: true });
for (const [name, id, opts, count] of JOBS) {
  const mod = await lib(`src/fx/${id}.js`);
  const r = renderFrames({ id, mod, meta: mod.meta }, { bg: "none", actor: false, options: opts, margin: 0, fps: 4 });
  for (let k = 0; k < count; k++) writeFileSync(join(out, `${name}_${k}.png`), encodePNG(r.w, r.h, r.frames[Math.floor((k * r.n) / count)].clear));
  console.log(name, r.w, r.h, r.n);
}

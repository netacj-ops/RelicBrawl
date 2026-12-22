#!/usr/bin/env node
// render.mjs <jobs.json>: renders this folder's own pixelfx effects (fx/*.js, written on pixelfx's core as its skill
// intends) alone on transparency. jobs: [{fx: "cut", out: "<dir>", opts: {...}}]; each out gets frames/NNNN.png and
// meta.json {w, h, origin, n, fps}. PIXELFX_DIR is the pixelfx checkout (https://github.com/patch-gg/pixelfx, MIT);
// nothing is written into it. The effect files import "pixelfx-core", resolved here to the checkout's src/core.
import { readFileSync, writeFileSync, mkdirSync, rmSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { tmpdir } from "node:os";

const HERE = dirname(fileURLToPath(import.meta.url));
const PFX = process.env.PIXELFX_DIR ?? "C:/Users/netac/pixelfx";
const core = pathToFileURL(join(PFX, "src/core/index.js")).href;
const { renderFrames } = await import(pathToFileURL(join(PFX, "tools/lib/fxlib.mjs")).href);
const { encodePNG } = await import(pathToFileURL(join(PFX, "tools/lib/png.mjs")).href);
const tmp = join(tmpdir(), `rb_dynfx_${process.pid}`);
mkdirSync(tmp, { recursive: true });
const mods = {};
async function load(name) {
  if (!mods[name]) {
    const file = join(tmp, name + ".mjs");
    writeFileSync(file, readFileSync(join(HERE, "fx", name + ".js"), "utf8").replaceAll('"pixelfx-core"', JSON.stringify(core)));
    const mod = await import(pathToFileURL(file).href);
    mods[name] = { id: name, mod: { ...mod, meta: { fps: 30, bg: "none", loop: false, tags: [], ...mod.meta } } };
    mods[name].meta = mods[name].mod.meta;
  }
  return mods[name];
}
const jobs = JSON.parse(readFileSync(process.argv[2], "utf8"));
for (const j of jobs) {
  const fx = await load(j.fx);
  const r = renderFrames(fx, { bg: "none", actor: false, seed: j.opts?.seed, options: j.opts, margin: 0 });
  mkdirSync(join(j.out, "frames"), { recursive: true });
  r.frames.forEach((f, i) => writeFileSync(join(j.out, "frames", String(i).padStart(4, "0") + ".png"), encodePNG(r.w, r.h, f.clear)));
  writeFileSync(join(j.out, "meta.json"), JSON.stringify({ w: r.w, h: r.h, origin: fx.meta.origin, n: r.n, fps: r.fps }));
}
rmSync(tmp, { recursive: true, force: true });
console.log(`rendered ${jobs.length}`);

import { spawn } from "node:child_process";
const [url, name, count] = process.argv.slice(2), port = 9400 + Math.floor(Math.random() * 500);
const b = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--remote-debugging-port=" + port,
  "--window-size=960,540", ...(name.endsWith("-60") ? [] : ["--disable-frame-rate-limit", "--disable-gpu-vsync"]), "--user-data-dir=/tmp/edge" + port, "--autoplay-policy=no-user-gesture-required", "--no-first-run", "--disable-extensions", "about:blank"]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let page;
for (let i = 0; i < 100 && !page; i++) { await sleep(500); try { page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === "page"); } catch {} }
const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
let id = 0, part = "", rounds = 0; const waiting = new Map();
const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
const done = (code) => { b.kill(); process.exit(code); };
async function stop() {
  if (count) {
    const v = (await call("Runtime.evaluate", { expression: "(() => { const r = JSON.stringify([window.glPictures, window.glSeen]); window.glSeen = {}; window.glPictures = 0; return r; })()", returnByValue: true })).result?.value;
    if (part && v) { const [n, seen] = JSON.parse(v), all = Object.entries(seen);
      console.log(`GL ${name} ${part} ${rounds}: ${n} pictures; calls a picture: ` + all.sort((x, y) => y[1][0] - x[1][0]).slice(0, 30).map(([k, c]) => `${k} ${(c[0] / n).toFixed(1)}`).join(" | "));
      console.log(`GL ${name} ${part} ${rounds}: ms in all: ` + all.sort((x, y) => y[1][1] - x[1][1]).slice(0, 12).map(([k, c]) => `${k} ${c[1].toFixed(0)}`).join(" | ")); }
  }
  if (!part) return;
  const { profile: p } = await call("Profiler.stop"), self = new Map(), who = new Map(p.nodes.map((n) => [n.id, n.callFrame]));
  let all = 0;
  p.samples.forEach((s, k) => { const c = who.get(s), key = `${c.functionName || "?"} ${c.url.split("/").pop().split("?")[0]}:${c.url.startsWith("wasm") || c.url.includes("wasm") ? c.functionName ? "" : c.columnNumber : c.lineNumber + ":" + c.columnNumber}`, t = p.timeDeltas[k] / 1000; all += t; self.set(key, (self.get(key) || 0) + t); });
  console.log(`CPU ${name} ${part} ${rounds}: ${all.toFixed(0)} ms: ` + [...self].sort((x, y) => y[1] - x[1]).slice(0, 22).map(([k, t]) => `${k} ${t.toFixed(0)}`).join(" | "));
}
ws.onmessage = async (e) => {
  const m = JSON.parse(e.data);
  if (m.id) { waiting.get(m.id)?.(m.result || {}); waiting.delete(m.id); return; }
  if (m.method === "Runtime.exceptionThrown") console.log("UNCAUGHT", JSON.stringify(m.params.exceptionDetails).slice(0, 400));
  if (m.method === "Log.entryAdded") console.log("LOG", m.params.entry.level, m.params.entry.text.slice(0, 300));
  if (m.method !== "Runtime.consoleAPICalled") return;
  const text = m.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
  if (/^PROBE|ERROR|error/.test(text)) console.log(name, text.slice(0, 700));
  const mark = text.match(/^PROBE (start|fight|end)$/);
  if (mark) { const was = mark[1]; await stop(); if (was === "end") done(0);
    if (was === "fight") { const shot = await call("Page.captureScreenshot", { format: "png" }); (await import("node:fs")).writeFileSync(`r/${name}_${rounds}.png`, Buffer.from(shot.data, "base64")); } part = was; if (was === "start") rounds++; await call("Profiler.start"); }
};
await call("Runtime.enable"); await call("Log.enable"); await call("Profiler.enable"); await call("Profiler.setSamplingInterval", { interval: 1000 });
if (count) {
  await call("Page.enable");
  await call("Page.addScriptToEvaluateOnNewDocument", { source: `(() => {
    const p = WebGL2RenderingContext.prototype; window.glSeen = {}; window.glPictures = 0;
    const tick = () => { window.glPictures++; requestAnimationFrame(tick); }; requestAnimationFrame(tick);
    for (const k of Object.getOwnPropertyNames(p)) {
      const d = Object.getOwnPropertyDescriptor(p, k); if (typeof d.value !== "function" || k === "constructor") continue;
      const f = d.value; p[k] = function (...a) { const t = performance.now(), r = f.apply(this, a), n = /^get/.test(k) ? k + " " + (typeof a[0] === "number" ? "0x" + a[0].toString(16) : typeof a[1] === "number" ? "0x" + a[1].toString(16) : "") : k, s = window.glSeen[n] || (window.glSeen[n] = [0, 0]); s[0]++; s[1] += performance.now() - t; return r; };
    }
  })()` });
}
await call("Page.navigate", { url });
setTimeout(() => { console.log(name, "TIME IS UP"); done(1); }, 400000);

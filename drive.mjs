// node drive.mjs <url> <name>: one page, muted; prints its words, records the processor from each opening to its close
import { spawn } from "node:child_process"; import { mkdtempSync, writeFileSync } from "node:fs"; import { tmpdir } from "node:os"; import { join } from "node:path";
const [url, name] = process.argv.slice(2), port = 9333, profile = mkdtempSync(join(tmpdir(), "e-"));
const b = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--remote-debugging-port=" + port, "--window-size=1296,820", "--user-data-dir=" + profile, "--autoplay-policy=no-user-gesture-required", "--no-first-run", "--disable-extensions", "about:blank"]);
let v; for (let i = 0; i < 60 && !v; i++) { await new Promise(r => setTimeout(r, 500)); v = await fetch(`http://127.0.0.1:${port}/json/version`).then(r => r.json()).catch(() => null); }
const ws = new WebSocket(v.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let id = 0; const w = new Map(); const call = (method, params = {}, sessionId) => new Promise(r => { w.set(++id, r); ws.send(JSON.stringify({ id, method, params, sessionId })); });
let ended; const end = new Promise(r => ended = r);
let sid;
const word = async (t) => {
  console.log(t); let m;
  if (m = t.match(/^PROBE open (\d+)/)) { await call("Profiler.start", {}, sid); await call("Runtime.evaluate", { expression: "window._go=1" }, sid); }
  if (m = t.match(/^PROBE close (\d+)/)) { const { profile: p } = await call("Profiler.stop", {}, sid); look(p, m[1]); }
  if (t.startsWith("PROBE end")) ended();
};
const look = (p, no) => {
  const by = new Map(), f = new Map(p.nodes.map(n => [n.id, n.callFrame.functionName || "(anon)"])); let all = 0;
  p.samples.forEach((s, i) => { const d = p.timeDeltas[i], k = f.get(s); by.set(k, (by.get(k) || 0) + d); all += d; });
  console.log(`PROFILE ${no} ${(all / 1000).toFixed(0)} ms: ` + [...by].sort((a, b) => b[1] - a[1]).slice(0, 40).map(([k, d]) => `${k} ${(d / 1000).toFixed(0)}`).join(", "));
};
ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id) { w.get(m.id)?.(m.result ?? m); w.delete(m.id); }
  if (m.method === "Runtime.consoleAPICalled") word(m.params.args.map(a => a.value ?? a.description ?? "").join(" ")).catch(console.error);
  if (m.method === "Runtime.exceptionThrown") console.log("PAGE ERROR", JSON.stringify(m.params.exceptionDetails).slice(0, 400)); };
const { targetId } = await call("Target.createTarget", { url: "about:blank" }); const { sessionId } = await call("Target.attachToTarget", { targetId, flatten: true }); sid = sessionId;
await call("Runtime.enable", {}, sessionId); await call("Page.enable", {}, sessionId); await call("Profiler.enable", {}, sessionId); await call("Profiler.setSamplingInterval", { interval: 500 }, sessionId);
const spy = `(() => { const G = WebGL2RenderingContext.prototype; let c = new Map(), stacks = new Map();
  for (const f of ["getParameter","checkFramebufferStatus","getError","readPixels","getBufferSubData","finish","fenceSync","clientWaitSync","getProgramParameter","getShaderParameter","getUniformLocation","getActiveUniform","isEnabled","getFramebufferAttachmentParameter","texImage2D","texSubImage2D","bufferData","bufferSubData","createFramebuffer","createTexture","createBuffer","createVertexArray","linkProgram","drawArrays","drawElements","drawArraysInstanced","drawElementsInstanced","bindFramebuffer","useProgram","blitFramebuffer","clear"]) {
    const old = G[f]; if (!old) continue;
    G[f] = function (...a) { const t = performance.now(), r = old.apply(this, a), d = performance.now() - t, k = f === "getParameter" ? f + " 0x" + a[0].toString(16) : f, x = c.get(k) || [0, 0, 0]; x[0]++; x[1] += d; x[2] = Math.max(x[2], d); c.set(k, x);
      if (f === "getParameter" || f === "checkFramebufferStatus") { const s = new Error().stack.split("\\n").slice(2, 9).map(l => (l.match(/wasm-function\\[\\d+\\]/) || [l.trim().slice(0, 40)])[0]).join("<"); stacks.set(k + " " + s, (stacks.get(k + " " + s) || 0) + 1); } return r; }; }
  window._look = (name) => { console.log("GL " + name + ": " + [...c].sort((a, b) => b[1][1] - a[1][1]).map(([k, x]) => k + " n" + x[0] + " " + x[1].toFixed(1) + "ms max" + x[2].toFixed(1)).join(", ")); for (const [s, n] of stacks) console.log("GLSTACK " + name + " " + n + " " + s); c = new Map(); stacks = new Map(); }; })()`;
await call("Page.addScriptToEvaluateOnNewDocument", { source: spy }, sessionId);
await call("Page.navigate", { url }, sessionId);
await Promise.race([end, new Promise(r => setTimeout(r, 420000)).then(() => console.log("no end after 7 min"))]);
b.kill(); process.exit(0);

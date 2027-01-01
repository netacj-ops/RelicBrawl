// node drive.mjs <url>: one page, muted; prints its words, each picture's page clock, and what the page asked of WebGL and of the sound in it
import { spawn } from "node:child_process"; import { mkdtempSync } from "node:fs"; import { tmpdir } from "node:os"; import { join } from "node:path";
const url = process.argv[2]; let b, v, port = 9333;
for (let turn = 0; turn < 3 && !v; turn++) {
  b?.kill(); port++; b = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--remote-debugging-port=" + port, "--user-data-dir=" + mkdtempSync(join(tmpdir(), "e-")), "--autoplay-policy=no-user-gesture-required", "--no-first-run", "--disable-extensions", "about:blank"]);
  for (let i = 0; i < 60 && !v; i++) { await new Promise(r => setTimeout(r, 500)); v = await fetch(`http://127.0.0.1:${port}/json/version`).then(r => r.json()).catch(() => null); } }
const ws = new WebSocket(v.webSocketDebuggerUrl); let id = 0, ended; const w = new Map(), end = new Promise(r => ended = r);
const call = (method, params = {}, sessionId) => new Promise(r => { w.set(++id, r); ws.send(JSON.stringify({ id, method, params, sessionId })); });
ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id) { w.get(m.id)?.(m.result ?? m); w.delete(m.id); }
  if (m.method === "Runtime.consoleAPICalled") { const t = m.params.args.map(a => a.value ?? a.description ?? "").join(" "); console.log(t); if (t.startsWith("PROBE end")) ended(); }
  if (m.method === "Runtime.exceptionThrown") console.log("PAGE ERROR", JSON.stringify(m.params.exceptionDetails).slice(0, 400)); };
await new Promise(r => ws.onopen = r);
const { targetId } = await call("Target.createTarget", { url: "about:blank" }); const { sessionId } = await call("Target.attachToTarget", { targetId, flatten: true });
await call("Runtime.enable", {}, sessionId); await call("Page.enable", {}, sessionId); await call("Emulation.setDeviceMetricsOverride", { width: 960, height: 540, deviceScaleFactor: 1, mobile: false }, sessionId);
const spy = `(() => { let pics = null, name = "", cur = null; const now = () => performance.now();
  const note = (k, d, n = 1, much = 0) => { if (!cur) return; const x = cur.w[k] || (cur.w[k] = [0, 0, 0]); x[0] += n; x[1] += d; x[2] += much; };
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (f) => raf((t) => { const c = cur = { at: now(), t, w: {}, l: [] }; try { f(t); } finally { c.d = now() - c.at; if (pics) pics.push(c); cur = null; } });
  window._m = (k) => { if (cur) cur.k = k; }; window._open = (n) => { name = n; pics = []; };
  window._close = () => { const p = pics; pics = null; let was = 0; for (const c of p) { const w = {}; for (const k in c.w) if (c.w[k][1] >= 0.05 || c.w[k][2] || /link/.test(k)) w[k] = c.w[k].map(x => +x.toFixed(2)); console.log("PIC " + name + " " + c.k + " " + JSON.stringify({ gap: was ? +(c.t - was).toFixed(1) : 0, d: +c.d.toFixed(2), w })); was = c.t; for (const l of c.l) console.log("LINK " + name + " " + c.k + " " + l); } };
  const G = WebGL2RenderingContext.prototype, size = (a) => { const x = a.find(y => y && typeof y === "object" && y.byteLength); return x ? x.byteLength / 1e6 : typeof a[1] === "number" && a.length === 3 ? a[1] / 1e6 : 0; };
  for (const f of Object.getOwnPropertyNames(G)) { let old; try { old = G[f]; } catch { continue; } if (typeof old !== "function") continue;
    const wait = /^(getParameter|checkFramebufferStatus|getError|readPixels|getBufferSubData|finish|flush|clientWaitSync|getSyncParameter)$/.test(f), build = /^(compileShader|linkProgram|getProgramParameter|getShaderParameter|getProgramInfoLog|getUniformLocation|getUniformBlockIndex|shaderSource|getActive)/.test(f), up = /^(tex|compressedTex|buffer|copyTex|generateMipmap)/.test(f) && !/Parameter/.test(f), make = /^create/.test(f);
    const k = wait ? "wait" : build ? "link" : f.startsWith("buffer") ? "buffer" : up ? "picture" : make ? f : "draw";
    G[f] = function (...a) { const t = now(), r = old.apply(this, a); note(k, now() - t, f === "linkProgram" || k !== "link" ? 1 : 0, up ? size(a) : 0); return r; }; }
  const src = new WeakMap(), all = new WeakMap(), S = G.shaderSource, A = G.attachShader, L = G.linkProgram;
  G.shaderSource = function (s, t) { src.set(s, t); return S.call(this, s, t); }; G.attachShader = function (p, s) { all.set(p, (all.get(p) || "") + "\\n" + src.get(s)); return A.call(this, p, s); };
  G.linkProgram = function (p) { if (cur) { const t = all.get(p) || ""; cur.l.push([...new Set(t.match(/#define [A-Z_0-9]+(?= *\\n)/g) || [])].map(x => x.slice(8)).join(" ").slice(0, 500) + " | " + [...new Set(t.match(/\\bm_[a-z_0-9]+/g) || [])].slice(0, 12).join(" ")); } return L.call(this, p); };
  for (const [C, fs] of [[window.BaseAudioContext, ["createBuffer", "createBufferSource", "decodeAudioData"]], [window.AudioBuffer, ["copyToChannel", "getChannelData"]], [window.AudioBufferSourceNode, ["start"]], [window.AudioNode, ["connect"]]]) for (const f of fs) { const o = C.prototype[f]; C.prototype[f] = function (...a) { const t = now(), r = o.apply(this, a); note("sound." + f, now() - t); return r; }; }
})()`;
await call("Page.addScriptToEvaluateOnNewDocument", { source: spy }, sessionId); await call("Page.navigate", { url }, sessionId);
await Promise.race([end, new Promise(r => setTimeout(r, 400000)).then(() => console.log("no end after 400 s"))]);
b.kill(); process.exit(0);

import { spawn } from "node:child_process";
import { mkdtempSync, rmSync, mkdirSync } from "node:fs";
import { join } from "node:path";
const url = process.argv[2];
const out = process.argv[3], mode = process.argv[4]; const W = 960, H = 540;
const dir = "D:/RelicBrawl-work/scratch/edge-profiles";
mkdirSync(dir, { recursive: true });
const profile = mkdtempSync(join(dir, "probe-"));
const port = 9900 + Math.floor(Math.random() * 90);
const edge = spawn(process.env.CHROME ? "C:/Program Files/Google/Chrome/Application/chrome.exe" : "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe", ["--headless=new",
  "--remote-debugging-port=" + port, "--window-size=980,600", "--user-data-dir=" + profile,
  ...(process.env.LOCKED ? [] : ["--autoplay-policy=no-user-gesture-required"]), ...(process.env.GPU ? ["--use-angle=d3d11", "--ignore-gpu-blocklist"] : []), "--no-first-run", "--disable-extensions",
  "--disable-renderer-backgrounding", "--disable-background-timer-throttling", "about:blank"]);
process.on("exit", () => { try { edge.kill(); } catch {} try { rmSync(profile, { recursive: true, force: true, maxRetries: 20, retryDelay: 250 }); } catch {} });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let v;
for (let i = 0; i < 40 && !v; i++) { await sleep(500); try { v = await (await fetch(`http://127.0.0.1:${port}/json/version`)).json(); } catch {} }
const ws = new WebSocket(v.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0; const waiting = new Map(); const errors = [];
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m.result || {}); waiting.delete(m.id); }
  if (m.method === "Runtime.consoleAPICalled" && ["error", "warning"].includes(m.params.type))
    errors.push(m.params.type + ": " + m.params.args.map((a) => a.value ?? a.description ?? "").join(" ").slice(0, 200));
  if (m.method === "Runtime.exceptionThrown") errors.push("exception: " + JSON.stringify(m.params.exceptionDetails).slice(0, 200));
};
const call = (method, params = {}, sessionId) => new Promise((r) => { waiting.set(++id, r); ws.send(JSON.stringify({ id, method, params, sessionId })); });
import { writeFileSync } from "node:fs";
mkdirSync(out, { recursive: true });
const logs = [];
ws.addEventListener("message", (e) => { const m = JSON.parse(e.data); if (m.method === "Runtime.consoleAPICalled") logs.push(m.params.args.map((a) => a.value ?? a.description ?? "").join(" ")); });
// Times every animation-frame callback (the game's own work a frame) and the gap between frames.
const spy = `(() => { const L = ${Number(process.env.LAG || 0)}; if (!L) return; const P = RTCDataChannel.prototype, s = P.send; P.send = function (d) { const c = typeof d === "string" ? d : d.slice(0); const now = performance.now(); let at = now + L + Math.random() * L * 0.6; if (this.ordered) at = this.__at = Math.max(at, this.__at || 0); window.__lagged = (window.__lagged || 0) + 1; setTimeout(() => { try { s.call(this, c); } catch {} }, at - now); }; })();` + (process.env.FAKE ? `window.__pad = { index: 0, id: "Fake (STANDARD GAMEPAD)", mapping: "standard", connected: true, timestamp: 1, axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, touched: false, value: 0 })), on: false };
  window.__reads = []; navigator.getGamepads = () => { window.__reads.push(performance.now()); if (window.__reads.length > 3000) window.__reads.splice(0, 1500); return window.__pad.on ? [window.__pad] : []; };
  for (const n of ["gamepadconnected", "gamepaddisconnected"]) window.addEventListener(n, (e) => { if (!e.fake) e.stopImmediatePropagation(); }, true);
  window.__plug = () => { const p = window.__pad; p.on = true; const e = new Event("gamepadconnected"); e.fake = true; e.gamepad = p; window.dispatchEvent(e); };
  window.__btn = (i, v) => { const p = window.__pad; p.buttons[i] = { pressed: !!v, touched: !!v, value: v }; p.timestamp = performance.now(); window.__mark && v && window.__mark(); };
  window.__stick = (x, y) => { const p = window.__pad; p.axes = [x, y, 0, 0]; p.timestamp = performance.now(); window.__mark && (x || y) && window.__mark(); };` : process.env.NOPAD ? `navigator.getGamepads = () => []; for (const n of ["gamepadconnected", "gamepaddisconnected"]) window.addEventListener(n, (e) => e.stopImmediatePropagation(), true);` : "") + `(() => { window.__f = []; const raf = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = (cb) => raf((t) => { const a = performance.now(); cb(t); window.__f.push([a, performance.now() - a]); }); })()
  ;(() => { window.__s = []; window.__rec = null; const N = AudioNode.prototype, cn = N.connect, taps = new WeakMap();
  const src = "registerProcessor('tap', class extends AudioWorkletProcessor { constructor(){super();this.b=[new Float32Array(4096),new Float32Array(4096)];this.n=0;} process(i,o){const a=i[0]; for(let c=0;c<2;c++){const x=a.length?(a[c]||a[0]):null; for(let k=0;k<128;k++) this.b[c][this.n+k]=x?x[k]:0;} if(!this.n)this.t=currentTime; this.n+=128; if(this.n>=4096){this.port.postMessage([this.t,this.b[0].slice(),this.b[1].slice(),(globalThis.__u||[]).splice(0),(globalThis.__d||[]).splice(0)]);this.n=0;} return true;} })";
  const am = AudioWorklet.prototype.addModule; AudioWorklet.prototype.addModule = async function (u, ...r) { if (!/index\\.audio\\.worklet\\.js/.test(u)) return am.call(this, u, ...r); const x = (await (await fetch(u)).text()).replace("// this.port.postMessage('Output buffer has not enough", "(globalThis.__u ||= []).push(currentTime); // ('").replace("if (this.output.data_left() >= chunk) {", "(globalThis.__d ||= []).push(this.output.data_left() / 2 / sampleRate * 1000); if (this.output.data_left() >= chunk) {"); window.__spied = x.includes("globalThis.__u"); return am.call(this, URL.createObjectURL(new Blob([x], { type: "text/javascript" })), ...r); };
  const tapOf = (c) => { if (!taps.has(c)) { const g = c.createGain(); taps.set(c, g); window.__ctx = c; c.audioWorklet.addModule(URL.createObjectURL(new Blob([src], { type: "text/javascript" }))).then(() => { const w = new AudioWorkletNode(c, "tap", { numberOfInputs: 1, numberOfOutputs: 1, channelCount: 2, channelCountMode: "explicit" }); cn.call(g, w); cn.call(w, c.destination); w.port.onmessage = (e) => { if (window.__rec) window.__rec.push(e.data); }; window.__tap = 1; }); } return taps.get(c); };
  N.connect = function (to, ...r) { if (to instanceof AudioDestinationNode && this.context instanceof AudioContext) cn.call(this, tapOf(this.context), ...r); return cn.call(this, to, ...r); };
  const S = AudioBufferSourceNode.prototype, st = S.start; S.start = function (...r) { window.__s.push([Math.round(performance.now()), this.buffer ? +this.buffer.duration.toFixed(3) : -1, +this.context.currentTime.toFixed(3)]); return st.call(this, ...r); }; })()`;
const open = async (u, w = W, h = H) => {
  const { targetId } = await call("Target.createTarget", { url: "about:blank", newWindow: true });
  const { sessionId: s } = await call("Target.attachToTarget", { targetId, flatten: true });
  await call("Runtime.enable", {}, s); await call("Page.enable", {}, s);
  await call("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: 1, mobile: false }, s);
  await call("Page.addScriptToEvaluateOnNewDocument", { source: spy }, s);
  await call("Page.addScriptToEvaluateOnNewDocument", { source: `(() => { let rr; Object.defineProperty(window, "relicReady", { configurable: true, get() { return rr && (() => { window.__ready ||= performance.now(); rr(); }); }, set(f) { rr = f; } }); })()` }, s);
  await call("Page.navigate", { url: u }, s);
  const ev = async (x) => (await call("Runtime.evaluate", { expression: x, returnByValue: true, awaitPromise: true }, s)).result?.value;
  const KEYS = { ShiftLeft: ["ShiftLeft", 16], Enter: ["Enter", 13], ArrowRight: ["ArrowRight", 39], ArrowLeft: ["ArrowLeft", 37], Escape: ["Escape", 27], " ": ["Space", 32], ArrowDown: ["ArrowDown", 40] };
  const down = async (type, k, code, vk) => call("Input.dispatchKeyEvent", { type, key: k, code, windowsVirtualKeyCode: vk, ...(code.startsWith("Numpad") ? { location: 3, isKeypad: true } : {}) }, s);
  const g = { targetId, ev, down, close: () => call("Target.closeTarget", { targetId }), btn: async (type, x, y, button = "left") => call("Input.dispatchMouseEvent", { type, x: x * w / 960, y: y * h / 540, button, clickCount: 1 }, s),
    tap: async (k, code, vk, ms = 100) => { await down("keyDown", k, code, vk); await sleep(ms); await down("keyUp", k, code, vk); await sleep(300); },
    key: async (k) => { const [code, vk] = KEYS[k] || ["Key" + k.toUpperCase(), k.toUpperCase().charCodeAt(0)];
      for (const type of ["keyDown", "keyUp"]) { await call("Input.dispatchKeyEvent", { type, key: k, code, windowsVirtualKeyCode: vk }, s); await sleep(type === "keyDown" ? 100 : 400); } },
    move: async (x, y) => { await call("Input.dispatchMouseEvent", { type: "mouseMoved", x: x * w / 960, y: y * h / 540 }, s); await sleep(300); },
    click: async (x, y) => { await g.move(x, y); for (const type of ["mousePressed", "mouseReleased"]) { await call("Input.dispatchMouseEvent", { type, x: x * w / 960, y: y * h / 540, button: "left", clickCount: 1 }, s); await sleep(120); } await sleep(700); },
    sessionId: s,
    shot: async (n) => { const { data } = await call("Page.captureScreenshot", { format: "png" }, s); writeFileSync(`${out}/${n}.png`, Buffer.from(data, "base64")); },
    frames: async (what, secs = 8) => { await ev("window.__f.length = 0"); await sleep(secs * 1000);
      const f = JSON.parse(await ev("JSON.stringify(window.__f)")); const q = (a, p) => +a.sort((x, y) => x - y)[Math.min(a.length - 1, Math.floor(a.length * p))].toFixed(1);
      const gap = f.slice(1).map((x, i) => x[0] - f[i][0]), work = f.map((x) => x[1]);
      console.log(`FRAMES ${what} ${w}x${h}: ${(f.length / secs).toFixed(1)} fps; gap p50 ${q(gap, .5)} p95 ${q(gap, .95)} p99 ${q(gap, .99)} max ${q(gap, 1)}; work p50 ${q(work, .5)} p95 ${q(work, .95)} max ${q(work, 1)} ms`); } };
  return g;
};
const loaded = async (g) => { let t; for (let i = 0; i < 240 && !(t = await g.ev("window.__ready || 0")); i++) await sleep(500); if (!t) { console.log("NEVER LOADED"); process.exit(1); } console.log("loaded in", (t / 1000).toFixed(1), "s"); await sleep(3500); };
const toSelect = async (g) => { await loaded(g); if (process.env.FAKE) { await g.ev('window.__plug()'); await sleep(500); await g.ev('window.__btn(12, 1)'); await sleep(100); await g.ev('window.__btn(12, 0)'); await sleep(500); } await g.click(480, 510); await sleep(3000); await g.key("Enter"); await sleep(3500); };
const GLAD = [170, 66], RONIN = [232, 66], STAGES = { colosseum: [660, 129], fjord: [844, 129], temple: [660, 235], castle: [844, 235], pyramid: [660, 341], causeway: [844, 341], swamp: [660, 447] };
const K = { a: ["a", "KeyA", 65], d: ["d", "KeyD", 68], w: ["w", "KeyW", 87], s: ["s", "KeyS", 83], space: [" ", "Space", 32], np3: ["3", "Numpad3", 99], left: ["ArrowLeft", "ArrowLeft", 37] };
const dn = (g, k) => g.down("keyDown", ...K[k]), up = (g, k) => g.down("keyUp", ...K[k]);
const hold = async (g, k, ms) => { await dn(g, k); await sleep(ms); await up(g, k); };
const burst = async (g, n, count, gap) => { for (let i = 0; i < count; i++) { await g.shot(`${n}_${String(i).padStart(2, "0")}`); await sleep(gap); } };
const gaps = async (g, what) => console.log("STALL", what, await g.ev("(() => { const f = window.__f, t = f.map(x => x[0]); let m = 0, at = 0, n = 0; for (let i = 1; i < t.length; i++) { const d = t[i] - t[i-1]; if (d > m) { m = d; at = i; } if (d > 100) n++; } return 'frames ' + t.length + ', longest gap ' + Math.round(m) + ' ms, gaps over 100 ms: ' + n; })()"));
const net = () => logs.filter((l) => /NET|desync/i.test(l)).map((l) => l.slice(0, 130));
const two = async (stage, q1 = true) => { const g = await open(url); await toSelect(g); await g.click(297, 427); await g.shot(`${mode}_p2chip`); await g.tap("1", "Numpad1", 97); await g.click(...GLAD); await g.key("Enter"); await sleep(2500); if (q1) { await g.key("q"); await g.key("q"); }
  await g.ev("window.__f.length = 0"); await g.click(...STAGES[stage]); await sleep(1200); await g.shot(`${mode}_versus`); await g.key("Enter"); await sleep(900); await g.shot(`${mode}_start`); await sleep(5200); await gaps(g, "offline match start, " + stage); return g; };
if (mode === "shield") {
  const g = await two("colosseum", false); await g.shot("sh_00_ready");
  await hold(g, "d", 620); await sleep(400); await g.shot("sh_01_close"); await dn(g, "np3"); await burst(g, "sh_02_hold", 3, 60);
  for (let i = 0; i < 3; i++) { await g.btn("mousePressed", 480, 300); await sleep(60); await g.btn("mouseReleased", 480, 300); await burst(g, `sh_03_hit${i}`, 3, 30); await sleep(250); }
  await burst(g, "sh_04_drain", 22, 260); await up(g, "np3"); await g.shot("sh_05_after");
}
if (mode.startsWith("ledge_")) {
  const st = mode.slice(6), g = await two(st, false); await dn(g, "a"); await burst(g, `${mode}_walk`, 1, 0); await sleep(Number(process.env.OFF || 900)); await up(g, "a"); await dn(g, "d"); await burst(g, `${mode}_a_back`, 4, 60); await up(g, "d"); await g.shot(`${mode}_b_hang`); await sleep(300); await g.shot(`${mode}_b_hang2`);
  await hold(g, "w", 80); await burst(g, `${mode}_c_climb`, 5, 120); await sleep(900); await g.shot(`${mode}_d_up`);
  await hold(g, "a", 900); await dn(g, "d"); await sleep(400); await up(g, "d"); await sleep(400); await g.shot(`${mode}_e_hang_again`); await hold(g, "s", 80); await burst(g, `${mode}_f_drop`, 4, 100);
}
if (mode.startsWith("find_")) {
  const st = mode.slice(5), g = await two(st, false);
  for (const off of (process.env.OFFS || "420,480,540,600,660,720").split(",").map(Number)) {
    await dn(g, "a"); await sleep(off); await up(g, "a"); await dn(g, "d"); await sleep(450); await up(g, "d"); await sleep(150); await g.shot(`${mode}_${off}`);
    await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await g.key("Enter"); await sleep(5200); }
}
if (mode.startsWith("grab_")) {
  const st = mode.slice(5), g = await two(st, false), n = (x) => `${mode}_${x}`;
  const go = async () => { await dn(g, "a"); await sleep(Number(process.env.OFF || 270)); await up(g, "a"); await dn(g, "d"); await sleep(450); await up(g, "d"); await sleep(300); };
  await go(); await g.shot(n("1_hang")); await hold(g, "d", 80); await burst(g, n("2_climb"), 3, 100); await sleep(900); await g.shot(n("3_up"));
  await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await g.key("Enter"); await sleep(5200);
  await go(); await g.shot(n("4_hang")); await hold(g, "s", 80); await burst(g, n("5_drop"), 3, 80);
}
if (mode === "menus") {
  const g = await two("colosseum"); await g.key("Escape"); await sleep(700); await g.shot("me_01_pause_esc"); await g.key("Enter"); await sleep(900); await g.shot("me_02_resumed_enter");
  await g.key("Escape"); await sleep(700); await g.click(480, 149); await sleep(700); await g.shot("me_03_resumed_mouse"); await g.key("Escape"); await sleep(700); await g.key("Escape"); await sleep(700); await g.shot("me_04_resumed_esc");
  const lose = async () => { await hold(g, "a", 5000); await sleep(8000); };
  await lose(); await g.shot("me_05_results"); await g.key("Enter"); await sleep(6000); await g.shot("me_06_again_enter"); await lose(); await g.shot("me_07_results"); await g.click(593, 325); await sleep(6000); await g.shot("me_08_after_mouse_again");
  await lose(); await g.shot("me_09_results"); await g.key("Escape"); await sleep(2500); await g.shot("me_10_esc_stage"); await g.key("Escape"); await sleep(2500); await g.shot("me_11_esc_select"); await g.key("Escape"); await sleep(2500); await g.shot("me_12_esc_menu"); await g.key("Escape"); await sleep(2500); await g.shot("me_13_esc_title");
}
const roomCode = async () => { let r; for (let i = 0; i < 80 && !r; i++) { await sleep(500); r = logs.map((l) => l.match(/NET room (\w+)/)).find(Boolean); } return r?.[1]; };
const enterRoom = async (code, w = 960, h = 540) => { const b = await open(url + "?join=" + code, w, h); await loaded(b); await b.key("Enter"); await sleep(600); await b.key("Enter"); await sleep(1000); return b; };
const ready = async (n) => { const t0 = Date.now(); for (let i = 0; i < 120 && !net().some((l) => l.includes(`lobby ${n} players ready`)); i++) await sleep(250); console.log(`lobby ready ${((Date.now() - t0) / 1000).toFixed(1)} s after the last guest pressed Enter`); await sleep(500); };
const say = (w) => console.log(w + ":\n  " + net().slice(-14).join("\n  "));
const save = async (g, file) => { const rate = await g.ev("window.__ctx.sampleRate"); const n = await g.ev("window.__recd = window.__rec, window.__rec = null, window.__recd.length"); if (!n) { console.log("NO AUDIO"); return; }
  const t0 = await g.ev("window.__recd[0][0]"), missing = await g.ev("(() => { let m = 0; for (let i = 1; i < window.__recd.length; i++) if (Math.abs(window.__recd[i][0] - window.__recd[i-1][0] - 4096 / window.__ctx.sampleRate) > 0.002) m++; return m; })()"); const parts = [];
  for (let i = 0; i < n; i += 100) parts.push(Buffer.from(await g.ev(`(() => { const r = window.__recd.slice(${i}, ${i + 100}), f = new Float32Array(r.length * 8192); r.forEach((x, k) => { for (let j = 0; j < 4096; j++) { f[(k * 4096 + j) * 2] = x[1][j]; f[(k * 4096 + j) * 2 + 1] = x[2][j]; } }); const u = new Uint8Array(f.buffer); let s = ""; for (let j = 0; j < u.length; j += 32768) s += String.fromCharCode.apply(null, u.subarray(j, j + 32768)); return btoa(s); })()`), "base64"));
  const d = Buffer.concat(parts), h = Buffer.alloc(44); h.write("RIFF", 0); h.writeUInt32LE(36 + d.length, 4); h.write("WAVEfmt ", 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(3, 20); h.writeUInt16LE(2, 22); h.writeUInt32LE(rate, 24); h.writeUInt32LE(rate * 8, 28); h.writeUInt16LE(8, 32); h.writeUInt16LE(32, 34); h.write("data", 36); h.writeUInt32LE(d.length, 40);
  writeFileSync(`${out}/${file}.wav`, Buffer.concat([h, d])); console.log("WAV", file, rate, "Hz", (d.length / 8 / rate).toFixed(1), "s, ctx start", t0, "missing chunks", missing); };
const at = (g) => g.ev("+window.__ctx.currentTime.toFixed(2)");
const rec = async (g) => { await g.ev("window.__rec = []; window.__f.length = 0; window.__t0 = [performance.now(), window.__ctx.currentTime]"); };
const stalls = async (g) => console.log("STALLS over 120 ms (audio clock, ms):", await g.ev("JSON.stringify(window.__f.slice(1).map((x, i) => [+((window.__f[i][0] - window.__t0[0]) / 1000 + window.__t0[1]).toFixed(2), Math.round(x[0] - window.__f[i][0])]).filter((x) => x[1] > 120))"));
const snap = async (g, n, count, gap = 60) => { for (let i = 0; i < count; i++) { const c = await at(g); await g.shot(n + "_" + String(i).padStart(2, "0")); console.log("SHOT", n, i, c); await sleep(gap); } };
const raw = async (g, x, y, button = "left", ms = 60) => { await g.btn("mousePressed", x, y, button); await sleep(ms); await g.btn("mouseReleased", x, y, button); };
const J = ["k", "KeyK", 75], I = ["i", "KeyI", 73];
const switching = async (g) => {
  const K2 = { key: (ms) => `press.key(${ms})`, pad: (ms) => `press.pad(${ms})` };
  await g.ev(`(() => { const M = window.__m, c = document.querySelector("canvas"); const kb = (t) => c.dispatchEvent(new KeyboardEvent(t, { key: "k", code: "KeyK", keyCode: 75, which: 75, bubbles: true, cancelable: true })); const mo = (t, b) => c.dispatchEvent(new MouseEvent(t, { button: 0, buttons: b, clientX: 480, clientY: 500, bubbles: true, cancelable: true }));
    window.__act = { key: (ms) => { mo("mousedown", 1); setTimeout(() => mo("mouseup", 0), ms); window.__mark(); }, pad: (ms) => { window.__btn(1, 1); setTimeout(() => window.__btn(1, 0), ms); } }; const diff = (p, q) => { let n = 0; for (let i = 0; i < p.length; i += 20) if (Math.abs(p[i] - q[i]) + Math.abs(p[i + 1] - q[i + 1]) + Math.abs(p[i + 2] - q[i + 2]) > 90) n++; return n; };
    M.base = null; M.learn = () => { M.base = M.ring.slice(-200).filter((_, i) => i % 6 === 0).map((r) => r[3]); };
    M.busy = (from) => { const r = M.ring.filter((q) => q[1] >= from), b = r.map((q) => { let m = 1e9; for (const z of M.base) m = Math.min(m, diff(q[3], z)); return m > 12; }); const i = b.indexOf(true), j = b.lastIndexOf(true); return [i < 0 ? -1 : Math.round(r[i][1] - from), i < 0 ? 0 : Math.round(r[j][1] - r[i][1]), b.at(-1)]; }; })()`);
  await sleep(2600); await g.ev("window.__m.learn()"); const rows = {};
  const one = async (name, js) => { const t = await g.ev(`(() => { const t = performance.now(); ${js}; return t; })()`); await sleep(1500); const b = await g.ev(`JSON.stringify(window.__m.busy(${t}))`); (rows[name] ||= []).push(JSON.parse(b)); await sleep(250 + Math.random() * 60); };
  if (process.env.CTRL) { for (let i = 0; i < 4; i++) { for (const ms of [150, 300, 420]) await one('key held ' + ms + ' alone', `__act.key(${ms})`); await one('pad held 300 alone', '__act.pad(300)'); await one('key held 420, pad at 200', '__act.key(420); setTimeout(() => __act.pad(60), 200)'); await one('pad held 420, key at 200', '__act.pad(420); setTimeout(() => __act.key(60), 200)'); } } else for (let i = 0; i < 10; i++) { await one("key alone", "__act.key(60)"); await one("pad alone", "__act.pad(60)"); }
  if (!process.env.CTRL) for (let i = 0; i < 5; i++) { await one("key 8 ms tap", "__act.key(8)"); await one("pad 8 ms tap", "__act.pad(8)"); await one("pad 20 ms tap", "__act.pad(20)"); await one("key, pad 250 ms later", "__act.key(60); setTimeout(() => __act.pad(60), 250)"); await one("pad, key 250 ms later", "__act.pad(60); setTimeout(() => __act.key(60), 250)"); await one("key key 250 ms", "__act.key(60); setTimeout(() => __act.key(60), 250)"); await one("key held 300, pad at 200", "__act.key(300); setTimeout(() => __act.pad(60), 200)"); }
  for (const [k, v] of Object.entries(rows)) console.log("SWITCH", k, "| start ms", v.map((x) => x[0]).join(" "), "| busy ms", v.map((x) => x[1]).join(" "), "| still moving 1.5 s later:", v.filter((x) => x[2]).length);
  await g.ev("window.__stick(0.6, 0)"); await sleep(100); await dn(g, "a"); await sleep(350); await g.shot("sw_1_stick_right_key_left"); await up(g, "a"); await g.ev("window.__stick(0, 0)"); await sleep(700); await g.shot("sw_2_both_released"); await sleep(600); await g.shot("sw_3_later");
  await dn(g, "d"); await sleep(120); await g.ev("window.__stick(0.6, 0)"); await up(g, "d"); await sleep(150); await g.shot("sw_4_key_to_stick"); await g.ev("window.__stick(0, 0)"); await sleep(700); await g.shot("sw_5_released"); await sleep(500); await g.shot("sw_6_later");
  const rd = JSON.parse(await g.ev("(() => { window.__reads.length = 0; return 0; })()") || "0"); await sleep(1000); console.log("pad reads per second", await g.ev("window.__reads.length"), "page frames per second", await g.ev("window.__m.ring.filter(r => r[1] > performance.now() - 1000).length"), "read inside the frame callback, ms after it starts:", await g.ev("JSON.stringify((() => { const r = window.__reads.slice(-60), o = []; for (const x of r) { const f = window.__m.ring.find(q => q[1] <= x && q[2] >= x); if (f) o.push(x - f[1]); } o.sort((a, b) => a - b); return { inside: o.length, of: r.length, median: +(o[o.length >> 1] || 0).toFixed(2), worst: +(o.at(-1) || 0).toFixed(2) }; })())"));
};
if (mode === "netstart") {
  const a = await open(url); await toSelect(a, true); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(294, 66); await a.key("Enter"); await sleep(2500); await a.key("Enter");
  const code = await roomCode(), b = await enterRoom(code); await ready(2); await sleep(1500); for (const g of [a, b]) await g.ev("window.__f.length = 0, 0"); await a.key("Enter"); await sleep(9000);
  for (const [n, g] of [["host", a], ["guest", b]]) console.log("START", n, await g.ev("(() => { const f = window.__f; return f.slice(1).map((x, i) => [Math.round(x[0] - f[i][0]), Math.round(f[i][0] - f[0][0])]).sort((p, q) => q[0] - p[0]).slice(0, 4).map(x => x[0] + ' ms at ' + x[1]).join(', '); })()"));
}
if (mode === "padmenu") {
  const g = await open(url); await sleep(10000); await g.click(480, 510); await sleep(3000); await g.ev("window.__plug()"); const b = async (i, n) => { await g.ev(`window.__btn(${i}, 1), 0`); await sleep(90); await g.ev(`window.__btn(${i}, 0), 0`); await sleep(1300); await g.shot("pm_" + n); };
  await b(13, "1_down"); await b(13, "2_down"); await b(12, "3_up"); await b(12, "4_up"); await b(0, "5_A_local"); await g.ev("window.__stick(0.9, 0), 0"); await sleep(350); await g.ev("window.__stick(0, 0), 0"); await sleep(500); await g.shot("pm_6_stick_right"); await b(15, "6a_right"); await b(1, "6b_drop_on_soon"); await b(13, "6c_down"); await b(12, "6d_up"); await b(14, "6e_left"); await b(1, "7_pick"); await b(9, "8_start"); await sleep(1500); await b(15, "9_stage_right"); await b(1, "a_stage"); await sleep(1500); await b(9, "b_start"); await sleep(5000); await b(9, "c_pause"); await b(9, "d_resume");
}
if (mode === "sel") {  // the select screen: mouse, SOON refusals, keys, Random, then a local fight to the results
  const g = await open(url); await toSelect(g); await g.shot("se_0_open"); const zoom = async (n) => { const r = await call("Page.captureScreenshot", { format: "png", clip: { x: 120, y: 0, width: 720, height: 170, scale: 2.5 } }, g.sessionId); writeFileSync(`${out}/se_${n}.png`, Buffer.from(r.data, "base64")); };
  await zoom("zoom");
  await g.click(356, 66); await sleep(150); await g.shot("se_1_soon_click"); await sleep(600); await g.click(728, 118); await sleep(150); await g.shot("se_2_soon_click_last"); await g.key("Enter"); await sleep(1500); await g.shot("se_3_enter_unpicked");
  await g.click(297, 427); await sleep(400); const N = { r: ["ArrowRight", "ArrowRight", 39], l: ["ArrowLeft", "ArrowLeft", 37], d: ["ArrowDown", "ArrowDown", 40], a: ["1", "Numpad1", 97] }; const k = async (x, n = 1) => { for (let i = 0; i < n; i++) { await g.tap(...N[x]); await sleep(120); } };
  await g.shot("se_4_p2_seated"); await k("d"); await k("a"); await g.shot("se_5_keys_down_soon_drop"); await k("d"); await k("r", 10); await g.shot("se_6_keys_right10"); await k("a"); await g.shot("se_7_keys_drop");
  await g.click(790, 98); await sleep(400); await g.shot("se_8_random_mouse"); await g.key("Enter"); await sleep(2500); await g.shot("se_9_stage"); await g.click(...STAGES.colosseum); await sleep(800); await g.key("Enter"); await sleep(1800); await g.shot("se_r0"); await sleep(5000);
  for (let i = 1; i < 8; i++) { await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("ArrowDown"); await g.key("Enter"); await sleep(3500); if (i === 1) await g.shot("se_back_to_select"); await g.click(790, 98); await sleep(300); if (i === 1) await g.shot("se_back_random"); await k("a"); await g.key("Enter"); await sleep(2500); await g.key("Enter"); await sleep(1800); await g.shot("se_r" + i); await sleep(5000); }
  await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("ArrowDown"); await g.key("Enter"); await sleep(3500); await g.click(294, 66); await k("a"); await sleep(300); await g.shot("se_a_pick_knight"); await g.key("Enter"); await sleep(2500); await g.key("Enter"); await sleep(1800); await g.shot("se_b_versus"); await sleep(5000);
  await hold(g, "d", 700); for (let i = 0; i < 4; i++) { await raw(g, 480, 300, "left", 60); await sleep(300); } await sleep(500); await g.shot("se_c_fight");
  for (let i = 0; i < 4; i++) { await g.down("keyDown", ...N.r); await sleep(1500); await g.down("keyUp", ...N.r); await sleep(3500); if (i === 0) await g.shot("se_d_first_ko"); } await sleep(4000); await g.shot("se_e_results"); await g.key("Enter"); await sleep(5000); await g.shot("se_f_again"); }
if (mode === "hand") {
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(294, 66); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500);
  const sh = (t) => g.down(t, "Shift", "ShiftLeft", 16), st = (x) => g.ev(`window.__stick(${x}, 0)`), s = (n) => g.shot("hd_" + n); await s("0_start");
  await sh("keyDown"); await dn(g, "d"); await sleep(300); await s("1_key_walk"); await st(0.6); await up(g, "d"); await sh("keyUp"); await sleep(300); await s("2_stick_took_over"); await st(0); await sleep(500); await s("3_released"); await sleep(700); await s("4_still");
  await st(-0.6); await sleep(350); await s("5_stick_walk_left"); await sh("keyDown"); await dn(g, "a"); await st(0); await sleep(300); await s("6_key_took_over"); await up(g, "a"); await sh("keyUp"); await sleep(500); await s("7_released"); await sleep(700); await s("8_still");
}
if (mode.startsWith("deck_")) {
  const st = mode.slice(5), g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(294, 66); if (st === "colosseum") await g.shot("dk_0_select"); await g.key("Enter"); await sleep(2500); await g.click(...STAGES[st]); await sleep(1200); await g.key("Enter"); await sleep(6500);
  const s = (n) => g.shot(`dk_${st}_${n}`), sh = (k) => g.down(k, "Shift", "ShiftLeft", 16); await s("1_stand");
  await sh("keyDown"); await dn(g, "a"); await sleep(Number(process.env.WALK || 450)); await up(g, "a"); await sh("keyUp"); await sleep(400); await s("2_edge");
  for (const off of [230, 270, 320]) { await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await g.key("Enter"); await sleep(6000);
    await dn(g, "a"); await sleep(off); await up(g, "a"); await dn(g, "d"); await sleep(450); await up(g, "d"); await sleep(300); await s(`3_${off}_hang`); await hold(g, "d", 80); await s(`3_${off}_climb`); await sleep(900); await s(`3_${off}_up`); }
}
if (mode === "film") {
  const cam = `(() => { const cv = document.querySelector("canvas"), raf = window.requestAnimationFrame.bind(window), T = [1,3,5,7,9,11,14,18,23,30,40,52]; const M = window.__c = {};
    const trig = (e) => { if (M.arm === e.type + (e.code || "") && !e.repeat) { M.t0 = performance.now(); M.i = 0; M.arm = null; } }; for (const n of ["keydown", "mousedown", "keyup"]) window.addEventListener(n, trig, true);
    M.go = (what, cx, cy, step, s = 1, off = 0) => { M.z = s; M.o = off; M.s = document.createElement("canvas"); M.s.width = 1920; M.s.height = 500; M.x = M.s.getContext("2d"); M.t0 = null; M.cx = cx; M.cy = cy; M.k = step; M.arm = what; };
    window.requestAnimationFrame = (cb) => raf((t) => { cb(t); if (M.t0 == null || M.i > 11) return; const f = (performance.now() - M.t0) * 0.06 - M.o; if (f < T[M.i] * M.k) return; const X = M.i % 6 * 320, Y = Math.floor(M.i / 6) * 250; M.x.drawImage(cv, M.cx, M.cy, 320 * M.z, 250 * M.z, X, Y, 320, 250); M.x.fillStyle = "#fff"; M.x.font = "14px sans-serif"; M.x.fillText("f" + (f + M.o).toFixed(0), X + 4, Y + 16); M.i++; });
    const D = { i: 99 }; window.__d = D; D.go = (what, x, y, s, off) => { D.x = x; D.y = y; D.z = s; D.o = off; D.s = document.createElement("canvas"); D.s.width = 1920; D.s.height = 2000; D.c = D.s.getContext("2d"); D.t0 = null; D.i = 0; D.arm = what; };
    for (const n of ["keydown", "mousedown", "keyup", "mouseup"]) window.addEventListener(n, (e) => { if (D.arm === e.type + (e.code || "") && !e.repeat) { D.t0 = performance.now(); D.arm = null; } }, true);
    const r2 = window.requestAnimationFrame; window.requestAnimationFrame = (cb) => r2((t) => { cb(t); if (D.t0 == null || D.i > 47) return; const f = (performance.now() - D.t0) * 0.06; if (f < D.o + D.i) return; const X = D.i % 6 * 320, Y = Math.floor(D.i / 6) * 250; D.c.drawImage(cv, D.x, D.y, 320 * D.z, 250 * D.z, X, Y, 320, 250); D.c.fillStyle = "#fff"; D.c.font = "14px sans-serif"; D.c.fillText("f" + f.toFixed(1), X + 4, Y + 16); D.i++; }); })()`;
  const g = await open(url); await toSelect(g); await g.click(297, 427); await sleep(400);
  if (process.env.P2K) { const at = await g.ev(`new Promise((ok) => { const cv = document.querySelector("canvas"); const f = window.requestAnimationFrame; let n = 0; const go = () => requestAnimationFrame(() => { const c = document.createElement("canvas"); c.width = 960; c.height = 540; const x = c.getContext("2d"); x.drawImage(cv, 0, 0, 960, 540); const v = [170, 232, 294].map((X) => { const p = x.getImageData(X - 22, 40, 44, 36).data; let m = 0; for (let i = 0; i < p.length; i += 4) if (p[i + 2] > p[i] + 50) m++; return m; }); if (v.some((q) => q) || ++n > 30) ok(JSON.stringify(v)); else go(); }); go(); })`); const v = JSON.parse(at), c = v.indexOf(Math.max(...v)); console.log("P2 chip", at, c); for (let i = c; i < 2; i++) { await g.tap("ArrowRight", "ArrowRight", 39); await sleep(500); } }
  await g.tap("1", "Numpad1", 97); await g.click(...({ gladiator: GLAD, ronin: RONIN }[process.env.WHO] || [294, 66])); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await g.ev(cam);
  const film = async (n, what, act, o = {}) => { if (process.env.ONLY && !new RegExp(process.env.ONLY).test(n)) return; await g.ev(`window.__c.go("${what}", ${o.x ?? 60}, ${o.y ?? 140}, ${o.k ?? 1}, ${o.s ?? 1}, ${o.o ?? 0})`); await act(); await sleep(1100 * (o.k ?? 1) + (o.o ?? 0) * 17); const b = await g.ev('window.__c.i > 11 ? window.__c.s.toDataURL("image/png").split(",")[1] : "short " + window.__c.i'); if (b.length < 50) console.log("FILM", n, b); else writeFileSync(`${out}/film_${n}.png`, Buffer.from(b, "base64")); await sleep(500); };
  const both = async (k, b = "left", ms = 60) => { await Promise.all([dn(g, k), g.btn("mousePressed", 480, 500, b)]); await sleep(ms); await g.btn("mouseReleased", 480, 500, b); await up(g, k); };
  const lmb = (ms = 60) => raw(g, 480, 500, "left", ms); const restart = async () => { await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await g.key("Enter"); await sleep(6000); };
  const air = async (k) => { await hold(g, "w", 130); await sleep(60); await (k ? both(k) : lmb()); };
  if (process.env.HURT) {
    const N = { add: ["+", "NumpadAdd", 107], l: ["ArrowLeft", "ArrowLeft", 37], u: ["ArrowUp", "ArrowUp", 38], atk: ["1", "Numpad1", 97], sm: ["4", "Numpad4", 100], sh: ["3", "Numpad3", 99] };
    const p2 = async (ks, ms = 70) => { await Promise.all(ks.map((k) => g.down("keyDown", ...N[k]))); await sleep(ms); for (const k of ks) await g.down("keyUp", ...N[k]); };
    const near = async (ms = 680) => { await restart(); await hold(g, "d", ms); await sleep(800); }; const big = { x: 120, y: 60, s: 1.6 };
    if (process.env.HURT === "5") {
      const dense = async (n, what, act, x, y, s = 1, off = 0) => { await g.ev(`window.__d.go("${what}", ${x}, ${y}, ${s}, ${off})`); await act(); await sleep(1100 + off * 17); const b = await g.ev('window.__d.i > 47 ? window.__d.s.toDataURL("image/png").split(",")[1] : "short " + window.__d.i'); if (b.length < 50) console.log("DENSE", n, b); else writeFileSync(`${out}/d_${n}.png`, Buffer.from(b, "base64")); await g.shot("a_" + n); await sleep(400); };
      const nair = (off) => async () => { await hold(g, "w", 120); await sleep(off); await lmb(); };
      if (process.env.K6) { const sh = (k) => g.down(k, "Shift", "ShiftLeft", 16);
        const rec = (on) => g.ev(on ? `(() => { const cv = document.querySelector("canvas"), r = new MediaRecorder(cv.captureStream(60), { mimeType: "video/webm;codecs=vp9", videoBitsPerSecond: 12e6 }); window.__r = { r, c: [] }; r.ondataavailable = (e) => window.__r.c.push(e.data); r.start(); return 1; })()` : `new Promise((ok) => { const R = window.__r; R.r.onstop = async () => { const f = new FileReader(); f.onload = () => ok(f.result.split(",")[1]); f.readAsDataURL(new Blob(R.c)); }; R.r.stop(); })`);
        if (process.env.K6 === "8") {
          const R = ["ArrowRight", "ArrowRight", 39], Lf = N.l, on = (k) => g.down("keyDown", ...k), off = (k) => g.down("keyUp", ...k), only = (n) => !process.env.ONLY || new RegExp(process.env.ONLY).test(n);
          const c = async (n, setup, what, act, x = 224, y = 60, s = 1.6, o = 0) => { if (!only(n)) return; await restart(); await setup(); await dense(n, what, act, x, y, s, o); };
          const no = async () => {}, touch = async () => { await hold(g, "d", 900); await sleep(700); };
          await c("1_run_into", no, "keydownKeyD", () => hold(g, "d", 1500), 224, 60, 1.6, 30);
          await c("2_headon", no, "keydownKeyD", async () => { await on(Lf); await hold(g, "d", 2400); await off(Lf); }, 320, 150, 1, 60);
          await c("2b_walk_headon", no, "keydownKeyD", async () => { await sh("keyDown"); await on(N.add); await on(Lf); await hold(g, "d", 3600); await off(Lf); await off(N.add); await sh("keyUp"); }, 320, 150, 1, 130);
          await c("3_shove_to_edge", no, "keydownKeyD", () => hold(g, "d", 5000), 224, 60, 1.6, 200); if (only("3_")) { await g.shot("a_3_after"); }
          await c("4_roll_cornered", async () => { await hold(g, "d", 5000); await sleep(500); await g.shot("a_4_before"); }, "keydownKeyD", async () => { await dn(g, "space"); await sleep(120); await hold(g, "d", 90); await up(g, "space"); }, 224, 60, 1.6);
          await c("5_jump_over", touch, "keydownKeyW", async () => { await dn(g, "d"); await hold(g, "w", 200); await sleep(700); await up(g, "d"); });
          for (const ms of [120, 200]) await c("6_land_on" + ms, touch, "keydownKeyW", async () => { await hold(g, "w", 200); await sleep(150); await hold(g, "d", ms); }, 224, 60, 1.6, 12);
          await c("7a_grab_fthrow", touch, "keydownKeyI", async () => { await g.tap("i", "KeyI", 73, 60); await hold(g, "d", 80); }); await c("7b_grab_bthrow", touch, "keydownKeyI", async () => { await g.tap("i", "KeyI", 73, 60); await hold(g, "a", 80); });
          await c("8_ledge_climb", async () => { await dn(g, "a"); await sleep(270); await up(g, "a"); await dn(g, "d"); await sleep(450); await up(g, "d"); await on(N.add); await on(Lf); await sleep(3200); await off(Lf); await off(N.add); await g.shot("a_8_before"); }, "keydownKeyD", () => hold(g, "d", 80), 0, 60, 1.6);
          for (const [n, k, b] of [["9a_ftilt", "d", "left"], ["9b_fsmash", "d", "right"], ["9c_usmash", "w", "right"], ["9d_dsmash", "s", "right"]]) await c(n, touch, "mousedown", async () => { if (n === "9a_ftilt") { await sh("keyDown"); await sleep(40); } await both(k, b); if (n === "9a_ftilt") await sh("keyUp"); });
          await c("9e_jab", touch, "mousedown", () => lmb());
          console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
        if (process.env.K6 === "7") {
          const hopair = async (k, wait = 60) => { await hold(g, "w", 25); await sleep(wait); await both(k); };
          await g.shot("a_0_start");
          for (const [ms, w] of [[940, 60], [1000, 60], [1000, 150]]) { await near(ms); await g.shot(`a_1_before${ms}_${w}`); await dense(`1_bair${ms}_${w}`, "mousedown", () => hopair("a", w), 270, 130, 1.1); }
          await near(560); await dense("2_fair", "mousedown", () => hopair("d", 150), 230, 130, 1.1);
          await restart(); await dense("3a_fsmash", "mousedown", () => both("d", "right"), 80, 140, 1);
          await restart(); await dense("3b_fsmash_charged", "mouseup", () => both("d", "right", 800), 80, 140, 1);
          await restart(); await dense("4_usmash", "mousedown", () => both("w", "right"), 80, 110, 1.1);
          await restart(); await dense("5_dsmash", "mousedown", () => both("s", "right"), 60, 140, 1);
          await near(940); await rec(true); await sleep(400); await hopair("a", 150); await sleep(1300); const v7 = []; v7.push(await rec(false));
          for (const [ms, f] of [[560, () => hopair("d", 150)], [640, () => both("d", "right", 500)], [740, () => both("w", "right")], [740, () => both("s", "right")]]) { await near(ms); await rec(true); await sleep(400); await f(); await sleep(1500); v7.push(await rec(false)); }
          v7.forEach((v, i) => writeFileSync(`${out}/clip${i}.webm`, Buffer.from(v, "base64"))); console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
        const dash = async (ms, then) => { await dn(g, "d"); await sleep(ms); await lmb(then ? 20 : 60); if (then) await then(); await up(g, "d"); };
        await g.shot("a_0_start"); await restart();
        await dense("1_walk", "keydownKeyD", async () => { await sh("keyDown"); await sleep(60); await dn(g, "d"); await sleep(1450); await up(g, "d"); await sh("keyUp"); }, 140, 150, 1.15, 12);
        await restart(); await dense("2a_run_start", "keydownKeyD", async () => { await hold(g, "d", 900); }, 150, 120, 1.5);
        await restart(); await dense("2b_run_stop", "keyupKeyD", async () => { await hold(g, "d", 450); }, 250, 120, 1.3);
        await restart(); await dense("3a_dash", "mousedown", () => dash(200), 200, 120, 1.3);
        await restart(); await hold(g, "d", 450); await sleep(700); await dense("3b_dash_ledge", "mousedown", async () => { await dn(g, "a"); await sleep(640); await lmb(); await up(g, "a"); }, 0, 110, 1.5);
        await restart(); await dense("4a_attack_then_grab", "mousedown", () => dash(200, () => g.tap ? g.tap("i", "KeyI", 73) : 0), 200, 120, 1.3);
        await restart(); await dense("4b_plain_dash_grab", "keydownKeyI", async () => { await dn(g, "d"); await sleep(220); await g.tap("i", "KeyI", 73); await up(g, "d"); }, 200, 120, 1.3);
        await restart(); await rec(true); await sleep(500); await sh("keyDown"); await sleep(50); await hold(g, "d", 1500); await sleep(300); await hold(g, "a", 1300); await sh("keyUp"); await sleep(600); await hold(g, "d", 700); await sleep(600); await hold(g, "a", 600); await sleep(700); await dash(330); await sleep(1500);
        const v = await rec(false); writeFileSync(`${out}/knight_moves.webm`, Buffer.from(v, "base64"));
        console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
      if (process.env.NAIR) { const low = (ms) => async () => { await hold(g, "w", 120); await sleep(ms); await lmb(); }, hop = async () => { await hold(g, "w", 25); await sleep(60); await lmb(); };
        for (const [n, ms] of [["front", 680], ["behind", 1000]]) { await near(ms); await dense(`n_${n}_hop`, "mousedown", hop, 290, 90, 1.1); await near(ms); await dense(`n_${n}_low`, "mousedown", low(270), 290, 90, 1.1); }
        console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
      await g.shot("a_0_start"); await near(); await dense("1a_nair_front", "mousedown", nair(20), 290, 90, 1.1); await near(1000); await dense("1b_nair_behind", "mousedown", nair(20), 330, 90, 1.1);
      await restart(); await dense("1c_nair_alone", "mousedown", nair(60), 60, 60, 1.1);
      await restart(); await hold(g, "d", 300); await sleep(700); await dense("2a_dash", "mousedown", async () => { await dn(g, "a"); await sleep(250); await lmb(); await up(g, "a"); }, 0, 110, 1.3);
      await restart(); await dense("2b_dash_hit", "mousedown", async () => { await dn(g, "d"); await sleep(430); await lmb(); await up(g, "d"); }, 300, 80, 1.3);
      await restart(); await hold(g, "d", 450); await sleep(700); await dense("3a_dash_ledge", "mousedown", async () => { await dn(g, "a"); await sleep(640); await lmb(); await up(g, "a"); }, 0, 110, 1.5);
      await sleep(600); await dense("3b_fsmash_ledge", "mousedown", async () => { await both("a", "right"); }, 0, 110, 1.5, 12);
      await near(); await dense("4_utilt", "mousedown", () => both("w"), 290, 110, 1);
      await near(740); for (let i = 0; i < 6; i++) { await g.down("keyDown", ...N.add); await sleep(50); await p2(["u", "atk"]); await g.down("keyUp", ...N.add); await sleep(1500); } await g.shot("a_5_before");
      await dense("5_launch", "keydownNumpad4", () => p2(["l", "sm"]), 120, 20, 1.6, 14);
      console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
    if (process.env.HURT === "3") {
      const W = { x: 0, y: 0, s: 2.16, k: 1.8 };
      await near(740); for (let i = 0; i < 8; i++) { await g.down("keyDown", ...N.add); await sleep(50); await p2(["u", "atk"]); await g.down("keyUp", ...N.add); await sleep(1500); } await g.shot("film_hw_1_before");
      await film("hw_1launch", "keydownNumpad4", () => p2(["l", "sm"]), W); await g.shot("film_hw_1_after");
      for (const ms of [560, 640]) { await restart(); await hold(g, "d", 450); await sleep(700); await film("hw_2ledge" + ms, "mousedown", async () => { await dn(g, "a"); await sleep(ms); await lmb(); await up(g, "a"); }, { x: 0, y: 60, s: 1.7, k: 1.3 }); await g.shot("film_hw_2_after" + ms); }
      console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
    if (process.env.HURT === "2") {
      for (const ms of [740, 800]) { await near(ms); await g.down("keyDown", ...N.add); await sleep(60); await film("hv_1utilt" + ms, "keydownNumpad1", () => p2(["u", "atk"]), { x: 220, s: 1.2, y: 110 }); await g.down("keyUp", ...N.add); }
      const W = { x: 0, y: 0, s: 2.16, k: 1.8 };
      await near(); await film("hv_2launchA", "keyupNumpad4", () => p2(["l", "sm"], 900), W); await g.shot("film_hv_2_afterA");
      await near(); await p2(["l", "sm"], 900); await sleep(2500); await g.shot("film_hv_2_mid"); await g.down("keyDown", ...N.l); await sleep(Number(process.env.CHASE || 250)); await g.down("keyUp", ...N.l); await sleep(500); await film("hv_2launchB", "keyupNumpad4", () => p2(["l", "sm"], 900), W); await g.shot("film_hv_2_afterB");
      for (const ms of [300, 420]) { await restart(); await hold(g, "d", 450); await sleep(700); await film("hv_3ledge" + ms, "mousedown", async () => { await dn(g, "a"); await sleep(ms); await lmb(); await up(g, "a"); }, { x: 0, y: 60, s: 1.7, k: 1.3 }); await g.shot("film_hv_3_after" + ms); }
      console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
    await hold(g, "d", 680); await sleep(800); await film("hu_1jab", "keydownNumpad1", () => p2(["atk"]), { x: 290 });
    await near(); await g.down("keyDown", ...N.add); await sleep(60); await film("hu_2ftilt", "keydownNumpad1", () => p2(["l", "atk"]), { x: 220, s: 1.2, y: 110 }); await g.down("keyUp", ...N.add);
    await near(); await g.down("keyDown", ...N.add); await sleep(60); await film("hu_3utilt", "keydownNumpad1", () => p2(["u", "atk"]), { x: 220, s: 1.2, y: 110 }); await g.down("keyUp", ...N.add);
    await near(); await film("hu_4usmash", "keydownNumpad4", () => p2(["u", "sm"]), { ...big, k: 1.5 }); await hold(g, "d", 250); await sleep(600);
    await near(); for (let i = 0; i < 3; i++) { await p2(["l", "sm"], 60); await sleep(1800); await g.shot("film_hu_5_between" + i); if (i < 2) { await hold(g, "d", 330); await sleep(500); } }
    await hold(g, "d", 330); await sleep(500); await film("hu_5launch", "keyupNumpad4", () => p2(["l", "sm"], 900), { x: 0, y: 20, s: 2, k: 1.8 }); await g.shot("film_hu_5_after");
    await restart(); await film("hu_6dashatk", "mousedown", async () => { await dn(g, "d"); await sleep(430); await lmb(); await up(g, "d"); }, { x: 300, y: 80, s: 1.4, k: 1.2 });
    await restart(); await g.down("keyDown", ...N.sh); await film("hu_7dashshield", "mousedown", async () => { await dn(g, "d"); await sleep(430); await lmb(); await up(g, "d"); }, { x: 300, y: 80, s: 1.4, k: 1.2 }); await g.down("keyUp", ...N.sh);
    await restart(); await film("hu_8dashledge", "mousedown", async () => { await dn(g, "a"); await sleep(90); await lmb(); await up(g, "a"); }, { x: 0, y: 100, s: 1.3, k: 1.3 }); await g.shot("film_hu_8_after"); console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
  if (process.env.SHIELD) { const w = process.env.WHO, x = { x: 290 }; const hit = () => g.tap("1", "Numpad1", 97, 60); await hold(g, "d", Number(process.env.RUN || 680)); await sleep(900); await g.shot(`film_sh_${w}_near`);
    await film(`sh_${w}_1open`, "keydownSpace", () => dn(g, "space"), x); await film(`sh_${w}_2hit`, "keydownNumpad1", hit, x); await g.shot(`film_sh_${w}_held`); await film(`sh_${w}_3letgo`, "keyupSpace", () => up(g, "space"), x); await sleep(6000);
    await film(`sh_${w}_4break`, "keydownSpace", () => dn(g, "space"), { x: 290, k: 1.5, o: 285 }); await up(g, "space"); await g.shot(`film_sh_${w}_after`); console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0); }
  await film("01_jabs", "mousedown", async () => { for (let i = 0; i < 4; i++) { await lmb(); await sleep(190); } }, { k: 1.4 });
  await film("02_utilt", "mousedown", () => both("w")); await film("03_dtilt", "mousedown", async () => { await dn(g, "s"); await sleep(200); await lmb(); await up(g, "s"); });
  await film("04_usmash", "mousedown", () => both("w", "right"), { y: 120 }); await film("05_dsmash", "mousedown", () => both("s", "right"));
  await film("06_nair", "mousedown", () => air(), { y: 120 }); await film("07_uair", "mousedown", () => air("w"), { y: 90 }); await film("08_dair", "mousedown", () => air("s"), { y: 120, k: 1.2 });
  await film("09_fair", "mousedown", () => air("d"), { y: 120 }); await restart(); await film("10_bair", "mousedown", () => air("a"), { y: 120 });
  await restart(); await film("11_ftilt", "mousedown", () => both("d")); await film("12_fsmash", "mousedown", () => both("d", "right"), { x: 80, k: 1.3 });
  await restart(); await film("13_walk", "keydownKeyD", async () => { await g.down("keyDown", "Shift", "ShiftLeft", 16); await hold(g, "d", 500); await g.down("keyUp", "Shift", "ShiftLeft", 16); }, { x: 100 });
  await restart(); await film("14_runturn", "keydownKeyA", async () => { await dn(g, "d"); await sleep(480); await up(g, "d"); await hold(g, "a", 350); }, { x: 260 });
  await restart(); await film("15_dashattack", "mousedown", async () => { await dn(g, "d"); await sleep(260); await lmb(); await up(g, "d"); }, { x: 250 });
  await restart(); await dn(g, "a"); await sleep(270); await up(g, "a"); await dn(g, "d"); await sleep(450); await up(g, "d"); await sleep(300); await g.shot("film_hang"); await film("16_ledgeclimb", "keydownKeyD", () => hold(g, "d", 80), { x: 0, y: 200 });
  await restart(); await dn(g, "d"); await sleep(560); await up(g, "d"); await sleep(700); await g.shot("film_near");
  await film("17_throw", "keydownKeyI", async () => { await g.tap(...I, 60); await hold(g, "d", 80); }, { x: 480, k: 1.5 }); await g.shot("film_after");
}
if (mode === "mixed") {
  const a = await open(url); await toSelect(a, true); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(294, 66); await a.key("Enter"); await sleep(2500); await a.key("Enter"); const code = await roomCode(); console.log("room", !!code);
  const b = await open(process.env.OLD + "?join=" + code); await sleep(13000); await b.key("Enter"); await sleep(600); await b.key("Enter"); await sleep(6000); await a.shot("mixed_host"); await b.shot("mixed_old_guest"); say("mixed");
}
if (mode === "pad") {
  const g = await open(url); await sleep(6000); for (let i = 0; i < 12; i++) { console.log(await g.ev("JSON.stringify([...navigator.getGamepads()].filter(Boolean).map(p => ({ id: p.id, map: p.mapping, t: Math.round(p.timestamp), now: Math.round(performance.now()), axes: p.axes.map(a => +a.toFixed(3)), down: p.buttons.map((b, i) => b.value > 0.02 ? i + ':' + b.value.toFixed(2) : 0).filter(Boolean) })))")); await sleep(700); }
}
if (mode === "delay") {
  const meter = `(() => { const CX = 60, CY = 170, CW = 480, CH = 250, w = 240, h = 125, cv = document.querySelector("canvas"); const c = document.createElement("canvas"); c.width = w; c.height = h; const x = c.getContext("2d", { willReadFrequently: true });
    window.__m = { ring: [], key: null, ev: [] }; const M = window.__m; window.__mark = () => { if (M.armed) { const n = performance.now(); M.key = [n, n]; M.armed = false; } }; const raf = window.requestAnimationFrame.bind(window);
    window.requestAnimationFrame = (cb) => raf((t) => { const a = performance.now(); cb(t); const b = performance.now(); x.drawImage(cv, CX, CY, CW, CH, 0, 0, w, h); M.ring.push([t, a, b, x.getImageData(0, 0, w, h).data, performance.now()]); while (M.ring[0][1] < a - 2200) M.ring.shift(); });
    for (const n of ["keydown", "mousedown"]) window.addEventListener(n, (e) => { if (!e.repeat && M.armed) { M.key = [e.timeStamp, performance.now()]; M.armed = false; } }, true);
    new PerformanceObserver((l) => l.getEntries().forEach((e) => M.ev.push([e.name, e.startTime, e.duration]))).observe({ type: "event", durationThreshold: 16 });
    const diff = (p, q) => { let n = 0; for (let i = 0; i < p.length; i += 4) if (Math.abs(p[i] - q[i]) + Math.abs(p[i + 1] - q[i + 1]) + Math.abs(p[i + 2] - q[i + 2]) > 90) n++; return n; };
    M.result = () => { const k = M.key[0], pre = M.ring.filter((r) => r[1] < k), post = M.ring.filter((r) => r[1] >= k); const base = pre.slice(0, -8), chk = pre.slice(-8); const near = (p) => { let m = 1e9; for (const r of base) m = Math.min(m, diff(p, r[3])); return m; };
      const noise = Math.max(...chk.map((r) => near(r[3]))), d = post.filter((r) => r[1] < k + 450).map((r) => near(r[3])); const lim = Math.max(25, noise * 2), i = d.findIndex((v) => v > lim); const r = post[Math.max(i, 0)], e = M.ev.find((q) => Math.abs(q[1] - k) < 1);
      const gaps = M.ring.slice(1).map((q, j) => q[1] - M.ring[j][1]); return JSON.stringify({ n: i + 1, ticks: r ? Math.round((r[1] - k) / 16.667 * 10) / 10 : 0, hz: Math.round(1000 * (M.ring.length - 1) / (M.ring.at(-1)[1] - M.ring[0][1])), ms: +(r[2] - k).toFixed(1), first: +(post[0][1] - k).toFixed(1), noise, d, t: post.slice(0, d.length).map((q) => Math.round(q[2] - k)), paint: e ? e[2] : null, work: +(post[0][2] - post[0][1]).toFixed(1), read: +(post[0][4] - post[0][2]).toFixed(1), gap: +(Math.max(...gaps)).toFixed(1), base: base.length }); }; })()`;
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(...(process.env.WHO === "knight" ? [294, 66] : GLAD)); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500);
  await g.shot("delay_" + process.env.WHO); await g.ev(meter); if (process.env.SW) await switching(g); const N = Number(process.env.N || 10), all = {};
  const shift = (t) => g.down(t, "Shift", "ShiftLeft", 16); let side = 0;
  const acts = { jump: async () => { await dn(g, "w"); await sleep(60); await up(g, "w"); }, jab: () => raw(g, 480, 500, "left", 60),
    ftilt: async () => { await Promise.all([dn(g, "d"), g.btn("mousePressed", 480, 500)]); await sleep(60); await g.btn("mouseReleased", 480, 500); await up(g, "d"); },
    walk: async () => { await dn(g, "d"); await sleep(90); await up(g, "d"); await shift("keyUp"); }, pjump: () => g.ev(`setTimeout(() => { __btn(3, 1); setTimeout(() => __btn(3, 0), 60); }, ${Math.random() * 40}), 0`), pjab: () => g.ev(`setTimeout(() => { __btn(1, 1); setTimeout(() => __btn(1, 0), 60); }, ${Math.random() * 40}), 0`), pwalk: () => g.ev(`setTimeout(() => { __stick(0.6, 0); setTimeout(() => __stick(0, 0), 110); }, ${Math.random() * 40}), 0`), run: async () => { const k = side++ % 2 ? "a" : "d"; await dn(g, k); await sleep(60); await up(g, k); } };
  for (const a of (process.env.ACTS || "jump,jab,ftilt,walk,run").split(",")) { all[a] = []; for (let i = 0; i < N; i++) { if (a === "walk") await shift("keyDown"); await sleep(1700 + Math.random() * 200); await g.ev("window.__m.armed = true, window.__m.key = null"); await sleep(Math.random() * 40); await acts[a](); await sleep(520); const r = JSON.parse(await g.ev("window.__m.result()")); all[a].push(r); await sleep(500); }
    const s = (k) => all[a].map((r) => r[k]).sort((p, q) => p - q), md = (k) => { const q = s(k); return ((q[(q.length - 1) >> 1] + q[q.length >> 1]) / 2).toFixed(1); };
    console.log(`== ${process.env.WHO} ${a}: frames median ${md("n")} worst ${s("n").at(-1)} [${s("n")}]; ms median ${md("ms")} worst ${s("ms").at(-1)}; key to next game frame median ${md("first")} worst ${s("first").at(-1)}; browser paint ${s("paint")}; game work ${md("work")} read-back ${md("read")}; longest gap ${s("gap").at(-1)}; missed ${s("n").filter((v) => v === 0).length}`); }
  await g.shot("delay_end_" + process.env.WHO);
  writeFileSync(`${out}/delay_${process.env.WHO}.json`, JSON.stringify(all));
}
if (mode === "knight") {
  const g = await open(url); await toSelect(g); await rec(g); await g.click(294, 66); await g.shot("kn_00_select"); await g.key("Enter"); await sleep(2500); await g.key("q"); await g.click(...STAGES.colosseum); await sleep(600); await g.shot("kn_01_versus"); await sleep(400); await g.key("Enter"); console.log("MARK match starts", await at(g)); await sleep(1200); await g.shot("kn_02_count"); await sleep(1900);
  await g.down("keyDown", "Shift", "ShiftLeft", 16); await dn(g, "d"); await snap(g, "kn_03_walk", 2); await up(g, "d"); await g.down("keyUp", "Shift", "ShiftLeft", 16);
  await dn(g, "a"); await snap(g, "kn_04_run", 2); await up(g, "a"); await snap(g, "kn_05_stop", 2, 10); await dn(g, "w"); await snap(g, "kn_06_jump", 2, 10); await up(g, "w"); await sleep(500);
  await raw(g, 480, 300); await snap(g, "kn_07_jab", 2, 10); await dn(g, "d"); await raw(g, 480, 300, "right", 250); await up(g, "d"); await snap(g, "kn_08_smash", 3, 10); await sleep(400);
  await g.tap("w", "KeyW", 87, 150); await raw(g, 480, 300); await snap(g, "kn_09_air", 2, 10); await sleep(400); await dn(g, "space"); await snap(g, "kn_10_shield", 2, 10); await up(g, "space"); await sleep(250); await g.tap(...I, 60); await snap(g, "kn_11_grab", 2, 10); await g.tap(...J, 60); await snap(g, "kn_12_special", 2, 10);
  for (let i = 0; i < 26; i++) { const c = await at(g); await g.shot("kn_13_hit_" + String(i).padStart(2, "0")); console.log("SHOT hit", i, c); await sleep(1100); }
  await stalls(g); await save(g, "knight");
}
if (mode === "trans") {
  const g = await open(url); await sleep(10000); await g.ev("window.__ctx && (window.__rec = [])"); await raw(g, 480, 510); await snap(g, "tr_1_menu", 5); await sleep(800); await rec(g); await g.down("keyDown", "Enter", "Enter", 13); await g.down("keyUp", "Enter", "Enter", 13); await snap(g, "tr_2_fighters", 5); await sleep(1500); await g.key("Enter"); await g.shot("tr_3_ready"); await g.down("keyDown", "Enter", "Enter", 13); await g.down("keyUp", "Enter", "Enter", 13); await snap(g, "tr_4_stages", 5); await sleep(1500);
  await g.move(...STAGES.fjord); await raw(g, ...STAGES.fjord); await snap(g, "tr_5_versus", 5); console.log("MARK waits", await at(g)); await snap(g, "tr_6_fight", 18, 100); await sleep(1500);
  await g.key("Escape"); await sleep(1200); await g.shot("tr_7_pause"); console.log("MARK paused", await at(g)); await g.key("ArrowDown"); await g.key("ArrowDown"); await g.key("ArrowDown"); await g.down("keyDown", "Enter", "Enter", 13); await g.down("keyUp", "Enter", "Enter", 13); await snap(g, "tr_8_controls", 4); await sleep(1500); await g.down("keyDown", "Escape", "Escape", 27); await g.down("keyUp", "Escape", "Escape", 27); await snap(g, "tr_9_back", 5); await sleep(1000); await g.key("Escape"); console.log("MARK resumed", await at(g)); await sleep(4000); await g.shot("tr_a_resumed");
  await stalls(g); await save(g, "transitions");
}
if (mode === "quiet") {
  const g = await open(url); await sleep(10000); await g.click(480, 510); await sleep(5000); await rec(g); const m = async (n) => console.log("MARK", n, await at(g)); await sleep(3000);
  await m("menu->fighters"); await g.key("Enter"); await sleep(4000); await g.click(294, 66); await g.key("Enter"); await m("->stages"); await sleep(4000); await m("->versus"); await raw(g, ...STAGES.colosseum); await sleep(8500); await m("fight"); await sleep(25000); await m("end"); await stalls(g); await save(g, "quiet"); await g.shot("qu_end");
}
if (mode === "moves2") {
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(294, 66); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(4500);
  await hold(g, "d", 350); for (let i = 0; i < 3; i++) await g.shot("m2_1stop_" + i); await sleep(600); await g.tap(...J, 80); for (let i = 0; i < 4; i++) await g.shot("m2_2special_" + i);
}
if (mode === "grabs") {
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(294, 66); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6000);
  await hold(g, "d", 680); await sleep(700); await g.shot("gr_0_near"); 
  await g.tap(...I, 60); await g.shot("gr_2_hold"); await raw(g, 480, 500); await g.shot("gr_3_pummel"); await sleep(250); await hold(g, "w", 80); await g.shot("gr_4_upthrow"); await g.shot("gr_5_after"); await sleep(1500); await g.shot("gr_6_end");
}
if (mode === "moves") {
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(294, 66); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(4500);
  const b = async (n, k = 5) => { for (let i = 0; i < k; i++) await g.shot("mv_" + n + "_" + i); await sleep(700); };
  await g.down("keyDown", "Shift", "ShiftLeft", 16); await dn(g, "d"); await b("1walk", 2); await up(g, "d"); await g.down("keyUp", "Shift", "ShiftLeft", 16); await g.tap("w", "KeyW", 87, 200); await b("2jump", 3); await sleep(500);
  await raw(g, 480, 300); await b("3jab", 3); await dn(g, "d"); await raw(g, 480, 300, "right", 400); await up(g, "d"); await b("4smash"); await dn(g, "space"); await b("5shield", 2); await up(g, "space"); await sleep(400);
  await hold(g, "d", 300); await sleep(500); await g.tap(...I, 80); await b("6grab", 3); await dn(g, "d"); await b("7throw", 3); await up(g, "d"); await g.down("keyDown", ...K.w); await sleep(120); await g.down("keyUp", ...K.w); await raw(g, 480, 300); await b("8air", 3); await g.tap(...J, 80); await b("9special", 3);
}
if (mode === "pile") {  // P1 and P2 press in from both sides, two CPUs in the middle: frame rate, stills
  const g = await open(url); await toSelect(g); await g.click(297, 427); await sleep(400); await g.shot("pi_0"); await g.tap("1", "Numpad1", 97); for (const x of [588, 804]) { await g.click(x, 427); await sleep(400); } await g.shot("pi_1_seats"); await g.click(...GLAD); await g.shot("pi_2_ready"); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500);
  await dn(g, "d"); await g.down("keyDown", "ArrowLeft", "ArrowLeft", 37); await g.frames("pile " + (process.env.TAG || ""), 12); await up(g, "d"); await g.down("keyUp", "ArrowLeft", "ArrowLeft", 37);
  if (process.env.SHOTS) { await dn(g, "d"); await burst(g, "pi_3", 6, 120); await up(g, "d"); } console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "vers") {  // an old page and a new one in one room, both ways: OLD is the old build's address
  const host = async (u) => { logs.length = 0; const a = await open(u); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(294, 66); await a.key("Enter"); await sleep(2500); await a.key("Enter"); return [a, await roomCode()]; };
  for (const [n, h, j] of [["oldhost_newguest", process.env.OLD, url], ["newhost_oldguest", url, process.env.OLD]]) { const [a, code] = await host(h); const b = await open(j + "?join=" + code); await loaded(b); await b.key("Enter"); await sleep(600); await b.key("Enter"); for (const t of [2, 5, 12, 25]) { await sleep((t - (t > 2 ? { 5: 2, 12: 5, 25: 12 }[t] : 0)) * 1000); await b.shot(`ve_${n}_2guest_${String(t).padStart(2, "0")}s`); } await a.shot(`ve_${n}_1host`); await a.key("Enter"); await sleep(4000); await a.shot(`ve_${n}_3host_enter`); console.log(n, code, net().slice(-6).join(" | ")); await a.close(); await b.close(); await sleep(1500); }
  console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "netpush") {  // rendered online match: both hold towards each other, at the centre and at the edge, with LAG
  const a = await open(url); await toSelect(a, true); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(294, 66); await a.key("Enter"); await sleep(2500); await a.key("Enter");
  const code = await roomCode(); const b = await enterRoom(code); await ready(2); await a.key("Enter"); await sleep(6400); const both2 = async (n) => { await a.shot(`np_${n}_host`); await b.shot(`np_${n}_guest`); };
  for (let r = 0; r < 3; r++) { await dn(a, "d"); await dn(b, "a"); await sleep(1200); await both2(r + "1_centre"); await sleep(1500); await both2(r + "2_centre_later"); await up(b, "a"); await sleep(2800); await both2(r + "3_edge"); await dn(b, "a"); await sleep(1300); await both2(r + "4_edge_press"); await up(a, "d"); await sleep(2500); await both2(r + "5_shoved_back"); await up(b, "a"); await sleep(500); }
  await dn(b, "d"); await dn(a, "d"); await sleep(200); await up(a, "d"); await sleep(26000); await up(b, "d"); await sleep(2000); await both2("8_end"); await a.key("Enter"); await sleep(1500); await b.key("Enter"); await sleep(7500); await dn(a, "d"); await dn(b, "a"); await sleep(1500); await both2("9_rematch"); await sleep(6000); await up(a, "d"); await up(b, "a"); console.log(net().join("\n")); console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "netknight") {
  const a = await open(url); await toSelect(a, true); await a.key("Escape"); await sleep(2500); await a.shot("nk_00_menu"); await a.click(480, 306); await sleep(3500); await a.click(294, 66); await a.shot("nk_0_select"); await a.key("Enter"); await sleep(2500); await a.key("Enter");
  const code = await roomCode(); const b = await enterRoom(code); await ready(2); await rec(a); await a.key("Enter"); await sleep(900); await a.shot("nk_1_versus_host"); await b.shot("nk_1_versus_guest"); await sleep(5500); await stalls(a);
  await dn(a, "d"); await sleep(450); await up(a, "d"); for (let i = 0; i < 8; i++) { await raw(a, 480, 300, i % 2 ? "right" : "left"); await sleep(350); if (i % 3 === 0) { await a.shot("nk_2_" + i + "_host"); await b.shot("nk_2_" + i + "_guest"); } }
  await dn(b, "d"); await sleep(16000); await up(b, "d"); await sleep(3000); await a.shot("nk_3_end_host"); await b.shot("nk_3_end_guest"); await a.key("Enter"); await sleep(1500); await b.key("Enter"); await sleep(7000); await a.shot("nk_4_rematch_host"); await b.shot("nk_4_rematch_guest"); say("net"); await stalls(a); await save(a, "net_knight");
}
if (mode === "netsound") {
  const a = await open(url + "?host=1"); const code = await roomCode(); const b = await enterRoom(code); await ready(2); await a.ev("window.__rec = []"); await sleep(1500); console.log("ENTER at", await a.ev("window.__ctx.currentTime")); await a.key("Enter"); for (let i = 0; i < 22; i++) { console.log("shot", i, await a.ev("window.__ctx.currentTime")); await a.shot("ns_" + String(i).padStart(2, "0")); await sleep(120); } await sleep(1500); await save(a, "online_start"); say("net");
}
if (mode === "netend") {
  const a = await open(url); await toSelect(a, true); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.shot("ne_00_host_select"); await a.click(...RONIN); await a.key("Enter"); await sleep(2500); await a.key("Enter");
  const code = await roomCode(); const b = await enterRoom(code); await ready(2); await b.shot("ne_01_guest_lobby"); await a.shot("ne_02_host_lobby"); await a.ev("window.__f.length = 0"); await b.ev("window.__f.length = 0"); await a.ev("window.__s.length = 0"); await b.ev("window.__s.length = 0"); const t0 = Date.now(); const ka = a.key("Enter"); for (let i = 0; i < 14; i++) { const n = String(i).padStart(2, "0"); await Promise.all([a.shot(`nv_${n}_host`), b.shot(`nv_${n}_guest`)]); console.log("online versus shot", n, Date.now() - t0, "ms"); await sleep(250); } await ka; console.log("host starts", await a.ev("JSON.stringify(window.__s)")); await sleep(4000); await gaps(a, "online start, host"); await gaps(b, "online start, guest"); await a.shot("ne_03_fight");
  await dn(b, "d"); for (let i = 0; i < 26 && !net().some((l) => /over|winner/i.test(l)); i++) { await sleep(1000); if (i > 8) { await a.shot(`ne_04_${String(i).padStart(2, "0")}_host`); await b.shot(`ne_04_${String(i).padStart(2, "0")}_guest`); } } await up(b, "d"); await sleep(1500);
  await a.shot("ne_05_host_results"); await b.shot("ne_05_guest_results"); await a.key("Enter"); await sleep(1500); await a.shot("ne_06_host_waits"); await b.shot("ne_06_guest_asked"); await b.key("Enter"); await sleep(7500); await a.shot("ne_07_host_rematch"); await b.shot("ne_07_guest_rematch"); say("net");
}
if (mode === "rejoin") {
  const a = await open(url + "?host=1"); const code = await roomCode(); let b = await enterRoom(code); await sleep(6000); await a.shot("rj_01_host_full"); await b.close(); await sleep(7000); await a.shot("rj_02_host_after_leave");
  b = await enterRoom(code); await sleep(5000); await a.shot("rj_03_host_back"); await b.shot("rj_03_guest_back"); await sleep(12000); await a.shot("rj_04_host_12s"); await b.shot("rj_04_guest_12s"); await a.key("Enter"); await sleep(9000); await a.shot("rj_05_host_fight"); await b.shot("rj_05_guest_fight"); say("net");
}
if (mode === "hostdrop") {
  const a = await open(url + "?host=1", 640, 360); const code = await roomCode(); const b = await enterRoom(code, 640, 360), c = await enterRoom(code, 640, 360); await ready(3); await a.shot("hd_01_host_lobby"); await a.key("Enter"); await sleep(9000); await b.shot("hd_02_before"); const n = net().length; await a.close();
  for (let i = 0; i < 4; i++) { await sleep(2500); await b.shot(`hd_03_${i}_b`); await c.shot(`hd_03_${i}_c`); } await hold(b, "d", 500); await hold(c, "a", 500); await sleep(8000); await b.shot("hd_04_b"); await c.shot("hd_04_c"); console.log("after the host left:\n  " + net().slice(n).join("\n  "));
}
const now = (g) => g.ev("+window.__ctx.currentTime.toFixed(2)");
if (mode === "versus") {
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.down("keyDown", ...K.left); await sleep(400); await g.down("keyUp", ...K.left); await g.tap("1", "Numpad1", 97); await g.click(...GLAD); await g.shot("vs_0_select"); await g.key("Enter"); await sleep(2500); await g.key("q"); await g.key("q");
  await g.ev("window.__s.length = 0"); await g.click(...STAGES.colosseum); const t0 = Date.now(); for (let i = 0; i < 16; i++) { await g.shot("vs_1_auto_" + String(i).padStart(2, "0")); console.log("auto shot", i, Date.now() - t0 + 820, "ms after the click"); await sleep(250); } console.log("sounds", await g.ev("JSON.stringify(window.__s)"));
  await sleep(3000); await hold(g, "a", 5000); await sleep(8000); await g.shot("vs_2_results"); await g.key("Enter"); await burst(g, "vs_3_rematch", 4, 400); await sleep(4500); await hold(g, "a", 5000); await sleep(8000);
  await g.key("Escape"); await sleep(2500); await g.click(...STAGES.temple); await sleep(500); await g.key("w"); await burst(g, "vs_4_key", 9, 350); await sleep(2000); await hold(g, "a", 5000); await sleep(8000);
  await g.key("Escape"); await sleep(2500); await g.click(...STAGES.fjord); await sleep(500); await g.click(480, 300); await burst(g, "vs_5_click", 9, 350); await sleep(2000); await g.key("Escape"); await sleep(600); await g.shot("vs_6_pause_works");
}
if (mode === "kosound") {
  const g = await open(url); await toSelect(g); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.click(...GLAD); await g.click(588, 330); await g.shot("ko_0_select"); await g.key("Enter"); await sleep(2500); await g.key("q"); await g.click(...STAGES.colosseum); await sleep(1200); await g.shot("ko_0_versus"); await g.key("Enter"); await sleep(4000);
  await g.ev("window.__rec = []"); const R = ["ArrowRight", "ArrowRight", 39], mark = async (n) => console.log("MARK", n, await now(g));
  const off = async (who, n) => { await mark(n + " runs"); for (const x of [0, 1]) { if (who === 2) await g.down("keyDown", ...R); else await dn(g, "a"); } await sleep(1100); if (who === 2) await g.down("keyUp", ...R); else await up(g, "a"); await g.shot("ko_" + n + "_a"); await sleep(500); await g.shot("ko_" + n + "_b"); await sleep(6500); await g.shot("ko_" + n + "_c"); };
  await off(2, "1_p2_first"); await off(2, "2_p2_last"); await off(1, "3_p1_first"); await off(1, "4_p1_last"); await sleep(5000); await mark("end"); await save(g, "ko_stocks");
}
if (mode === "kohit") {
  const g = await open(url); await toSelect(g); await g.click(...GLAD); await g.shot("kh_0_select"); await g.key("Enter"); await sleep(2500); await g.key("q"); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(4000); await g.ev("window.__rec = []");
  for (let i = 0; i < 45; i++) { await g.shot("kh_1_" + String(i).padStart(2, "0")); console.log("MARK", i, await now(g)); await sleep(1500); } await save(g, "ko_hits");
}

const CHIEF = [294, 118], TILE = { gladiator: GLAD, ronin: RONIN, knight: [294, 66], chief: CHIEF, huscarl: [418, 66] }, who = (k, d) => TILE[process.env[k] || d], spec = async (g, dir, ms = 80) => { if (dir) await dn(g, dir); await sleep(40); await g.tap("k", "KeyK", 75, ms); if (dir) await up(g, dir); };
const shiftKey = (g, t) => g.down(t, "Shift", "ShiftLeft", 16);
const walkBoth = async (gs, n) => { for (const k of ["d", "a"]) { for (const g of gs) { await shiftKey(g, "keyDown"); await dn(g, k); } await sleep(500); for (const [i, g] of gs.entries()) await g.shot(`${n}_walk_${k}_${i}`); await sleep(500); for (const g of gs) { await up(g, k); await shiftKey(g, "keyUp"); } await sleep(700); } };
const fourSpecials = async (g, n, also) => { for (const [d, name] of [["", "neutral"], ["d", "side"], ["w", "up"], ["s", "down"]]) { await spec(g, d); for (let i = 0; i < 4; i++) { await g.shot(`${n}_${name}_${i}`); if (also && i === 1) await also.shot(`${n}_${name}_${i}_guest`); await sleep(60); } await sleep(1800); } };
if (mode === "chief") {  // him against a CPU Warchief: mouse pick, specials, blows, a KO, results, Again; then picked by the keys
  const g = await open(url); const t0 = Date.now(); await toSelect(g); await g.click(...CHIEF); await g.shot("ch_0_mouse_pick"); await g.click(297, 427); await sleep(300);
  await g.tap("1", "Numpad1", 97); await sleep(400); await g.shot("ch_2_p2_picked");
  await g.key("Enter"); await sleep(2500); await g.ev("window.__f.length = 0"); await g.click(...STAGES.colosseum); await sleep(1200); await g.shot("ch_3_versus"); await g.key("Enter"); await sleep(6500); await gaps(g, "match start");
  await fourSpecials(g, "ch_4"); await hold(g, "d", 500); for (let i = 0; i < 4; i++) { await raw(g, 480, 300, i % 2 ? "right" : "left"); await sleep(250); await g.shot("ch_5_blow" + i); await sleep(400); }
  await g.frames("Warchief match", 6); for (let i = 0; i < 4; i++) { await g.down("keyDown", "ArrowRight", "ArrowRight", 39); await sleep(2500); await g.down("keyUp", "ArrowRight", "ArrowRight", 39); if (!i) await g.shot("ch_6_ko"); await sleep(3500); }
  await sleep(4000); await g.shot("ch_7_results"); await g.key("Enter"); await sleep(6000); await g.shot("ch_8_again"); console.log("memory MB", await g.ev("Math.round((performance.memory||{}).totalJSHeapSize/1e6)")); console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "netchief") {  // drawn online match, both the Warchief, specials on both sides, results, Again
  const a = await open(url); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...who("P1", "chief")); await a.shot("nc_0_select"); await a.key("Enter"); await sleep(2500); await a.key("Enter");
  const code = await roomCode(); const b = await open(url + "?join=" + code); await loaded(b); await sleep(2000); await b.click(...who("P2", "chief")); await b.shot("nc_0_guest_select"); await b.key("Enter"); await sleep(600); await b.key("Enter"); await sleep(1000); await ready(2); await a.key("Enter"); await sleep(900); await a.shot("nc_1_versus_host"); await b.shot("nc_1_versus_guest"); await sleep(6000);
  await walkBoth([a, b], "nc_1b"); await fourSpecials(a, "nc_2", b); await fourSpecials(b, "nc_3", a); await dn(b, "d"); await sleep(18000); await up(b, "d"); await sleep(3000); await a.shot("nc_4_end_host"); await b.shot("nc_4_end_guest");
  await a.key("Enter"); await sleep(1500); await b.key("Enter"); await sleep(7500); await fourSpecials(a, "nc_5_again", b); console.log(net().join("\n")); console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}

if (mode === "winrejoin") {  // three players: match won, one loser leaves and comes back by the code, the rematch must start with all three and stay in sync (with two, the room closes: "Everyone else left")
  const a = await open(url); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...who("P1", "chief")); await a.key("Enter"); await sleep(2500); await a.key("Enter");
  const code = await roomCode(); const join = async (f = who("P2", "chief")) => { const g = await open(url + "?join=" + code); await loaded(g); await sleep(2000); await g.click(...f); await g.key("Enter"); await sleep(600); await g.key("Enter"); return g; };
  const all = async (n, o) => { for (const [k, g] of Object.entries(o)) await g.shot(`wr_${n}_${k}`); };
  const b = await join(); let c = await join(who("P3", "chief")); await ready(3); await a.key("Enter"); await sleep(6500); await dn(b, "d"); await dn(c, "d"); await sleep(28000); await up(b, "d"); await up(c, "d"); await sleep(2000); await all("1_won", { a, b, c });
  await c.close(); await sleep(8000); await all("2_left", { a, b }); c = await join(who("P3", "chief")); await sleep(5000); await all("3_back", { a, b, c });
  const n0 = logs.length; await a.key("Enter"); await sleep(1500); await all("4_asked", { a, b, c }); await b.key("Enter"); await sleep(8500); await all("5_rematch", { a, b, c }); await spec(c, ""); await sleep(300); await all("6_special", { a, b, c }); await walkBoth([a, b, c], "wr_6b"); await fourSpecials(a, "wr_7"); await sleep(6000);
  const m = logs.slice(n0).map((l) => l.match(/^NET seat (\d) frame (\d+)\s+check (\d+) (\w+)/)).filter(Boolean), by = {}; for (const x of m) (by[x[3]] ||= {})[x[1]] = x[4];
  const full = Object.values(by).map((o) => Object.values(o)).filter((o) => o.length === 3), diff = full.filter((o) => new Set(o).size > 1).length; const ok = full.length >= 2 && !diff && !errors.length && !logs.some((l) => /DESYNC/.test(l));
  console.log(logs.slice(n0).filter((l) => /NET|DESYNC/.test(l)).join("\n")); console.log(`rematch checks shared by all three: ${full.length}, mismatches: ${diff}`); console.log("errors", JSON.stringify(errors)); console.log(ok ? "WINREJOIN OK" : "WINREJOIN FAILED"); process.exit(ok ? 0 : 1);
}
if (mode === "fx") {  // WHO: running dust, a charged smash's glow, a strong launch's smoke; every action's time and the sound that came out go to fx_WHO.json / .wav
  const who = process.env.WHO, g = await open(url); await toSelect(g); await g.click(...({ gladiator: GLAD, ronin: RONIN, knight: [294, 66], chief: CHIEF })[who]); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await sleep(300); await g.shot(`fx_${who}_0_select`);
  await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await rec(g); await g.ev("window.__s.length = 0"); const acts = []; const act = async (n) => acts.push([n, await g.ev("window.__ctx.currentTime")]);
  const L = ["ArrowLeft", "ArrowLeft", 37], lmb = () => raw(g, 480, 200);
  await sleep(1000); await act("quiet"); await sleep(800);
  for (let i = 0; i < 4; i++) { await act("whiff"); await lmb(); await sleep(900); }
  await act("jump"); await hold(g, "w", 60); await sleep(1500);
  await dn(g, "d"); await sleep(180); for (let i = 0; i < 4; i++) await g.shot(`fx_${who}_1_run${i}`); await up(g, "d"); await sleep(700);
  for (let r = 0; r < Number(process.env.ROUNDS || 7); r++) { await g.down("keyDown", ...L); await sleep(r ? 1500 : 500); await g.down("keyUp", ...L); await sleep(350); await dn(g, "d"); await g.btn("mousePressed", 480, 200, "right"); await sleep(120); await up(g, "d"); await sleep(250); await g.shot(`fx_${who}_2_charge${r}a`); await sleep(200); await g.shot(`fx_${who}_2_charge${r}b`); await sleep(200); await act("smash"); await g.btn("mouseReleased", 480, 200, "right"); for (let k = 0; k < 5; k++) { await sleep(90); await g.shot(`fx_${who}_3_launch${r}_${k}`); } await sleep(1200); }
  await save(g, "fx_" + who); const t0 = await g.ev("window.__recd[0][0]"), starts = JSON.parse(await g.ev("JSON.stringify(window.__s)")); writeFileSync(`${out}/fx_${who}.json`, JSON.stringify({ t0, acts, starts })); console.log(who, "sound starts straight to the browser:", starts.length);
}
if (mode === "fps") {  // the same two fighters every time (online, WHO against WHO2), the same keys: frame rate standing, then running and hitting
  const T = { gladiator: GLAD, ronin: RONIN, knight: [294, 66], chief: CHIEF }, w1 = T[process.env.WHO || "gladiator"], w2 = T[process.env.WHO2 || "knight"];
  const a = await open(url); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...w1); await a.key("Enter"); await sleep(2500); await a.key("Enter"); const code = await roomCode();
  const b = await open(url + "?join=" + code + "&norender=1"); await sleep(13000); await b.click(...w2); await b.key("Enter"); await sleep(600); await b.key("Enter"); await ready(2); await call("Target.activateTarget", { targetId: a.targetId }); await a.key("Enter"); await sleep(6500);
  await a.frames(process.env.TAG + " standing", 6); let on = true; const go = (async () => { while (on) { for (const [x, y] of [["d", "a"], ["a", "d"]]) { await dn(a, x); await dn(b, y); await sleep(420); await up(a, x); await up(b, y); await raw(a, 480, 200); await raw(b, 480, 200); await sleep(150); } } })();
  await a.frames(process.env.TAG + " running", 12); on = false; await go; await a.shot("fps_" + process.env.TAG); console.log("errors", JSON.stringify(errors)); process.exit(0);
}
if (mode === "early") {  // PICK=x,y: he can be picked, a match against the computer starts, specials and blows
  const g = await open(url), at = process.env.PICK.split(",").map(Number); await toSelect(g); await g.click(...at); await g.shot("ea_0_pick"); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(800); await g.shot("ea_1_versus"); await g.key("Enter"); await sleep(5500); await g.shot("ea_2_start");
  for (const [d, n] of [["", "neutral"], ["d", "side"], ["w", "up"], ["s", "down"]]) { await spec(g, d); await g.shot("ea_3_" + n); await sleep(900); } for (let k = 0; k < 3; k++) { await raw(g, 480, 200, k % 2 ? "right" : "left"); await sleep(120); await g.shot("ea_4_blow" + k); await sleep(700); }
}
if (mode === "jarl") {  // P1 (default the Jarl) against player 2, who stands and walks back in: Stepping Stone from the ground, both hooks, cloak hit and missed, Truce, a held smash, KO, results, Again
  const g = await open(url); await toSelect(g); await g.click(...who("P1", "huscarl")); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await sleep(300); await g.shot("ja_00_pick"); await g.key("Enter"); await sleep(2500); await g.ev("window.__f.length = 0"); await g.click(...STAGES.colosseum); await sleep(1200); await g.shot("ja_01_versus"); await g.key("Enter"); await sleep(6500); await gaps(g, "match start");
  const film = async (n, c = 8, gap = 25) => { for (let i = 0; i < c; i++) { await g.shot(`ja_${n}_${i}`); await sleep(gap); } await sleep(700); };
  const again = async () => { await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await sleep(200); await g.key("Enter"); await sleep(5500); }, slow = process.env.P1 === "chief" ? 1 : 1.2, near = async (ms = 640) => { await hold(g, "d", ms * slow); await sleep(450); };  // every move from a fresh match: the same places each time
  const hud = async () => { const { data } = await call("Page.captureScreenshot", { format: "png", clip: { x: 0, y: 0, width: 960, height: 540, scale: 1 } }, g.sessionId); return g.ev(`(async () => { const i = new Image(); i.src = "data:image/png;base64,${data}"; await i.decode(); const c = document.createElement("canvas"); c.width = 960; c.height = 540; const x = c.getContext("2d"); x.drawImage(i, 0, 0); const d = x.getImageData(235, 470, 4, 40).data; let r = 0; for (let k = 0; k < d.length; k += 4) if (d[k] > 120 && d[k + 1] < 90) r++; return r; })()`); };
  const red = await hud(); console.log("red bar of P1's damage card:", red); if (red < 70) { await g.shot("ja_NO_MATCH"); console.log("NO MATCH STARTED"); process.exit(1); }
  await g.tap("k", "KeyK", 75, 700); await film("02_truce_held", 4);
  if (!process.env.EDGE) {
  await again(); await near(); await spec(g, "w"); await film("03_stone", 10);
  await again(); await near(450); await spec(g, "d"); await film("04_hook", 10);
  await again(); await near(); await spec(g, "s"); await film("05_cloak_foe");
  await again(); await spec(g, "s"); await film("06_cloak_alone", 6);
  await again(); await near(); await dn(g, "space"); await sleep(120); await dn(g, "d"); await sleep(60); await up(g, "d"); await film("06b_roll_through", 8); await up(g, "space"); await sleep(300);
  await again(); await near(); await dn(g, "d"); await g.btn("mousePressed", 480, 200, "right"); await sleep(120); await up(g, "d"); await sleep(350); await g.shot("ja_07_held_a"); await sleep(250); await g.shot("ja_07_held_b"); await g.btn("mouseReleased", 480, 200, "right"); await film("08_smash", 6);
  }
  if (process.env.EDGE) await again(); for (const ms of (process.env.EDGE || "330,395").split(",").map(Number)) { await again(); await dn(g, "a"); await sleep(ms * slow); await up(g, "a"); await sleep(260); await dn(g, "d"); await spec(g, "w"); await film(`09_edge${ms}`, 10); await up(g, "d"); await g.shot(`ja_09_edge${ms}_after`); }
  await again();
  await g.frames("play", 5); for (let i = 0; i < 4; i++) { await g.down("keyDown", "ArrowRight", "ArrowRight", 39); await sleep(2500); await g.down("keyUp", "ArrowRight", "ArrowRight", 39); await sleep(3500); } await sleep(3000); await g.shot("ja_13_results"); await g.key("Enter"); await sleep(6000); await g.shot("ja_14_again");
}
if (mode === "cloak") {  // the cloak frame by frame from the canvas itself: beside a foe, then alone
  const g = await open(url); await toSelect(g); await g.click(...who("P1", "huscarl")); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500);
  const strip = async (n, x, y) => { await g.ev(`(() => { const c = document.querySelector("canvas"), o = document.createElement("canvas"); o.width = 1920; o.height = 1200; const t = o.getContext("2d"); window.__o = o; let k = 0; const f = () => { if (k < 48) { t.drawImage(c, ${x} * c.width / 960, ${y} * c.height / 540, 240 * c.width / 960, 150 * c.height / 540, (k % 8) * 240, Math.floor(k / 8) * 200, 240, 150); k++; requestAnimationFrame(f); } }; requestAnimationFrame(f); })()`); await dn(g, "s"); await sleep(20); await g.tap("k", "KeyK", 75, 50); await up(g, "s"); await sleep(1800); writeFileSync(`${out}/${n}.png`, Buffer.from((await g.ev("window.__o.toDataURL()")).split(",")[1], "base64")); };
  await hold(g, "d", 1000); await sleep(700); await g.shot("cl_place"); await strip("cloak_foe", Number(process.env.X || 380), 180);
}
if (mode === "walk") {  // the walk both ways, every third frame from the canvas
  const g = await open(url); await toSelect(g); await g.click(...who("P1", "huscarl")); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await g.shot("wk_0_start");
  const sh = (t) => g.down(t, "Shift", "ShiftLeft", 16);
  for (const [n, k] of [["right", "d"], ["left", "a"]]) {
    await g.ev(`(() => { const c = document.querySelector("canvas"), o = document.createElement("canvas"); o.width = 1920; o.height = 1440; const t = o.getContext("2d"); window.__o = o; let j = 0; const f = () => { if (j < 108) { if (j % 3 === 0) t.drawImage(c, 160 * c.width / 960, 130 * c.height / 540, 480 * c.width / 960, 360 * c.height / 540, (j / 3 % 6) * 320, Math.floor(j / 18) * 240, 320, 240); j++; requestAnimationFrame(f); } }; requestAnimationFrame(f); })()`);
    await sh("keyDown"); await sleep(60); await hold(g, k, 1600); await sh("keyUp"); await sleep(300); await g.shot("wk_" + n + "_end"); await sleep(1500);
    writeFileSync(`${out}/wk_${n}.png`, Buffer.from((await g.ev("window.__o.toDataURL()")).split(",")[1], "base64"));
  }
}
if (mode === "cpu") {  // the same fighter as the computer: his card is clicked on until his name plate looks like player 1's
  const g = await open(url);
  await toSelect(g); await g.click(...who("P1", "huscarl")); await sleep(700);
  const diff = async () => { const { data } = await call("Page.captureScreenshot", { format: "png", clip: { x: 0, y: 0, width: 960, height: 540, scale: 1 } }, g.sessionId); return g.ev(`(async () => { const i = new Image(); i.src = "data:image/png;base64,${data}"; await i.decode(); const c = document.createElement("canvas"); c.width = 960; c.height = 540; const x = c.getContext("2d"); x.drawImage(i, 0, 0); const A = x.getImageData(105, 441, 100, 18).data, B = x.getImageData(321, 441, 100, 18).data; let d = 0; for (let k = 0; k < A.length; k += 4) d += Math.abs(A[k] - B[k]); return d / 1800; })()`); };
  const seen = []; for (let i = 0; i < 5; i++) { seen.push(await diff()); await g.click(365, 340); await sleep(500); }
  const best = seen.indexOf(Math.min(...seen)); for (let i = 0; i < best; i++) { await g.click(365, 340); await sleep(500); } console.log("plates", seen.map((x) => x.toFixed(1)).join(" "), "-> clicks", best); await g.shot("wk_9cpu_pick");
  await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(4500); await burst(g, "wk_9cpu", 24, 250);
}
// STRIP: the whole canvas every `ms`, 36 pictures of 320 x 180 on one sheet
const strip = async (g, n, act, ms = 50, rest = 700, crop = [0, 0, 960, 540]) => { await g.ev(`(() => { const c = document.querySelector("canvas"), o = document.createElement("canvas"); o.width = 1920; o.height = 1080; const t = o.getContext("2d"); window.__o = o; let k = 0; const t0 = performance.now(), s = c.width / 960; const f = () => { const e = performance.now() - t0; if (e >= k * ${ms}) { t.drawImage(c, ${crop[0]} * s, ${crop[1]} * s, ${crop[2]} * s, ${crop[3]} * s, (k % 6) * 320, Math.floor(k / 6) * 180, 320, 180); t.fillStyle = "#fff"; t.font = "13px sans-serif"; t.fillText(Math.round(e * 0.06), (k % 6) * 320 + 4, Math.floor(k / 6) * 180 + 14); k++; } if (k < 36) requestAnimationFrame(f); else window.__done = 1; }; window.__done = 0; requestAnimationFrame(f); })()`); await act(); for (let i = 0; i < 60 && !(await g.ev("window.__done")); i++) await sleep(100); writeFileSync(`${out}/${n}.png`, Buffer.from((await g.ev("window.__o.toDataURL()")).split(",")[1], "base64")); await sleep(rest); await g.shot(n + "_after"); };
const leap = async (g, k) => { await Promise.all([dn(g, k), g.down("keyDown", ...J)]); await sleep(60); await up(g, k); await sleep(40); await g.down("keyUp", ...J); };  // the direction let go at once: held on, it steers the leap farther
const NP = { atk: ["1", "Numpad1", 97], spec: ["2", "Numpad2", 98], sh: ["3", "Numpad3", 99], sm: ["4", "Numpad4", 100], l: ["ArrowLeft", "ArrowLeft", 37], r: ["ArrowRight", "ArrowRight", 39], u: ["0", "Numpad0", 96] }, pd = (g, k) => g.down("keyDown", ...NP[k]), pu = (g, k) => g.down("keyUp", ...NP[k]);
if (mode === "spec2") {  // the Jarl's new specials against player 2, each from a fresh match; ONLY=regex picks some, RUN = run-in in ms
  const g = await open(url); await toSelect(g); await g.click(...who("P1", "huscarl")); await g.click(297, 427); if (process.env.P2DOWN) { await g.tap("ArrowDown", "ArrowDown", 40); await sleep(300); } await g.tap("1", "Numpad1", 97); await sleep(300); await g.shot("sp_0_pick"); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await g.shot("sp_0_start");
  const again = async () => { await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await sleep(200); await g.key("Enter"); await sleep(5500); }, run = async (ms) => { if (ms) await hold(g, "d", ms); await sleep(600); };
  const c = async (n, ms, act, step, crop) => { if (process.env.ONLY && !new RegExp(process.env.ONLY).test(n)) return; await again(); await run(ms); await g.shot("sp_" + n + "_before"); await strip(g, "sp_" + n, act, step, 700, crop); };
  const S1 = (process.env.RUN || "150").split(",").map(Number), N1 = Number(process.env.NEAR || 768), mash = async (n) => { for (let i = 0; i < n; i++) { await pd(g, "atk"); await sleep(35); await pu(g, "atk"); await sleep(35); } };
  for (const r of S1) { await c("1a_leap" + r, r, () => leap(g, "d"), 80); await c("1b_leap_mash" + r, r, async () => { await leap(g, "d"); await sleep(600); await mash(24); }, 80); await c("1c_leap_shield" + r, r, async () => { await pd(g, "sh"); await leap(g, "d"); await sleep(1300); await pu(g, "sh"); }, 80); await c("2_airleap" + r, r, async () => { await hold(g, "w", 130); await sleep(120); await leap(g, "d"); }, 60); }
  await c("3a_cloak_foe", N1, () => spec(g, "s"), 50); await c("3b_cloak_shield", N1, async () => { await pd(g, "sh"); await sleep(150); await spec(g, "s"); await sleep(900); await pu(g, "sh"); }, 50);
  for (const w of [50, 100, 160]) await c("3c_cloak_struck" + w, N1, () => Promise.all([spec(g, "s"), (async () => { await sleep(w); await pd(g, "atk"); await sleep(50); await pu(g, "atk"); })()]), 50);
  for (const w of [40, 120, 200]) await c("4_cloak_air" + w, N1, async () => { await Promise.all([hold(g, "w", 130), (async () => { await pd(g, "u"); await sleep(130); await pu(g, "u"); })()]); await sleep(w); await spec(g, "s"); }, 50);
  for (const [n, ms] of [["tap", 40], ["half", 420], ["full", 1700]]) await c("5_truce_" + n, Number(process.env.TRUCE || 640), async () => { await g.tap("k", "KeyK", 75, ms); }, n === "full" ? 90 : 45);
  for (const w of [160, 220]) await c("6_nair_short" + w, N1, async () => { await hold(g, "w", 130); await sleep(w); await raw(g, 480, 300); }, 35);
  for (const w of [0, 60, 120]) await c("8_nair_light" + w, 960, async () => { await Promise.all([hold(g, "w", 130), (async () => { await pd(g, "u"); await sleep(130); await pu(g, "u"); })()]); await sleep(w); await raw(g, 480, 300); }, 30);  // both in the air, pressed early
  for (const w of [100, 200, 300]) await c("7_axe" + w, 300, async () => { await pd(g, "spec"); await sleep(50); await pu(g, "spec"); await sleep(w); await spec(g, "s"); }, 45);
}
const sheet2 = (g1, g2, n, act, ms) => Promise.all([strip(g1, n + "_host", act, ms), (async () => { for (let i = 0; i < 14; i++) { await g2.shot(`${n}_guest_${String(i).padStart(2, "0")}`); await sleep(ms); } })()]);
const syncOf = (n0, seats) => { const m = logs.slice(n0).map((l) => l.match(/^NET seat (\d) frame (\d+)\s+check (\d+) (\w+)/)).filter(Boolean), by = {}; for (const x of m) (by[x[3]] ||= {})[x[1]] = x[4]; const full = Object.values(by).map((o) => Object.values(o)).filter((o) => o.length === seats); return [full.length, full.filter((o) => new Set(o).size > 1).length]; };
if (mode === "netspec") {  // two Jarls online: the leap (item 1) and the hand from the cloak (item 3) by each side; both run off between the rounds, which puts them back at the start places
  const a = await open(url); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...TILE.huscarl); await a.key("Enter"); await sleep(2500); await a.key("Enter"); const code = await roomCode();
  const b = await open(url + "?join=" + code); await loaded(b); await sleep(2000); await b.click(...TILE.huscarl); await b.key("Enter"); await sleep(600); await b.key("Enter"); await sleep(1000); await ready(2); const n0 = logs.length; await a.key("Enter"); await sleep(6900);
  const R = Number(process.env.RUN || 150), N1 = Number(process.env.NEAR || 768), apart = async () => { await dn(a, "a"); await dn(b, "d"); await sleep(1500); await up(a, "a"); await up(b, "d"); await sleep(8500); };
  const side = async (me, k, n) => { if (R) await hold(me, k, R); await sleep(600); await sheet2(a, b, `ns_${n}_leap`, () => leap(me, k), 80); }, cloak = async (me, k, n) => { await hold(me, k, N1); await sleep(700); await sheet2(a, b, `ns_${n}_cloak`, () => spec(me, "s"), 60); };
  await side(a, "d", "A1"); await apart(); await side(b, "a", "B1"); await apart(); await apart(); await sleep(3000); await a.shot("ns_end_host"); await a.key("Enter"); await sleep(1500); await b.key("Enter"); await sleep(8300); await a.shot("ns_again_host");
  await cloak(a, "d", "A2"); await sleep(500); await dn(a, "d"); await dn(b, "a"); await sleep(1500); await up(a, "d"); await up(b, "a"); await sleep(8500); await cloak(b, "a", "B2"); await sleep(6000); console.log(logs.slice(n0).filter((l) => /NET|DESYNC/.test(l)).join("\n")); const [f, d] = syncOf(n0, 2); console.log(`checks shared by both (last match counts over the first where the numbers repeat): ${f}, mismatches ${d}`);
  console.log("errors", JSON.stringify(errors)); process.exit(errors.length || d || f < 2 || logs.some((l) => /DESYNC/.test(l)) ? 1 : 0);
}
if (mode === "third") {  // three Jarls online: the first lands a fully held neutral special on the third while the second walks: the walker must not stop. RUN = the step up to the foe, in ms of walking
  const a = await open(url); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...TILE.huscarl); await a.key("Enter"); await sleep(2500); await a.key("Enter"); const code = await roomCode();
  const join = async () => { const g = await open(url + "?join=" + code, 640, 360); await loaded(g); await sleep(2000); await g.click(...TILE.huscarl); await g.key("Enter"); await sleep(600); await g.key("Enter"); return g; };
  const b = await join(), c = await join(); await ready(3); const n0 = logs.length; await a.key("Enter"); await sleep(6900);
  await shiftKey(a, "keyDown"); await hold(a, "d", Number(process.env.RUN || 1500)); await shiftKey(a, "keyUp"); await sleep(600); await a.shot("th_0_before");
  await a.down("keyDown", ...J); await sleep(1300); await shiftKey(b, "keyDown"); await dn(b, "d"); await sleep(150);
  await strip(a, "th_walk", async () => { await a.down("keyUp", ...J); await sleep(900); await up(b, "d"); await shiftKey(b, "keyUp"); }, 34); await sleep(6000);
  const [f, d] = syncOf(n0, 3); console.log(`third: ${f} shared checks, ${d} mismatches`); console.log("errors", JSON.stringify(errors)); process.exit(errors.length || d || !f ? 1 : 0);
}
if (mode === "axe") {  // online: the guest, the Warchief, throws his axe at the Jarl's cloak, at several moments
  const a = await open(url); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...TILE.huscarl); await a.key("Enter"); await sleep(2500); await a.key("Enter"); const code = await roomCode();
  const b = await open(url + "?join=" + code); await loaded(b); await sleep(2000); await b.click(...TILE.chief); await b.key("Enter"); await sleep(600); await b.key("Enter"); await sleep(1000); await ready(2); await a.key("Enter"); await sleep(6900);
  for (const w of (process.env.W || "150,300,450,600").split(",").map(Number)) { await strip(a, "ax_" + w, async () => { await b.down("keyDown", ...J); await sleep(60); await b.down("keyUp", ...J); await sleep(w); await spec(a, "s"); }, 45); await sleep(2500); }
  console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "stuckleave") {  // three Jarls: the third leaves while he is stuck in the floor, comes back for the rematch, and leaves again while he is carried
  const a = await open(url, 640, 360); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 306); await sleep(3500); await a.click(...TILE.huscarl); await a.key("Enter"); await sleep(2500); await a.key("Enter"); const code = await roomCode();
  const join = async () => { const g = await open(url + "?join=" + code, 640, 360); await loaded(g); await sleep(2000); await g.click(...TILE.huscarl); await g.key("Enter"); await sleep(600); await g.key("Enter"); return g; };
  const b = await join(); let c = await join(); await ready(3); let n0 = logs.length; const res = []; await a.key("Enter"); await sleep(6900); await a.shot("sl_0_start");
  const g0 = async (g) => { await g.down("keyDown", ...J); await sleep(70); await g.down("keyUp", ...J); }, quit = async (n, act, wait, who3) => { await act(); await sleep(wait); await Promise.all([a.shot(`sl_${n}_1_a`), who3.shot(`sl_${n}_1_c`)]); await who3.close(); for (let i = 0; i < 12; i++) { await a.shot(`sl_${n}_2_a_${String(i).padStart(2, "0")}`); if (i % 3 === 0) await b.shot(`sl_${n}_2_b_${String(i).padStart(2, "0")}`); await sleep(150); } await sleep(5000); };
  { await shiftKey(b, "keyDown"); await hold(b, "d", Number(process.env.BACK || 450)); await shiftKey(b, "keyUp"); await sleep(600); }  // a small step back, so that the axe and not the body meets him
  await quit("stuck", () => leap(b, "a"), Number(process.env.W1 || 650), c); if (process.env.HALF) { await sleep(9000); const [f, d] = syncOf(n0, 2); console.log(`left while stuck, the two that stayed: ${f} shared checks, ${d} mismatches`); console.log("errors", JSON.stringify(errors)); process.exit(errors.length || d ? 1 : 0); } res.push(["left while stuck, the two that stayed", ...syncOf(n0, 2)]);
  await dn(a, "a"); await dn(b, "d"); await sleep(45000); await up(a, "a"); await up(b, "d"); await sleep(3000); await a.shot("sl_1_over_a"); await b.shot("sl_1_over_b");
  c = await join(); await sleep(5000); await a.shot("sl_2_back_a"); n0 = logs.length; await a.key("Enter"); await sleep(1500); await b.key("Enter"); await sleep(8300); await a.shot("sl_3_rematch_a"); await c.shot("sl_3_rematch_c"); await sleep(9000); res.push(["rematch with all three", ...syncOf(n0, 3)]);
  await quit("carried", async () => { await hold(a, "d", Number(process.env.R2 || 170)); await sleep(400); await dn(a, "s"); await sleep(40); await g0(a); await up(a, "s"); }, Number(process.env.W2 || 230), c); await sleep(12000); res.push(["left while carried, the two that stayed", ...syncOf(n0, 2)]);
  console.log(logs.filter((l) => /NET|DESYNC/.test(l)).join("\n")); for (const r of res) console.log(`${r[0]}: ${r[1]} shared checks, ${r[2]} mismatches`); console.log("errors", JSON.stringify(errors)); process.exit(errors.length || res.some((r) => r[2]) || logs.some((l) => /DESYNC/.test(l)) ? 1 : 0);
}
// ROOMS=ws://127.0.0.1:PORT: another rooms server than the live one
const RQ = process.env.ROOMS ? "rooms=" + process.env.ROOMS : "", hostUp = async (f1, stage = async () => {}) => { const a = await open(url + (RQ ? "?" + RQ : "")); await toSelect(a); await a.key("Escape"); await sleep(2500); await a.click(480, 314); await sleep(3500); await a.click(...TILE[f1]); await a.key("Enter"); await sleep(2500); await stage(a); await a.key("Enter"); return [a, await roomCode()]; };
const joinUp = async (code, f2) => { const b = await open(url + "?join=" + code + (RQ ? "&" + RQ : "")); await loaded(b); await sleep(2000); await b.click(...TILE[f2]); await b.key("Enter"); await sleep(600); await b.key("Enter"); await sleep(1500); return b; };
const netEnd = (n0) => { console.log(logs.slice(n0).filter((l) => /NET|DESYNC/.test(l) && !/frame \d+/.test(l)).map((l) => l.slice(0, 160)).join("\n")); const [f, d] = syncOf(n0, 2); console.log(`shared checks ${f}, mismatches ${d}`); console.log("errors", JSON.stringify(errors)); process.exit(errors.length || d || !f || logs.some((l) => /DESYNC/.test(l)) ? 1 : 0); };
if (mode === "clock") {  // the host picks 3 minutes and 1 stock: the same clock on both, the same end
  const [a, code] = await hostUp("huscarl", async (g) => { await g.shot("cl_0_stage"); await g.key("q"); await g.key("q"); await g.key("t"); await g.shot("cl_1_stage_set"); }); const b = await joinUp(code, "chief"); await ready(2); await a.shot("cl_2_lobby_host"); await b.shot("cl_2_lobby_guest");
  const n0 = logs.length, both = async (n) => { await Promise.all([a.shot(n + "_host"), b.shot(n + "_guest")]); }; await a.key("Enter"); const t0 = Date.now(); await sleep(7500); await both("cl_3_start"); await hold(a, "d", 760); await sleep(300); for (let i = 0; i < 3; i++) { await raw(a, 480, 200); await sleep(500); } await both("cl_4_hit");
  for (const s of [60, 120, 165, 176, 180, 183, 186, 190, 200]) { await sleep(Math.max(0, s * 1000 - (Date.now() - t0))); await both("cl_5_" + String(s).padStart(3, "0")); } netEnd(n0);
}
if (mode === "leave1") {  // one on one: the friend closes his page in the fight; the host is back in his lobby under the same code, and the friend gets in again
  const [a, code] = await hostUp("huscarl"); let b = await joinUp(code, "chief"); await ready(2); await a.key("Enter"); await sleep(12000); await a.shot("lv_0_fight"); await b.close(); const t0 = Date.now(); for (const s of [2, 5, 9, 14]) { await sleep(Math.max(0, s * 1000 - (Date.now() - t0))); await a.shot("lv_1_" + String(s).padStart(2, "0") + "s"); }
  await sleep(Number(process.env.AWAY || 0)); const n1 = logs.length; b = await joinUp(code, "gladiator"); for (let i = 0; i < 80 && !logs.slice(n1).some((l) => /lobby 2 players ready/.test(l)); i++) await sleep(250); await sleep(1000); await a.shot("lv_2_back_host"); await b.shot("lv_2_back_guest"); await a.key("Enter"); await sleep(9000); await a.shot("lv_3_fight_host"); await b.shot("lv_3_fight_guest"); await hold(b, "a", 600); await raw(b, 480, 200); await sleep(12000); await a.shot("lv_4_host"); await b.shot("lv_4_guest"); netEnd(n1);
}
if (mode === "f8") {  // the guest has F8's screen open when the host starts: it closes and he can play; then F8 in the fight
  const [a, code] = await hostUp("huscarl"), b = await joinUp(code, "chief"), F8 = ["F8", "F8", 119, 80]; await ready(2); const n0 = logs.length; await b.tap(...F8); await sleep(800); await b.shot("f8_0_lobby_open"); await a.key("Enter"); await sleep(1500); await b.shot("f8_1_splash"); await sleep(6000); await b.shot("f8_2_fight"); await hold(b, "a", 700); await b.shot("f8_3_walked"); await raw(b, 480, 200); await sleep(150); await b.shot("f8_4_hit");
  await sleep(1500); await b.tap(...F8); await sleep(800); await b.shot("f8_5_fight_open"); await hold(b, "a", 500); await b.shot("f8_6_keys_do_not_move"); await b.key("Escape"); await sleep(800); await b.shot("f8_7_closed"); await hold(b, "d", 500); await b.shot("f8_8_moves_again"); await sleep(8000); netEnd(n0);
}
if (mode === "off1") {  // offline: how to play and all fighters' pages, credits, training with its pause rows. MEM: the page's processes after each step
  const g = await open(url), mem = async (n) => { const p = (await call("SystemInfo.getProcessInfo")).processInfo; const ids = p.filter((x) => ["renderer", "GPU"].includes(x.type)); const { execFileSync } = await import("node:child_process"); const o = execFileSync("powershell", ["-NoProfile", "-Command", `Get-Process -Id ${ids.map((x) => x.id).join(",")} -ErrorAction SilentlyContinue | % { "$($_.Id) $([int]($_.PrivateMemorySize64/1MB))" }`]).toString().trim().split(/\r?\n/).map((l) => l.split(" ")); console.log("MEM", n, ["renderer", "GPU"].map((t) => t + " " + ids.filter((x) => x.type === t).reduce((m, x) => Math.max(m, +(o.find((y) => +y[0] === x.id)?.[1] || 0)), 0) + " MB").join(", ")); };
  await toSelect(g); await mem("fighter select"); await g.key("Escape"); await sleep(2500); await mem("menu");
  if (!process.env.LIVEOLD) {
    await g.click(584, 262); await sleep(1500); await g.shot("of_1_how"); for (const [i, x] of (process.env.TABS || "").split(",").filter(Boolean).map(Number).entries()) { await g.click(x, Number(process.env.TABY)); await sleep(2500); await g.shot(`of_2_page${i}_a`); await sleep(1500); await g.shot(`of_2_page${i}_b`); await mem("moves page " + i); } await g.key("Escape"); await sleep(1500);
    await mem("menu again"); await g.click(584, 418); await sleep(1500); await g.shot("of_3_credits"); await sleep(3000); await g.shot("of_3_credits_b"); await g.key("Escape"); await sleep(1500); await g.click(375, 418); await sleep(1500); await g.shot("of_4_controls"); await g.key("Escape"); await sleep(1500);
    await g.click(375, 262); await sleep(3000); await g.shot("of_5_tr_select"); await g.click(...who("P1", "huscarl")); await g.key("Enter"); await sleep(2500); await g.shot("of_5_tr_stage"); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(4000); await g.shot("of_6_training"); await mem("training");
    await g.key("Escape"); await sleep(800); await g.shot("of_7_pause"); const B = (process.env.BTN || "").split(";").filter(Boolean).map((x) => x.split(",").map(Number)); if (B.length) { await g.click(...B[0]); await g.shot("of_7_dummy1"); await g.click(...B[1]); await g.click(...B[1]); await g.click(...B[1]); await g.click(...B[2]); await g.shot("of_7_set"); await g.key("Escape"); await sleep(600); await hold(g, "d", 560); await sleep(600); await strip(g, "of_8_areas", async () => { await raw(g, 480, 200); await sleep(700); await spec(g, "s"); await sleep(1500); }, 90); await sleep(3000); await g.shot("of_8_damage_back");
      await g.key("Escape"); await sleep(600); await g.click(...B[0]); await g.shot("of_9_fights"); await g.key("Escape"); await sleep(4000); await g.shot("of_9_dummy_fights"); await g.key("Escape"); await sleep(600); if (B[3]) { await g.click(...B[3]); await sleep(1200); await g.shot("of_9_pause_moves"); await g.key("Escape"); await sleep(800); await g.shot("of_9_pause_back"); } }
  }
  console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "crackle") {  // THROTTLE=n slows the page's thread, BURN=n keeps n processes busy: the engine's skipped blocks beside the long frames
  const T = process.env.TAG || "x"; const kids = []; for (let i = 0; i < +(process.env.BURN || 0); i++) kids.push(spawn(process.execPath, ["-e", "for(;;){}"])); process.on("exit", () => kids.forEach((k) => k.kill()));
  const g = await open(url); await loaded(g); if (process.env.THROTTLE) await call("Emulation.setCPUThrottlingRate", { rate: +process.env.THROTTLE }, g.sessionId);
  console.log(T, "isolated", await g.ev("crossOriginIsolated"), "gl", await g.ev("(() => { const c = document.createElement('canvas').getContext('webgl2'), e = c.getExtension('WEBGL_debug_renderer_info'); return c.getParameter(e.UNMASKED_RENDERER_WEBGL); })()"), "engine counter", await g.ev("window.__spied"), "latency", await g.ev("[__ctx.sampleRate, __ctx.baseLatency, __ctx.outputLatency].join(' ')"));
  const seg = async (n, f) => { await rec(g); await f(); const r = JSON.parse(await g.ev(`(() => { const R = window.__rec, k = window.__t0[1] - window.__t0[0] / 1000, u = R.flatMap((x) => x[3]).filter((t) => t >= window.__t0[1]), F = window.__f, gp = F.slice(1).map((x, i) => [F[i][0] / 1000 + k, x[0] / 1000 + k]); const long = gp.filter((x) => x[1] - x[0] > 0.04); const holes = []; for (const t of u) { const h = holes.at(-1); if (h && t - h[1] < 0.004) h[1] = t; else holes.push([t, t]); }
      const by = holes.filter((h) => long.some((x) => h[0] > x[0] && h[0] < x[1] + 0.06)).length; let pk = 0, over = 0, jump = 0, pl = 0; for (const x of R) for (let c = 1; c < 3; c++) for (let j = 0; j < 4096; j++) { const a = Math.abs(x[c][j]); if (a > pk) pk = a; if (a > 1) over++; } for (const x of R) for (let j = 1; j < 4096; j++) if (Math.abs(x[1][j] - x[1][j - 1]) > 0.1) jump++;
      const w = F.map((x) => x[1]).sort((a, b) => a - b), secs = (performance.now() - window.__t0[0]) / 1000; return JSON.stringify({ secs: +secs.toFixed(1), holes: holes.length, "holes/s": +(holes.length / secs).toFixed(2), "ms lost": Math.round(u.length * 128000 / window.__ctx.sampleRate), "holes at a long frame": by, fps: Math.round(F.length / secs), "frames >40 ms": long.length, ">50": gp.filter((x) => x[1] - x[0] > 0.05).length, "work p50": +(w[w.length >> 1] || 0).toFixed(1), "work p95": +(w[Math.floor(w.length * .95)] || 0).toFixed(1), "buffered ms p50/max": (() => { const d = R.flatMap((x) => x[4]).sort((a, b) => a - b); return d.length ? d[d.length >> 1].toFixed(0) + "/" + d.at(-1).toFixed(0) : "-"; })(), "peak dBFS": +(20 * Math.log10(pk || 1e-6)).toFixed(1), over0: over, jumps: jump }); })()`)); console.log(T, n, JSON.stringify(r)); if (process.env.WAV) await save(g, T + "_" + n); else await g.ev("window.__rec = null"); };
  await g.click(480, 510); await sleep(3500); await seg("title", () => sleep(12000)); await g.key("Enter"); await sleep(3500); await seg("select", async () => { for (let i = 0; i < 12; i++) { await g.move(120 + 62 * (i % 6), 66); await sleep(600); } });
  await g.click(...TILE.huscarl); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await g.shot("ck_" + T);
  await seg("fight", async () => { const end = Date.now() + 22000; while (Date.now() < end) for (const k of ["d", "a"]) { await dn(g, k); await sleep(420); await up(g, k); await raw(g, 480, 200); await sleep(150); await raw(g, 480, 200, "right", 200); await sleep(250); } });
  const pi = (await call("SystemInfo.getProcessInfo")).processInfo.filter((x) => ["renderer", "GPU"].includes(x.type)); const { execFileSync } = await import("node:child_process"); console.log(T, "MB", pi.map((x) => x.type + " " + execFileSync("powershell", ["-NoProfile", "-Command", `[int]((Get-Process -Id ${x.id}).PrivateMemorySize64/1MB)`]).toString().trim()).join(", "));
  console.log(T, "errors", JSON.stringify(errors)); process.exit(0);
}
if (mode === "theme") {  // LOCKED=1: sound is locked until the first click, as in a real browser: the title's theme and the way into the select
  const g = await open(url); await loaded(g); await sleep(3000); console.log("before the click", await g.ev("window.__ctx && window.__ctx.state")); await g.shot("tm_0_title"); await g.ev("window.__rec = []"); await sleep(300);
  await g.click(480, 510); const t = async (n) => console.log("MARK", n, await now(g), await g.ev("window.__ctx.state")); await t("clicked (1 s ago)"); await sleep(5000); await g.shot("tm_1"); await t("Enter"); await g.key("Enter"); await sleep(6000); await g.shot("tm_2"); await t("Escape"); await g.key("Escape"); await sleep(4000); await g.shot("tm_3"); await t("end"); await save(g, "tm"); console.log("errors", JSON.stringify(errors)); process.exit(0);
}
if (mode === "trio") {  // a local fight with each of the three against a player 2 who walks back in: every kind of blow, filmed
  for (const w of (process.env.ONLY || "gladiator,chief,huscarl").split(",")) { const g = await open(url); await toSelect(g); await g.click(...TILE[w]); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await sleep(300); await g.shot(`tr_${w}_0pick`); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6200); await hold(g, "d", 768); await sleep(300);
    const back = async () => { await pd(g, "l"); await sleep(420); await pu(g, "l"); await sleep(200); };
    await strip(g, `tr_${w}_1`, async () => { for (let i = 0; i < 3; i++) { await raw(g, 480, 200); await sleep(230); } await sleep(500); await back(); await raw(g, 480, 200, "right", 300); await sleep(900); }, 75, 1500);
    await back(); await back(); await strip(g, `tr_${w}_2`, async () => { await spec(g, ""); await sleep(900); await back(); await spec(g, "s"); await sleep(900); await spec(g, "d"); await sleep(900); }, 90, 200); await g.close(); }
  console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
}
if (mode === "perf") {  // one build's speed and memory: the Jarl against a player 2 Warchief, standing, then running and hitting
  const g = await open(url), mem = async (n) => { const p = (await call("SystemInfo.getProcessInfo")).processInfo; const ids = p.filter((x) => ["renderer", "GPU"].includes(x.type)); const { execFileSync } = await import("node:child_process"); const o = execFileSync("powershell", ["-NoProfile", "-Command", `Get-Process -Id ${ids.map((x) => x.id).join(",")} -ErrorAction SilentlyContinue | % { "$($_.Id) $([int]($_.PrivateMemorySize64/1MB))" }`]).toString().trim().split(/\r?\n/).map((l) => l.split(" ")); console.log("MEM", n, ["renderer", "GPU"].map((t) => t + " " + ids.filter((x) => x.type === t).reduce((m, x) => Math.max(m, +(o.find((y) => +y[0] === x.id)?.[1] || 0)), 0) + " MB").join(", ")); }; const T = process.env.TAG;
  await toSelect(g); await mem(T + " select"); await g.click(...TILE.huscarl); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await gaps(g, T + " match start"); await mem(T + " fight"); await g.frames(T + " standing", 6);
  let on = true; const go = (async () => { while (on) { for (const k of ["d", "a"]) { await dn(g, k); await pd(g, k === "d" ? "l" : "r"); await sleep(420); await up(g, k); await pu(g, k === "d" ? "l" : "r"); await raw(g, 480, 200); await sleep(150); } } })(); await g.frames(T + " running", 12); on = false; await go; await mem(T + " after");
  if (process.env.CLOSE) { if (process.env.CLOSE === "2") await g.shot("pf_x"); await sleep(800); await g.key("Escape"); await sleep(500); await g.key("ArrowDown"); await g.key("Enter"); await sleep(200); await g.key("Enter"); await sleep(5500); await hold(g, "d", 768); await sleep(300); await strip(g, "pf_close", async () => { await raw(g, 480, 200, "right", 300); await sleep(700); await hold(g, "d", 500); await raw(g, 480, 200); }, 60, 300, [340, 150, 520, 292]); }
  console.log("errors", JSON.stringify(errors)); process.exit(0);
}
if (mode === "mark") {  // one blow each way, the canvas at full size every frame from the hit on: 24 pictures of 480 x 270 round the fighters
  const g = await open(url); await toSelect(g); await g.click(...who("P1", "huscarl")); await g.click(297, 427); await g.tap("1", "Numpad1", 97); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(1200); await g.key("Enter"); await sleep(6500); await hold(g, "d", 768); await sleep(400);
  for (const [n, act] of [["jab", () => raw(g, 480, 200)], ["smash", () => raw(g, 480, 200, "right", 500)]]) { await strip(g, "mk_" + n, act, 16, 1500, [400, 180, 320, 180]); await pd(g, "l"); await sleep(250); await pu(g, "l"); await sleep(500); }
  console.log("errors", JSON.stringify(errors)); process.exit(0);
}
if (mode === "look") {  // the menu and its new screens, one picture each
  const g = await open(url); await toSelect(g); await g.shot("lk_0_after_select"); await g.key("Escape"); await sleep(2500); await g.shot("lk_1_menu"); process.exit(0);
}
if (mode === "quick") {  // he can be picked and a match starts
  const g = await open(url); await toSelect(g); await g.click(...who("P1", "chief")); await g.shot("qk_0_pick"); await g.key("Enter"); await sleep(2500); await g.click(...STAGES.colosseum); await sleep(800); await g.key("Enter"); await sleep(6000); await spec(g, ""); await g.shot("qk_1_fight"); await spec(g, "d"); await g.shot("qk_2_fight");
}
console.log("errors", JSON.stringify(errors)); process.exit(errors.length ? 1 : 0);
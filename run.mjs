import { spawn } from "node:child_process";
const [url, name] = process.argv.slice(2), port = 9400 + Math.floor(Math.random() * 500);
const b = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--remote-debugging-port=" + port,
  "--window-size=320,180", "--user-data-dir=/tmp/edge" + port, "--autoplay-policy=no-user-gesture-required", "--no-first-run", "--disable-extensions", "about:blank"]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let page;
for (let i = 0; i < 100 && !page; i++) { await sleep(500); try { page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === "page"); } catch {} }
const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
let id = 0, part = "", rounds = 0; const waiting = new Map();
const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
const done = (code) => { b.kill(); process.exit(code); };
async function stop() {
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
  if (m.method !== "Runtime.consoleAPICalled") return;
  const text = m.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
  if (/^PROBE|ERROR|error/.test(text)) console.log(name, text.slice(0, 700));
  const mark = text.match(/^PROBE (start|fight|end)$/);
  if (mark) { const was = mark[1]; await stop(); if (was === "end") done(0); part = was; if (was === "start") rounds++; await call("Profiler.start"); }
};
await call("Runtime.enable"); await call("Profiler.enable"); await call("Profiler.setSamplingInterval", { interval: 1000 });
await call("Page.navigate", { url });
setTimeout(() => { console.log(name, "TIME IS UP"); done(1); }, 400000);

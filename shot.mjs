// Opens the web build in Edge and takes a picture every few seconds: node shot.mjs <url> <seconds> <folder>
import { spawn } from "node:child_process";
import { writeFileSync } from "node:fs";
const [url, secs, to] = [process.argv[2], +process.argv[3], process.argv[4]];
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const b = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--remote-debugging-port=9444", "--window-size=1280,720", "--user-data-dir=/tmp/edge", "--no-first-run", "about:blank"]);
let page;
for (let i = 0; i < 60 && !page; i++) { await sleep(1000); try { page = (await (await fetch("http://127.0.0.1:9444/json/list")).json()).find((t) => t.type === "page"); } catch {} }
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0; const waiting = new Map();
ws.onmessage = (e) => { const m = JSON.parse(e.data);
  if (waiting.has(m.id)) { waiting.get(m.id)(m.result); waiting.delete(m.id); }
  if (m.method === "Runtime.consoleAPICalled") console.log(m.params.args.map((a) => a.value ?? a.description ?? "").join(" ").slice(0, 300));
  if (m.method === "Runtime.exceptionThrown") console.log("UNCAUGHT", JSON.stringify(m.params.exceptionDetails).slice(0, 600)); };
const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); setTimeout(r, 30000, null); ws.send(JSON.stringify({ id, method, params })); });
await call("Runtime.enable"); await call("Page.enable");
await call("Emulation.setDeviceMetricsOverride", { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
await call("Page.navigate", { url });
const start = Date.now();
for (let n = 0; Date.now() - start < secs * 1000; n++) {
  await sleep(6000);
  const s = await call("Page.captureScreenshot", { format: "png" });
  console.log("SHOT", n, Math.round((Date.now() - start) / 1000), "s", !!s?.data);
  if (s?.data) writeFileSync(`${to}/${String(n).padStart(2, "0")}.png`, Buffer.from(s.data, "base64"));
}
b.kill(); process.exit(0);

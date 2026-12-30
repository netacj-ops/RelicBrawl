// still.mjs <shots folder>: the web build drawn in Edge: a fight of all eight fighters, and the Knight's win screen. Page n's start words are put into the served page by the workflow (a.html, b.html).
import { spawn } from "node:child_process"; import { writeFileSync } from "node:fs";
const sleep = (ms) => new Promise((r) => setTimeout(r, ms)), out = process.argv[2];
for (const [name, secs] of [["a", 300], ["b", 420]]) {
  const port = name === "a" ? 9501 : 9502;
  const edge = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--window-size=980,640", "--no-first-run",
    "--remote-debugging-port=" + port, "--user-data-dir=/tmp/edge_" + name, "--autoplay-policy=no-user-gesture-required", `http://127.0.0.1:8775/${name}.html`]);
  let page; for (let i = 0; i < 60 && !page; i++) { await sleep(1000); try { page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === "page"); } catch {} }
  const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
  let id = 0; const waiting = new Map();
  ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id) { waiting.get(m.id)?.(m.result); return; }
    if (m.method === "Runtime.consoleAPICalled") console.log(name, m.params.args.map((a) => a.value ?? a.description ?? "").join(" ").slice(0, 300));
    if (m.method === "Runtime.exceptionThrown") console.log(name, "UNCAUGHT", m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text); };
  const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); setTimeout(r, 30000, {}); ws.send(JSON.stringify({ id, method, params })); });
  await call("Runtime.enable");
  for (let s = 30; s <= secs; s += 30) { await sleep(30000); const shot = await call("Page.captureScreenshot", { format: "png" }); if (shot?.data) writeFileSync(`${out}/${name}_${s}.png`, Buffer.from(shot.data, "base64")); }
  edge.kill();
}
process.exit(0);

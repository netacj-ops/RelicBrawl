// blow.mjs <shots folder> <spot>: one finishing blow on Mont-Saint-Michel, Full light, new build (8775) and old (8776), the Jarl and the Medjay as losers; probe.gd holds each frame and says when to take a picture
import { spawn } from "node:child_process"; import { writeFileSync } from "node:fs";
const out = process.argv[2], sleep = (ms) => new Promise((r) => setTimeout(r, ms)), t0 = Date.now();
for (const [name, port, page, web] of [["new_jarl", 9501, "a", 8775], ["old_jarl", 9502, "a", 8776], ["new_medjay", 9503, "b", 8775], ["old_medjay", 9504, "b", 8776]]) {
  const edge = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--window-size=1600,1000", "--no-first-run",
    "--remote-debugging-port=" + port, "--user-data-dir=/tmp/edge_" + name, "--autoplay-policy=no-user-gesture-required", "about:blank"]);
  let tab; for (let i = 0; i < 60 && !tab; i++) { await sleep(1000); try { tab = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === "page"); } catch {} }
  const ws = new WebSocket(tab.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
  let id = 0, over = false; const waiting = new Map();
  const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); setTimeout(r, 30000, {}); ws.send(JSON.stringify({ id, method, params })); });
  const say = (s) => console.log(name, ((Date.now() - t0) / 1000).toFixed(1) + "s", s.slice(0, 400));
  const shot = async (n) => { const s = await call("Page.captureScreenshot", { format: "png" }); if (s?.data) writeFileSync(`${out}/${name}_${n}.png`, Buffer.from(s.data, "base64")); say((s?.data ? "shot " : "NO shot ") + n); };
  ws.onmessage = (e) => { const m = JSON.parse(e.data), p = m.params; if (m.id) { waiting.get(m.id)?.(m.result); return; }
    if (m.method === "Runtime.consoleAPICalled") { const s = p.args.map((a) => a.value ?? a.description ?? "").join(" "); say(`[${p.type}] ` + s);
      if (s.startsWith("SHOT ")) shot(s.slice(5).trim()); if (s.startsWith("TEST end") || s.startsWith("TEST no burst")) over = true; }
    if (m.method === "Log.entryAdded") say(`[browser ${p.entry.level}] ${p.entry.text} ${p.entry.url ?? ""}`);
    if (m.method === "Runtime.exceptionThrown") say("UNCAUGHT " + (p.exceptionDetails.exception?.description ?? p.exceptionDetails.text)); };
  await call("Runtime.enable"); await call("Log.enable");
  await call("Page.navigate", { url: `http://127.0.0.1:${web}/${page}.html?size=full&light=full` });
  for (let i = 0; i < 1300 && !over; i++) await sleep(200);
  if (!over) say("NOT SEEN in 260 s: the end of the blow");
  await sleep(1500); await shot("last"); edge.kill();
}
process.exit(0);

// late.mjs <export folder> <shots folder>: the cut web build in Edge. l: Harlech while its own pack is held back, the win screen, then the pack let in under the versus screen and the same fight again; c: all eight on the Causeway, Full light; s: the Causeway, Simple light.
import { spawn } from "node:child_process"; import { writeFileSync, readFileSync } from "node:fs";
const [, , folder, out] = process.argv, sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const later = JSON.parse(readFileSync(folder + "/index.html", "utf8").match(/LATER = JSON\.parse\('(\[.*?\])'\)/)[1]);
console.log("packs behind the first:", later.length, later.map(([g, b]) => `${g} ${(b / 1e6).toFixed(1)}`).join(", "));
const others = new Set(later.filter((p) => p[0] !== "map/harlech").flatMap((p) => p[3].map((x) => x[0])));
const kept = later.find((p) => p[0] === "map/harlech")[3].map((x) => x[0]).filter((f) => !others.has(f));
if (!kept.length) throw new Error("no piece of its own to hold back");
console.log("held back:", kept.length, "pieces of map/harlech");
const t0 = Date.now();
async function open(name, query, port, hold) {
  const edge = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--window-size=980,640", "--no-first-run",
    "--remote-debugging-port=" + port, "--user-data-dir=/tmp/edge_" + name, "--autoplay-policy=no-user-gesture-required", "about:blank"]);
  let page; for (let i = 0; i < 60 && !page; i++) { await sleep(1000); try { page = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === "page"); } catch {} }
  const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
  let id = 0, open = !hold; const waiting = new Map(), lines = [], held = [];
  const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); setTimeout(r, 30000, {}); ws.send(JSON.stringify({ id, method, params })); });
  const say = (s) => { lines.push(s); console.log(name, ((Date.now() - t0) / 1000).toFixed(0) + "s", s.slice(0, 400)); };
  ws.onmessage = (e) => { const m = JSON.parse(e.data), p = m.params; if (m.id) { waiting.get(m.id)?.(m.result); return; }
    if (m.method === "Fetch.requestPaused") { if (open) call("Fetch.continueRequest", { requestId: p.requestId }); else { held.push(p.requestId); say("held " + p.request.url.split("/").pop()); } }
    if (m.method === "Runtime.consoleAPICalled") say(`[${p.type}] ` + p.args.map((a) => a.value ?? a.description ?? "").join(" "));
    if (m.method === "Log.entryAdded") say(`[browser ${p.entry.level}] ${p.entry.text} ${p.entry.url ?? ""}`);
    if (m.method === "Runtime.exceptionThrown") say("UNCAUGHT " + (p.exceptionDetails.exception?.description ?? p.exceptionDetails.text)); };
  await call("Runtime.enable"); await call("Log.enable");
  if (hold) await call("Fetch.enable", { patterns: kept.map((f) => ({ urlPattern: "*pck/" + f + "*" })) });
  await call("Page.navigate", { url: `http://127.0.0.1:8775/${name}.html${query}` });
  const shot = async (n) => { const s = await call("Page.captureScreenshot", { format: "png" }); if (s?.data) { writeFileSync(`${out}/${name}_${n}.png`, Buffer.from(s.data, "base64")); say("shot " + n); } else say("NO shot " + n); };
  return { say, shot, edge,
    burst: async (n) => { for (let k = 0; k < 4; k++) { await shot(n + "_" + k); await sleep(400); } },
    until: async (text, secs, from = 0) => { for (let i = 0; i < secs * 5; i++) { if (lines.slice(from).some((l) => l.includes(text))) return true; await sleep(200); } say(`NOT SEEN in ${secs} s: ${text}`); return false; },
    now: () => lines.length,
    key: async (k, vk) => { say("key " + k); const p = { key: k, code: k, windowsVirtualKeyCode: vk }; await call("Input.dispatchKeyEvent", { type: "keyDown", ...p }); await sleep(150); await call("Input.dispatchKeyEvent", { type: "keyUp", ...p }); },
    letIn: () => { open = true; say(`let in, ${held.length} requests were waiting`); for (const r of held) call("Fetch.continueRequest", { requestId: r }); },
    state: async () => { const s = JSON.parse((await call("Runtime.evaluate", { expression: "window.relicPacks.state()", returnByValue: true })).result.value); say(`packs in: ${Object.values(s.packs).filter((p) => p[2] === 1).length} of ${Object.keys(s.packs).length}, stalled ${s.stalled}, gone ${s.gone}`); } };
}
const L = await open("l", "?size=full&light=full", 9501, true);
await L.until("TEST mounted fighter/huscarl", 120); await sleep(15000); await L.burst("1still"); await sleep(12000); await L.burst("2still");
await L.until("TEST results", 400); await sleep(15000); await L.shot("3win_held"); await sleep(3000); await L.shot("3win_held_b"); await L.state();
await L.key("Escape", 27); await sleep(6000); await L.shot("4select");
let from = L.now(); L.letIn(); await L.key("Enter", 13);
await L.until("TEST versus", 30, from); await sleep(700); await L.shot("5versus");
await L.until("TEST map alive", 40, from); await L.until("TEST versus over", 40, from); await sleep(9000);
await L.burst("6alive"); await sleep(12000); await L.burst("7alive");
await L.until("TEST results", 400, from); await sleep(15000); await L.shot("8win_in"); await sleep(4000); await L.shot("8win_in_b"); await L.state(); L.edge.kill();
for (const [name, light, secs, port] of [["c", "full", 125, 9502], ["s", "simple", 75, 9503]]) {
  const P = await open(name, "?size=full&light=" + light, port, false);
  await P.until("TEST mounted fighter/huscarl", 120);
  for (let t = 25; t <= secs; t += 25) { await sleep(25000); await P.shot(t); }
  await P.burst("end"); await P.state(); P.edge.kill();
}
process.exit(0);

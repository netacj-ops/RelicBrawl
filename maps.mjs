// maps.mjs <export folder> <shots folder>: every map in the cut web build in Edge, new on 8775 and master on 8776
import { spawn } from "node:child_process"; import { writeFileSync, readFileSync } from "node:fs";
const [, , folder, out] = process.argv, sleep = (ms) => new Promise((r) => setTimeout(r, ms)), t0 = Date.now();
const later = JSON.parse(readFileSync(folder + "/index.html", "utf8").match(/LATER = JSON\.parse\('(\[.*?\])'\)/)[1]);
console.log("packs behind the first:", later.length, later.map(([g, b]) => `${g} ${(b / 1e6).toFixed(1)}`).join(", "));
const his = [];
const whose = new Map(); for (const [g, , , list] of later) for (const [f] of list) whose.set(f, [...(whose.get(f) ?? []), g]);
async function open(name, page, port, holding, web = 8775) {
  const edge = spawn("/usr/bin/microsoft-edge", ["--headless=new", "--no-sandbox", "--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--window-size=1296,820", "--no-first-run",
    "--remote-debugging-port=" + port, "--user-data-dir=/tmp/edge_" + name, "--autoplay-policy=no-user-gesture-required", "about:blank"]);
  let tab; for (let i = 0; i < 60 && !tab; i++) { await sleep(1000); try { tab = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((x) => x.type === "page"); } catch {} }
  const ws = new WebSocket(tab.webSocketDebuggerUrl); await new Promise((r) => (ws.onopen = r));
  let id = 0, let_in = !holding; const waiting = new Map(), lines = [], held = [], asked = new Set();
  const call = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); setTimeout(r, 30000, {}); ws.send(JSON.stringify({ id, method, params })); });
  const say = (s) => { lines.push(s); console.log(name, ((Date.now() - t0) / 1000).toFixed(0) + "s", s.slice(0, 500)); };
  const shot = async (n) => { const s = await call("Page.captureScreenshot", { format: "png" }); if (s?.data) writeFileSync(`${out}/${name}_${n}.png`, Buffer.from(s.data, "base64")); say((s?.data ? "shot " : "NO shot ") + n); };
  ws.onmessage = (e) => { const m = JSON.parse(e.data), p = m.params; if (m.id) { waiting.get(m.id)?.(m.result); return; }
    if (m.method === "Fetch.requestPaused") { if (let_in) call("Fetch.continueRequest", { requestId: p.requestId }); else { held.push(p.requestId); say("held " + p.request.url.split("/").pop()); } }
    if (m.method === "Network.requestWillBeSent") for (const g of whose.get(p.request.url.split("/").pop()) ?? []) if (!asked.has(g)) { asked.add(g); say("asked for " + g); }
    if (m.method === "Runtime.consoleAPICalled") { const s = p.args.map((a) => a.value ?? a.description ?? "").join(" "); say(`[${p.type}] ` + s); if (s.startsWith("SHOT ")) shot(s.slice(5).trim()); if (s.startsWith("PNG ")) { const [, n, b] = s.split(" "); writeFileSync(`${out}/${n}.png`, Buffer.from(b, "base64")); } }
    if (m.method === "Log.entryAdded") say(`[browser ${p.entry.level}] ${p.entry.text} ${p.entry.url ?? ""}`);
    if (m.method === "Runtime.exceptionThrown") say("UNCAUGHT " + (p.exceptionDetails.exception?.description ?? p.exceptionDetails.text)); };
  await call("Runtime.enable"); await call("Log.enable"); await call("Network.enable");
  if (holding) await call("Fetch.enable", { patterns: his.map((f) => ({ urlPattern: "*pck/" + f + "*" })) });
  await call("Page.navigate", { url: `http://127.0.0.1:${web}/${page}.html${name === "t" ? "" : "?size=full&light=full"}` });
  return { say, shot, letIn: () => { let_in = true; say(`let in, ${held.length} requests were waiting`); for (const r of held) call("Fetch.continueRequest", { requestId: r }); },
    until: async (text, secs) => { for (let i = 0; i < secs * 5; i++) { if (lines.some((l) => l.includes(text))) return true; await sleep(200); } say(`NOT SEEN in ${secs} s: ${text}`); return false; },
    close: async () => { await sleep(3000); edge.kill(); } };
}
const T = await open("t", "index", 9500, false); await T.until("asked for song/", 150); await sleep(2000); await T.close();
let port = 9501;
const run = async (name, page, end, secs, web) => { const P = await open(name, page, port++, false, web); if (!(await P.until(end, secs))) await P.shot("stuck"); await P.close(); };
await run("full", "a", "[log] TEST end maps", 700); await run("simple", "b", "[log] TEST end maps", 800); await run("switch", "c", "[log] TEST end maps", 260);
for (const pass of [1, 2]) { await run("new" + pass, "d", "[log] TEST end maps", 260, 8775); await run("master" + pass, "d", "[log] TEST end maps", 260, 8776); }
await run("blow", "e", "[log] TEST end", 260);
process.exit(0);

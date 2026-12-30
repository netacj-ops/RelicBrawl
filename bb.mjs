// bb.mjs <export folder> <shots folder>: Blackbeard in the cut web build in Edge. t: the page as a player opens it; f: his fight on Mont, moves, win, lose; h: that fight begun while his pack is held back; s: the select while it is held, then picked.
import { spawn } from "node:child_process"; import { writeFileSync, readFileSync } from "node:fs";
const [, , folder, out] = process.argv, sleep = (ms) => new Promise((r) => setTimeout(r, ms)), t0 = Date.now();
const later = JSON.parse(readFileSync(folder + "/index.html", "utf8").match(/LATER = JSON\.parse\('(\[.*?\])'\)/)[1]);
console.log("packs behind the first:", later.length, later.map(([g, b]) => `${g} ${(b / 1e6).toFixed(1)}`).join(", "));
const others = new Set(later.filter((p) => p[0] !== "fighter/pirate").flatMap((p) => p[3].map((x) => x[0]))), his = later.find((p) => p[0] === "fighter/pirate")[3].map((x) => x[0]).filter((f) => !others.has(f));
if (!his.length) throw new Error("no piece of his own");
const whose = new Map(); for (const [g, , , list] of later) for (const [f] of list) whose.set(f, [...(whose.get(f) ?? []), g]);
async function open(name, page, port, holding) {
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
    if (m.method === "Runtime.consoleAPICalled") { const s = p.args.map((a) => a.value ?? a.description ?? "").join(" "); say(`[${p.type}] ` + s); if (s.startsWith("SHOT ")) shot(s.slice(5).trim()); }
    if (m.method === "Log.entryAdded") say(`[browser ${p.entry.level}] ${p.entry.text} ${p.entry.url ?? ""}`);
    if (m.method === "Runtime.exceptionThrown") say("UNCAUGHT " + (p.exceptionDetails.exception?.description ?? p.exceptionDetails.text)); };
  await call("Runtime.enable"); await call("Log.enable"); await call("Network.enable");
  if (holding) await call("Fetch.enable", { patterns: his.map((f) => ({ urlPattern: "*pck/" + f + "*" })) });
  await call("Page.navigate", { url: `http://127.0.0.1:8775/${page}.html${name === "t" ? "" : "?size=full&light=full"}` });
  return { say, shot, letIn: () => { let_in = true; say(`let in, ${held.length} requests were waiting`); for (const r of held) call("Fetch.continueRequest", { requestId: r }); },
    until: async (text, secs) => { for (let i = 0; i < secs * 5; i++) { if (lines.some((l) => l.includes(text))) return true; await sleep(200); } say(`NOT SEEN in ${secs} s: ${text}`); return false; },
    close: async () => { await sleep(3000); edge.kill(); } };
}
const T = await open("t", "index", 9500, false); await T.until("asked for map/", 150); await sleep(3000); await T.shot("title"); await T.close();
const F = await open("f", "a", 9501, false); await F.until("[log] TEST end", 420); await F.close();
const H = await open("h", "b", 9502, true); await H.until("held ", 90); await sleep(15000); await H.shot("held_a"); await sleep(6000); await H.shot("held_b"); H.letIn(); await H.until("TEST end start", 150); await H.close();
const S = await open("s", "c", 9503, true); if (!(await S.until("TEST let him in", 200))) await S.shot("stuck"); S.letIn(); if (!(await S.until("TEST end start", 240))) await S.shot("stuck2"); await S.close();
for (const [n, page, port] of [["kk", "d", 9504], ["pk", "e", 9505]]) { const P = await open(n, page, port, false); await P.until("[log] TEST end time", 240); await P.close(); }
process.exit(0);

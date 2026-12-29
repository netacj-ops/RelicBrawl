// Plays an online match between 2 to 4 games in headless Edge and checks they agree (docs/net/DESIGN.md §8).
// Each game is its own page, so its own thread, like separate machines. (Games sharing one page, as in two.html,
// starve each other of network messages once there are 4.)
//   node tools/net/two_tab_test.mjs [game URL] [seconds] [players] [drop]
// Default game: http://127.0.0.1:8765/index.html?rooms=ws://localhost:8787  (python tools/net/serve_web.py 8765
// build/online/web, and `cf dev --port 8787` in net/worker). Or pass the preview link.
// FIGHTER=chief: every player picks him (FIGHTER=chief,huscarl,knight: by seat). SPECIALS=1: all four specials, by turns.
// NET=60,30,5: every message is held 60 ms, an input packet up to 30 more, and 5 % of the input packets are lost, each way.
// PEOPLE=2: the host brings a friend at the same computer: his page plays two fighters, his own and the second of view/main.gd's picks.
// "drop" closes the last game halfway: the others must go on, with a CPU in its place, still agreeing.
import { spawn } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const base = process.argv[2] || "http://127.0.0.1:8765/index.html?rooms=ws://localhost:8787";
const seconds = Number(process.argv[3] || 40);
const n = Number(process.argv[4] || 2);
const friends = Number(process.env.PEOPLE || 1) - 1; // more players on the host's page
const drop = process.argv[5] === "drop";
const page = (word) => base + (base.includes("?") ? "&" : "?") + word;
const port = 9400 + Math.floor(Math.random() * 500); // its own port: two runs at once must not attach to each other
// Edge's profile for this run: on D: when the project's work folder is there (C: filled up with them once), deleted
// when the run ends however it ends. RB_EDGE_PROFILES picks another folder.
const profiles = process.env.RB_EDGE_PROFILES || (existsSync("D:/RelicBrawl-work") ? "D:/RelicBrawl-work/scratch/edge-profiles" : tmpdir());
mkdirSync(profiles, { recursive: true });
const profile = mkdtempSync(join(profiles, "rb-edge-"));
const edge = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const browser = spawn(edge, ["--headless=new", "--remote-debugging-port=" + port, "--window-size=980,600",
  "--user-data-dir=" + profile, "--autoplay-policy=no-user-gesture-required", "--no-first-run",
  "--disable-extensions", "--disable-renderer-backgrounding", "--disable-background-timer-throttling",
  "--disable-backgrounding-occluded-windows", "about:blank"]);
// On every way out (the end, a failed check, an error, Ctrl+C): stop Edge, then delete its profile. Edge lets go of
// its files a moment after it is killed, so the delete retries.
process.on("exit", () => {
  try { browser.kill(); } catch {}
  try { rmSync(profile, { recursive: true, force: true, maxRetries: 20, retryDelay: 250 }); } catch (e) { console.log(`could not delete ${profile}: ${e.message}`); }
});
for (const sig of ["SIGINT", "SIGTERM", "SIGHUP"]) process.on(sig, () => process.exit(130));
process.on("uncaughtException", (e) => { console.error(e); process.exit(1); });
process.on("unhandledRejection", (e) => { console.error(e); process.exit(1); });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const get = async (what) => (await fetch(`http://127.0.0.1:${port}/json/${what}`, { signal: AbortSignal.timeout(5000) })).json();
const START_S = 120; // a busy machine took over 20 s
let version;
for (const end = Date.now() + START_S * 1000; !version && Date.now() < end;) {
  await sleep(500);
  try { if ((await get("list")).some((t) => t.type === "page")) version = await get("version"); } catch {}
}
if (!version?.webSocketDebuggerUrl) {
  console.error(`the browser did not start: no page on port ${port} after ${START_S} s (its exit code: ${browser.exitCode ?? "still running"})`);
  process.exit(1);
}
const ws = new WebSocket(version.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0;
const waiting = new Map();
const lines = [];
const heard = {}; // seat -> when its newest frame line came, ms
const seatOf = {}; // page (its session) -> the seat its lines name
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.id && waiting.has(m.id)) { waiting.get(m.id)(m.result || {}); waiting.delete(m.id); }
  if (m.method === "Runtime.consoleAPICalled") {
    const text = m.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
    if (/^(NET|DESYNC)|ERROR/.test(text)) { lines.push(text); console.log(text.slice(0, 200)); }
    const seat = text.match(/^NET seat (\d) frame/);
    if (seat) { heard[seat[1]] = Date.now(); seatOf[m.sessionId] = seat[1]; }
  }
  if (m.method === "Runtime.exceptionThrown") { // nothing in the page caught it: it can end the game's loop for good
    const d = m.params.exceptionDetails;
    const stack = (d.stackTrace?.callFrames || []).map((f) => `    at ${f.functionName || "?"} ${f.url}:${f.lineNumber + 1}:${f.columnNumber + 1}`);
    console.log(`UNCAUGHT in ${who(m.sessionId)}: ${d.text} ${d.exception?.description ?? d.exception?.value ?? ""}\n${stack.join("\n")}`);
  }
};
const call = (method, params = {}, sessionId) => new Promise((r) => {
  waiting.set(++id, r);
  setTimeout(r, 30000, {}); // a page that hangs never answers: the run goes on and says so
  ws.send(JSON.stringify({ id, method, params, sessionId }));
});
const games = []; // {targetId, sessionId}
const who = (session) => `game ${games.findIndex((g) => g.sessionId === session) + 1 || "?"} (seat ${seatOf[session] ?? "not known"})`;
// ICE=relay: only the TURN relay may be used (proves the relay works). ICE=host in the environment: the games get no STUN server, so same-PC browsers talk directly instead of out
// through the router and back. The page's connections are kept in __pcs so their path can be read afterwards.
const spy = `(() => { const O = RTCPeerConnection; window.__pcs = [];
  window.RTCPeerConnection = function (cfg, ...r) { if (${process.env.ICE === "host"}) cfg = { ...cfg, iceServers: [] };
    if (${process.env.ICE === "relay"}) cfg = { ...cfg, iceTransportPolicy: "relay" };
    const pc = new O(cfg, ...r); __pcs.push(pc); return pc; };
  window.RTCPeerConnection.prototype = O.prototype;
  const net = ${JSON.stringify(process.env.NET ? process.env.NET.split(",").map(Number) : null)};
  if (!net) return;
  const send = RTCDataChannel.prototype.send;  // the inputs channel is unordered; the control channel keeps its order and loses nothing
  RTCDataChannel.prototype.send = function (d) {
    if (!this.ordered && Math.random() * 100 < net[2]) return;
    const copy = typeof d === "string" ? d : ArrayBuffer.isView(d) ? new Uint8Array(d.buffer, d.byteOffset, d.byteLength).slice() : d.slice(0);
    setTimeout(() => { try { send.call(this, copy); } catch {} }, net[0] + (this.ordered ? 0 : Math.random() * net[1]));
  }; })()`;
const paths = `Promise.all(__pcs.map(async (pc) => { const st = [...(await pc.getStats()).values()];
  const p = st.find((s) => s.type === "candidate-pair" && s.nominated && s.state === "succeeded");
  const kind = (id) => (st.find((s) => s.id === id) || {}).candidateType;
  const dc = st.filter((s) => s.type === "data-channel").map((s) => s.messagesSent + "/" + s.messagesReceived).join(" ");
  return pc.connectionState + "/" + pc.iceConnectionState + (p ? " " + kind(p.localCandidateId) + ">" + kind(p.remoteCandidateId) + " rtt " + p.currentRoundTripTime + " req " + p.requestsSent + "/" + p.responsesReceived + " msgs " + dc : ""); })).then((a) => a.join(" | "))`;
const open = async (word) => {
  const { targetId } = await call("Target.createTarget", { url: "about:blank", newWindow: true });
  const { sessionId } = await call("Target.attachToTarget", { targetId, flatten: true });
  await call("Runtime.enable", {}, sessionId);
  await call("Page.enable", {}, sessionId);
  await call("Page.addScriptToEvaluateOnNewDocument", { source: spy }, sessionId);
  await call("Page.navigate", { url: page(word) }, sessionId);
  games.push({ targetId, sessionId });
};
const key = (g, type, k) => call("Input.dispatchKeyEvent", k === "Enter" ? { type, key: k, code: k, windowsVirtualKeyCode: 13 }
  : { type, key: k, code: "Key" + k.toUpperCase(), windowsVirtualKeyCode: k.toUpperCase().charCodeAt(0) }, g.sessionId);
const click = (g) => ["mousePressed", "mouseReleased"].forEach((type) =>
  call("Input.dispatchMouseEvent", { type, x: 480, y: 200, button: "left", clickCount: 1 }, g.sessionId));
const fighters = (process.env.FIGHTER || "knight").split(","); // by seat, the last one for the rest
const fighter = (seat) => fighters[Math.min(seat, fighters.length - 1)];
// A click on his tile of the fighter select (his place in GRID, ten a row; view/fighter_select.gd _slot: the middle of a SLOT, the
// open sky between the fifth and the sixth, on the 960x540 screen), which picks him at once; the canvas is scaled to fit, centred.
const GRID = { knight: 2, huscarl: 3, chief: 6 };
for (const f of fighters) if (!(f in GRID)) throw new Error("no tile known for " + f);
const tile = (f) => ({ x: 47 + 33 + (GRID[f] % 10) * 66.5 + (GRID[f] % 10 >= 5 ? 202.5 : 0), y: 38 + 36 + Math.floor(GRID[f] / 10) * 73 });
const hold = async (g) => {
  const at = tile(fighter(games.indexOf(g)));
  const box = (await call("Runtime.evaluate", { expression: "JSON.stringify(document.querySelector('canvas').getBoundingClientRect())", returnByValue: true }, g.sessionId)).result?.value;
  const r = box ? JSON.parse(box) : { x: 0, y: 0, width: 960, height: 540 };
  const k = Math.min(r.width / 960, r.height / 540);
  const x = r.x + (r.width - 960 * k) / 2 + at.x * k, y = r.y + (r.height - 540 * k) / 2 + at.y * k;
  call("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 }, g.sessionId);
  await sleep(120);
  call("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 }, g.sessionId);
};
const find = (re) => lines.map((l) => l.match(re)).find(Boolean);
const until = async (re, secs) => { for (let i = 0; i < secs * 2 && !find(re); i++) await sleep(500); return find(re); };

// The host opens a room and prints its code; the rest join it; the host says when all are connected; Enter starts.
await open("norender=1&host=1&fighter=" + fighter(0) + (process.env.STAGE ? "&stage=" + process.env.STAGE : "") + (friends ? "&people=" + (friends + 1) : "")); // STAGE=temple: the host's pick must reach every guest
// // no game draws: software rendering starves the page of network messages
const room = await until(/^NET room (\w+)/, 120);
for (let i = 1; i < n; i++) await open("norender=1&join=" + room[1]);
// A guest opens on the fighter select: a click on his fighter's tile picks him; Enter
// goes on to the room. Repeated until the host says all are in, since a game may still be loading.
const ready = new RegExp(`lobby ${n + friends} players ready`);
for (let t = 0; t < 90 && !find(ready); t++) {
  for (const g of games.slice(1)) {
    await hold(g);
    key(g, "keyDown", "Enter"); await sleep(60); key(g, "keyUp", "Enter");
  }
  await sleep(1500);
}
await until(ready, 60);
for (let i = 0; i < 20 && !find(/^NET seat \d frame/); i++) {
  click(games[0]); key(games[0], "keyDown", "Enter"); await sleep(80); key(games[0], "keyUp", "Enter"); await sleep(1500);
}
// Every game walks about and uses Special (K: bound on every keyboard layout; Attack moved to the mouse).
games.forEach(click);
let live = n;
for (let t = 0; t < seconds * 2; t++) {
  if (drop && t === seconds) {
    live = n - 1;
    await call("Target.closeTarget", { targetId: games[live].targetId });
    console.log("-- closed game " + (live + 1));
  }
  if (process.env.STATS && t % 8 === 0) {
    const r = await call("Runtime.evaluate", { expression: paths, awaitPromise: true, returnByValue: true }, games[1].sessionId);
    console.log(`t${t / 2} game 2: ${r.result?.value}`);
  }
  for (let i = 0; i < live; i++) {
    const way = process.env.SPECIALS ? ["", "d", "w", "s", "a"][(t + i) % 5] : (t + i) % 6 < 4 ? "d" : "a";
    if (way) key(games[i], "keyDown", way); // with Special: neutral, side, up and down
  }
  for (let k = 0; k < 3; k++) {
    for (let i = 0; i < live; i++) key(games[i], "keyDown", "k");
    await sleep(60);
    for (let i = 0; i < live; i++) key(games[i], "keyUp", "k");
    await sleep(90);
  }
  for (let i = 0; i < live; i++) {
    for (const k of ["a", "d", "w", "s"]) key(games[i], "keyUp", k);
    if (process.env.SPECIALS && t % 3 === i % 3) click(games[i]); // Attack: blows to answer
  }
}
for (let i = 0; i < live; i++) {
  const r = await call("Runtime.evaluate", { expression: paths, awaitPromise: true, returnByValue: true }, games[i].sessionId);
  console.log(`game ${i + 1} connections: ${r.result?.value}`);
}
// Does each page still draw? A seat that went silent while this counts on has lost its game loop, not its page.
const frames = `new Promise((r) => { let n = 0; const f = () => { n++; requestAnimationFrame(f); }; requestAnimationFrame(f); setTimeout(() => r(n), 2000); })`;
await Promise.all(games.slice(0, live).map(async (g) => {
  const r = await call("Runtime.evaluate", { expression: frames, awaitPromise: true, returnByValue: true }, g.sessionId);
  const n = r.result?.value;
  console.log(`${who(g.sessionId)}: requestAnimationFrame ${n === undefined ? "NOT KNOWN, the page gave no answer" : n === 0 ? "NO LONGER FIRES" : `still fires, ${n} in 2 s`}`);
}));
const shot = await call("Page.captureScreenshot", { format: "png" }, games[0].sessionId);
if (shot.data) writeFileSync(join(tmpdir(), "rb-two-tab.png"), Buffer.from(shot.data, "base64"));
// A game that stopped stepping prints no frame line (one comes every 5 s). In a drop run the closed game is the one that may.
const stalled = Object.keys(heard).filter((seat) => Date.now() - heard[seat] > 15000);
browser.kill();
// Every seat prints the checksum of the same confirmed frames: all that printed a frame must agree on it.
const sums = {}, last = {}, match = {};
let rollbacks = 0, cpus = 0;
for (const l of lines) {
  const begun = l.match(/^NET seat (\d) stage /); // a match or a rematch began: its frames count from 0 again
  if (begun) match[begun[1]] = (match[begun[1]] || 0) + 1;
  const m = l.match(/^NET seat (\d) frame (\d+)\s+check (\d+) (\w+)\s+ping (-?\d+)\s+rollbacks (\d+).*cpus (\d+)/);
  if (!m || m[3] === "0") continue;
  (sums[`${match[m[1]] || 0}:${m[3]}`] ??= {})[m[1]] = m[4]; // the same frame of the same match
  last[m[1]] = Number(m[2]);
  rollbacks = Math.max(rollbacks, Number(m[6]));
  cpus = Math.max(cpus, Number(m[7]));
}
const shared = Object.values(sums).filter((s) => Object.keys(s).length >= 2);
const bad = shared.filter((s) => new Set(Object.values(s)).size > 1);
const desync = lines.filter((l) => l.startsWith("DESYNC")).length;
const errors = lines.filter((l) => !/^(NET|DESYNC)/.test(l)).length; // a game's script or engine ERROR lines
const seats = Object.keys(last).length;
const stages = lines.map((l) => l.match(/^NET seat \d stage (\w+)/)).filter(Boolean).map((m) => m[1]);
const picks = lines.map((l) => l.match(/^NET seat \d stage \w+ fighters (\S+)/)).filter(Boolean).map((m) => m[1]);
const want = Array.from({ length: n }, (_, i) => fighter(i)).toSpliced(1, 0, ...["huscarl", "shinobi", "medjay", "monk", "chief", "jaguar"].slice(0, friends)).join(",");
const picksOk = picks.length >= n && picks.every((p) => p === want);
console.log(`fighters: ${picks[0]}${picksOk ? "" : "  WRONG, wanted " + want}`);
const stageOk = !process.env.STAGE || (stages.length >= n && stages.every((s) => s === process.env.STAGE));
console.log(`stages: ${stages.join(" ")}`);
console.log(`screenshot (the host's game): ${join(tmpdir(), "rb-two-tab.png")}`);
console.log(`seats playing: ${seats}/${n}, check frames compared: ${shared.length}, mismatches: ${bad.length}, rollbacks: ${rollbacks}, cpus: ${cpus}, desync lines: ${desync}, error lines: ${errors}, seats that stopped: ${stalled.join(" ") || "none"}`);
process.exit(seats === n && shared.length >= 2 && bad.length === 0 && desync === 0 && errors === 0 && stalled.length === (drop ? 1 : 0)
  && cpus === (drop ? 1 : 0) && stageOk && picksOk && (!process.env.NET || rollbacks > 0) ? 0 : 1);

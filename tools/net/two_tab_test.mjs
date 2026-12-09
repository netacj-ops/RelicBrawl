// Plays an online match between 2 to 4 games in one headless Edge page and checks they agree (docs/net/DESIGN.md §8).
// Needs: the export served (python -m http.server 8765 --directory build/online/web) and a rooms server.
//   node tools/net/two_tab_test.mjs [page URL] [seconds] [players] [drop]
// Default page: http://127.0.0.1:8765/two.html?rooms=ws://localhost:8787  (a local `cf dev --port 8787` in net/worker)
// "drop" closes the last game halfway: the others must go on, with a CPU in its place, still agreeing.
import { spawn } from "node:child_process";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const n = Number(process.argv[4] || 2);
const base = process.argv[2] || "http://127.0.0.1:8765/two.html?rooms=ws://localhost:8787";
const url = base + (base.includes("?") ? "&" : "?") + "n=" + n;
const seconds = Number(process.argv[3] || 40);
const drop = process.argv[5] === "drop";
const W = 1940, H = n > 2 ? 1100 : 560;
const edge = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const browser = spawn(edge, ["--headless=new", "--remote-debugging-port=9333", `--window-size=${W},${H + 40}`,
  "--user-data-dir=" + mkdtempSync(join(tmpdir(), "rb-edge-")), "--autoplay-policy=no-user-gesture-required", "--no-first-run", "--disable-extensions", url]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let target;
for (let i = 0; i < 40 && !target; i++) {
  await sleep(500);
  try {
    target = (await (await fetch("http://127.0.0.1:9333/json")).json()).find((t) => t.type === "page" && t.url.startsWith("http"));
  } catch {}
}
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0;
const send = (method, params = {}) => ws.send(JSON.stringify({ id: ++id, method, params }));
const lines = [];
let shot = null;
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.method === "Runtime.consoleAPICalled") {
    const text = m.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
    if (/^(NET|DESYNC)|ERROR/.test(text)) { lines.push(text); console.log(text.slice(0, 200)); }
  }
  if (m.result?.data) shot = m.result.data;
};
send("Runtime.enable");
const centre = (i) => [W / 4 + (i % 2) * W / 2, n > 2 ? H / 4 + Math.floor(i / 2) * H / 2 : H / 2];
const click = (i) => {
  const [x, y] = centre(i);
  send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 });
  send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
};
const key = (type, k) => send("Input.dispatchKeyEvent", k === "Enter" ? { type, key: k, code: k, windowsVirtualKeyCode: 13 }
  : { type, key: k, code: "Key" + k.toUpperCase(), windowsVirtualKeyCode: k.toUpperCase().charCodeAt(0) });
const seen = (text) => lines.some((l) => l.includes(text));
// Every game loads and joins; the host says when all are connected; Enter starts the match.
for (let i = 0; i < 240 && !seen(`lobby ${n} players ready`); i++) await sleep(1000);
for (let i = 0; i < 20 && !seen("NET seat"); i++) { click(0); key("keyDown", "Enter"); await sleep(80); key("keyUp", "Enter"); await sleep(1500); }
// Each game in turn gets the keyboard for a moment: walk about and attack.
let live = n;
for (let t = 0; t < seconds * 2; t++) {
  if (drop && t === seconds) {
    live = n - 1;
    send("Runtime.evaluate", { expression: "document.querySelectorAll('iframe')[" + live + "].remove()" });
    console.log("-- closed game " + (live + 1));
  }
  const i = t % live, walk = i % 2 ? "a" : "d";
  click(i);
  key("keyDown", t % 6 < 4 ? walk : (walk === "d" ? "a" : "d"));
  for (let k = 0; k < 3; k++) { key("keyDown", "j"); await sleep(60); key("keyUp", "j"); await sleep(90); }
  key("keyUp", "a"); key("keyUp", "d");
}
send("Page.captureScreenshot", { format: "png" });
await sleep(1500);
if (shot) writeFileSync(join(tmpdir(), "rb-two-tab.png"), Buffer.from(shot, "base64"));
browser.kill();
// Every seat prints the checksum of the same confirmed frames: all that printed a frame must agree on it.
const sums = {};
let rollbacks = 0, cpus = 0, last = {};
for (const l of lines) {
  const m = l.match(/^NET seat (\d) frame (\d+)\s+check (\d+) (\w+)\s+ping (-?\d+)\s+rollbacks (\d+).*cpus (\d+)/);
  if (!m || m[3] === "0") continue;
  (sums[m[3]] ??= {})[m[1]] = m[4];
  last[m[1]] = Number(m[2]);
  rollbacks = Math.max(rollbacks, Number(m[6]));
  cpus = Math.max(cpus, Number(m[7]));
}
const shared = Object.values(sums).filter((s) => Object.keys(s).length >= 2);
const bad = shared.filter((s) => new Set(Object.values(s)).size > 1);
const desync = lines.filter((l) => l.startsWith("DESYNC")).length;
const seats = Object.keys(last).length;
console.log(`screenshot: ${join(tmpdir(), "rb-two-tab.png")}`);
console.log(`seats playing: ${seats}/${n}, check frames compared: ${shared.length}, mismatches: ${bad.length}, rollbacks: ${rollbacks}, cpus: ${cpus}, desync lines: ${desync}`);
process.exit(seats === n && shared.length >= 2 && bad.length === 0 && desync === 0 && cpus === (drop ? 1 : 0) ? 0 : 1);

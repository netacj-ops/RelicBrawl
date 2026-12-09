// Plays an online match between two games in one headless Edge page and checks they agree (docs/net/DESIGN.md §8).
// Needs: the export served (python -m http.server 8765 in build/online/web) and a rooms server.
//   node tools/net/two_tab_test.mjs [page URL] [seconds]
// Default page: http://127.0.0.1:8765/two.html?rooms=ws://localhost:8787  (a local `cf dev --port 8787` in net/worker)
import { spawn } from "node:child_process";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const url = process.argv[2] || "http://127.0.0.1:8765/two.html?rooms=ws://localhost:8787";
const seconds = Number(process.argv[3] || 40);
const edge = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const browser = spawn(edge, ["--headless=new", "--remote-debugging-port=9333", "--window-size=1940,600",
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
const click = (x, y) => {
  send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 });
  send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
};
const key = (type, k) => send("Input.dispatchKeyEvent", { type, key: k, code: "Key" + k.toUpperCase(), windowsVirtualKeyCode: k.toUpperCase().charCodeAt(0) });
for (let i = 0; i < 120 && lines.length === 0; i++) await sleep(1000); // both games load, connect and start: the first NET line
// Each game in turn gets the keyboard for a moment: walk at the other fighter and attack.
const plan = [[480, "d"], [1450, "a"]];
for (let t = 0; t < seconds * 2; t++) {
  const [x, walk] = plan[t % 2];
  click(x, 300);
  key("keyDown", t % 6 < 4 ? walk : (walk === "d" ? "a" : "d"));
  for (let n = 0; n < 3; n++) { key("keyDown", "j"); await sleep(60); key("keyUp", "j"); await sleep(90); }
  key("keyUp", "a"); key("keyUp", "d");
}
send("Page.captureScreenshot", { format: "png" });
await sleep(1500);
if (shot) writeFileSync(join(tmpdir(), "rb-two-tab.png"), Buffer.from(shot, "base64"));
browser.kill();
// Both seats print the checksum of the same confirmed frames: every frame both printed must match.
const sums = [{}, {}];
let rollbacks = 0;
for (const l of lines) {
  const m = l.match(/^NET seat (\d) frame (\d+)\s+check (\d+) (\w+)\s+ping (-?\d+)\s+rollbacks (\d+)/);
  if (m) { sums[m[1]][m[3]] = m[4]; rollbacks = Math.max(rollbacks, Number(m[6])); }
}
const both = Object.keys(sums[0]).filter((f) => f in sums[1] && f !== "0");
const bad = both.filter((f) => sums[0][f] !== sums[1][f]);
console.log(`screenshot: ${join(tmpdir(), "rb-two-tab.png")}`);
console.log(`check frames both seats printed: ${both.length}, mismatches: ${bad.length}, rollbacks: ${rollbacks}, desync lines: ${lines.filter((l) => l.startsWith("DESYNC")).length}`);
process.exit(both.length >= 2 && bad.length === 0 && !lines.some((l) => l.startsWith("DESYNC")) ? 0 : 1);

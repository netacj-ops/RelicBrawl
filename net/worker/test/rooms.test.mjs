// Tests for net/worker/src/index.js (the rooms Worker), from the full audit. Run:  npm test   (or: node test/rooms.test.mjs)
// It loads the Worker's real source and runs it against a small stand-in for the Durable Object runtime (no
// network, no Cloudflare): WebSocketPair, ctx.acceptWebSocket / getWebSockets, attachments, and a fake TURN API.
// Each check prints PASS or FAIL; any FAIL exits 1. The Date in the Worker is the real clock, moved by clock.skip.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const here = dirname(fileURLToPath(import.meta.url));
let src = readFileSync(join(here, "..", "src", "index.js"), "utf8");
src = src.replace(/^import \{ DurableObject \} from "cloudflare:workers";/m,
  "class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }");
if (src.includes("cloudflare:workers")) throw new Error("the import line changed: fix the probe");

// ---- the stand-in runtime ----
class Sock {
  constructor() { this.out = []; this.attachment = undefined; this.closedByServer = null; this.gone = false; this.hibernating = false; }
  accept() {}
  send(text) { if (this.closedByServer || this.gone) throw new TypeError("WebSocket send() after close"); this.out.push(JSON.parse(text)); }
  close(code, reason) { this.closedByServer = { code, reason }; if (this.autoAck) this.gone = true; }
  serializeAttachment(a) { this.attachment = structuredClone(a); }
  deserializeAttachment() { return structuredClone(this.attachment); }
}
let autoAck = true; // a browser answers the server's close at once
globalThis.WebSocketPair = function () { const a = new Sock(), b = new Sock(); a.autoAck = b.autoAck = autoAck; a.peer = b; b.peer = a; return [a, b]; };
globalThis.Response = class { constructor(body, init = {}) { this.body = body; this.status = init.status ?? 200; this.webSocket = init.webSocket; } };
globalThis.Request = class { constructor(url, init) { this.url = String(url); this.headers = init.headers; } };
globalThis.WebSocketRequestResponsePair = class { constructor(request, response) { this.request = request; this.response = response; } };
let turn = { calls: 0, mode: "ok" };
globalThis.fetch = async (url, init) => {
  turn.calls++;
  turn.lastInit = init;
  if (turn.mode === "hang") return new Promise((_, no) => init.signal?.addEventListener("abort", () => no(init.signal.reason)));
  if (turn.mode === "slow") await new Promise((r) => setTimeout(r, 50));
  if (turn.mode === "fail") throw new Error("network");
  return { ok: true, json: async () => ({ iceServers: [{ urls: ["stun:stun.cloudflare.com:3478", "stun:stun.cloudflare.com:53"] },
    { urls: ["turn:turn.cloudflare.com:3478?transport=udp", "turn:turn.cloudflare.com:53?transport=udp"], username: "u" + turn.calls, credential: "secret" + turn.calls }] }) };
};

// The Worker's clocks, made quick: its 3 s limit on the TURN API call is 30 ms here, and skip moves its Date.
const realTimeout = AbortSignal.timeout.bind(AbortSignal);
AbortSignal.timeout = (ms) => realTimeout(ms / 100);
const clock = { skip: 0 };
const realNow = Date.now.bind(Date);
Date.now = () => realNow() + clock.skip;

const mod = await import("data:text/javascript;base64," + Buffer.from(src).toString("base64"));
const { Room } = mod;

function world(secrets = true) {
  const rooms = new Map();
  const env = {
    ...(secrets ? { TURN_KEY_ID: "key", TURN_TOKEN: "token" } : {}),
    ROOM: {
      idFromName: (n) => n,
      get: (n) => {
        if (!rooms.has(n)) {
          const ctx = { socks: [], acceptWebSocket(ws) { ws.hibernating = true; this.socks.push(ws); }, getWebSockets() { return this.socks.filter((s) => !s.gone); },
            setWebSocketAutoResponse(pair) { this.auto = pair; }, getWebSocketAutoResponseTimestamp(ws) { return ws.pong ?? null; } };
          rooms.set(n, new Room(ctx, env));
        }
        return rooms.get(n);
      },
    },
  };
  // A client: connect(path) -> {msgs, say(obj|text), ping(), leave(), server}
  const connect = async (path, headers = {}) => {
    const h = { upgrade: "websocket", origin: "https://relic-brawl-mvp.scratch-2026-11-27-0a6e7c.workers.dev", ...Object.fromEntries(Object.entries(headers).map(([k, v]) => [k.toLowerCase(), v])) };
    const res = await mod.default.fetch({ url: "https://rooms.test" + path, headers: { get: (k) => h[k.toLowerCase()] ?? null } }, env);
    if (!res.webSocket) return { status: res.status };
    const server = res.webSocket.peer; // pair[1], the Worker's end
    const room = [...rooms.values()].find((r) => r.ctx.socks.includes(server));
    return {
      server, room, status: res.status,
      get msgs() { return server.out; },
      get closed() { return server.closedByServer; },
      say: (m) => (room ? room.webSocketMessage(server, typeof m === "string" ? m : JSON.stringify(m)) : undefined), // refused sockets have no room
      leave: () => { server.gone = true; return room.webSocketClose(server, 1001, "", true); },
      ping: () => { if (room.ctx.auto?.request === "ping") server.pong = new Date(Date.now()); }, // the runtime answers it, the room is not woken
    };
  };
  return { env, rooms, connect };
}

let fails = 0;
const check = (name, ok, detail = "") => { if (!ok) fails++; console.log(`${ok ? "PASS" : "FAIL"}  ${name}${detail && !ok ? "\n      " + detail : ""}`); };
const last = (c, key) => [...c.msgs].reverse().find((m) => key in m);

// 1. TURN credentials: who gets them.
{
  turn = { calls: 0, mode: "ok" };
  const w = world();
  // WEB-2 part 3: only the game's own pages (and a local build) get a room, so only they can cost a TURN login.
  for (const origin of ["https://evil.example", "", "https://relic-brawl-mvp.scratch-2026-11-27-0a6e7c.workers.dev.evil.example", "http://localhost.evil.example"]) {
    const stranger = await w.connect("/room/new", { Origin: origin });
    await stranger.say({ hello: "not-a-real-build" });
    check(`WEB-ORIGIN a page at "${origin}" is refused and costs nothing`, !!last(stranger, "error") && !last(stranger, "you") && turn.calls === 0, JSON.stringify(stranger.msgs));
  }
  for (const origin of ["https://relic-brawl-online.scratch-2026-11-27-0a6e7c.workers.dev", "http://localhost:8765", "http://127.0.0.1:8765"]) {
    const ours = await w.connect("/room/new", { Origin: origin });
    await ours.say({ hello: "b" });
    check(`WEB-ORIGIN the game's page at ${origin} gets a room`, !!last(ours, "you"), JSON.stringify(ours.msgs));
  }
  // WEB-2 part 4: the per-address limit (the JOINS binding) refuses before a room is touched.
  {
    const limited = world();
    const seen = [];
    limited.env.JOINS = { limit: async ({ key }) => { seen.push(key); return { success: seen.length <= 2 }; } };
    const tries = [];
    for (let i = 0; i < 3; i++) tries.push(await limited.connect("/room/new", { "CF-Connecting-IP": "203.0.113.9" }));
    check("WEB-RATE the third join in the limit's window is refused, by address", !last(tries[1], "error") && /wait a minute/.test(last(tries[2], "error")?.error || "") &&
      seen.every((k) => k === "203.0.113.9") && limited.rooms.size === 2, JSON.stringify([tries[2].msgs, seen, limited.rooms.size]));
  }
  {
    // An IPv6 address is counted by its /64, however it is written; an IPv4 address by itself.
    const limited = world();
    const count = {};
    limited.env.JOINS = { limit: async ({ key }) => ({ success: (count[key] = (count[key] || 0) + 1) <= 20 }) };
    const from = async (ip) => !last(await limited.connect("/room/new", { "CF-Connecting-IP": ip }), "error");
    let seated = 0;
    for (let i = 1; i <= 20; i++) seated += await from(`2001:db8:1:2::${i.toString(16)}`);
    check("WEB-RATE 20 addresses of one IPv6 /64 are seated, the 21st is refused", seated === 20 && !(await from("2001:db8:1:2:aaaa:bbbb:cccc:dddd")), JSON.stringify(count));
    check("WEB-RATE another /64 has its own count, written short or in full", (await from("2001:db8::7")) && (await from("2001:db8:0:0:1:2:3:4")) &&
      count["2001:db8:0:0"] === 2 && (await from("203.0.113.5")) && count["203.0.113.5"] === 1, JSON.stringify(count));
  }
  turn.calls = 0;
  const anyone = await w.connect("/room/new");
  await anyone.say({ hello: "not-a-real-build" });
  const you = last(anyone, "you");
  const before = turn.calls;
  const wrong = await w.connect("/room/" + you.code);
  await wrong.say({ hello: "another-build" });
  check("WEB-TURN a guest refused for his build does not cost a TURN API call", turn.calls === before,
    `TURN API called ${turn.calls - before} time(s) for a hello that was then refused: ${JSON.stringify(wrong.msgs)}`);
  check("WEB-TURN the TURN API call has a time limit (AbortSignal)", !!turn.lastInit?.signal, "fetch() is called with no signal: a hung API call holds every hello");
  // One socket, five hellos sent before the first is answered (the room takes other messages while the API call
  // waits, index.js:88): one login each?
  turn = { calls: 0, mode: "slow" };
  const w5 = world();
  const spam = await w5.connect("/room/new");
  await Promise.all([1, 2, 3, 4, 5].map(() => spam.say({ hello: "b", seats: 4 })));
  check("WEB-TURN one socket gets one TURN login, however many hellos it sends", turn.calls === 1,
    `${turn.calls} TURN API calls and ${spam.msgs.filter((m) => "you" in m).length} {you} answers for one socket: index.js:85 tests me.build, which is set only after the await at line 89`);
  turn = { calls: 0, mode: "ok" };
  // port 53 is filtered, the rest kept
  check("port 53 urls are removed, the others kept", JSON.stringify(you.ice).includes(":3478") && !JSON.stringify(you.ice).includes(":53"));
}

// 2. A hung TURN API: does hello still get an answer?
{
  turn = { calls: 0, mode: "hang" };
  const w = world();
  const host = await w.connect("/room/new");
  host.say({ hello: "b1", seats: 4 }); // never resolves
  await new Promise((r) => setTimeout(r, 300));
  check("WEB-TURN a hung TURN API does not hold the seat message", !!last(host, "you"), "no {you} after 300 ms: the game gives up at 10 s with 'Could not reach the room server'");
  check("and it is STUN only", JSON.stringify(last(host, "you")?.ice) === JSON.stringify([{ urls: ["stun:stun.cloudflare.com:3478"] }]));
  turn = { calls: 0, mode: "fail" };
  const w2 = world();
  const h2 = await w2.connect("/room/new");
  await h2.say({ hello: "b1", seats: 4 });
  check("a failed TURN API call falls back to STUN only", JSON.stringify(last(h2, "you")?.ice) === JSON.stringify([{ urls: ["stun:stun.cloudflare.com:3478"] }]));
  const w3 = world(false);
  const h3 = await w3.connect("/room/new");
  await h3.say({ hello: "b1", seats: 4 });
  check("missing secrets: STUN only, no API call", turn.calls === 1 && JSON.stringify(last(h3, "you")?.ice) === JSON.stringify([{ urls: ["stun:stun.cloudflare.com:3478"] }]));
}

// 3. Relaying: can a member forge the room's own messages?
{
  turn = { calls: 0, mode: "ok" };
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  const guest = await w.connect("/room/" + code); await guest.say({ hello: "b1", seats: 4 });
  const n = host.msgs.length;
  await guest.say({ to: 0, error: "Your account is banned" });
  await guest.say({ to: 0, left: 1, joined: 3 });
  await guest.say({ to: 0, you: 3, code: "');alert(1);('", ice: [{ urls: ["turn:evil.example"] }] });
  const got = host.msgs.slice(n);
  check("WEB-RELAY the room relays only sdp / ice fields between seats", got.every((m) => !("error" in m) && !("left" in m) && !("you" in m) && !("joined" in m)),
    `the host received from seat 1: ${JSON.stringify(got)}`);
  await guest.say({ to: 0, from: 2, type: "offer", sdp: "x" });
  check("a seat cannot spoof another seat's number", host.msgs.at(-1).from === 1);
  await guest.say({ to: 0, mid: "0", index: 0, ice: "candidate:1 1 udp 1 192.0.2.1 9 typ host", error: "x" });
  check("an ICE candidate is relayed, with its own fields only", JSON.stringify(host.msgs.at(-1)) === JSON.stringify({ from: 1, mid: "0", index: 0, ice: "candidate:1 1 udp 1 192.0.2.1 9 typ host" }));
  const m = host.msgs.length;
  await guest.say({ to: 7, sdp: "x" }); await guest.say({ to: "0", sdp: "x" }); await guest.say({ to: 1, sdp: "x" });
  check("a relay to a seat that does not exist, a string seat, or himself goes nowhere", host.msgs.length === m && guest.closed === null);
}

// 4. Client data that is not an object.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  for (const text of ["null", "5", "[1]", '"x"', "true"]) {
    const g = await w.connect("/room/" + last(host, "you").code); await g.say({ hello: "b1" });
    let threw = "";
    try { await g.say(text); } catch (e) { threw = String(e); }
    check(`JSON ${text} does not throw, and closes the socket unless it is an object`, !threw && (text === "[1]") === (g.closed === null), threw);
    await g.leave();
  }
  const big = await w.connect("/room/" + last(host, "you").code);
  await big.say("x".repeat(16385));
  check("a 16 KiB+ message closes the socket", big.closed?.code === 1009);
  const bin = await w.connect("/room/" + last(host, "you").code);
  await bin.room.webSocketMessage(bin.server, new ArrayBuffer(4));
  check("a binary message closes the socket", bin.closed?.code === 1009);
}

// 5. The lock: a friend whose socket opened before the start and whose hello comes after it.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  const g1 = await w.connect("/room/" + code); await g1.say({ hello: "b1", seats: 4 });
  const late = await w.connect("/room/" + code); // accepted: not locked yet
  await host.say({ lock: 1 });
  await late.say({ hello: "b1", seats: 4 });
  check("WEB-LOCK a hello that arrives after the lock is refused", !last(late, "you") && !!last(late, "error"),
    `the late friend got ${JSON.stringify(late.msgs.at(-1))} and the players got ${JSON.stringify(host.msgs.at(-1))}: he sits in a started match's room`);
  const after = await w.connect("/room/" + code);
  check("a socket opened after the lock is refused", after.msgs[0]?.error === "That match has already started");
}

// 6. Seats: reuse after a leave, the full room, squatting without hello.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  const b = await w.connect("/room/" + code); await b.say({ hello: "b1", seats: 4 });
  const c = await w.connect("/room/" + code); await c.say({ hello: "b1", seats: 4 });
  await b.leave();
  check("the others are told who left", last(host, "left")?.left === 1 && last(c, "left")?.left === 1);
  const d = await w.connect("/room/" + code); await d.say({ hello: "b1", seats: 4 });
  const you = last(d, "you");
  console.log(`INFO  seat reuse: the newcomer got seat ${you.you} with peers ${JSON.stringify(you.peers)}; seat 2 (older) was told ${JSON.stringify(c.msgs.at(-1))}`);
  check("WEB-SEAT (info) a freed seat is reused, so a newcomer can have a LOWER seat than an older player", you.you === 1 && you.peers.includes(2));
  const e = await w.connect("/room/" + code); await e.say({ hello: "b1", seats: 4 });
  const f = await w.connect("/room/" + code);
  check("a fifth player is refused", f.msgs[0]?.error === "That room is full");
  await host.leave();
  const g = await w.connect("/room/" + code);
  check("a room whose host left takes nobody", g.msgs[0]?.error === "No room with that code");
  // squatting
  const w2 = world();
  const h2 = await w2.connect("/room/new"); await h2.say({ hello: "b1", seats: 4 });
  const code2 = last(h2, "you").code;
  const silent = [];
  for (let i = 0; i < 3; i++) silent.push(await w2.connect("/room/" + code2)); // never say hello
  const early = await w2.connect("/room/" + code2);
  check("a room full of sockets that have not said hello yet is full", early.msgs[0]?.error === "That room is full");
  clock.skip += 16000;
  const friend = await w2.connect("/room/" + code2);
  check("WEB-SQUAT sockets that never say hello do not hold seats for ever", friend.msgs[0]?.error !== "That room is full",
    `3 silent sockets fill the room: the friend is told ${JSON.stringify(friend.msgs[0])}; nothing times a silent socket out`);
  await friend.say({ hello: "b1" });
  check("the friend gets a freed seat", last(friend, "you")?.you === 1 && silent.every((x) => x.closed?.reason === "no hello"));
  autoAck = false; // a socket whose close was not answered yet can still send
  const w3 = world();
  const h3 = await w3.connect("/room/new"); await h3.say({ hello: "b1", seats: 4 });
  const ghost = await w3.connect("/room/" + last(h3, "you").code);
  clock.skip += 16000;
  const taker = await w3.connect("/room/" + last(h3, "you").code); await taker.say({ hello: "b1" });
  await ghost.say({ hello: "b1" });
  check("a closed silent socket's late hello seats nobody twice", last(taker, "you")?.you === 1 && !last(ghost, "you") && !h3.msgs.slice(1).some((m) => m.joined !== 1));
  await taker.leave();
  check("and does not stop the others being told who left", last(h3, "left")?.left === 1);
  autoAck = true;
}

// 7. Codes and routing.
{
  const w = world();
  const seen = new Set();
  for (let i = 0; i < 300; i++) { const h = await w.connect("/room/new"); await h.say({ hello: "b", seats: 4 }); seen.add(last(h, "you").code); }
  check("room codes: 5 letters, none of I O 0 1", [...seen].every((c) => /^[A-HJ-NP-Z2-9]{5}$/.test(c)) && seen.size > 290);
  check("no upgrade header: 426", (await mod.default.fetch({ url: "https://rooms.test/room/new", headers: { get: () => null } }, w.env)).status === 426);
  check("another path: 404", (await mod.default.fetch({ url: "https://rooms.test/x", headers: { get: () => "websocket" } }, w.env)).status === 404);
  const lower = await w.connect("/room/abcde");
  check("a join of a room that does not exist is refused", lower.msgs[0]?.error === "No room with that code");
  const h = await w.connect("/room/new"); await h.say({ hello: "b1", seats: 99 });
  check("the host's seats are clamped to 8", h.server.deserializeAttachment().seats === 8);
  const big = await w.connect("/room/new"); await big.say({ hello: "b1", seats: 8 }); // a build that says 4 still gets 4 (above)
  const all = [];
  for (let i = 0; i < 8; i++) { all.push(await w.connect("/room/" + last(big, "you").code)); await all[i].say({ hello: "b1", seats: 8 }); }
  check("eight pages fit in a room that asks for eight, the ninth is refused", all.slice(0, 7).every((p, i) => last(p, "you")?.you === i + 1) &&
    last(all[6], "you")?.peers.length === 7 && all[7].msgs[0]?.error === "That room is full");
  const first = await w.connect("/room/" + last(h, "you").code);
  await first.say({ to: 0, sdp: "x" });
  check("a message before hello closes the socket", first.closed?.reason === "hello first");
}

// 8. Two joins racing across the TURN login's await (index.js hello): one socket a seat.
{
  turn = { calls: 0, mode: "slow" };
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  const slow = await w.connect("/room/" + code);
  clock.skip += 16000; // its hello comes late, though in time for the game
  const hello = slow.say({ hello: "b1" }); // waits for its TURN login...
  const racer = await w.connect("/room/" + code); // ...while another join sweeps the room
  let threw = "";
  try { await hello; } catch (e) { threw = String(e); }
  await racer.say({ hello: "b1" });
  const seats = [last(slow, "you")?.you, last(racer, "you")?.you];
  check("WEB-RACE a socket waiting for its TURN login keeps its seat: two joins never share one", !threw && seats[0] === 1 && seats[1] === 2 && slow.closed === null,
    `seats ${JSON.stringify(seats)}, threw ${threw}, slow closed ${JSON.stringify(slow.closed)}`);
  turn = { calls: 0, mode: "ok" };
}

// 9. The host gives up on a newcomer he cannot reach: the seat is freed, not left to a hidden tab.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 2 });
  const code = last(host, "you").code;
  const hidden = await w.connect("/room/" + code); await hidden.say({ hello: "b1" });
  await hidden.say({ kick: 0 }); // only the host may
  check("a guest's kick does nothing", hidden.closed === null && !last(host, "left"));
  await host.say({ kick: 1 });
  check("WEB-GHOST the host's kick closes the newcomer's socket with the reason", hidden.closed?.reason === "kicked" && /join again/.test(last(hidden, "error")?.error || ""),
    JSON.stringify([hidden.closed, hidden.msgs]));
  check("and the room is told he left", last(host, "left")?.left === 1);
  const next = await w.connect("/room/" + code); await next.say({ hello: "b1" });
  check("WEB-GHOST no ghost seat: the next friend gets seat 1 of a 2-seat room", last(next, "you")?.you === 1, JSON.stringify(next.msgs));
  const n = host.msgs.length;
  await hidden.leave();
  check("the kicked socket's own close tells nobody twice", host.msgs.length === n);
}

// 10. The lobby heartbeat: a seated socket that stops pinging is freed within the limit, one that pings is kept.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  const dead = await w.connect("/room/" + code); await dead.say({ hello: "b1" });
  const alive = await w.connect("/room/" + code); await alive.say({ hello: "b1" });
  check("the room answers \"ping\" itself", host.room.ctx.auto?.request === "ping" && host.room.ctx.auto?.response === "pong");
  clock.skip += 30000; host.ping(); alive.ping();
  clock.skip += 30000; host.ping(); alive.ping(); // 60 s: the dead one last spoke 60 s ago
  const friend = await w.connect("/room/" + code); await friend.say({ hello: "b1" });
  check("WEB-BEAT a socket silent past 45 s is freed at the next join, and the room told", dead.closed?.reason === "no ping" && last(host, "left")?.left === 1 && last(alive, "left")?.left === 1,
    JSON.stringify([dead.closed, host.msgs.at(-2)]));
  check("WEB-BEAT one that pings keeps its seat; the freed seat goes to the friend", alive.closed === null && host.closed === null && last(friend, "you")?.you === 1);
  await host.say({ lock: 1 });
  clock.skip += 60000; // in a match nobody pings the room: that is no reason to free anyone
  await w.connect("/room/" + code);
  check("WEB-BEAT a started match's sockets are never freed for silence", host.closed === null && alive.closed === null && friend.closed === null);
}

// 10b. The host's tab is hidden while he sends the code in a chat, so it cannot ping: his room lives 10 minutes, not 45 s.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  clock.skip += 120000; // two minutes in the chat tab, no ping
  const friend = await w.connect("/room/" + code); await friend.say({ hello: "b1" });
  check("HOST-AWAY a host silent for 2 minutes keeps his room: the friend is seated", host.closed === null && last(friend, "you")?.you === 1, JSON.stringify(friend.msgs));
  clock.skip += 601000; friend.ping(); // past the host's limit
  const late = await w.connect("/room/" + code);
  check("HOST-AWAY past 10 minutes the room is gone", host.closed?.reason === "no ping" && late.msgs[0]?.error === "No room with that code", JSON.stringify([host.closed, late.msgs]));
}

// 11. The rematch (decision 167): the host reopens the decided match's room; a dropped friend joins again with the
// same code, and nobody who sat silent through the match is freed for it.
{
  const w = world();
  const host = await w.connect("/room/new"); await host.say({ hello: "b1", seats: 4 });
  const code = last(host, "you").code;
  const g1 = await w.connect("/room/" + code); await g1.say({ hello: "b1" });
  const g2 = await w.connect("/room/" + code); await g2.say({ hello: "b1" });
  await host.say({ lock: 1 });
  await g2.leave(); // he dropped during the match
  clock.skip += 120000; // a long match: nobody pinged
  const shut = await w.connect("/room/" + code);
  check("REMATCH a locked room still refuses", shut.msgs[0]?.error === "That match has already started");
  await g1.say({ lock: 0 }); // only the host may reopen
  const still = await w.connect("/room/" + code);
  check("REMATCH a guest cannot reopen the room", still.msgs[0]?.error === "That match has already started");
  await host.say({ lock: 0 });
  const back = await w.connect("/room/" + code); await back.say({ hello: "b1" });
  check("REMATCH the reopened room seats the friend again, on the free seat", last(back, "you")?.you === 2 && last(host, "joined")?.joined === 2,
    JSON.stringify(back.msgs));
  check("REMATCH nobody silent through the match is freed", host.closed === null && g1.closed === null);
}

console.log(fails === 0 ? "\nall checks passed" : `\n${fails} check(s) FAILED`);
process.exit(fails === 0 ? 0 : 1);
